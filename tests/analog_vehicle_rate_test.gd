extends SceneTree
## R07/R09 actual walk and mounted vehicle motion across 30/60 physics rates.
## The joystick supplies already-deadzoned action strengths. No real hardware
## touch/FPS claim: this is deterministic headless movement acceptance.
const Player=preload("res://scenes/player/player_root.tscn")
const Bike=preload("res://scripts/world/rideable_bike.gd")
const Car=preload("res://scripts/world/driveable_city_car.gd")
var count:=0
var failures:=0

func _initialize()->void:
    call_deferred("_run")

func check(ok:bool,label:String)->void:
    count+=1
    if not ok:
        failures+=1
        push_error(label)

func frames(n:int)->void:
    for i in range(n):
        await physics_frame

func seconds(value:float, rate:int)->void:
    await frames(int(round(value*float(rate))))

func release_inputs()->void:
    for action in ["move_forward","move_back","move_left","move_right","jump","sprint"]:
        Input.action_release(action)

func flat(stage:Node3D)->void:
    var ground:=StaticBody3D.new()
    ground.collision_layer=1
    ground.collision_mask=0
    ground.position.y=-0.25
    var cs:=CollisionShape3D.new()
    cs.name="CollisionShape3D"
    var shape:=BoxShape3D.new()
    shape.size=Vector3(180,0.5,180)
    cs.shape=shape
    ground.add_child(cs)
    stage.add_child(ground)

func walk(player:CivicPlayerController,rate:int,amount:float,diagonal:bool=false)->float:
    release_inputs()
    player.global_position=Vector3(0,0.10,20)
    player.velocity=Vector3.ZERO
    await seconds(0.2,rate)
    if amount>0.0:
        Input.action_press("move_forward",amount)
        if diagonal:
            Input.action_press("move_right",amount)
    await seconds(1.2,rate)
    var speed:=Vector2(player.velocity.x,player.velocity.z).length()
    release_inputs()
    return speed

func scenario(rate:int)->Dictionary:
    Engine.physics_ticks_per_second=rate
    release_inputs()
    await frames(3)
    var stage:=Node3D.new()
    root.add_child(stage)
    flat(stage)
    var player:=Player.instantiate() as CivicPlayerController
    player.position=Vector3(0,0.1,20)
    stage.add_child(player)
    var bike:=Bike.new() as CivicRideableBike
    bike.position=Vector3(-20,0.15,0)
    stage.add_child(bike)
    var car:=Car.new() as CivicDriveableCityCar
    car.position=Vector3(20,0.035,0)
    stage.add_child(car)
    await seconds(0.2,rate)
    var walk_speeds:Array[float]=[]
    for amount in [0.0,0.25,0.5,1.0]:
        walk_speeds.append(await walk(player,rate,amount))
        check(absf(walk_speeds[-1]-player.walk_speed*amount)<0.15,"Walking proportional %.2f input at %dHz"%[amount,rate])
    var diagonal:=await walk(player,rate,1.0,true)
    check(absf(diagonal-player.walk_speed)<0.15,"Full diagonal does not exceed authored keyboard speed at %dHz"%rate)
    var partial_diagonal:=await walk(player,rate,0.25,true)
    check(absf(partial_diagonal-player.walk_speed*sqrt(2.0)*0.25)<0.15,"Partial diagonal preserves magnitude at %dHz"%rate)
    player.global_position=bike.global_position+Vector3(1.35,0,0)
    player.velocity=Vector3.ZERO
    await seconds(0.20,rate)
    var bike_entered:=player.mount_bike(bike)
    check(bike_entered,"Bike mounts through actual safe transfer at %dHz"%rate)
    if not bike_entered:
        stage.queue_free()
        await frames(3)
        return {}
    var low_start:=player.global_position
    var low_heading:=player._bike_heading
    Input.action_press("move_forward",0.15)
    Input.action_press("move_right",0.10)
    await seconds(2.5,rate)
    var bike_low_yaw:=angle_difference(low_heading,player._bike_heading)
    var bike_low_travel:=player.global_position.distance_to(low_start)
    check(absf(player._bike_speed-1.8)<0.15 and bike_low_travel>2.5,"Low analogue throttle really moves the bike at %dHz"%rate)
    check(bike_low_yaw < -0.05 and bike_low_yaw > -0.35,"Fine low-speed steering works on already-deadzoned 0.15/0.10 joystick at %dHz"%rate)
    release_inputs()
    Input.action_press("jump")
    await seconds(1.0,rate)
    release_inputs()
    var bike_start:=player.global_position
    var bike_heading:=player._bike_heading
    Input.action_press("move_forward",0.35)
    Input.action_press("move_right",0.25)
    await seconds(2.0,rate)
    var bike_yaw:=angle_difference(bike_heading,player._bike_heading)
    var bike_speed:=player._bike_speed
    var bike_travel:=player.global_position.distance_to(bike_start)
    check(absf(bike_speed-4.2)<0.15 and bike_travel>4.0,"Partial bike throttle produces real forward travel at %dHz"%rate)
    check(bike_yaw < -0.20 and bike_yaw > -1.1,"Partial bike steering remains responsive, not dead-zoned a second time at %dHz"%rate)
    release_inputs()
    Input.action_press("jump")
    await seconds(1.0,rate)
    release_inputs()
    check(absf(player._bike_speed)<0.05,"Bike braking stops safely at %dHz"%rate)
    var reverse_start:=player.global_position
    Input.action_press("move_back",0.5)
    await seconds(1.2,rate)
    release_inputs()
    check(player._bike_speed< -0.8 and player.global_position.distance_to(reverse_start)>0.5,"Bike partial reverse actually moves at %dHz"%rate)
    Input.action_press("jump")
    await seconds(1.0,rate)
    release_inputs()
    check(player.dismount_bike(),"Bike stops and safely dismounts at %dHz"%rate)
    player.global_position=car.global_position+Vector3(1.75,0.10,0)
    player.velocity=Vector3.ZERO
    await seconds(0.2,rate)
    var car_entered:=player.enter_city_car(car)
    check(car_entered,"Practice car mounts through normal safe side at %dHz"%rate)
    if not car_entered:
        stage.queue_free()
        await frames(3)
        return {}
    var car_start:=car.global_position
    Input.action_press("move_forward",0.5)
    await seconds(2.0,rate)
    var car_partial_speed:=car.speed_mps
    var car_partial_travel:=car.global_position.distance_to(car_start)
    check(absf(car_partial_speed-4.5)<0.15 and car_partial_travel>4.5,"Actual practice car partial throttle at %dHz"%rate)
    Input.action_press("move_forward",1.0)
    Input.action_press("move_right",0.3)
    var car_yaw_start:=car.rotation.y
    await seconds(1.0,rate)
    var car_yaw:=angle_difference(car_yaw_start,car.rotation.y)
    var car_speed:=car.speed_mps
    check(absf(car_speed-9.0)<0.15 and car_yaw< -0.25,"Practice car ramps throttle and steers at %dHz"%rate)
    release_inputs()
    Input.action_press("jump")
    await seconds(1.2,rate)
    release_inputs()
    check(absf(car.speed_mps)<0.05,"Practice car braking stops at %dHz"%rate)
    var car_reverse_start:=car.global_position
    Input.action_press("move_back",0.5)
    await seconds(1.2,rate)
    release_inputs()
    var car_reverse_travel:=car.global_position.distance_to(car_reverse_start)
    check(absf(car.speed_mps+1.4)<0.15 and car_reverse_travel>0.5,"Practice car partial reverse actually moves at %dHz"%rate)
    Input.action_press("jump")
    await seconds(1.0,rate)
    release_inputs()
    check(player.exit_city_car(),"Practice car safe exit works at %dHz"%rate)
    var metrics:Dictionary={"walk":walk_speeds,"partial_diagonal":partial_diagonal,
        "bike_low_yaw":bike_low_yaw,"bike_low_travel":bike_low_travel,"bike_yaw":bike_yaw,"bike_travel":bike_travel,"bike_speed":bike_speed,
        "car_yaw":car_yaw,"car_speed":car_speed,"car_partial_travel":car_partial_travel,
        "car_reverse_travel":car_reverse_travel}
    print("Motion physics rate ",rate," ",JSON.stringify(metrics))
    stage.queue_free()
    await frames(3)
    return metrics

func _run()->void:
    for action in ["move_left","move_right","move_forward","move_back","look_left","look_right","look_up","look_down","jump","sprint","interact"]:
        if not InputMap.has_action(action):
            InputMap.add_action(action)
    var original_rate:=Engine.physics_ticks_per_second
    var low:=await scenario(30)
    var high:=await scenario(60)
    Engine.physics_ticks_per_second=original_rate
    release_inputs()
    if not low.is_empty() and not high.is_empty():
        check(absf(float(low["bike_low_yaw"])-float(high["bike_low_yaw"]))<0.05,"Fine low-speed bike steering within 0.05rad across 30/60Hz")
        check(absf(float(low["bike_yaw"])-float(high["bike_yaw"]))<0.08,"Actual bike steering within 0.08rad across 30/60Hz")
        check(absf(float(low["bike_travel"])-float(high["bike_travel"]))<0.25,"Actual bike travel within 0.25m across 30/60Hz")
        check(absf(float(low["car_yaw"])-float(high["car_yaw"]))<0.08,"Actual practice car steering within 0.08rad across 30/60Hz")
        check(absf(float(low["car_partial_travel"])-float(high["car_partial_travel"]))<0.25,"Actual practice car partial travel within 0.25m across 30/60Hz")
        check(absf(float(low["car_reverse_travel"])-float(high["car_reverse_travel"]))<0.15,"Actual practice car reverse travel within 0.15m across 30/60Hz")
    if failures==0:
        print("CIVIC_CHAOS_ANALOG_VEHICLE_RATE_PASS checks=%d failures=0"%count)
    else:
        print("Analog vehicle rate checks=%d failures=%d"%[count,failures])
    quit(0 if failures==0 else 1)
