extends SceneTree

const HUD = preload("res://scripts/ui/civic_status_hud.gd")

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var hud := HUD.new()
    root.add_child(hud)
    await process_frame
    if not (hud.traffic_label.text.contains("No live data")):
        push_error("Failed requirement (original line 12): hud.traffic_label.text.contains(\"No live data\")")
        quit(1)
        return
    if not (hud.reputation_label.text.contains("--")):
        push_error("Failed requirement (original line 13): hud.reputation_label.text.contains(\"--\")")
        quit(1)
        return
    if not (hud.dimensions_label.text.contains("No civic metrics")):
        push_error("Failed requirement (original line 14): hud.dimensions_label.text.contains(\"No civic metrics\")")
        quit(1)
        return
    var mission := {"id": "wrong_way_disaster", "state": "active", "objectives": [{"event": "report", "target": 1}], "progress": {"report": 0}}
    hud.render_state({"mission": mission, "incidents": 1, "reputation": 610, "scores": {"safety": 540, "efficiency": 620, "trust": 570, "cooperation": 710}, "traffic": {"active": 8, "queue": 3, "completed": 4}, "feedback": "Incident reported"})
    if not (hud.mission_label.text.contains("report 0/1")):
        push_error("Failed requirement (original line 17): hud.mission_label.text.contains(\"report 0/1\")")
        quit(1)
        return
    if not (hud.traffic_label.text.contains("Queued 3")):
        push_error("Failed requirement (original line 18): hud.traffic_label.text.contains(\"Queued 3\")")
        quit(1)
        return
    if not (hud.incidents_label.text.contains("1")):
        push_error("Failed requirement (original line 19): hud.incidents_label.text.contains(\"1\")")
        quit(1)
        return
    if not (hud.reputation_label.text.contains("610")):
        push_error("Failed requirement (original line 20): hud.reputation_label.text.contains(\"610\")")
        quit(1)
        return
    if not (hud.dimensions_label.text.contains("Flow 620")):
        push_error("Failed requirement (original line 21): hud.dimensions_label.text.contains(\"Flow 620\")")
        quit(1)
        return
    if not (hud.dimensions_label.text.contains("Cooperation 710")):
        push_error("Failed requirement (original line 22): hud.dimensions_label.text.contains(\"Cooperation 710\")")
        quit(1)
        return
    if not (hud.current_state()["scores"]["trust"] == 570):
        push_error("Failed requirement (original line 23): hud.current_state()[\"scores\"][\"trust\"] == 570")
        quit(1)
        return
    if not (hud.feedback_label.text == "Incident reported"):
        push_error("Failed requirement (original line 24): hud.feedback_label.text == \"Incident reported\"")
        quit(1)
        return
    if not (hud.current_state()["mission"]["id"] == "wrong_way_disaster"):
        push_error("Failed requirement (original line 25): hud.current_state()[\"mission\"][\"id\"] == \"wrong_way_disaster\"")
        quit(1)
        return
    hud.visible = false
    if not (not hud.visible):
        push_error("Failed requirement (original line 27): not hud.visible")
        quit(1)
        return
    hud.visible = true
    if not (hud.visible):
        push_error("Failed requirement (original line 29): hud.visible")
        quit(1)
        return
    hud.queue_free()
    print("CIVIC_CHAOS_HUD_PASS")
    quit(0)
