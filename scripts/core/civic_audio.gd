class_name CivicAudio
extends Node
## Scene-owned feedback, never changes gameplay state. Separate preferences
## from civic checkpoints; no music, external files or background network.
const Sfx = preload("res://scripts/core/civic_audio_sfx.gd")
const DEFAULT_PATH := "user://civic_audio.cfg"
const MIN_STEP_DISTANCE := 0.85
const MAX_WALK_STEP_DELTA := 0.5
# Godot AudioServer releases stopped playbacks asynchronously. The
# ordinary window-close path drains only these scene-owned effects, with
# a bounded fallback rather than relying on immediate process shutdown.
const EXIT_DRAIN_MAX_MSEC := 500
const EXIT_GROUP := &"civic_owned_audio"
const EXIT_LEASE_META := &"civic_audio_exit_policy"
const EXIT_REQUEST_META := &"civic_audio_exit_requested"
signal shutdown_drain_finished(released: bool)

## Independent of a leaving Main scene and of simulation-time scaling:
## keep only weak playback handles, wait on real monotonic time, and always
## complete the normal window-close request by the bounded deadline.
class OwnedAudioExitDrain extends Node:
    var _playbacks: Array[WeakRef] = []
    var _initiator: WeakRef
    var _deadline: int
    func configure(initiator: CivicAudio, playbacks: Array[WeakRef], deadline: int) -> void:
        _initiator = weakref(initiator)
        _playbacks = playbacks.duplicate()
        _deadline = deadline
        process_mode = Node.PROCESS_MODE_ALWAYS
    func _process(_delta: float) -> void:
        var live: Array[WeakRef] = []
        for item in _playbacks:
            if item.get_ref() != null:
                live.append(item)
        _playbacks = live
        var released: bool = live.is_empty()
        if not released and Time.get_ticks_msec() < _deadline:
            return
        set_process(false)
        var initiator := _initiator.get_ref() as CivicAudio
        if is_instance_valid(initiator):
            initiator.shutdown_drain_finished.emit(released)
        get_tree().quit()
var settings_path: String = DEFAULT_PATH
var volume: float = 0.65
var muted: bool = false
var _player: CivicPlayerController
var _voices: Dictionary = {}
var _last_position := Vector3.ZERO
var _has_position := false
var _walk_distance := 0.0
var _step_alt := false
var _suspended := false
var _foreground := true
var _last_emit: Dictionary = {}
var _clock := 0.0
var _preferences_pending := false
var _preferences_at := 0.0
var _cue_counts: Dictionary = {}
var _mute_button: CheckButton
var _volume_slider: HSlider
var _settings_status: Label
var _owned_playbacks: Array[WeakRef] = []
var _shutdown_pending: bool = false
var _owns_exit_lease: bool = false

func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    _load_preferences()
    for kind in ["step", "step_alt", "interact", "mount", "complete", "vehicle"]:
        var voice := AudioStreamPlayer.new()
        voice.name = "SFX_" + kind
        voice.process_mode = Node.PROCESS_MODE_ALWAYS
        voice.stream = Sfx.make_effect(kind)
        add_child(voice)
        _voices[kind] = voice
    _player = get_parent().get_node_or_null("PlayerRoot") as CivicPlayerController
    if is_instance_valid(_player):
        _player.interaction_attempted.connect(_on_interaction)
        _player.riding_changed.connect(_on_vehicle_changed)
    get_tree().node_added.connect(_bind_mission)
    for child in get_parent().get_children():
        _bind_mission(child)
    _build_preferences_controls()
    _sync_volume()
    _acquire_exit_policy()

func _exit_tree() -> void:
    if _preferences_pending:
        _persist_preferences()
    _release_owned_streams()
    _owned_playbacks.clear()
    _release_exit_policy()
    if get_tree() != null and get_tree().node_added.is_connected(_bind_mission):
        get_tree().node_added.disconnect(_bind_mission)

func _notification(what: int) -> void:
    if what == NOTIFICATION_WM_CLOSE_REQUEST and _owns_exit_lease and is_inside_tree():
        _request_window_close()
    elif what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
        _foreground = false
        _set_suspended(true)
    elif what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_APPLICATION_RESUMED:
        _foreground = true

func _bind_mission(node: Node) -> void:
    if node.get_parent() != get_parent():
        return
    for signal_name in ["tutorial_completed", "mission_completed"]:
        if node.has_signal(signal_name):
            var callback := Callable(self, "_on_completed")
            if not node.is_connected(signal_name, callback):
                node.connect(signal_name, callback)
    if node.has_signal("incident_resolved") and not node.is_connected("incident_resolved", _on_incident_resolved):
        node.connect("incident_resolved", _on_incident_resolved)

func _on_interaction(_target: Node) -> void:
    # An actual attempt cue, not a claim that the interaction succeeded.
    if _clock - float(_last_emit.get("mount", -100.0)) >= 0.18:
        _trigger("interact", 0.18)

func _on_completed() -> void:
    _trigger("complete", 0.35)

func _on_incident_resolved(_kind: String) -> void:
    _on_completed()

func _on_vehicle_changed(_active: bool) -> void:
    _walk_distance = 0.0
    _has_position = false
    _trigger("mount", 0.18)

func _can_sound() -> bool:
    return is_inside_tree() and not _shutdown_pending and not get_tree().paused and _foreground and not muted and volume > 0.0

func _trigger(kind: String, cooldown: float) -> bool:
    if not _can_sound() or not _voices.has(kind):
        return false
    if _clock - float(_last_emit.get(kind, -100.0)) < cooldown:
        return false
    _last_emit[kind] = _clock
    _cue_counts[kind] = int(_cue_counts.get(kind, 0)) + 1
    var voice := _voices[kind] as AudioStreamPlayer
    voice.play()
    _track_owned_playback(voice)
    return true

func _physics_process(delta: float) -> void:
    _clock += delta
    if _preferences_pending and _clock >= _preferences_at:
        _persist_preferences()
    _set_suspended(not _can_sound())
    if _suspended or not is_instance_valid(_player):
        return
    var position := _player.global_position
    var distance := 0.0
    if _has_position:
        distance = Vector2(position.x - _last_position.x, position.z - _last_position.z).length()
    _last_position = position
    _has_position = true
    var car := _player.city_car
    var bike := _player.ridden_bike
    var speed := 0.0
    if is_instance_valid(car):
        speed = absf(car.speed_mps)
    elif is_instance_valid(bike):
        speed = absf(_player._bike_speed)
    var engine := _voices["vehicle"] as AudioStreamPlayer
    if is_instance_valid(car) or is_instance_valid(bike):
        _walk_distance = 0.0
        engine.pitch_scale = 0.75 + clampf(speed / 15.0, 0.0, 1.0) * 0.7
        if not engine.playing:
            engine.play()
            _track_owned_playback(engine)
        return
    engine.stop()
    # Steps follow accepted grounded displacement, not input or velocity.
    # Teleports/recovery never generate a burst of footsteps.
    if not _player.is_on_floor() or distance > MAX_WALK_STEP_DELTA:
        _walk_distance = 0.0
        return
    _walk_distance += distance
    if _walk_distance >= MIN_STEP_DISTANCE:
        _walk_distance = fmod(_walk_distance, MIN_STEP_DISTANCE)
        if _trigger("step_alt" if _step_alt else "step", 0.09):
            _step_alt = not _step_alt

func _set_suspended(value: bool) -> void:
    if value == _suspended:
        return
    _suspended = value
    _walk_distance = 0.0
    _has_position = false
    if value:
        _stop_all()

func _stop_all() -> void:
    for voice in _voices.values():
        if is_instance_valid(voice):
            (voice as AudioStreamPlayer).stop()

## All tracked playback references are weak: the audio server remains the
## owner. Forget released references, not live ones, across repeated cues.
func _prune_playbacks() -> int:
    var live: Array[WeakRef] = []
    for item in _owned_playbacks:
        if item.get_ref() != null:
            live.append(item)
    _owned_playbacks = live
    return live.size()

func _track_owned_playback(voice: AudioStreamPlayer) -> void:
    _prune_playbacks()
    if not is_instance_valid(voice) or not voice.has_stream_playback():
        return
    var playback: AudioStreamPlayback = voice.get_stream_playback()
    if playback == null:
        return
    for item in _owned_playbacks:
        if item.get_ref() == playback:
            return
    _owned_playbacks.append(weakref(playback))

func _release_owned_streams() -> void:
    _stop_all()
    for voice in _voices.values():
        if is_instance_valid(voice):
            (voice as AudioStreamPlayer).stream = null

func _begin_owned_shutdown() -> void:
    if _shutdown_pending:
        return
    _shutdown_pending = true
    # Capture currently active playback handles before stopping, including
    # a looping engine. No external audio objects are traversed or stopped.
    for voice in _voices.values():
        if is_instance_valid(voice):
            _track_owned_playback(voice as AudioStreamPlayer)
    _suspended = true
    _walk_distance = 0.0
    _has_position = false
    _release_owned_streams()

## Explicit lifecycle used by actual window close and by callers that
## intentionally terminate immediately after a game scene. The original
## playback objects must actually be reclaimed; a direct engine quit
## with pending AudioServer mix/fade is outside the app's control.
func drain_owned_audio() -> bool:
    _begin_owned_shutdown()
    var deadline: int = Time.get_ticks_msec() + EXIT_DRAIN_MAX_MSEC
    var tree := get_tree()
    while _prune_playbacks() > 0 and tree != null and Time.get_ticks_msec() < deadline:
        await tree.process_frame
    return _prune_playbacks() == 0

func _acquire_exit_policy() -> void:
    var tree := get_tree()
    if tree == null or _owns_exit_lease:
        return
    var lease: Dictionary = tree.get_meta(EXIT_LEASE_META, {})
    if lease.is_empty():
        lease = {"owners": 0, "previous": tree.auto_accept_quit}
    lease["owners"] = int(lease["owners"]) + 1
    tree.set_meta(EXIT_LEASE_META, lease)
    tree.auto_accept_quit = false
    add_to_group(EXIT_GROUP)
    _owns_exit_lease = true
    if tree.has_meta(EXIT_REQUEST_META):
        # A scene created during the bounded close may not start new audio.
        _begin_owned_shutdown()

func _release_exit_policy() -> void:
    if not _owns_exit_lease:
        return
    _owns_exit_lease = false
    var tree := get_tree()
    if tree == null:
        return
    var lease: Dictionary = tree.get_meta(EXIT_LEASE_META, {})
    if lease.is_empty():
        return
    var remaining: int = int(lease["owners"]) - 1
    if remaining <= 0:
        if not tree.has_meta(EXIT_REQUEST_META):
            tree.auto_accept_quit = bool(lease["previous"])
        tree.remove_meta(EXIT_LEASE_META)
    else:
        lease["owners"] = remaining
        tree.set_meta(EXIT_LEASE_META, lease)

func _request_window_close() -> void:
    var tree := get_tree()
    if tree == null or tree.has_meta(EXIT_REQUEST_META):
        return
    tree.set_meta(EXIT_REQUEST_META, true)
    var playbacks: Array[WeakRef] = []
    for owner in tree.get_nodes_in_group(EXIT_GROUP):
        if owner is CivicAudio:
            var audio := owner as CivicAudio
            audio._begin_owned_shutdown()
            playbacks.append_array(audio._owned_playbacks)
    var drain := OwnedAudioExitDrain.new()
    drain.name = "CivicOwnedAudioExitDrain"
    drain.configure(self, playbacks, Time.get_ticks_msec() + EXIT_DRAIN_MAX_MSEC)
    # Defer adding the root-owned coordinator until the window
    # notification finishes its traversal. No simulation-time fallback.
    tree.root.call_deferred("add_child", drain)

func _sync_volume() -> void:
    for voice in _voices.values():
        (voice as AudioStreamPlayer).volume_db = -80.0 if muted or volume <= 0.0 else linear_to_db(volume * 0.55)
    if muted or volume <= 0.0:
        _set_suspended(true)

func _load_preferences() -> void:
    var config := ConfigFile.new()
    if config.load(settings_path) != OK:
        return
    var stored_volume: Variant = config.get_value("audio", "volume", 0.65)
    var stored_mute: Variant = config.get_value("audio", "muted", false)
    if (stored_volume is float or stored_volume is int) and is_finite(float(stored_volume)) and float(stored_volume) >= 0.0 and float(stored_volume) <= 1.0:
        volume = float(stored_volume)
    if stored_mute is bool:
        muted = stored_mute

func set_preferences(new_volume: float, new_muted: bool) -> bool:
    if not is_finite(new_volume) or new_volume < 0.0 or new_volume > 1.0:
        return false
    volume = new_volume
    muted = new_muted
    if is_instance_valid(_volume_slider):
        _volume_slider.set_value_no_signal(volume)
    if is_instance_valid(_mute_button):
        _mute_button.set_pressed_no_signal(muted)
    _sync_volume()
    return _persist_preferences()

func _persist_preferences() -> bool:
    _preferences_pending = false
    var config := ConfigFile.new()
    config.set_value("audio", "volume", volume)
    config.set_value("audio", "muted", muted)
    var ok := config.save(settings_path) == OK
    if is_instance_valid(_settings_status):
        _settings_status.text = "" if ok else "Audio settings could not be saved."
        _settings_status.visible = not ok
    return ok

func _build_preferences_controls() -> void:
    var panel := get_parent().get_node_or_null("CanvasLayer/PausePanel/VBoxContainer") as VBoxContainer
    if panel == null:
        return
    var row := HBoxContainer.new()
    row.name = "AudioSettings"
    row.process_mode = Node.PROCESS_MODE_ALWAYS
    row.add_theme_constant_override("separation", 8)
    _mute_button = CheckButton.new()
    _mute_button.text = "Mute SFX"
    _mute_button.button_pressed = muted
    _mute_button.custom_minimum_size.y = 44.0
    row.add_child(_mute_button)
    _volume_slider = HSlider.new()
    _volume_slider.min_value = 0.0
    _volume_slider.max_value = 1.0
    _volume_slider.step = 0.05
    _volume_slider.value = volume
    _volume_slider.tooltip_text = "Sound effects volume"
    _volume_slider.accessibility_name = "Sound effects volume"
    _volume_slider.custom_minimum_size = Vector2(100, 44)
    _volume_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    row.add_child(_volume_slider)
    _mute_button.toggled.connect(func(value: bool) -> void: set_preferences(volume, value))
    _volume_slider.value_changed.connect(func(value: float) -> void:
        volume = value
        _sync_volume()
        _preferences_pending = true
        _preferences_at = _clock + 0.25)
    _volume_slider.drag_ended.connect(func(changed: bool) -> void:
        if changed and _preferences_pending:
            _persist_preferences())
    panel.add_child(row)
    panel.move_child(row, panel.get_child_count() - 2)
    _settings_status = Label.new()
    _settings_status.name = "AudioSettingsStatus"
    _settings_status.visible = false
    _settings_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    panel.add_child(_settings_status)
    panel.move_child(_settings_status, panel.get_child_count() - 2)
