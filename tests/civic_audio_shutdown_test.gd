extends SceneTree
## Production scene-owned audio release and actual normal window-close
## notification path. No suppressing output or global audio bus changes.
const MainScene=preload("res://scenes/core/main.tscn")
const Audio=preload("res://scripts/core/civic_audio.gd")
const Sfx=preload("res://scripts/core/civic_audio_sfx.gd")
var checks:int=0
var failures:int=0
func _initialize()->void:call_deferred("_run")
func check(ok:bool,label:String)->void:
    checks+=1
    if not ok:failures+=1;push_error(label)
func _frames(n:int)->void:
    for i in range(n):await physics_frame
func _mount(world:Node3D)->bool:
    var actor:CivicPlayerController=world.player
    actor.global_position=Vector3(-22,.15,208.45)
    await _frames(3)
    world.touch_layer.interact_requested.emit()
    await _frames(5)
    return is_instance_valid(actor.ridden_bike)
func _run()->void:
    var original_auto:bool=auto_accept_quit
    var world:Node3D=MainScene.instantiate() as Node3D
    root.add_child(world);await _frames(10)
    var audio:CivicAudio=world.get_node("CivicAudio")
    check(not auto_accept_quit and has_meta(Audio.EXIT_LEASE_META),"actual Main owns scoped close policy while audio scene is active")
    if not await _mount(world):
        check(false,"actual bike mount for active looping sound");world.free();quit(1);return
    var engine:AudioStreamPlayer=audio._voices["vehicle"]
    check(engine.playing and engine.has_stream_playback() and audio._prune_playbacks()>0,"actual active engine loop is tracked by weak playback")
    var playback:WeakRef=weakref(engine.get_stream_playback())
    var stream_ref:WeakRef=weakref(engine.stream)
    # A different root-owned voice is not this scene's audio.
    var outside:=AudioStreamPlayer.new();outside.stream=Sfx.make_effect("interact");root.add_child(outside)
    var outside_stream:AudioStream=outside.stream
    var start:int=Time.get_ticks_msec()
    var released:bool=await audio.drain_owned_audio()
    check(released and playback.get_ref()==null and stream_ref.get_ref()==null,"actual stopped own playback and WAV references reclaimed before immediate quit")
    print("AUDIO_SHUTDOWN_DIRECT_MS ",Time.get_ticks_msec()-start)
    check(Time.get_ticks_msec()-start<=Audio.EXIT_DRAIN_MAX_MSEC+100,"owned drain bounded wall time")
    check(not engine.playing and engine.stream==null and not audio._trigger("interact",0),"all own streams released and shutdown blocks new cues")
    check(outside.stream==outside_stream,"unrelated audio untouched")
    outside.free();outside_stream=null
    world.free()
    check(auto_accept_quit==original_auto and not has_meta(Audio.EXIT_LEASE_META),"actual scene exit restores prior auto-quit policy")
    # A fresh actual Main retains normal audio; actual WM notification
    # invokes the same bounded drain, then requests tree.quit.
    world=MainScene.instantiate() as Node3D
    root.add_child(world);await _frames(10)
    audio=world.get_node("CivicAudio")
    if not await _mount(world):
        check(false,"fresh Main mounts");world.free();quit(1);return
    engine=audio._voices["vehicle"]
    check(engine.playing and not audio._shutdown_pending,"fresh scene unaffected by prior drain")
    var normal_playback:WeakRef=weakref(engine.get_stream_playback())
    var close_paused:bool=not OS.get_cmdline_user_args().has("active-close")
    if close_paused:
        world._toggle_pause()
        await _frames(3)
        check(paused and not engine.playing,"real Pause still stops current engine")
    var close_started:int=Time.get_ticks_msec()
    audio.shutdown_drain_finished.connect(func(ok:bool)->void:
        check(ok and normal_playback.get_ref()==null and audio._prune_playbacks()==0,"normal WM close waits for the actual owned playback release")
        print("AUDIO_SHUTDOWN_WM_MS ",Time.get_ticks_msec()-close_started)
        check(Time.get_ticks_msec()-close_started<=Audio.EXIT_DRAIN_MAX_MSEC+100,"normal window close bounded, no indefinite wait")
        check(not engine.playing and engine.stream==null and paused==close_paused,"normal close preserves existing pause state and stops owned audio")
        if failures==0:print("CIVIC_CHAOS_CIVIC_AUDIO_SHUTDOWN_PASS checks=%d failures=0"%checks)
        else:print("CIVIC_AUDIO_SHUTDOWN_FAIL checks=%d failures=%d"%[checks,failures])
    )
    root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
