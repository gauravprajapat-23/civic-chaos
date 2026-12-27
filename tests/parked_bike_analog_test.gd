extends SceneTree
## Actual physics regression: analogue walking, marker pass-through and parked
## motorcycle collision; no use of the new implementation's private constants.
const Player = preload("res://scenes/player/player_root.tscn")
const Vehicle = preload("res://scenes/traffic/vehicle_agent.tscn")
const Bike = preload("res://scripts/world/rideable_bike.gd")
const PracticeCar = preload("res://scripts/world/driveable_city_car.gd")
const Walkers = preload("res://scripts/npc/district_pedestrians.gd")
var failures := 0
var checks := 0

func _initialize() -> void:
    call_deferred("_run")

func check(ok: bool, label: String) -> void:
    checks += 1
    if not ok:
        failures += 1
        push_error(label)

func frames(n: int) -> void:
    for i in range(n):
        await physics_frame

func box(stage: Node3D, at: Vector3, dims: Vector3, layer: int) -> StaticBody3D:
    var body := StaticBody3D.new()
    body.collision_layer = layer
    body.collision_mask = 0
    body.position = at
    var cs := CollisionShape3D.new()
    cs.name = "CollisionShape3D"
    var shape := BoxShape3D.new()
    shape.size = dims
    cs.shape = shape
    body.add_child(cs)
    stage.add_child(body)
    return body

func _horizontal_speed(player: CivicPlayerController) -> float:
    return Vector2(player.velocity.x, player.velocity.z).length()

func _walk_speed(player: CivicPlayerController, at: Vector3, strength: float, diagonal: bool = false) -> float:
    player.global_position = at
    player.velocity = Vector3.ZERO
    await frames(8)
    Input.action_press("move_forward", strength)
    if diagonal:
        Input.action_press("move_right", strength)
    await frames(70)
    var actual := _horizontal_speed(player)
    Input.action_release("move_forward")
    Input.action_release("move_right")
    await frames(22)
    return actual

func _run() -> void:
    for action in ["move_forward", "move_back", "move_left", "move_right", "look_left",
        "look_right", "look_up", "look_down", "jump", "sprint", "interact"]:
        if not InputMap.has_action(action):
            InputMap.add_action(action)
    var stage := Node3D.new()
    root.add_child(stage)
    box(stage, Vector3(0,-0.25,0),Vector3(160,0.5,160),1)
    var player := Player.instantiate() as CivicPlayerController
    player.position = Vector3(0,0.1,15)
    stage.add_child(player)
    var speeds: Array[float] = []
    for strength in [0.2,0.5,1.0]:
        speeds.append(await _walk_speed(player, Vector3(0,0.1,15), strength))
    var diagonal := await _walk_speed(player, Vector3(0,0.1,15),0.5,true)
    print("Actual analogue speeds ",speeds," diagonal ",diagonal)
    check(absf(speeds[0]-player.walk_speed*0.2)<0.15, "20 percent analogue tilt commands 20 percent walking speed")
    check(absf(speeds[1]-player.walk_speed*0.5)<0.15, "50 percent analogue tilt commands half walking speed")
    check(absf(speeds[2]-player.walk_speed)<0.15, "Full keyboard/stick speed unchanged")
    check(diagonal>speeds[1]+0.3 and diagonal<speeds[2], "Diagonal retains partial magnitude with no speed boost")
    var marker := box(stage, Vector3(0,0.8,10),Vector3(1.1,1.6,1.1),16)
    player.global_position=Vector3(0,0.1,12)
    player.velocity=Vector3.ZERO
    await frames(8)
    Input.action_press("move_forward")
    await frames(65)
    Input.action_release("move_forward")
    check(player.global_position.z<9.0,"Interaction-only marker does not physically stop walking")
    marker.position=Vector3(30,0.8,30)
    var bike := Bike.new() as CivicRideableBike
    bike.position=Vector3(0,0.1,10)
    stage.add_child(bike)
    player.global_position=Vector3(0,0.1,13)
    player.velocity=Vector3.ZERO
    await frames(8)
    Input.action_press("move_forward")
    await frames(85)
    Input.action_release("move_forward")
    check(player.global_position.z>11.60 and player.global_position.z<12.6,"Parked bike's full rear wheel footprint stops the actual walker")
    check(player.is_on_floor(),"Obstacle does not become a player floor")
    # Keep the player far away so the following vehicle probe can only hit the bike.
    player.global_position=Vector3(25,0.1,25)
    player.velocity=Vector3.ZERO
    var traffic := Vehicle.instantiate() as CivicVehicleAgent
    traffic.position=Vector3(20,0,20)
    stage.add_child(traffic)
    await frames(3)
    var bike_pose := Transform3D(Basis.IDENTITY,Vector3(0,0.1,10))
    check(traffic.footprint_blocked_at(bike_pose),"NPC vehicle footprint refuses parked bike")
    marker.position=Vector3(0,0.8,5)
    await frames(3)
    check(not traffic.footprint_blocked_at(Transform3D(Basis.IDENTITY,Vector3(0,0.1,5))),"NPC vehicle footprint ignores non-solid civic marker")
    var graph:=CivicRoadGraph.new()
    var lane:=CivicLaneData.new()
    lane.lane_id=1
    lane.centerline=PackedVector3Array([Vector3(0,0,16),Vector3(0,0,-16)])
    check(graph.add_lane(lane) and traffic.configure(graph,PackedInt32Array([1]),CivicVehicleProfile.new()),"Configure a real NPC lane through bike and marker")
    await frames(3)
    for i in range(140):
        traffic.advance_fixed(0.05)
        await physics_frame
    check(traffic.global_position.z>12.8 and traffic.global_position.z<15.5 and traffic.speed_mps<0.1,
        "Actual NPC traffic advances then stops before parked motorcycle without overlap")
    bike.position=Vector3(15,0.1,10)
    await frames(3)
    for i in range(180):
        traffic.advance_fixed(0.05)
        await physics_frame
        if traffic.global_position.z<3.0:
            break
    check(traffic.global_position.z<3.0,"Actual NPC resumes through non-solid marker when parked bike moves away")
    traffic.position=Vector3(20,0,20)
    traffic.active=false
    bike.position=Vector3(0,0.1,10)
    var walkers := Walkers.new()
    stage.add_child(walkers)
    await frames(3)
    walkers.set_physics_process(false)
    check(walkers._swept_path_blocked(0,Vector3(0,0.23,13),Vector3(0,0.23,9)),"Actual NPC walking sweep refuses parked motorcycle")
    check(not walkers._swept_path_blocked(0,Vector3(0,0.23,6),Vector3(0,0.23,4)),"NPC walking sweep ignores interaction-only marker")
    walkers.queue_free()
    traffic.queue_free()
    marker.position=Vector3(0,0.8,-3.0)
    bike.position=Vector3(0,0.1,-12)
    player.global_position=Vector3(1.75,0.1,0)
    player.velocity=Vector3.ZERO
    var car := PracticeCar.new() as CivicDriveableCityCar
    car.position=Vector3(0,0.035,0)
    stage.add_child(car)
    await frames(8)
    var mounted := player.enter_city_car(car)
    check(mounted,"Actual player mounts practice car")
    if mounted:
        Input.action_press("move_forward")
        await frames(120)
        Input.action_release("move_forward")
        check(car.global_position.z < -4.0,"Player car drives past interaction marker")
        check(car.global_position.z > -8.65,"Player car stops before full parked bike front/rear envelope")
        Input.action_press("jump")
        await frames(30)
        Input.action_release("jump")
        check(absf(car.speed_mps)<0.05,"Brake still stops car")
        check(player.exit_city_car(),"Exit into clear side remains possible")
    bike.position=Vector3(15,0.1,0)
    marker.position=Vector3(30,0.8,30)
    player.global_position=Vector3(16.35,0.1,0)
    player.velocity=Vector3.ZERO
    await frames(8)
    var bike_mounted:=player.mount_bike(bike)
    check(bike_mounted,"Own parked footprint never blocks a legitimate mount")
    if bike_mounted:
        check(bike.collision_layer==0,"Mounted bike retains disabled interaction body")
        await frames(23)
        check(player.dismount_bike(),"Bike still parks to a tested free side")
        await frames(3)
        check(bike.collision_layer==16 and bike.rider==null,"Parked interaction layer remains compatible")
    stage.queue_free()
    await frames(2)
    print("CIVIC_CHAOS_PARKED_BIKE_ANALOG_PASS checks=%d failures=%d" %[checks,failures]) if failures==0 else print("Civic physics checks=%d failures=%d" %[checks,failures])
    quit(0 if failures==0 else 1)
