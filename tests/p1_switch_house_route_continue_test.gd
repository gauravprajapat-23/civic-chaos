extends SceneTree
## Actual host route after synthetic setup adjacent to the authored bike.
## Subsequent movement through the house and between parked vehicles uses
## real game input/collision; final save and Continue use isolated test data.
var count: int = 0
var failures: int = 0
const HOUSE = preload("res://scripts/world/world_007_pilot_house.gd")
const Repo = preload("res://scripts/core/save_repository.gd")
const MenuScene = preload("res://scenes/core/menu.tscn")
const PATH := "user://p1_switch_house_route_continue_test.json"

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

func _clean() -> void:
    for suffix in ["", ".bak", ".tmp", ".bak.tmp"]:
        if FileAccess.file_exists(PATH + suffix):
            DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH + suffix))

func _same_parked(left: Dictionary, right: Dictionary) -> bool:
    if left.is_empty() or right.is_empty() or left["vehicles"].size() != right["vehicles"].size():
        return false
    for i in range(left["vehicles"].size()):
        var a: Dictionary = left["vehicles"][i]
        var b: Dictionary = right["vehicles"][i]
        if a["id"] != b["id"] or a["kind"] != b["kind"]:
            return false
        for axis in range(3):
            if absf(float(a["position"][axis]) - float(b["position"][axis])) > 0.05:
                return false
        if absf(angle_difference(float(a["yaw"]), float(b["yaw"]))) > 0.02:
            return false
    return true

func _run() -> void:
    _clean()
    var world = (load("res://scenes/core/main.tscn") as PackedScene).instantiate()
    world.checkpoint_path = PATH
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
    # The house-side parking car points west. Reverse east on the actual
    # supported street toward the previously parked bike, then brake before
    # reaching its physical footprint. No transform teleport is used here.
    Input.action_press("move_back")
    for frame in range(260):
        if car.global_position.distance_to(bike.global_position) <= 5.0:
            break
        await physics_frame
    Input.action_release("move_back")
    Input.action_press("jump")
    await _frames(35)
    Input.action_release("jump")
    check(car.global_position.distance_to(car_start)>0.80,"drive the car without changing characters")
    check(car.global_position.distance_to(bike.global_position) <= 6.0 and car.global_position.distance_to(bike.global_position) >= 2.8,
        "parked car reached the bicycle vicinity without overlapping it")
    driver.try_interact()
    await _frames(40)
    check(driver.city_car==null and driver.visual.visible and driver.is_on_floor(),
        "park and return to the same on-foot avatar")
    var gate := home.get_node("FrontGate") as AnimatableBody3D
    check(gate.opened and gate.collision_layer == (1 | 16), "gate remains open through the street/house/parking route")
    # The car is now beside the bike and obstructs the direct gate approach.
    # Walk around it on the street side rather than forcing through its
    # collision or teleporting the avatar back inside.
    print("ROUTE PARKED EXIT ", driver.global_position, " car ", car.global_position, " bike ", bike.global_position)
    check(await _walk(driver,PackedVector3Array([Vector3(-15.0,0,4.0),Vector3(-13.0,0,4.0)])),
        "walk to clear sidewalk away from both parked vehicles")
    await _frames(36)
    check(is_equal_approx(driver.spring_arm.spring_length, 4.0), "clear outdoor Save position retains walking camera")
    print("ROUTE POSES ", driver.global_position, " car ", car.global_position, " bike ", bike.global_position, " gate ", gate.opened)
    var saved_ok: bool = world._save_gameplay_checkpoint()
    check(saved_ok, "actual street/house/parked vehicle route checkpoint saved: " + world.status_label.text)
    var selected: Dictionary = Repo.read_save_detail(PATH)
    check(bool(selected.get("ok", false)), "verified persisted route generation available")
    if not saved_ok or not bool(selected.get("ok", false)):
        world.free()
        _clean()
        quit(1)
        return
    var payload: Dictionary = selected["data"]
    print("ROUTE LOCAL PREFLIGHT ", world._prepare_property_checkpoint(payload).get("reason", "ok"))
    var saved_parked: Dictionary = payload.get("parked_vehicles_checkpoint", {})
    var expected: Vector3 = Vector3(float(payload["player"]["x"]), float(payload["player"]["y"]), float(payload["player"]["z"]))
    var parked_distance: float = car.global_position.distance_to(bike.global_position)
    check(not saved_parked.is_empty() and bool(payload["door_checkpoint"]["doors"][0]["opened"]), "route save records both parked identities and open gate")
    world.queue_free()
    await process_frame
    var menu: Control = MenuScene.instantiate() as Control
    menu.checkpoint_path = PATH
    root.add_child(menu)
    current_scene = menu
    check(menu.continue_button.visible and not menu.continue_button.disabled, "fresh actual menu exposes Continue")
    menu.continue_button.pressed.emit()
    for frame in range(12):
        await process_frame
        if is_instance_valid(current_scene) and current_scene.name == "Main":
            break
    if not is_instance_valid(current_scene) or current_scene.name != "Main":
        _clean()
        push_error("actual Continue did not enter Main")
        quit(1)
        return
    var resumed: Node3D = current_scene as Node3D
    resumed.checkpoint_path = PATH
    await _frames(36)
    var resumed_gate: AnimatableBody3D = resumed.get_node("Neighborhood/Building_-1_1/FrontGate")
    var resumed_car: CivicDriveableCityCar = resumed.get_node("PilotPracticeCar")
    var resumed_bike: CivicRideableBike = resumed.get_node("PilotPracticeBike")
    print("ROUTE RESTORE STATUS ", resumed.status_label.text, " blocked ", resumed._checkpoint_save_blocked, " player ", resumed.player.global_position)
    check(not resumed._checkpoint_save_blocked and resumed.player.global_position.distance_to(expected) <= 0.25,
        "fresh Continue recovered the actual clear sidewalk player position")
    check(bool(resumed_gate.call("checkpoint_open")) and is_equal_approx(resumed.player.spring_arm.spring_length, 4.0),
        "fresh Continue recovered opened gate and outdoor camera")
    check(_same_parked(CivicParkedVehicleCheckpoint.capture(resumed._checkpoint_vehicles()), saved_parked),
        "fresh Continue recovered every actual parked pose and stable identity")
    check(absf(resumed_car.global_position.distance_to(resumed_bike.global_position)-parked_distance) <= 0.08 and resumed.player.city_car == null and resumed.player.ridden_bike == null,
        "fresh Continue retains the actual parked car/bike spacing and unmounted avatar")
    resumed.queue_free()
    await process_frame
    _clean()
    print("CIVIC_SWITCH_HOUSE_ROUTE %d checks, %d failures" % [count,failures])
    if failures == 0:
        print("CIVIC_CHAOS_P1_SWITCH_HOUSE_ROUTE_CONTINUE_PASS checks=%d failures=%d" % [count, failures])
    quit(0 if failures==0 else 1)
