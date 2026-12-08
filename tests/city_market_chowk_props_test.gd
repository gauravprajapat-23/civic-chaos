extends SceneTree
## CITY-01-ENV-01: verify the shipped scene and walk it with real player inputs.
const Main = preload("res://scenes/core/main.tscn")
const CityNetwork = preload("res://scripts/world/city_network_definition.gd")
const Cleanup = preload("res://scripts/civic/market_cleanup_mission.gd")
const Garden = preload("res://scripts/world/world_006_community_garden.gd")
const Challenges = preload("res://scripts/civic/free_roam_challenges.gd")
const APPROACH_MARGIN_M := 0.20
const ROUTE_SAMPLE_M := 0.25
const PROP_GROUP := "Neighborhood/MarketChowkProps"
const PLAYER_SWEEP_LAYERS := 4 | 16
const MODELS := {
    "ProduceStall": "market/produce_stall.glb",
    "MangoCrate": "market/mango_crate.glb",
    "LitterStation": "street/dual_stream_litter_station.glb",
    "BusShelter": "street/market_chowk_bus_shelter.glb",
}

var checks := 0
var failures := 0
var samples := 0


func _initialize() -> void:
    call_deferred("_run")


func _run() -> void:
    var city := Main.instantiate() as Node3D
    root.add_child(city)
    await _frames(6)
    var driver := city.get_node("PlayerRoot") as CivicPlayerController
    var space := city.get_world_3d().direct_space_state
    var routes := _routes()
    _check_props(city, space)
    _check_event_anchors(city, space, driver)
    _check_route(space, driver, "existing north garden gate", Garden.paths()[1])
    for route in routes:
        _check_route(space, driver, route["name"], route["points"])

    var entry: Vector3 = routes[0]["points"][0]
    driver.global_position = entry + Vector3.UP * 0.3
    driver.velocity = Vector3.ZERO
    await _frames(25)
    for route in routes:
        var reached: bool = await _walk(driver, route["points"])
        _check(reached, "player walks %s using movement input" % route["name"])
        if not reached:
            break
    _check(driver.is_on_floor() and _xz(driver.global_position).distance_to(_xz(Cleanup.BIN_POSITION))
        < Cleanup.INTERACT_DISTANCE, "the existing mission bin is within interaction range on foot")
    city.free()
    print("Market Chowk physics: %d checks, %d walking samples, %d failures" % [checks, samples, failures])
    if failures == 0:
        print("CIVIC_CHAOS_CITY_MARKET_CHOWK_PROPS_PASS")
    quit(0 if failures == 0 else 1)


func _routes() -> Array[Dictionary]:
    # Independent waypoints from the entrance/info point, stall counter,
    # unchanged public sidewalk, shelter's open side and garden access path.
    return [
        {"name": "curbside market entrance to produce counter", "points": PackedVector3Array([
            Vector3(5.15, 0, -18), Vector3(5.15, 0, -22.3),
            Vector3(13.4, 0, -22.3), Vector3(13.4, 0, -23.65),
        ])},
        {"name": "produce counter to crate, sorting station and shelter", "points": PackedVector3Array([
            Vector3(13.4, 0, -23.65), Vector3(15.1, 0, -24.15), Vector3(15.1, 0, -22.3),
            Vector3(10.65, 0, -22.3), Vector3(10.65, 0, -24.35), Vector3(10.65, 0, -22.3),
            Vector3(5.15, 0, -22.3), Vector3(4.60, 0, -22.8), Vector3(4.60, 0, -25.4),
            Vector3(8.0, 0, -25.4),
        ])},
        {"name": "shelter to west garden gate and functional cleanup bin", "points": PackedVector3Array([
            Vector3(8.0, 0, -25.4), Vector3(5.15, 0, -25.4), Garden.WEST_APPROACH,
            Garden.WEST_THRESHOLD, Garden.CENTER, Vector3(13, 0, -38.8), Vector3(13, 0, -39.0),
        ])},
    ]


func _check_props(city: Node3D, space: PhysicsDirectSpaceState3D) -> void:
    var road_list := CityNetwork.roads()
    var plaza := city.get_node_or_null("%s/PavedPlaza" % PROP_GROUP) as StaticBody3D
    var plaza_floor := _floor_at(space, Vector3(11.0, 0, -23.0), 0.035)
    _check(plaza != null and plaza_floor.get("collider") == plaza,
        "the new plaza gives the market aisle an actual walking surface")
    for label in MODELS:
        var body := city.get_node_or_null("%s/%s" % [PROP_GROUP, label]) as StaticBody3D
        _check(body != null, "%s is a static body in Market Chowk" % label)
        if body == null:
            continue
        var model := body.get_node_or_null("Model") as Node3D
        var expected_path := "res://assets/city/market_chowk/%s" % MODELS[label]
        _check(model != null and model.scene_file_path == expected_path,
            "%s instantiates its actual source GLB" % label)
        var support := _floor_at(space, body.global_position, body.global_position.y, [body.get_rid()])
        _check(not support.is_empty() and absf(support["position"].y - body.global_position.y) <= 0.04,
            "%s has solid ground directly below its origin" % label)
        var shapes := body.find_children("*", "CollisionShape3D", false, false)
        _check(not shapes.is_empty() and body.get_collision_layer_value(1),
            "%s has world-layer collision shapes" % label)
        for collider: CollisionShape3D in shapes:
            var box := collider.shape as BoxShape3D
            var label_path := "%s/%s" % [label, collider.name]
            _check(box != null and not collider.disabled, "%s is an enabled box" % label_path)
            if box != null and not collider.disabled:
                _check_collider(space, body, collider, box, road_list, label_path)


func _check_collider(space: PhysicsDirectSpaceState3D, body: StaticBody3D,
        collider: CollisionShape3D, box: BoxShape3D, road_list: Array[Dictionary], label: String) -> void:
    var point := PhysicsPointQueryParameters3D.new()
    point.position = collider.global_position
    point.collision_mask = 1
    var registered := false
    for hit in space.intersect_point(point):
        if hit["rid"] == body.get_rid():
            registered = true
            break
    _check(registered, "%s appears in real physics queries" % label)

    # Exclude intended touching edges and the ground at the base.
    var interior := BoxShape3D.new()
    interior.size = (box.size - Vector3(0.025, 0.09, 0.025)).max(Vector3.ONE * 0.01)
    var box_query := PhysicsShapeQueryParameters3D.new()
    box_query.collision_mask = 1 | PLAYER_SWEEP_LAYERS
    box_query.shape = interior
    box_query.transform = collider.global_transform
    box_query.exclude = [body.get_rid()]
    var overlaps := space.intersect_shape(box_query, 1)
    _check(overlaps.is_empty(), "%s overlaps existing world geometry: %s" % [label, _hit_label(overlaps)])

    var half := box.size * 0.5
    for x in [-half.x, 0.0, half.x]:
        for z in [-half.z, 0.0, half.z]:
            var sample := _xz(collider.to_global(Vector3(x, 0, z)))
            _check(_outside_roads(sample, road_list), "%s intrudes into a live road: %s" % [label, sample])


func _outside_roads(point: Vector2, road_list: Array[Dictionary]) -> bool:
    for road in road_list:
        var line: PackedVector3Array = road["centerline"]
        var margin: float = float(road["width_m"]) * 0.5
        for index in range(1, line.size()):
            var nearest := Geometry2D.get_closest_point_to_segment(point, _xz(line[index - 1]), _xz(line[index]))
            if point.distance_to(nearest) < margin:
                return false
    return true


func _check_route(space: PhysicsDirectSpaceState3D, driver: CivicPlayerController,
        route_name: String, points: PackedVector3Array) -> void:
    var player_shape := driver.get_node("CollisionShape3D") as CollisionShape3D
    var probe := PhysicsShapeQueryParameters3D.new()
    probe.shape = player_shape.shape
    probe.collision_mask = driver.collision_mask
    probe.exclude = [driver.get_rid()]
    for index in range(1, points.size()):
        var start := points[index - 1]
        var finish := points[index]
        var side := (finish - start).normalized().cross(Vector3.UP)
        var count := maxi(1, ceili(start.distance_to(finish) / ROUTE_SAMPLE_M))
        for offset: float in [-APPROACH_MARGIN_M, 0.0, APPROACH_MARGIN_M]:
            # Extra side samples reserve width from static world props. The
            # exact walking line also checks the player's bike/vehicle sweep.
            probe.collision_mask = driver.collision_mask
            if is_zero_approx(offset):
                probe.collision_mask |= PLAYER_SWEEP_LAYERS
            var previous_height := INF
            for step in range(count + 1):
                var path_point := start.lerp(finish, float(step) / count) + side * offset
                var floor_hit := _floor_at(space, path_point, path_point.y)
                var failure_context := "%s near %s" % [route_name, path_point]
                samples += 1
                _check(not floor_hit.is_empty(), "%s lacks a solid walking surface" % failure_context)
                if floor_hit.is_empty():
                    continue
                var height: float = floor_hit["position"].y
                var normal: Vector3 = floor_hit["normal"]
                _check(normal.y >= 0.7 and absf(height) <= 0.12,
                    "%s has an unsuitable floor at Y=%s" % [failure_context, height])
                _check(is_inf(previous_height) or absf(previous_height - height) <= 0.10,
                    "%s has an abrupt curb transition" % failure_context)
                previous_height = height
                path_point.y = height + player_shape.position.y + 0.012
                probe.transform = Transform3D(Basis.IDENTITY, path_point)
                var blockers := space.intersect_shape(probe, 1)
                _check(blockers.is_empty(), "%s is blocked by %s" % [failure_context, _hit_label(blockers)])


func _check_event_anchors(city: Node3D, space: PhysicsDirectSpaceState3D,
        driver: CivicPlayerController) -> void:
    var props := city.get_node_or_null(PROP_GROUP)
    if props == null:
        return
    var events := [
        Challenges.site("north_east"),
        Challenges.site("legacy_litter", Challenges.LITTER),
        {"label": "existing sanitation route ends", "source": Cleanup.HELPER_START,
            "destination": Cleanup.HELPER_DESTINATION},
    ]
    var player_shape := driver.get_node("CollisionShape3D") as CollisionShape3D
    var probe := PhysicsShapeQueryParameters3D.new()
    probe.shape = player_shape.shape
    probe.collision_mask = driver.collision_mask
    for event: Dictionary in events:
        for key in ["source", "destination"]:
            var point: Vector3 = event[key]
            probe.transform = Transform3D(Basis.IDENTITY, point + player_shape.position)
            var blocked := false
            for hit in space.intersect_shape(probe):
                var collider := hit.get("collider") as Node
                if collider != null and props.is_ancestor_of(collider):
                    blocked = true
                    break
            _check(not blocked, "%s %s is clear of the new market props" % [event["label"], key])


func _floor_at(space: PhysicsDirectSpaceState3D, point: Vector3, expected_y: float,
        excluded: Array[RID] = []) -> Dictionary:
    var from := Vector3(point.x, expected_y + 0.25, point.z)
    var to := Vector3(point.x, expected_y - 0.20, point.z)
    return space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1, excluded))


func _walk(driver: CivicPlayerController, points: PackedVector3Array) -> bool:
    for target in points:
        var horizontal := _xz(target)
        var frame_limit := ceili(_xz(driver.global_position).distance_to(horizontal)
            / driver.walk_speed * Engine.physics_ticks_per_second) + 80
        for frame in range(frame_limit):
            var delta := horizontal - _xz(driver.global_position)
            var speed := _xz(driver.velocity)
            if delta.length() <= 0.16 and speed.length() <= 0.28:
                break
            if driver.global_position.x < 4.35:
                push_error("Player left the east sidewalk for a live traffic lane at %s" % driver.global_position)
                _set_axis(&"move_right", &"move_left", 0.0)
                _set_axis(&"move_forward", &"move_back", 0.0)
                return false
            var toward := delta.normalized()
            var approach_speed := maxf(0.0, speed.dot(toward))
            var braking_distance := approach_speed * approach_speed / (2.0 * driver.acceleration)
            if delta.length() <= maxf(0.10, braking_distance + 0.015):
                toward = Vector2.ZERO
            var camera_forward := _xz(-driver.camera.global_basis.z).normalized()
            var camera_right := _xz(driver.camera.global_basis.x).normalized()
            _set_axis(&"move_right", &"move_left", toward.dot(camera_right))
            _set_axis(&"move_forward", &"move_back", toward.dot(camera_forward))
            await physics_frame
        _set_axis(&"move_right", &"move_left", 0.0)
        _set_axis(&"move_forward", &"move_back", 0.0)
        await _frames(5)
        if _xz(driver.global_position).distance_to(horizontal) > 0.23 or not driver.is_on_floor():
            push_error("Walking stopped at %s on the way to %s" % [driver.global_position, target])
            return false
    return true


func _set_axis(positive: StringName, negative: StringName, value: float) -> void:
    Input.action_release(positive)
    Input.action_release(negative)
    if absf(value) > 0.025:
        Input.action_press(positive if value > 0.0 else negative, minf(1.0, absf(value)))


func _frames(count: int) -> void:
    for frame in range(count):
        await physics_frame


func _xz(point: Vector3) -> Vector2:
    return Vector2(point.x, point.z)


func _hit_label(hits: Array[Dictionary]) -> String:
    return "none" if hits.is_empty() else str(hits[0].get("collider"))


func _check(condition: bool, message: String) -> void:
    checks += 1
    if not condition:
        failures += 1
        # Consecutive samples can hit the same obstruction. Avoid drowning the log.
        if failures <= 16:
            push_error(message)
