extends SceneTree
## AUD2-MAP-01: actual generated road shapes must cover every city lane.
## Test real scene collision geometry, not the grid constants alone.
const Builder = preload("res://scripts/world/junction_builder.gd")
const CityRoadLayout = preload("res://scripts/world/city_road_layout.gd")

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var source: PackedScene = load("res://scenes/world/neighborhood.tscn") as PackedScene
    if source == null:
        _fail("district scene failed to load")
        return
    var district: Node3D = source.instantiate() as Node3D
    if district == null:
        _fail("district scene did not instantiate as Node3D")
        return
    root.add_child(district)
    await physics_frame
    await physics_frame
    if not CityRoadLayout.valid_district_dimensions(
            float(district.get("district_extent")), float(district.get("road_width"))):
        _fail("playable district exported dimensions disagree with traffic grid")
        return

    var space := district.get_world_3d().direct_space_state
    var graph: CivicRoadGraph = Builder.make_city_graph()
    if graph.lane_count() != 90 or not graph.validate().is_empty():
        _fail("expanded-city lane graph not valid")
        return
    var sampled_points: int = 0
    for lane_id in graph.sorted_lane_ids():
        var lane: CivicLaneData = graph.get_lane(lane_id)
        if lane == null or lane.centerline.size() < 2:
            _fail("lane missing its renderable path " + str(lane_id))
            return
        for segment in range(1, lane.centerline.size()):
            for step in range(9):
                var t: float = float(step) / 8.0
                var point: Vector3 = lane.centerline[segment - 1].lerp(lane.centerline[segment], t)
                sampled_points += 1
                if not _covered_by_road(point, space):
                    _fail("unpainted lane %d at %s, segment %d, step %d" %
                        [lane_id, str(point), segment, step])
                    return
    if _covered_by_road(Vector3(20.0, 0.0, 20.0), space):
        _fail("negative case in an ordinary grass/building block was marked as paved")
        return
    print("Checked %d road contacts across %d lanes" % [sampled_points, graph.lane_count()])
    district.queue_free()
    print("CIVIC_CHAOS_CITY_ROAD_ALIGNMENT_PASS")
    quit(0)

static func _covered_by_road(point: Vector3, space: PhysicsDirectSpaceState3D) -> bool:
    var query := PhysicsRayQueryParameters3D.create(point + Vector3.UP, point + Vector3.DOWN, 1)
    var hit := space.intersect_ray(query)
    if hit.is_empty():
        return false
    var body := hit.collider as StaticBody3D
    if body == null or hit.normal.y < 0.9:
        return false
    var label := str(body.name)
    if not (label.contains("Road") or label.contains("Junction")):
        return false
    for child in body.get_children():
        if child is MeshInstance3D and child.is_visible_in_tree() and child.mesh != null:
            return true
    return false

func _fail(message: String) -> void:
    push_error(message)
    quit(1)
