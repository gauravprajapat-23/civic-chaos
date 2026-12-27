extends SceneTree
## Real prerequisite campaign, default Main/physical evidence, actual USE and UI.
## Synthetic save only; no real user data.
const MainScene = preload("res://scenes/core/main.tscn")
const Builder = preload("res://scripts/world/junction_builder.gd")
const Session = preload("res://scripts/civic/gameplay_session.gd")
const WrongWay = preload("res://scripts/civic/wrong_way_live_mission.gd")
const Parking = preload("res://scripts/civic/illegal_parking_mission.gd")
const Cleanup = preload("res://scripts/civic/market_cleanup_mission.gd")
const FreeRoam = preload("res://scripts/civic/free_roam_events.gd")
const Campaign = preload("res://scripts/civic/district_campaign.gd")
const Repo = preload("res://scripts/core/save_repository.gd")
const PATH: String = "user://edu_m2_evidence_test.json"
const PROPERTY_BLOCKED: String = "user://edu_m2_evidence_legacy_test.json"
const MenuScene = preload("res://scenes/core/menu.tscn")
const Course = preload("res://scripts/civic/market_evidence_practice.gd")
const Challenges = preload("res://scripts/civic/free_roam_challenges.gd")
const Network = preload("res://scripts/world/city_network_definition.gd")
var count: int = 0
var failures: int = 0

func _initialize() -> void:
    call_deferred("_run")

func _clean() -> void:
    for path in [PATH, PROPERTY_BLOCKED]:
        for suffix in ["", ".bak", ".tmp", ".bak.tmp"]:
            if FileAccess.file_exists(path + suffix):
                DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))

func _flat_world() -> Node3D:
    var world := Node3D.new()
    root.add_child(world)
    var floor := StaticBody3D.new()
    floor.position.y = -0.25
    floor.collision_layer = 1
    floor.collision_mask = 0
    var collision := CollisionShape3D.new()
    var slab := BoxShape3D.new()
    slab.size = Vector3(180, 0.5, 120)
    collision.shape = slab
    floor.add_child(collision)
    world.add_child(floor)
    return world

func _cleanup_action(cleanup: CivicMarketCleanupMission, actor: Node3D, kind: String, index: int) -> void:
    var target: CivicCleanupTarget = cleanup._target(kind, index)
    actor.position = target.position + Vector3(0, 0, 1.5)
    target.interact(actor)

func _produce_checkpoint() -> Dictionary:
    var world := _flat_world()
    var actor := Node3D.new()
    world.add_child(actor)
    var session := Session.new() as CivicGameplaySession
    world.add_child(session)
    if not session.configure(world, actor):
        return {}
    actor.position = session.marker.position + Vector3(0, 0, 1.5)
    if not session.perform_incident_action(actor, "inspect") or not session.perform_incident_action(actor, "report"):
        return {}
    for frame in range(180):
        await physics_frame
        if session.finished:
            break
    if not session.finished:
        return {}
    var wrong := WrongWay.new() as CivicWrongWayLiveMission
    world.add_child(wrong)
    if not wrong.configure(world, actor, Builder.make_city_graph(), session):
        return {}
    for frame in range(620):
        await physics_frame
        if wrong.stopped_count >= WrongWay.REQUIRED_STOPPED:
            break
    actor.position = wrong.marker.position + Vector3(0, 0, 1.8)
    if wrong.stopped_count < WrongWay.REQUIRED_STOPPED or not wrong.perform_incident_action(actor, "inspect") or not wrong.perform_incident_action(actor, "report"):
        return {}
    for frame in range(1500):
        await physics_frame
        if wrong.finished:
            break
    if not wrong.finished:
        return {}
    var parking := Parking.new() as CivicIllegalParkingMission
    world.add_child(parking)
    if not parking.configure(world, actor, session):
        return {}
    actor.position = parking.parking_owner.position + Vector3(0, 0, 1.8)
    for frame in range(430):
        await physics_frame
        if parking.observed_blockage:
            break
    if not parking.observed_blockage or not parking.perform_incident_action(actor, "inspect") or not parking.perform_incident_action(actor, "request_owner"):
        return {}
    for frame in range(1400):
        await physics_frame
        if parking.finished:
            break
    if not parking.finished:
        return {}
    var cleanup := Cleanup.new() as CivicMarketCleanupMission
    world.add_child(cleanup)
    if not cleanup.configure(world, actor, session):
        return {}
    for index in range(2):
        _cleanup_action(cleanup, actor, "litter", index)
        _cleanup_action(cleanup, actor, "bin", -1)
    _cleanup_action(cleanup, actor, "helper", -1)
    for frame in range(480):
        await physics_frame
        if cleanup.service_completed:
            break
    if not cleanup.service_completed:
        return {}
    _cleanup_action(cleanup, actor, "litter", 2)
    _cleanup_action(cleanup, actor, "bin", -1)
    if not cleanup.finished or not Campaign.can_unlock(session.snapshot(), wrong.snapshot(), parking.snapshot(), cleanup.snapshot()):
        return {}
    session.set_physics_process(false)
    wrong.set_physics_process(false)
    parking.set_physics_process(false)
    cleanup.set_physics_process(false)
    var roaming := FreeRoam.new() as CivicFreeRoamEvents
    world.add_child(roaming)
    roaming.set_physics_process(false)
    actor.position = Vector3(40, 0, 40)
    if not roaming.configure(actor, session):
        return {}
    for i in range(40):
        await physics_frame
        roaming._physics_process(0.25)
        if not roaming.active_event.is_empty():
            break
    if roaming.active_event.is_empty() or not FreeRoam.checkpoint_valid(roaming.checkpoint_state(), session.snapshot()):
        return {}
    var payload: Dictionary = {
        "player": {"x": 5.7, "y": 0.25, "z": -8.0, "yaw": 0.0},
        "civic_session": session.snapshot(),
        "wrong_way_checkpoint": wrong.snapshot(),
        "parking_checkpoint": parking.snapshot(),
        "cleanup_checkpoint": cleanup.snapshot(),
        "campaign_checkpoint": Campaign.checkpoint(true),
        "free_roam_checkpoint": roaming.checkpoint_state(),
        "exploration_checkpoint": {"schema_version": 1, "visited_ids": []}
    }
    world.queue_free()
    await process_frame
    await physics_frame
    return payload

func _check(ok: bool, reason: String) -> void:
    count += 1
    if not ok:
        failures += 1
        push_error(reason)

func _frames(n: int) -> void:
    for i in range(n):
        await physics_frame


func _seed(main:Node3D,at:Vector3)->bool:
    var actor:CivicPlayerController=main.player
    actor.set_physics_process(false)
    var ok:bool=actor.restore_now_safe(at,0)
    actor.set_physics_process(true)
    await _frames(16)
    return ok and actor.is_on_floor()

func _use(main:Node3D,mark:Node3D)->bool:
    if not is_instance_valid(mark): return false
    if not await _seed(main,mark.global_position+Vector3(0,0.06,0.80)): return false
    var d:Vector3=mark.global_position-main.player.global_position
    main.player.camera_pivot.rotation.y=atan2(-d.x,-d.z)
    await _frames(3)
    main.touch_layer.interact_requested.emit()
    await _frames(3)
    return true

func _inspect(main:Node3D,mark:Node3D)->bool:
    if not await _use(main,mark) or not main.incident_card.is_open() or main.incident_card.inspect_button.disabled: return false
    main.incident_card.inspect_button.pressed.emit()
    return true

func _dismiss(main:Node3D)->void:
    if main.incident_card.is_open(): main.incident_card.dismiss()
    await _frames(3)

func _finish_pair(main:Node3D,c:CivicMarketEvidencePractice)->bool:
    if not await _inspect(main,c._hazard_mark): return false
    await _dismiss(main)
    if not await _inspect(main,c._stored_mark): return false
    main.incident_card.alternative_button.pressed.emit()
    await _dismiss(main)
    if not await _use(main,c._hazard_mark) or not main.incident_card.is_open(): return false
    main.incident_card.report_button.pressed.emit()
    await _dismiss(main)
    return not c.active

func _run()->void:
    _clean()
    var payload:Dictionary=await _produce_checkpoint()
    if payload.is_empty(): _check(false,"real campaign prerequisites");quit(1);return
    var main:Node3D=MainScene.instantiate() as Node3D
    main.checkpoint_path=PATH;root.add_child(main);await _frames(12)
    var c:CivicMarketEvidencePractice=main.market_evidence_practice
    _check(is_instance_valid(c),"Main wires real physical sample course")
    if not is_instance_valid(c): main.free();quit(1);return
    _check(c._variant_clear(0) and c._variant_clear(1),"two measured real safe sites and bypass")
    _check(c._stored_evidence().get("obstructed",true)==false,"actual authored stored crate is physically outside path")
    await _use(main,c._start_mark)
    _check(not c.active and not c._unlocked(),"locked story cannot start")
    _check(Repo.write_save(payload,PROPERTY_BLOCKED) and main._load_gameplay_checkpoint(Repo.read_save_detail(PROPERTY_BLOCKED)),"real completed legacy campaign restores")
    await _frames(10)
    _check(c._unlocked(),"campaign unlocked evidence practice")
    # Hold the unrelated scheduler during the warm checkpoint transaction
    # fixture; the exercise and real actor physics remain active.
    main.free_roam_world.set_physics_process(false)
    main.gameplay_session.set_physics_process(false)
    main.get_node("FourWayJunction").get("simulation").set_physics_process(false)
    main.get_node("DistrictPedestrians").set_physics_process(false)
    # Preserve a legitimate checkpoint at the future temporary crate site.
    if not await _seed(main,Course.SITES[0]+Vector3.UP*0.1): _check(false,"safe future crate site");main.free();quit(1);return
    _check(main._save_gameplay_checkpoint(),"save legitimate clear sidewalk before temporary placement")
    var before:Dictionary=Repo.read_save_detail(PATH)
    var scores:Dictionary=main.gameplay_session.metrics.scores.duplicate(true)
    var ledger_count:int=main.gameplay_session.metrics.history.size()
    var stored_id:int=c._stored.get_instance_id()
    await _use(main,c._start_mark)
    _check(c.active and c.variant==0 and c._hazard_evidence().get("obstructed",false),"actual use creates physical hazard A")
    if not c.active: _check(false,c._message);main.free();quit(1);return
    _check(c.guidance_state().get("target")==c._stored_mark.global_position and c.guidance_state().get("has_target")==true,"active exercise guides actual first sample")
    _check(c._sample_label("hazard")=="A" and c._sample_label("stored")=="B" and is_equal_approx(float(c._hazard_evidence().get("gap",0)),0.66),"neutral comparison real 0.66m side gap")
    _check(not c.perform_incident_action(main.player,"report_verified_obstruction"),"no remote or uninspected report")
    if not await _inspect(main,c._hazard_mark): _check(false,"actual hazard inspect failed: "+c._message);main.free();quit(1);return
    _check(c._observed.size()==1 and main.incident_card.report_button.disabled and main.incident_card.alternative_button.disabled,"first inspected sample cannot decide yet")
    await _dismiss(main)
    var old_body:StaticBody3D=c._hazard
    var old_mark:Node3D=c._hazard_mark
    var old_elapsed:float=c._elapsed
    var rejected:Dictionary=before["data"].duplicate(true)
    rejected.erase("version"); rejected.erase("checksum"); rejected["player"]["x"]=99999.0
    _check(Repo.write_save(rejected,PROPERTY_BLOCKED) and not main._load_gameplay_checkpoint(Repo.read_save_detail(PROPERTY_BLOCKED)),"checksum-valid invalid warm restore rejected")
    _check(c.active and c._hazard==old_body and c._hazard_mark==old_mark and c._elapsed==old_elapsed and c._observed.has("hazard"),"failed restore keeps exact temporary nodes, observed and elapsed")
    await _frames(4)
    _check(not c._hazard_evidence().is_empty(),"reattached exact hazard demonstrably physical")
    var warm_ok:bool=main._load_gameplay_checkpoint(before)
    _check(warm_ok,"warm restore into formerly clear destination succeeds after temporary evidence suspension: "+main.status_label.text+" / "+c._message)
    await _frames(5)
    _check(not c.active and not is_instance_valid(c._hazard) and not c._ledger.processed_events.has(Course.RECEIPTS[0]) and main.player.global_position.distance_to(Course.SITES[0])<0.25,"successful restore cancels incomplete attempt, earned-only and safe placement")
    await _use(main,c._start_mark)
    _check(c.active and c.variant==0,"retry first unearned variant")
    if not await _inspect(main,c._hazard_mark): _check(false,"retry hazard inspect");main.free();quit(1);return
    await _dismiss(main)
    if not await _inspect(main,c._stored_mark): _check(false,"stored inspect");main.free();quit(1);return
    _check(c._observed.size()==2 and not main.incident_card.report_button.disabled and not main.incident_card.alternative_button.disabled,"both physical inspections unlock contextual decisions")
    main.incident_card.report_button.pressed.emit()
    _check(c.active and c._decisions.is_empty() and c._message.contains("Do not report") and c._ledger.history.size()==ledger_count,"false accusation of benign item rejected")
    main.incident_card.alternative_button.pressed.emit()
    _check(c._decisions.get("stored")=="leave_evidence_clear" and not c._ledger.processed_events.has(Course.RECEIPTS[0]),"correct Leave recorded but no partial receipt")
    _check(c.guidance_state().get("target")==c._hazard_mark.global_position and str(c.guidance_state()["objective"]).begins_with("Decide"),"next physical sample guidance updates after decision")
    await _dismiss(main)
    await _use(main,c._hazard_mark)
    main.incident_card.alternative_button.pressed.emit()
    _check(c.active and c._decisions.size()==1 and c._message.contains("physically narrows"),"leaving actual obstruction gives retry feedback")
    main.incident_card.report_button.pressed.emit()
    _check(not c.active and c._ledger.processed_events.has(Course.RECEIPTS[0]) and c._ledger.history.size()==ledger_count+1 and int(c._ledger.scores["trust"])==int(scores["trust"])+Course.VERIFIED_TRUST,"actual correct pair grants exactly one receipt")
    await _dismiss(main)
    _check(c._stored.get_instance_id()==stored_id and c._stored_evidence().get("obstructed",true)==false and not is_instance_valid(c._hazard),"temporary crate retired; stored crate unchanged")
    await _use(main,c._start_mark)
    _check(c.active and c.variant==1 and c._sample_label("hazard")=="B" and c._sample_label("stored")=="A" and c._hazard.global_position.is_equal_approx(Course.SITES[1]),"second actual site swaps neutral labels")
    _check(main._save_gameplay_checkpoint(),"save earned first receipt with incomplete second")
    var incomplete:Dictionary=Repo.read_save_detail(PATH)
    _check(not incomplete["data"].has("market_evidence_checkpoint"),"no fabricated persistent training state")
    main.queue_free();await process_frame
    var menu:Control=MenuScene.instantiate() as Control
    menu.checkpoint_path=PATH;root.add_child(menu);current_scene=menu
    _check(menu.continue_button.visible and not menu.continue_button.disabled,"fresh Continue offers earned checkpoint")
    menu.continue_button.pressed.emit()
    for i in range(12):
        await process_frame
        if is_instance_valid(current_scene) and current_scene.name=="Main": break
    if not is_instance_valid(current_scene) or current_scene.name!="Main": _check(false,"cold continue");quit(1);return
    main=current_scene as Node3D;main.checkpoint_path=PATH;await _frames(14)
    c=main.market_evidence_practice
    _check(not c.active and c._ledger.processed_events.has(Course.RECEIPTS[0]) and not c._ledger.processed_events.has(Course.RECEIPTS[1]),"cold Continue preserves earned-only, no temporary crate")
    await _use(main,c._start_mark)
    _check(c.active and c.variant==1,"cold retry selects missing second physical variant")
    _check(await _finish_pair(main,c) and c._ledger.processed_events.has(Course.RECEIPTS[1]) and c._ledger.history.size()==ledger_count+2,"second actual correct comparison distinct receipt")
    var history_size:int=c._ledger.history.size()
    var final_scores:Dictionary=c._ledger.scores.duplicate(true)
    await _use(main,c._start_mark)
    _check(c.active and c.variant==0,"replay cycles back to first")
    _check(await _finish_pair(main,c) and c._ledger.history.size()==history_size and c._ledger.scores==final_scores,"correct repeat does not farm Trust")
    await _use(main,c._start_mark)
    _check(c.active and c.variant==1,"replay cycles next physical site")
    _check(await _inspect(main,c._hazard_mark),"expiry while actual open evidence card")
    c._elapsed=Course.ATTEMPT_SECONDS-0.02
    await _frames(5)
    _check(not c.active and not is_instance_valid(c._hazard) and c._ledger.history.size()==history_size,"real expiry retires temporary objects without reward")
    _check(main.incident_card.is_open() and main.incident_card.inspect_button.disabled and main.incident_card.report_button.disabled and not main.incident_card.alternative_button.visible,"expired open card updates immediately with no stale actionable controls")
    await _dismiss(main)
    await _use(main,c._start_mark)
    _check(c.active,"expired exercise retry available")
    await _use(main,c._start_mark)
    _check(not c.active and c._ledger.history.size()==history_size,"actual cancel clears training only")
    # Genuine dynamic obstruction on the safe off-road bypass cancels
    # practice instead of leaving the world blocked.
    await _use(main,c._start_mark)
    if not c.active: _check(false,"new dynamic-safety attempt");main.free();quit(1);return
    var obstacle:=StaticBody3D.new();obstacle.collision_layer=1;obstacle.collision_mask=0
    obstacle.position=Course.SITES[c.variant]+Vector3(1.65,0.50,0)
    var collision:=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=Vector3(0.60,1.0,0.60);collision.shape=box
    obstacle.add_child(collision);main.add_child(obstacle)
    await _frames(55)
    _check(not c.active and c._message.contains("bypass changed") and c._ledger.history.size()==history_size,"real newly blocked bypass cancels exercise and no receipt")
    obstacle.queue_free();await _frames(4)
    await _use(main,c._start_mark)
    _check(c.active,"removed obstruction permits fresh exercise")
    # While paused, both simulation and course timer stop.
    var old_timer:float=c._elapsed
    paused=true;await _frames(12);paused=false
    _check(c.active and c._elapsed==old_timer,"global pause freezes course timer")
    # Actual mounted rider rejects on-foot exercise. Mount existing bike
    # at a safe fixture position away from public road.
    var bike:CivicRideableBike=main.get_node("PilotPracticeBike")
    var bike_original:Transform3D=bike.global_transform
    var mount_at:Vector3=main.riverfront_pedestrian_crossing._world_mark("north")+Vector3(-0.45,0,0)
    var ray:=PhysicsRayQueryParameters3D.create(mount_at+Vector3.UP*0.7,mount_at+Vector3.DOWN*0.7,1)
    var ground:Dictionary=main.get_world_3d().direct_space_state.intersect_ray(ray)
    if ground.is_empty(): _check(false,"mount negative ground");main.free();quit(1);return
    bike.global_position=ground["position"];bike.global_rotation=Vector3.ZERO;bike.force_update_transform();await _frames(5)
    if not await _seed(main,bike.global_position+Vector3(-0.98,0.08,0)) or not main.player.mount_bike(bike): _check(false,"mount actual bike");main.free();quit(1);return
    await _frames(5)
    _check(not c.active and c._message.contains("on foot") and c._ledger.history.size()==history_size,"actual mounting retires on-foot practice without receipt")
    c._start_mark.interact(main.player)
    _check(not c.active,"mounted interaction cannot begin practice")
    await _frames(40)
    _check(main.player.dismount_bike(),"actual bicycle dismount succeeds")
    bike.global_transform=bike_original;bike.force_update_transform();await _frames(5)
    _clean()
    main.free()
    if failures==0: print("CIVIC_CHAOS_EDU_M2_EVIDENCE_COMPARISON_PASS checks=%d failures=0"%count)
    else: print("CIVIC_EDU_M2_EVIDENCE_COMPARISON_FAIL checks=%d failures=%d"%[count,failures])
    quit(0 if failures==0 else 1)
