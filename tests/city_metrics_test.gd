extends SceneTree

const Metrics = preload("res://scripts/civic/city_metrics.gd")
const Missions = preload("res://scripts/civic/mission_manager.gd")

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var city := Metrics.new()
    if not (city.reputation() == 500):
        push_error("Failed requirement (original line 11): city.reputation() == 500")
        quit(1)
        return
    if not (city.apply_outcome("incident:1:resolved", 1, {"safety": 20, "trust": 10}, "incident_resolved")):
        push_error("Failed requirement (original line 12): city.apply_outcome(\"incident:1:resolved\", 1, {\"safety\": 20, \"trust\": 10}, \"incident_resolved\")")
        quit(1)
        return
    if not (not city.apply_outcome("incident:1:resolved", 1, {"safety": 20}, "duplicate")):
        push_error("Failed requirement (original line 13): not city.apply_outcome(\"incident:1:resolved\", 1, {\"safety\": 20}, \"duplicate\")")
        quit(1)
        return
    if not (city.scores["safety"] == 520):
        push_error("Failed requirement (original line 14): city.scores[\"safety\"] == 520")
        quit(1)
        return
    if not (not city.apply_outcome("bad", 2, {"trust": 101}, "too_large")):
        push_error("Failed requirement (original line 15): not city.apply_outcome(\"bad\", 2, {\"trust\": 101}, \"too_large\")")
        quit(1)
        return
    if not (not city.apply_outcome("unknown", 2, {"money": 10}, "invalid_dimension")):
        push_error("Failed requirement (original line 16): not city.apply_outcome(\"unknown\", 2, {\"money\": 10}, \"invalid_dimension\")")
        quit(1)
        return
    for tick in range(2, 9):
        if not (city.apply_outcome("penalty:%d" % tick, tick, {"efficiency": -100}, "traffic_jam")):
            push_error("Failed requirement (original line 18): city.apply_outcome(\"penalty:%d\" % tick, tick, {\"efficiency\": -100}, \"traffic_jam\")")
            quit(1)
            return
    if not (city.scores["efficiency"] == 0):
        push_error("Failed requirement (original line 19): city.scores[\"efficiency\"] == 0")
        quit(1)
        return
    var snapshot := city.snapshot()
    var loaded := Metrics.new()
    if not (loaded.restore(snapshot)):
        push_error("Failed requirement (original line 22): loaded.restore(snapshot)")
        quit(1)
        return
    if not (loaded.snapshot() == snapshot):
        push_error("Failed requirement (original line 23): loaded.snapshot() == snapshot")
        quit(1)
        return
    if not (not loaded.apply_outcome("incident:1:resolved", 9, {"safety": 20}, "duplicate_after_load")):
        push_error("Failed requirement (original line 24): not loaded.apply_outcome(\"incident:1:resolved\", 9, {\"safety\": 20}, \"duplicate_after_load\")")
        quit(1)
        return
    # JSON destroys Godot's typed-array metadata: restore must rebuild it.
    var json_history: Variant = JSON.parse_string(JSON.stringify(snapshot["history"]))
    var untyped_snapshot: Dictionary = snapshot.duplicate(true)
    untyped_snapshot["history"] = json_history
    var from_disk := Metrics.new()
    if not from_disk.restore(untyped_snapshot):
        push_error("JSON-decoded untyped civic history refused by restore")
        quit(1)
        return
    if from_disk.history.size() != city.history.size():
        push_error("Civic history entries lost after JSON round trip")
        quit(1)
        return
    if from_disk.apply_outcome("incident:1:resolved", 9, {"safety": 20}, "duplicate_after_json"):
        push_error("Duplicate civic outcome accepted after JSON round trip")
        quit(1)
        return
    var bad_history: Dictionary = untyped_snapshot.duplicate(true)
    bad_history["history"] = [{"id": "fake", "reason": "bad", "applied": {}}, 42]
    if from_disk.restore(bad_history):
        push_error("Malformed JSON audit history accepted")
        quit(1)
        return
    if from_disk.history.size() != city.history.size():
        push_error("Malformed history changed existing civic history")
        quit(1)
        return
    if not (not loaded.restore({"scores": {"safety": 9999}})):
        push_error("Failed requirement (original line 52): not loaded.restore({\"scores\": {\"safety\": 9999}})")
        quit(1)
        return
    var missions := Missions.new()
    if not (missions.register_mission({"id": "help", "reward": 40, "objectives": [{"event": "assist", "target": 1}]})):
        push_error("Failed requirement (original line 54): missions.register_mission({\"id\": \"help\", \"reward\": 40, \"objectives\": [{\"event\": \"assist\", \"target\": 1}]})")
        quit(1)
        return
    if not (missions.start("help")):
        push_error("Failed requirement (original line 55): missions.start(\"help\")")
        quit(1)
        return
    if not (missions.record_event("help", "assist")):
        push_error("Failed requirement (original line 56): missions.record_event(\"help\", \"assist\")")
        quit(1)
        return
    if not (missions.claim_reward("help") == 40):
        push_error("Failed requirement (original line 57): missions.claim_reward(\"help\") == 40")
        quit(1)
        return
    if not (missions.claim_reward("help") == 0):
        push_error("Failed requirement (original line 58): missions.claim_reward(\"help\") == 0")
        quit(1)
        return
    if not (city.apply_outcome("mission:help:reward", 9, {"cooperation": 25}, "mission_completed")):
        push_error("Failed requirement (original line 59): city.apply_outcome(\"mission:help:reward\", 9, {\"cooperation\": 25}, \"mission_completed\")")
        quit(1)
        return
    if not (not city.apply_outcome("mission:help:reward", 9, {"cooperation": 25}, "repeat_reward")):
        push_error("Failed requirement (original line 60): not city.apply_outcome(\"mission:help:reward\", 9, {\"cooperation\": 25}, \"repeat_reward\")")
        quit(1)
        return
    print("CIVIC_CHAOS_CITY_METRICS_PASS")
    quit(0)
