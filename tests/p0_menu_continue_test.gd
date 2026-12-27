extends SceneTree
## Actual Menu -> Main Continue transition, using a named synthetic save and
## proving the selected generation is not reread during scene startup.
const MenuScene = preload("res://scenes/core/menu.tscn")
const Repo = preload("res://scripts/core/save_repository.gd")
const PATH: String = "user://p0_menu_continue_test.json"

func _initialize() -> void:
    call_deferred("_run")

func _clean() -> void:
    for suffix in ["", ".bak", ".tmp", ".bak.tmp"]:
        if FileAccess.file_exists(PATH + suffix):
            DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH + suffix))

func _run() -> void:
    _clean()
    var saved: Dictionary = {"player": {"x": 5.7, "y": 0.25, "z": -8.0, "yaw": 0.65}}
    if not Repo.write_save(saved, PATH):
        _fail("could not create isolated Continue fixture")
        return
    var menu: Control = MenuScene.instantiate() as Control
    menu.checkpoint_path = PATH
    root.add_child(menu)
    current_scene = menu
    if not menu.continue_button.visible or menu.continue_button.disabled:
        _fail("verified checkpoint did not enable actual Continue")
        return
    menu.continue_button.pressed.emit()
    # Simulate a different generation becoming available before Main's
    # queued physics restore. It must use the originally selected document.
    if not Repo.write_save({"player": {"x": 99999.0, "y": 0.25, "z": -8.0, "yaw": -0.3}}, PATH):
        _fail("could not stage later independent fixture generation")
        return
    for i in range(12):
        await process_frame
        if is_instance_valid(current_scene) and current_scene.name == "Main":
            break
    if not is_instance_valid(current_scene) or current_scene.name != "Main":
        _fail("Continue did not enter actual Main scene")
        return
    var main: Node3D = current_scene as Node3D
    # The application reads only the menu-selected snapshot; this explicit
    # test path ensures any later test action remains isolated too.
    main.checkpoint_path = PATH
    for i in range(5):
        await physics_frame
    if has_meta(&"civic_continue_checkpoint") or main._checkpoint_load_queue.has_pending() or main._checkpoint_save_blocked or absf(main.player.rotation.y - 0.65) > 0.01 or absf(main.player.global_position.x - 5.7) > 0.25:
        _fail("Continue did not apply the exact original safe snapshot on a physics tick")
        return
    if float(Repo.read_save(PATH)["player"]["x"]) != 99999.0:
        _fail("Continue overwrote the later selected disk fixture")
        return
    main.queue_free()
    await process_frame
    _clean()
    print("CIVIC_CHAOS_P0_MENU_CONTINUE_PASS")
    quit(0)

func _fail(reason: String) -> void:
    _clean()
    push_error(reason)
    quit(1)
