class_name CivicMissionGuide
extends CanvasLayer
## GAME-015: non-authoritative navigation, dialogue and deliberate recovery UI.
## Every position and progress statement comes from existing mission actors.
signal recovery_action_requested(action: String)

var mission_label: Label
var objective_label: Label
var waypoint_label: Label
var dialogue_label: Label
var help_label: Label
var reload_button: Button
var restart_button: Button
var retry_stage_button: Button
var confirmation: ConfirmationDialog
var _state: Dictionary = {}
var guide_frame: MarginContainer
var guide_scroll: ScrollContainer
var guide_stack: VBoxContainer
var recovery_actions: BoxContainer

## QA-01: fit the mission guide inside small phone viewports.
## On narrow displays use a compact upper-right strip above the touch controls.
static func panel_bounds(viewport: Vector2) -> Rect2:
    if not viewport.is_finite() or viewport.x < 240.0 or viewport.y < 240.0:
        return Rect2()
    var margin: float = 8.0 if viewport.x < 700.0 else 14.0
    var width: float = minf(356.0, maxf(0.0, viewport.x - margin * 2.0))
    var top: float = 8.0
    var height: float = minf(138.0, maxf(0.0, viewport.y * 0.33))
    return Rect2(Vector2(viewport.x - margin - width, top),
        Vector2(width, height))

func _fit() -> void:
    if guide_frame == null:
        return
    var bounds: Rect2 = panel_bounds(get_viewport().get_visible_rect().size)
    if bounds.size == Vector2.ZERO:
        guide_frame.visible = false
        return
    guide_frame.visible = true
    guide_frame.offset_left = bounds.position.x - get_viewport().get_visible_rect().size.x
    guide_frame.offset_right = bounds.end.x - get_viewport().get_visible_rect().size.x
    guide_frame.offset_top = bounds.position.y
    guide_frame.offset_bottom = bounds.end.y
    if recovery_actions != null:
        recovery_actions.vertical = bounds.size.x < 320.0
    if guide_stack != null and objective_label != null and mission_label != null:
        # Very short screens prioritize the next action; the full mission
        # title remains reachable by the same vertical scroll.
        var first: Label = objective_label if bounds.size.y < 100.0 else mission_label
        if first.get_index() != 0:
            guide_stack.move_child(first, 0)


func _ready() -> void:
    layer = 12 # Under the incident card, above the world/HUD.
    guide_frame = MarginContainer.new()
    guide_frame.name = "GuideFrame"
    guide_frame.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
    guide_frame.mouse_filter = Control.MOUSE_FILTER_PASS
    add_child(guide_frame)
    get_viewport().size_changed.connect(_fit)
    _fit()
    var panel := PanelContainer.new()
    panel.name = "GuidePanel"
    panel.mouse_filter = Control.MOUSE_FILTER_PASS
    guide_frame.add_child(panel)
    guide_scroll = ScrollContainer.new()
    guide_scroll.name = "MissionGuideScroll"
    guide_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    guide_scroll.follow_focus = true
    guide_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    panel.add_child(guide_scroll)
    guide_stack = VBoxContainer.new()
    guide_stack.name = "GuideContent"
    guide_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    guide_stack.add_theme_constant_override("separation", 6)
    guide_scroll.add_child(guide_stack)
    mission_label = _line(guide_stack, "MissionTitle", 18)
    objective_label = _line(guide_stack, "NextObjective", 16)
    waypoint_label = _line(guide_stack, "Waypoint", 15)
    dialogue_label = _line(guide_stack, "Dialogue", 14)
    # Dialogue remains in current_state/label text for mission logic and
    # accessibility, but no longer repeats radio chatter over gameplay.
    dialogue_label.visible = false
    help_label = _line(guide_stack, "RecoveryHint", 14)
    # Never discard the trailing safety instruction. The small strip is
    # bounded by a vertical scroll viewport, not by truncating the labels.
    objective_label.max_lines_visible = -1
    mission_label.max_lines_visible = -1
    waypoint_label.max_lines_visible = -1
    retry_stage_button = Button.new()
    retry_stage_button.name = "RetryStage"
    retry_stage_button.text = "Retry staging"
    retry_stage_button.custom_minimum_size.y = 48.0
    retry_stage_button.pressed.connect(func() -> void: recovery_action_requested.emit("retry_stage"))
    guide_stack.add_child(retry_stage_button)
    recovery_actions = BoxContainer.new()
    recovery_actions.name = "RecoveryActions"
    recovery_actions.add_theme_constant_override("separation", 6)
    guide_stack.add_child(recovery_actions)
    reload_button = _button(recovery_actions, "Reload checkpoint", "ReloadCheckpoint")
    restart_button = _button(recovery_actions, "Restart level", "RestartLevel")
    reload_button.pressed.connect(func() -> void: recovery_action_requested.emit("reload_checkpoint"))
    restart_button.pressed.connect(_confirm_restart)
    confirmation = ConfirmationDialog.new()
    confirmation.title = "Restart Civic Chaos?"
    confirmation.dialog_text = "Restart the whole level? Unsaved mission progress will be lost."
    add_child(confirmation)
    confirmation.confirmed.connect(func() -> void: recovery_action_requested.emit("restart_level"))
    update_guide({"title": "Market Chowk", "objective": "Find the blocked footpath.",
        "has_target": false}, Vector3.ZERO, Vector3.FORWARD)
    _fit()

func _line(parent: VBoxContainer, node_name: String, size: int) -> Label:
    var label := Label.new()
    label.name = node_name
    label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    label.add_theme_font_size_override("font_size", size)
    label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    parent.add_child(label)
    return label

func _button(parent: BoxContainer, title: String, node_name: String) -> Button:
    var button := Button.new()
    button.name = node_name
    button.text = title
    button.custom_minimum_size = Vector2(0, 48)
    button.add_theme_font_size_override("font_size", 14)
    button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    parent.add_child(button)
    return button

static func direction_prompt(origin: Vector3, forward: Vector3, target: Vector3) -> String:
    var delta := Vector2(target.x - origin.x, target.z - origin.z)
    var metres: float = delta.length()
    if metres < 2.0:
        return "HERE - within reach"
    var face := Vector2(forward.x, forward.z)
    if face.length_squared() < 0.0001:
        return "%dm away" % int(round(metres))
    face = face.normalized()
    var direction: Vector2 = delta / metres
    var dot: float = face.dot(direction)
    var side: float = face.x * direction.y - face.y * direction.x
    var turn: String = "AHEAD"
    if dot < -0.60:
        turn = "BEHIND"
    elif dot < 0.60:
        turn = "RIGHT" if side > 0.0 else "LEFT"
    return "%s  %dm" % [turn, int(round(metres))]

func update_guide(state: Dictionary, actor_position: Vector3, forward: Vector3) -> void:
    _state = state.duplicate(true)
    if mission_label == null:
        return
    mission_label.text = "MISSION | %s" % str(state.get("title", "Market Chowk"))
    objective_label.text = "NEXT | %s" % str(state.get("objective", "Explore the district."))
    var location: Variant = state.get("target", null)
    if bool(state.get("has_target", false)) and location is Vector3:
        waypoint_label.text = "WAYPOINT | %s" % direction_prompt(actor_position, forward, location)
    else:
        waypoint_label.text = "WAYPOINT | Follow the current objective"
    var speaker: String = str(state.get("speaker", "Neighborhood Radio"))
    dialogue_label.text = "%s | %s" % [speaker, str(state.get("dialogue", "Look for a civic issue."))]
    var can_recover: bool = bool(state.get("recovery_available", false))
    reload_button.visible = can_recover
    restart_button.visible = can_recover
    help_label.visible = can_recover
    help_label.text = str(state.get("recovery_reason", ""))
    retry_stage_button.visible = can_recover and bool(state.get("retry_stage_available", false))
    retry_stage_button.disabled = not retry_stage_button.visible
    reload_button.disabled = not can_recover
    restart_button.disabled = not can_recover

func request_reload() -> void:
    if reload_button != null and reload_button.visible and not reload_button.disabled:
        recovery_action_requested.emit("reload_checkpoint")

func _confirm_restart() -> void:
    if restart_button != null and restart_button.visible and not restart_button.disabled:
        confirmation.popup_centered()

func current_state() -> Dictionary:
    return _state.duplicate(true)
