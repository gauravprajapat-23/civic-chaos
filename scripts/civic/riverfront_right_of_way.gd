class_name CivicRiverfrontRightOfWay
extends Node3D
## Two optional, local practice drills. This never dispatches a medical call
## or overrides ordinary traffic signals, routes, or campaign state.
signal feedback_changed(message: String)

const South = preload("res://scripts/world/world_005_south_riverfront.gd")
const CharacterArt = preload("res://scripts/rendering/low_poly_character.gd")
const TrafficGate = preload("res://scripts/traffic/responder_step_permission.gd")
const LaneRoute = preload("res://scripts/civic/responder_lane_route.gd")
const CROSS_EVENT := "riverfront_priority:waited_for_pedestrian"
const VAN_EVENT := "riverfront_priority:yielded_for_ambulance"
const ZEBRA_X := South.PRACTICE_CROSSING.x
const ROAD_Z := South.WEST_ARRIVAL.z
const WESTBOUND_LANE: int = South.LANE_BASE + 3
const VAN_START_X: float = 39.0
const VAN_END_X: float = 5.0
const VAN_SPEED: float = 4.8
const VAN_TIMEOUT: float = 22.0
const PED_START_Z: float = ROAD_Z - 4.8
const PED_END_Z: float = ROAD_Z + 5.1
const PED_SPEED: float = 1.75

enum Walk { WAITING, CROSSING, COMPLETE }

var _driver: CivicPlayerController
var _session: CivicGameplaySession
var _ledger: CivicCityMetrics
var _spawner: CivicTrafficSpawner
var _gate := TrafficGate.new()
var _pedestrian: AnimatableBody3D
var _limbs: Dictionary = {}
var _van: AnimatableBody3D
var _lamp_left: MeshInstance3D
var _lamp_right: MeshInstance3D
var _walk: Walk = Walk.WAITING
var _safe_wait: float = 0.0
var _walk_time: float = 0.0
var _kept_stopped: bool = true
var _van_elapsed: float = 0.0
var _van_active: bool = false
var _van_attempted: bool = false
var _pulled_over: float = 0.0
var _held_through_pass: bool = false
var _message: String = ""
var _message_time: float = 0.0

var _ped_probe := CapsuleShape3D.new()
var _van_probe := BoxShape3D.new()
var _approach_probe := BoxShape3D.new()

func configure(driver: CivicPlayerController, session: CivicGameplaySession, spawner: CivicTrafficSpawner) -> void:
    _driver = driver
    _session = session
    _spawner = spawner
    _gate.configure(spawner)
    process_mode = Node.PROCESS_MODE_PAUSABLE
    process_physics_priority = 11
    _build_pedestrian()
    _build_ambulance()
    _approach_probe.size = Vector3(20,1.4,8.5)
    _ledger = session.metrics

func _physics_process(delta: float) -> void:
    if not is_instance_valid(_driver) or not is_instance_valid(_session) or delta <= 0.0:
        return
    if _ledger != _session.metrics:
        _ledger = _session.metrics
        _reset_walk()
        _hide_van()
        _van_attempted = false
        _message_time = 0.0
    _message_time = maxf(0.0,_message_time - delta)
    _tick_crossing(delta)
    _tick_ambulance(delta)

func local_feedback() -> String:
    if not is_instance_valid(_driver) or not is_instance_valid(_driver.ridden_bike) or _ledger == null:
        return ""
    var at: Vector3 = _driver.global_position
    if absf(at.z - ROAD_Z) > 5.8 or absf(at.x) > 45.0:
        return ""
    if _message_time > 0.0:
        return _message
    if _van_active and at.x >= 4.0:
        return "Ambulance drill | Pull left into the marked bay. Brake and wait until it passes."
    if _van_approach(at) and not _van_attempted and not _ledger.processed_events.has(VAN_EVENT):
        return "Ambulance drill | Look for the flashing ambulance behind you."
    if _walk == Walk.COMPLETE and not _ledger.processed_events.has(CROSS_EVENT) and _waiting_area(at):
        return "Zebra crossing | Ride clear of the practice area to try again."
    if not _ledger.processed_events.has(CROSS_EVENT) and (_waiting_area(at) or
            (_walk == Walk.CROSSING and absf(at.x-ZEBRA_X) < 13.0)):
        return "Zebra crossing | Stop before the line and wait until the pedestrian clears."
    return ""

static func _waiting_area(at: Vector3) -> bool:
    return at.x >= ZEBRA_X - 11.0 and at.x <= ZEBRA_X - 3.3 and at.z >= ROAD_Z - 3.4 \
        and at.z <= ROAD_Z - 0.65 and absf(at.y) < 0.7

static func _van_approach(at: Vector3) -> bool:
    return at.x >= 26.5 and at.x <= 34.0 and at.z >= ROAD_Z + 0.65 \
        and at.z <= ROAD_Z + 3.4 and absf(at.y) < 0.7

func _mounted() -> bool:
    return is_instance_valid(_driver.ridden_bike)

func _bike_forward_x() -> float:
    return -_driver.ridden_bike.global_transform.basis.z.x if _mounted() else 0.0

func _stopped() -> bool:
    return Vector2(_driver.velocity.x,_driver.velocity.z).length() <= 0.25

func _tick_crossing(delta: float) -> void:
    var at: Vector3 = _driver.global_position
    if _walk == Walk.COMPLETE:
        if absf(at.x - ZEBRA_X) > 20.0 or absf(at.z - ROAD_Z) > 12.0:
            if not _ledger.processed_events.has(CROSS_EVENT):
                _reset_walk()
        return
    if _walk == Walk.WAITING:
        if _ledger.processed_events.has(CROSS_EVENT):
            return
        if not (_mounted() and _bike_forward_x() > 0.7 and _waiting_area(at) and _stopped()):
            _safe_wait = 0.0
            return
        _safe_wait += delta
        if _safe_wait < 0.45 or _crossing_has_approaching_car():
            return
        # Recheck the physical entry, including any other rider or walker.
        if not _clear(_ped_probe, _pedestrian.position + Vector3(0,0,0.25), 0.88, _pedestrian.get_rid()):
            return
        _walk = Walk.CROSSING
        _kept_stopped = true
        return
    if not _mounted() or not _waiting_area(at) or not _stopped():
        if _kept_stopped and _mounted() and absf(at.x-ZEBRA_X) < 14.0:
            _say("Wait until the entire crossing is clear before moving.")
        _kept_stopped = false
    var next := _pedestrian.position.move_toward(Vector3(ZEBRA_X,0.06,PED_END_Z),PED_SPEED * minf(delta,0.1))
    # A moving NPC doesn't ghost through a bike, parked vehicle or walker.
    if not _clear(_ped_probe,next,0.88,_pedestrian.get_rid()):
        _animate(0.0)
        return
    _pedestrian.position = next
    _walk_time += delta
    _animate(sin(_walk_time * 11.0) * 0.32)
    if next.z >= PED_END_Z - 0.001:
        _walk = Walk.COMPLETE
        _animate(0.0)
        if _kept_stopped and _award(CROSS_EVENT,8,"riverfront_zebra_wait"):
            _say("Pedestrian clear. You waited before the line until they reached the far side.")

func _tick_ambulance(delta: float) -> void:
    var at: Vector3 = _driver.global_position
    if not _van_active:
        if not _van_approach(at):
            _van_attempted = false
        if _van_attempted or _ledger.processed_events.has(VAN_EVENT) or not _mounted() or _bike_forward_x() > -0.7 or not _van_approach(at):
            return
        if not is_instance_valid(_spawner) or not _gate.configure(_spawner):
            return
        var lane := _spawner.road_graph.get_lane(WESTBOUND_LANE)
        if lane == null or lane.centerline.size() < 4:
            return
        var start := Vector3(VAN_START_X,0.05,lane.centerline[1].z)
        if not _clear(_van_probe,start,0.8,_van.get_rid()):
            return
        _van.position = start
        _van.visible = true
        _van.collision_layer = 4
        _van_active = true
        _van_attempted = true
        _say("Ambulance behind you. Check the way is clear, pull left into the marked bay, and stop.")
        return
    _van_elapsed += delta
    if _van_elapsed > VAN_TIMEOUT or not _mounted() or at.x < -1.0 or absf(at.z-ROAD_Z) > 12.0 or not is_instance_valid(_spawner):
        if _van_elapsed > VAN_TIMEOUT and _van_approach(at):
            _say("Drill ended. Ride clear of the approach, then come back to try again.")
        _hide_van()
        return
    _lamp_left.visible = int(_van_elapsed * 5.0) % 2 == 0
    _lamp_right.visible = not _lamp_left.visible
    var in_bay := South.training_bay_fits(at,_driver.ridden_bike.global_rotation.y) and _bike_forward_x() < -0.85 and _stopped()
    _pulled_over = _pulled_over + delta if in_bay else 0.0
    if not in_bay:
        _held_through_pass = false
    var current: Vector3 = _van.position
    var next: Vector3 = current.move_toward(Vector3(VAN_END_X,current.y,current.z),VAN_SPEED * minf(delta,0.04))
    var lane: CivicLaneData = _spawner.road_graph.get_lane(WESTBOUND_LANE)
    if lane == null:
        _hide_van()
        return
    var progress: float = float(LaneRoute._projection(lane,current)["distance"])
    if not _gate.set_route_context(PackedInt32Array([WESTBOUND_LANE]),0,progress) \
            or not _gate.allows_step(current,next) or not _clear(_van_probe,next,0.8,_van.get_rid()):
        return
    _van.position = next
    var pass_x: float = South.TRAINING_BAY.x
    if current.x > pass_x and next.x <= pass_x:
        _held_through_pass = _pulled_over >= 0.8
    if next.x <= pass_x - 4.5 and _held_through_pass:
        if _award(VAN_EVENT,10,"riverfront_ambulance_yield"):
            _say("Ambulance through. You kept its lane clear and waited until it passed.")
        _held_through_pass = false
    if next.x <= VAN_END_X + 0.001:
        _hide_van()

func _crossing_has_approaching_car() -> bool:
    # Sensing-only: wait for both directions before releasing the pedestrian.
    return not _clear(_approach_probe,Vector3(ZEBRA_X,0.05,ROAD_Z),0.9,_pedestrian.get_rid(),4)

func _clear(shape: Shape3D, at: Vector3, y: float, exclude: RID, mask: int = 1|2|4|8|16) -> bool:
    var query := PhysicsShapeQueryParameters3D.new()
    query.shape = shape
    query.transform = Transform3D(Basis.IDENTITY, at + Vector3.UP * y)
    query.collision_mask = mask
    query.exclude = [exclude]
    return get_world_3d().direct_space_state.intersect_shape(query,1).is_empty()

func _award(id: String,safety: int,reason: String) -> bool:
    return _ledger.apply_outcome(id,maxi(_session.tick,_ledger.last_tick),{"safety":safety},reason)

func _say(copy: String) -> void:
    _message = copy
    _message_time = 4.0
    feedback_changed.emit(copy)

func _reset_walk() -> void:
    _walk = Walk.WAITING
    _safe_wait = 0.0
    _walk_time = 0.0
    _kept_stopped = true
    _pedestrian.position = Vector3(ZEBRA_X,0.06,PED_START_Z)
    _animate(0.0)

func _hide_van() -> void:
    _van_active = false
    _van.visible = false
    _van.collision_layer = 0
    _van_elapsed = 0.0
    _pulled_over = 0.0
    _held_through_pass = false
    _gate.clear_context()

func _animate(swing: float) -> void:
    (_limbs["LeftLeg"] as Node3D).rotation.x = swing
    (_limbs["RightLeg"] as Node3D).rotation.x = -swing
    (_limbs["LeftArm"] as Node3D).rotation.x = -swing * 0.7
    (_limbs["RightArm"] as Node3D).rotation.x = swing * 0.7

func _build_pedestrian() -> void:
    _pedestrian = AnimatableBody3D.new()
    _pedestrian.name = "PracticePedestrian"
    _pedestrian.sync_to_physics = false
    _pedestrian.collision_mask = 0
    _pedestrian.collision_layer = 8
    _pedestrian.rotation.y = PI
    add_child(_pedestrian)
    _ped_probe.radius = 0.29
    _ped_probe.height = 1.64
    _attach_shape(_pedestrian,_ped_probe,0.88)
    _limbs = CharacterArt.build(_pedestrian,Color("#b9783e"),Color("#9c6245"),Color("#343d58"),Color("#e7dabc"))
    _reset_walk()

func _build_ambulance() -> void:
    _van = AnimatableBody3D.new()
    _van.name = "PracticeAmbulance"
    _van.sync_to_physics = false
    _van.collision_mask = 0
    add_child(_van)
    _van_probe.size = Vector3(3.9,1.38,1.65)
    _attach_shape(_van,_van_probe,0.8)
    _box(_van,Vector3(0,0.67,0),Vector3(3.9,0.66,1.66),Color("#eee9df"))
    _box(_van,Vector3(0.60,1.24,0),Vector3(2.48,0.84,1.63),Color("#f8f4e7"))
    _box(_van,Vector3(-1.06,1.12,0),Vector3(0.84,0.60,1.53),Color("#40566a"))
    _box(_van,Vector3(-1.55,0.84,0),Vector3(0.77,0.30,1.6),Color("#f8f4e7"))
    for side in [-1.0,1.0]:
        _box(_van,Vector3(0,0.90,side*0.835),Vector3(3.82,0.15,0.026),Color("#a84236"))
        var label := Label3D.new()
        label.text = "AMBULANCE"
        label.position = Vector3(0.54,1.37,side * 0.83)
        label.rotation.y = 0.0 if side > 0.0 else PI
        label.font_size = 38
        label.pixel_size = 0.005
        label.modulate = Color("#7d332d")
        label.outline_size = 0
        _van.add_child(label)
        for axle in [-1.26,1.17]:
            var wheel := MeshInstance3D.new()
            var tire := CylinderMesh.new()
            tire.height = 0.16
            tire.top_radius = 0.31
            tire.bottom_radius = 0.31
            tire.radial_segments = 10
            wheel.mesh = tire
            wheel.position = Vector3(axle,0.34,side*0.78)
            wheel.rotation.x = PI*0.5
            wheel.material_override = _paint(Color("#19232b"))
            _van.add_child(wheel)
    _lamp_left = _box(_van,Vector3(-0.17,1.74,-0.32),Vector3(0.31,0.13,0.38),Color("#ff7352"),true)
    _lamp_right = _box(_van,Vector3(-0.17,1.74,0.32),Vector3(0.31,0.13,0.38),Color("#69c6ff"),true)
    _hide_van()

func _attach_shape(body: Node3D, shape: Shape3D, y: float) -> void:
    var collision := CollisionShape3D.new()
    collision.position.y = y
    collision.shape = shape
    body.add_child(collision)

func _paint(color: Color, lit: bool = false) -> StandardMaterial3D:
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    if lit:
        mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    return mat

func _box(parent: Node3D, at: Vector3, size: Vector3, color: Color, lit: bool = false) -> MeshInstance3D:
    var visual := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    visual.mesh = mesh
    visual.position = at
    visual.material_override = _paint(color,lit)
    parent.add_child(visual)
    return visual
