extends SceneTree
var checks := 0
var failures := 0
const Audio = preload("res://scripts/core/civic_audio.gd")
const Sfx = preload("res://scripts/core/civic_audio_sfx.gd")
const PATH := "user://audio_feedback_test.cfg"

func _initialize() -> void:
    call_deferred("_run")

func check(ok: bool, reason: String) -> void:
    checks += 1
    if not ok:
        failures += 1
        push_error(reason)

func frames(n: int) -> void:
    for i in range(n):
        await physics_frame

func count(audio: CivicAudio, kind: String) -> int:
    return int(audio._cue_counts.get(kind, 0))

func steps(audio: CivicAudio) -> int:
    return count(audio, "step") + count(audio, "step_alt")

func _run() -> void:
    for kind in ["step", "step_alt", "interact", "mount", "complete", "vehicle"]:
        var stream := Sfx.make_effect(kind)
        check(stream.data.size() > 1000 and stream.data == Sfx.make_effect(kind).data, kind + " concrete deterministic PCM")
        check(stream.mix_rate == 22050 and stream.format == AudioStreamWAV.FORMAT_16_BITS and not stream.stereo, kind + " valid mono format")
        check(stream.loop_mode == (AudioStreamWAV.LOOP_FORWARD if kind == "vehicle" else AudioStreamWAV.LOOP_DISABLED), kind + " only motor loops")
        var peak := 0
        for index in range(0, stream.data.size(), 2):
            peak = maxi(peak, absi(stream.data.decode_s16(index)))
        check(peak > 100 and peak < 26000, kind + " audible nonclipped PCM")
    var world := (load("res://scenes/core/main.tscn") as PackedScene).instantiate()
    var audio := world.get_node("CivicAudio") as CivicAudio
    audio.settings_path = PATH
    root.add_child(world)
    await frames(15)
    check(audio._voices.size() == 6 and audio._player == world.player, "actual main scene creates six assigned voices")
    for voice in audio._voices.values():
        check(voice is AudioStreamPlayer and voice.stream is AudioStreamWAV, "voice owns playable WAV")
    check(audio.set_preferences(0.65, false), "write isolated settings")
    var player := world.player as CivicPlayerController
    var car := world.get_node("PilotPracticeCar") as CivicDriveableCityCar
    # Real existing non-solid information marker through the normal ray/USE path.
    var marker := world.get_node("CivicInfoPoint") as Node3D
    player.global_position = marker.global_position + Vector3(0,0.12,1.5)
    player.rotation.y = 0.0
    player.velocity = Vector3.ZERO
    await frames(25)
    var tip_before := count(audio,"interact")
    player.try_interact()
    check(count(audio,"interact") == tip_before + 1, "actual ray/USE information marker cue")
    player.try_interact()
    check(count(audio,"interact") == tip_before + 1, "repeated USE in same frame deduplicated")
    # Actual grounded travel approaching the authored practice car.
    player.global_position = car.to_global(Vector3(1.75, 0.15, 2.0))
    player.rotation.y = car.rotation.y
    await frames(20)
    var before := steps(audio)
    Input.action_press("move_forward")
    await frames(23)
    Input.action_release("move_forward")
    await frames(5)
    check(steps(audio) > before, "real grounded movement emitted footstep")
    player.global_position = car.to_global(Vector3(1.75, 0.15, 0.15))
    player.velocity = Vector3.ZERO
    await frames(24)
    var old_mount := count(audio,"mount")
    var old_interact := count(audio, "interact")
    player.try_interact()
    check(player.city_car == car and count(audio,"mount") == old_mount + 1, "actual successful car mount cue")
    check(count(audio,"interact") == old_interact, "one USE mount does not double play")
    await frames(3)
    var engine := audio._voices["vehicle"] as AudioStreamPlayer
    check(engine.playing, "mounted actual looping motor")
    var idle_pitch := engine.pitch_scale
    Input.action_press("move_forward")
    await frames(30)
    Input.action_release("move_forward")
    check(engine.pitch_scale > idle_pitch and car.speed_mps > 0.0, "actual accepted vehicle speed raises pitch")
    world._toggle_pause()
    await frames(3)
    check(paused and not engine.playing, "real pause stops engine")
    var cue_before := count(audio,"complete")
    audio._on_completed()
    check(count(audio,"complete") == cue_before, "paused mission feedback not queued")
    world._on_resume_pressed()
    await frames(3)
    check(not paused and engine.playing and count(audio,"complete") == cue_before, "resume restores current motor only")
    check(audio.set_preferences(0.4, true), "mute persisted")
    check(not engine.playing and not audio._trigger("interact",0.0), "mute immediately stops playback and suppresses cues")
    check(audio.set_preferences(0.4, false), "unmute persisted")
    await frames(3)
    check(engine.playing and is_equal_approx(engine.volume_db, linear_to_db(0.4 * 0.55)), "unmute restores at chosen gain")
    audio.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
    check(not engine.playing and not audio._trigger("complete",0.0), "application suspend suppresses all cues")
    audio.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
    await frames(3)
    check(engine.playing, "application resume restores current loop")
    Input.action_press("jump")
    await frames(35)
    Input.action_release("jump")
    check(player.exit_city_car(), "actual parked exit")
    await frames(3)
    check(not engine.playing, "exit stops motor")
    await frames(30)
    # Genuine semantic signal from actual mission session after completion,
    # separately verify duplicate connect and same-frame cue suppression.
    audio._bind_mission(world.gameplay_session)
    var session := world.gameplay_session as CivicGameplaySession
    player.global_position = Vector3(5, 0.21, -12)
    player.velocity = Vector3.ZERO
    check(session.try_interact_at_marker(player) and session.try_interact_at_marker(player), "actual tutorial inspect and report")
    for i in range(160):
        await physics_frame
        if session.finished:
            break
    check(session.finished and count(audio,"complete") == cue_before + 1, "real service clears obstruction and emits completion once")
    var before_duplicate := count(audio,"complete")
    audio._on_completed()
    check(count(audio,"complete") == before_duplicate, "duplicate burst suppressed")
    var settings := world.get_node("CanvasLayer/PausePanel/VBoxContainer/AudioSettings")
    check(settings != null and settings.get_child_count() == 2, "pause sound controls present")
    world._toggle_pause()
    await frames(2)
    audio._volume_slider.value = 0.25
    await frames(20)
    var config := ConfigFile.new()
    check(config.load(PATH) == OK and is_equal_approx(float(config.get_value("audio","volume")),0.25), "paused slider persists without drag release")
    audio._mute_button.button_pressed = true
    check(audio.muted, "paused mute control works")
    check(not audio.set_preferences(NAN, false), "invalid volume rejected")
    world.free()
    paused = false
    var next := (load("res://scenes/core/main.tscn") as PackedScene).instantiate()
    var restored := next.get_node("CivicAudio") as CivicAudio
    restored.settings_path = PATH
    root.add_child(next)
    await frames(3)
    check(restored.muted and is_equal_approx(restored.volume, 0.25), "fresh scene reads preferences independently of game save")
    check(restored._mute_button.button_pressed and is_equal_approx(restored._volume_slider.value,0.25), "restored controls match preferences")
    next.free()
    if failures == 0:
        print("CIVIC_CHAOS_CIVIC_AUDIO_FEEDBACK_PASS checks=%d failures=0" % checks)
    quit(0 if failures == 0 else 1)
