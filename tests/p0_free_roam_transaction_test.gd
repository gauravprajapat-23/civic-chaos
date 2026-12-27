extends SceneTree
## Full Main entry: a valid campaign+Free Roam checkpoint produced through
## actual mission interactions is rejected if its saved physical event
## site is blocked, with prior city, tutorial, disk and player retained.
const MainScene = preload("res://scenes/core/main.tscn")
const Builder = preload("res://scripts/world/junction_builder.gd")
const Session = preload("res://scripts/civic/gameplay_session.gd")
const WrongWay = preload("res://scripts/civic/wrong_way_live_mission.gd")
const Parking = preload("res://scripts/civic/illegal_parking_mission.gd")
const Cleanup = preload("res://scripts/civic/market_cleanup_mission.gd")
const FreeRoam = preload("res://scripts/civic/free_roam_events.gd")
const Campaign = preload("res://scripts/civic/district_campaign.gd")
const Repo = preload("res://scripts/core/save_repository.gd")
const PATH: String = "user://p0_free_roam_transaction_test.json"
const PROPERTY_BLOCKED: String = "user://p0_free_roam_property_blocked_test.json"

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

func _run() -> void:
    _clean()
    var payload: Dictionary = await _produce_checkpoint()
    if payload.is_empty():
        _fail("could not produce valid completed campaign checkpoint through actual mission interactions")
        return
    print("Actual tutorial/wrong-way/parking/cleanup and Free Roam checkpoint produced.")
    var main: Node3D = MainScene.instantiate() as Node3D
    main.checkpoint_path = PATH
    root.add_child(main)
    main.set_process(false)
    main.gameplay_session.set_physics_process(false)
    main.player.set_physics_process(false)
    var junction: Node = main.get_node("FourWayJunction")
    var walkers: Node3D = main.get_node("DistrictPedestrians") as Node3D
    junction.get("simulation").set_physics_process(false)
    walkers.set_physics_process(false)
    await physics_frame
    await physics_frame
    var old_world: Dictionary = junction.call("checkpoint_state", walkers)
    var old_civic: Dictionary = main.gameplay_session.snapshot()
    var old_pos: Vector3 = main.player.global_position
    payload["world_checkpoint"] = old_world
    var active: Dictionary = payload["free_roam_checkpoint"]["active_event"]
    var site: Dictionary = CivicFreeRoamChallenges.site(str(active["site_id"]), str(active["kind"]))
    var blocker := StaticBody3D.new()
    blocker.collision_layer = 1
    blocker.collision_mask = 0
    blocker.position = (site["source"] as Vector3) + Vector3(0, 1.0, 0)
    var collision := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = Vector3(2.0, 2.0, 2.0)
    collision.shape = box
    blocker.add_child(collision)
    main.add_child(blocker)
    await physics_frame
    if not Repo.write_save(payload, PATH):
        _fail("could not write synthetic verified campaign checkpoint")
        return
    var selected: Dictionary = Repo.read_save_detail(PATH)
    var checksum: String = str(selected["data"]["checksum"])
    var loaded: bool = main._load_gameplay_checkpoint(selected)
    if loaded:
        _fail("blocked Free Roam site was reported as successful checkpoint")
        return
    if not main._checkpoint_save_blocked or main.gameplay_session.snapshot() != old_civic or main.player.global_position != old_pos or junction.call("checkpoint_state", walkers) != old_world:
        _fail("late Free Roam rejection lost prior civic/physical state")
        return
    if is_instance_valid(main.free_roam_world) or is_instance_valid(main.wrong_way_world) or is_instance_valid(main.parking_world) or is_instance_valid(main.cleanup_world) or not is_instance_valid(main.gameplay_session.marker) or main.gameplay_session.marker.collision_layer == 0:
        _fail("late rejection published partial mission actors or lost tutorial obstruction")
        return
    if main._save_gameplay_checkpoint() or str(Repo.read_save(PATH)["checksum"]) != checksum:
        _fail("failed restore allowed autosave to overwrite selected checkpoint")
        return
    blocker.queue_free()
    await process_frame
    await physics_frame
    if not main._load_gameplay_checkpoint(selected):
        _fail("clear site did not permit retry of the same valid checkpoint: " + main.status_label.text)
        return
    if main._checkpoint_save_blocked or not main.free_roam_unlocked or not main._finale_acknowledged or not is_instance_valid(main.free_roam_world) or not is_instance_valid(main.exploration_world):
        _fail("complete valid checkpoint did not publish all actors and release save block")
        return
    # The selected on-disk JSON generation is authoritative; the original
    # in-memory payload still contains Godot integer Variants where JSON
    # parses numbers as floats. Compare the full selected records exactly.
    var persisted: Dictionary = selected["data"]
    if main.free_roam_world.active_event != persisted["free_roam_checkpoint"]["active_event"] or main.gameplay_session.metrics.processed_events != persisted["civic_session"]["metrics"]["processed_events"]:
        _fail("recovered event or campaign receipts changed")
        return
    # The same real completed campaign must also save/reload after R10
    # adds optional door and parked-vehicle records; retain the earlier
    # legacy-absence replay above as a backward-compatibility gate.
    if not main._save_gameplay_checkpoint():
        _fail("completed Free Roam could not save property records: " + main.status_label.text)
        return
    var property_selected: Dictionary = Repo.read_save_detail(PATH)
    if not property_selected["data"].has("door_checkpoint") or not property_selected["data"].has("parked_vehicles_checkpoint"):
        _fail("Free Roam save omitted persistent property state")
        return
    # An incoming parked footprint would obstruct the already-live saved
    # event. Its standalone parked preparation succeeds physically, but
    # the Main prospective event-site guard must reject the full generation.
    var conflicting: Dictionary = property_selected["data"].duplicate(true)
    conflicting.erase("version")
    conflicting.erase("checksum")
    var vehicles: Array = conflicting["parked_vehicles_checkpoint"]["vehicles"]
    var bike_index: int = -1
    for i in range(vehicles.size()):
        if vehicles[i]["kind"] == "bike":
            bike_index = i
            break
    if bike_index < 0:
        _fail("property checkpoint has no real parked bike")
        return
    var blocked_probe: bool = false
    var old_bike_y: float = float(vehicles[bike_index]["position"][1])
    var source: Vector3 = site["source"]
    for offset in [Vector3.ZERO, Vector3(0.6, 0, 0), Vector3(-0.6, 0, 0), Vector3(0, 0, 0.6), Vector3(0, 0, -0.6)]:
        for yaw in [0.0, PI * 0.5]:
            var at: Vector3 = source + offset
            vehicles[bike_index]["position"] = [at.x, old_bike_y, at.z]
            vehicles[bike_index]["yaw"] = yaw
            var prospective: Dictionary = CivicParkedVehicleCheckpoint.prepare(conflicting["parked_vehicles_checkpoint"], main._checkpoint_vehicles(), main.player)
            if bool(prospective.get("ok", false)) and CivicParkedVehicleCheckpoint.intersects_target_probe(prospective, source + Vector3(0, 1.05, 0), Vector3(1.35, 1.35, 1.35)):
                blocked_probe = true
                break
        if blocked_probe:
            break
    if not blocked_probe:
        _fail("could not find valid prospective parked footprint overlapping the actual event site")
        return
    var prior_roaming: Dictionary = main.free_roam_world.checkpoint_state()
    var prior_property: Dictionary = CivicParkedVehicleCheckpoint.capture(main._checkpoint_vehicles())
    var prior_civic: Dictionary = main.gameplay_session.snapshot()
    if not Repo.write_save(conflicting, PROPERTY_BLOCKED) or main._load_gameplay_checkpoint(Repo.read_save_detail(PROPERTY_BLOCKED)) or not main.status_label.text.contains("saved Free Roam incident site"):
        _fail("Main accepted prospective parked footprint at live saved event site")
        return
    if main.free_roam_world.checkpoint_state() != prior_roaming or CivicParkedVehicleCheckpoint.capture(main._checkpoint_vehicles()) != prior_property or main.gameplay_session.snapshot() != prior_civic or not main._checkpoint_save_blocked:
        _fail("prospective Free Roam property rejection partially committed")
        return
    if not main._load_gameplay_checkpoint(property_selected):
        _fail("valid complete Free Roam+property checkpoint did not reload: " + main.status_label.text)
        return
    if main.free_roam_world.active_event != property_selected["data"]["free_roam_checkpoint"]["active_event"]:
        _fail("property checkpoint reload changed the live Free Roam event")
        return
    main.queue_free()
    await process_frame
    _clean()
    print("CIVIC_CHAOS_P0_FREE_ROAM_TRANSACTION_PASS")
    quit(0)

func _fail(reason: String) -> void:
    _clean()
    push_error(reason)
    quit(1)
