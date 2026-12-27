extends SceneTree

const Builder = preload("res://scripts/world/junction_builder.gd")
const Agent = preload("res://scripts/traffic/vehicle_agent.gd")
const Profile = preload("res://scripts/traffic/vehicle_profile.gd")
const Manager = preload("res://scripts/traffic/intersection_reservations.gd")
const Behavior = preload("res://scripts/traffic/vehicle_behavior.gd")

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var graph := Builder.make_test_graph()
    var manager := Manager.new()
    var agent := Agent.new()
    root.add_child(agent)
    if not agent.configure(graph, PackedInt32Array([1, 4]), Profile.new()):
        _fail("vehicle setup failed")
        return
    var behavior := Behavior.new()
    if not (behavior.configure(agent, manager, 1)):
        push_error("Failed requirement (original line 21): behavior.configure(agent, manager, 1)")
        quit(1)
        return
    behavior.advance_fixed(1, 0.05, false)
    if not (behavior.state_name() == "approach"):
        push_error("Failed requirement (original line 23): behavior.state_name() == \"approach\"")
        quit(1)
        return
    var length: float = graph.get_lane(1).length_m()
    agent.lane_distance_m = length - 2.0
    behavior.advance_fixed(2, 0.05, false)
    if not (behavior.state_name() == "waiting"):
        push_error("Failed requirement (original line 27): behavior.state_name() == \"waiting\"")
        quit(1)
        return
    if not (agent.stop_requested):
        push_error("Failed requirement (original line 28): agent.stop_requested")
        quit(1)
        return
    manager.advance_to(3)
    behavior.advance_fixed(3, 0.05, true)
    if not (behavior.state_name() == "crossing"):
        push_error("Failed requirement (original line 31): behavior.state_name() == \"crossing\"")
        quit(1)
        return
    if not (manager.occupant("center") == 1):
        push_error("Failed requirement (original line 32): manager.occupant(\"center\") == 1")
        quit(1)
        return
    var other := Agent.new()
    root.add_child(other)
    if not (other.configure(graph, PackedInt32Array([3, 6]), Profile.new())):
        push_error("Failed requirement (original line 35): other.configure(graph, PackedInt32Array([3, 6]), Profile.new())")
        quit(1)
        return
    var competitor := Behavior.new()
    if not (competitor.configure(other, manager, 2)):
        push_error("Failed requirement (original line 37): competitor.configure(other, manager, 2)")
        quit(1)
        return
    other.lane_distance_m = graph.get_lane(3).length_m() - 2.0
    competitor.advance_fixed(3, 0.05, true)
    if not (competitor.state_name() == "waiting"):
        push_error("Failed requirement (original line 40): competitor.state_name() == \"waiting\"")
        quit(1)
        return
    if not (other.stop_requested):
        push_error("Failed requirement (original line 41): other.stop_requested")
        quit(1)
        return
    agent.current_route_index = 1
    behavior.advance_fixed(4, 0.05, true)
    if not (manager.occupant("center") == -1):
        push_error("Failed requirement (original line 44): manager.occupant(\"center\") == -1")
        quit(1)
        return
    manager.advance_to(5)
    competitor.advance_fixed(5, 0.05, true)
    if not (competitor.state_name() == "crossing"):
        push_error("Failed requirement (original line 47): competitor.state_name() == \"crossing\"")
        quit(1)
        return
    competitor.interrupt("emergency")
    if not (competitor.state_name() == "recovery"):
        push_error("Failed requirement (original line 49): competitor.state_name() == \"recovery\"")
        quit(1)
        return
    if not (manager.occupant("center") == -1):
        push_error("Failed requirement (original line 50): manager.occupant(\"center\") == -1")
        quit(1)
        return
    var invalid := Behavior.new()
    if not (invalid.configure(other, manager, 3)):
        push_error("Failed requirement (original line 52): invalid.configure(other, manager, 3)")
        quit(1)
        return
    other.route = PackedInt32Array()
    invalid.advance_fixed(6, 0.05, true)
    if not (invalid.state_name() == "recovery"):
        push_error("Failed requirement (original line 55): invalid.state_name() == \"recovery\"")
        quit(1)
        return
    print("CIVIC_CHAOS_VEHICLE_BEHAVIOR_PASS")
    quit(0)

func _fail(message: String) -> void:
    push_error(message)
    quit(1)
