extends SceneTree

const Scheduler = preload("res://scripts/npc/ai_lod_scheduler.gd")

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var s := Scheduler.new()
    if not (s.register_agent(3, 100.0)):
        push_error("Failed requirement (original line 10): s.register_agent(3, 100.0)")
        quit(1)
        return
    if not (s.register_agent(1, 10.0)):
        push_error("Failed requirement (original line 11): s.register_agent(1, 10.0)")
        quit(1)
        return
    if not (s.register_agent(2, 50.0)):
        push_error("Failed requirement (original line 12): s.register_agent(2, 50.0)")
        quit(1)
        return
    if not (s.advance_to(0) == PackedInt32Array([1, 2, 3])):
        push_error("Failed requirement (original line 13): s.advance_to(0) == PackedInt32Array([1, 2, 3])")
        quit(1)
        return
    for tick in range(1, 40):
        s.advance_to(tick)
    if not (s.snapshot(1)["decision_count"] == 40):
        push_error("Failed requirement (original line 16): s.snapshot(1)[\"decision_count\"] == 40")
        quit(1)
        return
    if not (s.snapshot(2)["decision_count"] == 10):
        push_error("Failed requirement (original line 17): s.snapshot(2)[\"decision_count\"] == 10")
        quit(1)
        return
    if not (s.snapshot(3)["decision_count"] == 2):
        push_error("Failed requirement (original line 18): s.snapshot(3)[\"decision_count\"] == 2")
        quit(1)
        return
    if not (s.set_distance(3, 10.0)):
        push_error("Failed requirement (original line 19): s.set_distance(3, 10.0)")
        quit(1)
        return
    s.advance_to(40)
    if not (s.snapshot(3)["decision_count"] == 3):
        push_error("Failed requirement (original line 21): s.snapshot(3)[\"decision_count\"] == 3")
        quit(1)
        return
    if not (s.advance_to(40).is_empty()):
        push_error("Failed requirement (original line 22): s.advance_to(40).is_empty()")
        quit(1)
        return
    if not (s.advance_to(39).is_empty()):
        push_error("Failed requirement (original line 23): s.advance_to(39).is_empty()")
        quit(1)
        return
    s.unregister_agent(2)
    if not (s.snapshot(2).is_empty()):
        push_error("Failed requirement (original line 25): s.snapshot(2).is_empty()")
        quit(1)
        return
    print("CIVIC_CHAOS_AI_LOD_PASS")
    quit(0)
