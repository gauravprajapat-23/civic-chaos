extends SceneTree
## Real original can reward and expanded material-condition practice,
## actual player walks between physical props and original authored bins.
## Only isolated synthetic named save generations.
const MainScene=preload("res://scenes/core/main.tscn")
const MenuScene=preload("res://scenes/core/menu.tscn")
const Sort=preload("res://scripts/civic/riverfront_sorting_practice.gd")
const Habits=preload("res://scripts/civic/riverfront_habits.gd")
const Repo=preload("res://scripts/core/save_repository.gd")
const PATH:="user://edu_m3_sorting_practice_test.json"
const BAD:="user://edu_m3_sorting_invalid_test.json"
const LEGACY:="user://edu_m3_sorting_legacy_test.json"
var checks:int=0
var failures:int=0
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
func _pair(main:Node3D,c:CivicRiverfrontSortingPractice)->bool:
    for id in ["bottle","wrapper"]:
        if not await _use(main,c._samples.get(id)) or not c._inspected.has(id):return false
        if not await _use(main,c._samples.get(id)) or c._carrying!=id:return false
        if not await _use(main,c._bins[Sort.MATERIALS[id]["bin"]]):return false
    return not c.active
func _run()->void:
    _clean()
    var main:Node3D=MainScene.instantiate() as Node3D
    main.checkpoint_path=PATH;root.add_child(main);await _frames(12)
    var c:CivicRiverfrontSortingPractice=main.riverfront_sorting_practice
    check(is_instance_valid(c) and c._routes_clear(),"real two bins and supported authored route; course wired")
    if not is_instance_valid(c) or not c._routes_clear():main.free();quit(1);return
    var old_can:Node3D=main.riverfront_habits._targets["can"]
    var original_scores:Dictionary=main.gameplay_session.metrics.scores.duplicate(true)
    var original_count:int=main.gameplay_session.metrics.history.size()
    var bins:Array[int]=[(c._bins["recycle"] as Node3D).get_instance_id(),(c._bins["rubbish"] as Node3D).get_instance_id()]
    check(not c._start.visible and not c.active,"original can required before extension")
    c._start.interact(main.player)
    check(not c.active,"locked extension rejects direct use")
    if not await _use(main,old_can,false,true):check(false,"original actual E can");main.free();quit(1);return
    check(main.riverfront_habits._carrying_can and not old_can.visible,"original physical can pickup unchanged")
    check(await _use(main,c._bins["rubbish"]) and main.riverfront_habits._carrying_can and not main.gameplay_session.metrics.processed_events.has(Habits.PARK_EVENT),"original wrong bin still retains can")
    check(await _use(main,c._bins["recycle"]) and main.gameplay_session.metrics.processed_events.has(Habits.PARK_EVENT),"original correct actual bin receipt")
    await _frames(4)
    check(c._start.visible and int(c._ledger.scores["trust"])==int(original_scores["trust"])+6 and int(c._ledger.scores["cooperation"])==int(original_scores["cooperation"])+8 and c._ledger.history.size()==original_count+1,"original exact score and post-can practice unlock")
    var baseline:Dictionary=c._ledger.scores.duplicate(true)
    var count:int=c._ledger.history.size()
    check(main._save_gameplay_checkpoint(),"original receipt can save ordinary checkpoint")
    var before:Dictionary=Repo.read_save_detail(PATH)
    # Actual old flat v1 shape before optional sorting existed. Use only
    # the authentic original ledger + player from an actual valid save.
    var historical:Dictionary={"version":1,"player":before["data"]["player"].duplicate(true),"civic_session":before["data"]["civic_session"].duplicate(true)}
    var historical_file:=FileAccess.open(LEGACY,FileAccess.WRITE)
    if historical_file==null:check(false,"create synthetic historical save");main.free();quit(1);return
    historical_file.store_string(JSON.stringify(historical));historical_file.close()
    check(bool(Repo.read_save_detail(LEGACY).get("ok",false)),"actual historical v1 original-can save readable")
    if not await _use(main,c._start):check(false,"actual practice start");main.free();quit(1);return
    check(c.active and c._samples.size()==2 and c._bins["recycle"].label.text=="CANS & BOTTLES" and c._bins["rubbish"].label.text=="GENERAL WASTE","original actual bins reused with honest labels")
    if not c.active:check(false,c._message);main.free();quit(1);return
    var bottle:CivicRiverfrontHabitTarget=c._samples["bottle"]
    var wrapper:CivicRiverfrontHabitTarget=c._samples["wrapper"]
    check(c._visuals["bottle"].get_child_count()>=3 and c._visuals["wrapper"].get_child_count()==3,"different visible sample geometry including wrapper food residue")
    c.use_bin(main.player,"recycle")
    check(c._carrying=="" and c._sorted.is_empty(),"remote empty bin cannot grant progress")
    check(await _use(main,bottle) and c._inspected.has("bottle") and c._carrying=="" and c._message.contains("empty and clean"),"actual on-foot walk and inspect material condition before pickup")
    var original_bottle:Node3D=c._visuals["bottle"]
    check(await _use(main,bottle,true,true) and c._carrying=="bottle" and c._carried_visual==original_bottle and original_bottle.get_parent()==main.player.visual and not bottle.visible,"second actual E transfers same model to avatar")
    check(c.guidance_state().get("target")==((c._bins["recycle"] as Node3D).global_position.lerp((c._bins["rubbish"] as Node3D).global_position,.5)+Vector3(0,0,1.3)) and not c._message.contains("Use the existing"),"guide points between both real bins without revealing correct decision")
    check(await _use(main,wrapper) and c._carrying=="bottle" and not c._inspected.has("wrapper"),"cannot carry two distinct materials at once")
    check(await _use(main,c._bins["rubbish"]) and c._carried_visual==original_bottle and c._sorted.is_empty() and c._message.contains("Item retained") and c._ledger.history.size()==count,"actual continuous carry to wrong bin retains exact item; no contamination or reward")
    var carry_timer:float=c._elapsed
    var rejected:Dictionary=before["data"].duplicate(true);rejected.erase("version");rejected.erase("checksum");rejected["player"]["x"]=99999.0
    check(Repo.write_save(rejected,BAD) and not main._load_gameplay_checkpoint(Repo.read_save_detail(BAD)),"checksum-valid rejected warm checkpoint")
    check(c.active and c._carrying=="bottle" and c._carried_visual==original_bottle and c._elapsed==carry_timer and c._inspected.has("bottle") and original_bottle.get_parent()==main.player.visual,"failed restore preserves exact carry/inspection/timer")
    # A late collision rejection occurs after incoming civic/world staging;
    # prove the exact carried object and old ledger survive that rollback,
    # not only the early malformed player guard above.
    var blocker:=StaticBody3D.new();blocker.position=Vector3(-22,.9,163);blocker.collision_layer=1;blocker.collision_mask=0
    var block_shape:=CollisionShape3D.new();var block_box:=BoxShape3D.new();block_box.size=Vector3(2,1.8,2);block_shape.shape=block_box;blocker.add_child(block_shape);main.add_child(blocker)
    await _frames(4)
    var late:Dictionary=before["data"].duplicate(true);late.erase("version");late.erase("checksum")
    late["player"]["x"]=-22.0;late["player"]["y"]=.10;late["player"]["z"]=163.0
    var prior_ledger:String=JSON.stringify(c._ledger.snapshot(),"",true)
    var prior_pos:Vector3=main.player.global_position;var prior_timer:float=c._elapsed
    check(Repo.write_save(late,BAD) and not main._load_gameplay_checkpoint(Repo.read_save_detail(BAD)) and main.status_label.text.contains("Saved player destination"),"real late blocked physical destination rejects after staging")
    check(c.active and c._carried_visual==original_bottle and c._carrying=="bottle" and c._elapsed==prior_timer and JSON.stringify(c._ledger.snapshot(),"",true)==prior_ledger and main.player.global_position.is_equal_approx(prior_pos),"late real rollback retains original exact avatar carry, ledger, timer and pose")
    blocker.queue_free();await _frames(4)
    check(main._load_gameplay_checkpoint(before),"real valid earlier generation can restore")
    await _frames(4)
    check(not c.active and not is_instance_valid(original_bottle) and c._ledger.processed_events.has(Habits.PARK_EVENT) and not c._ledger.processed_events.has(Sort.RECEIPT),"successful Continue cancels incomplete carry but retains original earned receipt")
    check(await _use(main,c._start) and c.active,"actual safe retry")
    check(await _use(main,c._samples["bottle"]) and await _use(main,c._samples["bottle"]) and c._carrying=="bottle","actual bottle inspect and pickup on retry")
    check(await _use(main,c._bins["recycle"]) and c._sorted.get("bottle")=="recycle" and not c._ledger.processed_events.has(Sort.RECEIPT),"correct clean-bottle bin only partial, no new score")
    check(await _use(main,c._samples["wrapper"]) and c._inspected.has("wrapper") and c._message.contains("food residue"),"actual wrapper observation identifies contamination")
    var original_wrapper:Node3D=c._visuals["wrapper"]
    check(await _use(main,c._samples["wrapper"]) and c._carried_visual==original_wrapper and original_wrapper.get_parent()==main.player.visual,"actual wrapper carried with same visible node")
    check(await _use(main,c._bins["recycle"]) and c._carried_visual==original_wrapper and c._sorted.size()==1 and c._message.contains("contaminate") and c._ledger.history.size()==count,"actual contaminated wrapper into recycling rejected without disposal or reward")
    check(await _use(main,c._bins["rubbish"]) and not c.active and c._ledger.processed_events.has(Sort.RECEIPT) and c._ledger.history.size()==count+1 and c._ledger.scores["trust"]==int(baseline["trust"])+4 and c._ledger.scores["cooperation"]==int(baseline["cooperation"])+4,"correct pair awards exact independent exercise once")
    check(main.riverfront_habits._targets["recycle"].get_instance_id()==bins[0] and main.riverfront_habits._targets["rubbish"].get_instance_id()==bins[1] and c._bins["recycle"].label.text=="CAN RECYCLED","original bin identity and original completed label preserved")
    var reason:bool=false
    for e in c._ledger.history:
        if e["id"]==Sort.RECEIPT and e["reason"]==Sort.REASON:reason=true
    check(reason,"distinct exact verified material receipt/reason")
    check(await _use(main,c._start) and c.active,"completed practice replay remains available")
    check(await _use(main,c._samples["bottle"]) and await _use(main,c._samples["bottle"]) and main._save_gameplay_checkpoint(),"ordinary save while replay incomplete, earned-only")
    var incomplete:Dictionary=Repo.read_save_detail(PATH)
    check(not incomplete["data"].has("riverfront_sorting_checkpoint"),"no new save schema for transient exercise")
    main.queue_free();await process_frame
    var menu:Control=MenuScene.instantiate() as Control
    menu.checkpoint_path=PATH;root.add_child(menu);current_scene=menu
    check(menu.continue_button.visible and not menu.continue_button.disabled,"actual fresh Menu offers verified checkpoint")
    menu.continue_button.pressed.emit()
    for i in range(12):
        await process_frame
        if is_instance_valid(current_scene) and current_scene.name=="Main":break
    if not is_instance_valid(current_scene) or current_scene.name!="Main":check(false,"cold menu Continue");quit(1);return
    main=current_scene as Node3D;main.checkpoint_path=PATH;await _frames(14)
    c=main.riverfront_sorting_practice
    check(not c.active and c._carried_visual==null and c._ledger.processed_events.has(Sort.RECEIPT) and c._ledger.processed_events.has(Habits.PARK_EVENT) and c._start.visible,"cold Continue retains both receipts, resets unfinished replay")
    var final_scores:Dictionary=c._ledger.scores.duplicate(true)
    var final_count:int=c._ledger.history.size()
    check(await _use(main,c._start) and c.active and await _pair(main,c) and c._ledger.scores==final_scores and c._ledger.history.size()==final_count,"actual full continuous replay earns no duplicate")
    check(await _use(main,c._start) and c.active,"new retry can begin")
    var old_timer:float=c._elapsed
    paused=true;await _frames(12);paused=false
    check(c.active and c._elapsed==old_timer,"global pause freezes exercise")
    c._elapsed=Sort.ATTEMPT_LIMIT-.02;await _frames(5)
    check(not c.active and c._ledger.history.size()==final_count,"actual expiry clears partial practice with no reward")
    check(await _use(main,c._start) and c.active,"expiry permits retry")
    var obstacle:=StaticBody3D.new();obstacle.position=Vector3(-21.3,.5,174.6);obstacle.collision_layer=1
    var collision:=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=Vector3(.6,1,.6);collision.shape=box
    obstacle.add_child(collision);main.add_child(obstacle);await _frames(55)
    check(not c.active and c._message.contains("blocked") and c._ledger.history.size()==final_count,"real dynamic obstruction resets exercise safely")
    obstacle.queue_free();await _frames(3)
    check(await _use(main,c._start) and c.active,"actual obstruction removal permits retry")
    check(await _use(main,c._start) and not c.active,"explicit start-marker cancel")
    check(await _use(main,c._start) and c.active,"mounted-negative attempt begins")
    var bike:CivicRideableBike=main.get_node("PilotPracticeBike")
    var old_bike:Transform3D=bike.global_transform
    var at:=Vector3(-26,0.12,175.7)
    var ray:=PhysicsRayQueryParameters3D.create(at+Vector3.UP*.7,at+Vector3.DOWN*.7,1)
    var floor:Dictionary=main.get_world_3d().direct_space_state.intersect_ray(ray)
    if floor.is_empty():check(false,"mount negative actual park floor");main.free();quit(1);return
    bike.global_position=floor["position"];bike.global_rotation=Vector3.ZERO;bike.force_update_transform();await _frames(4)
    if not await _seed(main,bike.global_position+Vector3(-.98,.08,0)) or not main.player.mount_bike(bike):check(false,"actual safe park bike mount: "+main.status_label.text);main.free();quit(1);return
    await _frames(5)
    check(not c.active and c._message.contains("on foot") and c._ledger.history.size()==final_count,"actual mounted rider cancels exercise without reward")
    c._start.interact(main.player)
    check(not c.active,"actual mounted rider cannot start")
    await _frames(40)
    check(main.player.dismount_bike(),"actual safe dismount")
    bike.global_transform=old_bike;bike.force_update_transform();await _frames(4)
    main.queue_free();await process_frame
    menu=MenuScene.instantiate() as Control;menu.checkpoint_path=LEGACY;root.add_child(menu);current_scene=menu
    check(menu.continue_button.visible and not menu.continue_button.disabled,"actual historical v1 menu accepts original-only checkpoint")
    menu.continue_button.pressed.emit()
    for i in range(12):
        await process_frame
        if is_instance_valid(current_scene) and current_scene.name=="Main":break
    if not is_instance_valid(current_scene) or current_scene.name!="Main":check(false,"historical cold continue");quit(1);return
    main=current_scene as Node3D;main.checkpoint_path=LEGACY;await _frames(14)
    c=main.riverfront_sorting_practice
    check(not c.active and c._ledger.processed_events.has(Habits.PARK_EVENT) and not c._ledger.processed_events.has(Sort.RECEIPT) and c._start.visible and not main.riverfront_habits._targets["can"].visible,"historical v1 original receipt unlocks fresh exercise without invented new progress")
    _clean();main.free()
    if failures==0:print("CIVIC_CHAOS_EDU_M3_SORTING_PRACTICE_PASS checks=%d failures=0"%checks)
    else:print("CIVIC_EDU_M3_SORTING_FAIL checks=%d failures=%d"%[checks,failures])
    quit(1 if failures else 0)
