extends SceneTree

const Finale = preload("res://scripts/ui/district_finale.gd")
const Campaign = preload("res://scripts/civic/district_campaign.gd")
const Fixture = preload("res://tests/support/campaign_fixture.gd")
var checks: int = 0
var failures: int = 0

func _initialize() -> void:
    call_deferred("_run")

func check(ok: bool, label: String) -> void:
    checks += 1
    if not ok:
        failures += 1
        push_error(label)

func _settle() -> void:
    await process_frame
    await process_frame
    await process_frame

func _click(view: SubViewport, button: Button) -> void:
    var where: Vector2 = button.get_global_rect().get_center()
    var motion := InputEventMouseMotion.new()
    motion.position = where
    motion.global_position = where
    view.push_input(motion, true)
    var down := InputEventMouseButton.new()
    down.position = where
    down.global_position = where
    down.button_index = MOUSE_BUTTON_LEFT
    down.pressed = true
    view.push_input(down, true)
    var up := down.duplicate() as InputEventMouseButton
    up.pressed = false
    view.push_input(up, true)
    await _settle()

func _key(view: SubViewport, key: Key) -> void:
    var down := InputEventKey.new()
    down.keycode = key
    down.pressed = true
    view.push_input(down, true)
    var up := down.duplicate() as InputEventKey
    up.pressed = false
    view.push_input(up, true)
    await _settle()

func _enclosed(outer: Rect2, inner: Rect2) -> bool:
    return outer.grow(0.5).encloses(inner)

func _run() -> void:
    var data: Dictionary = Fixture.completed()
    var report: Dictionary = Campaign.scorecard(data["civic"],data["wrong_way"],data["parking"],data["cleanup"])
    for screen in [Vector2i(320,240),Vector2i(360,640),Vector2i(640,360),Vector2i(1280,720)]:
        var view := SubViewport.new()
        view.size = screen
        root.add_child(view)
        var finale := Finale.new() as CivicDistrictFinale
        view.add_child(finale)
        var counts := {"review":0,"continue":0,"replay":0}
        finale.review_selected.connect(func():
            counts["review"] += 1
            finale.present(report)
        )
        finale.continue_selected.connect(func(): counts["continue"] += 1)
        finale.replay_selected.connect(func(): counts["replay"] += 1)
        finale.set_unlocked(true)
        await _settle()
        var bounds: Rect2 = view.get_visible_rect()
        var name: String = str(screen)
        check(_enclosed(bounds,finale.review_button.get_global_rect()), name+" Review in viewport")
        check(finale.review_button.size.y >= 48, name+" Review touch target")
        await _click(view, finale.review_button)
        check(counts["review"] == 1 and finale.is_open(), name+" actual pointer opens report")
        var scroll := finale.score_scroll
        var area: Rect2 = scroll.get_global_rect()
        var cont: Rect2 = finale.continue_button.get_global_rect()
        var replay: Rect2 = finale.replay_button.get_global_rect()
        check(_enclosed(bounds,area) and area.size.y >= 56,name+" vertical evidence viewport")
        check(_enclosed(bounds,cont) and _enclosed(bounds,replay),name+" both fixed actions fit")
        check(not cont.intersects(area) and not replay.intersects(area),name+" actions outside evidence scroll")
        check(cont.size.y >= 48 and replay.size.y >= 48,name+" minimum action targets")
        check(not scroll.get_h_scroll_bar().visible and scroll.horizontal_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED,name+" no clipped horizontal action")
        check(scroll.follow_focus and view.gui_get_focus_owner() == scroll and scroll.scroll_vertical == 0,name+" opening retains safe reading focus at top")
        await _key(view,KEY_ENTER)
        check(counts["continue"] == 0 and counts["replay"] == 0,name+" immediate keyboard confirm cannot navigate")
        await _key(view,KEY_TAB)
        check(view.gui_get_focus_owner() == finale.practice_jump_button and finale.practice_jump_button.size.y >= 48,name+" first Tab reaches practice view")
        check(scroll.get_global_rect().intersects(finale.practice_jump_button.get_global_rect()),name+" focus follows visible practice link")
        await _key(view,KEY_ENTER)
        check(view.gui_get_focus_owner() == scroll and scroll.scroll_vertical > 0,name+" keyboard practice jump retains reading focus")
        check(scroll.get_global_rect().intersects(finale.passport_details.get_global_rect()),name+" actual practice record visible")
        check(counts["continue"] == 0 and counts["replay"] == 0,name+" practice jump has no navigation side effect")
        check(_enclosed(bounds,finale.continue_button.get_global_rect()) and _enclosed(bounds,finale.replay_button.get_global_rect()),name+" actions still fixed at deep scroll")
        await _click(view,finale.continue_button)
        check(counts["continue"] == 1 and counts["replay"] == 0,name+" actual pointer calls Continue once")
        # Reopening (same or different report) always resets position and safe focus.
        finale.dismiss()
        await _click(view,finale.review_button)
        check(counts["review"] == 2 and scroll.scroll_vertical == 0 and view.gui_get_focus_owner() == scroll,name+" fresh review resets to start")
        await _key(view,KEY_TAB)
        await _key(view,KEY_TAB)
        check(view.gui_get_focus_owner() == finale.continue_button,name+" second Tab reaches Continue")
        await _key(view,KEY_TAB)
        check(view.gui_get_focus_owner() == finale.replay_button,name+" third Tab reaches Replay")
        await _key(view,KEY_ENTER)
        check(finale.replay_confirmation.visible and counts["replay"] == 0,name+" actual keyboard Replay requires confirmation")
        finale.replay_confirmation.hide()
        finale.dismiss()
        var old_report: Dictionary = report.duplicate(true)
        old_report.erase("skill_passport")
        check(finale.present(old_report),name+" older scorecard still opens")
        await _settle()
        check(not finale.practice_jump_button.visible and not finale.passport_details.visible,name+" legacy report hides unavailable practice")
        await _key(view,KEY_TAB)
        check(view.gui_get_focus_owner() == finale.continue_button,name+" legacy focus order skips hidden practice")
        view.queue_free()
        await _settle()
    print("EDU P07 Finale accessibility: %d checks, %d failures" % [checks,failures])
    if failures == 0:
        print("CIVIC_CHAOS_EDU_P07_FINALE_ACCESSIBILITY_PASS")
    quit(1 if failures else 0)
