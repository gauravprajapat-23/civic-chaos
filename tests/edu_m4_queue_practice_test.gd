extends SceneTree
## Actual original queue, visible later shopper, same physical counter,
## real avatar queue arrival order and walking, named synthetic saves.
## Only isolated synthetic named save generations.
const MainScene=preload("res://scenes/core/main.tscn")
const MenuScene=preload("res://scenes/core/menu.tscn")
const Queue=preload("res://scripts/civic/station_mall_queue_practice.gd")
const Habits=preload("res://scripts/civic/riverfront_habits.gd")
const Repo=preload("res://scripts/core/save_repository.gd")
const PATH:="user://edu_m4_queue_practice_test.json"
const BAD:="user://edu_m4_queue_invalid_test.json"
const LEGACY:="user://edu_m4_queue_legacy_test.json"
var checks:int=0
var failures:int=0
var advance_guards:int=0
func _initialize()->void: call_deferred("_run")
func check(ok:bool,label:String)->void:
    checks+=1
    if not ok: failures+=1;push_error(label)
func _clean()->void:
    for path in [PATH,BAD,LEGACY]:
        for suffix in ["",".bak",".tmp",".bak.tmp"]:
            if FileAccess.file_exists(path+suffix): DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
func _frames(n:int)->void:
    for i in range(n): await physics_frame
func _stop()->void:
    for key in ["move_forward","move_back","move_right","move_left","sprint","jump"]: Input.action_release(key)
func _seed(main:Node3D,at:Vector3)->bool:
    _stop()
    var actor:CivicPlayerController=main.player
    actor.set_physics_process(false)
    var ok:bool=actor.restore_now_safe(at,0)
    actor.set_physics_process(true);await _frames(12)
    return ok and actor.is_on_floor()
func _face(main:Node3D,at:Vector3)->void:
    var d:Vector3=at-main.player.global_position
    d.y=0
    if d.length_squared()>.001:main.player.camera_pivot.rotation.y=atan2(-d.x,-d.z)
    await _frames(3)
func _walk(main:Node3D,to:Vector3)->bool:
    var actor:CivicPlayerController=main.player
    for i in range(330):
        var d:=Vector2(to.x-actor.global_position.x,to.z-actor.global_position.z)
        if d.length()<.22:break
        var f:=Vector2(-actor.camera.global_transform.basis.z.x,-actor.camera.global_transform.basis.z.z).normalized()
        var r:=Vector2(actor.camera.global_transform.basis.x.x,actor.camera.global_transform.basis.x.z).normalized()
        var throttle:float=minf(1.0,d.length()/1.3)
        var a:float=d.normalized().dot(f)*throttle;var b:float=d.normalized().dot(r)*throttle
        _stop()
        if absf(a)>.025:Input.action_press("move_forward" if a>0 else "move_back",absf(a))
        if absf(b)>.025:Input.action_press("move_right" if b>0 else "move_left",absf(b))
        await physics_frame
    _stop();await _frames(10)
    return Vector2(to.x-actor.global_position.x,to.z-actor.global_position.z).length()<.45 and actor.is_on_floor()
func _use(main:Node3D,mark:Node3D,walk:bool=true,desktop:bool=false)->bool:
    if not is_instance_valid(mark):return false
    var destination:Vector3=mark.global_position+Vector3(0,.07,.95)
    if walk:
        if not await _walk(main,destination):return false
    elif not await _seed(main,destination):return false
    await _face(main,mark.global_position)
    if desktop:
        var event:=InputEventAction.new();event.action=&"interact";event.pressed=true;main.player._unhandled_input(event)
    else:main.touch_layer.interact_requested.emit()
    await _frames(4)
    return true

func _at_use(main:Node3D,mark:Node3D,desktop:bool=false)->void:
    await _face(main,mark.global_position)
    if desktop:
        var event:=InputEventAction.new();event.action=&"interact";event.pressed=true;main.player._unhandled_input(event)
    else:main.touch_layer.interact_requested.emit()
    await _frames(4)
func _wait_phase(c:CivicStationMallQueuePractice,target:Queue.Phase,limit:int=900)->bool:
    for i in range(limit):
        if c.phase==target:return true
        if not c.active:return false
        await physics_frame
    return c.phase==target
func _join_initial(main:Node3D,c:CivicStationMallQueuePractice)->bool:
    if not await _walk(main,Vector3(28.05,.12,178.05)):return false
    if not await _walk(main,c._mark.global_position+Vector3(0,0,.36)):return false
    await _at_use(main,c._mark,true)
    return c.phase==Queue.Phase.ARRIVING
func _step_and_rejoin(main:Node3D,c:CivicStationMallQueuePractice)->bool:
    if not await _wait_phase(c,Queue.Phase.STEP_ASIDE):return false
    if not await _walk(main,c._side.global_position+Vector3(0,0,.38)):return false
    await _at_use(main,c._side)
    if not await _wait_phase(c,Queue.Phase.REJOIN):return false
    # Walk down outside the queue before joining behind C's body.
    if not await _walk(main,Vector3(28.05,.12,179.38)):return false
    if not await _walk(main,c._mark.global_position+Vector3(0,0,.36)):return false
    await _at_use(main,c._mark)
    return c.phase==Queue.Phase.SERVING
func _follow_line(main:Node3D,c:CivicStationMallQueuePractice)->bool:
    var last_index:int=-1
    for i in range(20):
        if not c.active:return false
        var index:int=c._displayed_index
        if c.order.find(Queue.PLAYER)<0:return false
        if index!=last_index:
            await _frames(2)
            if not await _walk(main,c._mark.global_position+Vector3(0,0,.28)):
                print("FOLLOW_FAIL ",index," ",main.player.global_position," ",c._message);return false
            last_index=index
        if c.phase==Queue.Phase.YOUR_TURN:return c._engaged_slot(0) and c.served==Queue.CUSTOMERS
        for frame in range(720):
            if not c.active or c.phase==Queue.Phase.YOUR_TURN or c._displayed_index!=last_index:break
            await physics_frame
            if c.active and c.phase==Queue.Phase.SERVING and c.order.find(Queue.PLAYER)<c._displayed_index:
                # The body in the proposed next slot has not cleared yet:
                # never move the displayed player target into it.
                if c._mark.global_position.is_equal_approx(c._mark_slot(c._displayed_index)):
                    advance_guards+=1
                else:
                    check(false,"displayed mark moved before physical preceding shopper positions cleared");return false
        if c.active and c._displayed_index==last_index and c.phase!=Queue.Phase.YOUR_TURN:
            var detail:Dictionary={}
            for id in c._actors:detail[id]=c._body(id).global_position
            print("QUEUE_WAIT_DIAGNOSTIC phase=",c.phase," service=",c._service_step," dwell=",c._dwell," player=",main.player.global_position," mark=",c._mark.global_position," engaged=",c._engaged_slot(index)," order=",c.order," bodies=",detail)
    return false
func _solve(main:Node3D,c:CivicStationMallQueuePractice)->bool:
    if not await _join_initial(main,c) or not await _step_and_rejoin(main,c) or not await _follow_line(main,c):return false
    await _at_use(main,c._desk,true)
    return not c.active

func _run()->void:
    _clean()
    var main:Node3D=MainScene.instantiate() as Node3D
    main.checkpoint_path=PATH;root.add_child(main);await _frames(12)
    var c:CivicStationMallQueuePractice=main.station_mall_queue_practice
    check(is_instance_valid(c) and c._routes_clear(),"actual authored mall lane and east entry/exit floor routes")
    if not is_instance_valid(c) or not c._routes_clear():main.free();quit(1);return
    var h:CivicRiverfrontHabits=main.riverfront_habits
    var old_join:CivicRiverfrontHabitTarget=h._targets["join"]
    var old_desk:CivicRiverfrontHabitTarget=h._targets["desk"]
    var original_desk_id:int=old_desk.get_instance_id()
    var baseline:Dictionary=main.gameplay_session.metrics.scores.duplicate(true)
    var baseline_history:int=main.gameplay_session.metrics.history.size()
    check(not c._start.visible and not c.active,"original one-customer queue must be earned first")
    if not await _use(main,old_join,false,true):check(false,"actual original queue E");main.free();quit(1);return
    check(h._queue==Habits.Queue.WAITING and h._shopper.visible,"original visible actual shopper and wait state")
    for i in range(250):
        if h._queue==Habits.Queue.CALLED:break
        await physics_frame
    check(h._queue==Habits.Queue.CALLED and not h._shopper.visible,"original real wait and shopper finished")
    check(await _use(main,old_desk) and main.gameplay_session.metrics.processed_events.has(Habits.MALL_EVENT),"original actual counter and original one-time receipt")
    await _frames(5)
    check(c._start.visible and c._ledger.history.size()==baseline_history+1 and int(c._ledger.scores["trust"])==int(baseline["trust"])+5 and int(c._ledger.scores["cooperation"])==int(baseline["cooperation"])+8,"original exact reward unlocks optional extension")
    check(main._save_gameplay_checkpoint(),"real previous safe counter spot saved")
    var before:Dictionary=Repo.read_save_detail(PATH)
    var historical:Dictionary={"version":1,"player":before["data"]["player"].duplicate(true),"civic_session":before["data"]["civic_session"].duplicate(true)}
    var historical_file:=FileAccess.open(LEGACY,FileAccess.WRITE)
    if historical_file==null:check(false,"synthetic historical file");main.free();quit(1);return
    historical_file.store_string(JSON.stringify(historical));historical_file.close()
    var scores:Dictionary=c._ledger.scores.duplicate(true);var count:int=c._ledger.history.size()
    check(await _use(main,c._start) and c.active and c.phase==Queue.Phase.JOIN_INITIAL and c.order==["a","b"] and c._actors.size()==2,"actual start spawns two visible training shoppers in real order")
    if not c.active:check(false,c._message);main.free();quit(1);return
    var a:AnimatableBody3D=c._body("a");var b:AnimatableBody3D=c._body("b")
    check(a.collision_layer==8 and b.collision_layer==8 and a.get_node("ActualShopperBody") is CollisionShape3D and b.global_position.is_equal_approx(c._slot(1)),"genuine physical occupied bodies and exact original order")
    # Actual early counter approach from clear east side, never walk through A.
    check(await _walk(main,Vector3(28.05,.12,173.5)) and await _walk(main,Vector3(26.7,.12,173.4)),"continuous safe early-counter approach")
    await _at_use(main,old_desk,true)
    check(c.phase==Queue.Phase.JOIN_INITIAL and c._message.contains("Not your turn") and c._ledger.history.size()==count,"early actual counter skip rejected")
    if not await _join_initial(main,c):check(false,"join actual tail: "+c._message);main.free();quit(1);return
    check(c.order==["a","b",Queue.PLAYER] and is_instance_valid(c._body("c")) and c._body("c").global_position.z>c._slot(3).z,"real later shopper starts actual approach, not invisible place")
    var arriving:AnimatableBody3D=c._body("c")
    check(await _wait_phase(c,Queue.Phase.STEP_ASIDE),"later shopper actually reaches tail")
    check(c.order==["a","b",Queue.PLAYER,"c"] and c._witnessed_arrival and c._body("c")==arriving and arriving.global_position.distance_to(c._slot(3))<.06,"actual ordered arrival behind player")
    var elapsed:float=c._elapsed
    var old_pose:Vector3=main.player.global_position
    var rejected:Dictionary=before["data"].duplicate(true);rejected.erase("version");rejected.erase("checksum");rejected["player"]["x"]=99999.0
    check(Repo.write_save(rejected,BAD) and not main._load_gameplay_checkpoint(Repo.read_save_detail(BAD)),"checksum-valid early rejected warm checkpoint")
    check(c.phase==Queue.Phase.STEP_ASIDE and c.order==["a","b",Queue.PLAYER,"c"] and c._body("a")==a and c._body("c")==arriving and c._elapsed==elapsed and main.player.global_position.is_equal_approx(old_pose),"warm rejection preserves exact visible bodies/order/timer/pose")
    await _frames(4)
    var body_probe:=BoxShape3D.new();body_probe.size=Vector3(.4,1,.4)
    var probe:=PhysicsShapeQueryParameters3D.new();probe.shape=body_probe;probe.transform.origin=a.global_position+Vector3.UP*.8;probe.collision_mask=8
    var physical:bool=false
    for hit in main.get_world_3d().direct_space_state.intersect_shape(probe,8):
        if hit.get("collider")==a:physical=true
    check(physical,"restored exact shopper body is actually solid in physical world")
    # Late actual blocked checkpoint target outside practice footprint.
    var blocker:=StaticBody3D.new();blocker.position=Vector3(22,.9,164);blocker.collision_layer=1
    var collision:=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=Vector3(2,1.8,2);collision.shape=box;blocker.add_child(collision);main.add_child(blocker);await _frames(4)
    var late:Dictionary=before["data"].duplicate(true);late.erase("version");late.erase("checksum");late["player"]["x"]=22.0;late["player"]["y"]=.1;late["player"]["z"]=164.0
    var prior_ledger:String=JSON.stringify(c._ledger.snapshot(),"",true);elapsed=c._elapsed
    check(Repo.write_save(late,BAD) and not main._load_gameplay_checkpoint(Repo.read_save_detail(BAD)) and main.status_label.text.contains("Saved player destination"),"actual late blocked player checkpoint rejects after staging")
    check(c.active and c._body("a")==a and c._body("c")==arriving and c.order==["a","b",Queue.PLAYER,"c"] and c._elapsed==elapsed and JSON.stringify(c._ledger.snapshot(),"",true)==prior_ledger,"real rollback preserves exact earlier order/body and ledger")
    blocker.queue_free();await _frames(4)
    check(main._load_gameplay_checkpoint(before),"successful previous clear counter checkpoint after temporary body suspension")
    await _frames(5)
    check(not c.active and c._actors.is_empty() and not is_instance_valid(a) and c._ledger.processed_events.has(Habits.MALL_EVENT) and not c._ledger.processed_events.has(Queue.RECEIPT),"successful Continue retires unfinished training, preserves original")
    check(await _use(main,c._start) and c.active,"new actual retry")
    if not await _join_initial(main,c) or not await _wait_phase(c,Queue.Phase.STEP_ASIDE):check(false,"retry actual arrival "+c._message);main.free();quit(1);return
    # Actual voluntary side walk first relinquishes old spot before rejoining.
    var later:AnimatableBody3D=c._body("c")
    check(await _walk(main,c._side.global_position+Vector3(0,0,.38)) and not c.order.has(Queue.PLAYER) and c.phase==Queue.Phase.LEFT,"physical departure relinquishes old order place")
    await _at_use(main,c._side)
    check(await _wait_phase(c,Queue.Phase.REJOIN) and c.order==["a","b","c"] and later.global_position.distance_to(c._slot(2))<.06 and c._side_used,"later visible shopper physically moves into former place, new tail only")
    check(await _walk(main,Vector3(28.05,.12,179.38)) and await _walk(main,c._mark.global_position+Vector3(0,0,.36)),"continuous safe actual walk behind newly advanced later shopper")
    await _at_use(main,c._mark)
    check(c.phase==Queue.Phase.SERVING and c.order==["a","b","c",Queue.PLAYER] and c._rejoined,"real arrival order after interruption rejoin, no old place")
    # User can physically abandon after rejoin; no credit, restart required.
    check(await _walk(main,Vector3(28.05,.12,179.4)) and not c.active and c._ledger.history.size()==count,"actual abandonment after fair rejoin resets without reward")
    check(await _use(main,c._start) and c.active,"retry after abandonment")
    if not await _join_initial(main,c) or not await _step_and_rejoin(main,c):check(false,"second correct rejoin "+c._message);main.free();quit(1);return
    if not await _follow_line(main,c):check(false,"actual follow line, service, exit: "+c._message+" order="+str(c.order)+" served="+str(c.served));main.free();quit(1);return
    check(advance_guards>0,"measured physical advance guard while preceding shoppers actually move")
    check(c.phase==Queue.Phase.YOUR_TURN and c.order==[Queue.PLAYER] and c.served==Queue.CUSTOMERS and c._actors.is_empty() and c._engaged_slot(0),"all three actual earlier shoppers complete service and physically retire in exact arrival order")
    await _at_use(main,old_desk,true)
    check(not c.active and c._ledger.processed_events.has(Queue.RECEIPT) and c._ledger.history.size()==count+1 and int(c._ledger.scores["trust"])==int(scores["trust"])+4 and int(c._ledger.scores["cooperation"])==int(scores["cooperation"])+4,"actual first valid use of real counter grants one unique fair queue receipt")
    check(old_desk.get_instance_id()==original_desk_id and old_desk.label.text=="SERVICE COUNTER" and h._targets["join"].label.text=="QUEUE COMPLETE","original counter identity and previous queue labels unchanged")
    var reason:bool=false
    for entry in c._ledger.history:
        if entry["id"]==Queue.RECEIPT and entry["reason"]==Queue.REASON:reason=true
    check(reason,"exact distinct verified queue receipt/reason")
    check(await _use(main,c._start) and c.active and main._save_gameplay_checkpoint(),"ordinary save with earned fair receipt and incomplete replay")
    var incomplete:Dictionary=Repo.read_save_detail(PATH)
    check(not incomplete["data"].has("station_mall_queue_checkpoint"),"no new persistent training schema")
    main.queue_free();await process_frame
    var menu:Control=MenuScene.instantiate() as Control
    menu.checkpoint_path=PATH;root.add_child(menu);current_scene=menu
    check(menu.continue_button.visible and not menu.continue_button.disabled,"cold actual menu offers current verified generation")
    menu.continue_button.pressed.emit()
    for i in range(12):
        await process_frame
        if is_instance_valid(current_scene) and current_scene.name=="Main":break
    if not is_instance_valid(current_scene) or current_scene.name!="Main":check(false,"cold menu Continue");quit(1);return
    main=current_scene as Node3D;main.checkpoint_path=PATH;await _frames(14)
    c=main.station_mall_queue_practice
    check(not c.active and c._actors.is_empty() and c._ledger.processed_events.has(Queue.RECEIPT) and c._ledger.processed_events.has(Habits.MALL_EVENT),"cold Continue earned-only and no training actors")
    var final_scores:Dictionary=c._ledger.scores.duplicate(true);var final_count:int=c._ledger.history.size()
    check(await _use(main,c._start) and c.active and await _solve(main,c) and c._ledger.history.size()==final_count and c._ledger.scores==final_scores,"actual complete fair replay no duplicated reward")
    check(await _use(main,c._start) and c.active,"expiry/pause practice begins")
    elapsed=c._elapsed;paused=true;await _frames(10);paused=false
    check(c.active and c._elapsed==elapsed,"global Pause freezes fair queue")
    c._elapsed=Queue.ATTEMPT_SECONDS-.02;await _frames(5)
    check(not c.active and c._actors.is_empty() and c._ledger.history.size()==final_count,"actual expiry retires training actors")
    check(await _use(main,c._start) and c.active,"expiry retry")
    var obstruction:=StaticBody3D.new();obstruction.collision_layer=1;obstruction.position=Vector3(28.05,.5,180.0)
    var cs:=CollisionShape3D.new();var bx:=BoxShape3D.new();bx.size=Vector3(.6,1,.6);cs.shape=bx;obstruction.add_child(cs);main.add_child(obstruction);await _frames(55)
    check(not c.active and c._message.contains("blocked") and c._actors.is_empty(),"dynamic physical exit-route blockage retires practice safely")
    obstruction.queue_free();await _frames(3)
    check(await _use(main,c._start) and c.active,"clear exit retry")
    check(await _use(main,c._start) and not c.active,"explicit cancel retires queue")
    check(await _use(main,c._start) and c.active,"real mounted interruption attempt")
    var bike:CivicRideableBike=main.get_node("PilotPracticeBike")
    var old_bike:Transform3D=bike.global_transform
    var at:=Vector3(31.2,.12,177.5)
    var ray:=PhysicsRayQueryParameters3D.create(at+Vector3.UP*.7,at+Vector3.DOWN*.7,1)
    var floor:Dictionary=main.get_world_3d().direct_space_state.intersect_ray(ray)
    if floor.is_empty():check(false,"real mall mount floor");main.free();quit(1);return
    bike.global_position=floor["position"];bike.global_rotation=Vector3.ZERO;bike.force_update_transform();await _frames(4)
    if not await _seed(main,bike.global_position+Vector3(-.98,.08,0)) or not main.player.mount_bike(bike):check(false,"actual mall clear bike mount: "+main.status_label.text);main.free();quit(1);return
    await _frames(5)
    check(not c.active and c._actors.is_empty() and c._message.contains("on foot") and c._ledger.history.size()==final_count,"real mounted player cancels practice without reward")
    c._start.interact(main.player)
    check(not c.active,"mounted player cannot start")
    await _frames(40)
    check(main.player.dismount_bike(),"actual safe bike dismount")
    bike.global_transform=old_bike;bike.force_update_transform();await _frames(4)
    main.queue_free();await process_frame
    menu=MenuScene.instantiate() as Control;menu.checkpoint_path=LEGACY;root.add_child(menu);current_scene=menu
    check(menu.continue_button.visible and not menu.continue_button.disabled,"historical V1 original queue Menu accepts save")
    menu.continue_button.pressed.emit()
    for i in range(12):
        await process_frame
        if is_instance_valid(current_scene) and current_scene.name=="Main":break
    if not is_instance_valid(current_scene) or current_scene.name!="Main":check(false,"historical cold continue");quit(1);return
    main=current_scene as Node3D;main.checkpoint_path=LEGACY;await _frames(14)
    c=main.station_mall_queue_practice
    check(not c.active and c._ledger.processed_events.has(Habits.MALL_EVENT) and not c._ledger.processed_events.has(Queue.RECEIPT) and c._start.visible,"historical original-only Continue unlocks fresh practice without invented award")
    _clean();main.free()
    if failures==0:print("CIVIC_CHAOS_EDU_M4_QUEUE_PRACTICE_PASS checks=%d failures=0"%checks)
    else:print("CIVIC_EDU_M4_FAIR_QUEUE_FAIL checks=%d failures=%d"%[checks,failures])
    quit(1 if failures else 0)
