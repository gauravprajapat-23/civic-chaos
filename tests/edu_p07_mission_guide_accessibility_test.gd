extends SceneTree
const Guide = preload("res://scripts/ui/civic_mission_guide.gd")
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

func _key(view: SubViewport, key: Key) -> void:
    var down := InputEventKey.new()
    down.keycode = key
    down.pressed = true
    view.push_input(down,true)
    var up := down.duplicate() as InputEventKey
    up.pressed = false
    view.push_input(up,true)
    await _settle()

func _click(view: SubViewport, button: Button) -> void:
    var at: Vector2 = button.get_global_rect().get_center()
    var motion := InputEventMouseMotion.new()
    motion.position = at
    motion.global_position = at
    view.push_input(motion,true)
    var down := InputEventMouseButton.new()
    down.position = at
    down.global_position = at
    down.button_index = MOUSE_BUTTON_LEFT
    down.pressed = true
    view.push_input(down,true)
    var up := down.duplicate() as InputEventMouseButton
    up.pressed = false
    view.push_input(up,true)
    await _settle()

func _inside(outer: Rect2, inner: Rect2) -> bool:
    return outer.grow(0.5).encloses(inner)

func _run() -> void:
    var long_objective := "Inspect the condition of both sample items, choose the correct marked bin, and return safely to the starting point. Keep the route clear."
    for screen in [Vector2i(240,240),Vector2i(320,240),Vector2i(360,640),Vector2i(640,360),Vector2i(1280,720)]:
        var view := SubViewport.new()
        view.size=screen
        root.add_child(view)
        var other := Button.new()
        other.text="Other control"
        other.position=Vector2(8,screen.y-48)
        other.size=Vector2(150,48)
        view.add_child(other)
        var guide := Guide.new() as CivicMissionGuide
        view.add_child(guide)
        var actions: Array[String] = []
        guide.recovery_action_requested.connect(func(action: String): actions.append(action))
        await _settle()
        other.grab_focus()
        guide.update_guide({"title":"Material and condition comparison","objective":long_objective,"dialogue":"Use the marked bins","has_target":false,"recovery_available":false},Vector3.ZERO,Vector3.FORWARD)
        await _settle()
        var name: String = str(screen)
        var scroll := guide.guide_scroll
        check(view.gui_get_focus_owner()==other,name+" ordinary guide never steals gameplay focus")
        check(not guide.reload_button.visible and not guide.restart_button.visible and not guide.retry_stage_button.visible,name+" healthy mission no recovery")
        guide.request_reload()
        check(actions.is_empty(),name+" hidden recovery cannot dispatch")
        check(guide.objective_label.text.contains("Keep the route clear.") and guide.objective_label.max_lines_visible==-1,name+" full actual instruction retained")
        check(guide.objective_label.get_line_count()>=2 and guide.objective_label.get_visible_line_count()==guide.objective_label.get_line_count(),name+" all wrapped objective lines available")
        check(guide.guide_stack.get_child(0)==(guide.objective_label if Guide.panel_bounds(Vector2(screen)).size.y<100.0 else guide.mission_label),name+" short view prioritizes actionable objective")
        check(_inside(view.get_visible_rect(),guide.guide_frame.get_global_rect()),name+" healthy guide bounded")
        var recovery := {"title":"Shared path recovery","objective":long_objective,"has_target":false,"recovery_available":true,"recovery_reason":"Checkpoint rejected. Reload a valid save or restart only after confirmation.","retry_stage_available":true}
        guide.update_guide(recovery,Vector3.ZERO,Vector3.FORWARD)
        await _settle()
        check(view.gui_get_focus_owner()==other,name+" recovery appearing never steals focus")
        check(_inside(view.get_visible_rect(),guide.guide_frame.get_global_rect()),name+" recovery guide bounded")
        check(scroll.horizontal_scroll_mode==ScrollContainer.SCROLL_MODE_DISABLED and not scroll.get_h_scroll_bar().visible and scroll.follow_focus,name+" vertical-only focus-following scroll")
        check(guide.recovery_actions.vertical==(Guide.panel_bounds(Vector2(screen)).size.x<320.0),name+" responsive stack/horizontal recovery")
        # Scroll to bottom of the full objective; trailing words can actually
        # be viewed even when the label is taller than the compact viewport.
        scroll.scroll_vertical=maxi(0,ceili(guide.objective_label.position.y+guide.objective_label.size.y-scroll.size.y))
        await _settle()
        var objective_bottom: float = guide.objective_label.get_global_rect().end.y
        check(objective_bottom<=scroll.get_global_rect().end.y+2.0,name+" final objective line scrollable")
        var remembered: int = scroll.scroll_vertical
        guide.update_guide(recovery,Vector3.ZERO,Vector3.FORWARD)
        await _settle()
        check(scroll.scroll_vertical==remembered and view.gui_get_focus_owner()==other,name+" routine update preserves reading position/focus")
        guide.retry_stage_button.grab_focus()
        await _settle()
        check(_inside(scroll.get_global_rect(),guide.retry_stage_button.get_global_rect()) and guide.retry_stage_button.size.y>=48,name+" retry focused and visible")
        await _click(view,guide.retry_stage_button)
        check(actions==["retry_stage"],name+" actual retry pointer dispatch once")
        await _key(view,KEY_TAB)
        check(view.gui_get_focus_owner()==guide.reload_button and _inside(scroll.get_global_rect(),guide.reload_button.get_global_rect()) and guide.reload_button.size.y>=48,name+" actual Tab follows reload into view")
        await _click(view,guide.reload_button)
        check(actions==["retry_stage","reload_checkpoint"],name+" actual reload pointer dispatch once")
        await _key(view,KEY_TAB)
        check(view.gui_get_focus_owner()==guide.restart_button and _inside(scroll.get_global_rect(),guide.restart_button.get_global_rect()) and guide.restart_button.size.y>=48,name+" actual Tab follows restart into view")
        await _key(view,KEY_ENTER)
        check(guide.confirmation.visible and actions==["retry_stage","reload_checkpoint"],name+" keyboard restart needs explicit confirmation")
        guide.confirmation.hide()
        guide.update_guide({"title":"Healthy","objective":"Continue","has_target":false},Vector3.ZERO,Vector3.FORWARD)
        await _settle()
        check(not guide.restart_button.visible and not guide.reload_button.visible and not guide.retry_stage_button.visible,name+" revoked actions hidden")
        guide.request_reload()
        check(actions==["retry_stage","reload_checkpoint"],name+" revoked controls do not dispatch")
        check(not guide.dialogue_label.visible,name+" no duplicate HUD chatter")
        view.queue_free()
        await _settle()
    print("EDU P07 mission guide accessibility: %d checks, %d failures" % [checks,failures])
    if failures==0:
        print("CIVIC_CHAOS_EDU_P07_MISSION_GUIDE_ACCESSIBILITY_PASS")
    quit(1 if failures else 0)
