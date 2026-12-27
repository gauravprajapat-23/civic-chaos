extends Control
## UX-01: compact, responsive first-time player menu. Guide is informational;
## Start/Quit still use the existing scene lifecycle.

var guide_backdrop: ColorRect
var guide_panel: PanelContainer
var guide_instructions: Label
var guide_scroll: ScrollContainer
var guide_button: Button
var close_guide_button: Button
var start_button: Button
var continue_button: Button
var start_confirmation: ConfirmationDialog
var menu_status: Label
const SaveRepo = preload("res://scripts/core/save_repository.gd")
const CONTINUE_META: StringName = &"civic_continue_checkpoint"
var checkpoint_path: String = SaveRepo.DEFAULT_PATH

func _ready() -> void:
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    _style_menu()
    _build_guide()
    get_viewport().size_changed.connect(_layout_guide)
    print("CIVIC_CHAOS_MENU_READY")

func _style_menu() -> void:
    var background := ColorRect.new()
    background.name = "CityBackdrop"
    background.color = Color(0.045, 0.075, 0.11)
    background.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(background)
    background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    move_child(background, 0)

    var content := get_node("CenterContainer/VBoxContainer") as VBoxContainer
    content.add_theme_constant_override("separation", 16)
    content.custom_minimum_size.x =  minf(480.0, maxf(250.0, get_viewport_rect().size.x - 40.0))
    var title := content.get_node("Title") as Label
    title.text = "CIVIC CHAOS"
    title.add_theme_font_size_override("font_size", 43)
    title.add_theme_color_override("font_color", Color(0.99, 0.8, 0.35))
    var subtitle := content.get_node("Subtitle") as Label
    subtitle.text = "Nagripur needs a little less chaos."
    subtitle.add_theme_font_size_override("font_size", 17)
    subtitle.add_theme_color_override("font_color", Color(0.83, 0.91, 0.95))
    subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    start_button = content.get_node("StartButton") as Button
    start_button.text = "START STORY"
    continue_button = Button.new()
    continue_button.name = "ContinueButton"
    continue_button.pressed.connect(_on_continue_pressed)
    content.add_child(continue_button)
    content.move_child(continue_button, start_button.get_index())
    guide_button = Button.new()
    guide_button.name = "HowToPlayButton"
    guide_button.text = "HOW TO PLAY"
    guide_button.pressed.connect(show_guide)
    content.add_child(guide_button)
    content.move_child(guide_button, content.get_child_count() - 2)
    var quit_button := content.get_node("QuitButton") as Button
    quit_button.text = "QUIT"
    for button in [start_button, continue_button, guide_button, quit_button]:
        button.custom_minimum_size.y = 54.0
        button.focus_mode = Control.FOCUS_ALL
        button.add_theme_font_size_override("font_size", 18)
        var normal := StyleBoxFlat.new()
        normal.bg_color = Color(0.13, 0.22, 0.3)
        normal.corner_radius_top_left = 10
        normal.corner_radius_top_right = 10
        normal.corner_radius_bottom_left = 10
        normal.corner_radius_bottom_right = 10
        normal.content_margin_left = 16
        normal.content_margin_right = 16
        button.add_theme_stylebox_override("normal", normal)
        var focused := normal.duplicate() as StyleBoxFlat
        focused.bg_color = Color(0.24, 0.39, 0.47)
        button.add_theme_stylebox_override("hover", focused)
        button.add_theme_stylebox_override("focus", focused)
    start_confirmation = ConfirmationDialog.new()
    start_confirmation.name = "StartStoryConfirmation"
    start_confirmation.title = "Start a new story?"
    start_confirmation.dialog_text = "Start from the beginning? The existing checkpoint stays until you save new progress."
    start_confirmation.confirmed.connect(_start_fresh_story)
    add_child(start_confirmation)
    menu_status = Label.new()
    menu_status.name = "CheckpointStatus"
    menu_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    menu_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    content.add_child(menu_status)
    _refresh_continue()
    if continue_button.visible:
        continue_button.grab_focus()
    else:
        start_button.grab_focus()

func _build_guide() -> void:
    guide_backdrop = ColorRect.new()
    guide_backdrop.name = "GuideBackdrop"
    guide_backdrop.color = Color(0.0, 0.0, 0.0, 0.87)
    guide_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
    add_child(guide_backdrop)
    guide_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var center := CenterContainer.new()
    center.name = "GuideCenter"
    guide_backdrop.add_child(center)
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    guide_panel = PanelContainer.new()
    guide_panel.name = "GuidePanel"
    center.add_child(guide_panel)
    var surface := StyleBoxFlat.new()
    surface.bg_color = Color(0.075, 0.12, 0.17)
    surface.border_color = Color(0.7, 0.55, 0.27)
    surface.set_border_width_all(2)
    surface.set_corner_radius_all(12)
    surface.set_content_margin_all(18)
    guide_panel.add_theme_stylebox_override("panel", surface)
    var layout := VBoxContainer.new()
    layout.name = "VBoxContainer"
    layout.add_theme_constant_override("separation", 12)
    guide_panel.add_child(layout)
    var title := Label.new()
    title.text = "HOW TO PLAY"
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", 25)
    title.add_theme_color_override("font_color", Color(1.0, 0.8, 0.36))
    layout.add_child(title)
    var scroll := ScrollContainer.new()
    scroll.name = "GuideScroll"
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    guide_scroll = scroll
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    layout.add_child(scroll)
    var instructions := Label.new()
    instructions.name = "Instructions"
    guide_instructions = instructions
    instructions.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    instructions.text = (
        "YOU ARE A NEIGHBORHOOD VOLUNTEER\\n"
        + "Explore Nagripur, inspect civic problems, choose safe actions and watch the city recover.\\n\\n"
        + "PC CONTROLS\\n"
        + "WASD: Move   Mouse: Look   Shift: Run   Space: Jump\\n"
        + "E: Interact   F1: Pause   F5: Save   F9: Load\\n"
        + "F2: District results (after unlock)   F10: Restart   F12: Menu\\n\\n"
        + "TOUCH CONTROLS\\n"
        + "Use the analog movement stick and drag the right side to look. RUN, JUMP, USE and PAUSE control play. The Pause menu offers Save, Load, Backup and Restart.\\n\\n"
        + "STORY OBJECTIVES\\n"
        + "1. Inspect the footpath tutorial.\\n"
        + "2. Report wrong-way traffic and wait for safe towing.\\n"
        + "3. Inspect illegal parking; request the owner or municipal help.\\n"
        + "4. Clean the market and finish the district.\\n\\n"
        + "AFTER THE FINALE\\n"
        + "Continue in Free Roam. Collect litter, return fallen signs and store misplaced cones.\\n"
        + "Earn volunteer badges and neighborhood support by resolving real incidents.\\n"
        + "At 3, 10 and 25 completions, the market gains usable community projects.\\n"
        + "Approach a service point and press E / USE for local guidance.\\n"
        + "Follow the objective guide and interact close to marked objects."
    ).replace("\\n", "\n")
    instructions.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    instructions.add_theme_font_size_override("font_size", 16)
    instructions.add_theme_color_override("font_color", Color(0.92, 0.95, 0.97))
    scroll.add_child(instructions)
    close_guide_button = Button.new()
    close_guide_button.name = "CloseGuideButton"
    close_guide_button.text = "BACK TO MENU"
    close_guide_button.custom_minimum_size.y = 52
    close_guide_button.pressed.connect(hide_guide)
    layout.add_child(close_guide_button)
    guide_backdrop.visible = false
    _layout_guide()

func _layout_guide() -> void:
    if guide_panel == null:
        return
    var area: Vector2 = get_viewport_rect().size
    guide_panel.custom_minimum_size = Vector2(
        minf(590.0, maxf(210.0, area.x - 24.0)),
        minf(570.0, maxf(160.0, area.y - 24.0))
    )
    # ScrollContainer does not establish a useful minimum width for a
    # wrapping Label; without one the text can collapse to ONE character
    # per line despite a full-width modal. Reserve panel margins and bar.
    if guide_instructions != null:
        guide_instructions.custom_minimum_size.x = maxf(
            130.0, guide_panel.custom_minimum_size.x - 76.0)
    if guide_scroll != null:
        guide_scroll.scroll_horizontal = 0

func show_guide() -> void:
    guide_backdrop.visible = true
    close_guide_button.grab_focus()

func hide_guide() -> void:
    guide_backdrop.visible = false
    guide_button.grab_focus()

func _unhandled_key_input(event: InputEvent) -> void:
    if guide_backdrop != null and guide_backdrop.visible and event.pressed and not event.echo:
        if event.is_action_pressed("ui_cancel"):
            hide_guide()
            get_viewport().set_input_as_handled()

func _refresh_continue() -> void:
    var chosen: Dictionary = SaveRepo.read_save_detail(checkpoint_path)
    var available: bool = bool(chosen.get("ok", false))
    continue_button.visible = available
    continue_button.disabled = not available
    continue_button.text = "CONTINUE FROM BACKUP" if str(chosen.get("source", "")) == "backup" else "CONTINUE"
    menu_status.text = "Verified backup available; the city will check safe restoration." if available and str(chosen.get("source", "")) == "backup" else ("Saved progress available." if available else "")

func _on_continue_pressed() -> void:
    var chosen: Dictionary = SaveRepo.read_save_detail(checkpoint_path)
    if not bool(chosen.get("ok", false)):
        _refresh_continue()
        menu_status.text = "No verified checkpoint is available."
        return
    get_tree().set_meta(CONTINUE_META, chosen.duplicate(true))
    var result: Error = get_tree().change_scene_to_file("res://scenes/core/main.tscn")
    if result != OK:
        get_tree().remove_meta(CONTINUE_META)
        menu_status.text = "Could not open saved story."

func _start_fresh_story() -> void:
    if get_tree().has_meta(CONTINUE_META):
        get_tree().remove_meta(CONTINUE_META)
    var result: Error = get_tree().change_scene_to_file("res://scenes/core/main.tscn")
    if result != OK:
        menu_status.text = "Could not start a new story."

func _on_start_pressed() -> void:
    if bool(SaveRepo.read_save_detail(checkpoint_path).get("ok", false)):
        start_confirmation.popup_centered()
    else:
        _start_fresh_story()

func _on_quit_pressed() -> void:
    get_tree().quit()
