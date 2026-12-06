extends SceneTree
const District = preload("res://scenes/world/neighborhood.tscn")
const JunctionScene = preload("res://scenes/world/four_way_junction.tscn")
const PlayerScene = preload("res://scenes/player/player_root.tscn")
const Lifecycle = preload("res://scripts/core/game_lifecycle.gd")
const Vehicle = preload("res://scenes/traffic/vehicle_agent.tscn")
const Profile = preload("res://scripts/traffic/vehicle_profile.gd")
const Network = preload("res://scripts/world/city_network_definition.gd")
const Builder = preload("res://scripts/world/junction_builder.gd")
const Route = preload("res://scripts/ui/civic_map_routes.gd")
const Priority = preload("res://scripts/traffic/outer_intersection_priority.gd")
const Spawner = preload("res://scripts/traffic/traffic_spawner.gd")
var n: int = 0
var failures: int = 0

func _initialize() -> void:
    call_deferred("_run")

func _check(ok: bool, reason: String) -> void:
    n += 1
    if not ok:
        failures += 1
        push_error("NW PILOT: " + reason)

static func _hit(space: PhysicsDirectSpaceState3D, where: Vector3) -> Dictionary:
    var ray := PhysicsRayQueryParameters3D.create(where + Vector3.UP * 4.0, where - Vector3.UP * 2.0, 1)
    return space.intersect_ray(ray)

static func _height(hit: Dictionary) -> float:
    return (hit.get("position", Vector3.INF) as Vector3).y

func _player_restore(level: Node3D) -> void:
    var player := PlayerScene.instantiate() as CivicPlayerController
    player.position = Vector3(5.7, 0.25, -8.0)
    level.add_child(player)
    player.set_physics_process(false)
    var life := Lifecycle.new() as CivicGameLifecycle
    level.add_child(life)
    var path: String = "user://civic-nw-probe.json"
    for old in [Network.NW_LEGACY_POSITION, Vector3(-70, 0.0, -46), Vector3(-46, 0.0, -70)]:
        var document := {"player": {"x": old.x, "y": 0.10, "z": old.z, "yaw": 0.8}}
        _check(CivicSaveRepository.write_save(document, path), "write old pedestrian save")
        await physics_frame
        var save: Dictionary = CivicSaveRepository.read_save(path)
        _check(life.restore_player_snapshot_now(player, save), "actual player restore rejected old road point %s" % old)
        var placed: Vector3 = player.global_position
        var horizontal: Vector2 = Vector2(placed.x - old.x, placed.z - old.z)
        _check(horizontal.length() < 0.10 and absf(placed.y) < 0.40, "saved raw player coordinate moved or floated")
    player.free()
    life.free()

func _fleet_restore(level: Node3D, graph: CivicRoadGraph, old: CivicRoadGraph) -> void:
    var old_spawner := Spawner.new() as CivicTrafficSpawner
    var new_spawner := Spawner.new() as CivicTrafficSpawner
    level.add_child(old_spawner)
    level.add_child(new_spawner)
    _check(old_spawner.configure(old, 51, true) and new_spawner.configure(graph, 51, true), "test spawners did not configure")
    var lane: CivicLaneData = old.get_lane(104) # west approach shifted from 74 to ~61 m
    var new_lane: CivicLaneData = graph.get_lane(lane.lane_id)
    var route := PackedInt32Array([lane.lane_id, old.outgoing_legal_lanes(lane.lane_id, 1)[0]])
    var car := Vehicle.instantiate() as CivicVehicleAgent
    old_spawner.add_child(car)
    _check(car.configure(old, route, Profile.new()), "old fleet route failed")
    car.lane_distance_m = lane.length_m() - 3.0
    car._place_on_lane()
    _check(car.lane_distance_m > new_lane.length_m(), "test must otherwise reject a genuinely old checkpoint")
    old_spawner.active_vehicles.append(car)
    # 3.5 m is clear on the old lane; naive linear compression would
    # force the two cars below the 3 m physical restore boundary.
    for progress in [24.0, 27.5]:
        var queued := Vehicle.instantiate() as CivicVehicleAgent
        old_spawner.add_child(queued)
        _check(queued.configure(old, route, Profile.new()), "old queued car cannot configure")
        queued.lane_distance_m = progress
        queued._place_on_lane()
        old_spawner.active_vehicles.append(queued)
    old_spawner.spawned_total = 3
    var snapshot: Dictionary = old_spawner.snapshot()
    snapshot.erase("road_geometry_revision")
    old_spawner.free()
    var past: Variant = JSON.parse_string(JSON.stringify(snapshot))
    await physics_frame
    _check(new_spawner.can_restore(past), "legacy short-lane snapshot rejected")
    if not new_spawner.restore(past):
        _check(false, "legacy fleet not physically transplanted")
        return
    var restored: CivicVehicleAgent = new_spawner.active_vehicles[0]
    _check(restored.route == route and restored.current_route_index == 0, "saved route identity changed")
    _check(absf(restored.lane_distance_m - (new_lane.length_m() - 3.0)) < 0.01,
        "already-entered car moved back across its old stop line")
    _check(Priority.occupies(restored, graph, Network.NW_STAGGERED_POSITION), "restored priority ownership lost")
    var back: CivicVehicleAgent = new_spawner.active_vehicles[1]
    var front: CivicVehicleAgent = new_spawner.active_vehicles[2]
    _check(front.lane_distance_m - back.lane_distance_m >= 3.49 and (
        front.global_position.distance_to(back.global_position) >= 3.43),
        "legacy queued cars were compressed into each other")
    var new_record: Dictionary = new_spawner.snapshot()
    _check(new_record["road_geometry_revision"] == 1 and new_spawner.can_restore(new_record), "new checkpoint did not roundtrip")
    new_record["cars"][0]["lane_distance"] = new_lane.length_m() + 3.0
    _check(not new_spawner.can_restore(new_record), "current-layout invalid distance treated as legacy")
    new_spawner.free()

func _drive_diagonal(junction: Node3D) -> void:
    var spawner: CivicTrafficSpawner = junction.traffic_spawner
    var graph: CivicRoadGraph = spawner.road_graph
    var npc := Vehicle.instantiate() as CivicVehicleAgent
    spawner.add_child(npc)
    _check(npc.configure(graph, PackedInt32Array([104, 122]), Profile.new()),
        "test driver cannot travel through the new physical NW junction")
    npc.lane_distance_m = graph.get_lane(104).length_m() - 11.0
    npc.physics_obstacle_checks_enabled = true
    npc._place_on_lane()
    spawner.active_vehicles.append(npc)
    spawner.spawn_interval_ticks = 10000
    await physics_frame
    await physics_frame
    var moved: bool = false
    for tick in range(1, 161):
        spawner.advance_fixed(tick, 0.05)
        if npc.current_route_index > 0 and npc.lane_distance_m >= 12.0:
            moved = true
            break
        await physics_frame
    _check(moved and not npc.footprint_blocked_at(npc.global_transform),
        "a real collidable NPC could not cross the widened intersection")
    spawner.active_vehicles.clear()
    npc.free()

func _run() -> void:
    var level := Node3D.new()
    level.add_child(District.instantiate())
    var junction := JunctionScene.instantiate()
    level.add_child(junction)
    root.add_child(level)
    junction.simulation.set_physics_process(false)
    await physics_frame
    await physics_frame
    var space: PhysicsDirectSpaceState3D = level.get_world_3d().direct_space_state
    var graph: CivicRoadGraph = junction.road_graph
    var old: CivicRoadGraph = Builder.make_city_graph(false)
    _check(graph.sorted_lane_ids() == old.sorted_lane_ids(), "traffic lane IDs changed")
    _check(graph.validate().is_empty() and Network.validate(Network.nodes(), Network.roads()).is_empty(), "canonical graph does not validate")
    var old_center: Dictionary = _hit(space, Network.NW_LEGACY_POSITION)
    _check(not old_center.is_empty() and old_center["collider"].name == "TerrainGround", "old intersection asphalt remained")
    var new_center: Dictionary = _hit(space, Network.NW_STAGGERED_POSITION)
    _check(not new_center.is_empty() and new_center["collider"].name == "NWStaggerJunction", "new junction is not actually paved")
    var new_min: float = INF
    var changed_lanes: int = 0
    for id in graph.sorted_lane_ids():
        var lane: CivicLaneData = graph.get_lane(id)
        var past: CivicLaneData = old.get_lane(id)
        _check(lane.next_lane_ids == past.next_lane_ids, "legal turn changed on %d" % id)
        if lane.previous_length_m <= 0.0:
            _check(lane.centerline == past.centerline, "unexpected geometry change on lane %d" % id)
            continue
        changed_lanes += 1
        _check(is_equal_approx(lane.previous_length_m, past.length_m()), "legacy length invalid")
        for step in range(1, 40):
            var points: Dictionary = CivicVehicleAgent.sample_centerline(lane.centerline, lane.length_m() * float(step) / 40.0)
            var hit: Dictionary = _hit(space, points["position"])
            _check(not hit.is_empty() and  _height(hit) >= 0.018 and _height(hit) <= 0.055,
                "lane %d sample %d is off the real road or obstructed" % [id, step])
    for edge in Network.roads():
        if not bool(edge.get("nw_staggered", false)):
            continue
        var a: Vector3 = edge["start"]
        var b: Vector3 = edge["end"]
        var forward: Vector3 = (b - a).normalized()
        var lateral := Vector3(forward.z, 0, -forward.x)
        new_min = minf(new_min, a.distance_to(b))
        for sign in [-1.0, 1.0]:
            for step in range(2, 11):
                var t: float = float(step) / 12.0
                var where: Vector3 = a.lerp(b, t) + lateral * 5.0 * float(sign)
                var support: Dictionary = _hit(space, where)
                _check(not support.is_empty() and str(support["collider"].name).begins_with("NWFootpath_"),
                    "missing physical footpath beside edge %s" % str(edge["id"]))
        var out: Vector3 = forward if a == Network.NW_STAGGERED_POSITION else -forward
        var at: Vector3 = Network.NW_STAGGERED_POSITION + out * 6.55
        for step in range(-5, 6):
            var across: Dictionary = _hit(space, at + lateral * float(step))
            _check(not across.is_empty() and absf(_height(across)) < 0.08, "crossing path became obstructed")
    _check(changed_lanes == 8 and absf(new_min - 56.754) < 0.01, "incorrect NW physical spacing")
    var path: Dictionary = Route.plan(graph, Vector3(-120, 0, -46), Vector3(-46, 0, 0))
    _check(bool(path.get("ok", false)), "updated streets disconnected route map")
    await _player_restore(level)
    await _fleet_restore(level, graph, old)
    await _drive_diagonal(junction)
    print("CIVIC_CHAOS_WORLD_004B_NORTHWEST_SPACING_%s checks=%d failures=%d moved_lanes=%d northwest_minimum_m=%.2f" % [
        "PASS" if failures == 0 else "FAIL", n, failures, changed_lanes, new_min])
    quit(0 if failures == 0 else 1)
