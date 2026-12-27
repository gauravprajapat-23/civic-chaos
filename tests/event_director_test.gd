extends SceneTree

const Director = preload("res://scripts/civic/event_director.gd")

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var a := Director.new()
    var b := Director.new()
    if not (a.configure(1234, 4, 2)):
        push_error("Failed requirement (original line 11): a.configure(1234, 4, 2)")
        quit(1)
        return
    if not (b.configure(1234, 4, 2)):
        push_error("Failed requirement (original line 12): b.configure(1234, 4, 2)")
        quit(1)
        return
    var event_a := {"id": "wrong_way", "cost": 3, "cooldown": 5, "duration": 2, "tags": ["junction"], "conditions": {"congestion": 2}}
    var event_b := {"id": "roadwork", "cost": 3, "cooldown": 5, "duration": 2, "tags": ["junction"], "conditions": {"congestion": 2}}
    for director in [a, b]:
        if not (director.register_event(event_a)):
            push_error("Failed requirement (original line 16): director.register_event(event_a)")
            quit(1)
            return
        if not (director.register_event(event_b)):
            push_error("Failed requirement (original line 17): director.register_event(event_b)")
            quit(1)
            return
        if not (not director.register_event(event_a)):
            push_error("Failed requirement (original line 18): not director.register_event(event_a)")
            quit(1)
            return
    for tick in range(10):
        var first := a.advance_to(tick, {"congestion": 2})
        var second := b.advance_to(tick, {"congestion": 2})
        if not (first == second):
            push_error("Failed requirement (original line 22): first == second")
            quit(1)
            return
        if not (a.snapshot() == b.snapshot()):
            push_error("Failed requirement (original line 23): a.snapshot() == b.snapshot()")
            quit(1)
            return
        if not (a.active.size() <= 1):
            push_error("Failed requirement (original line 24): a.active.size() <= 1")
            quit(1)
            return
        if not (a.budget >= 1):
            push_error("Failed requirement (original line 25): a.budget >= 1")
            quit(1)
            return
    if not (not a.advance_to(2, {"congestion": 2})["ok"]):
        push_error("Failed requirement (original line 26): not a.advance_to(2, {\"congestion\": 2})[\"ok\"]")
        quit(1)
        return
    var gated := Director.new()
    if not (gated.configure(7, 2, 1)):
        push_error("Failed requirement (original line 28): gated.configure(7, 2, 1)")
        quit(1)
        return
    if not (gated.register_event({"id": "expensive", "cost": 3, "cooldown": 1, "duration": 2, "tags": [], "conditions": {}})):
        push_error("Failed requirement (original line 29): gated.register_event({\"id\": \"expensive\", \"cost\": 3, \"cooldown\": 1, \"duration\": 2, \"tags\": [], \"conditions\": {}})")
        quit(1)
        return
    if not (gated.advance_to(0, {})["started"] == ""):
        push_error("Failed requirement (original line 30): gated.advance_to(0, {})[\"started\"] == \"\"")
        quit(1)
        return
    print("CIVIC_CHAOS_EVENT_DIRECTOR_PASS")
    quit(0)
