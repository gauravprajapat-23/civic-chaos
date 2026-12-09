extends SceneTree
## Standalone art and controller compatibility check; no traffic spawning or live variants.
const Builder = preload("res://scripts/world/junction_builder.gd")
const CityNetwork = preload("res://scripts/world/city_network_definition.gd")
const CityRoad = preload("res://scripts/world/city_road_layout.gd")
const Neighborhood = preload("res://scenes/world/neighborhood.tscn")
const Vehicle = preload("res://scripts/traffic/vehicle_agent.gd")
const Profile = preload("res://scripts/traffic/vehicle_profile.gd")
const Graph = preload("res://scripts/traffic/road_graph.gd")
const Lane = preload("res://scripts/traffic/lane_data.gd")
const DT := 0.05
const VEHICLES := [
    {
        "id": "auto-rickshaw",
        "scene": "res://scenes/traffic/market_auto_rickshaw_agent.tscn",
        "minimum_size": Vector3(1.15, 1.6, 2.40),
        "maximum_size": Vector3(1.52, 1.95, 2.90),
        "wheel_radius": 0.245,
        "wheels": {
            "FrontSteer/Wheel": Vector3(0.0, 0.245, -1.07),
            "RearLeftWheel": Vector3(-0.53, 0.245, 0.76),
            "RearRightWheel": Vector3(0.53, 0.245, 0.76),
        },
    },
    {
        "id": "delivery van",
        "scene": "res://scenes/traffic/market_delivery_van_agent.tscn",
        "minimum_size": Vector3(1.60, 1.75, 3.65),
        "maximum_size": Vector3(2.12, 2.15, 4.10),
        "wheel_radius": 0.305,
        "wheels": {
            "Wheel_L_Front": Vector3(-0.718, 0.305, -1.14),
            "Wheel_R_Front": Vector3(0.718, 0.305, -1.14),
            "Wheel_L_Rear": Vector3(-0.718, 0.305, 1.16),
            "Wheel_R_Rear": Vector3(0.718, 0.305, 1.16),
        },
    },
]

var failures: int = 0
var checks: int = 0


func _initialize() -> void:
    call_deferred("_run")


func _run() -> void:
    var district := Neighborhood.instantiate() as Node3D
    root.add_child(district)
    var city_graph: CivicRoadGraph = Builder.make_city_graph()
    var incoming := _city_lane("2:1", "2:2")
    var turn_lanes := [_city_lane("2:2", "1:2"), _city_lane("2:2", "3:2")]
    var braking_graph := _straight_graph()

    for specification: Dictionary in VEHICLES:
        var art := load(specification["scene"]) as PackedScene
        var label: String = specification["id"]
        _check(art != null, "%s scene exists" % label)
        if art == null:
            continue
        var driver := art.instantiate() as CivicVehicleAgent
        driver.feedback_enabled = false
        root.add_child(driver)
        var model := driver.get_node("DetailVisuals") as Node3D
        var envelope := _bounds(model, model)
        _check_envelope(specification, model, envelope)
        model.call("advance_wheels", float(specification["wheel_radius"]) * PI * 0.5, 0.2)
        for path: String in specification["wheels"]:
            var wheel := model.get_node(path) as Node3D
            var local_basis := model.global_basis.inverse() * wheel.global_basis
            var yaw := 0.2 if path.contains("Front") else 0.0
            var expected := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -PI * 0.5)
            _check(local_basis.is_equal_approx(expected), "%s steers and rolls %s" % [label, path])
        if envelope.has_volume():
            _check_footprint(driver, envelope, label)
            # Let static neighborhood/fixture shapes synchronize before any queries.
            await physics_frame
            await physics_frame
            for target: int in turn_lanes:
                _check_turn(driver, city_graph, incoming, target, envelope, label)
            for initial_speed in [4.0, 8.0]:
                _check_braking(driver, braking_graph, initial_speed, label)
            await _check_obstacles(driver, braking_graph, label)
        driver.free()

    district.free()
    print("Market vehicle bodies: %d checks, %d failures" % [checks, failures])
    if failures == 0:
        print("CIVIC_CHAOS_MARKET_VEHICLE_BODIES_PASS")
    quit(0 if failures == 0 else 1)


func _check_envelope(spec: Dictionary, model: Node3D, envelope: AABB) -> void:
    var label: String = spec["id"]
    var minimum: Vector3 = spec["minimum_size"]
    var maximum: Vector3 = spec["maximum_size"]
    _check(envelope.has_volume() and envelope.size.min(maximum) == envelope.size
        and envelope.size.max(minimum) == envelope.size,
        "%s visual envelope within size budget: %s" % [label, envelope])
    _check(absf(envelope.position.y) <= 0.025,
        "%s visual root at tire contact height (actual Y %.3f)" % [label, envelope.position.y])
    _check(absf(envelope.get_center().x) <= 0.08, "%s has centered lateral footprint" % label)
    _check(not model is CollisionObject3D
        and model.find_children("*", "CollisionObject3D", true, false).is_empty(),
        "%s standalone art does not create authority or collision bodies" % label)
    var sockets: Dictionary = spec["wheels"]
    for path: String in sockets:
        var wheel := model.get_node_or_null(path) as Node3D
        _check(wheel != null, "%s has wheel node %s" % [label, path])
        if wheel == null:
            continue
        var center := model.to_local(wheel.global_position)
        var expected: Vector3 = sockets[path]
        _check(center.distance_to(expected) <= 0.03,
            "%s %s axle center %s differs from %s" % [label, path, center, expected])
        var tire := _bounds(model, wheel)
        _check(tire.has_volume() and absf(tire.position.y) <= 0.025
            and absf(tire.size.y - 2.0 * float(spec["wheel_radius"])) <= 0.035
            and absf(tire.size.z - tire.size.y) <= 0.055 and tire.size.x < tire.size.y * 0.85,
            "%s %s tire contacts level pavement and rolls about X: %s" % [label, path, tire])


func _bounds(model: Node3D, branch: Node3D) -> AABB:
    var meshes := branch.find_children("*", "MeshInstance3D", true, false)
    if branch is MeshInstance3D:
        meshes.push_front(branch)
    var bounds := AABB()
    for node: MeshInstance3D in meshes:
        if node.mesh == null:
            continue
        var transform := model.global_transform.affine_inverse() * node.global_transform
        var transformed := transform * node.get_aabb()
        bounds = bounds.merge(transformed) if bounds.has_volume() else transformed
    return bounds


func _check_footprint(driver: CivicVehicleAgent, envelope: AABB, label: String) -> void:
    var collider := driver.get_node("CollisionBody/CollisionShape3D") as CollisionShape3D
    var size := (collider.shape as BoxShape3D).size
    var box := AABB(collider.position - size * 0.5, size)
    for axis in [Vector3.AXIS_X, Vector3.AXIS_Z]:
        _check(box.position[axis] <= envelope.position[axis] and box.end[axis] >= envelope.end[axis]
            and box.size[axis] - envelope.size[axis] < 0.03, "%s collider fits horizontal silhouette" % label)
    _check(is_equal_approx(box.position.y, 0.08) and absf(box.end.y - envelope.end.y) < 0.02,
        "%s footprint clears pavement and reaches roof" % label)


func _check_obstacles(driver: CivicVehicleAgent, graph: CivicRoadGraph, label: String) -> void:
    var reasons := {1: "world_collider", 2: "player", 4: "lead_vehicle", 8: "pedestrian"}
    var rear_path := "RearLeftWheel" if label == "auto-rickshaw" else "Wheel_L_Rear"
    var wheel := driver.get_node("DetailVisuals/" + rear_path) as Node3D
    var collider := driver.get_node("CollisionBody/CollisionShape3D") as CollisionShape3D
    var front_extent := (collider.shape as BoxShape3D).size.z * 0.5 - collider.position.z
    for layer: int in reasons:
        var obstacle := StaticBody3D.new()
        obstacle.collision_layer = layer
        obstacle.collision_mask = 0
        obstacle.position = Vector3(300, 0.8, -8)
        var collision := CollisionShape3D.new()
        var shape := BoxShape3D.new()
        shape.size = Vector3(0.6, 1.6, 0.6)
        collision.shape = shape
        obstacle.add_child(collision)
        root.add_child(obstacle)
        await physics_frame
        await physics_frame
        driver.configure(graph, PackedInt32Array([1]), Profile.new())
        driver.stop_requested = false
        for step in range(180):
            driver.advance_fixed(DT)
            if not driver.last_physics_hold_reason.is_empty():
                break
        var stopped := driver.lane_distance_m
        _check(driver.last_physics_hold_reason == reasons[layer] and is_zero_approx(driver.speed_mps)
            and stopped > 0 and stopped < 8.0, "%s stops on approach to %s" % [label, reasons[layer]])
        # Smaller acceleration steps can approach closer than the initial swept step.
        for step in range(60):
            driver.advance_fixed(DT)
        stopped = driver.lane_distance_m
        var clearance := 8.0 - shape.size.z * 0.5 - stopped - front_extent
        var required := Vehicle.HUMAN_BUFFER_M if layer in [2, 8] else 0.0
        _check(clearance >= required - 0.01 and clearance < required + 0.10,
            "%s settled clearance %.3f for %s" % [label, clearance, reasons[layer]])
        var held_wheel := wheel.basis
        for step in range(8):
            driver.advance_fixed(DT)
        _check(is_equal_approx(driver.lane_distance_m, stopped) and wheel.basis.is_equal_approx(held_wheel),
            "%s holds position and wheels at obstacle" % label)
        obstacle.free()
        await physics_frame
        driver.advance_fixed(DT)
        _check(driver.lane_distance_m > stopped and not wheel.basis.is_equal_approx(held_wheel),
            "%s resumes movement and wheel roll on clearance" % label)


func _city_lane(origin: String, destination: String) -> int:
    for street: Dictionary in CityNetwork.roads():
        if street["from_node"] == origin and street["to_node"] == destination:
            return street["lane_forward"]
        if street["to_node"] == origin and street["from_node"] == destination:
            return street["lane_reverse"]
    return -1


func _check_turn(driver: CivicVehicleAgent, graph: CivicRoadGraph, incoming: int,
        outgoing: int, envelope: AABB, label: String) -> void:
    var ready := driver.configure(graph, PackedInt32Array([incoming, outgoing]), Profile.new())
    _check(ready, "%s uses legal Market Chowk turn %d -> %d" % [label, incoming, outgoing])
    if not ready:
        return
    var max_rotation := 0.0
    var clear := true
    var pavement_margin := INF
    var reached := false
    var initial := driver.rotation.y
    for step in range(360):
        driver.advance_fixed(DT)
        if not driver.last_physics_hold_reason.is_empty():
            clear = false
            break
        if driver.global_position.length() < 9.0:
            pavement_margin = minf(pavement_margin,
                _pavement_margin(driver.global_transform, envelope))
        max_rotation = maxf(max_rotation, absf(wrapf(driver.rotation.y - initial, -PI, PI)))
        if driver.current_route_index == 1 and driver.lane_distance_m >= 10.0:
            reached = true
            break
    _check(reached and max_rotation > deg_to_rad(65.0),
        "%s completes real controller turn %d -> %d" % [label, incoming, outgoing])
    _check(clear and is_finite(pavement_margin) and pavement_margin >= 0.0,
        "%s measured footprint clears paving and street props through turn %d -> %d (%s)"
        % [label, incoming, outgoing, driver.last_physics_blocker])
    print("%s turn %d -> %d: minimum paved margin %.3f m" % [label, incoming, outgoing, pavement_margin])


func _pavement_margin(pose: Transform3D, envelope: AABB) -> float:
    var road_half: float = CityRoad.ROAD_WIDTH_M * 0.5
    var center := envelope.get_center()
    var margin := INF
    for x in [envelope.position.x, center.x, envelope.end.x]:
        for z in [envelope.position.z, center.z, envelope.end.z]:
            var world: Vector3 = pose * Vector3(x, 0.0, z)
            margin = minf(margin, road_half - minf(absf(world.x), absf(world.z)))
    return margin


func _straight_graph() -> CivicRoadGraph:
    var graph := Graph.new()
    var lane := Lane.new()
    lane.lane_id = 1
    lane.centerline = PackedVector3Array([Vector3(300, 0, 0), Vector3(300, 0, -100)])
    graph.add_lane(lane)
    return graph


func _check_braking(driver: CivicVehicleAgent, graph: CivicRoadGraph, initial_speed: float,
        label: String) -> void:
    var profile := Profile.new()
    profile.maximum_speed_mps = initial_speed
    var ready := driver.configure(graph, PackedInt32Array([1]), profile)
    _check(ready, "%s configures isolated braking run" % label)
    if not ready:
        return
    for step in range(100):
        driver.advance_fixed(DT)
        if is_equal_approx(driver.speed_mps, initial_speed):
            break
    _check(is_equal_approx(driver.speed_mps, initial_speed), "%s reaches %.1f m/s before braking"
        % [label, initial_speed])
    var before := driver.lane_distance_m
    driver.stop_requested = true
    for step in range(100):
        driver.advance_fixed(DT)
        if driver.speed_mps <= 0.001:
            break
    var stop_distance := driver.lane_distance_m - before
    var expected := initial_speed * initial_speed / (2.0 * profile.braking_mps2)
    _check(driver.speed_mps <= 0.001 and absf(stop_distance - expected) < 0.10,
        "%s stops from %.1f m/s within measured %.3f m (expected %.3f m)"
        % [label, initial_speed, stop_distance, expected])
    print("%s braking from %.1f m/s: %.3f m" % [label, initial_speed, stop_distance])
    var stopped := driver.global_position
    for step in range(12):
        driver.advance_fixed(DT)
    _check(driver.global_position.distance_to(stopped) < 0.001, "%s holds its stop" % label)


func _check(condition: bool, why: String) -> void:
    checks += 1
    if not condition:
        failures += 1
        push_error(why)
