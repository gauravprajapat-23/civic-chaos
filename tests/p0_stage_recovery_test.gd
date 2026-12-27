extends SceneTree
## Fault injection through the real Main cleanup configure entry. The
## preceding mission actors are inert synthetic finished prerequisites;
## tutorial completion and cleanup registration use actual manager APIs.
const MainScene = preload("res://scenes/core/main.tscn")
const WrongWay = preload("res://scripts/civic/wrong_way_live_mission.gd")
const Parking = preload("res://scripts/civic/illegal_parking_mission.gd")
const Cleanup = preload("res://scripts/civic/market_cleanup_mission.gd")

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var main: Node3D = MainScene.instantiate() as Node3D
    root.add_child(main)
    main.set_process(false)
    var session: CivicGameplaySession = main.gameplay_session
    session.tutorial_completed.disconnect(main._on_footpath_tutorial_completed)
    session.set_physics_process(false)
    main.player.set_physics_process(false)
    var initial: Dictionary = session.snapshot()
    main.player.global_position = session.marker.global_position + Vector3(0, 0, 1.2)
    if not session.perform_incident_action(main.player, "inspect") or not session.perform_incident_action(main.player, "report"):
        _fail("actual tutorial interaction could not complete prerequisite")
        return
    for i in range(150):
        session._physics_process(1.0 / 60.0)
    await process_frame
    session._physics_process(1.0 / 60.0)
    if not session.finished or not session.can_restore(session.snapshot()):
        _fail("actual tutorial prerequisite did not finish")
        return
    var completed: Dictionary = session.snapshot()
    # An earlier-stage rollback must restore its physical orange crate,
    # even if a later restore queued the original node for deletion.
    if not session.restore(initial) or not is_instance_valid(session.marker) or session.marker.is_queued_for_deletion() or session.marker.collision_layer == 0:
        _fail("rollback to tutorial lost its physical obstruction")
        return
    if not session.restore(completed) or is_instance_valid(session.marker):
        _fail("finished tutorial retained active obstruction on restore")
        return
    var wrong: CivicWrongWayLiveMission = WrongWay.new() as CivicWrongWayLiveMission
    wrong.finished = true
    main.wrong_way_world = wrong
    var parking: CivicIllegalParkingMission = Parking.new() as CivicIllegalParkingMission
    parking.finished = true
    main.parking_world = parking
    # One conflicting pre-existing mission causes configure to register
    # an incident first and then fail. Exact old civic history must survive.
    if not session.missions.register_mission({"id": Cleanup.MISSION_ID, "reward": 90, "objectives": [{"event": "litter_evidence", "target": 1}]}):
        _fail("synthetic registration conflict failed")
        return
    var before: Dictionary = session.snapshot()
    main._start_market_cleanup_mission()
    if is_instance_valid(main.cleanup_world) or session.snapshot() != before or main._stage_retry_attempts != 1 or main.get_node_or_null("MarketCleanupMission") != null:
        _fail("failed stage mutated ledger, kept physical actors or was not retryable")
        return
    if not bool(main.mission_guide.current_state().get("retry_stage_available", false)):
        _fail("actual mission guide did not expose Retry staging")
        return
    # Exact retry cadence stops after the bounded budget.
    for i in range(4):
        main._process(4.0)
        await process_frame
    if main._stage_retry_attempts != 5 or session.snapshot() != before:
        _fail("bounded real staging retries changed the prior ledger")
        return
    main._process(60.0)
    await process_frame
    if main._stage_retry_attempts != 5:
        _fail("persistent failure caused unbounded automatic retry")
        return
    if not session.restore(completed):
        _fail("could not remove synthetic conflicting fixture state")
        return
    main.mission_guide.retry_stage_button.pressed.emit()
    await process_frame
    if not is_instance_valid(main.cleanup_world) or main._stage_retry_attempts != 0 or not main._stage_retry_message.is_empty():
        _fail("explicit Retry did not stage actual cleanup")
        return
    var staged_count: int = session.incidents.incidents.size()
    main._start_market_cleanup_mission()
    if session.incidents.incidents.size() != staged_count or staged_count != int(completed["incidents"]["incidents"].size()) + 1:
        _fail("staging retry duplicated incident history")
        return
    if session.missions.claim_reward(Cleanup.MISSION_ID) != 0:
        _fail("stage registration awarded unearned mission points")
        return
    main.wrong_way_world = null
    main.parking_world = null
    wrong.free()
    parking.free()
    main.queue_free()
    await process_frame
    print("CIVIC_CHAOS_P0_STAGE_RECOVERY_PASS")
    quit(0)

func _fail(reason: String) -> void:
    push_error(reason)
    quit(1)
