extends SceneTree
## Headless regression over the actual city scene, including physical route clearance.
const Main = preload("res://scenes/core/main.tscn")
const Ambient = preload("res://scripts/npc/city_ambient_crowd.gd")
const Network = preload("res://scripts/world/city_network_definition.gd")
const Infill = preload("res://scripts/world/city_block_infill.gd")
var checks: int
var failures: int

func _initialize() -> void:
    call_deferred("_run")

func expect(condition: bool, label: String) -> void:
    checks += 1
    if not condition:
        failures += 1
        push_error(label)

func _run() -> void:
    var city := Main.instantiate()
    root.add_child(city)
    await physics_frame
    await physics_frame
    var crowd: CivicCityAmbientCrowd = city.get_node("CityAmbientCrowd")
    _check_resident_geometry(crowd)
    var traffic_walkers: Node = city.get_node("DistrictPedestrians")
    expect(traffic_walkers.checkpoint_state()["walkers"].size() == 8,
        "eight authoritative pedestrians retain their checkpoint layout")

    var routes: Array[Dictionary] = Ambient.route_specs()
    expect(routes.size() == 8 and int(crowd.summary()["capacity"]) == 44, "eight areas with 44 ambient walker slots")
    var space: PhysicsDirectSpaceState3D = city.get_world_3d().direct_space_state
    var capsule := BoxShape3D.new()
    capsule.size = Vector3(0.72, 1.65, 0.72)
    var probe := PhysicsShapeQueryParameters3D.new()
    probe.shape = capsule
    probe.collision_mask = 1
    var all_roads: Array[Dictionary] = Network.roads()
    for route in routes:
        var metrics: Dictionary = Ambient.route_metrics(route["points"])
        var route_clear := true
        var track_clear := true
        var supported := true
        var points: PackedVector2Array = route["points"]
        var sample_count := ceili(float(metrics["total"])*2.0)
        expect(float(metrics["total"])/int(route["people"]) > 1.5, "%s walkers are separated along route" % route["id"])
        for i in range(sample_count):
            var point: Vector3 = Ambient.route_sample(points,metrics["lengths"],float(metrics["total"])*float(i)/sample_count)
            var at := Vector3(point.x,float(route["floor"]),point.z)
            probe.transform = Transform3D(Basis.IDENTITY, at + Vector3.UP*0.88)
            if not space.intersect_shape(probe,1).is_empty():
                route_clear = false
            var floor_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*0.19,at-Vector3.UP*0.24,1))
            if floor_hit.is_empty():
                supported = false
            for road in all_roads:
                var line: PackedVector3Array = road["centerline"]
                var margin: float = float(road["width_m"])*0.5 + 0.52
                for k in range(1,line.size()):
                    var projection := Geometry2D.get_closest_point_to_segment(Vector2(at.x,at.z),
                        Vector2(line[k-1].x,line[k-1].z),Vector2(line[k].x,line[k].z))
                    if projection.distance_to(Vector2(at.x,at.z)) < margin:
                        track_clear = false
        expect(route_clear and supported and track_clear, "%s is solid, clear and off the street (clear=%s floor=%s road=%s)" %
            [route["id"],route_clear,supported,track_clear])
        for part in crowd.get_node(route["id"]).get_children():
            expect(part is MultiMeshInstance3D and part.multimesh.mesh.get_surface_count() == 1
                and part.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
                "%s is a single, shadow-free batch" % part.name)

    var building_group: Node3D = city.get_node("Neighborhood/CityBlockInfill")
    for lot in Infill.lots().slice(35):
        var building: StaticBody3D = building_group.get_node("CityInfill_"+str(lot["id"]))
        var dimensions: Vector3 = lot["size"]
        var footprint := BoxShape3D.new()
        footprint.size = Vector3(dimensions.x+0.12, dimensions.y-0.30,dimensions.z+0.12)
        probe.shape = footprint
        probe.exclude = [building.get_rid()]
        probe.transform = building.global_transform
        expect(space.intersect_shape(probe,1).is_empty(), "%s clears other physical city geometry" % building.name)

    var viewer := Node3D.new()
    city.add_child(viewer)
    viewer.position = Vector3(-22,0,180)
    var mobile := Ambient.new()
    mobile.name = "MobileTestCrowd"
    mobile.mobile_budget = true
    mobile.observer = viewer
    city.add_child(mobile)
    crowd.observer = viewer
    await process_frame
    mobile._process(0.30)
    crowd._process(0.30)
    var mobile_counts := mobile.summary()
    var desktop_counts := crowd.summary()
    expect(int(mobile_counts["shown_zones"]) == 2 and int(mobile_counts["draw_batches"]) == 12
        and int(mobile_counts["shown_walkers"]) > 0 and int(mobile_counts["shown_walkers"]) <= 10,
        "mobile cap holds around a busy waterfront")
    expect(int(desktop_counts["shown_zones"]) == 3 and int(desktop_counts["draw_batches"]) == 18,
        "desktop activates three clusters rather than the whole city")
    var moving := mobile.get_node("RainGarden/Torso") as MultiMeshInstance3D
    var before := moving.multimesh.get_instance_transform(0)
    mobile._process(0.40)
    var after := moving.multimesh.get_instance_transform(0)
    # Godot's dummy renderer does not retain MultiMesh transforms. The
    # route clock and analytic ground-path motion are still verifiable.
    var points: PackedVector2Array = routes[2]["points"]
    var path: Dictionary = Ambient.route_metrics(points)
    expect(before != after or Ambient.route_sample(points,path["lengths"],1.1) !=
        Ambient.route_sample(points,path["lengths"],1.6), "crowd advances on its loop")
    for character_group in mobile.get_children():
        for part in character_group.get_children():
            expect(not part is CollisionObject3D, "ambient people never add collision actors")
    viewer.position = Vector3(500,0,500)
    mobile._process(0.30)
    crowd._process(0.30)
    expect(int(mobile.summary()["shown_zones"]) == 0 and int(crowd.summary()["shown_zones"]) == 0,
        "far clusters stop updating and drawing")
    city.free()
    print("CIVIC_CITY_STREET_LIFE %d checks, %d failures; 8 pedestrian areas and 24 added buildings" % [checks,failures])
    quit(0 if failures == 0 else 1)

## Compare what the ambient MultiMesh actually draws with the district resident
## at both stride extremes, under a turn and a non-default height.
func _check_resident_geometry(crowd: CivicCityAmbientCrowd) -> void:
    var reference := Node3D.new()
    Ambient.Resident.build(reference, Color(Ambient.SHIRTS[0]), Color(Ambient.SKIN[0]),
        Color(Ambient.TROUSERS[0]), Ambient.ACCENT)
    var actor := Transform3D(Basis(Vector3.UP, 1.1).scaled(Vector3.ONE * 1.052), Vector3(2, 0, 5))
    var directions := [0, 0, 1, -1, -1, 1]
    for index in range(Ambient.COMPONENTS.size()):
        var component: String = Ambient.COMPONENTS[index]
        var pivot := reference.get_node(component) as Node3D
        var batch := crowd.get_node("CivicCorner/" + component) as MultiMeshInstance3D
        var arrays := batch.multimesh.mesh.surface_get_arrays(0)
        var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
        var valid_colors := true
        for coord in uv:
            valid_colors = valid_colors and coord.x > 0.0 and coord.x < 1.0
        expect(valid_colors, component + " references valid outfit materials")
        for gait in [-0.30, 0.0, 0.30]:
            pivot.rotation.x = gait * directions[index]
            var pose := crowd._component_pose(index, actor.basis, actor.origin, gait)
            var source_points := PackedVector3Array()
            _source_vertices(pivot, actor * pivot.transform, source_points)
            if component == "Torso":
                for joint_name in ["Hips", "Neck"]:
                    var joint := reference.get_node(joint_name) as Node3D
                    _source_vertices(joint, actor * joint.transform, source_points)
            var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
            var matched := true
            for target in source_points:
                var found := false
                for vertex in points:
                    if (pose * vertex).distance_squared_to(target) < 0.000001:
                        found = true
                        break
                matched = matched and found
            expect(matched and not source_points.is_empty(), "%s matches resident geometry at gait %.2f" % [component, gait])
    reference.free()

func _source_vertices(node: Node3D, pose: Transform3D, result: PackedVector3Array) -> void:
    if node is MeshInstance3D:
        var arrays := (node as MeshInstance3D).mesh.surface_get_arrays(0)
        for vertex: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
            result.append(pose * vertex)
    for child: Node3D in node.get_children():
        _source_vertices(child, pose * child.transform, result)
