extends SceneTree

const Navigator = preload("res://scripts/npc/pedestrian_navigator.gd")
const Reservations = preload("res://scripts/traffic/intersection_reservations.gd")

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var manager := Reservations.new()
    var path := PackedVector3Array([Vector3.ZERO, Vector3(2, 0, 0), Vector3(4, 0, 0)])
    var pedestrian := Navigator.new()
    root.add_child(pedestrian)
    if not (pedestrian.configure(1, path, 1, manager)):
        push_error("Failed requirement (original line 14): pedestrian.configure(1, path, 1, manager)")
        quit(1)
        return
    for tick in range(1, 50):
        manager.advance_to(tick)
        pedestrian.advance_fixed(tick, 0.05, false, true)
    if not (pedestrian.state_name() == "waiting"):
        push_error("Failed requirement (original line 18): pedestrian.state_name() == \"waiting\"")
        quit(1)
        return
    pedestrian.advance_fixed(50, 0.05, true, false)
    if not (pedestrian.state_name() == "waiting"):
        push_error("Failed requirement (original line 20): pedestrian.state_name() == \"waiting\"")
        quit(1)
        return
    var vehicle_slot := manager.request(2, PackedStringArray(["crosswalk"]), 50, 100)
    if not (vehicle_slot["granted"]):
        push_error("Failed requirement (original line 22): vehicle_slot[\"granted\"]")
        quit(1)
        return
    manager.advance_to(50)
    if not (manager.occupy(2, "crosswalk")):
        push_error("Failed requirement (original line 24): manager.occupy(2, \"crosswalk\")")
        quit(1)
        return
    pedestrian.advance_fixed(50, 0.05, true, true)
    if not (pedestrian.state_name() == "waiting"):
        push_error("Failed requirement (original line 26): pedestrian.state_name() == \"waiting\"")
        quit(1)
        return
    if not (manager.release(2, "crosswalk")):
        push_error("Failed requirement (original line 27): manager.release(2, \"crosswalk\")")
        quit(1)
        return
    manager.cancel(2)
    manager.advance_to(51)
    pedestrian.advance_fixed(51, 0.05, true, true)
    if not (pedestrian.state_name() == "crossing"):
        push_error("Failed requirement (original line 31): pedestrian.state_name() == \"crossing\"")
        quit(1)
        return
    if not (manager.occupant("crosswalk") == 1):
        push_error("Failed requirement (original line 32): manager.occupant(\"crosswalk\") == 1")
        quit(1)
        return
    for tick in range(52, 100):
        manager.advance_to(tick)
        pedestrian.advance_fixed(tick, 0.05, false, false)
    if not (pedestrian.state_name() == "complete"):
        push_error("Failed requirement (original line 36): pedestrian.state_name() == \"complete\"")
        quit(1)
        return
    if not (manager.occupant("crosswalk") == -1):
        push_error("Failed requirement (original line 37): manager.occupant(\"crosswalk\") == -1")
        quit(1)
        return
    var invalid := Navigator.new()
    root.add_child(invalid)
    if not (not invalid.configure(3, PackedVector3Array([Vector3.ZERO]), 0, manager)):
        push_error("Failed requirement (original line 40): not invalid.configure(3, PackedVector3Array([Vector3.ZERO]), 0, manager)")
        quit(1)
        return
    if not (invalid.state_name() == "blocked"):
        push_error("Failed requirement (original line 41): invalid.state_name() == \"blocked\"")
        quit(1)
        return
    print("CIVIC_CHAOS_PEDESTRIAN_PASS")
    quit(0)
