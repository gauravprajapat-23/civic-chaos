extends SceneTree
## MAP-CHALLENGE-01 — interesting routes must remain safe, connected
## and physically paved. No hidden colliders or invented lane shortcuts.
const Builder = preload("res://scripts/world/junction_builder.gd")
const Layout = preload("res://scripts/world/city_road_layout.gd")
const Spawner = preload("res://scripts/traffic/traffic_spawner.gd")
const Neighborhood = preload("res://scenes/world/neighborhood.tscn")
const Network = preload("res://scripts/world/city_network_definition.gd")
const Organic = preload("res://scripts/world/organic_road_geometry.gd")
const EastCurves = preload("res://scripts/world/world_002_road_curves.gd")
const Connector = preload("res://scripts/world/world_002_neighborhood_connector.gd")

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var graph: CivicRoadGraph = Builder.make_city_graph()
    if not graph.validate().is_empty():
        _fail("new winding city road graph failed validation")
        return
    var challenged: int = 0
    var pilot_lanes: int = 0
    var east_curve_lanes: int = 0
    var connector_lanes: int = 0
    var moved_challenge_lanes: int = 0
    var canonical: Dictionary = {}
    var challenge_roads: Array[Dictionary] = []
    for section in Network.roads():
        canonical[int(section["lane_forward"])] = section
        canonical[int(section["lane_reverse"])] = section
        if bool(section["challenge"]):
            challenge_roads.append(section)
    if canonical.size() != 90 or graph.lane_count() != 90 or challenge_roads.size() != 8:
        _fail("documented expanded road inventory or original challenge count changed")
        return
    for id in graph.sorted_lane_ids():
        var lane: CivicLaneData = graph.get_lane(id)
        var start: Vector3 = lane.centerline[0]
        var finish: Vector3 = lane.centerline[-1]
        var road: Dictionary = canonical.get(id, {})
        if road.is_empty():
            _fail("lane missing canonical road definition")
            return
        var forward: bool = id == int(road["lane_forward"])
        if start != (road["start"] if forward else road["end"]) or finish != (road["end"] if forward else road["start"]):
            _fail("lane endpoints fail canonical road identity")
            return
        var challenging: bool = bool(road["challenge"])
        if challenging:
            challenged += 1
            if lane.centerline.size() < 7 or lane.speed_limit_mps > 6.0:
                _fail("challenge road lacks a real slow multi-turn centerline")
                return
            var expected_length: float = start.distance_to(finish)
            var old_start: Vector3 = road["legacy_start"]
            var old_end: Vector3 = road["legacy_end"]
            if not Layout.is_challenge_segment(old_start, old_end) or absf(old_start.distance_to(old_end) - 74.0) > 0.01:
                _fail("challenge unexpectedly crosses an original mission road")
                return
            if bool(road.get("nw_staggered", false)):
                moved_challenge_lanes += 1
                if not ((start == Network.NW_STAGGERED_POSITION or finish == Network.NW_STAGGERED_POSITION)
                        and (old_start == Network.NW_LEGACY_POSITION or old_end == Network.NW_LEGACY_POSITION)):
                    _fail("unexpected challenge migration outside NW junction")
                    return
            elif absf(expected_length - 74.0) > 0.01:
                _fail("unchanged original challenge road length moved")
                return
            var direction: Vector3 = (finish - start).normalized()
            var left: Vector3 = Vector3(direction.z, 0, -direction.x)
            var max_lateral: float = 0.0
            for point in lane.centerline:
                var longitudinal: float = (point - start).dot(direction)
                var lateral: float = (point - start).dot(left)
                if longitudinal < -0.01 or longitudinal > expected_length + 0.01 or (
                        lateral < -0.01 or lateral > 2.1):
                    _fail("S-bend left the safe 8m carriageway")
                    return
                max_lateral = maxf(max_lateral, lateral)
            if max_lateral < 1.9:
                _fail("challenge road is still nearly straight")
                return
        elif bool(road.get("organic_pilot", false)):
            pilot_lanes += 1
            if not Organic.is_pilot(start, finish) or lane.centerline != Organic.driving_lane(start, finish):
                _fail("documented west organic lane geometry changed")
                return
        elif bool(road.get("world_002_curve", false)):
            east_curve_lanes += 1
            if not EastCurves.is_curve(start, finish) or lane.centerline != EastCurves.driving_lane(start, finish):
                _fail("documented east perimeter curve geometry changed")
                return
        elif bool(road.get("world_002_connector", false)):
            connector_lanes += 1
            if id < 1000 or id > 1003 or lane.centerline != Connector.driving_lane(start, finish):
                _fail("documented NE connector geometry changed")
                return
        elif lane.centerline.size() != 4:
            _fail("normal civic junction or incident path changed")
            return
        for next_id in graph.outgoing_legal_lanes(id, 1):
            var successor: CivicLaneData = graph.get_lane(next_id)
            if successor == null or successor.centerline[0].distance_to(finish) > 0.05:
                _fail("road turn became a disconnected shortcut")
                return
    if challenged != 16 or moved_challenge_lanes != 4 or pilot_lanes != 2 or east_curve_lanes != 4 or connector_lanes != 4:
        _fail("expected 16 challenge lanes (4 migrated), 2 west, 4 east and 4 NE connector")
        return
    var world := Neighborhood.instantiate() as CivicNeighborhood
    root.add_child(world)
    await process_frame
    var visual_signs: int = 0
    for index in range(8):
        var sign: Node3D = world.get_node_or_null("ChicaneWarning_%d" % index)
        var edge: Dictionary = challenge_roads[index]
        var axis: Vector3 = (edge["end"] - edge["start"]).normalized()
        var expected_position: Vector3 = (edge["start"] + edge["end"]) * 0.5 + Vector3(-axis.z, 0, axis.x) * 6.2
        if sign == null or sign.get_node_or_null("S_Bend_Sign") == null or sign.position.distance_to(expected_position) > 0.01:
            _fail("winding road has no visible roadside warning")
            return
        for child in sign.get_children():
            if child is CollisionObject3D or child is CollisionShape3D:
                _fail("visual road challenge secretly added a solid obstacle")
                return
        visual_signs += 1
    if visual_signs != 8:
        _fail("not all challenge streets are marked")
        return
    var traffic := Spawner.new() as CivicTrafficSpawner
    root.add_child(traffic)
    if not traffic.configure(graph, 777, true):
        _fail("new drivable map rejected by traffic spawner")
        return
    var right_angle_turns: int = 0
    for inbound_id in graph.sorted_lane_ids():
        var inbound: CivicLaneData = graph.get_lane(inbound_id)
        var options: Array[int] = traffic._open_route_options(
            graph.outgoing_legal_lanes(inbound_id, 1))
        if options.size() < 2:
            continue
        for i in range(5):
            var chosen_id: int = traffic._choose_city_turn(inbound_id, options)
            if not options.has(chosen_id):
                _fail("unexpected turn picked a nonexistent/closed road")
                return
            var next: CivicLaneData = graph.get_lane(chosen_id)
            var a: Vector3 = (inbound.centerline[-1] - inbound.centerline[0]).normalized()
            var b: Vector3 = (next.centerline[-1] - next.centerline[0]).normalized()
            if absf(a.dot(b)) < 0.35:
                right_angle_turns += 1
    if right_angle_turns < 15:
        _fail("route planner still avoids all unexpected turns")
        return
    traffic.queue_free()
    world.queue_free()
    print("CIVIC_CHAOS_MAP_CHALLENGE_01_BENDS_AND_TURNS_PASS")
    quit(0)

func _fail(reason: String) -> void:
    push_error(reason)
    quit(1)
