extends SceneTree
## Playable junction scene, real signal meshes, and real fixed-step NPC cars.
const Scene = preload("res://scenes/world/four_way_junction.tscn")
const District = preload("res://scenes/world/neighborhood.tscn")
const Vehicle = preload("res://scenes/traffic/vehicle_agent.tscn")
const Profile = preload("res://scripts/traffic/vehicle_profile.gd")
const Network = preload("res://scripts/world/city_network_definition.gd")
const JunctionRules = preload("res://scripts/traffic/junction_priority_rules.gd")
const Priority = preload("res://scripts/traffic/outer_intersection_priority.gd")
const WEST := Vector3(-120, 0, 0)
const EAST := Vector3(120, 0, 0)
const LOCAL := Vector3(46, 0, 46)
var failures: int = 0
var checks: int = 0

func _initialize() -> void:
    call_deferred("_run")

func _check(condition: bool, message: String) -> void:
    checks += 1
    if not condition:
        failures += 1
        push_error("WORLD-004: " + message)

func _inbound(graph: CivicRoadGraph, at: Vector3, approach: String) -> CivicLaneData:
    for road in Network.roads():
        for key in ["lane_forward", "lane_reverse"]:
            var lane: CivicLaneData = graph.get_lane(road[key])
            if lane.centerline[-1].distance_to(at) < 0.01 and Priority.approach_for_lane(lane) == approach:
                return lane
    return null

func _finish(spawner: CivicTrafficSpawner, at: Vector3) -> void:
    var graph: CivicRoadGraph = spawner.road_graph
    var main_in: CivicLaneData = _inbound(graph, at, "W")
    var minor_in: CivicLaneData = _inbound(graph, at, "N")
    if main_in == null or minor_in == null:
        _check(false, "local test requires a real crossing")
        return
    var main_car := Vehicle.instantiate() as CivicVehicleAgent
    var minor_car := Vehicle.instantiate() as CivicVehicleAgent
    spawner.add_child(main_car)
    spawner.add_child(minor_car)
    # EW straight ahead; the side-street vehicle crosses it on a turn.
    var main_exit: CivicLaneData = _inbound(graph, at, "E")
    var minor_exit: CivicLaneData = _inbound(graph, at, "S")
    _check(main_car.configure(graph, PackedInt32Array([main_in.lane_id, main_exit.lane_id ^ 1]), Profile.new()), "main route cannot configure")
    _check(minor_car.configure(graph, PackedInt32Array([minor_in.lane_id, minor_exit.lane_id ^ 1]), Profile.new()), "side route cannot configure")
    main_car.physics_obstacle_checks_enabled = true
    minor_car.physics_obstacle_checks_enabled = true
    main_car.lane_distance_m = main_in.length_m() - 10.0
    minor_car.lane_distance_m = minor_in.length_m() - 5.0
    main_car._place_on_lane()
    minor_car._place_on_lane()
    spawner.active_vehicles.assign([minor_car, main_car])
    spawner.spawn_interval_ticks = 10000
    await physics_frame
    await physics_frame
    var minor_at_stop: float = minor_car.lane_distance_m
    var first_stop: Dictionary = spawner.apply_stop_line_observation(minor_car, {"detected": false})
    _check(bool(first_stop.get("detected", false)), "minor approach failed to see an oncoming primary car")
    var primary_commit: int = -1
    var minor_commit: int = -1
    for tick in range(1, 201):
        spawner.advance_fixed(tick, 0.05)
        if tick == 12:
            _check(absf(minor_car.lane_distance_m - minor_at_stop) < 0.02, "side car crossed its yield line before priority traffic")
        var major_in_zone: bool = Priority.occupies(main_car, graph, at)
        var minor_in_zone: bool = Priority.occupies(minor_car, graph, at)
        if primary_commit < 0 and major_in_zone:
            primary_commit = tick
        if minor_commit < 0 and minor_in_zone:
            minor_commit = tick
        _check(not (major_in_zone and minor_in_zone), "two real vehicles occupied one local conflict zone")
        if minor_commit > 0:
            break
        await physics_frame
    _check(primary_commit > 0 and minor_commit > primary_commit,
        "NPCs did not yield and then both proceed (major=%d minor=%d)" % [primary_commit, minor_commit])

func _run() -> void:
    var level := Node3D.new()
    level.add_child(District.instantiate())
    var junction := Scene.instantiate()
    level.add_child(junction)
    root.add_child(level)
    if junction.simulation == null or junction.outer_lights == null:
        _check(false, "actual playable junction scene did not initialize")
        quit(1)
        return
    junction.simulation.set_physics_process(false)
    var lights: CivicOuterTrafficLights = junction.outer_lights
    var graph: CivicRoadGraph = junction.road_graph
    _check(graph.lane_count() == 90 and graph.validate().is_empty(), "original graph or saved lane IDs changed")
    _check(Network.roads().size() == 45, "road geometry count changed")
    _check(lights.head_count() == 6, "only two three-arm outer signals should have heads")
    _check(junction.traffic_signals != null, "central signal disappeared")
    var expected_signs: int = 0
    var actual_signs: int = 0
    var signal_positions: Array[Vector3] = []
    var minimum_junction_m: float = INF
    var minimum_signal_m: float = INF
    for node in Network.nodes():
        var at: Vector3 = node["position"]
        if node["junction_type"] == Network.SIGNALIZED:
            for earlier in signal_positions:
                minimum_signal_m = minf(minimum_signal_m, earlier.distance_to(at))
            signal_positions.append(at)
        if node["junction_form"] != "corner":
            for other in Network.nodes():
                if other["id"] != node["id"] and other["junction_form"] != "corner":
                    minimum_junction_m = minf(minimum_junction_m, at.distance_to(other["position"]))
        if JunctionRules.is_priority(at):
            for out in JunctionRules.outward_vectors(at):
                expected_signs += int(JunctionRules.direction_yields(out, at))
    _check(signal_positions.size() == 3 and is_equal_approx(minimum_signal_m, 120.0), "authored signals are crowded or missing")
    _check(is_equal_approx(minimum_junction_m, 46.0), "north/south additions must not move the old minimum spacing")
    for sign in lights.get_children():
        if str(sign.name).begins_with("GiveWay"):
            actual_signs += 1
            _check(JunctionRules.is_priority(sign.get_meta("junction")), "yield sign contradicts a control policy")
            _check(sign.get_node_or_null("Face") != null, "yield sign missing its triangle mesh")
        else:
            _check(sign.get_meta("junction") in [WEST, EAST], "signal head installed on a local junction")
            _check(sign.get_node_or_null("AmberBulb") != null, "arterial signal missing amber")
    _check(expected_signs > 20 and actual_signs == expected_signs, "missing or duplicate side-street yield signs")
    _check(Priority.aspect_at(LOCAL, "N", 23) == "unsignalized", "local crossing has a hidden red phase")
    _check(JunctionRules.classification(Vector3(83, 0, -106)) == Network.BEND, "NE curve should not masquerade as a crossroads")
    for at in [WEST, EAST]:
        var arms: PackedStringArray = JunctionRules.signal_arms(at)
        _check(arms.size() == 3, "signal phases do not match real arms")
        var observed_green := {}
        var observed_amber := {}
        for tick in range(540):
            lights.sync_tick(tick)
            var green: int = 0
            for arm in arms:
                var aspect: String = lights.displayed_aspect(arm, at)
                green += int(aspect == "green")
                if aspect == "green":
                    observed_green[arm] = true
                if aspect == "amber":
                    observed_amber[arm] = true
                for head in lights.get_children():
                    if head.get_meta("junction") != at or head.get_meta("approach") != arm:
                        continue
                    var visible_lamp: MeshInstance3D = head.get_node(aspect.capitalize() + "Bulb")
                    var color: Color = (visible_lamp.material_override as StandardMaterial3D).albedo_color
                    _check(color.r > 0.5 or color.g > 0.5, "phase is not visible on the actual mesh")
            _check(green <= 1, "conflicting arterial arms received green together")
        _check(observed_green.size() == 3 and observed_amber.size() == 3, "real arterial arm had no green/amber")
    await _finish(junction.traffic_spawner, LOCAL)
    print("CIVIC_CHAOS_WORLD_004_TRAFFIC_HIERARCHY_%s checks=%d failures=%d signals=%d yield_signs=%d minimum_signal_m=%.1f minimum_junction_m=%.1f" % [
        "PASS" if failures == 0 else "FAIL", checks, failures, signal_positions.size(), actual_signs, minimum_signal_m, minimum_junction_m])
    quit(0 if failures == 0 else 1)
