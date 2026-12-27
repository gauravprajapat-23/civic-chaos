extends SceneTree

const Feedback = preload("res://scripts/npc/agent_feedback.gd")

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var agent := Feedback.new()
    root.add_child(agent)
    await process_frame
    if not (agent.state == "idle"):
        push_error("Failed requirement (original line 12): agent.state == \"idle\"")
        quit(1)
        return
    if not (not agent.set_state("teleport")):
        push_error("Failed requirement (original line 13): not agent.set_state(\"teleport\")")
        quit(1)
        return
    agent.observe_vehicle(5.0, true)
    if not (agent.state == "moving"):
        push_error("Failed requirement (original line 15): agent.state == \"moving\"")
        quit(1)
        return
    agent.observe_vehicle(3.0, true)
    if not (agent.state == "braking"):
        push_error("Failed requirement (original line 17): agent.state == \"braking\"")
        quit(1)
        return
    agent.observe_vehicle(0.0, true)
    if not (agent.state == "stopped"):
        push_error("Failed requirement (original line 19): agent.state == \"stopped\"")
        quit(1)
        return
    agent.observe_vehicle(0.0, true, true)
    if not (agent.state == "alert"):
        push_error("Failed requirement (original line 21): agent.state == \"alert\"")
        quit(1)
        return
    agent.observe_vehicle(0.0, false)
    if not (agent.state == "completed"):
        push_error("Failed requirement (original line 23): agent.state == \"completed\"")
        quit(1)
        return
    if not (agent.cue_label.text.is_empty()):
        push_error("Failed requirement (original line 24): agent.cue_label.text.is_empty()")
        quit(1)
        return
    if not (agent.audio != null):
        push_error("Failed requirement (original line 25): agent.audio != null")
        quit(1)
        return
    agent.queue_free()
    print("CIVIC_CHAOS_AGENT_FEEDBACK_PASS")
    quit(0)
