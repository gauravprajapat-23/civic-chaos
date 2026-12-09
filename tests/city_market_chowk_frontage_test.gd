extends "res://tests/city_market_chowk_props_test.gd"
## CITY-01-ENV-01: verify the second prop kit in Main with the original bike and routes.

const FRONTAGE_GROUP := "Neighborhood"
const KIT := {
    "shop": "frontage/shuttered_shopfront.glb",
    "sign": "frontage/storefront_sign.glb",
    "board": "pavement/folding_market_signboard.glb",
    "bench": "pavement/street_bench.glb",
    "ramp": "pavement/accessible_curb_ramp.glb",
}


func _run() -> void:
    var city := Main.instantiate() as Node3D
    root.add_child(city)
    await _frames(6)
    var driver := city.get_node("PlayerRoot") as CivicPlayerController
    var space := city.get_world_3d().direct_space_state
    var group := city.get_node_or_null(FRONTAGE_GROUP)
    var models := _placed_models(group)
    if models.size() == KIT.size():
        _check_frontage_geometry(space, models)
        await _check_walks(city, driver, models)
    city.free()

    print("Market Chowk frontage: %d checks, %d failures" % [checks, failures])
    if failures == 0:
        print("CIVIC_CHAOS_CITY_MARKET_CHOWK_FRONTAGE_PASS")
    quit(0 if failures == 0 else 1)


func _placed_models(group: Node) -> Dictionary:
    _check(group != null, "the frontage kit is built in the playable neighborhood")
    var result := {}
    if group == null:
        return result
    for key: String in KIT:
        var source := "res://assets/city/market_chowk/" + str(KIT[key])
        var placements: Array[Node3D] = []
        for node: Node3D in group.find_children("*", "Node3D", true, false):
            if node.scene_file_path == source:
                placements.append(node)
        _check(placements.size() == 1, "the shipped GLB %s has exactly one placement" % source)
        if placements.size() == 1:
            result[key] = placements[0]
    return result


func _check_frontage_geometry(space: PhysicsDirectSpaceState3D, models: Dictionary) -> void:
    var shop := models["shop"] as Node3D
    var sign := models["sign"] as Node3D
    var sign_offset := shop.to_local(sign.global_position)
    _check((sign_offset - Vector3(0, 2.311, -0.249)).length() < 0.004,
        "the sign is mounted on its shuttered shop fascia")
    _check((shop.global_basis.inverse() * sign.global_basis).is_equal_approx(Basis.IDENTITY),
        "the sign faces the same way as the shutter")

    var road_list := CityNetwork.roads()
    for key in ["shop", "board", "bench"]:
        var model := models[key] as Node3D
        var solid := _placed_body(model)
        _check(solid != null and solid.get_collision_layer_value(1), "%s has physical world collision" % key)
        if solid == null:
            continue
        var shapes := solid.find_children("*", "CollisionShape3D", false, false)
        _check(not shapes.is_empty(), "%s has a collision proxy" % key)
        for proxy: CollisionShape3D in shapes:
            var point := PhysicsPointQueryParameters3D.new()
            point.position = proxy.global_position
            point.collision_mask = 1
            var hits := space.intersect_point(point)
            var physically_solid := hits.any(func(hit: Dictionary) -> bool: return hit.get("collider") == solid)
            _check(physically_solid, "%s collision participates in physics at %s" % [key, proxy.name])
            _check(_outside_roads(_xz(proxy.global_position), road_list), "%s stays off the live lanes" % key)

    var ramp := models["ramp"] as Node3D
    var ramp_body := _placed_body(ramp)
    _check(ramp_body != null and ramp_body.get_collision_layer_value(1), "the ramp has actual world collision")
    for x: float in [-0.48, 0.0, 0.48]:
        var previous_height := -INF
        for index in range(13):
            var z := lerpf(-1.47, 0.40, float(index) / 12.0)
            var world_point := ramp.to_global(Vector3(x, 0, z))
            var hit := _floor_at(space, world_point, world_point.y)
            _check(ramp_body != null and hit.get("collider") == ramp_body,
                "ramp lane at local x=%.2f z=%.2f uses the actual ramp collider" % [x, z])
            if hit.is_empty():
                continue
            var height: float = hit["position"].y
            var normal: Vector3 = hit["normal"]
            _check(height >= previous_height - 0.012 and normal.y >= 0.98,
                "ramp provides a gradual walking surface at local x=%.2f z=%.2f" % [x, z])
            previous_height = height


func _placed_body(model: Node3D) -> StaticBody3D:
    if model is StaticBody3D:
        return model
    return model.get_parent() as StaticBody3D


func _check_walks(city: Node3D, driver: CivicPlayerController, models: Dictionary) -> void:
    var bike := city.get_node_or_null("PlayerBike_0") as StaticBody3D
    _check(bike != null and bike.get_collision_layer_value(5)
        and _xz(bike.global_position).distance_to(Vector2(6.6, -24.0)) < 0.02,
        "the normal parked bike and its physical footprint are present")

    var ramp := models["ramp"] as Node3D
    var low := ramp.to_global(Vector3(0, 0, -1.39))
    var high := ramp.to_global(Vector3(0, 0, 1.15))
    var entry := Vector3(10.8, -0.05, -19.60)
    driver.global_position = entry + Vector3.UP * 0.3
    driver.velocity = Vector3.ZERO
    await _frames(25)
    var low_y := driver.global_position.y
    var climbed: bool = await _walk(driver, PackedVector3Array([
        low, ramp.to_global(Vector3(0, 0, -0.52)), high,
    ]))
    _check(climbed and driver.is_on_floor() and driver.global_position.y - low_y >= 0.070,
        "ordinary walking input climbs and grounds on the live curb ramp")

    var shop := models["shop"] as Node3D
    var shop_approach := shop.to_global(Vector3(0, 0, -1.1))
    var reaches_shop: bool = await _walk(driver, PackedVector3Array([
        Vector3(12.65, 0, -22.6), Vector3(12.65, 0, -19.25), shop_approach,
    ]))
    _check(reaches_shop, "the player walks to the closed shop entrance")
    var reaches_furniture: bool = await _walk(driver, PackedVector3Array([
        Vector3(13.5, 0, -20.45), Vector3(13.5, 0, -21.38),
        Vector3(15.9, 0, -21.38), Vector3(15.9, 0, -20.15),
    ]))
    _check(reaches_furniture, "the player walks around the market signboard and to the street bench")
    var shelter_route := PackedVector3Array([
        Vector3(15.9, 0, -22.25), Vector3(5.15, 0, -22.25),
        Vector3(4.60, 0, -22.8), Vector3(4.60, 0, -25.4), Vector3(8.0, 0, -25.4),
    ])
    var reaches_shelter: bool = await _walk(driver, shelter_route)
    _check(reaches_shelter, "the player reaches the shelter interior with the existing bike still parked")
