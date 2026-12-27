class_name CivicDistrictFinale
extends CanvasLayer
## GAME-022: accessible, scrollable district results and Free Roam controls.
## Display-only: never changes civic mission progress or city scores.
signal continue_selected
signal replay_selected
signal review_selected

var backdrop: ColorRect
var summary_label: Label
var ranking_label: Label
var mission_label: Label
var reward_label: Label
var passport_summary: Label
var passport_details: Label
var practice_jump_button: Button
var score_scroll: ScrollContainer
var action_footer: BoxContainer
var dimension_labels: Dictionary = {}
var dimension_bars: Dictionary = {}
var continue_button: Button
var review_button: Button
var replay_button: Button
var replay_confirmation: ConfirmationDialog
var _unlocked: bool = false
var _current_report: Dictionary = {}

func _ready() -> void:
    layer = 30
    process_mode = Node.PROCESS_MODE_ALWAYS
    review_button = Button.new()
    review_button.name = "ReviewDistrictResults"
    review_button.text = "DISTRICT RESULTS  |  F2"
    review_button.position = Vector2(14, 344)
    review_button.custom_minimum_size = Vector2(218, 48)
    review_button.add_theme_font_size_override("font_size", 14)
    review_button.visible = false
    review_button.pressed.connect(func() -> void: review_selected.emit())
    add_child(review_button)

    backdrop = ColorRect.new()
    backdrop.name = "FinaleBackdrop"
    backdrop.color = Color(0.025, 0.038, 0.065, 0.91)
    backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
    backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
    add_child(backdrop)
    backdrop.visible = false

    var center := CenterContainer.new()
    center.name = "FinaleCenter"
    center.set_anchors_preset(Control.PRESET_FULL_RECT)
    backdrop.add_child(center)
    var panel := PanelContainer.new()
    panel.name = "DistrictScorecard"
    panel.custom_minimum_size = Vector2(500, 440)
    center.add_child(panel)
    var layout := VBoxContainer.new()
    layout.name = "FinaleLayout"
    layout.add_theme_constant_override("separation", 6)
    panel.add_child(layout)
    score_scroll = ScrollContainer.new()
    score_scroll.name = "ScoreScroll"
    score_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    score_scroll.follow_focus = true
    score_scroll.focus_mode = Control.FOCUS_ALL
    score_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    score_scroll.custom_minimum_size = Vector2(220, 100)
    layout.add_child(score_scroll)
    var stack := VBoxContainer.new()
    stack.name = "ScoreContents"
    stack.add_theme_constant_override("separation", 12)
    stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    score_scroll.add_child(stack)

    _text_line(stack, "CIVIC CHAOS", 28)
    _text_line(stack, "MARKET CHOWK  |  THE CITY THANKS YOU", 17)
    ranking_label = _text_line(stack, "District standing", 22)
    summary_label = _text_line(stack, "Story missions complete", 17)
    passport_summary = _text_line(stack, "", 16)
    passport_summary.name = "SkillPassportSummary"
    passport_summary.hide()
    practice_jump_button = Button.new()
    practice_jump_button.name = "ViewPracticeRecord"
    practice_jump_button.text = "VIEW PRACTICE RECORD"
    practice_jump_button.custom_minimum_size.y = 48
    practice_jump_button.add_theme_font_size_override("font_size", 14)
    practice_jump_button.pressed.connect(_show_practice_record)
    practice_jump_button.hide()
    stack.add_child(practice_jump_button)
    _text_line(stack, "DISTRICT REPORT  •  VERIFIED CITY SCORES", 15)

    for dimension in CivicDistrictCampaign.DIMENSIONS:
        var name: String = str(dimension).capitalize()
        var line := _text_line(stack, name, 15)
        dimension_labels[dimension] = line
        var bar := ProgressBar.new()
        bar.name = name + "Progress"
        bar.min_value = 0.0
        bar.max_value = 1000.0
        bar.show_percentage = false
        bar.custom_minimum_size = Vector2(0, 15)
        stack.add_child(bar)
        dimension_bars[dimension] = bar

    mission_label = _text_line(stack, "CAMPAIGN RECORD", 15)
    reward_label = _text_line(stack, "Mission points", 16)
    _text_line(stack, "The roads are open, the footpath is clear, and the market is clean. The district is yours to explore.", 14)
    passport_details = _text_line(stack, "", 14)
    passport_details.name = "SkillPassportDetails"
    passport_details.hide()
    action_footer = BoxContainer.new()
    action_footer.name = "FinaleActions"
    action_footer.vertical = true
    action_footer.add_theme_constant_override("separation", 6)
    layout.add_child(action_footer)
    continue_button = Button.new()
    continue_button.name = "EnterFreeRoam"
    continue_button.text = "CONTINUE IN FREE ROAM"
    continue_button.custom_minimum_size = Vector2(0, 52)
    continue_button.add_theme_font_size_override("font_size", 14)
    continue_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    continue_button.pressed.connect(func() -> void: continue_selected.emit())
    action_footer.add_child(continue_button)
    replay_button = Button.new()
    replay_button.name = "ReplayStory"
    replay_button.text = "REPLAY STORY (RESTART LEVEL)"
    replay_button.tooltip_text = "Starts from the tutorial. Your disk checkpoint is not erased until you save again."
    replay_button.custom_minimum_size = Vector2(0, 48)
    replay_button.add_theme_font_size_override("font_size", 14)
    replay_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    replay_button.pressed.connect(_confirm_replay)
    action_footer.add_child(replay_button)

    replay_confirmation = ConfirmationDialog.new()
    replay_confirmation.title = "Replay the Civic Chaos story?"
    replay_confirmation.dialog_text = "Restart at the first tutorial? Unsaved progress will be lost. The last saved checkpoint stays on disk until you save over it."
    replay_confirmation.confirmed.connect(func() -> void: replay_selected.emit())
    add_child(replay_confirmation)
    get_viewport().size_changed.connect(_layout)
    _layout()

func _text_line(parent: VBoxContainer, label_text: String, font_size: int) -> Label:
    var label := Label.new()
    label.text = label_text
    label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    label.add_theme_font_size_override("font_size", font_size)
    label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    parent.add_child(label)
    return label

func _layout() -> void:
    if backdrop == null:
        return
    var viewport: Vector2 = get_viewport().get_visible_rect().size
    var panel := backdrop.get_node("FinaleCenter/DistrictScorecard") as PanelContainer
    var width: float = maxf(180.0, minf(550.0, viewport.x - 32.0))
    var height: float = maxf(150.0, minf(600.0, viewport.y - 32.0))
    action_footer.vertical = width < 500.0
    var actions_height: float = 106.0 if action_footer.vertical else 52.0
    panel.custom_minimum_size = Vector2(width, 0.0)
    score_scroll.custom_minimum_size = Vector2(maxf(0.0, width - 16.0), maxf(56.0, height - actions_height - 10.0))
    # Keep the old desktop placement, but never leave the review action
    # outside a compact/short viewport. Physical HUD overlap still needs device QA.
    review_button.position = Vector2(14.0, clampf(344.0, 8.0, maxf(8.0, viewport.y * 0.55 - 48.0)))

func set_unlocked(value: bool) -> void:
    _unlocked = value
    if review_button != null:
        review_button.visible = _unlocked and not is_open()
    if not value and is_open():
        dismiss()

func present(report: Dictionary) -> bool:
    if not _unlocked or report.is_empty() or not bool(report.get("unlocked", false)) or backdrop == null:
        return false
    if not (report.get("scores") is Dictionary) or not (report.get("missions") is Array):
        return false
    var scores: Dictionary = report["scores"]
    for dimension in CivicDistrictCampaign.DIMENSIONS:
        if not (scores.get(dimension) is int or scores.get(dimension) is float):
            return false
    _current_report = report.duplicate(true)
    ranking_label.text = "%s   |   Reputation %d / 1000" % [
        str(report.get("rating", "District complete")), int(report.get("reputation", 0))]
    summary_label.text = "%d story incidents resolved  •  %d including the tutorial" % [
        int(report.get("story_count", 0)), int(report.get("mission_count", 0))]
    for dimension in CivicDistrictCampaign.DIMENSIONS:
        var score: int = int(scores[dimension])
        (dimension_labels[dimension] as Label).text = "%s  |  %d / 1000" % [
            str(dimension).capitalize(), score]
        (dimension_bars[dimension] as ProgressBar).value = score
    var rows: Array[String] = []
    for mission in report["missions"]:
        if mission is Dictionary:
            rows.append("✓ %s  •  +%d mission pts" % [
                str(mission.get("title", "Mission")), int(mission.get("reward", 0))])
    mission_label.text = "COMPLETED CAMPAIGN\n" + "\n".join(rows)
    reward_label.text = "Total earned mission points: %d" % int(report.get("reward_total", 0))
    _render_passport(report.get("skill_passport", {}))
    backdrop.visible = true
    review_button.visible = false
    score_scroll.scroll_vertical = 0
    score_scroll.grab_focus()
    _bind_focus_cycle()
    return true

func _render_passport(data: Variant) -> void:
    passport_summary.hide()
    passport_details.hide()
    practice_jump_button.hide()
    if not data is Dictionary or data.is_empty() or not data.get("skills") is Array:
        return
    passport_summary.text = "CIVIC SKILL PASSPORT | %d / %d practiced" % [int(data.get("practiced", 0)), int(data.get("total", 0))]
    passport_summary.show()
    practice_jump_button.show()
    var lines: Array[String] = []
    for row in data["skills"]:
        if not row is Dictionary:
            continue
        var status: String = "Practiced" if row.get("demonstrated") == true else "Try next"
        var tip: String = str(row.get("practice_tip", ""))
        var line: String = "%s • %s\n%s" % [status, str(row.get("title", "")), tip]
        if row.get("demonstrated") == true:
            var contexts: Variant = row.get("contexts", [])
            if contexts is Array and not contexts.is_empty():
                var names: Array[String] = []
                for context in contexts:
                    if context is String:
                        names.append(context)
                if not names.is_empty():
                    line += "\nRecorded in: " + " • ".join(names)
            line += "\n" + _passport_effect_text(row.get("last_game_effect"))
        lines.append(line)
    passport_details.text = "YOUR PRACTICE RECORD\n" + "\n\n".join(lines) + "\n\n" + str(data.get("note", ""))
    passport_details.show()

func _bind_focus_cycle() -> void:
    # Reading focus is harmless; a confirm key immediately after opening
    # must not trigger Continue or Replay. Tab can reach every available action.
    var controls: Array[Control] = [score_scroll]
    if practice_jump_button.visible:
        controls.append(practice_jump_button)
    controls.append(continue_button)
    controls.append(replay_button)
    for index in range(controls.size()):
        var control := controls[index]
        control.focus_next = control.get_path_to(controls[(index + 1) % controls.size()])
        control.focus_previous = control.get_path_to(controls[posmod(index - 1, controls.size())])

func _show_practice_record() -> void:
    if not passport_details.visible or not is_open():
        return
    score_scroll.grab_focus()
    # Jump to the FIRST line of the potentially long record, not its bottom.
    score_scroll.scroll_vertical = roundi(passport_details.position.y)

func _passport_effect_text(raw: Variant) -> String:
    if not raw is Dictionary or raw.size() != CivicCityMetrics.DIMENSIONS.size():
        return "Last in-game score effect: unavailable"
    var changes: Array[String] = []
    for dimension in CivicCityMetrics.DIMENSIONS:
        var amount: Variant = raw.get(dimension)
        if not amount is int or absi(amount) > 100:
            return "Last in-game score effect: unavailable"
        if amount != 0:
            changes.append("%s %s%d" % [str(dimension).capitalize(), "+" if amount > 0 else "", amount])
    if changes.is_empty():
        return "Last in-game score effect: no change"
    return "Last in-game score effect: " + " • ".join(changes)

func dismiss() -> void:
    if backdrop != null:
        backdrop.visible = false
    if review_button != null:
        review_button.visible = _unlocked

func is_open() -> bool:
    return backdrop != null and backdrop.visible

func current_report() -> Dictionary:
    return _current_report.duplicate(true)

func _confirm_replay() -> void:
    replay_confirmation.popup_centered()
