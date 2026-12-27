extends SceneTree
## Actual Main pause/map/dispatch and touch checkpoint controls. Every
## persistent operation uses a test-only named generation, never the user save.
const MainScene = preload("res://scenes/core/main.tscn")
const MenuScene = preload("res://scenes/core/menu.tscn")
const Repo = preload("res://scripts/core/save_repository.gd")
const PATH: String = "user://p0_lifecycle_pause_checkpoint_test.json"

func _initialize() -> void:
    call_deferred("_run")

func _clean() -> void:
    for suffix in ["", ".bak", ".tmp", ".bak.tmp"]:
        if FileAccess.file_exists(PATH + suffix):
            DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH + suffix))

func _wait_frames(count: int) -> void:
    for i in range(count):
        await physics_frame

func _world_state(main: Node3D) -> Dictionary:
    return main.get_node("FourWayJunction").call("checkpoint_state", main.get_node("DistrictPedestrians"))

func _f1(main: Node3D) -> void:
    var event := InputEventKey.new()
    event.physical_keycode = KEY_F1
    event.pressed = true
    main._unhandled_key_input(event)

func _run() -> void:
    _clean()
    var main: Node3D = MainScene.instantiate() as Node3D
    main.checkpoint_path = PATH
    root.add_child(main)
    await _wait_frames(12)
    var live_before: Dictionary = _world_state(main)
    await _wait_frames(12)
    if _world_state(main) == live_before:
        _fail("actual world did not advance before pause")
        return
    main._on_city_map_toggle()
    var before: Dictionary = _world_state(main)
    var actor_at: Vector3 = main.player.global_position
    await _wait_frames(24)
    if not paused or not main._map_open or _world_state(main) != before or main.player.global_position != actor_at:
        _fail("Map did not freeze actual clock, cars, walkers and player")
        return
    _f1(main)
    if paused or main._map_open or main.pause_panel.visible:
        _fail("F1 did not close the actual Map owner without stacked pause")
        return
    await _wait_frames(12)
    if _world_state(main) == before:
        _fail("world did not resume after Map close")
        return
    # This fixture enters the real Calls widget with its actual runtime node;
    # it does not award or certify campaign progression.
    main.free_roam_unlocked = true
    main._finale_acknowledged = true
    main._start_free_roam_events()
    if not is_instance_valid(main.free_roam_world):
        _fail("actual Free Roam dispatch runtime unavailable")
        return
    main._on_dispatch_toggle()
    before = _world_state(main)
    var roam_before: Dictionary = main.free_roam_world.checkpoint_state()
    await _wait_frames(24)
    if not paused or not main._dispatch_open or _world_state(main) != before or main.free_roam_world.checkpoint_state() != roam_before:
        _fail("Calls did not freeze physical actors and event clock")
        return
    _f1(main)
    if paused or main._dispatch_open or main.pause_panel.visible:
        _fail("F1 bypassed Calls modal ownership")
        return
    main._retire_staged_actor(main.free_roam_world)
    main.free_roam_world = null
    main._retire_staged_actor(main.exploration_world)
    main.exploration_world = null
    main.free_roam_unlocked = false
    main._finale_acknowledged = false
    main._sync_living_city_npcs()
    main.dispatch_board.set_available(false)
    await _wait_frames(2)
    Input.action_press("move_forward")
    main._on_mobile_pause_requested()
    before = _world_state(main)
    await _wait_frames(18)
    if not paused or not main.pause_panel.visible or Input.is_action_pressed("move_forward") or _world_state(main) != before:
        _fail("touch Pause left held movement or actual world simulation active")
        return
    var save_button: Button = main.pause_panel.get_node("VBoxContainer/CheckpointActions/SaveButton")
    var load_button: Button = main.pause_panel.get_node("VBoxContainer/CheckpointActions/LoadButton")
    var backup_button: Button = main.pause_panel.get_node("VBoxContainer/RecoveryActions/BackupButton")
    if save_button.disabled or not load_button.disabled or not backup_button.disabled:
        _fail("fresh pause actions did not reflect available generations")
        return
    save_button.pressed.emit()
    var safe: Dictionary = Repo.read_save(PATH)
    if safe.is_empty() or load_button.disabled:
        _fail("touch Save did not produce actual valid city checkpoint")
        return
    var rejected: Dictionary = safe.duplicate(true)
    rejected.erase("version")
    rejected.erase("checksum")
    rejected["player"]["x"] = 99999.0
    if not Repo.write_save(rejected, PATH):
        _fail("could not prepare synthetic checksum-valid but physically invalid primary")
        return
    var disk_before: String = Repo.read_save(PATH)["checksum"]
    main._refresh_pause_actions()
    if backup_button.disabled:
        _fail("verified previous backup not available")
        return
    load_button.pressed.emit()
    if main._pause_pending_action != "load" or main._checkpoint_load_queue.has_pending():
        _fail("touch Load did not require confirmation")
        return
    main._pause_confirmation.hide()
    main._pause_confirmation.confirmed.emit()
    if not main._checkpoint_load_queue.has_pending():
        _fail("confirmed load was not queued on the next physics tick")
        return
    await _wait_frames(3)
    if not main._checkpoint_save_blocked or main.player.global_position.distance_to(actor_at) > 1.0:
        _fail("rejected checkpoint moved player or did not block disk overwrite")
        return
    if main._save_gameplay_checkpoint() or Repo.read_save(PATH)["checksum"] != disk_before:
        _fail("rejected primary generation was silently overwritten")
        return
    backup_button.pressed.emit()
    main._pause_confirmation.hide()
    main._pause_confirmation.confirmed.emit()
    await _wait_frames(3)
    if main._checkpoint_save_blocked or Repo.read_save(PATH)["checksum"] != disk_before or not paused:
        _fail("explicit backup restore did not recover safely while preserving primary disk generation")
        return
    var recovered_checksum: String = str(Repo.read_backup_detail(PATH)["data"]["checksum"])
    save_button.pressed.emit()
    if str(Repo.read_save(PATH)["checksum"]) == disk_before or str(Repo.read_backup_detail(PATH)["data"]["checksum"]) != recovered_checksum:
        _fail("first save after semantic backup recovery replaced the known good backup with rejected primary")
        return
    main._on_menu_pressed()
    if main._pause_pending_action != "menu":
        _fail("return to menu did not request confirmation")
        return
    main._pause_confirmation.hide()
    main._pause_confirmation.canceled.emit()
    if not paused or not main.pause_panel.visible:
        _fail("canceling leave lost the current scene")
        return
    main._on_resume_pressed()
    if paused:
        _fail("resume did not release pause ownership")
        return
    var menu: Control = MenuScene.instantiate() as Control
    menu.checkpoint_path = PATH
    root.add_child(menu)
    if not menu.continue_button.visible or menu.continue_button.disabled:
        _fail("menu did not expose Continue for a verified generation")
        return
    menu._on_start_pressed()
    if not menu.start_confirmation.visible:
        _fail("start fresh did not ask before replacing saved progress")
        return
    menu.start_confirmation.hide()
    menu.queue_free()
    main.queue_free()
    await process_frame
    _clean()
    print("CIVIC_CHAOS_P0_LIFECYCLE_PAUSE_CHECKPOINT_PASS")
    quit(0)

func _fail(reason: String) -> void:
    paused = false
    Input.action_release("move_forward")
    _clean()
    push_error(reason)
    quit(1)
