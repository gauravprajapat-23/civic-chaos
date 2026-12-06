extends SceneTree
## Exercise the actual mounted body through touch input, and keep NPC
## interpolation, braking, wheel distance and static collision in sync.

class MotionProbe extends Node:
    var accepted: float = -1.0
    var braking: bool = false
    func update_motion_visuals(distance: float, _yaw: float) -> void:
        accepted = distance
    func set_braking(active: bool) -> void:
        braking = active

var checks: int = 0
var failures: int = 0

func _initialize() -> void:
    call_deferred("_run")

func _check(value: bool, reason: String) -> void:
    checks += 1
    if not value:
        failures += 1
        push_error(reason)

func _frames(count: int) -> void:
    for i in range(count):
        await physics_frame

func _touch(index: int, point: Vector2, down: bool) -> void:
    var event := InputEventScreenTouch.new()
    event.index = index
    event.position = point
    event.pressed = down
    root.push_input(event, true)

func _drag(index: int, point: Vector2) -> void:
    var event := InputEventScreenDrag.new()
    event.index = index
    event.position = point
    root.push_input(event, true)

func _floor() -> void:
    var body := StaticBody3D.new()
    body.position = Vector3(0.0, -0.12, 0.0)
    var collider := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = Vector3(96.0, 0.24, 96.0)
    collider.shape = box
    body.add_child(collider)
    root.add_child(body)

func _run() -> void:
    _check(absf(CivicPlayerController.bike_steering_delta(1, 14, 1)) * 14 <=
        CivicPlayerController.BIKE_MAX_LATERAL_ACCEL_MPS2 + 0.001, "full boost exceeds traction bound")
    _check(absf(CivicPlayerController.bike_steering_delta(1, 0.201, 1)) < 0.001,
        "crawl threshold still snaps to full steer")
    _check(CivicPlayerController.bike_steering_delta(1, -2, 0.1) > 0.0,
        "reverse steer sign incorrect")
    _check(CivicPlayerController.bike_next_speed(0.08, -1.0, false, false, 1.0 / 60.0) == 0.0,
        "reverse should enter zero first")
    _check(CivicPlayerController.bike_next_speed(-0.08, 1.0, false, false, 1.0 / 60.0) == 0.0,
        "forward from backing up should enter zero first")
    _check(CivicPlayerController.bike_next_speed(8.0, 0.25, false, false, 0.1) > 7.6,
        "reducing touch throttle shouldn't behave like emergency braking")

    # Main normally registers these. This isolated touch fixture uses the
    # actual player scene without starting unrelated world/traffic services.
    for action in ["look_left", "look_right", "look_up", "look_down"]:
        if not InputMap.has_action(action):
            InputMap.add_action(action)
    _floor()
    var bike := CivicRideableBike.new()
    bike.position = Vector3(0.0, 0.10, 1.0)
    root.add_child(bike)
    var player := (load("res://scenes/player/player_root.tscn") as PackedScene).instantiate() as CivicPlayerController
    player.position = Vector3(-1.8, 0.12, 1.0)
    root.add_child(player)
    var touch := CivicTouchControls.new()
    root.add_child(touch)
    touch._apply_plan(CivicTouchLayout.joystick_plan(root.get_visible_rect().size, Rect2()), true)
    var brake := touch.buttons["jump"] as TouchScreenButton
    brake.visibility_mode = TouchScreenButton.VISIBILITY_ALWAYS
    await _frames(4)
    var mounted := player.mount_bike(bike)
    _check(mounted, "couldn't mount the actual bike for touch test")
    if mounted:
        touch.set_riding(true)
        var center := touch.joystick.position
        var radius: float = touch.joystick.radius
        _touch(0, center, true)
        _drag(0, center + Vector2(0.0, -radius))
        await _frames(65)
        _check(player._bike_speed > 5.0 and player.position.z < -1.5,
            "touch throttle didn't produce real rider/vehicle movement")
        var before: float = player._bike_heading
        _drag(0, center + Vector2(radius * 0.75, -radius * 0.75))
        await _frames(30)
        var yaw: float = angle_difference(before, player._bike_heading)
        _check(yaw < -0.12 and yaw > -0.7 and player.position.x > 0.25,
            "diagonal thumbstick didn't produce a bounded right bend")
        var brake_position: Vector2 = (touch._rects["jump"] as Rect2).get_center()
        _touch(1, brake_position, true)
        await _frames(2)
        _check(Input.is_action_pressed("jump"), "headless touch brake button didn't send its mapped action")
        await _frames(55)
        _check(absf(player._bike_speed) < 0.20, "touch brake should override held acceleration")
        _touch(0, center, false)
        _touch(1, brake_position, false)
        _touch(2, center, true)
        _drag(2, center + Vector2(0.0, radius))
        await _frames(24)
        _check(player._bike_speed < -0.5, "touch down should back up after stopping")
        _touch(2, center, false)
    touch.queue_free()
    player.queue_free()
    bike.queue_free()
    await _frames(2)

    var graph := CivicRoadGraph.new()
    var a := CivicLaneData.new()
    a.lane_id = 11
    a.centerline = PackedVector3Array([Vector3(-20, 0, -3), Vector3(0, 0, -3)])
    a.next_lane_ids = PackedInt32Array([12])
    var b := CivicLaneData.new()
    b.lane_id = 12
    b.centerline = PackedVector3Array([Vector3(0, 0, -3), Vector3(0, 0, 15)])
    graph.add_lane(a)
    graph.add_lane(b)
    var car := (load("res://scenes/traffic/vehicle_agent.tscn") as PackedScene).instantiate() as CivicVehicleAgent
    root.add_child(car)
    _check(car.configure(graph, PackedInt32Array([11, 12]), CivicVehicleProfile.new()),
        "real traffic car should accept existing connected roads")
    var smoothed := car._sample_route_pose(0, a.length_m())["tangent"] as Vector3
    var next_sample := car._sample_route_pose(1, 0.0)["tangent"] as Vector3
    _check(absf(smoothed.x) > 0.6 and absf(smoothed.z) > 0.6 and smoothed.is_equal_approx(next_sample),
        "intersection seam should be continuous and point into the bend")
    var yaw_step: float = 0.0
    var sharpest_speed: float = 0.0
    var maximum_straight: float = 0.0
    for tick in range(335):
        var previous: float = car.rotation.y
        car.advance_fixed(0.05)
        yaw_step = maxf(yaw_step, absf(angle_difference(previous, car.rotation.y)))
        if car.current_route_index == 0 and car.lane_distance_m < 16.0:
            maximum_straight = maxf(maximum_straight, car.speed_mps)
        if absf(car.position.x) < 0.65 and absf(car.position.z + 3.0) < 0.65:
            sharpest_speed = maxf(sharpest_speed, car.speed_mps)
        if not car.active:
            break
        await physics_frame
    _check(yaw_step > 0.03 and yaw_step < 0.40, "traffic vehicle snap-turned or failed to turn")
    _check(maximum_straight > 7.0 and sharpest_speed < maximum_straight - 1.0,
        "car does not slow for the sharp bend")
    _check(not car.active and car.position.is_equal_approx(Vector3(0, 0, 15)),
        "smoothed car didn't finish at exact authoritative route endpoint")
    car.queue_free()
    await _frames(1)

    var terminal := CivicVehicleAgent.new()
    var probe := MotionProbe.new()
    probe.name = "DetailVisuals"
    terminal.add_child(probe)
    root.add_child(terminal)
    _check(terminal.configure(graph, PackedInt32Array([12]), CivicVehicleProfile.new()),
        "terminal instrumentation failed to configure")
    terminal.lane_distance_m = b.length_m() - 0.03
    terminal.speed_mps = 5.0
    terminal._place_on_lane()
    terminal.advance_fixed(0.10)
    _check(not terminal.active and absf(probe.accepted - 0.03) < 0.0001 and probe.braking,
        "wheels/feedback used requested distance instead of accepted distance at route completion")
    terminal.queue_free()
    print("CIVIC_VEHICLE_MOTION: ", checks, " checks; ", failures, " failures")
    quit(0 if failures == 0 else 1)
