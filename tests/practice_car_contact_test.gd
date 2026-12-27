extends SceneTree
## Actual practice-car physics: wheel support at road edge, low curb traversal,
## no wheel spin-through on a hard obstacle, and swept orientation at a hitch.
const Player = preload("res://scenes/player/player_root.tscn")
const Car = preload("res://scripts/world/driveable_city_car.gd")
var checks := 0
var failures := 0

func _initialize() -> void:
    call_deferred("_run")

func check(ok: bool, msg: String) -> void:
    checks += 1
    if not ok:
        failures += 1
        push_error(msg)

func frames(n: int) -> void:
    for i in range(n):
        await physics_frame

func box(stage: Node3D, at: Vector3, dimensions: Vector3) -> StaticBody3D:
    var body := StaticBody3D.new()
    body.collision_layer = 1
    body.collision_mask = 0
    body.position = at
    var shape := BoxShape3D.new()
    shape.size = dimensions
    var cs := CollisionShape3D.new()
    cs.name="CollisionShape3D"
    cs.shape = shape
    body.add_child(cs)
    stage.add_child(body)
    return body

func move(car: CivicDriveableCityCar, n:int, throttle:float, brake:bool = false) -> void:
    for i in range(n):
        car.advance(1.0/60.0,0.0,throttle,brake,false)
        await physics_frame

func _run() -> void:
    for action in ["move_forward","move_back","move_left","move_right","look_left",
        "look_right","look_up","look_down","sprint","jump","interact"]:
        if not InputMap.has_action(action):
            InputMap.add_action(action)
    var stage:=Node3D.new()
    root.add_child(stage)
    var floor:=box(stage,Vector3(0,-0.25,0),Vector3(12,0.5,20))
    var player:=Player.instantiate() as CivicPlayerController
    player.position=Vector3(1.75,0.1,0)
    stage.add_child(player)
    var car:=Car.new() as CivicDriveableCityCar
    car.position=Vector3(0,0.035,0)
    stage.add_child(car)
    await frames(8)
    var entered:=player.enter_city_car(car)
    check(entered,"Driver enters actual practice car")
    if not entered:
        quit(1)
        return
    # Manually step the player-controlled car at a fixed physics cadence while
    # preserving the real seated driver. Do not double-step the controller.
    player.set_physics_process(false)
    await move(car,220,1.0)
    var edge_z:=car.global_position.z
    var all_supported:=true
    for x in [-0.86,0.86]:
        for z in [-1.15,1.17]:
            all_supported=all_supported and car.ground_at(car.to_global(Vector3(x,0,z))).is_finite()
    print("Edge stop z=",edge_z," all wheels supported=",all_supported)
    check(edge_z < -7.5 and edge_z > -8.9,"Vehicle reaches edge but front axle never overhangs the unsupported road")
    check(all_supported and absf(car.speed_mps)<0.05,"All four wheels retain ground contact while blocked at edge")
    await move(car,90,-1.0)
    check(car.global_position.z>edge_z+1.0,"Reverse away from the edge remains possible")
    await move(car,40,0.0,true)
    # A low curb is drivable, not a wall and not a reason to strand the car.
    floor.queue_free()
    await frames(3)
    floor=box(stage,Vector3(0,-0.25,5),Vector3(12,0.5,10))
    var curb:=box(stage,Vector3(0,-0.13,-5),Vector3(12,0.5,10))
    car.global_position=Vector3(0,0.035,4)
    car.global_rotation=Vector3.ZERO
    car.speed_mps=0.0
    await frames(3)
    await move(car,135,1.0)
    check(car.global_position.z<-2.0 and absf(car.global_position.y-0.155)<0.07,
        "Low 12cm curb remains traversable on supported road")
    await move(car,40,0.0,true)
    floor.queue_free()
    curb.queue_free()
    await frames(3)
    floor=box(stage,Vector3(0,-0.25,0),Vector3(30,0.5,30))
    var wall:=box(stage,Vector3(0,1.0,-4),Vector3(4.0,2.0,0.4))
    car.global_position=Vector3(0,0.035,0)
    car.speed_mps=0.0
    await frames(3)
    await move(car,110,1.0)
    var at_wall:=car.global_position
    var angle_before:float=car._wheels[0].rotation.x
    await move(car,36,1.0)
    var rolled:=absf(angle_difference(angle_before,car._wheels[0].rotation.x))
    print("Stationary obstacle accepted displacement=",car.global_position.distance_to(at_wall)," wheel roll=",rolled)
    check(car.global_position.distance_to(at_wall)<0.025 and absf(car.speed_mps)<0.05,
        "Actual car stays stopped against wall")
    check(rolled<0.025,"Wheels only animate accepted travel, not rejected throttle")
    wall.queue_free()
    await frames(3)
    car.global_position=Vector3(0,0.035,0)
    car.global_rotation=Vector3.ZERO
    car.speed_mps=9.0
    car._steer=1.0
    # Pole is outside initial and final footprints but in the swept corner.
    var pole_at:=Basis(Vector3.UP,-0.2125)*Vector3(0.925,1.015,-1.935)
    var pole:=box(stage,pole_at,Vector3(0.018,2.0,0.018))
    await frames(3)
    car.advance(0.25,1.0,1.0,false,false)
    var yaw:=car.rotation.y
    print("Swept-corner yaw after 250ms hitch=",yaw)
    check(absf(yaw)<0.02,"A thin obstacle inside the swept yaw arc prevents rotation tunnelling")
    pole.queue_free()
    stage.queue_free()
    await frames(2)
    if failures==0:
        print("CIVIC_CHAOS_PRACTICE_CAR_CONTACT_PASS checks=%d failures=0"%checks)
    else:
        print("Practice car contact checks=%d failures=%d"%[checks,failures])
    quit(0 if failures==0 else 1)
