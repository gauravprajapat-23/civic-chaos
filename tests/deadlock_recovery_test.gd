extends SceneTree

const Builder = preload("res://scripts/world/junction_builder.gd")
const Detector = preload("res://scripts/traffic/deadlock_detector.gd")
const Reservations = preload("res://scripts/traffic/intersection_reservations.gd")
const Router = preload("res://scripts/traffic/lane_router.gd")
const Recovery = preload("res://scripts/traffic/deadlock_recovery.gd")

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var graph := Builder.make_test_graph()
    var detector := Detector.new()
    var slots := Reservations.new()
    var recovery := Recovery.new()
    if not (recovery.configure(detector, slots, Router.new(graph))):
        push_error("Failed requirement (original line 17): recovery.configure(detector, slots, Router.new(graph))")
        quit(1)
        return
    if not (detector.observe(1, 2, 0)):
        push_error("Failed requirement (original line 18): detector.observe(1, 2, 0)")
        quit(1)
        return
    if not (detector.observe(2, 1, 0)):
        push_error("Failed requirement (original line 19): detector.observe(2, 1, 0)")
        quit(1)
        return
    if not (detector.advance_to(20)):
        push_error("Failed requirement (original line 20): detector.advance_to(20)")
        quit(1)
        return
    var cycles := detector.detect_cycles()
    if not (cycles.size() == 1):
        push_error("Failed requirement (original line 22): cycles.size() == 1")
        quit(1)
        return
    var result := recovery.plan_recovery(cycles[0], {1: 1, 2: 3}, {1: 4, 2: 6}, 1)
    if not (result["ok"]):
        push_error("Failed requirement (original line 24): result[\"ok\"]")
        quit(1)
        return
    if not (result["action"] == "replan"):
        push_error("Failed requirement (original line 25): result[\"action\"] == \"replan\"")
        quit(1)
        return
    if not (detector.detect_cycles().size() == 1):
        push_error("Failed requirement (original line 26): detector.detect_cycles().size() == 1")
        quit(1)
        return
    if not (slots.request(99, PackedStringArray(["center"]), 20, 40)["granted"]):
        push_error("Failed requirement (original line 27): slots.request(99, PackedStringArray([\"center\"]), 20, 40)[\"granted\"]")
        quit(1)
        return
    if not (slots.advance_to(20)):
        push_error("Failed requirement (original line 28): slots.advance_to(20)")
        quit(1)
        return
    if not (slots.occupy(99, "center")):
        push_error("Failed requirement (original line 29): slots.occupy(99, \"center\")")
        quit(1)
        return
    if not (not recovery.repair_stale_reservation(99, "center")):
        push_error("Failed requirement (original line 30): not recovery.repair_stale_reservation(99, \"center\")")
        quit(1)
        return
    if not (slots.occupant("center") == 99):
        push_error("Failed requirement (original line 31): slots.occupant(\"center\") == 99")
        quit(1)
        return
    if not (not slots.request(1, PackedStringArray(["center"]), 20, 30)["granted"]):
        push_error("Failed requirement (original line 32): not slots.request(1, PackedStringArray([\"center\"]), 20, 30)[\"granted\"]")
        quit(1)
        return
    if not (recovery.plan_recovery(cycles[0], {1: 1, 2: 3}, {1: 4, 2: 6}, 1, PackedInt32Array([4, 6]))["ok"] == false):
        push_error("Failed requirement (original line 33): recovery.plan_recovery(cycles[0], {1: 1, 2: 3}, {1: 4, 2: 6}, 1, PackedInt32Array([4, 6]))[\"ok\"] == false")
        quit(1)
        return
    recovery.acknowledge_recovery(1)
    if not (detector.detect_cycles().is_empty()):
        push_error("Failed requirement (original line 35): detector.detect_cycles().is_empty()")
        quit(1)
        return
    print("CIVIC_CHAOS_DEADLOCK_RECOVERY_PASS")
    quit(0)
