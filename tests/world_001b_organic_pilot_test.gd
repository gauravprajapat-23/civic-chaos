extends SceneTree
## WORLD-001B: actual curved roadway, matching directed lane geometry and
## zero changes to the central mission intersection / historical lane IDs.
const Organic = preload("res://scripts/world/organic_road_geometry.gd")
const Network = preload("res://scripts/world/city_network_definition.gd")
const Builder = preload("res://scripts/world/junction_builder.gd")
const Neighborhood = preload("res://scripts/world/neighborhood.gd")
const JunctionScene = preload("res://scenes/world/four_way_junction.tscn")
const LocalRules = preload("res://scripts/traffic/junction_priority_rules.gd")

var failures: int = 0

func _initialize() -> void:
    call_deferred("_run")

func _assert(value: bool, reason: String) -> void:
    if not value:
        failures += 1
        push_error("WORLD-001B: " + reason)

func _run() -> void:
    var points: PackedVector3Array = Organic.centerline()
    _assert(points.size() >= 20, "road curve is undersampled")
    _assert(points[0] == Organic.PILOT_FROM and points[points.size() - 1] == Organic.PILOT_TO,
        "curve moved original junction endpoints")
    _assert(points[int(points.size() / 2)].x > Organic.PILOT_FROM.x + 1.5,
        "pilot is still a straight road")
    for p in points:
        _assert(p.x >= -120.05 and p.x <= -116.0 and p.z >= -120.05 and p.z <= -45.95,
            "road curve leaves safe western district block")
    var roads: Array[Dictionary] = Network.roads()
    var pilot: Dictionary = {}
    var count: int = 0
    for edge in roads:
        if bool(edge.get("organic_pilot", false)):
            count += 1
            pilot = edge
    _assert(count == 1, "expected exactly one pilot road")
    _assert(int(pilot.get("lane_forward", -1)) == 102 and
        int(pilot.get("lane_reverse", -1)) == 103,
        "changed saved traffic lane identities")
    _assert(pilot.get("centerline") == points, "network and mesh centerline diverged")
    var west_t: Dictionary = {}
    for node in Network.nodes():
        if node["id"] == "0:1":
            west_t = node
            break
    _assert(west_t.get("junction_form", "") == "t" and (
        west_t.get("junction_type", "") == Network.PRIORITY_T),
        "curve endpoint T-junction was moved or silently recontrolled")
    var graph: CivicRoadGraph = Builder.make_city_graph()
    var expected_ids: Array[int] = []
    for id in range(100, 180):
        expected_ids.append(id)
    for id in [1000,1001,1002,1003,1100,1101,1102,1103,1104,1105]:
        expected_ids.append(id)
    _assert(graph.lane_count() == 90 and graph.sorted_lane_ids() == expected_ids and graph.validate().is_empty(),
        "expanded graph lost original/pilot or appended lane identities")
    for lane_id in [102, 103]:
        var lane: CivicLaneData = graph.get_lane(lane_id)
        _assert(lane != null, "pilot directed lane missing")
        if lane == null:
            continue
        _assert(lane.centerline.size() == points.size(),
            "pilot traffic no longer samples pavement curve")
        _assert(lane.next_lane_ids.size() >= 1,
            "pilot roadway disconnected from remaining city")
        for i in range(1, lane.centerline.size() - 1):
            var position: Vector3 = lane.centerline[i]
            var near: float = INF
            for asphalt in points:
                near = minf(near, position.distance_to(asphalt))
            _assert(near < 2.0,
                "vehicle waypoint outside road surface")
    var central: CivicLaneData = graph.get_lane(122)
    _assert(central != null, "legacy central/outer lane removed")
    var mesh: ArrayMesh = Organic.surface_mesh(points)
    _assert(mesh.get_surface_count() == 1,
        "pilot has no actual asphalt triangles")
    if mesh.get_surface_count() == 1:
        var arrays: Array = mesh.surface_get_arrays(0)
        _assert((arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() == points.size() * 2,
            "asphalt mesh did not follow sampled centerline")
        _assert((arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size() ==
            (points.size() - 1) * 6,
            "asphalt faces missing")
    var district: CivicNeighborhood = Neighborhood.new() as CivicNeighborhood
    district.name = "Neighborhood"
    root.add_child(district)
    var junction := JunctionScene.instantiate()
    root.add_child(junction)
    await process_frame
    var road: StaticBody3D = district.get_node_or_null("OrganicWestRoad") as StaticBody3D
    _assert(road != null, "new collidable road missing from playable world")
    if road != null:
        var collider: CollisionShape3D = road.get_node_or_null("CollisionShape3D")
        _assert(collider != null and collider.shape != null,
            "asphalt road has no collision geometry")
    # WORLD-004 moved visual sign ownership to the actual playable junction.
    # Verify each yielding approach at the original west T, not the old marker name.
    var lights: Node3D = junction.get_node_or_null("OuterTrafficLights")
    _assert(lights != null, "playable junction has no signal/sign renderer")
    var expected_approaches: Array[String] = []
    for out in LocalRules.outward_vectors(Organic.PILOT_TO):
        var direction: Vector3 = (out as Vector3).normalized()
        if LocalRules.direction_yields(direction, Organic.PILOT_TO):
            expected_approaches.append(LocalRules.approach_from_outward(direction))
    var actual_approaches: Array[String] = []
    if lights != null:
        for sign in lights.get_children():
            if sign.name.begins_with("GiveWay_") and sign.get_meta("junction", Vector3.INF) == Organic.PILOT_TO:
                actual_approaches.append(str(sign.get_meta("approach", "")))
                _assert(sign.get_node_or_null("Face") is MeshInstance3D and sign.get_node_or_null("Border") is MeshInstance3D,
                    "west T actual Give Way sign face missing")
                _assert(sign.find_children("*", "CollisionObject3D", true, false).is_empty(),
                    "visual T-junction sign introduced collision")
    expected_approaches.sort()
    actual_approaches.sort()
    _assert(not expected_approaches.is_empty() and actual_approaches == expected_approaches,
        "live west T-junction yielding approaches not signed exactly")
    var old_full: StaticBody3D = district.get_node_or_null("PerimeterRoad_NS_-1") as StaticBody3D
    _assert(old_full != null, "legacy road continuation missing")
    if old_full != null:
        var old_mesh: MeshInstance3D = old_full.get_node_or_null("MeshInstance3D")
        if old_mesh != null and old_mesh.mesh is BoxMesh:
            _assert((old_mesh.mesh as BoxMesh).size.z < 200,
                "old straight road still fills the curved pilot segment")
    junction.queue_free()
    district.queue_free()
    if failures == 0:
        print("CIVIC_CHAOS_WORLD_001B_ORGANIC_PILOT_PASS")
    else:
        print("CIVIC_CHAOS_WORLD_001B_ORGANIC_PILOT_FAIL %d" % failures)
    quit(0 if failures == 0 else 1)
