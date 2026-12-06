class_name CivicJunctionPriorityRules
extends RefCounted
## Canonical street control shared by the traffic policy and street furniture.
## Decisions use live lane progress and checkpoint-stable fleet order.
const Network = preload("res://scripts/world/city_network_definition.gd")
const PRIORITY_T: String = "priority_t"
const STOP_LINE_M: float = 5.0
const OUTBOUND_CLEARANCE_M: float = 9.0
const GAP_EPS: float = 0.0001
static var _by_position: Dictionary = {}
static var _approaches_by_id: Dictionary = {}

static func _position_key(at: Vector3) -> Vector2i:
    return Vector2i(roundi(at.x * 10.0), roundi(at.z * 10.0))

static func _load() -> void:
    if not _by_position.is_empty():
        return
    for node in Network.nodes():
        _by_position[_position_key(node["position"])] = node
        _approaches_by_id[node["id"]] = []
    for street in Network.roads():
        var a: Vector3 = street["start"]
        var b: Vector3 = street["end"]
        _approaches_by_id[street["from_node"]].append(b - a)
        _approaches_by_id[street["to_node"]].append(a - b)

static func _record(at: Vector3) -> Dictionary:
    _load()
    return _by_position.get(_position_key(at), {})

static func classification(at: Vector3) -> String:
    return str(_record(at).get("junction_type", ""))

static func is_priority_t(at: Vector3) -> bool:
    return classification(at) == PRIORITY_T

static func is_priority(at: Vector3) -> bool:
    return classification(at) in [PRIORITY_T, Network.PRIORITY]

static func is_outer_signal(at: Vector3) -> bool:
    var node: Dictionary = _record(at)
    return node.get("id", "") != Network.MAIN_JUNCTION_ID and (
        node.get("junction_type", "") == Network.SIGNALIZED)

static func signal_offset(at: Vector3) -> int:
    return int(_record(at).get("signal_offset", 0))

static func outward_vectors(at: Vector3) -> Array:
    var node: Dictionary = _record(at)
    return _approaches_by_id.get(node.get("id", ""), []).duplicate()

static func approach_from_outward(outward: Vector3) -> String:
    if outward.length_squared() <= 0.001:
        return ""
    if absf(outward.z) >= absf(outward.x):
        return "N" if outward.z < 0.0 else "S"
    return "W" if outward.x < 0.0 else "E"

static func signal_arms(at: Vector3) -> PackedStringArray:
    var result := PackedStringArray()
    var vectors: Array = outward_vectors(at)
    for approach in ["N", "E", "S", "W"]:
        for outward in vectors:
            if approach_from_outward(outward) == approach:
                result.append(approach)
                break
    return result

static func direction_yields(outward: Vector3, at: Vector3) -> bool:
    var priority_axis: String = str(_record(at).get("priority_axis", ""))
    if priority_axis.is_empty():
        return false
    var axis: String = "ns" if absf(outward.z) >= absf(outward.x) else "ew"
    return axis != priority_axis

static func approach_rank(lane: CivicLaneData) -> int:
    if lane == null or lane.centerline.size() < 2:
        return 999
    return int(direction_yields(lane.centerline[0] - lane.centerline[-1], lane.centerline[-1]))

## A held departure cannot win a crossing merely because its approach has
## priority. Only actual route/lane progress is used; saves need no new fields.
static func exit_available(vehicle: CivicVehicleAgent, cars: Array[CivicVehicleAgent]) -> bool:
    if vehicle == null or not vehicle.active or vehicle.route.is_empty():
        return false
    var next_index: int = vehicle.current_route_index + 1
    if next_index >= vehicle.route.size():
        return true
    var outgoing_id: int = vehicle.route[next_index]
    for other in cars:
        if other == null or other == vehicle or not other.active or other.route.is_empty():
            continue
        if other.current_route_index < 0 or other.current_route_index >= other.route.size():
            continue
        if other.route[other.current_route_index] == outgoing_id and other.lane_distance_m < OUTBOUND_CLEARANCE_M:
            return false
    return true

## Deterministic potential entrant. Never infer permission from "no
## signal" alone; a competing approaching vehicle is still a conflict.
static func first_entrant(vehicle: CivicVehicleAgent, lane: CivicLaneData,
        candidates: Array[CivicVehicleAgent], graph: CivicRoadGraph,
        junction: Vector3) -> bool:
    if vehicle == null or lane == null or graph == null:
        return false
    if not is_priority(junction) and classification(junction) != Network.BEND:
        return false
    var own_gap: float = maxf(0.0, lane.length_m() - STOP_LINE_M) - vehicle.lane_distance_m
    var own_rank: int = approach_rank(lane)
    var own_slot: int = candidates.find(vehicle)
    # Fixtures may invoke policy with a synthetic car outside the fleet;
    # live callers include the vehicle in their stable fleet order.
    if own_slot < 0:
        own_slot = candidates.size()
    for slot in range(candidates.size()):
        var other: CivicVehicleAgent = candidates[slot]
        if other == null or other == vehicle or not other.active or other.stop_requested:
            continue
        if other.current_route_index < 0 or other.current_route_index >= other.route.size():
            continue
        var other_lane: CivicLaneData = graph.get_lane(other.route[other.current_route_index])
        if other_lane == null or other_lane.centerline.size() < 2 or (
                other_lane.centerline[-1].distance_to(junction) > 0.05):
            continue
        var other_gap: float = maxf(0.0, other_lane.length_m() - STOP_LINE_M) - other.lane_distance_m
        # Ignore traffic too far from the junction to conflict now.
        if other_gap > 16.0 or other_gap < -GAP_EPS:
            continue
        if not exit_available(other, candidates):
            continue
        var other_rank: int = approach_rank(other_lane)
        if other_rank < own_rank:
            return false
        if other_rank == own_rank:
            if other_gap < own_gap - GAP_EPS:
                return false
            if absf(other_gap - own_gap) <= GAP_EPS:
                if other_lane.lane_id < lane.lane_id or (
                        other_lane.lane_id == lane.lane_id and slot < own_slot):
                    return false
    return true
