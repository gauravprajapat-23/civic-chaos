extends SceneTree
## Real prior campaign interactions, then default Main actual witness/owner
## and live card updates for both existing lawful options. Synthetic save.
const MainScene = preload("res://scenes/core/main.tscn")
const Builder = preload("res://scripts/world/junction_builder.gd")
const Session = preload("res://scripts/civic/gameplay_session.gd")
const WrongWay = preload("res://scripts/civic/wrong_way_live_mission.gd")
const Parking = preload("res://scripts/civic/illegal_parking_mission.gd")
const Cleanup = preload("res://scripts/civic/market_cleanup_mission.gd")
const FreeRoam = preload("res://scripts/civic/free_roam_events.gd")
const Campaign = preload("res://scripts/civic/district_campaign.gd")
const Repo = preload("res://scripts/core/save_repository.gd")
const PATH: String = "user://edu_p05_parking_choices_test.json"
const PROPERTY_BLOCKED: String = "user://edu_p05_parking_choice_other_test.json"
const MenuScene = preload("res://scenes/core/menu.tscn")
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
    var unverified:Dictionary=parking.incident_card_state()
    _check(not unverified["can_inspect"] and not unverified["can_report"] and not unverified["can_alternative"] and str(unverified["evidence"]).contains("not verified evidence"),"unwitnessed parked car not falsely described as verified obstruction")
    actor.position = parking.parking_owner.position + Vector3(0, 0, 1.8)
    for frame in range(430):
        await physics_frame
        if parking.observed_blockage:
            break
    if not parking.observed_blockage:return {}
    var payload:Dictionary={"player":{"x":20.0,"y":.25,"z":-6.4,"yaw":0.0},"civic_session":session.snapshot(),"wrong_way_checkpoint":wrong.snapshot(),"parking_checkpoint":parking.snapshot()}
    world.queue_free();await process_frame;await physics_frame
    return payload

func _check(ok:bool,label:String)->void:
    count+=1
    if not ok: failures+=1;push_error(label)
func _frames(n:int)->void:
    for i in range(n):await physics_frame
func _branch(payload:Dictionary,response:String,path:String)->bool:
    var main:Node3D=MainScene.instantiate() as Node3D
    main.checkpoint_path=path;root.add_child(main);await _frames(12)
    if not Repo.write_save(payload,path) or not main._load_gameplay_checkpoint(Repo.read_save_detail(path)):
        _check(false,"real prerequisite restore: "+main.status_label.text);main.free();return false
    await _frames(10)
    var parking:CivicIllegalParkingMission=main.parking_world
    if not is_instance_valid(parking):
        _check(false,"actual parking actor restored");main.free();return false
    var baseline:Dictionary=main.gameplay_session.metrics.scores.duplicate(true)
    var award_id:String="parking:%d:reopened"%parking.incident_id
    var owner:Node3D=parking.parking_owner
    main.player.set_physics_process(false)
    var safe:bool=main.player.restore_now_safe(owner.global_position+Vector3(0,.12,1.3),0)
    main.player.set_physics_process(true);await _frames(12)
    if not safe or not main.player.is_on_floor():_check(false,"actual owner safe approach");main.free();return false
    var direction:Vector3=owner.global_position-main.player.global_position;direction.y=0
    main.player.camera_pivot.rotation.y=atan2(-direction.x,-direction.z);await _frames(3)
    main.touch_layer.interact_requested.emit();await _frames(3)
    var card:CivicIncidentDetailCard=main.incident_card
    _check(card.is_open() and not card.inspect_button.disabled and card.report_button.disabled and card.alternative_button.disabled and card.evidence_label.text.contains("Actual pedestrian encountered"),"actual witnessed obstruction card with disabled choices")
    if not card.is_open():main.free();return false
    card.inspect_button.pressed.emit()
    _check(parking.inspected and not card.report_button.disabled and not card.alternative_button.disabled and card.hint_label.text.contains("Both are valid") and card.hint_label.text.contains("Do not move the car yourself") and card.hint_label.text.contains("actual pedestrian passes"),"actual inspect unlocks both existing valid choices and truthful teaching hint")
    _check(parking.guidance_state()["objective"].contains("official coordination") and parking.guidance_state()["dialogue"].contains("Both are valid"),"existing guide explains both real options")
    if response=="request_owner":card.report_button.pressed.emit()
    else:card.alternative_button.pressed.emit()
    _check(parking.response_kind==response and parking.requested_tick>=0 and card.report_button.disabled and card.alternative_button.disabled and not main.gameplay_session.metrics.processed_events.has(award_id),"actual typed action locks both choices, no premature reward")
    _check(card.phase_label.text.contains("Official coordination") if response=="request_service" else card.phase_label.text.contains("Owner agreed"),"distinct actual selected branch communication")
    if response=="request_service":
        var start_position:Vector3=parking.parked_vehicle.global_position
        await _frames(Parking.SERVICE_RESPONSE_TICKS-3)
        _check(parking.parked_vehicle.global_position.is_equal_approx(start_position) and not parking.relocation_started and not main.gameplay_session.metrics.processed_events.has(award_id),"real official delay does not move vehicle or award early")
    var saw_moving:bool=false
    var saw_bay:bool=false
    var live_refresh:bool=true
    for i in range(1800):
        await physics_frame
        if parking.relocation_started and not parking.relocation_complete and not saw_moving:
            saw_moving=true
            live_refresh=live_refresh and card.is_open() and card.evidence_label.text.contains("owner is moving") and card.report_button.disabled
        if parking.relocation_complete and not parking.finished and not saw_bay:
            saw_bay=true
            live_refresh=live_refresh and card.is_open() and card.evidence_label.text.contains("Vehicle is now in the marked bay") and card.evidence_label.text.contains("still must pass") and not main.gameplay_session.metrics.processed_events.has(award_id)
        if parking.finished:break
    _check(saw_moving and saw_bay and live_refresh,"actual open card refresh follows owner/car physical stage and does not call moved vehicle a current obstruction")
    _check(parking.finished and parking.pedestrian_recovered and parking.witness.position.x>=Parking.CLEARANCE_X and card.evidence_label.text.contains("actual pedestrian passed") and card.report_button.disabled and card.alternative_button.disabled,"actual witness crossing updates finished evidence and all decisions remain disabled")
    if not parking.finished:
        print("PARKING_FEEDBACK_DIAGNOSTIC response=",response," stage=",parking.incident_card_state()," blocker=",parking.relocation_blocker," witness=",parking.witness.position," player=",main.player.global_position)
        main.free();return false
    var expected_trust:int=20 if response=="request_owner" else 15
    var expected_cooperation:int=20 if response=="request_owner" else 10
    var ledger:CivicCityMetrics=main.gameplay_session.metrics
    _check(ledger.processed_events.has(award_id) and int(ledger.scores["safety"])==int(baseline["safety"])+15 and int(ledger.scores["trust"])==int(baseline["trust"])+expected_trust and int(ledger.scores["cooperation"])==int(baseline["cooperation"])+expected_cooperation,"existing original exact branch score and receipt preserved")
    var ledger_size:int=ledger.history.size()
    card.report_button.pressed.emit();card.alternative_button.pressed.emit()
    _check(ledger.history.size()==ledger_size and not parking.perform_incident_action(main.player,response),"duplicate completed choices cannot award")
    var snap:Dictionary=parking.snapshot()
    _check(Parking.checkpoint_valid(snap,main.gameplay_session.snapshot()) and snap["response_kind"]==response,"original exact response checkpoint valid")
    main.free();await process_frame
    return true

func _run()->void:
    _clean()
    var payload:Dictionary=await _produce_checkpoint()
    if payload.is_empty():_check(false,"actual prerequisites could not produce checkpoint");quit(1);return
    var a:bool=await _branch(payload,"request_owner",PATH)
    var b:bool=await _branch(payload,"request_service",PROPERTY_BLOCKED)
    _check(a and b,"both real original responses completed actual witness route")
    _clean()
    if failures==0:print("CIVIC_CHAOS_EDU_P05_PARKING_CHOICE_FEEDBACK_PASS checks=%d failures=0"%count)
    else:print("CIVIC_EDU_P05_PARKING_FEEDBACK_FAIL checks=%d failures=%d"%[count,failures])
    quit(1 if failures else 0)
