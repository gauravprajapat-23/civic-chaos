extends SceneTree
## Real original lane earning, actual bike/controller speed/clearance,
## both directed road segments, original save/Continue. Synthetic fixtures.
const MainScene=preload("res://scenes/core/main.tscn")
const MenuScene=preload("res://scenes/core/menu.tscn")
const Speed=preload("res://scripts/civic/riverfront_speed_practice.gd")
const Drive=preload("res://scripts/civic/riverfront_driving.gd")
const South=preload("res://scripts/world/world_005_south_riverfront.gd")
const Repo=preload("res://scripts/core/save_repository.gd")
const PATH:="user://edu_m5_controlled_speed_test.json"
const LEGACY:="user://edu_m5_controlled_speed_legacy_test.json"
var checks:int=0
var failures:int=0
func _initialize()->void:call_deferred("_run")
func check(ok:bool,label:String)->void:
    checks+=1
    if not ok:failures+=1;push_error(label)
func _clean()->void:
    for path in [PATH,LEGACY]:
        for suffix in ["",".bak",".tmp",".bak.tmp"]:
            if FileAccess.file_exists(path+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
func _frames(n:int)->void:
    for i in range(n):await physics_frame
func _stop()->void:
    for key in ["move_forward","move_back","move_right","move_left","sprint","jump"]:Input.action_release(key)
func _pose(driver:CivicPlayerController,bike:CivicRideableBike,at:Vector3,yaw:float)->void:
    _stop();driver.global_position=at;driver.velocity=Vector3.ZERO;driver._bike_speed=0;driver._bike_heading=yaw;bike.global_rotation.y=yaw
    driver.force_update_transform();bike.force_update_transform()
    await _frames(4)
func _start_pose(main:Node3D,course:CivicRiverfrontSpeedPractice,sign_dir:int)->void:
    var driver:CivicPlayerController=main.player
    await _pose(driver,driver.ridden_bike,Vector3(.0 if sign_dir==1 else 26.0,.06,float(course._lanes[sign_dir]["z"])),-PI*.5 if sign_dir==1 else PI*.5)
func _arm(main:Node3D,c:CivicRiverfrontSpeedPractice,sign_dir:int,strength:float=.42)->bool:
    await _start_pose(main,c,sign_dir)
    Input.action_press("move_forward",strength)
    for i in range(180):
        await physics_frame
        if c.phase==Speed.Phase.ACTIVE:return true
        if (main.player.global_position.x-c._entry(sign_dir))*float(sign_dir)>1.0:break
    _stop();return false
func _brake(main:Node3D)->void:
    _stop();Input.action_press("jump")
    for i in range(100):
        await physics_frame
        if absf(main.player._bike_speed)<.10:break
    _stop();await _frames(6)
func _park(main:Node3D)->bool:
    var actor:CivicPlayerController=main.player
    await _pose(actor,actor.ridden_bike,South.TRAINING_BAY,PI*.5)
    await _frames(40)
    return actor.dismount_bike()
func _mount_again(main:Node3D,bike:CivicRideableBike)->bool:
    await _frames(40)
    return main.player.mount_bike(bike)
func _run_analog(main:Node3D,c:CivicRiverfrontSpeedPractice,sign_dir:int)->bool:
    if not await _arm(main,c,sign_dir,.42):return false
    for i in range(650):
        await physics_frame
        if c.phase!=Speed.Phase.ACTIVE:break
    _stop()
    return c.phase==Speed.Phase.COMPLETE
func _run()->void:
    _clean()
    var main:Node3D=MainScene.instantiate() as Node3D
    main.checkpoint_path=PATH;root.add_child(main);await _frames(12)
    var driver:CivicPlayerController=main.player
    var bike:CivicRideableBike=main.get_node("RiverfrontPracticeBike")
    var c:CivicRiverfrontSpeedPractice=main.riverfront_driving.speed_practice
    check(is_instance_valid(c) and c._lanes.size()==2 and c._route_supported(1) and c._route_supported(-1),"actual authored directed lanes and full-width road support")
    if not is_instance_valid(c):main.free();quit(1);return
    check(is_equal_approx(c._limit(1),6.5) and is_equal_approx(c._limit(-1),6.5) and c._lanes[1]["id"]==1102 and c._lanes[-1]["id"]==1103,"real graph speed limit and direction")
    check(not c._unlocked() and c.local_feedback().is_empty(),"new practice not available before real original lane credit")
    driver.global_position=Vector3(-22,.15,208.45);await _frames(3)
    main.touch_layer.interact_requested.emit();await _frames(3)
    if driver.ridden_bike!=bike:check(false,"actual existing mobile USE mounts physical riverfront bike");main.free();quit(1);return
    check(driver.ridden_bike==bike,"actual mobile USE mounts existing practice bike")
    await _pose(driver,bike,Vector3(-27,.05,203.75),-PI*.5)
    Input.action_press("move_forward")
    for i in range(240):
        await physics_frame
        if main.gameplay_session.metrics.processed_events.has(Drive.LANE_EVENT):break
    _stop();check(main.gameplay_session.metrics.processed_events.has(Drive.LANE_EVENT) and c._unlocked() and not c._ledger.processed_events.has(Speed.EAST_RECEIPT),"actual original kept-left ride still grants original credit only")
    check(await _park(main),"actual stopped bike safely parked and dismounted")
    await _frames(4)
    check(main._save_gameplay_checkpoint(),"actual seated-off original-only checkpoint saved")
    var before:Dictionary=Repo.read_save_detail(PATH)
    var history:Dictionary={"version":1,"player":before["data"]["player"].duplicate(true),"civic_session":before["data"]["civic_session"].duplicate(true)}
    var file:=FileAccess.open(LEGACY,FileAccess.WRITE)
    if file==null:check(false,"historical synthetic generation");main.free();quit(1);return
    file.store_string(JSON.stringify(history));file.close()
    var baseline:int=int(c._ledger.scores["safety"]);var old_count:int=c._ledger.history.size()
    check(await _mount_again(main,bike),"actual rider remounts")
    # Real full throttle exceeds graph's authored limit after safe entry.
    if not await _arm(main,c,1,1.0):check(false,"actual overspeed attempt could not enter "+c._message);main.free();quit(1);return
    for i in range(160):
        await physics_frame
        if c.phase!=Speed.Phase.ACTIVE:break
    _stop()
    check(c.phase==Speed.Phase.FAILED and c._message.contains("Above the authored") and not c._ledger.processed_events.has(Speed.EAST_RECEIPT),"actual high throttle overspeed fails with no credit")
    # Continuous measurement rejects synthetic relocation between samples.
    if not await _arm(main,c,1):check(false,"continuity test entry "+c._message);main.free();quit(1);return
    _stop();driver.global_position=Vector3(15,.06,203.75);driver.force_update_transform();await _frames(4)
    check(c.phase==Speed.Phase.FAILED and c._message.contains("continuity lost") and c.qualified_m==0,"invalid sudden relocation cannot earn measured progress")
    # Actual directed opposite lane crossing cannot arm the course.
    await _pose(driver,bike,Vector3(0,.06,206.25),-PI*.5)
    Input.action_press("move_forward",.42)
    for i in range(170):
        await physics_frame
        if driver.global_position.x>3.0:break
    _stop()
    check(driver.global_position.x>2 and c.phase!=Speed.Phase.ACTIVE and not c._ledger.processed_events.has(Speed.EAST_RECEIPT),"actual wrong-side ride cannot arm controlled speed")
    # Real reverse after braking cancels instead of accumulating repeated
    # forward progress in the same segment.
    if not await _arm(main,c,1):check(false,"reverse guard active entry");main.free();quit(1);return
    await _brake(main)
    Input.action_press("move_back")
    for i in range(100):
        await physics_frame
        if c.phase!=Speed.Phase.ACTIVE:break
    _stop()
    check(c.phase==Speed.Phase.FAILED and c._message.contains("reversed") and c.qualified_m==0,"actual reverse motion cancels and cannot recount progress")
    # Actual physical car in the lane ahead, not a mocked traffic flag.
    var car:CivicDriveableCityCar=main.get_node("PilotPracticeCar")
    var old_car:Transform3D=car.global_transform
    var blocked_pose:Vector3=car.ground_at(Vector3(10,.15,203.75))
    check(blocked_pose.is_finite(),"actual road supports physical ahead-car fixture")
    car.global_position=blocked_pose;car.global_rotation=Vector3(0,-PI*.5,0);car.force_update_transform();await _frames(6)
    await _start_pose(main,c,1)
    check(not c._headway_clear(Vector3(2,.06,203.75),1,5.0),"actual physical car is inside measured front buffer")
    Input.action_press("move_forward",.45)
    for i in range(150):
        await physics_frame
        if driver.global_position.x>2.12:break
    _stop()
    check(c.phase==Speed.Phase.FAILED and c._message.contains("too close ahead") and not c._ledger.processed_events.has(Speed.EAST_RECEIPT),"actual moving entry too close to physical car refuses progress")
    car.global_transform=old_car;car.force_update_transform();await _frames(6)
    # Physical traffic arriving ahead of an already moving learner cannot
    # be grandfathered by the earlier safe entry. Keep fixture gap large
    # enough to remain physically separated while triggering the buffer.
    if not await _arm(main,c,1):check(false,"active closing-gap attempt");main.free();quit(1);return
    for i in range(80):
        await physics_frame
        if driver.global_position.x>=5.5:break
    var moving_ahead:Vector3=car.ground_at(Vector3(driver.global_position.x+5.8,.15,203.75))
    if not moving_ahead.is_finite():check(false,"actual closing-gap car ground");main.free();quit(1);return
    car.global_position=moving_ahead;car.global_rotation=Vector3(0,-PI*.5,0);car.force_update_transform();await _frames(4)
    _stop();await _brake(main)
    check(c.phase==Speed.Phase.FAILED and c._message.contains("too close while moving") and not c._ledger.processed_events.has(Speed.EAST_RECEIPT),"physical obstacle entering buffer during actual movement invalidates active attempt")
    car.global_transform=old_car;car.force_update_transform();await _frames(6)
    # Correct eastbound run; safely stop before a real next obstacle then
    # wait until it clears, preserving earned-distance evidence.
    if not await _arm(main,c,1):check(false,"clear actual east entry "+c._message);main.free();quit(1);return
    check(c.guidance_state().get("target")==Vector3(Speed.END_X,.05,float(c._lanes[1]["z"])) and c.local_feedback().contains("km/h"),"actual course HUD/guide uses directed authored endpoint and speed telemetry")
    check(not main._save_gameplay_checkpoint() and str(Repo.read_save(PATH).get("checksum",""))==str(before["data"]["checksum"]),"active mounted practice cannot overwrite safe generation")
    check(not main._load_gameplay_checkpoint(before) and c.phase==Speed.Phase.ACTIVE,"mounted Continue refuses, active evidence unchanged")
    for i in range(200):
        await physics_frame
        if driver.global_position.x>=7.5:break
    await _brake(main)
    check(c.phase==Speed.Phase.ACTIVE and c.measured_speed_mps<=.30 and c.progress_m>4,"actual brake stops within measured lane without awarding")
    var parked_ahead:Vector3=car.ground_at(Vector3(driver.global_position.x+5.0,.15,203.75))
    if not parked_ahead.is_finite():check(false,"supported physical car ahead of stopped rider");main.free();quit(1);return
    car.global_position=parked_ahead;car.global_rotation=Vector3(0,-PI*.5,0);car.force_update_transform();await _frames(10)
    var wait_progress:float=c.progress_m
    check(c.phase==Speed.Phase.ACTIVE and c._waiting_clear and c._message.contains("Stopped safely") and not c._ledger.processed_events.has(Speed.EAST_RECEIPT),"actual stationary rider waits for real physical space")
    await _frames(25)
    check(is_equal_approx(c.progress_m,wait_progress) and not c._ledger.processed_events.has(Speed.EAST_RECEIPT),"waiting does not farm movement or score")
    car.global_transform=old_car;car.force_update_transform();await _frames(8)
    check(c.phase==Speed.Phase.ACTIVE and not c._waiting_clear,"actual physical car removed permits safe resume")
    Input.action_press("move_forward",.42)
    for i in range(620):
        await physics_frame
        if c.phase!=Speed.Phase.ACTIVE:break
    _stop()
    check(c.phase==Speed.Phase.COMPLETE and c._ledger.processed_events.has(Speed.EAST_RECEIPT) and c.qualified_m>=Speed.QUALIFIED_DISTANCE and c._ledger.history.size()==old_count+1,"actual continuous eastbound controlled speed with stop/resume awards exact once")
    if c.phase!=Speed.Phase.COMPLETE:check(false,c._message);main.free();quit(1);return
    # Westbound keyboard-like full press/coast (not analog speed mutation).
    await _start_pose(main,c,-1)
    var crossed:bool=false
    for i in range(750):
        if c.measured_speed_mps>=5.1:Input.action_release("move_forward")
        elif c.measured_speed_mps<=3.5:Input.action_press("move_forward")
        await physics_frame
        if c.phase==Speed.Phase.ACTIVE:crossed=true
        if crossed and c.phase!=Speed.Phase.ACTIVE:break
    _stop()
    check(crossed and c.phase==Speed.Phase.COMPLETE and c._ledger.processed_events.has(Speed.WEST_RECEIPT) and c._ledger.history.size()==old_count+2 and int(c._ledger.scores["safety"])==baseline+Speed.REWARD*2,"actual westbound throttle/coast obeys speed and awards distinct fixed safety receipt")
    if c.phase!=Speed.Phase.COMPLETE:check(false,c._message);main.free();quit(1);return
    var reasons:Dictionary={}
    for event in c._ledger.history:
        if event["id"] in [Speed.EAST_RECEIPT,Speed.WEST_RECEIPT]:reasons[event["id"]]=event["reason"]
    check(reasons=={Speed.EAST_RECEIPT:Speed.EAST_REASON,Speed.WEST_RECEIPT:Speed.WEST_REASON},"exact distinct authored-speed reason and directional receipts")
    var count:int=c._ledger.history.size();var score:int=int(c._ledger.scores["safety"])
    check(await _run_analog(main,c,1) and c._ledger.history.size()==count and int(c._ledger.scores["safety"])==score,"real correct east replay no extra reward")
    if not await _arm(main,c,-1):check(false,"pause/expiry active attempt");main.free();quit(1);return
    await _brake(main)
    var t:float=c._timer;paused=true;await _frames(12);paused=false
    check(c.phase==Speed.Phase.ACTIVE and c._timer==t,"actual global pause freezes practice")
    c._timer=Speed.ATTEMPT_SECONDS-.02;await _frames(5)
    check(c.phase==Speed.Phase.FAILED and c._message.contains("expired") and c._ledger.history.size()==count,"actual expiry no duplicate score")
    # Dismount is physically validated; this clear isolated lane fixture
    # deliberately interrupts a practice, not a route instruction to users.
    if not await _arm(main,c,1):check(false,"dismount negative entry");main.free();quit(1);return
    await _brake(main);await _frames(40)
    check(driver.dismount_bike(),"normal actual dismount in clear synthetic location")
    await _frames(4)
    check(c.phase==Speed.Phase.FAILED and c._message.contains("dismount") and c._ledger.history.size()==count,"actual dismount interrupts partial practice without new reward")
    if not await _mount_again(main,bike):check(false,"actual remount after negative");main.free();quit(1);return
    check(await _park(main),"actual safely parked before final save")
    await _frames(5)
    check(main._save_gameplay_checkpoint(),"earned-only speed checkpoint saves")
    var saved:Dictionary=Repo.read_save_detail(PATH)
    check(not saved["data"].has("riverfront_speed_checkpoint"),"no new transient speed save schema")
    main.queue_free();await process_frame
    var menu:Control=MenuScene.instantiate() as Control
    menu.checkpoint_path=PATH;root.add_child(menu);current_scene=menu
    check(menu.continue_button.visible and not menu.continue_button.disabled,"actual cold Menu offers earned generation")
    menu.continue_button.pressed.emit()
    for i in range(12):
        await process_frame
        if is_instance_valid(current_scene) and current_scene.name=="Main":break
    if not is_instance_valid(current_scene) or current_scene.name!="Main":check(false,"cold Continue");quit(1);return
    main=current_scene as Node3D;main.checkpoint_path=PATH;await _frames(14)
    c=main.riverfront_driving.speed_practice
    check(c.phase==Speed.Phase.IDLE and c._ledger.processed_events.has(Speed.EAST_RECEIPT) and c._ledger.processed_events.has(Speed.WEST_RECEIPT) and c._ledger.processed_events.has(Drive.LANE_EVENT),"cold Continue preserves earned-only directional and original receipts")
    main.queue_free();await process_frame
    menu=MenuScene.instantiate() as Control;menu.checkpoint_path=LEGACY;root.add_child(menu);current_scene=menu
    check(menu.continue_button.visible and not menu.continue_button.disabled,"actual historic flat V1 original-only generation readable")
    menu.continue_button.pressed.emit()
    for i in range(12):
        await process_frame
        if is_instance_valid(current_scene) and current_scene.name=="Main":break
    if not is_instance_valid(current_scene) or current_scene.name!="Main":check(false,"legacy cold Continue");quit(1);return
    main=current_scene as Node3D;main.checkpoint_path=LEGACY;await _frames(14)
    c=main.riverfront_driving.speed_practice;driver=main.player
    check(c.phase==Speed.Phase.IDLE and c._unlocked() and not c._ledger.processed_events.has(Speed.EAST_RECEIPT) and not c._ledger.processed_events.has(Speed.WEST_RECEIPT),"historical V1 original-only unlocks fresh practice, no invented reward")
    # Existing coach is motorcycle-only: actual car never starts this
    # optional practice even on the same authored lane.
    car=main.get_node("PilotPracticeCar");old_car=car.global_transform
    var car_at:Vector3=car.ground_at(Vector3(0,.15,203.75))
    if not car_at.is_finite():check(false,"actual car negative ground");main.free();quit(1);return
    car.global_position=car_at;car.global_rotation=Vector3(0,-PI*.5,0);car.force_update_transform();await _frames(5)
    driver.set_physics_process(false)
    driver.global_position=car.to_global(Vector3(1.5,.10,0));driver.velocity=Vector3.ZERO
    await _frames(4)
    var car_mounted:bool=driver.enter_city_car(car)
    driver.set_physics_process(true)
    if not car_mounted:check(false,"actual car negative mount");main.free();quit(1);return
    Input.action_press("move_forward",.40)
    for i in range(130):await physics_frame
    _stop();Input.action_press("jump");await _frames(60);_stop()
    check(driver.city_car==car and driver.global_position.x>2 and c.phase==Speed.Phase.IDLE and not c._ledger.processed_events.has(Speed.EAST_RECEIPT) and not c._ledger.processed_events.has(Speed.WEST_RECEIPT),"actual supported car drives across segment but motorcycle lesson correctly does not grant")
    var final_audio: CivicAudio = main.get_node("CivicAudio")
    check(await final_audio.drain_owned_audio(),"actual final owned car playback released before deliberate immediate quit")
    _clean();main.free()
    if failures==0:print("CIVIC_CHAOS_EDU_M5_CONTROLLED_SPEED_PASS checks=%d failures=0"%checks)
    else:print("CIVIC_EDU_M5_CONTROLLED_SPEED_FAIL checks=%d failures=%d"%[checks,failures])
    quit(1 if failures else 0)
