extends SceneTree
var checked := 0
var failures := 0

func _initialize() -> void:
    call_deferred("_run")

func check(ok: bool, why: String) -> void:
    checked += 1
    if not ok:
        failures += 1
        push_error(why)

func frames(n:int) -> void:
    for i in range(n):
        await physics_frame

func place(root_node: Node3D, at: Vector3) -> StaticBody3D:
    var wall := StaticBody3D.new()
    wall.position=at
    wall.collision_layer=1
    wall.collision_mask=0
    var cs := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size=Vector3(0.66,1.3,0.72)
    cs.shape=shape
    wall.add_child(cs)
    root_node.add_child(wall)
    return wall

func _run() -> void:
    var world = (load("res://scenes/core/main.tscn") as PackedScene).instantiate()
    root.add_child(world)
    await frames(15)
    var car := world.get_node_or_null("PilotPracticeCar") as CivicDriveableCityCar
    var driver: CivicPlayerController = world.player
    check(car!=null,"The standard city spawns a player-only practice car.")
    if not is_instance_valid(car):
        quit(1)
        return
    driver.global_position=car.to_global(Vector3(1.75,0.15,0.15))
    driver.velocity=Vector3.ZERO
    await frames(24)
    driver.try_interact()
    check(driver.city_car==car and car.has_driver(),"Normal USE mounts from an open side.")
    if driver.city_car != car:
        push_error("Mount failed, player %s, car %s" % [driver.global_position,car.global_position])
        world.free()
        quit(1)
        return
    check(not driver.visual.visible and driver.collision_layer==0,"Only the seated edition of the character is drawn.")
    var seated := car.get_node("SeatedPlayer") as Node3D
    for path in ["Head/Face","Head/HairCap","Torso/Shirt","Hips","LeftLeg/Shoe","RightArm/Hand"]:
        var standing := driver.visual.get_node(path) as MeshInstance3D
        var sitting := seated.get_node(path) as MeshInstance3D
        check(standing.mesh==sitting.mesh and standing.material_override==sitting.material_override
            and standing.scale.is_equal_approx(sitting.scale),"Mesh, outfit and scale are identical for "+path)
    check(not world._save_gameplay_checkpoint() and not world._load_gameplay_checkpoint(),"Cannot save or load from the driver's seat.")
    check(not driver.request_safe_restore(Vector3.ZERO,0.0) and not driver.restore_now_safe(Vector3.ZERO,0.0),
        "Lower-level restore APIs also preserve the mounted vehicle and reject relocation.")
    var origin := car.global_position
    Input.action_press("move_forward")
    await frames(55)
    check(car.global_position.distance_to(origin)>0.80 and car.speed_mps>0,
        "Throttle moves the practice car through the real neighborhood.")
    check(not driver.exit_city_car(),"Cannot exit a moving vehicle.")
    var old_yaw := car.rotation.y
    Input.action_press("move_right")
    await frames(10)
    Input.action_release("move_right")
    Input.action_release("move_forward")
    check(angle_difference(old_yaw,car.rotation.y)<-0.035,"D steers right in forward motion.")
    Input.action_press("jump")
    await frames(35)
    Input.action_release("jump")
    check(absf(car.speed_mps)<0.05,"Brake stops the car before exiting.")
    var stopped_at := car.global_position
    Input.action_press("move_back")
    await frames(18)
    Input.action_release("move_back")
    check(car.speed_mps<0 and car.global_position.distance_to(stopped_at)>0.12,"Reverse actually moves the car backwards.")
    Input.action_press("jump")
    await frames(22)
    Input.action_release("jump")
    var front_wall := place(world,car.to_global(Vector3(0,0.8,-2.40)))
    var car_at_wall := car.global_position
    await frames(2)
    Input.action_press("move_forward")
    await frames(36)
    Input.action_release("move_forward")
    check(car_at_wall.distance_to(car.global_position)<0.40 and absf(car.speed_mps)<0.20,
        "A solid object stops the actual car footprint rather than only the avatar.")
    front_wall.queue_free()
    await frames(3)
    var blocks := [
        place(world,car.to_global(Vector3(CivicDriveableCityCar.STAND_OFF,0.7,0.1))),
        place(world,car.to_global(Vector3(-CivicDriveableCityCar.STAND_OFF,0.7,0.1))),
    ]
    await frames(3)
    check(not driver.exit_city_car() and driver.city_car==car,"Two obstructions deny the exit without detaching the player.")
    for box in blocks:
        box.queue_free()
    await frames(4)
    var bike := world.get_node("PilotPracticeBike") as CivicRideableBike
    var preferred_exit := car.to_global(Vector3(CivicDriveableCityCar.STAND_OFF,0.0,0.10))
    bike.global_position = preferred_exit
    bike.global_rotation = car.global_rotation
    var other_wall := place(world,car.to_global(Vector3(-CivicDriveableCityCar.STAND_OFF,0.7,0.1)))
    await frames(4)
    check(bike.rider==null and bike.collision_layer==16,"Parked motorcycle uses its dedicated collision layer.")
    var denied := not driver.exit_city_car()
    check(denied and driver.city_car==car and car.has_driver(),
        "A parked bike and an obstacle opposite it keep the driver seated.")
    if not denied:
        world.free()
        quit(1)
        return
    other_wall.queue_free()
    # Non-solid civic interaction objects share layer 16 with the bike.
    var marker := place(world,car.to_global(Vector3(-CivicDriveableCityCar.STAND_OFF,0.7,0.1)))
    marker.collision_layer=16
    await frames(3)
    driver.try_interact()
    await frames(40)
    check(car.to_local(driver.global_position).x < -1.0,
        "USE picks the clear side and ignores the non-solid interaction marker.")
    check(driver.city_car==null and not car.has_driver() and car.get_node_or_null("SeatedPlayer")==null,"USE parks and removes the seated representation.")
    check(driver.visual.visible and driver.collision_layer==2 and driver.is_on_floor(),"Walking identity, collision and floor support return.")
    check(is_equal_approx(driver.spring_arm.spring_length,4.0),"Walking camera recovers after exit.")
    world.free()
    print("CIVIC_PRACTICE_CAR %d checks, %d failures" % [checked,failures])
    quit(1 if failures else 0)
