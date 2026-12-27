extends SceneTree
## Actual default Main, existing zebra/ramp/traffic, real camera look/input,
## genuine direction receipts and fresh Menu Continue. Synthetic test save.
const MainScene = preload("res://scenes/core/main.tscn")
const MenuScene = preload("res://scenes/core/menu.tscn")
const Course = preload("res://scripts/civic/riverfront_pedestrian_crossing.gd")
const Repo = preload("res://scripts/core/save_repository.gd")
const PATH := "user://edu_m1_pedestrian_crossing_test.json"
var count: int = 0
var failures: int = 0
func _initialize() -> void:
    call_deferred("_run")
func check(ok:bool,why:String) -> void:
    count+=1
    if not ok:
        failures+=1
        push_error(why)
func _frames(n:int) -> void:
    for i in range(n): await physics_frame
func _clean() -> void:
    for suffix in ["",".bak",".tmp",".bak.tmp"]:
        if FileAccess.file_exists(PATH+suffix): DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH+suffix))
func _stop() -> void:
    for key in ["move_forward","move_back","move_right","move_left","sprint","jump"]: Input.action_release(key)
func _seed(main:Node3D,at:Vector3) -> bool:
    _stop()
    var actor:CivicPlayerController=main.player
    actor.set_physics_process(false)
    var ok:bool=actor.restore_now_safe(at,0)
    actor.set_physics_process(true)
    await _frames(16)
    return ok and actor.is_on_floor()
func _face(main:Node3D,at:Vector3) -> void:
    var d:Vector3=at-main.player.global_position
    d.y=0
    if d.length_squared()>0.001: main.player.camera_pivot.rotation.y=atan2(-d.x,-d.z)
    await _frames(3)
func _use(main:Node3D,side:String,desktop:bool=false) -> void:
    await _face(main,main.riverfront_pedestrian_crossing._world_mark(side))
    if desktop:
        var action:=InputEventAction.new();action.action=&"interact";action.pressed=true
        main.player._unhandled_input(action)
    else:
        main.touch_layer.interact_requested.emit()
    await _frames(3)
func _look(main:Node3D) -> void:
    _stop()
    main.player.camera_pivot.rotation.y=-PI*0.5
    await _frames(54)
    main.player.camera_pivot.rotation.y=PI*0.5
    await _frames(22)
func _walk(main:Node3D,to:Vector3,road_save_check:bool=false) -> bool:
    var actor:CivicPlayerController=main.player
    var tested_save:bool=false
    var before_checksum:String=str(Repo.read_save(PATH).get("checksum",""))
    for i in range(330):
        var d:=Vector2(to.x-actor.global_position.x,to.z-actor.global_position.z)
        if d.length()<0.22: break
        var f:=Vector2(-actor.camera.global_transform.basis.z.x,-actor.camera.global_transform.basis.z.z).normalized()
        var r:=Vector2(actor.camera.global_transform.basis.x.x,actor.camera.global_transform.basis.x.z).normalized()
        var throttle:float=minf(1.0,d.length()/1.3)
        var a:float=d.normalized().dot(f)*throttle
        var b:float=d.normalized().dot(r)*throttle
        for key in ["move_forward","move_back","move_right","move_left"]: Input.action_release(key)
        if absf(a)>0.025: Input.action_press("move_forward" if a>0 else "move_back",absf(a))
        if absf(b)>0.025: Input.action_press("move_right" if b>0 else "move_left",absf(b))
        await physics_frame
        if road_save_check and not tested_save and absf(actor.global_position.z-Course.ROAD_Z)<2.0:
            tested_save=true
            check(not main._save_gameplay_checkpoint() and str(Repo.read_save(PATH).get("checksum",""))==before_checksum,"active learner in carriageway cannot overwrite earlier safe checkpoint")
    _stop();await _frames(20)
    if road_save_check: check(tested_save,"actual continuous crossing entered the carriageway")
    return Vector2(to.x-actor.global_position.x,to.z-actor.global_position.z).length()<0.55 and actor.is_on_floor()
func _wait_gap(course:CivicRiverfrontPedestrianCrossing) -> bool:
    for i in range(1800):
        if course._traffic_clear(true) and course._route_supported(): return true
        await physics_frame
    return false
func _arm(main:Node3D,side:String) -> bool:
    var course:CivicRiverfrontPedestrianCrossing=main.riverfront_pedestrian_crossing
    if course.phase!=Course.Phase.OBSERVING:
        await _use(main,side)
    if course.phase!=Course.Phase.OBSERVING: return false
    await _look(main)
    if not course._east_checked or not course._west_checked or not await _wait_gap(course): return false
    await _use(main,side)
    return course.phase==Course.Phase.ARMED
func _run() -> void:
    _clean()
    var main:Node3D=MainScene.instantiate() as Node3D
    main.checkpoint_path=PATH;root.add_child(main);await _frames(10)
    var c:CivicRiverfrontPedestrianCrossing=main.riverfront_pedestrian_crossing
    check(is_instance_valid(c) and c._marks.size()==2,"actual Main wires two real authored-ramp practice markers")
    if not is_instance_valid(c): main.free();quit(1);return
    var north:Vector3=c._world_mark("north")
    var south:Vector3=c._world_mark("south")
    check(c._route_supported() and absf(north.x-Course.CROSS_X)<=Course.ZEBRA_CENTER_LIMIT and north.z<Course.ROAD_Z-4.0 and south.z>Course.ROAD_Z+4.0,"actual supported measured zebra and both safe curb endpoints")
    var baseline:Dictionary=main.gameplay_session.metrics.scores.duplicate(true)
    # Genuine real mounted rider, test-only placement clear of roadway.
    var bike:CivicRideableBike=main.get_node("PilotPracticeBike")
    var original_bike:Transform3D=bike.global_transform
    var a:Vector3=north+Vector3(-0.45,0,0)
    var ray:=PhysicsRayQueryParameters3D.create(a+Vector3.UP*0.7,a+Vector3.DOWN*0.7,1)
    var hit:Dictionary=main.get_world_3d().direct_space_state.intersect_ray(ray)
    if hit.is_empty(): check(false,"test curb bicycle floor");main.free();quit(1);return
    bike.global_position=hit["position"];bike.global_rotation=Vector3.ZERO;bike.force_update_transform();await _frames(4)
    if not await _seed(main,bike.global_position+Vector3(-0.98,0.08,0)) or not main.player.mount_bike(bike): check(false,"actual mounted negative setup");main.free();quit(1);return
    check(main.player.global_position.distance_to(north)<Course.MARK_RADIUS and not c._at_mark("north"),"actual mounted rider within curb mark rejected")
    c._marks["north"].interact(main.player)
    check(c.phase==Course.Phase.IDLE,"mounted direct use cannot start pedestrian activity")
    await _frames(40)
    if not main.player.dismount_bike(): check(false,"actual mounted negative dismount");main.free();quit(1);return
    bike.global_transform=original_bike;bike.force_update_transform();await _frames(5)
    if not await _seed(main,north+Vector3(0,0.08,-0.55)): check(false,"safe start north curb");main.free();quit(1);return
    await _use(main,"north",true)
    check(c.phase==Course.Phase.OBSERVING,"actual desktop E starts stop/look lesson")
    check(main._save_gameplay_checkpoint(),"safe curb can preserve an ordinary checkpoint while observation is incomplete")
    var saved_before:String=str(Repo.read_save(PATH).get("checksum",""))
    # Meaningful unsafe choice: entering before checking both directions.
    await _walk(main,Vector3(north.x,0.12,201.8))
    check(c.phase==Course.Phase.FAILED and not main.gameplay_session.metrics.processed_events.has(Course.SOUTHBOUND_RECEIPT),"walking out before observing fails, no receipt")
    check(not main._save_gameplay_checkpoint() and str(Repo.read_save(PATH).get("checksum",""))==saved_before,"failed learner in road cannot overwrite safe checkpoint")
    await _walk(main,north+Vector3(0,0,-0.55))
    await _use(main,"north")
    check(c.phase==Course.Phase.OBSERVING,"actual touch USE retries from returned curb")
    # Real vehicle blocks approach, not a fake traffic flag.
    var car:CivicDriveableCityCar=main.get_node("PilotPracticeCar")
    var old_car:Transform3D=car.global_transform
    var parked:Vector3=car.ground_at(Vector3(Course.CROSS_X-9.0,0.25,Course.ROAD_Z-1.5))
    check(parked.is_finite(),"actual approach road supports fixture car")
    car.global_position=parked;car.global_rotation=Vector3(0,-PI*0.5,0);car.force_update_transform();await _frames(4)
    await _look(main)
    check(c._east_checked and c._west_checked and c._still>=Course.STOP_SECONDS,"real stationary camera looked both ways")
    check(not c._traffic_clear(true),"actual road vehicle occupies measured approach")
    await _use(main,"north")
    check(c.phase==Course.Phase.OBSERVING and not c._east_checked and not c._west_checked and not main.gameplay_session.metrics.processed_events.has(Course.SOUTHBOUND_RECEIPT),"blocked gap refuses crossing and requires a fresh look")
    car.global_transform=old_car;car.force_update_transform();await _frames(6)
    if not await _arm(main,"north"):
        check(false,"actual safe naturally clear gap could not arm: "+c.local_feedback()); main.free();quit(1);return
    check(c.phase==Course.Phase.ARMED,"both observations + actual supported clear gap arm crossing")
    # A vehicle can appear after an initially clear check; the exercise
    # must observe the actual near approach continuously, not grandfather
    # its earlier permission or change the traffic actor's authority.
    await _walk(main,Vector3(north.x,0.12,202.4))
    check(c.phase==Course.Phase.CROSSING,"actual learner entered zebra after valid gap")
    var late_car:Vector3=car.ground_at(Vector3(Course.CROSS_X+5.7,0.25,Course.ROAD_Z+1.5))
    if not late_car.is_finite(): check(false,"late physical approach fixture unsupported");main.free();quit(1);return
    car.global_position=late_car;car.global_rotation=Vector3(0,PI*0.5,0);car.force_update_transform();await _frames(5)
    check(c.phase==Course.Phase.FAILED and not main.gameplay_session.metrics.processed_events.has(Course.SOUTHBOUND_RECEIPT) and c._message.contains("Traffic"),"new physical near vehicle invalidates an already-started crossing without reward")
    car.global_transform=old_car;car.force_update_transform();await _frames(6)
    # Walk back to a clear curb, never force the avatar through the car.
    await _walk(main,north+Vector3(0,0,-0.55))
    if not await _arm(main,"north"): check(false,"actual retry after late approach: "+c.local_feedback());main.free();quit(1);return
    check(await _walk(main,south+Vector3(0,0,0.15),true) and c.phase==Course.Phase.ARRIVED,"actual continuous normal on-foot route reaches opposite curb")
    if c.phase!=Course.Phase.ARRIVED:
        check(false,"continuous southbound route failed: "+c.local_feedback());main.free();quit(1);return
    await _use(main,"south")
    check(c.phase==Course.Phase.COMPLETE and main.gameplay_session.metrics.processed_events.has(Course.SOUTHBOUND_RECEIPT) and int(main.gameplay_session.metrics.scores["safety"])==int(baseline["safety"])+Course.SAFE_CROSSING_SCORE,"actual verified southbound crossing grants one exact safety receipt")
    var count_after_south:int=main.gameplay_session.metrics.history.size()
    # Start next direction but leave it incomplete. Continue must keep the
    # earned civic receipt, not pretend the old traffic observation is fresh.
    await _use(main,"south")
    await _frames(10)
    check(c.phase==Course.Phase.OBSERVING and main._save_gameplay_checkpoint(),"safe far curb saves earned southbound and incomplete northbound attempt")
    var selected:Dictionary=Repo.read_save_detail(PATH)
    check(bool(selected.get("ok",false)) and not selected["data"].has("pedestrian_crossing_checkpoint"),"ordinary checkpoint schema unchanged; only audited ledger persists")
    main.queue_free();await process_frame
    var menu:Control=MenuScene.instantiate() as Control
    menu.checkpoint_path=PATH;root.add_child(menu);current_scene=menu
    check(menu.continue_button.visible and not menu.continue_button.disabled,"actual cold menu offers verified generation")
    menu.continue_button.pressed.emit()
    for i in range(12):
        await process_frame
        if is_instance_valid(current_scene) and current_scene.name=="Main": break
    if not is_instance_valid(current_scene) or current_scene.name!="Main": check(false,"real Continue failed");_clean();quit(1);return
    main=current_scene as Node3D;main.checkpoint_path=PATH;await _frames(14)
    c=main.riverfront_pedestrian_crossing
    check(not main._checkpoint_save_blocked and c.phase==Course.Phase.IDLE and not c._east_checked and not c._west_checked and main.gameplay_session.metrics.processed_events.has(Course.SOUTHBOUND_RECEIPT) and not main.gameplay_session.metrics.processed_events.has(Course.NORTHBOUND_RECEIPT),"cold Continue preserves only earned direction; incomplete observation resets")
    north=c._world_mark("north");south=c._world_mark("south")
    if not await _arm(main,"south"): check(false,"cold safe curb northbound arm: "+c.local_feedback());main.free();quit(1);return
    check(await _walk(main,north+Vector3(0,0,-0.12)) and c.phase==Course.Phase.ARRIVED,"actual northbound pedestrian route reaches starting curb on return")
    await _use(main,"north",true)
    check(c.phase==Course.Phase.COMPLETE and main.gameplay_session.metrics.processed_events.has(Course.NORTHBOUND_RECEIPT) and main.gameplay_session.metrics.history.size()==count_after_south+1,"second direction earns its distinct exact receipt")
    var direction_reasons:Dictionary={}
    for event in main.gameplay_session.metrics.history:
        if event["id"] in [Course.NORTHBOUND_RECEIPT,Course.SOUTHBOUND_RECEIPT]: direction_reasons[event["id"]]=event["reason"]
    check(direction_reasons=={Course.NORTHBOUND_RECEIPT:Course.NORTHBOUND_REASON,Course.SOUTHBOUND_RECEIPT:Course.SOUTHBOUND_REASON},"exact unique directional reasons available for audited skill reporting")
    var scores:Dictionary=main.gameplay_session.metrics.scores.duplicate(true)
    var ledger_size:int=main.gameplay_session.metrics.history.size()
    if not await _arm(main,"north"): check(false,"southbound replay arm failed");main.free();quit(1);return
    check(await _walk(main,south+Vector3(0,0,0.15)) and c.phase==Course.Phase.ARRIVED,"actual repeated practice remains playable")
    await _use(main,"south")
    check(c.phase==Course.Phase.COMPLETE and main.gameplay_session.metrics.scores==scores and main.gameplay_session.metrics.history.size()==ledger_size,"valid repeat grants no duplicate points/receipt")
    # Test-only invalid sudden relocation after a genuine arm: no physical
    # crossing evidence may be invented by a debug/restore-style position jump.
    if not await _arm(main,"south"): check(false,"relocation-negative arm failed");main.free();quit(1);return
    main.player.global_position=north
    main.player.force_update_transform()
    await _frames(3)
    check(c.phase==Course.Phase.FAILED and c._message.contains("relocation") and main.gameplay_session.metrics.history.size()==ledger_size,"sudden teleport across zebra rejected by actual motion evidence")
    if not await _seed(main,south+Vector3(0,0.08,0.25)): check(false,"safe curb setup for expiry");main.free();quit(1);return
    await _use(main,"south")
    check(c.phase==Course.Phase.OBSERVING,"new practice can start again")
    var before_pause:float=c._elapsed
    main._on_mobile_pause_requested()
    await _frames(30)
    check(paused and is_equal_approx(c._elapsed,before_pause),"actual touch Pause freezes the lesson timer")
    main._on_resume_pressed()
    await _frames(3)
    check(not paused and c._elapsed>before_pause,"actual Resume continues the active lesson timer")
    for i in range(ceili(Course.ATTEMPT_SECONDS/0.25)+2): c._physics_process(0.25)
    check(c.phase==Course.Phase.FAILED and c._message.contains("expired") and main.gameplay_session.metrics.scores==scores,"actual attempt timer expires incomplete observation without award")
    await _use(main,"south")
    check(c.phase==Course.Phase.OBSERVING and c._elapsed<Course.ATTEMPT_SECONDS,"expiry offers real fresh curb retry")
    main.queue_free();await process_frame;_clean()
    print(("CIVIC_CHAOS_EDU_M1_PEDESTRIAN_CROSSING_PASS" if failures==0 else "CIVIC_CHAOS_EDU_M1_PEDESTRIAN_CROSSING_FAIL")+" checks=%d failures=%d"%[count,failures])
    quit(0 if failures==0 else 1)
