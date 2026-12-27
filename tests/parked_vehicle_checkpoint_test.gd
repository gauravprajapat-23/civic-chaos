extends SceneTree
## R10 pure parked vehicle + player checkpoint actor transaction. The saved
## pose record is only data; no actor movement during validation or prepare.
const V=preload("res://scripts/world/parked_vehicle_checkpoint.gd")
const Bike=preload("res://scripts/world/rideable_bike.gd")
const Car=preload("res://scripts/world/driveable_city_car.gd")
const Player=preload("res://scenes/player/player_root.tscn")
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

func box(stage:Node3D,at:Vector3,dims:Vector3,layer:int=1)->StaticBody3D:
    var b:=StaticBody3D.new()
    b.collision_layer=layer
    b.collision_mask=0
    b.position=at
    var c:=CollisionShape3D.new()
    c.name="CollisionShape3D"
    var s:=BoxShape3D.new()
    s.size=dims
    c.shape=s
    b.add_child(c)
    stage.add_child(b)
    return b

func parked_bike(stage:Node3D,id:String,at:Vector3)->CivicRideableBike:
    var bike:=Bike.new()
    bike.position=at
    bike.set_meta("checkpoint_id",id)
    stage.add_child(bike)
    return bike

func edit_pose(raw:Dictionary,id:String,position:Vector3,yaw:float)->Dictionary:
    var copy:=raw.duplicate(true)
    for record in copy["vehicles"]:
        if record["id"]==id:
            record["position"]=[position.x,position.y,position.z]
            record["yaw"]=yaw
    return copy

func _standalone()->void:
    for action in ["move_left","move_right","move_forward","move_back","look_left","look_right","look_up","look_down","jump","sprint","interact"]:
        if not InputMap.has_action(action):
            InputMap.add_action(action)
    var stage:=Node3D.new()
    root.add_child(stage)
    box(stage,Vector3(0,-0.25,0),Vector3(80,0.5,80))
    var upper:=box(stage,Vector3(18,2.75,18),Vector3(5,0.5,5))
    var wall:=box(stage,Vector3(9,1.0,9),Vector3(2,2,2))
    var player:=Player.instantiate() as CivicPlayerController
    player.position=Vector3(-15,0.1,-15)
    stage.add_child(player)
    var a:=parked_bike(stage,"city_bike_0",Vector3(-7,0.15,0))
    var b:=parked_bike(stage,"city_bike_1",Vector3(7,0.15,0))
    var car:=Car.new() as CivicDriveableCityCar
    car.position=Vector3(0,0.035,6)
    car.set_meta("checkpoint_id","pilot_practice_car")
    stage.add_child(car)
    var vehicles:Array[Node3D]=[car,b,a]
    await frames(8)
    player.set_physics_process(false)
    var original_player:=player.global_transform
    var original_a:=a.global_transform
    var original_b:=b.global_transform
    var original_car:=car.global_transform
    var raw:=V.capture(vehicles)
    check(not raw.is_empty() and V.validate_record(raw,vehicles),"Capture registered parked vehicles")
    check(raw["vehicles"][0]["id"]=="city_bike_0" and raw["vehicles"][2]["id"]=="pilot_practice_car","Capture sorts stable identities independent of input order")
    check(V.validate_record(JSON.parse_string(JSON.stringify(raw)),vehicles),"JSON round trip retains strict v1 record")
    var invalid:=raw.duplicate(true)
    invalid["schema_version"]=2
    check(not V.validate_record(invalid,vehicles),"Reject unknown record version")
    invalid=raw.duplicate(true)
    invalid["vehicles"].pop_back()
    check(not V.validate_record(invalid,vehicles),"Reject missing identity")
    invalid=raw.duplicate(true)
    invalid["vehicles"][0]["id"]="unknown"
    check(not V.validate_record(invalid,vehicles),"Reject unknown identity")
    invalid=raw.duplicate(true)
    invalid["vehicles"][0]["id"]=invalid["vehicles"][1]["id"]
    check(not V.validate_record(invalid,vehicles),"Reject duplicate identity")
    invalid=raw.duplicate(true)
    invalid["vehicles"][0]["kind"]="car"
    check(not V.validate_record(invalid,vehicles),"Reject identity-kind mismatch")
    invalid=raw.duplicate(true)
    invalid["vehicles"][0]["position"]=[true,0,0]
    check(not V.validate_record(invalid,vehicles),"Reject boolean masquerading as numeric pose")
    invalid=raw.duplicate(true)
    invalid["vehicles"][0]["yaw"]=INF
    check(not V.validate_record(invalid,vehicles),"Reject nonfinite yaw")
    invalid=edit_pose(raw,"city_bike_0",Vector3(501,0,0),0.0)
    check(not V.validate_record(invalid,vehicles),"Reject out-of-city pose")
    invalid=edit_pose(raw,"city_bike_0",Vector3(18,3.12,18),0.0)
    check(not V.validate_record(invalid,vehicles),"Do not restore a road vehicle onto a house upper floor")
    var overlap:=edit_pose(raw,"city_bike_0",Vector3(0,0.035,6),0.0)
    check(not bool(V.prepare(overlap,vehicles,player).get("ok",false)),"Reject prospective vehicle pair collision even if current poses differ")
    invalid=edit_pose(raw,"city_bike_0",Vector3(9,0.15,9),0.0)
    check(not bool(V.prepare(invalid,vehicles,player).get("ok",false)),"Reject parked motorcycle inside world wall")
    invalid=edit_pose(raw,"pilot_practice_car",Vector3(0,0.035,39.5),0.0)
    check(not bool(V.prepare(invalid,vehicles,player).get("ok",false)),"Reject parked car with unsupported wheel beyond road edge")
    var planned:=edit_pose(raw,"city_bike_0",Vector3(7,0.15,0),0.25)
    planned=edit_pose(planned,"city_bike_1",Vector3(-7,0.15,0),-0.6)
    planned=edit_pose(planned,"pilot_practice_car",Vector3(0,0.035,-7),0.7)
    var receipt:=V.prepare(planned,vehicles,player)
    check(bool(receipt.get("ok",false)),"Pure plan accepts two bikes swapping previous occupied places and car moving")
    if not bool(receipt.get("ok",false)):
        print("Receipt reject: ",receipt)
        stage.queue_free()
        await frames(2)
        return
    check(a.global_transform==original_a and b.global_transform==original_b and car.global_transform==original_car and player.global_transform==original_player,
        "Prepare and all failing records never mutate actors")
    var overrides:=V.actor_pose_overrides(receipt)
    check(overrides.size()==3 and overrides.has(a.get_node("ParkedBikeSolid").get_instance_id()) and overrides.has(car.get_instance_id())
        and not overrides.has(a.get_instance_id()),"Expose actual physical bike solid and car body IDs, not USE-only markers")
    check(V.intersects_target_probe(receipt,Vector3(0,1.0,-7),Vector3(1.35,1.35,1.35)),"Prospective car obstructs exact Free Roam placement probe")
    check(not V.intersects_target_probe(receipt,Vector3(30,1.0,30),Vector3(1.35,1.35,1.35)),"Distant Free Roam placement remains clear")
    var blocked_player:=player.prepare_checkpoint_placement(Vector3(0,0.1,6),0.0)
    check(not bool(blocked_player.get("ok",false)),"Player cannot restore inside current parked car")
    var omit:Array[RID]=[car.get_rid()]
    var place:=player.prepare_checkpoint_placement(Vector3(0,0.1,6),0.9,omit)
    check(bool(place.get("ok",false)),"Pure player preparation can exclude actual current car prepared to move")
    if bool(place.get("ok",false)):
        check(V.validate_player_target(receipt,player,place["transform"]),"Saved player pose vacated by car is safe with prospective vehicles")
        check(player.global_transform==original_player,"Pure player preparation leaves actor unchanged")
    var unsafe_player:=player.prepare_checkpoint_placement(Vector3(0,0.1,-7),0.0)
    check(bool(unsafe_player.get("ok",false)) and not V.validate_player_target(receipt,player,unsafe_player["transform"]),
        "Prospective car overlap denied before any application, despite current broadphase clear")
    var elevated:=player.prepare_checkpoint_placement(Vector3(18,3.10,18),1.2)
    check(bool(elevated.get("ok",false)) and absf((elevated["transform"] as Transform3D).origin.y-3.12)<0.05,
        "Player still restores on actual upper floor at exact grounded height")
    # Same-tick authoritative actor move: query broadphase may lag but the
    # actual geometry must reject target before apply for vehicles AND player.
    var npc:=AnimatableBody3D.new()
    npc.collision_layer=8
    npc.collision_mask=0
    npc.sync_to_physics=false
    npc.position=Vector3(25,0.1,-20)
    var npc_shape:=CollisionShape3D.new()
    var capsule:=CapsuleShape3D.new()
    capsule.radius=0.4
    capsule.height=1.8
    npc_shape.shape=capsule
    npc_shape.position.y=0.9
    npc.add_child(npc_shape)
    stage.add_child(npc)
    await frames(3)
    npc.global_position=Vector3(0,0.1,-7)
    check(not bool(V.prepare(planned,vehicles,player).get("ok",false)),"Same-tick incoming actor actual pose blocks vehicle target")
    npc.global_position=Vector3(0,0.1,6)
    check(not bool(player.prepare_checkpoint_placement(Vector3(0,0.1,6),0.9,omit).get("ok",false)),
        "Same-tick incoming actor actual pose blocks pure player target")
    if bool(place.get("ok",false)):
        check(not V.validate_player_target(receipt,player,place["transform"]),"Final prospective player check also sees incoming actor transform")
    npc.global_position=Vector3(25,0.1,-20)
    await frames(4)
    receipt=V.prepare(planned,vehicles,player)
    check(bool(receipt.get("ok",false)),"Moving blocker away releases vehicle plan")
    if bool(receipt.get("ok",false)):
        V.apply_prepared(receipt)
        check(a.global_position.is_equal_approx(Vector3(7,0.15,0)) and b.global_position.is_equal_approx(Vector3(-7,0.15,0))
            and car.global_position.is_equal_approx(Vector3(0,0.035,-7)),"Synchronous apply restores all exact planned vehicle poses")
        check(a.rider==null and b.rider==null and not car.has_driver(),"No mounted state or duplicate actors created by restore")
        if bool(place.get("ok",false)):
            player.apply_checkpoint_placement(place["transform"])
            check(player.global_transform.is_equal_approx(place["transform"]) and player.velocity==Vector3.ZERO,
                "Synchronous player apply restores exact prepared grounded transform")
            player.apply_checkpoint_placement(original_player)
        V.apply_prepared(receipt,true)
        check(a.global_transform.is_equal_approx(original_a) and b.global_transform.is_equal_approx(original_b)
            and car.global_transform.is_equal_approx(original_car),"Same receipt rolls back exact original parked poses")
    await frames(4)
    # Mounted state remains rejected (real bike mount path, not a fake rider).
    player.global_position=a.global_position+Vector3(1.35,0.0,0)
    await frames(3)
    var mounted:=player.mount_bike(a)
    check(mounted,"Actual bike can still mount after rollback")
    if mounted:
        check(V.capture(vehicles).is_empty() and not bool(V.prepare(raw,vehicles,player).get("ok",false)),
            "Mounted bike cannot be captured or restored by parked checkpoint")
        check(not bool(player.prepare_checkpoint_placement(Vector3.ZERO,0.0).get("ok",false)),"Mounted player pure restore remains rejected")
    stage.queue_free()
    await frames(3)

func _city()->void:
    var world=(load("res://scenes/core/main.tscn") as PackedScene).instantiate()
    root.add_child(world)
    await frames(12)
    var vehicles:Array[Node3D]=[]
    var names:Dictionary={"PlayerBike_0":"city_bike_0","PlayerBike_1":"city_bike_1",
        "PilotPracticeBike":"pilot_practice_bike","PilotPracticeCar":"pilot_practice_car",
        "RiverfrontPracticeBike":"riverfront_practice_bike"}
    for node_name in names:
        var actor:=world.get_node_or_null(node_name) as Node3D
        if actor!=null:
            actor.set_meta("checkpoint_id",names[node_name])
            vehicles.append(actor)
    check(vehicles.size()==5,"Actual standard city spawns all five registered practice vehicles")
    var raw:=V.capture(vehicles)
    check(not raw.is_empty(),"Actual city parked vehicles generate checkpoint snapshot")
    var receipt:=V.prepare(raw,vehicles,world.player)
    check(bool(receipt.get("ok",false)),"Actual default city parked poses pass world geometry and actor preflight: "+str(receipt.get("reason","ok")))
    world.queue_free()
    await frames(3)

func _run()->void:
    await _standalone()
    await _city()
    if failures==0:
        print("CIVIC_CHAOS_PARKED_VEHICLE_CHECKPOINT_PASS checks=%d failures=0"%count)
    else:
        print("Parked vehicle checkpoint checks=%d failures=%d"%[count,failures])
    quit(0 if failures==0 else 1)
