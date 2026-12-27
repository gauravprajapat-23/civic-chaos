extends SceneTree

const Manager = preload("res://scripts/civic/incident_manager.gd")

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var m := Manager.new()
    var first := m.create_incident("littering", 7, 1, "market")
    if not (first["ok"]):
        push_error("Failed requirement (original line 11): first[\"ok\"]")
        quit(1)
        return
    if not (not first["duplicate"]):
        push_error("Failed requirement (original line 12): not first[\"duplicate\"]")
        quit(1)
        return
    var duplicate := m.create_incident("littering", 7, 1, "market")
    if not (duplicate["duplicate"]):
        push_error("Failed requirement (original line 14): duplicate[\"duplicate\"]")
        quit(1)
        return
    if not (duplicate["id"] == first["id"]):
        push_error("Failed requirement (original line 15): duplicate[\"id\"] == first[\"id\"]")
        quit(1)
        return
    if not (not m.transition(first["id"], "resolved", 2, "unsupported")):
        push_error("Failed requirement (original line 16): not m.transition(first[\"id\"], \"resolved\", 2, \"unsupported\")")
        quit(1)
        return
    if not (m.transition(first["id"], "escalated", 2, "repeat_offense")):
        push_error("Failed requirement (original line 17): m.transition(first[\"id\"], \"escalated\", 2, \"repeat_offense\")")
        quit(1)
        return
    if not (m.transition(first["id"], "intervention", 3, "community_warning")):
        push_error("Failed requirement (original line 18): m.transition(first[\"id\"], \"intervention\", 3, \"community_warning\")")
        quit(1)
        return
    if not (m.transition(first["id"], "resolved", 4, "cleanup_completed")):
        push_error("Failed requirement (original line 19): m.transition(first[\"id\"], \"resolved\", 4, \"cleanup_completed\")")
        quit(1)
        return
    if not (not m.transition(first["id"], "active", 5, "invalid")):
        push_error("Failed requirement (original line 20): not m.transition(first[\"id\"], \"active\", 5, \"invalid\")")
        quit(1)
        return
    var next := m.create_incident("littering", 7, 5, "market")
    if not (next["id"] != first["id"]):
        push_error("Failed requirement (original line 22): next[\"id\"] != first[\"id\"]")
        quit(1)
        return
    var restored := Manager.from_json(m.to_json())
    if not (restored != null):
        push_error("Failed requirement (original line 24): restored != null")
        quit(1)
        return
    if not (restored.next_id == m.next_id):
        push_error("Failed requirement (original line 25): restored.next_id == m.next_id")
        quit(1)
        return
    if not (restored.current_tick == m.current_tick):
        push_error("Failed requirement (original line 26): restored.current_tick == m.current_tick")
        quit(1)
        return
    if not (restored.incidents.size() == m.incidents.size()):
        push_error("Failed requirement (original line 27): restored.incidents.size() == m.incidents.size()")
        quit(1)
        return
    for id in m.incidents:
        if not (restored.incidents.has(id)):
            push_error("Failed requirement (original line 29): restored.incidents.has(id)")
            quit(1)
            return
        var original_record: Dictionary = m.incidents[id]
        var restored_record: Dictionary = restored.incidents[id]
        if not (restored_record.keys().size() == original_record.keys().size()):
            push_error("Failed requirement (original line 32): restored_record.keys().size() == original_record.keys().size()")
            quit(1)
            return
        for key in original_record:
            if not (restored_record.has(key)):
                push_error("Failed requirement (original line 34): restored_record.has(key)")
                quit(1)
                return
            if original_record[key] is int:
                if not (int(restored_record[key]) == int(original_record[key])):
                    push_error("Failed requirement (original line 36): int(restored_record[key]) == int(original_record[key])")
                    quit(1)
                    return
            else:
                if not (restored_record[key] == original_record[key]):
                    push_error("Failed requirement (original line 38): restored_record[key] == original_record[key]")
                    quit(1)
                    return
    if not (restored.event_log.size() == m.event_log.size()):
        push_error("Failed requirement (original line 39): restored.event_log.size() == m.event_log.size()")
        quit(1)
        return
    for index in range(m.event_log.size()):
        var expected_event: Dictionary = m.event_log[index]
        var actual_event: Dictionary = restored.event_log[index]
        if not (actual_event.keys().size() == expected_event.keys().size()):
            push_error("Failed requirement (original line 43): actual_event.keys().size() == expected_event.keys().size()")
            quit(1)
            return
        for key in expected_event:
            if not (actual_event.has(key)):
                push_error("Failed requirement (original line 45): actual_event.has(key)")
                quit(1)
                return
            if expected_event[key] is int:
                if not (int(actual_event[key]) == int(expected_event[key])):
                    push_error("Failed requirement (original line 47): int(actual_event[key]) == int(expected_event[key])")
                    quit(1)
                    return
            else:
                if not (actual_event[key] == expected_event[key]):
                    push_error("Failed requirement (original line 49): actual_event[key] == expected_event[key]")
                    quit(1)
                    return
    if not (restored.event_log.size() == 5):
        push_error("Failed requirement (original line 50): restored.event_log.size() == 5")
        quit(1)
        return
    # Malformed and valid-but-wrong-type JSON must fail *quietly*: strict
    # headless tests treat Godot engine ERROR output as a real failure.
    if not (Manager.from_json("broken") == null):
        push_error("Failed requirement (original line 53): Manager.from_json(\"broken\") == null")
        quit(1)
        return
    if not (Manager.from_json("{bad") == null):
        push_error("Failed requirement (original line 54): Manager.from_json(\"{bad\") == null")
        quit(1)
        return
    if not (Manager.from_json("null") == null):
        push_error("Failed requirement (original line 55): Manager.from_json(\"null\") == null")
        quit(1)
        return
    print("CIVIC_CHAOS_INCIDENT_PASS")
    quit(0)
