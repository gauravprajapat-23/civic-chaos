extends SceneTree
## Actual R10 Main save/load, indoor floor and physical parked identity.
## All documents use intentionally named synthetic test generations.
const MainScene = preload("res://scenes/core/main.tscn")
const MenuScene = preload("res://scenes/core/menu.tscn")
const House = preload("res://scripts/world/world_007_pilot_house.gd")
const Repo = preload("res://scripts/core/save_repository.gd")
const PATH := "user://p1_property_checkpoint_test.json"
const LEGACY := "user://p1_property_checkpoint_legacy_test.json"
const BAD := "user://p1_property_checkpoint_bad_test.json"

func _initialize() -> void:
    call_deferred("_run")

func _clean() -> void:
    for path in [PATH, LEGACY, BAD]:
        for suffix in ["", ".bak", ".tmp", ".bak.tmp"]:
            if FileAccess.file_exists(path + suffix):
                DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))

func _frames(n: int) -> void:
    for i in range(n):
        await physics_frame

func _setup_main(main: Node3D) -> void:
    main.checkpoint_path = PATH
    main.set_process(false)
    main.gameplay_session.set_physics_process(false)
    main.get_node("FourWayJunction").get("simulation").set_physics_process(false)
    main.get_node("DistrictPedestrians").set_physics_process(false)

func _payload(selected: Dictionary) -> Dictionary:
    var value: Dictionary = selected["data"].duplicate(true)
    value.erase("version")
    value.erase("checksum")
    return value

func _parked(main: Node3D) -> Dictionary:
    return CivicParkedVehicleCheckpoint.capture(main._checkpoint_vehicles())

func _same_parked(actual: Dictionary, expected: Dictionary) -> bool:
    if actual.is_empty() or expected.is_empty() or actual["vehicles"].size() != expected["vehicles"].size():
        return false
    for i in range(actual["vehicles"].size()):
        var a: Dictionary = actual["vehicles"][i]
        var b: Dictionary = expected["vehicles"][i]
        if a["id"] != b["id"] or a["kind"] != b["kind"]:
            return false
        for axis in range(3):
            if absf(float(a["position"][axis]) - float(b["position"][axis])) > 0.04:
                return false
        if absf(angle_difference(float(a["yaw"]), float(b["yaw"]))) > 0.01:
            return false
    return true

func _door_state(main: Node3D) -> Dictionary:
    return CivicDoorCheckpoint.capture(main)

func _set_gate(main: Node3D, gate: AnimatableBody3D, opened: bool) -> bool:
    if not gate.call("prepare_checkpoint_restore", opened, main):
        return false
    gate.call("apply_checkpoint_restore", opened)
    await _frames(3)
    return bool(gate.call("checkpoint_open")) == opened

func _drive_car(main: Node3D, car: CivicDriveableCityCar) -> bool:
    var driver: CivicPlayerController = main.player
    driver.set_physics_process(true)
    driver.global_position = car.to_global(Vector3(1.75, 0.15, 0.15))
    driver.velocity = Vector3.ZERO
    await _frames(24)
    driver.try_interact()
    if driver.city_car != car:
        return false
    var initial: Vector3 = car.global_position
    Input.action_press("move_forward")
    await _frames(42)
    Input.action_release("move_forward")
    Input.action_press("jump")
    await _frames(35)
    Input.action_release("jump")
    driver.try_interact()
    await _frames(40)
    return driver.city_car == null and not car.has_driver() and car.global_position.distance_to(initial) > 0.8

func _ride_bike(main: Node3D, bike: CivicRideableBike) -> bool:
    var driver: CivicPlayerController = main.player
    driver.global_position = bike.to_global(Vector3(-1.25, 0.18, 0.10))
    driver.velocity = Vector3.ZERO
    await _frames(25)
    driver.try_interact()
    if driver.ridden_bike != bike:
        return false
    var initial: Vector3 = bike.global_position
    Input.action_press("move_forward")
    await _frames(41)
    Input.action_release("move_forward")
    Input.action_press("jump")
    await _frames(29)
    Input.action_release("jump")
    driver.try_interact()
    await _frames(44)
    return driver.ridden_bike == null and bike.rider == null and bike.global_position.distance_to(initial) > 0.8

func _run() -> void:
    _clean()
    var main: Node3D = MainScene.instantiate() as Node3D
    root.add_child(main)
    _setup_main(main)
    await _frames(5)
    var home: Node3D = main.get_node("Neighborhood/Building_-1_1")
    var gate: AnimatableBody3D = home.get_node("FrontGate")
    var car: CivicDriveableCityCar = main.get_node("PilotPracticeCar")
    var bike: CivicRideableBike = main.get_node("PilotPracticeBike")
    var initial_parked: Dictionary = _parked(main)
    var initial_doors: Dictionary = _door_state(main)
    if initial_parked.is_empty() or initial_parked["vehicles"].size() != 5 or initial_doors.get("schema_version", 0) != 2 or initial_doors.get("doors", []).size() != 2 or initial_doors["doors"][0] != {"venue_id":"pilot_house","door_id":"front_gate","opened":true} or initial_doors["doors"][1] != {"venue_id":"southeast_corner_grocer","door_id":"entrance","opened":true} or not gate.call("checkpoint_open"):
        _fail("actual authored Main registry did not expose five parked identities and both known open V2 doors")
        return
    if not await _drive_car(main, car) or not await _ride_bike(main, bike):
        _fail("actual drive/ride and safe parking could not produce moved vehicle poses")
        return
    var upstairs: Vector3 = home.to_global(Vector3(-1.60, House.UPPER + 0.12, 2.78))
    if not main.player.restore_now_safe(upstairs, 0.65):
        _fail("actual upper floor could not support saved player")
        return
    await _frames(36)
    if not await _set_gate(main, gate, false):
        _fail("actual clear pilot gate could not close")
        return
    if not main._save_gameplay_checkpoint():
        _fail("actual property checkpoint refused valid upstairs/closed/parked state: " + main.status_label.text)
        return
    var selected: Dictionary = Repo.read_save_detail(PATH)
    var data: Dictionary = selected["data"]
    var saved_parked: Dictionary = data.get("parked_vehicles_checkpoint", {})
    if saved_parked.is_empty() or not CivicParkedVehicleCheckpoint.validate_record(saved_parked, main._checkpoint_vehicles()) or not CivicDoorCheckpoint.validate_record(data.get("door_checkpoint"), main) or bool(data["door_checkpoint"]["doors"][0]["opened"]):
        _fail("saved property records missing or malformed")
        return
    if _same_parked(initial_parked, saved_parked):
        _fail("actual moved parked vehicles were not reflected in save")
        return
    # A direct save can otherwise serialize a position that its own cold
    # property preflight rejects. Stage an obstructed avatar against the
    # actual parked car, preserving the previously verified generation.
    var primary_before: String = str(Repo.read_save(PATH)["checksum"])
    var backup_before: Dictionary = Repo.read_backup_detail(PATH)
    var safe_avatar: Transform3D = main.player.global_transform
    main.player.set_physics_process(false)
    main.player.global_position = car.global_position + Vector3.UP * 0.07
    main.player.force_update_transform()
    var unsafe_payload: Dictionary = _payload(selected)
    unsafe_payload["player"] = {"x": main.player.global_position.x,"y": main.player.global_position.y,"z": main.player.global_position.z,"yaw": main.player.rotation.y}
    if bool(main._prepare_property_checkpoint(unsafe_payload).get("ok", false)):
        _fail("obstructed Save fixture did not establish a rejected property pose")
        return
    if main._save_gameplay_checkpoint() or str(Repo.read_save(PATH)["checksum"]) != primary_before or Repo.read_backup_detail(PATH) != backup_before or main._checkpoint_save_blocked or not main.status_label.text.contains("Previous checkpoint retained"):
        _fail("unsafe Save changed verified disk generation or disabled ordinary clear-space retry")
        return
    main.player.global_transform = safe_avatar
    main.player.force_update_transform()
    await _frames(3)
    if not main._save_gameplay_checkpoint():
        _fail("clear-space Save retry rejected: " + main.status_label.text)
        return
    selected = Repo.read_save_detail(PATH)
    # Move to a safe outdoor pose and restore the *old* parking layout using
    # the physical pure plan; the saved closed/upper/moved generation stays.
    main.player.set_physics_process(false)
    if not main.player.restore_now_safe(Vector3(5.7, 0.25, -8.0), 0.0) or not await _set_gate(main, gate, true):
        _fail("could not establish changed live property state")
        return
    var old_plan: Dictionary = CivicParkedVehicleCheckpoint.prepare(initial_parked, main._checkpoint_vehicles(), main.player)
    if not bool(old_plan.get("ok", false)):
        _fail("could not stage original parking layout for replay: " + str(old_plan.get("reason", "")))
        return
    CivicParkedVehicleCheckpoint.apply_prepared(old_plan)
    await _frames(3)
    if not main._load_gameplay_checkpoint(selected):
        _fail("valid property replay rejected: " + main.status_label.text)
        return
    await _frames(4)
    if gate.call("checkpoint_open") or not _same_parked(_parked(main), saved_parked) or main.player.global_position.distance_to(upstairs) > 0.22 or main.player.city_car != null or main.player.ridden_bike != null:
        _fail("property replay lost upper floor, gate or parked vehicle identity")
        return
    # Legacy save without the optional new records must preserve the current
    # live gate/parked state, not invent authored/default records.
    var legacy_payload: Dictionary = _payload(selected)
    legacy_payload.erase("door_checkpoint")
    legacy_payload.erase("parked_vehicles_checkpoint")
    legacy_payload["player"] = {"x": 5.7, "y": 0.25, "z": -8.0, "yaw": 0.15}
    if not Repo.write_save(legacy_payload, LEGACY) or not main._load_gameplay_checkpoint(Repo.read_save_detail(LEGACY)) or gate.call("checkpoint_open") or not _same_parked(_parked(main), saved_parked):
        _fail("legacy missing records did not retain current door/parking state")
        return
    # Early registry corruption fails before any world mutation.
    var corrupt: Dictionary = _payload(selected)
    corrupt["door_checkpoint"]["doors"][0]["venue_id"] = "unknown_venue"
    var civic_before: Dictionary = main.gameplay_session.snapshot()
    var player_before: Vector3 = main.player.global_position
    var doors_before: Dictionary = _door_state(main)
    var parked_before: Dictionary = _parked(main)
    if not Repo.write_save(corrupt, BAD) or main._load_gameplay_checkpoint(Repo.read_save_detail(BAD)):
        _fail("unknown stable door ID was accepted")
        return
    if main.gameplay_session.snapshot() != civic_before or _door_state(main) != doors_before or not _same_parked(_parked(main), parked_before) or main.player.global_position != player_before:
        _fail("invalid registry partially mutated current scene")
        return
    corrupt = _payload(selected)
    corrupt["parked_vehicles_checkpoint"]["vehicles"][1]["id"] = corrupt["parked_vehicles_checkpoint"]["vehicles"][0]["id"]
    if not Repo.write_save(corrupt, BAD) or main._load_gameplay_checkpoint(Repo.read_save_detail(BAD)):
        _fail("duplicate/unknown stable parked identity was accepted")
        return
    if main.gameplay_session.snapshot() != civic_before or _door_state(main) != doors_before or not _same_parked(_parked(main), parked_before) or main.player.global_position != player_before:
        _fail("invalid parked registry partially mutated current scene")
        return
    # Shape-valid but overlapping target parked vehicles must reject the
    # whole transaction before gate/player/vehicle poses are applied.
    var overlap: Dictionary = _payload(selected)
    overlap["parked_vehicles_checkpoint"]["vehicles"][1]["position"] = overlap["parked_vehicles_checkpoint"]["vehicles"][0]["position"].duplicate(true)
    overlap["parked_vehicles_checkpoint"]["vehicles"][1]["yaw"] = overlap["parked_vehicles_checkpoint"]["vehicles"][0]["yaw"]
    if not Repo.write_save(overlap, BAD) or main._load_gameplay_checkpoint(Repo.read_save_detail(BAD)):
        _fail("overlapping prospective parked bodies were accepted")
        return
    if main.gameplay_session.snapshot() != civic_before or _door_state(main) != doors_before or not _same_parked(_parked(main), parked_before) or main.player.global_position != player_before or not main._checkpoint_save_blocked:
        _fail("failed prospective property plan did not preserve old scene/latch")
        return
    var primary_checksum: String = str(Repo.read_save(PATH)["checksum"])
    if main._save_gameplay_checkpoint() or str(Repo.read_save(PATH)["checksum"]) != primary_checksum:
        _fail("failed R10 transaction overwrote a verified checkpoint")
        return
    # A clear current open leaf does not authorize a saved close through
    # the prospective player. Verify Main rejects the target sweep without
    # applying any of its prepared vehicle/door/player poses.
    if not await _set_gate(main, gate, true):
        _fail("could not establish open-gate prospective fixture")
        return
    var sweep_at: Vector3 = home.to_global(Vector3(0, House.GROUND + 0.12, -4.65))
    var sweep_plan: Dictionary = main.player.prepare_checkpoint_placement(sweep_at, 0.0)
    if not bool(sweep_plan.get("ok", false)) or gate.call("prepare_checkpoint_restore", false, main, {main.player.get_instance_id(): sweep_plan["transform"]}):
        _fail("prospective door-sweep fixture was not independently verified")
        return
    var blocked_gate: Dictionary = _payload(selected)
    blocked_gate["player"] = {"x": sweep_at.x, "y": sweep_at.y, "z": sweep_at.z, "yaw": 0.0}
    var open_before: Dictionary = _door_state(main)
    if not Repo.write_save(blocked_gate, BAD) or main._load_gameplay_checkpoint(Repo.read_save_detail(BAD)):
        _fail("Main accepted a saved closing gate through the prospective player")
        return
    if _door_state(main) != open_before or not _same_parked(_parked(main), parked_before) or main.player.global_position != player_before or main.gameplay_session.snapshot() != civic_before:
        _fail("prospective gate failure partially mutated the earlier scene")
        return
    # From a fresh Main scene through the actual menu Continue once more.
    main.queue_free()
    await process_frame
    var menu: Control = MenuScene.instantiate() as Control
    menu.checkpoint_path = PATH
    root.add_child(menu)
    current_scene = menu
    if not menu.continue_button.visible:
        _fail("valid saved property generation unavailable to Continue")
        return
    menu.continue_button.pressed.emit()
    for i in range(12):
        await process_frame
        if is_instance_valid(current_scene) and current_scene.name == "Main":
            break
    if not is_instance_valid(current_scene) or current_scene.name != "Main":
        _fail("fresh Main scene did not open from Continue")
        return
    var resumed: Node3D = current_scene as Node3D
    resumed.checkpoint_path = PATH
    await _frames(35)
    var restored_gate: AnimatableBody3D = resumed.get_node("Neighborhood/Building_-1_1/FrontGate")
    if resumed._checkpoint_save_blocked or restored_gate.call("checkpoint_open") or not _same_parked(_parked(resumed), saved_parked) or resumed.player.global_position.distance_to(upstairs) > 0.25 or resumed.player.city_car != null or resumed.player.ridden_bike != null:
        _fail("cold Continue failed property continuity: " + resumed.status_label.text)
        return
    if not is_equal_approx(resumed.player.spring_arm.spring_length, 1.95):
        _fail("cold upstairs Continue did not recover indoor camera")
        return
    resumed.queue_free()
    await process_frame
    _clean()
    print("CIVIC_CHAOS_P1_PROPERTY_CHECKPOINT_PASS")
    quit(0)

func _fail(reason: String) -> void:
    for action in ["move_forward", "move_back", "jump"]:
        if InputMap.has_action(action):
            Input.action_release(action)
    _clean()
    push_error(reason)
    quit(1)
