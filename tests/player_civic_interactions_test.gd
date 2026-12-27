extends SceneTree

const Incidents = preload("res://scripts/civic/incident_manager.gd")
const Missions = preload("res://scripts/civic/mission_manager.gd")
const Service = preload("res://scripts/player/civic_interaction_service.gd")

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var incidents := Incidents.new()
    var service := Service.new()
    if not (service.configure(incidents, Missions.new())):
        push_error("Failed requirement (original line 13): service.configure(incidents, Missions.new())")
        quit(1)
        return
    var id: int = incidents.create_incident("litter", 1, 0, "market")["id"]
    if not (not service.inspect(id, 4.0)["ok"]):
        push_error("Failed requirement (original line 15): not service.inspect(id, 4.0)[\"ok\"]")
        quit(1)
        return
    if not (service.inspect(id, 2.0)["ok"]):
        push_error("Failed requirement (original line 16): service.inspect(id, 2.0)[\"ok\"]")
        quit(1)
        return
    if not (not service.begin_action(1, id, "report", 2.0, PackedStringArray(["resolve"]))):
        push_error("Failed requirement (original line 17): not service.begin_action(1, id, \"report\", 2.0, PackedStringArray([\"resolve\"]))")
        quit(1)
        return
    if not (service.begin_action(1, id, "report", 2.0, PackedStringArray(["report"]))):
        push_error("Failed requirement (original line 18): service.begin_action(1, id, \"report\", 2.0, PackedStringArray([\"report\"]))")
        quit(1)
        return
    if not (service.cancel(1)):
        push_error("Failed requirement (original line 19): service.cancel(1)")
        quit(1)
        return
    if not (not service.confirm(1, 1, 2.0, PackedStringArray(["report"]))["ok"]):
        push_error("Failed requirement (original line 20): not service.confirm(1, 1, 2.0, PackedStringArray([\"report\"]))[\"ok\"]")
        quit(1)
        return
    if not (service.begin_action(1, id, "report", 2.0, PackedStringArray(["report"]))):
        push_error("Failed requirement (original line 21): service.begin_action(1, id, \"report\", 2.0, PackedStringArray([\"report\"]))")
        quit(1)
        return
    if not (not service.confirm(1, 1, 4.0, PackedStringArray(["report"]))["ok"]):
        push_error("Failed requirement (original line 22): not service.confirm(1, 1, 4.0, PackedStringArray([\"report\"]))[\"ok\"]")
        quit(1)
        return
    if not (incidents.incidents[id]["state"] == "active"):
        push_error("Failed requirement (original line 23): incidents.incidents[id][\"state\"] == \"active\"")
        quit(1)
        return
    if not (service.begin_action(1, id, "report", 2.0, PackedStringArray(["report"]))):
        push_error("Failed requirement (original line 24): service.begin_action(1, id, \"report\", 2.0, PackedStringArray([\"report\"]))")
        quit(1)
        return
    if not (service.confirm(1, 1, 2.0, PackedStringArray(["report"]))["ok"]):
        push_error("Failed requirement (original line 25): service.confirm(1, 1, 2.0, PackedStringArray([\"report\"]))[\"ok\"]")
        quit(1)
        return
    if not (incidents.transition(id, "intervention", 2, "marshal")):
        push_error("Failed requirement (original line 26): incidents.transition(id, \"intervention\", 2, \"marshal\")")
        quit(1)
        return
    if not (service.begin_action(1, id, "resolve", 2.0, PackedStringArray(["resolve"]))):
        push_error("Failed requirement (original line 27): service.begin_action(1, id, \"resolve\", 2.0, PackedStringArray([\"resolve\"]))")
        quit(1)
        return
    if not (service.confirm(1, 3, 2.0, PackedStringArray(["resolve"]))["ok"]):
        push_error("Failed requirement (original line 28): service.confirm(1, 3, 2.0, PackedStringArray([\"resolve\"]))[\"ok\"]")
        quit(1)
        return
    if not (incidents.incidents[id]["state"] == "resolved"):
        push_error("Failed requirement (original line 29): incidents.incidents[id][\"state\"] == \"resolved\"")
        quit(1)
        return
    print("CIVIC_CHAOS_PLAYER_INTERACTIONS_PASS")
    quit(0)
