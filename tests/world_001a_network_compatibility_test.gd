extends SceneTree
## WORLD-001A compatibility through WORLD-002C2 / 004B / 005.
## Retain every original lane ID, edge order, old endpoint and challenge speed;
## assert documented additive streets and the one explicitly migrated junction.
## A graph that merely validates is not sufficient.
const Network = preload("res://scripts/world/city_network_definition.gd")
const Builder = preload("res://scripts/world/junction_builder.gd")
const Layout = preload("res://scripts/world/city_road_layout.gd")
var failures: int = 0

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var nodes: Array[Dictionary] = Network.nodes()
    var roads: Array[Dictionary] = Network.roads()
    _require(Network.SCHEMA_VERSION == 1, "network schema must be versioned")
    _require(Network.FUTURE_LANE_BASE > 179, "future lane IDs collide with legacy")
    var prior_nodes: Array[Dictionary] = Network.nodes(false, false)
    var prior_roads: Array[Dictionary] = Network.roads(false, false)
    _require(prior_nodes.size() == 26 and prior_roads.size() == 42,
        "pre-NW and pre-south inventory differs from WORLD-002C2")
    _require(nodes.size() == 28 and roads.size() == 45,
        "expanded inventory must be 25+1+2 nodes and 40+2+3 roads")
    _require(Network.bounds(false) == Rect2(-120, -120, 240, 240),
        "original map bounds changed")
    _require(Network.bounds() == Rect2(-120, -120, 240, 325),
        "WORLD-005 expanded map bounds changed")
    if nodes.size() != 28 or roads.size() != 45 or prior_nodes.size() != 26 or prior_roads.size() != 42:
        quit(1)
        return
    for i in range(25):
        var old_node: Dictionary = prior_nodes[i]
        var current_node: Dictionary = nodes[i]
        _require(old_node["id"] == current_node["id"], "legacy node identity changed")
        var expected_position: Vector3 = Vector3(-60.0, 0.0, -55.0) if old_node["id"] == "1:1" else old_node["position"]
        _require(current_node["position"] == expected_position, "unexpected legacy junction movement")
    _require(Network.validate(prior_nodes, prior_roads).is_empty(), "previous network structure invalid")
    _require(Network.validate(nodes, roads).is_empty(), "network structure invalid")
    _require(Network.nodes() == nodes and Network.roads() == roads,
        "road generation is nondeterministic")
    var first: Dictionary = roads[0]
    _require(first["from_node"] == "0:0" and first["to_node"] == "1:0",
        "legacy traversal changed at first edge")
    _require(int(first["lane_forward"]) == 100 and int(first["lane_reverse"]) == 101,
        "first lane IDs changed")
    var last: Dictionary = roads[39]
    _require(int(last["lane_reverse"]) == 179, "last lane ID changed")
    var center: Dictionary = nodes[12]
    _require(center["id"] == "2:2" and center["position"] == Vector3.ZERO and (
        center["junction_type"] == Network.SIGNALIZED), "central signal anchor changed")
    var graph: CivicRoadGraph = Builder.make_city_graph()
    var old_graph: CivicRoadGraph = Builder.make_city_graph(false, false)
    _require(old_graph.lane_count() == 84, "WORLD-002C2 previous lane count changed")
    _require(graph.lane_count() == 90, "WORLD-005 expanded lane count changed")
    _require(old_graph.validate().is_empty(), "previous traffic graph no longer validates")
    _require(graph.validate().is_empty(), "existing traffic graph no longer validates")
    var axes: Array[float] = Layout.coordinates()
    var index: int = 0
    var seen: Dictionary = {}
    var migrated: int = 0
    for xi in range(axes.size()):
        for zi in range(axes.size()):
            var here := Vector3(axes[xi], 0.0, axes[zi])
            for neighbor in [Vector2i(xi + 1, zi), Vector2i(xi, zi + 1)]:
                if neighbor.x >= axes.size() or neighbor.y >= axes.size():
                    continue
                var there := Vector3(axes[neighbor.x], 0.0, axes[neighbor.y])
                var edge: Dictionary = roads[index]
                var old_edge: Dictionary = prior_roads[index]
                _require(old_edge["start"] == here and old_edge["end"] == there
                    and edge["legacy_start"] == here and edge["legacy_end"] == there,
                    "original road coordinates or migration metadata changed")
                var expected_here: Vector3 = Vector3(-60.0, 0.0, -55.0) if here == Vector3(-46.0, 0.0, -46.0) else here
                var expected_there: Vector3 = Vector3(-60.0, 0.0, -55.0) if there == Vector3(-46.0, 0.0, -46.0) else there
                _require(edge["start"] == expected_here and edge["end"] == expected_there,
                    "road coordinates differ from documented northwest move")
                _require(edge["id"] == old_edge["id"] and edge["from_node"] == old_edge["from_node"]
                    and edge["to_node"] == old_edge["to_node"]
                    and edge["lane_forward"] == old_edge["lane_forward"] and edge["lane_reverse"] == old_edge["lane_reverse"],
                    "legacy edge/lane identity or traversal changed")
                var moved: bool = expected_here != here or expected_there != there
                _require(bool(edge["nw_staggered"]) == moved, "wrong NW migration flag")
                for direction in range(2):
                    var id: int = 100 + index * 2 + direction
                    var lane: CivicLaneData = graph.get_lane(id)
                    _require(lane != null and not seen.has(id),
                        "legacy lane ID missing or duplicated")
                    seen[id] = true
                    if lane == null:
                        continue
                    var source: Vector3 = here if direction == 0 else there
                    var target: Vector3 = there if direction == 0 else here
                    var old_lane: CivicLaneData = old_graph.get_lane(id)
                    _require(old_lane != null, "prior lane identity missing")
                    if old_lane == null:
                        continue
                    _require(old_lane.centerline[0] == source and (
                        old_lane.centerline[old_lane.centerline.size() - 1] == target),
                        "prior legacy lane endpoints moved")
                    var current_source: Vector3 = expected_here if direction == 0 else expected_there
                    var current_target: Vector3 = expected_there if direction == 0 else expected_here
                    _require(lane.centerline[0] == current_source and
                        lane.centerline[lane.centerline.size() - 1] == current_target,
                        "current lane endpoints moved unexpectedly")
                    if moved:
                        migrated += 1
                        _require(is_equal_approx(lane.previous_length_m, old_lane.length_m()),
                            "moved lane missing exact former length")
                    else:
                        _require(lane.centerline == old_lane.centerline and lane.previous_length_m <= 0.0,
                            "unmoved lane geometry or migration changed")
                    var expected_speed: float = 5.5 if Layout.is_challenge_segment(
                        source, target) else 8.0
                    _require(is_equal_approx(lane.speed_limit_mps, expected_speed),
                        "challenge road speed changed")
                    _require(lane.next_lane_ids.size() <= 3,
                        "immediate U-turn or illegal junction turn introduced")
                index += 1
    _require(seen.size() == 80 and index == 40, "missing legacy lane or edge identity")
    _require(migrated == 8, "only eight directed NW lanes may be migrated")
    var new_ids := [1000, 1001, 1002, 1003, 1100, 1101, 1102, 1103, 1104, 1105]
    for edge_index in range(40, 45):
        var edge: Dictionary = roads[edge_index]
        for direction in range(2):
            var id: int = new_ids[(edge_index - 40) * 2 + direction]
            var lane: CivicLaneData = graph.get_lane(id)
            _require(not seen.has(id) and lane != null,
                "missing or duplicate appended lane")
            seen[id] = true
            _require(int(edge["lane_forward"] if direction == 0 else edge["lane_reverse"]) == id,
                "appended lane order/ID changed")
            if lane == null:
                continue
            _require(lane.centerline[0] == (edge["start"] if direction == 0 else edge["end"])
                and lane.centerline[-1] == (edge["end"] if direction == 0 else edge["start"]),
                "appended lane disconnected from canonical road")
    _require(seen.size() == 90, "unexpected lane missing from canonical inventory")
    for id in seen:
        var lane: CivicLaneData = graph.get_lane(id)
        if lane == null:
            continue
        _require(lane.next_lane_ids.size() > 0 and lane.next_lane_ids.size() <= 3,
            "empty or overfull continuation set")
        if id < 1100:
            var old_lane: CivicLaneData = old_graph.get_lane(id)
            var retained_turns := PackedInt32Array()
            for next_id in lane.next_lane_ids:
                if next_id < 1100:
                    retained_turns.append(next_id)
            _require(old_lane != null and retained_turns == old_lane.next_lane_ids,
                "pre-south legal turn order changed rather than appended")
        for next_id in lane.next_lane_ids:
            var next_lane: CivicLaneData = graph.get_lane(next_id)
            _require(next_lane != null and next_lane.centerline[0] == lane.centerline[-1]
                and next_lane.centerline[-1] != lane.centerline[0],
                "illegal disconnected continuation or immediate U-turn")
    # An invalid modified network must be rejected by the validator.
    var duplicate: Array[Dictionary] = []
    for road in roads:
        duplicate.append(road.duplicate(true))
    duplicate[1]["lane_forward"] = int(roads[0]["lane_forward"])
    _require(not Network.validate(nodes, duplicate).is_empty(),
        "duplicate lane IDs accepted")
    if failures == 0:
        print("CIVIC_CHAOS_WORLD_001A_NETWORK_PASS")
    else:
        print("CIVIC_CHAOS_WORLD_001A_NETWORK_FAIL %d" % failures)
    quit(0 if failures == 0 else 1)

func _require(ok: bool, reason: String) -> void:
    if not ok:
        failures += 1
        push_error("WORLD-001A: " + reason)
