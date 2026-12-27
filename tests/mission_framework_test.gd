extends SceneTree

const Missions = preload("res://scripts/civic/mission_manager.gd")
const SaveRepo = preload("res://scripts/core/save_repository.gd")

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var m := Missions.new()
    if not (m.register_mission({"id": "clean_market", "reward": 50, "objectives": [{"event": "pickup_litter", "target": 2}, {"event": "report_dumping", "target": 1}]})):
        push_error("Failed requirement (original line 11): m.register_mission({\"id\": \"clean_market\", \"reward\": 50, \"objectives\": [{\"event\": \"pickup_litter\", \"target\": 2}, {\"event\": \"report_dumping\", \"target\": 1}]})")
        quit(1)
        return
    if not (not m.register_mission({"id": "clean_market", "objectives": [{"event": "x", "target": 1}]})):
        push_error("Failed requirement (original line 12): not m.register_mission({\"id\": \"clean_market\", \"objectives\": [{\"event\": \"x\", \"target\": 1}]})")
        quit(1)
        return
    if not (m.start("clean_market")):
        push_error("Failed requirement (original line 13): m.start(\"clean_market\")")
        quit(1)
        return
    if not (not m.start("clean_market")):
        push_error("Failed requirement (original line 14): not m.start(\"clean_market\")")
        quit(1)
        return
    if not (m.record_event("clean_market", "pickup_litter")):
        push_error("Failed requirement (original line 15): m.record_event(\"clean_market\", \"pickup_litter\")")
        quit(1)
        return
    if not (m.record_event("clean_market", "pickup_litter")):
        push_error("Failed requirement (original line 16): m.record_event(\"clean_market\", \"pickup_litter\")")
        quit(1)
        return
    if not (m.missions["clean_market"]["state"] == "active"):
        push_error("Failed requirement (original line 17): m.missions[\"clean_market\"][\"state\"] == \"active\"")
        quit(1)
        return
    if not (m.record_event("clean_market", "report_dumping")):
        push_error("Failed requirement (original line 18): m.record_event(\"clean_market\", \"report_dumping\")")
        quit(1)
        return
    if not (m.missions["clean_market"]["state"] == "completed"):
        push_error("Failed requirement (original line 19): m.missions[\"clean_market\"][\"state\"] == \"completed\"")
        quit(1)
        return
    if not (m.claim_reward("clean_market") == 50):
        push_error("Failed requirement (original line 20): m.claim_reward(\"clean_market\") == 50")
        quit(1)
        return
    if not (m.claim_reward("clean_market") == 0):
        push_error("Failed requirement (original line 21): m.claim_reward(\"clean_market\") == 0")
        quit(1)
        return
    if not (not m.record_event("clean_market", "pickup_litter")):
        push_error("Failed requirement (original line 22): not m.record_event(\"clean_market\", \"pickup_litter\")")
        quit(1)
        return
    var loaded := Missions.new()
    if not (loaded.restore(m.snapshot())):
        push_error("Failed requirement (original line 24): loaded.restore(m.snapshot())")
        quit(1)
        return
    if not (loaded.snapshot() == m.snapshot()):
        push_error("Failed requirement (original line 25): loaded.snapshot() == m.snapshot()")
        quit(1)
        return
    if not (loaded.claim_reward("clean_market") == 0):
        push_error("Failed requirement (original line 26): loaded.claim_reward(\"clean_market\") == 0")
        quit(1)
        return
    if not (loaded.register_mission({"id": "timed", "objectives": [{"event": "arrive", "target": 1}]})):
        push_error("Failed requirement (original line 27): loaded.register_mission({\"id\": \"timed\", \"objectives\": [{\"event\": \"arrive\", \"target\": 1}]})")
        quit(1)
        return
    if not (loaded.start("timed")):
        push_error("Failed requirement (original line 28): loaded.start(\"timed\")")
        quit(1)
        return
    if not (loaded.fail("timed")):
        push_error("Failed requirement (original line 29): loaded.fail(\"timed\")")
        quit(1)
        return
    if not (not loaded.record_event("timed", "arrive")):
        push_error("Failed requirement (original line 30): not loaded.record_event(\"timed\", \"arrive\")")
        quit(1)
        return
    var path := "user://cc025_mission_test.json"
    var payload := {"player": {"x": 0.0, "y": 0.0, "z": 0.0, "yaw": 0.0}, "missions": m.snapshot()}
    if not (SaveRepo.write_save(payload, path)):
        push_error("Failed requirement (original line 33): SaveRepo.write_save(payload, path)")
        quit(1)
        return
    var restored := SaveRepo.read_save(path)
    if not (restored.has("missions")):
        push_error("Failed requirement (original line 35): restored.has(\"missions\")")
        quit(1)
        return
    var disk := Missions.new()
    if not (disk.restore(restored["missions"])):
        push_error("Failed requirement (original line 37): disk.restore(restored[\"missions\"])")
        quit(1)
        return
    if not (disk.claim_reward("clean_market") == 0):
        push_error("Failed requirement (original line 38): disk.claim_reward(\"clean_market\") == 0")
        quit(1)
        return
    DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
    print("CIVIC_CHAOS_MISSIONS_PASS")
    quit(0)
