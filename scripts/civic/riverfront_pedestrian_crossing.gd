class_name CivicRiverfrontPedestrianCrossing
extends Node3D
## EDU-P02: optional grounded on-foot practice at the existing UNSIGNALIZED
## riverfront zebra. Observation and real continuous crossing are evidence;
## this runtime never changes traffic permission, actors, signals or routes.
signal feedback_changed(message: String)

const South = preload("res://scripts/world/world_005_south_riverfront.gd")
const Marker = preload("res://scripts/civic/riverfront_habit_target.gd")
const NORTHBOUND_RECEIPT := "riverfront_pedestrian:crossed_northbound"
const SOUTHBOUND_RECEIPT := "riverfront_pedestrian:crossed_southbound"
const NORTHBOUND_REASON := "riverfront_pedestrian_safe_crossing_northbound"
const SOUTHBOUND_REASON := "riverfront_pedestrian_safe_crossing_southbound"
const CROSS_X: float = South.PRACTICE_CROSSING.x
const TRACK_X: float = CROSS_X - 0.72 # Measured clear track inside 2.2m zebra.
const ROAD_Z: float = South.PRACTICE_CROSSING.z
const NORTH_Z: float = 199.20
const SOUTH_Z: float = 211.15
const ROAD_HALF: float = South.ROAD_WIDTH * 0.5
const MARK_RADIUS: float = 1.25
const STOP_SECONDS: float = 0.45
const LOOK_SECONDS: float = 0.25
const ATTEMPT_SECONDS: float = 90.0
const MAX_AIR_SECONDS: float = 0.14
const START_APPROACH_M: float = 26.0 # Conservative game-specific 6.5m/s collector gap.
const NEAR_APPROACH_M: float = 8.0
const ZEBRA_CENTER_LIMIT: float = 0.76 # Actual capsule center stays within stripes.
const MAX_REVERSE_M: float = 0.30
const SAFE_CROSSING_SCORE: int = 5

enum Phase { IDLE, OBSERVING, ARMED, CROSSING, ARRIVED, FAILED, COMPLETE }
var phase: Phase = Phase.IDLE
var _actor: CivicPlayerController
var _session: CivicGameplaySession
var _ledger: CivicCityMetrics
var _city: Node3D
var _spawner: CivicTrafficSpawner
var _marks: Dictionary = {}
var _from_side: String = ""
var _elapsed: float = 0.0
var _still: float = 0.0
var _east_look: float = 0.0
var _west_look: float = 0.0
var _east_checked: bool = false
var _west_checked: bool = false
var _last_pos := Vector3.ZERO
var _furthest: float = 0.0
var _arm_progress: float = 0.0
var _walked: float = 0.0
var _near_crossed: bool = false
var _far_crossed: bool = false
var _air: float = 0.0
var _message: String = ""
var _message_time: float = 0.0
var _gap_probe := BoxShape3D.new()
var _walk_probe := BoxShape3D.new()

func configure(city: Node3D, actor: CivicPlayerController, session: CivicGameplaySession, spawner: CivicTrafficSpawner) -> bool:
    if not is_inside_tree() or not is_instance_valid(city) or not is_instance_valid(actor) or not is_instance_valid(session) or not is_instance_valid(spawner) or _actor != null:
        return false
    var riverfront := city.get_node_or_null("Neighborhood/SouthRiverfront")
    if riverfront == null or not riverfront.has_node("CrossingNorthRamp") or not riverfront.has_node("CrossingSouthRamp") or not riverfront.has_node("PracticeZebra_0"):
        return false
    _city = city
    _actor = actor
    _session = session
    _spawner = spawner
    _ledger = session.metrics
    process_mode = Node.PROCESS_MODE_PAUSABLE
    process_physics_priority = 12 # after actual player and riverfront driver practice.
    _walk_probe.size = Vector3(0.72,1.55,0.72)
    _make_mark("north",Vector3(TRACK_X,0.12,NORTH_Z))
    _make_mark("south",Vector3(TRACK_X,0.12,SOUTH_Z))
    _refresh_marks()
    return true

func _make_mark(side: String, at: Vector3) -> void:
    var mark := Marker.new() as CivicRiverfrontHabitTarget
    mark.name = "NorthCurb" if side == "north" else "SouthCurb"
    mark.position = at
    add_child(mark)
    mark.configure(side,"",Vector3(0.90,0.38,0.78),1.02)
    var mesh := MeshInstance3D.new()
    mesh.name = "CurbPracticeMark"
    var plate := BoxMesh.new()
    plate.size = Vector3(0.88,0.035,0.76)
    mesh.mesh = plate
    mesh.position.y = 0.025
    var paint := StandardMaterial3D.new()
    paint.albedo_color = Color(0.15,0.57,0.68)
    mesh.material_override = paint
    mark.add_child(mesh)
    mark.activated.connect(_on_mark)
    _marks[side] = mark

func _refresh_marks() -> void:
    for side in _marks:
        var mark: CivicRiverfrontHabitTarget = _marks[side]
        if not is_instance_valid(mark):
            continue
        var finished_side: bool = phase == Phase.ARRIVED and side != _from_side
        var start_side: bool = side == _from_side and phase in [Phase.OBSERVING,Phase.ARMED,Phase.CROSSING]
        if finished_side:
            mark.label.text = "SAFE CURB • USE TO FINISH"
        elif start_side:
            mark.label.text = "STOP • LOOK BOTH WAYS" if phase == Phase.OBSERVING else "CROSSING PRACTICE"
        else:
            mark.label.text = "%s CURB • E / USE" % side.to_upper()

func _world_mark(side: String) -> Vector3:
    return (_marks[side] as Node3D).global_position

func _other_side() -> String:
    return "south" if _from_side == "north" else "north"

func _sign() -> float:
    return 1.0 if _from_side == "north" else -1.0

func _progress(at: Vector3) -> float:
    return (at.z-_world_mark(_from_side).z)*_sign()

func _length() -> float:
    return absf(NORTH_Z-SOUTH_Z)

func _center_local(at: Vector3) -> Vector3:
    return to_local(at)

func _on_foot() -> bool:
    return is_instance_valid(_actor) and not is_instance_valid(_actor.ridden_bike) and not is_instance_valid(_actor.city_car)

func _at_mark(side: String) -> bool:
    return _on_foot() and _actor.is_on_floor() and _marks.has(side) and _actor.global_position.distance_to(_world_mark(side)) <= MARK_RADIUS

func _reset_attempt() -> void:
    phase = Phase.IDLE
    _from_side = ""
    _elapsed = 0.0
    _still = 0.0
    _east_look = 0.0
    _west_look = 0.0
    _east_checked = false
    _west_checked = false
    _last_pos = _actor.global_position if is_instance_valid(_actor) else Vector3.ZERO
    _furthest = 0.0
    _arm_progress = 0.0
    _walked = 0.0
    _near_crossed = false
    _far_crossed = false
    _air = 0.0
    _message = ""
    _message_time = 0.0
    _refresh_marks()

func _sync_ledger() -> void:
    if _ledger == _session.metrics:
        return
    # GameplaySession replaces the ledger after a successful checkpoint.
    # Earned direction receipts are retained; incomplete traffic observation
    # is NEVER carried into a different world/traffic instant.
    _ledger = _session.metrics
    _reset_attempt()

func _start(side: String) -> void:
    _reset_attempt()
    _from_side = side
    phase = Phase.OBSERVING
    _refresh_marks()
    _say("Stop on the curb. Look east AND west, then face the marker and use again. Do not enter the road yet.")

func _fail(reason: String) -> void:
    phase = Phase.FAILED
    _refresh_marks()
    _say(reason + " No credit. Reach a clear curb when safe, then use a marker to retry.")

func _on_mark(actor: Node, side: String) -> void:
    if actor != _actor or not is_instance_valid(_session) or not _at_mark(side):
        return
    _sync_ledger()
    if phase in [Phase.IDLE,Phase.FAILED,Phase.COMPLETE]:
        _start(side)
        return
    if phase == Phase.ARRIVED:
        if side == _other_side() and _near_crossed and _far_crossed and _walked >= _length()-_arm_progress-MARK_RADIUS-0.16:
            _complete()
        else:
            _fail("Reach the opposite curb after a continuous safe crossing.")
        return
    if phase != Phase.OBSERVING or side != _from_side:
        if phase == Phase.OBSERVING and side != _from_side:
            _fail("You must observe and cross from the chosen starting curb.")
        return
    var local := _center_local(_actor.global_position)
    if absf(local.x-CROSS_X) > ZEBRA_CENTER_LIMIT or absf(local.z-ROAD_Z) <= ROAD_HALF+0.36:
        _say("Stand inside the marked safe curb, away from road traffic.")
        return
    if _still < STOP_SECONDS or not _east_checked or not _west_checked:
        _say("Stop and actually look both ways before crossing.")
        return
    if not _traffic_clear(true):
        _say("Vehicle or bike in the approach. Wait at the curb, recheck both ways and try again.")
        _clear_observation()
        return
    if not _route_supported():
        _say("The walking route is obstructed. Wait for it to clear; no crossing approval yet.")
        _clear_observation()
        return
    phase = Phase.ARMED
    _last_pos = _actor.global_position
    _arm_progress = _progress(_last_pos)
    _furthest = _arm_progress
    _walked = 0.0
    _refresh_marks()
    _say("In-game gap confirmed. WALK straight on the zebra toward the opposite curb; do not sprint or jump.")

func _clear_observation() -> void:
    _still = 0.0
    _east_look = 0.0
    _west_look = 0.0
    _east_checked = false
    _west_checked = false

func _physics_process(delta: float) -> void:
    if not is_instance_valid(_actor) or not is_instance_valid(_session) or delta <= 0.0:
        return
    _sync_ledger()
    _message_time = maxf(0.0,_message_time-delta)
    if phase in [Phase.IDLE,Phase.FAILED,Phase.COMPLETE]:
        return
    _elapsed += minf(delta,0.25)
    if _elapsed >= ATTEMPT_SECONDS:
        _fail("Practice time expired.")
        return
    if not _on_foot():
        _fail("This lesson is for a walking pedestrian, not a mounted rider.")
        return
    if phase == Phase.OBSERVING:
        if not _at_mark(_from_side):
            _fail("You left the curb before checking both ways and confirming a gap.")
            return
        if Vector2(_actor.velocity.x,_actor.velocity.z).length() > 0.24:
            _clear_observation()
            return
        _still += delta
        if _still >= STOP_SECONDS:
            var forward: Vector3 = -_actor.camera.global_transform.basis.z
            forward.y = 0.0
            if forward.length_squared() > 0.1:
                forward = forward.normalized()
                if forward.x >= 0.68:
                    _east_look += delta
                elif forward.x <= -0.68:
                    _west_look += delta
                _east_checked = _east_look >= LOOK_SECONDS
                _west_checked = _west_look >= LOOK_SECONDS
        return
    if phase == Phase.ARRIVED:
        if not _at_mark(_other_side()):
            _fail("Use the far curb marker before leaving the completed route.")
        return
    _track_walk(delta)

func _track_walk(delta: float) -> void:
    var here: Vector3 = _actor.global_position
    var local := _center_local(here)
    var previous: Vector3 = _last_pos
    var displacement: Vector2 = Vector2(here.x-previous.x,here.z-previous.z)
    _last_pos = here
    var progress: float = _progress(here)
    if displacement.length() > _actor.walk_speed*delta+0.09 or Vector2(_actor.velocity.x,_actor.velocity.z).length() > _actor.walk_speed+0.65:
        _fail("Use a steady normal walk; sprinting or sudden relocation cannot prove a safe crossing.")
        return
    if absf(local.x-CROSS_X) > ZEBRA_CENTER_LIMIT or progress < _furthest-MAX_REVERSE_M or progress > _length()+MARK_RADIUS:
        _fail("Keep the full walking route inside the zebra; a detour or retreat needs a new check.")
        return
    _air = 0.0 if _actor.is_on_floor() else _air+delta
    if _air > MAX_AIR_SECONDS:
        _fail("Keep both feet on the walking surface; jumping is not crossing evidence.")
        return
    _walked += maxf(0.0,(here.z-previous.z)*_sign())
    if phase == Phase.ARMED:
        if not _traffic_clear(true):
            _fail("A vehicle entered the approach before the crossing began.")
            return
        if progress >= _arm_progress+0.30:
            phase = Phase.CROSSING
            _refresh_marks()
    if phase != Phase.CROSSING:
        return
    var far_edge: float = ROAD_Z + ROAD_HALF*_sign()
    if not (_near_crossed and (local.z-far_edge)*_sign() >= 0.36) and not _traffic_clear(false):
        _fail("Traffic is now close to the zebra; the attempted crossing cannot earn a reward.")
        return
    # Actual moving pedestrian/vehicle contact, independent of the player
    # controller's soft pedestrian behavior. Floor is intentionally excluded.
    var nearby := PhysicsShapeQueryParameters3D.new()
    nearby.shape = _walk_probe
    nearby.transform.origin = here + Vector3.UP*0.86
    nearby.collision_mask = 4|8|32
    nearby.exclude = [_actor.get_rid()]
    if not get_world_3d().direct_space_state.intersect_shape(nearby,1).is_empty():
        _fail("Another physical road user is too close to your walking route.")
        return
    for i in range(_actor.get_slide_collision_count()):
        var collider := _actor.get_slide_collision(i).get_collider() as CollisionObject3D
        if is_instance_valid(collider) and (collider.collision_layer & (4|8|32)) != 0:
            _fail("You contacted a vehicle or pedestrian on the crossing.")
            return
    _furthest = maxf(_furthest,progress)
    # Both real edges of the 8m travel surface must be traversed in order.
    var near_z: float = ROAD_Z - ROAD_HALF*_sign()
    var far_z: float = ROAD_Z + ROAD_HALF*_sign()
    if (local.z-near_z)*_sign() >= 0.0:
        _near_crossed = true
    if _near_crossed and (local.z-far_z)*_sign() >= 0.36:
        _far_crossed = true
    if _near_crossed and _far_crossed and _at_mark(_other_side()) and progress >= _length()-MARK_RADIUS:
        phase = Phase.ARRIVED
        _refresh_marks()
        _say("Opposite safe curb reached. Use its marker to verify your actual crossing.")

## Physical world clearance plus authoritative active-traffic positions.
## Does not schedule, stop, reserve, teleport or alter any vehicle.
func _traffic_clear(starting: bool) -> bool:
    if not is_instance_valid(_spawner) or not is_inside_tree():
        return false
    var half: float = START_APPROACH_M if starting else NEAR_APPROACH_M
    _gap_probe.size = Vector3(half*2.0,1.85,South.ROAD_WIDTH+0.10)
    var q := PhysicsShapeQueryParameters3D.new()
    q.shape = _gap_probe
    q.transform.origin = to_global(Vector3(CROSS_X,0.98,ROAD_Z))
    q.collision_mask = 4|32
    q.exclude = [_actor.get_rid()]
    if not get_world_3d().direct_space_state.intersect_shape(q,1).is_empty():
        return false
    for car in _spawner.active_vehicles:
        if not is_instance_valid(car) or not car.active:
            continue
        var p: Vector3 = to_local(car.global_position)
        if absf(p.x-CROSS_X) <= half+2.5 and absf(p.z-ROAD_Z) <= ROAD_HALF+1.0 and absf(p.y) < 1.8:
            return false
    return true

func _route_supported() -> bool:
    if not is_instance_valid(_city) or not is_inside_tree():
        return false
    var state := get_world_3d().direct_space_state
    var total: float = SOUTH_Z-NORTH_Z
    var steps: int = ceili(total/0.25)
    var omit: Array[RID] = [_actor.get_rid()]
    var q := PhysicsShapeQueryParameters3D.new()
    q.shape = _walk_probe
    q.collision_mask = 1|2|4|8|32
    q.exclude = omit
    for i in range(steps+1):
        var at: Vector3 = to_global(Vector3(TRACK_X,0.12,lerpf(NORTH_Z,SOUTH_Z,float(i)/float(steps))))
        var ray := PhysicsRayQueryParameters3D.create(at+Vector3.UP*0.7,at+Vector3.DOWN*0.7,1,omit)
        var ground: Dictionary = state.intersect_ray(ray)
        if ground.is_empty() or (ground["normal"] as Vector3).y<0.8 or absf((ground["position"] as Vector3).y-at.y)>0.30:
            return false
        q.transform.origin = (ground["position"] as Vector3)+Vector3.UP*0.86
        if not state.intersect_shape(q,1).is_empty():
            return false
    # One conservative whole corridor authoritative actor check supplements
    # broadphase; avoids repeated full-tree traversals at every sample.
    var centre: Vector3 = to_global(Vector3(TRACK_X,0.98,(NORTH_Z+SOUTH_Z)*0.5))
    return not CivicParkedVehicleCheckpoint.actual_actor_overlap(_city,Transform3D(Basis.IDENTITY,centre),Vector3(0.72,2.10,total+0.72),omit)

func _complete() -> void:
    var northbound: bool = _from_side == "south"
    var id: String = NORTHBOUND_RECEIPT if northbound else SOUTHBOUND_RECEIPT
    var reason: String = NORTHBOUND_REASON if northbound else SOUTHBOUND_REASON
    var already: bool = _ledger.processed_events.has(id)
    if not already and not _ledger.apply_outcome(id,maxi(_session.tick,_ledger.last_tick),{"safety":SAFE_CROSSING_SCORE},reason):
        _fail("The civic receipt could not be recorded.")
        return
    phase = Phase.COMPLETE
    _refresh_marks()
    _say("Safe crossing complete! %s" % ("Practice replay; your earlier credit is already saved." if already else "+%d Safety. Try the opposite direction next." % SAFE_CROSSING_SCORE))

## A new exercise must not save the active learner in the live carriageway.
## Old saves and normal gameplay outside this exercise retain their contract.
func save_block_reason() -> String:
    if not is_instance_valid(_actor) or phase in [Phase.IDLE,Phase.COMPLETE]:
        return ""
    var local := _center_local(_actor.global_position)
    if absf(local.z-ROAD_Z)<=ROAD_HALF+0.36 and absf(local.x-CROSS_X)<=2.0:
        return "Reach a clear curb before saving the crossing practice. Incomplete observations restart after Continue."
    return ""

func local_feedback() -> String:
    if not _on_foot() or not is_instance_valid(_ledger):
        return ""
    var local := _center_local(_actor.global_position)
    if absf(local.x-CROSS_X)>8.0 or absf(local.z-ROAD_Z)>9.0:
        return ""
    if _message_time>0.0:
        return "ZEBRA PRACTICE | " + _message
    var remaining: int = maxi(0,ceili(ATTEMPT_SECONDS-_elapsed))
    if phase == Phase.OBSERVING:
        return "ZEBRA | STOP %s • LOOK EAST %s • WEST %s • %ds. Face marker & USE when clear." % ["✓" if _still>=STOP_SECONDS else "…","✓" if _east_checked else "…","✓" if _west_checked else "…",remaining]
    if phase in [Phase.ARMED,Phase.CROSSING]:
        return "ZEBRA | Walk straight, keep clear of vehicles • %ds" % remaining
    if phase == Phase.ARRIVED:
        return "ZEBRA | Far curb reached. E / USE to finish your crossing."
    if phase == Phase.FAILED:
        return "ZEBRA | No credit for an unsafe/incomplete attempt. Use a clear curb marker to retry."
    var earned: int = int(_ledger.processed_events.has(NORTHBOUND_RECEIPT)) + int(_ledger.processed_events.has(SOUTHBOUND_RECEIPT))
    return "ZEBRA PRACTICE | %d/2 directions verified. Use a curb marker to practise stop, look, wait and cross." % earned

func _say(message: String) -> void:
    _message = message
    _message_time = 4.0
    feedback_changed.emit("ZEBRA PRACTICE | " + message)
