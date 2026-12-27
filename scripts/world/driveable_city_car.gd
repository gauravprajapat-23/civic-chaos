class_name CivicDriveableCityCar
extends CharacterBody3D
## Player-only pilot vehicle. It never takes control of a traffic agent.
const ENTER_DISTANCE := 2.35
const WIDTH := 1.86
const LENGTH := 3.88
const BODY_CENTER := Vector3(0, 1.015, 0)
const STAND_OFF := 1.63
var speed_mps: float = 0.0
var _steer: float = 0.0
var _driver: Node3D
var _seat_avatar: Node3D
var _wheel: Node3D
var _wheels: Array[Node3D] = []
var _front_knuckles: Array[Node3D] = []
var _door_prompt: Label3D
var _shape: BoxShape3D
var _mount_blend := 1.0

func _ready() -> void:
    collision_layer = 4 | 16
    collision_mask = 1 | 2 | 4 | 8 | 32
    add_to_group("civic_driveable_cars")
    _shape = BoxShape3D.new()
    _shape.size = Vector3(WIDTH, 1.77, LENGTH)
    var body := CollisionShape3D.new()
    body.name = "CollisionShape3D"
    body.shape = _shape
    body.position = BODY_CENTER
    add_child(body)
    var paint := _paint(Color("#188985"))
    var dark := _paint(Color("#233138"))
    var clear := _paint(Color(0.27, 0.56, 0.64, 0.32))
    var lamps := _paint(Color("#fff0b9"))
    var tail := _paint(Color("#f14a49"))
    _box("Chassis", Vector3(0,0.51,0), Vector3(1.82,0.47,3.77), paint)
    _box("FrontHood", Vector3(0,0.81,-1.30), Vector3(1.80,0.24,1.17), paint)
    _box("RearDeck", Vector3(0,0.82,1.38), Vector3(1.80,0.25,0.97), paint)
    _box("FrontBumper", Vector3(0,0.39,-1.89), Vector3(1.79,0.19,0.17), dark)
    _box("RearBumper", Vector3(0,0.39,1.89), Vector3(1.79,0.19,0.17), dark)
    _box("Roof", Vector3(0,1.84,0.07), Vector3(1.71,0.12,2.05), paint)
    _box("Windshield", Vector3(0,1.29,-0.90), Vector3(1.68,0.99,0.04), clear)
    _box("RearWindow", Vector3(0,1.29,1.02), Vector3(1.68,0.99,0.04),clear)
    for side in [-1.0,1.0]:
        _box("Sill", Vector3(side*0.89,0.71,0.06), Vector3(0.10,0.56,2.04),paint)
        _box("SideWindow", Vector3(side*0.85,1.36,0.06), Vector3(0.03,0.79,1.99),clear)
        for z in [-0.91,0.26,1.02]:
            _box("Pillar", Vector3(side*0.85,1.35,z), Vector3(0.11,1.01,0.075),paint)
        _box("Headlamp",Vector3(side*0.63,0.70,-1.90),Vector3(0.35,0.13,0.05),lamps)
        _box("Taillamp",Vector3(side*0.63,0.70,1.90),Vector3(0.35,0.13,0.05),tail)
        for axle in [-1.15,1.17]:
            var knuckle := Node3D.new()
            knuckle.position = Vector3(side*0.86,0.35,axle)
            add_child(knuckle)
            var spinner := Node3D.new()
            knuckle.add_child(spinner)
            var tire := MeshInstance3D.new()
            var tire_mesh := CylinderMesh.new()
            tire_mesh.top_radius = 0.35
            tire_mesh.bottom_radius = 0.35
            tire_mesh.height = 0.23
            tire_mesh.radial_segments = 14
            tire.mesh = tire_mesh
            tire.rotation.z = PI * 0.5
            tire.material_override = dark
            spinner.add_child(tire)
            var hub := _box("Hub",Vector3(side*0.117,0,0),Vector3(0.035,0.29,0.29),lamps)
            hub.reparent(spinner,false)
            _wheels.append(spinner)
            if axle < 0.0:
                _front_knuckles.append(knuckle)
    _box("DriverSeat",Vector3(0.40,0.66,0.35),Vector3(0.45,0.21,0.52),dark)
    _box("SeatBack",Vector3(0.40,0.97,0.57),Vector3(0.46,0.67,0.10),dark)
    var steering := MeshInstance3D.new()
    var rim := TorusMesh.new()
    rim.inner_radius = 0.15
    rim.outer_radius = 0.176
    steering.mesh = rim
    steering.material_override = dark
    steering.position = Vector3(0.40,1.22,-0.30)
    steering.rotation.x = PI * 0.5
    add_child(steering)
    _wheel = steering
    _door_prompt = Label3D.new()
    _door_prompt.text = "PRACTICE CAR • E / USE"
    _door_prompt.font_size = 25
    _door_prompt.pixel_size = 0.008
    _door_prompt.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    _door_prompt.position.y = 2.22
    _door_prompt.visibility_range_end = 12.0
    add_child(_door_prompt)

func _paint(color: Color) -> StandardMaterial3D:
    var surface := StandardMaterial3D.new()
    surface.albedo_color = color
    if color.a < 1.0:
        surface.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    return surface

func _box(label: String, at: Vector3, dimensions: Vector3, surface: Material) -> MeshInstance3D:
    var part := MeshInstance3D.new()
    part.name = label
    part.position = at
    var box := BoxMesh.new()
    box.size = dimensions
    part.mesh = box
    part.material_override = surface
    add_child(part)
    return part

func interact(actor: Node3D) -> void:
    if actor.has_method("enter_city_car"):
        actor.call("enter_city_car", self)

func has_driver() -> bool:
    return is_instance_valid(_driver)

func can_enter(actor: CollisionObject3D) -> bool:
    if has_driver() or global_position.distance_to(actor.global_position) > ENTER_DISTANCE:
        return false
    var local := to_local(actor.global_position)
    if absf(local.x) < WIDTH * 0.5 or absf(local.z) > 1.30 or absf(local.y) > 0.45:
        return false
    var ray := PhysicsRayQueryParameters3D.create(actor.global_position+Vector3.UP*1.12,
        to_global(Vector3(signf(local.x)*0.82,1.12,0.12)), 1 | 4 | 8 | 32, [actor.get_rid(),get_rid()])
    return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func seat_driver(actor: Node3D, appearance: Node3D) -> bool:
    if has_driver() or appearance == null or not appearance.has_node("Head/Face"):
        return false
    _seat_avatar = appearance.duplicate(0) as Node3D
    _seat_avatar.name = "SeatedPlayer"
    _seat_avatar.transform = Transform3D(Basis.IDENTITY,Vector3(0.40,0.82,0.28))
    _seat_avatar.visible = true
    add_child(_seat_avatar)
    _driver = actor
    _door_prompt.hide()
    _mount_blend = 0.0
    _pose_driver(0.0)
    return true

func unseat_driver() -> void:
    if is_instance_valid(_seat_avatar):
        remove_child(_seat_avatar)
        _seat_avatar.queue_free()
    _seat_avatar = null
    _driver = null
    _door_prompt.show()
    speed_mps = 0.0

func _pose_driver(delta: float) -> void:
    if not is_instance_valid(_seat_avatar):
        return
    _mount_blend = minf(1.0,_mount_blend+delta*5.0)
    var torso := _seat_avatar.get_node("Torso") as Node3D
    torso.rotation.x = lerpf(-0.17,0.04,_mount_blend)
    var head := _seat_avatar.get_node("Head") as Node3D
    head.rotation.y = _steer * -0.16
    for side in [-1.0,1.0]:
        var prefix := "Left" if side < 0.0 else "Right"
        var arm := _seat_avatar.get_node(prefix+"Arm") as Node3D
        var leg := _seat_avatar.get_node(prefix+"Leg") as Node3D
        arm.rotation = Vector3(1.48+_steer*side*0.18, side*0.37, 0)
        leg.rotation = Vector3(1.13+side*0.04,0,0)
    _wheel.rotation.z = -_steer * 0.62

## Verify the actual swept orientation and tyre support before each motion.
## Only the dedicated player car pays for these bounded queries; NPC traffic
## still uses its existing fixed-step lane and footprint simulation.
const TYRE_X := 0.86
const FRONT_AXLE_Z := -1.15
const REAR_AXLE_Z := 1.17
const MAX_STEP_HEIGHT := 0.23
const TURN_CORNER_SAMPLE_M := 0.035
const TRAVEL_SUPPORT_SAMPLE_M := 0.25
const MAX_SWEEP_SAMPLES := 64

func _supported_ground(at: Vector3, heading: Basis) -> Vector3:
    var centre := ground_at(at)
    if not centre.is_finite():
        return Vector3.INF
    for x in [-TYRE_X, TYRE_X]:
        for z in [FRONT_AXLE_Z, REAR_AXLE_Z]:
            var wheel_at := centre + heading * Vector3(x, 0.0, z)
            var wheel_ground := ground_at(wheel_at)
            if not wheel_ground.is_finite() or absf(wheel_ground.y - centre.y) > MAX_STEP_HEIGHT:
                return Vector3.INF
    return centre

func _try_turn(yaw: float) -> void:
    if is_zero_approx(yaw):
        return
    var corner_radius := Vector2(WIDTH * 0.5, LENGTH * 0.5).length()
    var samples := maxi(1, int(ceil(absf(yaw) * corner_radius / TURN_CORNER_SAMPLE_M)))
    if samples > MAX_SWEEP_SAMPLES:
        return # Reject an unbounded hitch instead of skipping angular collision coverage.
    var original := global_basis
    var probe := PhysicsShapeQueryParameters3D.new()
    probe.shape = _shape
    probe.collision_mask = collision_mask
    probe.exclude = [get_rid()]
    var turned := original
    for step in range(1, samples + 1):
        turned = original.rotated(Vector3.UP, yaw * float(step) / float(samples)).orthonormalized()
        probe.transform = Transform3D(turned, global_position + BODY_CENTER)
        if not get_world_3d().direct_space_state.intersect_shape(probe, 1).is_empty():
            return
        if not _supported_ground(global_position, turned).is_finite():
            return
    global_basis = turned

func _travel_support(shift: Vector3) -> Vector3:
    var samples := maxi(1, int(ceil(shift.length() / TRAVEL_SUPPORT_SAMPLE_M)))
    if samples > MAX_SWEEP_SAMPLES:
        return Vector3.INF
    var previous_y := global_position.y
    var support := Vector3.INF
    for step in range(1, samples + 1):
        var at := global_position + shift * float(step) / float(samples)
        at.y = previous_y
        support = _supported_ground(at, global_basis)
        if not support.is_finite() or absf(support.y - previous_y) > MAX_STEP_HEIGHT:
            return Vector3.INF
        previous_y = support.y
    if absf(support.y - global_position.y) > MAX_STEP_HEIGHT:
        return Vector3.INF
    return support

func advance(delta: float, steer: float, throttle: float, brake: bool, boost: bool) -> void:
    if not has_driver() or not is_finite(delta) or delta <= 0.0 or not is_finite(steer) or not is_finite(throttle):
        return
    steer = clampf(steer, -1.0, 1.0)
    throttle = clampf(throttle, -1.0, 1.0)
    var target := throttle * ((10.5 if boost else 9.0) if throttle > 0.0 else 2.8)
    var accel := 13.0 if brake else (2.7 if is_zero_approx(throttle) else 4.9)
    speed_mps = move_toward(speed_mps, 0.0 if brake else target, accel * delta)
    _steer = move_toward(_steer, steer, delta * 8.0)
    if absf(speed_mps) > 0.02:
        var yaw := -_steer * signf(speed_mps) * minf(1.0, absf(speed_mps) * 0.42) * delta * 1.70
        _try_turn(yaw)
        var shift := -global_basis.z * speed_mps * delta
        var support := _travel_support(shift)
        if support.is_finite():
            var before := global_position
            var contact := move_and_collide(Vector3(shift.x, support.y - before.y, shift.z))
            var accepted := Vector2(global_position.x - before.x, global_position.z - before.z).length() * signf(speed_mps)
            for tire in _wheels:
                tire.rotate_x(accepted / 0.35)
            if contact != null:
                speed_mps = 0.0
        else:
            speed_mps = 0.0
    for front in _front_knuckles:
        front.rotation.y = -_steer * 0.38
    _pose_driver(delta)

func ground_at(at: Vector3) -> Vector3:
    var ray := PhysicsRayQueryParameters3D.create(at+Vector3.UP*0.54,at+Vector3.DOWN*0.55,1,[get_rid()])
    var hit := get_world_3d().direct_space_state.intersect_ray(ray)
    if hit.is_empty() or (hit["normal"] as Vector3).y < 0.80:
        return Vector3.INF
    return (hit["position"] as Vector3) + Vector3.UP*0.035
