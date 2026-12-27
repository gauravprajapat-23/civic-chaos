extends SceneTree

const Detector = preload("res://scripts/traffic/deadlock_detector.gd")

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var detector := Detector.new()
    if not (not detector.observe(1, -1, 0, "signal")):
        push_error("Failed requirement (original line 10): not detector.observe(1, -1, 0, \"signal\")")
        quit(1)
        return
    if not (detector.detect_cycles().is_empty()):
        push_error("Failed requirement (original line 11): detector.detect_cycles().is_empty()")
        quit(1)
        return
    if not (detector.observe(1, 2, 0)):
        push_error("Failed requirement (original line 12): detector.observe(1, 2, 0)")
        quit(1)
        return
    if not (detector.observe(2, 3, 0)):
        push_error("Failed requirement (original line 13): detector.observe(2, 3, 0)")
        quit(1)
        return
    if not (detector.detect_cycles().is_empty()):
        push_error("Failed requirement (original line 14): detector.detect_cycles().is_empty()")
        quit(1)
        return
    if not (detector.observe(3, 1, 0)):
        push_error("Failed requirement (original line 15): detector.observe(3, 1, 0)")
        quit(1)
        return
    if not (detector.detect_cycles().is_empty()):
        push_error("Failed requirement (original line 16): detector.detect_cycles().is_empty()")
        quit(1)
        return
    if not (detector.advance_to(19)):
        push_error("Failed requirement (original line 17): detector.advance_to(19)")
        quit(1)
        return
    if not (detector.detect_cycles().is_empty()):
        push_error("Failed requirement (original line 18): detector.detect_cycles().is_empty()")
        quit(1)
        return
    if not (detector.advance_to(20)):
        push_error("Failed requirement (original line 19): detector.advance_to(20)")
        quit(1)
        return
    var cycles := detector.detect_cycles()
    if not (cycles.size() == 1):
        push_error("Failed requirement (original line 21): cycles.size() == 1")
        quit(1)
        return
    if not (cycles[0] == PackedInt32Array([1, 2, 3])):
        push_error("Failed requirement (original line 22): cycles[0] == PackedInt32Array([1, 2, 3])")
        quit(1)
        return
    detector.clear_wait(3)
    if not (detector.detect_cycles().is_empty()):
        push_error("Failed requirement (original line 24): detector.detect_cycles().is_empty()")
        quit(1)
        return
    if not (detector.observe(3, 1, 21)):
        push_error("Failed requirement (original line 25): detector.observe(3, 1, 21)")
        quit(1)
        return
    if not (detector.advance_to(40)):
        push_error("Failed requirement (original line 26): detector.advance_to(40)")
        quit(1)
        return
    if not (detector.detect_cycles().is_empty()):
        push_error("Failed requirement (original line 27): detector.detect_cycles().is_empty()")
        quit(1)
        return
    if not (detector.advance_to(41)):
        push_error("Failed requirement (original line 28): detector.advance_to(41)")
        quit(1)
        return
    if not (detector.detect_cycles().size() == 1):
        push_error("Failed requirement (original line 29): detector.detect_cycles().size() == 1")
        quit(1)
        return
    detector.clear_wait(1)
    if not (detector.detect_cycles().is_empty()):
        push_error("Failed requirement (original line 31): detector.detect_cycles().is_empty()")
        quit(1)
        return
    print("CIVIC_CHAOS_DEADLOCK_PASS")
    quit(0)
