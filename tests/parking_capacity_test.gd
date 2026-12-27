extends SceneTree

const Incidents = preload("res://scripts/civic/incident_manager.gd")
const Parking = preload("res://scripts/civic/parking_capacity.gd")

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var manager := Incidents.new()
    var parking := Parking.new()
    if not (parking.configure(manager)):
        push_error("Failed requirement (original line 12): parking.configure(manager)")
        quit(1)
        return
    if not (parking.register_lane(1, 4)):
        push_error("Failed requirement (original line 13): parking.register_lane(1, 4)")
        quit(1)
        return
    if not (parking.register_lane(2, 4)):
        push_error("Failed requirement (original line 14): parking.register_lane(2, 4)")
        quit(1)
        return
    if not (parking.park_illegally(1, 77, 0.75, 0)):
        push_error("Failed requirement (original line 15): parking.park_illegally(1, 77, 0.75, 0)")
        quit(1)
        return
    if not (not parking.park_illegally(1, 78, 0.5, 0)):
        push_error("Failed requirement (original line 16): not parking.park_illegally(1, 78, 0.5, 0)")
        quit(1)
        return
    for tick in range(1, 6):
        if not (parking.advance_to(tick, {1: 3, 2: 3})):
            push_error("Failed requirement (original line 18): parking.advance_to(tick, {1: 3, 2: 3})")
            quit(1)
            return
    if not (parking.lane_metrics(1)["queue"] == 10):
        push_error("Failed requirement (original line 19): parking.lane_metrics(1)[\"queue\"] == 10")
        quit(1)
        return
    if not (parking.lane_metrics(2)["queue"] == 0):
        push_error("Failed requirement (original line 20): parking.lane_metrics(2)[\"queue\"] == 0")
        quit(1)
        return
    if not (parking.remove_obstruction(1, 6)):
        push_error("Failed requirement (original line 21): parking.remove_obstruction(1, 6)")
        quit(1)
        return
    for tick in range(7, 12):
        if not (parking.advance_to(tick, {1: 0, 2: 0})):
            push_error("Failed requirement (original line 23): parking.advance_to(tick, {1: 0, 2: 0})")
            quit(1)
            return
    if not (parking.lane_metrics(1)["queue"] == 0):
        push_error("Failed requirement (original line 24): parking.lane_metrics(1)[\"queue\"] == 0")
        quit(1)
        return
    if not (parking.resolve(1, 12)):
        push_error("Failed requirement (original line 25): parking.resolve(1, 12)")
        quit(1)
        return
    if not (parking.advance_to(12, {})):
        push_error("Failed requirement (original line 26): parking.advance_to(12, {})")
        quit(1)
        return
    if not (not parking.advance_to(12, {})):
        push_error("Failed requirement (original line 27): not parking.advance_to(12, {})")
        quit(1)
        return
    print("CIVIC_CHAOS_PARKING_PASS")
    quit(0)
