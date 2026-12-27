extends SceneTree
const Telemetry = preload("res://scripts/debug/debug_telemetry.gd")
const Overlay = preload("res://scripts/debug/debug_overlay.gd")

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var t := Telemetry.new()
    if not (t.record(1, {"active": 2}, {"vehicle_1": [1, 2]}, {"count": 1}, {"choice": "wait"}, {"cycles": []}, {"ai_ms": 0.5})):
        push_error("Failed requirement (original line 10): t.record(1, {\"active\": 2}, {\"vehicle_1\": [1, 2]}, {\"count\": 1}, {\"choice\": \"wait\"}, {\"cycles\": []}, {\"ai_ms\": 0.5})")
        quit(1)
        return
    if not (not t.record(1, {}, {}, {}, {}, {}, {})):
        push_error("Failed requirement (original line 11): not t.record(1, {}, {}, {}, {}, {}, {})")
        quit(1)
        return
    if not (not t.record(2, {"bad": Vector3.ONE}, {}, {}, {}, {}, {})):
        push_error("Failed requirement (original line 12): not t.record(2, {\"bad\": Vector3.ONE}, {}, {}, {}, {}, {})")
        quit(1)
        return
    if not (t.export_document()["schema_version"] == 1):
        push_error("Failed requirement (original line 13): t.export_document()[\"schema_version\"] == 1")
        quit(1)
        return
    if not (t.export_json("user://civic_debug_test.json")):
        push_error("Failed requirement (original line 14): t.export_json(\"user://civic_debug_test.json\")")
        quit(1)
        return
    var raw := FileAccess.get_file_as_string("user://civic_debug_test.json")
    var parsed: Variant = JSON.parse_string(raw)
    if not (parsed is Dictionary):
        push_error("Failed requirement (original line 17): parsed is Dictionary")
        quit(1)
        return
    if not (parsed["sample_count"] == 1):
        push_error("Failed requirement (original line 18): parsed[\"sample_count\"] == 1")
        quit(1)
        return
    var route_values: Array = parsed["samples"][0]["routes"]["vehicle_1"]
    if not (route_values.size() == 2):
        push_error("Failed requirement (original line 20): route_values.size() == 2")
        quit(1)
        return
    if not (int(route_values[0]) == 1 and int(route_values[1]) == 2):
        push_error("Failed requirement (original line 21): int(route_values[0]) == 1 and int(route_values[1]) == 2")
        quit(1)
        return
    var overlay := Overlay.new()
    root.add_child(overlay)
    await process_frame
    if not (not overlay.enabled):
        push_error("Failed requirement (original line 25): not overlay.enabled")
        quit(1)
        return
    overlay.set_enabled(true)
    if not (overlay.panel.visible):
        push_error("Failed requirement (original line 27): overlay.panel.visible")
        quit(1)
        return
    if not (overlay.record_snapshot(3, {"active": 1}, {}, {}, {}, {}, {})):
        push_error("Failed requirement (original line 28): overlay.record_snapshot(3, {\"active\": 1}, {}, {}, {}, {}, {})")
        quit(1)
        return
    if not (overlay.output.text.contains("Tick 3")):
        push_error("Failed requirement (original line 29): overlay.output.text.contains(\"Tick 3\")")
        quit(1)
        return
    overlay.set_enabled(false)
    if not (not overlay.panel.visible):
        push_error("Failed requirement (original line 31): not overlay.panel.visible")
        quit(1)
        return
    overlay.queue_free()
    print("CIVIC_CHAOS_DEBUG_TELEMETRY_PASS")
    quit(0)
