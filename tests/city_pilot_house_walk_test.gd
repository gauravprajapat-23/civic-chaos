extends SceneTree
var count: int = 0
var failures: int = 0
const HOUSE = preload("res://scripts/world/world_007_pilot_house.gd")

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
    await _frames(10)
    var driver: CivicPlayerController = world.player
    var home := world.get_node_or_null("Neighborhood/Building_-1_1") as Node3D
    check(home != null and home.get_node_or_null("ContinuousStairCollision") != null,
        "world builds the house instead of its old solid shell")
    if home == null or home.get_node_or_null("ContinuousStairCollision") == null:
        world.free()
        quit(1)
        return
    var bike := world.get_node("PilotPracticeBike") as CivicRideableBike
    await _seed(driver,bike.to_global(Vector3(-1.25,0.18,0.10)))
    driver.try_interact()
    check(driver.ridden_bike==bike,"start the neighborhood route by using the parked bike")
    var bike_start := driver.global_position
    Input.action_press("move_forward")
    await _frames(41)
    Input.action_release("move_forward")
    Input.action_press("jump")
    await _frames(29)
    Input.action_release("jump")
    check(driver.global_position.distance_to(bike_start)>0.85,"ride toward the pilot house")
    driver.try_interact()
    await _frames(44)
    check(driver.ridden_bike==null,"brake and park the bike beside the house")
    check(await _walk(driver,PackedVector3Array([Vector3(-10.68,0,4.50),Vector3(-13.0,0,4.50),home.to_global(Vector3(0,0,-7.92))])),
        "walk from the parked bike to the house")
    check(is_equal_approx(driver.spring_arm.spring_length, 4.0), "sidewalk keeps the original walking camera")
    var enter := PackedVector3Array([Vector3(0,0,-6.3),Vector3(0,0,-3.9), Vector3(0,0,-0.91),Vector3(-3.0,0,-0.91)])
    for i in range(enter.size()):
        enter[i] = home.to_global(enter[i])
    check(await _walk(driver,enter),"walk from sidewalk through the gate and kitchen doorway")
    check(driver.is_on_floor() and absf(driver.global_position.y-HOUSE.GROUND)<0.12,
        "kitchen floor is solid")
    await _frames(36)
    check(is_equal_approx(driver.spring_arm.spring_length, 1.95) and driver.spring_arm.collision_mask == 1,
        "kitchen uses a shorter camera arm while preserving wall collision")
    var climb := PackedVector3Array([Vector3(0,0,-0.91),Vector3(1.45,0,0.5),Vector3(1.45,0,4.69),
        Vector3(HOUSE.STAIR_X,0,4.69),Vector3(HOUSE.STAIR_X,0,2.45),
        Vector3(HOUSE.STAIR_X,0,-2.67),Vector3(-1.60,0,-2.67),
        Vector3(-1.60,0,2.78)])
    for i in range(climb.size()):
        climb[i] = home.to_global(climb[i])
    check(await _walk(driver,climb),"walk upstairs via the stair flight into the upper room")
    check(driver.is_on_floor() and absf(driver.global_position.y-HOUSE.UPPER)<0.18,
        "player is on the actual upper-floor collision, not underneath it")
    check(is_equal_approx(driver.spring_arm.spring_length, 1.95), "the upper room keeps the indoor camera")
    var exit_route := PackedVector3Array([Vector3(-1.60,0,-2.67),Vector3(HOUSE.STAIR_X,0,-2.67),
        Vector3(HOUSE.STAIR_X,0,2.45),Vector3(HOUSE.STAIR_X,0,4.69),
        Vector3(1.45,0,4.69),Vector3(1.45,0,0.5),Vector3(0,0,-3.9),Vector3(0,0,-7.92)])
    for i in range(exit_route.size()):
        exit_route[i] = home.to_global(exit_route[i])
    check(await _walk(driver,exit_route),"descend the flight and leave through the same gate")
    check(driver.is_on_floor() and absf(driver.global_position.y-HOUSE.GROUND)<0.15,
        "return safely to the sidewalk")
    await _frames(36)
    check(is_equal_approx(driver.spring_arm.spring_length, 4.0) and is_equal_approx(driver.camera_pivot.position.y, 1.5),
        "exiting restores the original walking camera and pivot")
    var car := world.get_node("PilotPracticeCar") as CivicDriveableCityCar
    check(await _walk(driver,PackedVector3Array([Vector3(-17.65,0,4.53),Vector3(-18.08,0,4.53),car.to_global(Vector3(1.70,0,0.14))])),
        "walk from the same house exit to the practice car")
    driver.try_interact()
    check(driver.city_car==car,"use the parked practice car on the same walk")
    var car_start := car.global_position
    Input.action_press("move_forward")
    await _frames(39)
    Input.action_release("move_forward")
    Input.action_press("jump")
    await _frames(30)
    Input.action_release("jump")
    check(car.global_position.distance_to(car_start)>0.80,"drive the car without changing characters")
    driver.try_interact()
    await _frames(40)
    check(driver.city_car==null and driver.visual.visible and driver.is_on_floor(),
        "park and return to the same on-foot avatar")
    var gate := home.get_node("FrontGate") as AnimatableBody3D
    check(gate.opened and gate.collision_layer == (1 | 16), "gate starts open with a physical interaction body")
    await _seed(driver, home.to_global(Vector3(0,0.25,-4.65)))
    gate.interact(driver)
    await _frames(5)
    check(gate.opened, "a player in the gate sweep prevents movement")
    await _seed(driver, home.to_global(Vector3(0.89,0.25,-7.72)))
    driver.camera_pivot.rotation.y = PI
    await _frames(8)
    driver.try_interact()
    await _frames(5)
    check(not gate.opened, "normal E/USE camera targeting closes the gate when clear")
    await _seed(driver, home.to_global(Vector3(0,0.25,-7.72)))
    check(not await _walk(driver,PackedVector3Array([home.to_global(Vector3(0,0,-4.50))])),
        "closed gate physically stops walking through the entrance")
    await _seed(driver, home.to_global(Vector3(0,0.25,-7.72)))
    driver.try_interact()
    await _frames(5)
    check(gate.opened and await _walk(driver,PackedVector3Array([home.to_global(Vector3(0,0,-4.50))])),
        "gate reopens and lets the player walk inside again")
    world.free()
    print("CIVIC_PILOT_HOUSE %d checks, %d failures" % [count,failures])
    quit(0 if failures==0 else 1)
