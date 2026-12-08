extends SceneTree
var count: int = 0
var failures: int = 0
const South = preload("res://scripts/world/world_005_south_riverfront.gd")
const ZONES = preload("res://scripts/world/living_city_zones.gd")

func _initialize() -> void:
    call_deferred("_run")

func check(ok: bool, why: String) -> void:
    count += 1
    if not ok:
        failures += 1
        push_error(why)

func _xyz(at: Vector3) -> Vector2:
    return Vector2(at.x,at.z)

func _axis(positive: StringName, negative: StringName, value: float) -> void:
    Input.action_release(positive)
    Input.action_release(negative)
    if absf(value) > 0.025:
        Input.action_press(positive if value > 0 else negative, minf(1.0, absf(value)))

func _frames(frame_count: int) -> void:
    for i in range(frame_count):
        await physics_frame

func _walk(driver: CivicPlayerController, points: PackedVector3Array) -> bool:
    for target in points:
        var remaining: float = _xyz(driver.global_position).distance_to(_xyz(target))
        for i in range(int(ceilf(remaining / driver.walk_speed * 60.0)) + 145):
            if _xyz(driver.global_position).distance_to(_xyz(target)) <= 0.36:
                break
            var toward: Vector2 = (_xyz(target) - _xyz(driver.global_position)).normalized()
            var forward: Vector2 = _xyz(-driver.camera.global_transform.basis.z).normalized()
            var right: Vector2 = _xyz(driver.camera.global_transform.basis.x).normalized()
            _axis(&"move_right", &"move_left", toward.dot(right))
            _axis(&"move_forward", &"move_back", toward.dot(forward))
            await physics_frame
        _axis(&"move_right",&"move_left",0.0)
        _axis(&"move_forward",&"move_back",0.0)
        if _xyz(driver.global_position).distance_to(_xyz(target)) > 0.58:
            print("Blocked approaching ",target," from ",driver.global_position)
            return false
        await _frames(20)
    return true

func _seed(driver: CivicPlayerController, at: Vector3) -> void:
    driver.global_position = at
    driver.velocity = Vector3.ZERO
    await _frames(25)

func _run() -> void:
    var world = (load("res://scenes/core/main.tscn") as PackedScene).instantiate()
    root.add_child(world)
    await _frames(6)
    var driver: CivicPlayerController = world.player
    # True movement through the city-side opening, no warp between steps.
    await _seed(driver,Vector3(40.5,0.3,137.5))
    var north_mall := PackedVector3Array([Vector3(40.5,0,153.5),Vector3(22,0,153.5),South.MALL_ACTION])
    check(await _walk(driver,north_mall),"city-side Station Mall door is physically passable")
    check(_xyz(driver.global_position).distance_to(_xyz(South.MALL_ACTION)) < 1.3 and driver.is_on_floor(),
        "player stands on the mall atrium floor after walking")
    await _seed(driver,Vector3(22,0.3,197.0))
    check(await _walk(driver,PackedVector3Array([Vector3(22,0,188.4),South.MALL_ACTION])),
        "old main Station Mall entrance still works")
    var garden := world.get_node_or_null("Neighborhood/CommunityGarden")
    check(garden != null, "Community Garden is built before campaign completion")
    await _seed(driver,Vector3(5.10,0.3,-33.0))
    var goal: Vector3 = ZONES.by_id("garden")["position"]
    check(await _walk(driver,PackedVector3Array([Vector3(8,0,-33),goal])),
        "player walks from central sidewalk into Community Garden")
    check(driver.is_on_floor() and ZONES.nearby(driver.global_position).has("garden"),
        "garden map marker lands on reachable ground")
    await _seed(driver,Vector3(-40.5,0.3,138))
    check(await _walk(driver,PackedVector3Array([Vector3(-40.5,0,153.5),Vector3(-22,0,153.5),South.PARK_ACTION])),
        "city-side Riverfront Park path leads inside on foot")
    world.free()
    print("CIVIC_CITY_ACCESS_WALK %d checks, %d failures" % [count,failures])
    quit(0 if failures==0 else 1)
