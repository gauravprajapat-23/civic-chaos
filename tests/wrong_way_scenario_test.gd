extends SceneTree

const Builder = preload("res://scripts/world/junction_builder.gd")
const Router = preload("res://scripts/traffic/lane_router.gd")
const Reservations = preload("res://scripts/traffic/intersection_reservations.gd")
const Incidents = preload("res://scripts/civic/incident_manager.gd")
const Scenario = preload("res://scripts/civic/wrong_way_scenario.gd")

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var graph := Builder.make_test_graph()
    var slots := Reservations.new()
    var incidents := Incidents.new()
    var scenario := Scenario.new()
    if not (scenario.configure(graph, slots, incidents, 1, 99)):
        push_error("Failed requirement (original line 17): scenario.configure(graph, slots, incidents, 1, 99)")
        quit(1)
        return
    if not (graph.validate().is_empty()):
        push_error("Failed requirement (original line 18): graph.validate().is_empty()")
        quit(1)
        return
    if not (not graph.outgoing_legal_lanes(1, 1).has(99)):
        push_error("Failed requirement (original line 19): not graph.outgoing_legal_lanes(1, 1).has(99)")
        quit(1)
        return
    var router := Router.new(graph)
    if not (not router.find_route(1, 99, 1)["ok"]):
        push_error("Failed requirement (original line 21): not router.find_route(1, 99, 1)[\"ok\"]")
        quit(1)
        return
    if not (scenario.enter_violation(5, 1)):
        push_error("Failed requirement (original line 22): scenario.enter_violation(5, 1)")
        quit(1)
        return
    if not (not scenario.enter_violation(6, 1)):
        push_error("Failed requirement (original line 23): not scenario.enter_violation(6, 1)")
        quit(1)
        return
    if not (slots.active_reservation_count() == 0):
        push_error("Failed requirement (original line 24): slots.active_reservation_count() == 0")
        quit(1)
        return
    for tick in range(2, 7):
        if not (scenario.advance_to(tick, 2)):
            push_error("Failed requirement (original line 26): scenario.advance_to(tick, 2)")
            quit(1)
            return
    if not (scenario.metrics()["queue"] == 10):
        push_error("Failed requirement (original line 27): scenario.metrics()[\"queue\"] == 10")
        quit(1)
        return
    if not (scenario.intervene(7)):
        push_error("Failed requirement (original line 28): scenario.intervene(7)")
        quit(1)
        return
    for tick in range(8, 13):
        if not (scenario.advance_to(tick, 2)):
            push_error("Failed requirement (original line 30): scenario.advance_to(tick, 2)")
            quit(1)
            return
    if not (scenario.metrics()["queue"] == 0):
        push_error("Failed requirement (original line 31): scenario.metrics()[\"queue\"] == 0")
        quit(1)
        return
    if not (scenario.resolve(13)):
        push_error("Failed requirement (original line 32): scenario.resolve(13)")
        quit(1)
        return
    if not (incidents.incidents[scenario.incident_id]["state"] == "resolved"):
        push_error("Failed requirement (original line 33): incidents.incidents[scenario.incident_id][\"state\"] == \"resolved\"")
        quit(1)
        return
    if not (not scenario.enter_violation(-1, 14)):
        push_error("Failed requirement (original line 34): not scenario.enter_violation(-1, 14)")
        quit(1)
        return
    print("CIVIC_CHAOS_WRONG_WAY_PASS")
    quit(0)
