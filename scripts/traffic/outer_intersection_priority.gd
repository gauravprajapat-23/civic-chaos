class_name CivicOuterIntersectionPriority
extends RefCounted
## AUD2-MAP-02 — deterministic safety for noncentral city junctions.
## Pure fixed-tick policy: no reservations to desynchronise on F5/F9.
## A single vehicle may commit to a node's conflict zone at a time.
## Existing vehicle footprint sweeps still handle physical collision.
const LocalRules = preload("res://scripts/traffic/junction_priority_rules.gd")
const Network = preload("res://scripts/world/city_network_definition.gd")
const GREEN_TICKS: int = 120
const CLEARANCE_TICKS: int = 40
const PERIOD_TICKS: int = 4 * (GREEN_TICKS + CLEARANCE_TICKS)
const AMBER_TICKS: int = 20
const STOP_LINE_M: float = 5.0
const EXIT_CLEARANCE_M: float = 7.0
## Extra space after the conflict zone so incoming cars do not get trapped
## behind a departing car whose rear is still near the junction.
const OUTBOUND_QUEUE_CLEARANCE_M: float = EXIT_CLEARANCE_M + 2.0
const COMMITTED_EPSILON_M: float = 0.05

## Position of the controlled node; a central (0,0) intersection is
## controlled by the preexisting CivicTrafficSignalController, never here.
static func junction_for_lane(lane: CivicLaneData) -> Vector3:
    if lane == null or lane.centerline.size() < 2:
        return Vector3(INF, 0.0, INF)
    var end: Vector3 = lane.centerline[lane.centerline.size() - 1]
    if absf(end.x) <= 0.05 and absf(end.z) <= 0.05:
        return Vector3(INF, 0.0, INF)
    if LocalRules.classification(end).is_empty():
        return Vector3(INF, 0.0, INF)
    return Vector3(end.x, 0.0, end.z)

static func is_controlled(lane: CivicLaneData) -> bool:
    var junction: Vector3 = junction_for_lane(lane)
    return is_finite(junction.x) and is_finite(junction.z)

static func axis_for_lane(lane: CivicLaneData) -> String:
    if lane == null or lane.centerline.size() < 2:
        return ""
    var direction: Vector3 = lane.centerline[lane.centerline.size() - 1] - lane.centerline[0]
    if direction.length_squared() <= 0.001:
        return ""
    return "ns" if absf(direction.z) >= absf(direction.x) else "ew"

## Outer nodes now have four exclusive approach windows, each 6 seconds
## green and 2 seconds all-red: N -> E -> S -> W. Tick-derived,
## no per-node mutable state, so checkpoint rewinds remain deterministic.
static func approach_for_lane(lane: CivicLaneData) -> String:
    if lane == null or lane.centerline.size() < 2:
        return ""
    var vector: Vector3 = lane.centerline[-1] - lane.centerline[0]
    if vector.length_squared() <= 0.001:
        return ""
    if absf(vector.z) >= absf(vector.x):
        return "N" if vector.z > 0.0 else "S"
    return "W" if vector.x > 0.0 else "E"

static func aspect(approach: String, tick: int) -> String:
    if tick < 0:
        return "red"
    var index: int = ["N", "E", "S", "W"].find(approach)
    if index < 0:
        return "red"
    var phase: int = tick % PERIOD_TICKS
    var slot: int = int(phase / (GREEN_TICKS + CLEARANCE_TICKS))
    if slot == index and phase % (GREEN_TICKS + CLEARANCE_TICKS) < GREEN_TICKS:
        return "green"
    return "red"

## Only arms physically attached to an arterial junction receive a phase.
## Other nodes have no timer at all. Stable offsets ease synchronized stops.
static func aspect_at(junction: Vector3, approach: String, tick: int) -> String:
    if not LocalRules.is_outer_signal(junction):
        return "unsignalized"
    var arms: PackedStringArray = LocalRules.signal_arms(junction)
    var index: int = arms.find(approach)
    if tick < 0 or index < 0:
        return "red"
    var slot_length: int = GREEN_TICKS + AMBER_TICKS + CLEARANCE_TICKS
    var phase: int = (tick + LocalRules.signal_offset(junction)) % (arms.size() * slot_length)
    if int(phase / slot_length) != index:
        return "red"
    var in_slot: int = phase % slot_length
    if in_slot < GREEN_TICKS:
        return "green"
    return "amber" if in_slot < GREEN_TICKS + AMBER_TICKS else "red"

static func _same_node(a: Vector3, b: Vector3) -> bool:
    return absf(a.x - b.x) <= 0.05 and absf(a.z - b.z) <= 0.05

## Derive occupancy from the saved lane, route slot and distance. Crossing
## began when the front passed the upstream 5 m stop line; it clears after
## reaching 7 m along the next (outbound) lane. Thus no ObjectDB IDs or
## extra save schema are needed to preserve ownership across restores.
static func occupies(vehicle: CivicVehicleAgent, graph: CivicRoadGraph, junction: Vector3) -> bool:
    if vehicle == null or not vehicle.active or graph == null or vehicle.route.is_empty():
        return false
    if vehicle.current_route_index < 0 or vehicle.current_route_index >= vehicle.route.size():
        return false
    var lane: CivicLaneData = graph.get_lane(vehicle.route[vehicle.current_route_index])
    if lane == null or lane.centerline.size() < 2:
        return false
    var destination: Vector3 = lane.centerline[lane.centerline.size() - 1]
    if _same_node(destination, junction):
        return vehicle.lane_distance_m > maxf(0.0, lane.length_m() - STOP_LINE_M) + COMMITTED_EPSILON_M
    var origin: Vector3 = lane.centerline[0]
    return _same_node(origin, junction) and vehicle.lane_distance_m < EXIT_CLEARANCE_M

## JUNCTION-FIX-03: Do not admit a car into a junction whose intended
## outgoing lane is still occupied by another vehicle's departure queue.
## This tests only actual lane/route positions, preserving deterministic
## checkpoint replay and the original 7 m conflict-zone clearance rule.
## A route ending at this intersection may leave the city normally.
static func exit_available(vehicle: CivicVehicleAgent, cars: Array[CivicVehicleAgent]) -> bool:
    return LocalRules.exit_available(vehicle, cars)

## The winner for a free approach is the car nearest its stop line;
## ties break by stable lane ID then saved fleet array order. The array is
## already the checkpoint's deterministic car-slot order.
static func disposition(vehicle: CivicVehicleAgent, graph: CivicRoadGraph, cars: Array[CivicVehicleAgent], tick: int) -> Dictionary:
    var clear := {"controlled": false, "yield": false, "reason": "uncontrolled"}
    if vehicle == null or graph == null or not vehicle.active or vehicle.route.is_empty():
        return clear
    if vehicle.current_route_index < 0 or vehicle.current_route_index >= vehicle.route.size():
        return clear
    var lane: CivicLaneData = graph.get_lane(vehicle.route[vehicle.current_route_index])
    if not is_controlled(lane):
        return clear
    var junction: Vector3 = junction_for_lane(lane)
    var stop_line: float = maxf(0.0, lane.length_m() - STOP_LINE_M)
    if vehicle.lane_distance_m > stop_line + COMMITTED_EPSILON_M:
        return {"controlled": true, "yield": false, "reason": "already_entered"}
    var kind: String = LocalRules.classification(junction)
    var uses_signal: bool = LocalRules.is_outer_signal(junction)
    if uses_signal and aspect_at(junction, approach_for_lane(lane), tick) != "green":
        return {"controlled": true, "yield": true, "reason": "red_or_clearance"}

    for other in cars:
        if other == null or other == vehicle or not other.active:
            continue
        if occupies(other, graph, junction):
            return {"controlled": true, "yield": true, "reason": "zone_occupied"}

    # Downstream queue spillback: keep the car outside the conflict zone
    # until its exit clears. Other green approaches with different, open
    # exits may proceed instead of repeatedly losing to this queued car.
    if not exit_available(vehicle, cars):
        return {"controlled": true, "yield": true, "reason": "outbound_blocked"}
    if not uses_signal:
        var prefix: String = "priority_t" if kind == LocalRules.PRIORITY_T else (
            "bend" if kind == Network.BEND else "local_priority")
        var admitted: bool = LocalRules.first_entrant(vehicle, lane, cars, graph, junction)
        return {"controlled": true, "yield": not admitted,
            "reason": prefix + ("_granted" if admitted else "_yield")}

    var own_gap: float = stop_line - vehicle.lane_distance_m
    var own_index: int = cars.find(vehicle)
    for other in cars:
        # A stationary mission/tow vehicle outside the conflict zone
        # cannot monopolize the entrance indefinitely. A stopped car
        # INSIDE the zone was already handled by the occupancy pass.
        if other == null or other == vehicle or not other.active or other.route.is_empty() or other.stop_requested:
            continue
        if other.current_route_index < 0 or other.current_route_index >= other.route.size():
            continue
        var other_lane: CivicLaneData = graph.get_lane(other.route[other.current_route_index])
        if not is_controlled(other_lane) or not _same_node(junction_for_lane(other_lane), junction):
            continue
        if aspect_at(junction, approach_for_lane(other_lane), tick) != "green":
            continue
        if not exit_available(other, cars):
            continue
        var other_stop: float = maxf(0.0, other_lane.length_m() - STOP_LINE_M)
        var other_gap: float = other_stop - other.lane_distance_m
        if other_gap < own_gap - 0.0001:
            return {"controlled": true, "yield": true, "reason": "higher_priority_approach"}
        if absf(other_gap - own_gap) <= 0.0001:
            if other_lane.lane_id < lane.lane_id:
                return {"controlled": true, "yield": true, "reason": "higher_priority_lane"}
            if other_lane.lane_id == lane.lane_id and cars.find(other) < own_index:
                return {"controlled": true, "yield": true, "reason": "higher_priority_slot"}
    return {"controlled": true, "yield": false, "reason": "granted"}
