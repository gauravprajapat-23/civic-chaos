class_name CivicTrafficSpawner
extends Node3D
## Seeded traffic demand, spawn clearance and aggregate flow metrics.

const VehicleScene = preload("res://scenes/traffic/vehicle_agent.tscn")
const Profile = preload("res://scripts/traffic/vehicle_profile.gd")
const Budget = preload("res://scripts/traffic/traffic_budget.gd")
const OuterPriority = preload("res://scripts/traffic/outer_intersection_priority.gd")
const StopDiag = preload("res://scripts/traffic/traffic_stop_diagnostics.gd")
const CentralPriority = preload("res://scripts/traffic/central_intersection_priority.gd")
var work_budget: CivicTrafficBudget = Budget.new()

@export_range(1, 100, 1) var maximum_active: int = 20
@export_range(0.1, 15.0, 0.1) var spawn_clearance_m: float = 5.0
@export_range(1, 200, 1) var spawn_interval_ticks: int = 30
@export var seed: int = 12345

var road_graph: CivicRoadGraph
var city_mode: bool = false
var city_entry_lanes: PackedInt32Array = PackedInt32Array()
var normal_entry_lanes: PackedInt32Array = PackedInt32Array()
var traffic_signals: CivicTrafficSignalController
var crossing_reservations: CivicIntersectionReservations

func configure_intersection(signals: CivicTrafficSignalController, reservations: CivicIntersectionReservations) -> void:
	traffic_signals = signals
	crossing_reservations = reservations
var rng := RandomNumberGenerator.new()
var active_vehicles: Array[CivicVehicleAgent] = []
var spawned_total: int = 0
var completed_total: int = 0
var rejected_total: int = 0
var total_delay_seconds: float = 0.0
var current_tick: int = 0
var _vehicle_delay: Dictionary = {}
## CAR-SAFE-05: never feed more vehicles into near-total standstill.
## This is deterministic backpressure, NOT an override of collision/signal
## priority. Once vehicles move again, the normal spawn schedule resumes.
const GRIDLOCK_MIN_VEHICLES: int = 3
const GRIDLOCK_STOPPED_PERCENT: int = 75
## Four exclusive signal approaches offer far less throughput than paired
## greens. Do not inject a car every 1.5 seconds into a blocked network.
## These are *admission* limits; older checkpoint fleets remain valid.
const CITY_MOVING_FLEET_LIMIT: int = 12
const CITY_SPAWN_PERIOD_TICKS: int = 100
const CITY_SOFT_QUEUE_MIN: int = 5
const CITY_SOFT_STOPPED_PERCENT: int = 50
const CITY_DRAIN_CLEAR_TICKS: int = 80
var _city_drain_until_tick: int = 0

static func city_soft_congested(active_count: int, stopped_count: int) -> bool:
	return active_count >= CITY_SOFT_QUEUE_MIN and (
		stopped_count * 100 >= active_count * CITY_SOFT_STOPPED_PERCENT)

func city_admission_blocked() -> bool:
	# Public callers always use a fresh observation if the priority/drain
	# checks do not already hold admission.
	return _city_admission_blocked_from_pressure({})

func _city_admission_blocked_from_pressure(pressure: Dictionary) -> bool:
	if not city_mode:
		return false
	if central_service_priority_active() or central_recovery_active():
		return true
	if current_tick < _city_drain_until_tick:
		return true
	# Only the synchronous caller that just sampled the same live fleet
	# passes a pressure observation; nothing is retained across ticks.
	var observed: Dictionary = queue_pressure() if pressure.is_empty() else pressure
	return city_soft_congested(int(observed["active"]), int(observed["stopped"]))

func _update_city_drain() -> void:
	if not city_mode:
		return
	_update_city_drain_from_pressure(queue_pressure())

func _update_city_drain_from_pressure(pressure: Dictionary) -> void:
	if not city_mode:
		return
	if city_soft_congested(int(pressure["active"]), int(pressure["stopped"])):
		_city_drain_until_tick = maxi(_city_drain_until_tick, current_tick + CITY_DRAIN_CLEAR_TICKS)

var _spawn_backpressure_ticks: int = 0
## ROAD-GAME-01: player-authorized traffic metering pauses new arrivals,
## never moving existing cars or changing signal / pedestrian permissions.
var _marshal_meter_until_tick: int = 0
## Runtime-only stop evidence; never saved or used for traffic decisions.
var diagnostics_enabled: bool = true
var _observation_hold_reason: Dictionary = {}
var _observed_stop_reason: Dictionary = {}
var _stop_streaks: Dictionary = {}
var _observed_blocker: Dictionary = {}
## Cross-fleet central coordination: mission cars are physical traffic even
## though mission scripts advance them separately and own their save state.
## Never copy them into active_vehicles or count them as completed routes.
var _external_road_users: Array[CivicVehicleAgent] = []
## Incident detours affect only FUTURE background spawns. Existing cars
## remain physical; authorized mission actions must clear the obstruction.
var _incident_route_closures: Dictionary = {}
## Authorized municipal service can meter NEW central entries until its
## convoy clears. This is not a green override, vehicle despawn or teleport.
var _central_service_vehicle: CivicVehicleAgent
## Post-tow discharge window for genuine stopped mission followers.
## Never exempts these actors from traffic signals, physical leads,
## pedestrian checks or central conflict ownership.
const RECOVERY_MAX_TICKS: int = 2800
var _central_recovery_followers: Array[CivicVehicleAgent] = []
var _central_recovery_until_tick: int = 0

func start_central_recovery(followers: Array[CivicVehicleAgent], duration_ticks: int = RECOVERY_MAX_TICKS) -> bool:
	if road_graph == null or duration_ticks < 1 or duration_ticks > RECOVERY_MAX_TICKS:
		return false
	var eligible: Array[CivicVehicleAgent] = []
	for car in followers:
		if is_instance_valid(car) and car.active and not eligible.has(car):
			eligible.append(car)
	if eligible.is_empty():
		return false
	_central_recovery_followers = eligible
	_central_recovery_until_tick = current_tick + duration_ticks
	return true

func clear_central_recovery() -> void:
	_central_recovery_followers.clear()
	_central_recovery_until_tick = 0

func central_recovery_active() -> bool:
	if current_tick >= _central_recovery_until_tick:
		return false
	for car in _central_recovery_followers:
		if is_instance_valid(car) and car.active and not car.route.is_empty() and (
			car.current_route_index == 0):
			return true
	return false

func central_recovery_allows(car: CivicVehicleAgent) -> bool:
	return _central_recovery_followers.has(car) and is_instance_valid(car) and car.active


func set_central_service_priority(service: CivicVehicleAgent) -> void:
	_central_service_vehicle = service if is_instance_valid(service) and service.active else null

func clear_central_service_priority(service: CivicVehicleAgent = null) -> void:
	if service == null or _central_service_vehicle == service:
		_central_service_vehicle = null

func central_service_priority_active() -> bool:
	return is_instance_valid(_central_service_vehicle) and _central_service_vehicle.active



func set_incident_route_closure(owner: String, lane_id: int) -> bool:
	if owner.is_empty() or road_graph == null or road_graph.get_lane(lane_id) == null:
		return false
	_incident_route_closures[owner] = lane_id
	return true

func clear_incident_route_closure(owner: String) -> void:
	_incident_route_closures.erase(owner)

func route_lane_closed(lane_id: int) -> bool:
	return _incident_route_closures.values().has(lane_id)

func _open_route_options(options: Array[int]) -> Array[int]:
	var available: Array[int] = []
	for lane_id in options:
		if not route_lane_closed(lane_id):
			available.append(lane_id)
	return available

func register_road_user(car: CivicVehicleAgent) -> void:
	if is_instance_valid(car) and not _external_road_users.has(car):
		_external_road_users.append(car)

func unregister_road_user(car: CivicVehicleAgent) -> void:
	_external_road_users.erase(car)

func traffic_road_users() -> Array[CivicVehicleAgent]:
	var result: Array[CivicVehicleAgent] = []
	for car in active_vehicles:
		if is_instance_valid(car) and car.active:
			result.append(car)
	for car in _external_road_users:
		if is_instance_valid(car) and car.active and not result.has(car):
			result.append(car)
	return result

static func congestion_backpressure(active_count: int, stopped_count: int) -> bool:
	if active_count < GRIDLOCK_MIN_VEHICLES:
		return false
	return stopped_count * 100 >= active_count * GRIDLOCK_STOPPED_PERCENT

## Purely observational, indexed by live fleet slot when exported. Logs
## every 120 same-cause stopped ticks (six seconds at fixed 20 Hz).
func _record_stop_evidence(vehicle: CivicVehicleAgent) -> void:
	var id: int = vehicle.get_instance_id()
	var reason: String = StopDiag.stop_reason(vehicle, str(_observation_hold_reason.get(id, "")))
	if reason == "":
		_observed_stop_reason.erase(id)
		_observed_blocker.erase(id)
		_stop_streaks.erase(id)
		return
	var streak: int = int(_stop_streaks.get(id, 0)) + 1 if _observed_stop_reason.get(id, "") == reason else 1
	_observed_stop_reason[id] = reason
	_stop_streaks[id] = streak
	_observed_blocker[id] = vehicle.last_physics_blocker
	if not StopDiag.should_log(streak):
		return
	var slot: int = active_vehicles.find(vehicle)
	var lane_id: int = vehicle.route[vehicle.current_route_index] if not vehicle.route.is_empty() else -1
	var phase: String = traffic_signals.phase_name() if traffic_signals != null else "no_central_signal"
	print("CIVIC_TRAFFIC_HOLD tick=%d slot=%d lane=%d step=%d distance=%.2f speed=%.2f reason=%s phase=%s blocker=%s" % [
		current_tick, slot, lane_id, vehicle.current_route_index, vehicle.lane_distance_m,
		vehicle.speed_mps, reason, phase, str(_observed_blocker.get(id, ""))])
	if streak % 600 == 0 and reason != "red_signal":
		print("CIVIC_HEAD_OF_LINE tick=%d slot=%d trace=%s" % [
			current_tick, slot, str(head_of_line(vehicle))])

## TRAFFIC-FIX-12 — trace the *front* of a physical queue, rather
## than reporting every stopped follower as a separate traffic fault.
## Pure observation: no despawns, signal overrides or traffic decisions.
func head_of_line(vehicle: CivicVehicleAgent) -> Dictionary:
	if not is_instance_valid(vehicle) or not vehicle.active:
		return {"valid": false}
	var fleet: Array[CivicVehicleAgent] = traffic_road_users()
	var chain: Array[String] = []
	var seen: Dictionary = {}
	var current: CivicVehicleAgent = vehicle
	var terminal_reason: String = ""
	var terminal_blocker: String = ""
	for depth in range(24):
		var id: int = current.get_instance_id()
		if seen.has(id):
			terminal_reason = "physical_cycle"
			break
		seen[id] = true
		chain.append(str(current.get_path()) if current.is_inside_tree() else str(id))
		var blocker_path: String = current.last_physics_blocker
		var next_car: CivicVehicleAgent = null
		if not blocker_path.is_empty() and current.is_inside_tree():
			var candidate: Node = current.get_node_or_null(NodePath(blocker_path))
			if candidate != null:
				for car in fleet:
					if candidate == car or car.is_ancestor_of(candidate):
						next_car = car
						break
		# For stationary cars with no collider sweep, use the existing
		# same-lane sensor; only an actual physically preceding car counts.
		if next_car == null and current.route.size() > 0:
			var observed: Dictionary = CivicTrafficSensor.nearest_lead(current, fleet)
			if bool(observed.get("detected", false)):
				for car in fleet:
					if car.get_instance_id() == int(observed.get("object_id", -1)) and car.speed_mps < 0.2:
						next_car = car
						break
		if next_car == null:
			terminal_reason = str(_observed_stop_reason.get(id, current.last_physics_hold_reason))
			terminal_blocker = blocker_path
			break
		current = next_car
	return {"valid": true, "chain": chain, "head": current.name,
		"head_lane": current.route[current.current_route_index] if not current.route.is_empty() else -1,
		"head_distance": current.lane_distance_m, "head_reason": terminal_reason,
		"head_blocker": terminal_blocker, "cycle": terminal_reason == "physical_cycle"}

func stop_diagnostics() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for slot in range(active_vehicles.size()):
		var car: CivicVehicleAgent = active_vehicles[slot]
		if not is_instance_valid(car) or not car.active:
			continue
		var id: int = car.get_instance_id()
		result.append({"slot": slot, "tick": current_tick,
			"lane_id": car.route[car.current_route_index] if not car.route.is_empty() else -1,
			"route_step": car.current_route_index, "distance": car.lane_distance_m,
			"speed": car.speed_mps, "position": car.global_position,
			"reason": str(_observed_stop_reason.get(id, "")),
			"streak_ticks": int(_stop_streaks.get(id, 0)),
			"blocker": str(_observed_blocker.get(id, "")),
			"signal_phase": traffic_signals.phase_name() if traffic_signals != null else "no_central_signal"})
	return result

## CAR-ART-05E: render-only fleet adjustment from the active camera.
## Never called during collision probing or checkpoint transactions.
func update_fleet_visual_lod(camera_position: Vector3) -> void:
	if restore_prepared():
		return
	for car in active_vehicles:
		if not is_instance_valid(car) or not car.active:
			continue
		var visuals: CivicVehicleVisuals = car.get_node_or_null("DetailVisuals") as CivicVehicleVisuals
		if visuals != null:
			visuals.update_lod_distance(car.global_position.distance_to(camera_position))

func request_marshal_metering(duration_ticks: int) -> bool:
	if road_graph == null or restore_prepared() or duration_ticks < 1 or duration_ticks > 1200:
		return false
	_marshal_meter_until_tick = maxi(_marshal_meter_until_tick, current_tick + duration_ticks)
	return true

func clear_marshal_metering() -> void:
	_marshal_meter_until_tick = 0

func marshal_metering_active() -> bool:
	return current_tick < _marshal_meter_until_tick

func queue_pressure() -> Dictionary:
	var stopped: int = 0
	for car in active_vehicles:
		if is_instance_valid(car) and car.active and car.speed_mps < 0.2:
			stopped += 1
	return {"active": active_vehicles.size(), "stopped": stopped,
		"congested": congestion_backpressure(active_vehicles.size(), stopped),
		"backpressure_ticks": _spawn_backpressure_ticks}


func configure(graph: CivicRoadGraph, random_seed: int = 12345, expanded_city: bool = false) -> bool:
	# Preflight *all* fallible inputs before touching the current traffic
	# generation or an in-progress checkpoint transaction. A rejected city
	# graph must never destroy the existing fleet or lose its RNG/counters.
	if graph == null or not graph.validate().is_empty():
		return false
	if maximum_active < 1 or spawn_interval_ticks < 1 or not is_finite(spawn_clearance_m) or spawn_clearance_m <= 0.0:
		return false
	var proposed_entry_lanes := PackedInt32Array()
	var proposed_normal_lanes := PackedInt32Array()
	if expanded_city:
		for lane_id in graph.sorted_lane_ids():
			# WORLD-002C2: do not seed NPCs onto new internal junction roads.
			# These remain reachable as subsequent legal route connections.
			if lane_id >= 1000:
				continue
			var lane: CivicLaneData = graph.get_lane(lane_id)
			var origin: Vector3 = lane.centerline[0]
			if (absf(origin.x) >= 119.0 or absf(origin.z) >= 119.0) and lane.centerline[1].length_squared() < origin.length_squared() and lane.is_vehicle_allowed(1) and not lane.is_wrong_way_connector and not graph.outgoing_legal_lanes(lane_id, 1).is_empty():
				proposed_entry_lanes.append(lane_id)
	else:
		# A graph may validate geometrically without the legacy 1/3/5/7
		# entrances. Never "succeed" with a fleet that cannot spawn a route.
		for lane_id in [1, 3, 5, 7]:
			var lane: CivicLaneData = graph.get_lane(lane_id)
			if lane != null and not lane.is_wrong_way_connector and lane.is_vehicle_allowed(1) and not graph.outgoing_legal_lanes(lane_id, 1).is_empty():
				proposed_normal_lanes.append(lane_id)
	if proposed_entry_lanes.is_empty() and proposed_normal_lanes.is_empty():
		return false
	# All validation succeeded. Now replace the old generation atomically
	# with respect to configuration failure (and intentionally abort a
	# previously prepared checkpoint for a successful reconfiguration).
	if restore_prepared():
		abort_restore()
	for vehicle in active_vehicles:
		if is_instance_valid(vehicle):
			vehicle.queue_free()
	active_vehicles.clear()
	_vehicle_delay.clear()
	_observation_hold_reason.clear()
	_observed_stop_reason.clear()
	_stop_streaks.clear()
	_observed_blocker.clear()
	_external_road_users.clear()
	_incident_route_closures.clear()
	_central_service_vehicle = null
	clear_central_recovery()
	_spawn_backpressure_ticks = 0
	_city_drain_until_tick = 0
	_marshal_meter_until_tick = 0
	work_budget.configure(maximum_active, 8)
	work_budget.reset_runtime()
	road_graph = graph
	city_mode = expanded_city
	city_entry_lanes = proposed_entry_lanes
	normal_entry_lanes = proposed_normal_lanes
	seed = random_seed
	rng.seed = seed
	spawned_total = 0
	completed_total = 0
	rejected_total = 0
	total_delay_seconds = 0.0
	current_tick = 0
	return true

func advance_fixed(tick: int, delta: float) -> void:
	# No traffic tick may advance between PREPARE and either COMMIT or ABORT,
	# even when a test harness invokes this directly without the director.
	if restore_prepared() or road_graph == null or tick <= current_tick or delta <= 0.0 or not is_finite(delta) or spawn_interval_ticks < 1:
		return
	var started_us := Time.get_ticks_usec()
	current_tick = tick
	# Freeze both following and junction decisions before any vehicle moves.
	# Otherwise an earlier fleet slot can enter a conflict zone while a later
	# slot arbitrates against already-mutated positions in the same fixed tick.
	var observations: Dictionary = {}
	_observation_hold_reason.clear()
	var whole_fleet: Array[CivicVehicleAgent] = traffic_road_users()
	for vehicle in active_vehicles:
		var observation: Dictionary = CivicTrafficSensor.nearest_lead(vehicle, whole_fleet)
		observations[vehicle.get_instance_id()] = apply_stop_line_observation(vehicle, observation)
	# Capture actual evaluations; do not throttle or reuse stale lead
	# observations just to report lower CPU cost.
	work_budget.record_sensor_checks(observations.size())
	for vehicle in active_vehicles:
		var observation: Dictionary = observations[vehicle.get_instance_id()]
		if observation.get("detected", false):
			vehicle.set_lead_observation(float(observation["gap_m"]), float(observation["lead_speed_mps"]))
		else:
			vehicle.clear_lead_observation()
		if vehicle.speed_mps < 0.2:
			_vehicle_delay[vehicle.get_instance_id()] = float(_vehicle_delay.get(vehicle.get_instance_id(), 0.0)) + delta
		vehicle.advance_fixed(delta)
		if diagnostics_enabled:
			_record_stop_evidence(vehicle)
	for index in range(active_vehicles.size() - 1, -1, -1):
		var vehicle := active_vehicles[index]
		if not vehicle.active:
			completed_total += 1
			total_delay_seconds += float(_vehicle_delay.get(vehicle.get_instance_id(), 0.0))
			_vehicle_delay.erase(vehicle.get_instance_id())
			_observed_stop_reason.erase(vehicle.get_instance_id())
			_stop_streaks.erase(vehicle.get_instance_id())
			_observed_blocker.erase(vehicle.get_instance_id())
			active_vehicles.remove_at(index)
			vehicle.queue_free()
	# The four-direction city needs slower demand and a drain window.
	# A genuine physical obstruction must never be fed by fresh arrivals.
	# The fleet has finished moving and completed actors were removed.
	# Drain updates only a deadline; no fleet mutation before admission.
	var congestion: Dictionary = queue_pressure()
	_update_city_drain_from_pressure(congestion)
	if bool(congestion["congested"]) or _city_admission_blocked_from_pressure(congestion):
		_spawn_backpressure_ticks += 1
	else:
		var interval: int = maxi(spawn_interval_ticks, CITY_SPAWN_PERIOD_TICKS) if city_mode else spawn_interval_ticks
		if not marshal_metering_active() and tick % interval == 0 and active_vehicles.size() < mini(maximum_active, work_budget.maximum_agents):
			try_spawn()
	work_budget.record_duration_us(Time.get_ticks_usec() - started_us)

## TRAFFIC-FIX-06: Pedestrians walking north/south beside the north/
## south vehicle axis occupy the EAST/WEST traffic conflict zone only,
## and vice versa. Physical pedestrian sweep remains the final authority.
## Holding BOTH axis zones at every green can starve the entire city.
static func crossing_conflict_zone(approach: String) -> String:
	if approach == "N" or approach == "S":
		return "pedestrian_crossing_ns"
	if approach == "E" or approach == "W":
		return "pedestrian_crossing_ew"
	return ""

static func crossing_blocks_approach(reservations: CivicIntersectionReservations,
		approach: String) -> bool:
	if reservations == null:
		return false
	var zone: String = crossing_conflict_zone(approach)
	return zone != "" and reservations.occupant(zone) >= 0

func apply_stop_line_observation(vehicle: CivicVehicleAgent, initial_observation: Dictionary) -> Dictionary:
	var observation: Dictionary = initial_observation.duplicate()
	var id: int = vehicle.get_instance_id() if vehicle != null else -1
	if diagnostics_enabled and id >= 0:
		_observation_hold_reason[id] = "lead_vehicle" if bool(initial_observation.get("detected", false)) else ""
	# The central junction keeps its original signal + crossing reservation
	# contract. Outer junctions use a fixed-tick stateless priority policy,
	# independent of the one central signal and safe across F5/F9 restores.
	if road_graph == null or vehicle == null or vehicle.route.is_empty():
		return observation
	if not city_mode and vehicle.current_route_index != 0:
		return observation
	if vehicle.current_route_index < 0 or vehicle.current_route_index >= vehicle.route.size():
		return observation
	var lane: CivicLaneData = road_graph.get_lane(vehicle.route[vehicle.current_route_index])
	if lane == null:
		return observation
	var stop_distance: float = maxf(0.0, lane.length_m() - 5.0)
	var gap: float = stop_distance - vehicle.lane_distance_m
	# During a reported municipal tow, hold only NEW entrances to the
	# central node. Vehicles already past the stopline must leave safely.
	# All traffic, including mission followers, obeys this stop-line hold.
	if ((central_service_priority_active() and vehicle != _central_service_vehicle) or
			(central_recovery_active() and not central_recovery_allows(vehicle))) and (
			CentralPriority.is_inbound(lane) and gap >= 0.0):
		if diagnostics_enabled and id >= 0:
			_observation_hold_reason[id] = "municipal_service_priority" if central_service_priority_active() else "mission_recovery_priority"
		return _merge_stop_line(observation, gap, vehicle.minimum_gap_m)
	if city_mode and OuterPriority.is_controlled(lane):
		var decision: Dictionary = OuterPriority.disposition(vehicle, road_graph, traffic_road_users(), current_tick)
		var must_yield: bool = bool(decision.get("yield", false))
		# A pedestrian in the road's crossing conflict zone receives the
		# same priority. Check only when the approaching car can enter soon;
		# cars already past the stopline must clear instead of freezing.
		if not must_yield and gap >= 0.0 and gap <= 12.0:
			must_yield = _outer_pedestrian_occupied(OuterPriority.junction_for_lane(lane))
		if must_yield and gap >= 0.0:
			var merged: Dictionary = _merge_stop_line(observation, gap, vehicle.minimum_gap_m)
			if diagnostics_enabled and id >= 0 and (not bool(observation.get("detected", false)) or
					float(merged.get("gap_m", INF)) < float(observation.get("gap_m", INF))):
				_observation_hold_reason[id] = "outer_pedestrian" if not bool(decision.get("yield", false)) else StopDiag.outer_reason(str(decision.get("reason", "")))
			return merged
		return observation
	var approach: String = signal_approach_for_lane(lane, city_mode)
	if approach.is_empty():
		return observation
	# First preserve the explicit signal / physical pedestrian reservation.
	# The unsignalled legacy graph still gets a safe single-entrant junction.
	var pedestrian_occupied: bool = crossing_blocks_approach(crossing_reservations, approach)
	var signal_hold: String = ""
	if traffic_signals != null:
		signal_hold = StopDiag.signal_reason(traffic_signals.aspect_for_approach(approach), pedestrian_occupied)
	elif pedestrian_occupied:
		signal_hold = "crossing_occupied"
	if gap >= 0.0 and signal_hold != "":
		var merged: Dictionary = _merge_stop_line(observation, gap, vehicle.minimum_gap_m)
		if diagnostics_enabled and id >= 0 and (not bool(observation.get("detected", false)) or
				float(merged.get("gap_m", INF)) < float(observation.get("gap_m", INF))):
			_observation_hold_reason[id] = signal_hold
		return merged
	# Next arbitrate one physical entrant at a time. This prevents four
	# unsignalled fixture arms (and opposing green turning cars in the city)
	# from entering a central conflict zone simultaneously. No occupant is
	# removed, and a car already through the stopline remains committed.
	if gap >= 0.0 and CentralPriority.is_inbound(lane):
		var decision: Dictionary = CentralPriority.disposition(vehicle, road_graph,
			traffic_road_users(), gap, traffic_signals)
		if bool(decision.get("yield", false)):
			var merged: Dictionary = _merge_stop_line(observation, gap, vehicle.minimum_gap_m)
			if diagnostics_enabled and id >= 0 and (not bool(observation.get("detected", false)) or
					float(merged.get("gap_m", INF)) < float(observation.get("gap_m", INF))):
				_observation_hold_reason[id] = str(decision.get("reason", "central_priority"))
			return merged
	return observation

## MISSION-TOW-01: scripted municipal service is NOT a background
## fleet member, so the fleet-slot tie-break in apply_stop_line_observation
## cannot arbitrate its entry. A service convoy must obey the real central
## signal, pedestrian reservation and occupied vehicle conflict zone.
## Physical sweeps in the mission separately protect its full route.
func municipal_service_observation(vehicle: CivicVehicleAgent) -> Dictionary:
	var clear: Dictionary = {"detected": false}
	if road_graph == null or vehicle == null or vehicle.route.is_empty():
		return clear
	if vehicle.current_route_index < 0 or vehicle.current_route_index >= vehicle.route.size():
		return clear
	var lane: CivicLaneData = road_graph.get_lane(vehicle.route[vehicle.current_route_index])
	if lane == null or not CentralPriority.is_inbound(lane):
		return clear
	var gap: float = lane.length_m() - CentralPriority.STOP_LINE_M - vehicle.lane_distance_m
	if gap < 0.0:
		return clear
	var hold_reason: String = municipal_service_hold_reason(vehicle)
	return _merge_stop_line(clear, gap, vehicle.minimum_gap_m) if hold_reason != "" else clear

func municipal_service_hold_reason(vehicle: CivicVehicleAgent) -> String:
	if road_graph == null or vehicle == null or vehicle.route.is_empty():
		return ""
	if vehicle.current_route_index < 0 or vehicle.current_route_index >= vehicle.route.size():
		return ""
	var lane: CivicLaneData = road_graph.get_lane(vehicle.route[vehicle.current_route_index])
	if lane == null or not CentralPriority.is_inbound(lane):
		return ""
	if lane.length_m() - CentralPriority.STOP_LINE_M - vehicle.lane_distance_m < 0.0:
		return ""
	if traffic_signals != null and traffic_signals.aspect_for_approach(signal_approach_for_lane(lane, city_mode)) != "green":
		return "red_signal"
	if crossing_blocks_approach(crossing_reservations, signal_approach_for_lane(lane, city_mode)):
		return "pedestrian_crossing"
	# Service vehicles must not enter an intersection without a usable exit.
	# Apply the same downstream spillback rule as background traffic; this
	# prevents a tow convoy from blocking the cross street indefinitely.
	var road_users: Array[CivicVehicleAgent] = traffic_road_users()
	if not CentralPriority.exit_available(vehicle, road_users):
		return "central_outbound_blocked"
	for car in road_users:
		if car != vehicle and CentralPriority.occupies(car, road_graph):
			return "central_zone_occupied"
	return ""

static func _merge_stop_line(observation: Dictionary, gap: float, minimum_gap: float) -> Dictionary:
	var safe_gap: float = maxf(0.0, gap + minimum_gap)
	if not observation.get("detected", false) or safe_gap < float(observation.get("gap_m", INF)):
		return {"detected": true, "gap_m": safe_gap, "lead_speed_mps": 0.0}
	return observation

func _outer_pedestrian_occupied(junction: Vector3) -> bool:
	# The actual pedestrian collider uses collision layer 8. A small central
	# probe avoids permanent blockage by pedestrians waiting on sidewalks.
	# Pure junction policy and headless unit tests do not need this query.
	if not is_inside_tree():
		return false
	var probe := SphereShape3D.new()
	probe.radius = 2.75
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = probe
	query.transform = Transform3D(Basis.IDENTITY, junction + Vector3.UP * 0.85)
	query.collision_mask = 8
	query.collide_with_bodies = true
	return not get_world_3d().direct_space_state.intersect_shape(query, 8).is_empty()

## A single signal controller currently represents the center junction.
## Derive direction from geometry, never from numeric lane IDs.
static func signal_approach_for_lane(lane: CivicLaneData, expanded_city: bool) -> String:
	if lane == null or lane.centerline.size() < 2:
		return ""
	var origin: Vector3 = lane.centerline[0]
	var finish: Vector3 = lane.centerline[lane.centerline.size() - 1]
	if expanded_city and Vector2(finish.x, finish.z).length() > 3.0:
		return ""
	var heading: Vector3 = finish - origin
	if absf(heading.z) >= absf(heading.x):
		return "N" if heading.z > 0.0 else "S"
	return "W" if heading.x > 0.0 else "E"

## MAP-CHALLENGE-01: prefer legitimate right/left turns so travel has
## route decisions rather than repeating straight drives. This does not
## invent shortcuts, ignore closed lanes or affect mission-owned routes.
## A fixed seeded RNG maintains deterministic spawn/replay behavior.
func _choose_city_turn(incoming_id: int, choices: Array[int]) -> int:
	if choices.is_empty():
		return -1
	if road_graph == null:
		return choices[0]
	var source: CivicLaneData = road_graph.get_lane(incoming_id)
	if source == null:
		return choices[rng.randi_range(0, choices.size() - 1)]
	var origin_direction: Vector3 = (source.centerline[-1] - source.centerline[0]).normalized()
	var turns: Array[int] = []
	for next_id in choices:
		var next_lane: CivicLaneData = road_graph.get_lane(next_id)
		if next_lane == null:
			continue
		var exit_direction: Vector3 = (next_lane.centerline[-1] - next_lane.centerline[0]).normalized()
		if absf(origin_direction.dot(exit_direction)) < 0.35:
			turns.append(next_id)
	if not turns.is_empty() and rng.randi_range(0, 99) < 70:
		return turns[rng.randi_range(0, turns.size() - 1)]
	return choices[rng.randi_range(0, choices.size() - 1)]

func try_spawn() -> bool:
	# Callers outside advance_fixed() must obey the same congestion rule.
	# No RNG draws or rejection counters change for deferred arrivals.
	if marshal_metering_active():
		return false
	var pressure: Dictionary = queue_pressure()
	if bool(pressure["congested"]) or _city_admission_blocked_from_pressure(pressure):
		return false
	if road_graph == null or active_vehicles.size() >= mini(maximum_active, work_budget.maximum_agents):
		return false
	if city_mode and active_vehicles.size() >= mini(maximum_active, CITY_MOVING_FLEET_LIMIT):
		return false
	var original_entries: PackedInt32Array = city_entry_lanes if city_mode else normal_entry_lanes
	var entry_lanes := PackedInt32Array()
	for candidate_id in original_entries:
		if not route_lane_closed(candidate_id):
			entry_lanes.append(candidate_id)
	if entry_lanes.is_empty():
		return false
	var entry: int = entry_lanes[rng.randi_range(0, entry_lanes.size() - 1)]
	var exits: Array[int] = _open_route_options(road_graph.outgoing_legal_lanes(entry, 1))
	if exits.is_empty():
		rejected_total += 1
		return false
	for vehicle in active_vehicles:
		if vehicle.active and vehicle.route[vehicle.current_route_index] == entry and vehicle.lane_distance_m < spawn_clearance_m:
			rejected_total += 1
			return false
	var destination: int = _choose_city_turn(entry, exits) if city_mode else exits[rng.randi_range(0, exits.size() - 1)]
	var path := PackedInt32Array([entry, destination])
	if city_mode:
		for step in range(rng.randi_range(2, 5)):
			var choices: Array[int] = _open_route_options(road_graph.outgoing_legal_lanes(path[path.size() - 1], 1))
			if choices.is_empty():
				break
			path.append(_choose_city_turn(path[path.size() - 1], choices))
	var vehicle := VehicleScene.instantiate() as CivicVehicleAgent
	if vehicle == null:
		push_error("Vehicle scene did not instantiate as CivicVehicleAgent")
		rejected_total += 1
		return false
	add_child(vehicle)
	if not vehicle.configure(road_graph, path, Profile.new()):
		vehicle.queue_free()
		rejected_total += 1
		return false
	# All physical cars must yield to real player/pedestrian bodies, not
	# just cars in the expanded-city mode. Isolated abstract agents in
	# deterministic unit tests still have no collision body.
	vehicle.physics_obstacle_checks_enabled = true
	if _spawn_occupied(vehicle):
		vehicle.queue_free()
		rejected_total += 1
		return false
	active_vehicles.append(vehicle)
	spawned_total += 1
	return true

func metrics() -> Dictionary:
	var queue_count := 0
	for vehicle in active_vehicles:
		if vehicle.speed_mps < 0.2:
			queue_count += 1
	return {
		"active": active_vehicles.size(),
		"timing": work_budget.metrics(),
		"congested": congestion_backpressure(active_vehicles.size(), queue_count),
		"spawn_backpressure_ticks": _spawn_backpressure_ticks,
		"queue": queue_count,
		"spawned": spawned_total,
		"completed": completed_total,
		"rejected": rejected_total,
		"delay_seconds": total_delay_seconds,
		"throughput_per_minute": float(completed_total) * 60.0 / maxf(float(current_tick) / 20.0, 0.05)
	}

func _spawn_occupied(candidate: CivicVehicleAgent) -> bool:
	# Validate full oriented collider volume: player, pedestrians, cars, props.
	# Vehicle footprint helper ignores supporting road/terrain floor surfaces.
	if not candidate.people_clear_at(candidate.global_transform) or candidate.footprint_blocked_at(candidate.global_transform):
		return true
	for other in active_vehicles:
		if not is_instance_valid(other) or not other.active:
			continue
		var offset: Vector3 = other.global_position - candidate.global_position
		offset.y = 0.0
		if offset.length_squared() < spawn_clearance_m * spawn_clearance_m:
			return true
	return false

## GAME-019: background vehicles are ordered by snapshot slot, never
## runtime ObjectDB IDs. RNG state is decimal text because JSON's float
## numbers cannot round-trip every signed 64-bit RNG state.
func snapshot() -> Dictionary:
	var cars: Array[Dictionary] = []
	for car in active_vehicles:
		if not is_instance_valid(car) or not car.active or car.profile == null:
			continue
		var route_ids: Array[int] = []
		for lane_id in car.route:
			route_ids.append(lane_id)
		cars.append({
			"route": route_ids,
			"route_index": car.current_route_index,
			"lane_distance": car.lane_distance_m,
			"speed": car.speed_mps,
			"target_speed": car.target_speed_mps,
			"stop_requested": car.stop_requested,
			"obstacle_checks": car.physics_obstacle_checks_enabled,
			"delay": float(_vehicle_delay.get(car.get_instance_id(), 0.0)),
			"profile": {
				"max_speed": car.profile.maximum_speed_mps,
				"acceleration": car.profile.acceleration_mps2,
				"braking": car.profile.braking_mps2,
				"turn_rate": car.profile.turn_rate_radians,
				"vehicle_mask": car.profile.vehicle_mask
			}
		})
	return {
		"schema_version": 1,
		"seed": seed,
		"city_mode": city_mode,
		"road_geometry_revision": road_graph.geometry_revision if road_graph != null else 0,
		"current_tick": current_tick,
		"rng_state": str(rng.state),
		"spawned_total": spawned_total,
		"completed_total": completed_total,
		"rejected_total": rejected_total,
		"total_delay_seconds": total_delay_seconds,
		"cars": cars
	}

static func _finite_number(value: Variant, minimum: float, maximum: float) -> bool:
	if not (value is float or value is int):
		return false
	var number: float = float(value)
	return is_finite(number) and number >= minimum and number <= maximum

static func _whole(value: Variant, minimum: int, maximum: int) -> bool:
	if not _finite_number(value, float(minimum), float(maximum)):
		return false
	return float(value) == floorf(float(value))

const LEGACY_MIGRATION_ANCHOR_M: float = 10.0
const LEGACY_QUEUE_MIN_CENTER_GAP_M: float = 3.50

## Preserve old approach/exit distance near the intersections so a rewind
## doesn't move a committed car backward over the stop line. The interior
## of the lane scales between those anchored sections.
static func _migrate_lane_distance(distance: float, old_m: float, new_m: float) -> float:
	if is_equal_approx(old_m, new_m):
		return minf(distance, new_m)
	var anchor: float = LEGACY_MIGRATION_ANCHOR_M
	if distance <= anchor:
		return distance
	if old_m - distance <= anchor:
		return new_m - maxf(0.0, old_m - distance)
	return anchor + (distance - anchor) * (new_m - 2.0 * anchor) / (old_m - 2.0 * anchor)

## Shortening a lane can compress an old queue below the 3 m collider
## footprint. Leave anchored crossing entries/exits alone; give only the
## middle of a shortened lane enough bumper room in saved fleet order.
func _legacy_fleet_placements(data: Dictionary) -> Dictionary:
	var proposed: Dictionary = {}
	if int(data.get("road_geometry_revision", 0)) != 0:
		return {"ok": true, "distances": proposed}
	var by_lane: Dictionary = {}
	var cars: Array = data["cars"]
	for index in range(cars.size()):
		var item: Dictionary = cars[index]
		var lane_id: int = int(item["route"][int(item["route_index"])])
		var lane: CivicLaneData = road_graph.get_lane(lane_id)
		if lane.previous_length_m <= 0.0:
			continue
		var old_m: float = float(item["lane_distance"])
		var length_m: float = lane.length_m()
		proposed[index] = _migrate_lane_distance(old_m, lane.previous_length_m, length_m)
		if length_m < lane.previous_length_m:
			if not by_lane.has(lane_id):
				by_lane[lane_id] = []
			by_lane[lane_id].append({"index": index, "distance": old_m})
	for lane_id in by_lane:
		var lane: CivicLaneData = road_graph.get_lane(lane_id)
		var length_m: float = lane.length_m()
		var anchor: float = LEGACY_MIGRATION_ANCHOR_M
		var gap: float = LEGACY_QUEUE_MIN_CENTER_GAP_M
		var lower: float = anchor
		var upper: float = length_m - anchor
		var moved: Array[Dictionary] = []
		for row in by_lane[lane_id]:
			var distance: float = float(row["distance"])
			var migrated: float = float(proposed[row["index"]])
			if distance <= anchor:
				lower = maxf(lower, migrated + gap)
			elif lane.previous_length_m - distance <= anchor:
				upper = minf(upper, migrated - gap)
			else:
				moved.append(row)
		if moved.is_empty():
			continue
		if upper - lower + 0.0001 < float(moved.size() - 1) * gap:
			return {"ok": false}
		moved.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return float(a["distance"]) < float(b["distance"]) or (
				is_equal_approx(float(a["distance"]), float(b["distance"])) and int(a["index"]) < int(b["index"])))
		for slot in range(moved.size()):
			var index: int = int(moved[slot]["index"])
			var highest: float = upper - float(moved.size() - slot - 1) * gap
			var placed: float = clampf(float(proposed[index]), lower, maxf(lower, highest))
			proposed[index] = placed
			lower = placed + gap
	return {"ok": true, "distances": proposed}

## Never stage a vehicle or overwrite traffic counters before preflight.
func can_restore(data: Variant) -> bool:
	if not (data is Dictionary) or road_graph == null:
		return false
	if not _whole(data.get("schema_version"), 1, 1):
		return false
	if not _whole(data.get("seed"), -1000000000, 1000000000) or int(data["seed"]) != seed:
		return false
	if not (data.get("city_mode") is bool) or bool(data["city_mode"]) != city_mode:
		return false
	if not _whole(data.get("road_geometry_revision", 0), 0, road_graph.geometry_revision):
		return false
	var geometry_revision: int = int(data.get("road_geometry_revision", 0))
	for name in ["current_tick", "spawned_total", "completed_total", "rejected_total"]:
		if not _whole(data.get(name), 0, 1000000000):
			return false
	if int(data["completed_total"]) > int(data["spawned_total"]):
		return false
	if not _finite_number(data.get("total_delay_seconds"), 0.0, 1000000000.0):
		return false
	if not (data.get("rng_state") is String):
		return false
	var state_string: String = data["rng_state"]
	if not state_string.is_valid_int() or str(int(state_string)) != state_string:
		return false
	if not (data.get("cars") is Array) or data["cars"].size() > mini(maximum_active, work_budget.maximum_agents):
		return false
	# Every still-active car was spawned but has not yet completed.
	# Reject impossible generations before allocating replacement physics bodies.
	if int(data["completed_total"]) + data["cars"].size() > int(data["spawned_total"]):
		return false
	for item in data["cars"]:
		if not (item is Dictionary):
			return false
		if not (item.get("route") is Array):
			return false
		var saved_route: Array = item["route"]
		if saved_route.size() < 2 or saved_route.size() > 8:
			return false
		if not _whole(item.get("route_index"), 0, saved_route.size() - 1):
			return false
		if not (item.get("profile") is Dictionary):
			return false
		var parameters: Dictionary = item["profile"]
		for param in ["max_speed", "acceleration", "braking", "turn_rate"]:
			if not _finite_number(parameters.get(param), 0.01, 60.0):
				return false
		if not _whole(parameters.get("vehicle_mask"), 1, 255):
			return false
		if not (item.get("stop_requested") is bool) or not (item.get("obstacle_checks") is bool):
			return false
		for velocity_key in ["speed", "target_speed"]:
			if not _finite_number(item.get(velocity_key), 0.0, float(parameters["max_speed"]) + 0.01):
				return false
		if not _finite_number(item.get("delay"), 0.0, 1000000000.0):
			return false
		var lanes: PackedInt32Array = PackedInt32Array()
		for lane_variant in saved_route:
			if not _whole(lane_variant, 0, 1000000):
				return false
			var lane_id: int = int(lane_variant)
			var lane: CivicLaneData = road_graph.get_lane(lane_id)
			if lane == null or lane.is_wrong_way_connector or not lane.is_vehicle_allowed(int(parameters["vehicle_mask"])):
				return false
			if not lanes.is_empty() and not road_graph.outgoing_legal_lanes(lanes[lanes.size() - 1], int(parameters["vehicle_mask"])).has(lane_id):
				return false
			lanes.append(lane_id)
		var current_lane: CivicLaneData = road_graph.get_lane(lanes[int(item["route_index"])])
		var saved_length_m: float = current_lane.previous_length_m if geometry_revision == 0 and (
			current_lane.previous_length_m > 0.0) else current_lane.length_m()
		if not _finite_number(item.get("lane_distance"), 0.0, saved_length_m + 0.025):
			return false
		# A saved *active* car already at its final endpoint can never
		# complete: advance_fixed() computes zero desired speed and the
		# _travel() completion path is not reached. Refuse that ghost car.
		if int(item["route_index"]) == saved_route.size() - 1 and float(item["lane_distance"]) >= saved_length_m - 0.000001:
			return false
	return true

## GAME-020: a prepared car generation does NOT delete the running traffic.
## Keep old actors/route counters intact until the pedestrian landing places
## have passed all collision probes. Commit is deliberately infallible after
## preflight; abort recovers the original physical actors and collision layers.
var _prepared_restore: Dictionary = {}

func restore_prepared() -> bool:
	return not _prepared_restore.is_empty()

func prepare_restore(data: Variant) -> bool:
	if restore_prepared() or not can_restore(data):
		return false
	var migration: Dictionary = _legacy_fleet_placements(data)
	if not bool(migration.get("ok", false)):
		return false
	var migrant_distances: Dictionary = migration["distances"]
	var disabled: Array[Dictionary] = []
	for old in active_vehicles:
		if not is_instance_valid(old):
			continue
		var body := old.get_node_or_null("CollisionBody") as StaticBody3D
		if body != null:
			disabled.append({"body": body, "layer": body.collision_layer})
			body.collision_layer = 0
	var staged: Array[CivicVehicleAgent] = []
	var staged_delay: Dictionary = {}
	var valid: bool = true
	for index in range(data["cars"].size()):
		var item: Dictionary = data["cars"][index]
		var parameters: Dictionary = item["profile"]
		var vehicle_profile := Profile.new()
		vehicle_profile.maximum_speed_mps = float(parameters["max_speed"])
		vehicle_profile.acceleration_mps2 = float(parameters["acceleration"])
		vehicle_profile.braking_mps2 = float(parameters["braking"])
		vehicle_profile.turn_rate_radians = float(parameters["turn_rate"])
		vehicle_profile.vehicle_mask = int(parameters["vehicle_mask"])
		var route_ids := PackedInt32Array()
		for raw_lane in item["route"]:
			route_ids.append(int(raw_lane))
		var car := VehicleScene.instantiate() as CivicVehicleAgent
		if car == null:
			valid = false
			break
		add_child(car)
		if not car.configure(road_graph, route_ids, vehicle_profile):
			car.free()
			valid = false
			break
		car.current_route_index = int(item["route_index"])
		var lane: CivicLaneData = road_graph.get_lane(car.route[car.current_route_index])
		car.lane_distance_m = minf(float(migrant_distances.get(index, item["lane_distance"])), lane.length_m())
		car.speed_mps = float(item["speed"])
		car.target_speed_mps = float(item["target_speed"])
		car.stop_requested = bool(item["stop_requested"])
		car.physics_obstacle_checks_enabled = bool(item["obstacle_checks"])
		car.clear_lead_observation()
		car._place_on_lane()
		# Apply the same player/pedestrian buffer used by live spawning.
		# A restored car may never be staged on top of a character merely
		# because the smaller hard collider happens not to intersect yet.
		if not car.people_clear_at(car.global_transform) or car.footprint_blocked_at(car.global_transform):
			car.free()
			valid = false
			break
		for earlier in staged:
			var separation: Vector3 = car.global_position - earlier.global_position
			separation.y = 0.0
			if separation.length_squared() < 9.0:
				valid = false
				break
		if not valid:
			car.free()
			break
		staged.append(car)
		staged_delay[car.get_instance_id()] = float(item["delay"])
	if not valid:
		for created in staged:
			if is_instance_valid(created):
				created.free()
		for original in disabled:
			var restored_body: StaticBody3D = original["body"]
			if is_instance_valid(restored_body):
				restored_body.collision_layer = int(original["layer"])
		return false
	_prepared_restore = {"data": (data as Dictionary).duplicate(true),
		"staged": staged, "staged_delay": staged_delay, "old_layers": disabled}
	return true

func abort_restore() -> void:
	if not restore_prepared():
		return
	var prepared: Dictionary = _prepared_restore
	_prepared_restore = {}
	for created in prepared["staged"]:
		if is_instance_valid(created):
			created.free()
	for original in prepared["old_layers"]:
		var body: StaticBody3D = original["body"]
		if is_instance_valid(body):
			body.collision_layer = int(original["layer"])

func commit_restore() -> bool:
	if not restore_prepared():
		return false
	var prepared: Dictionary = _prepared_restore
	_prepared_restore = {}
	var data: Dictionary = prepared["data"]
	# Everything that might fail (route validity, collision queries and
	# instance construction) happened while the old cars were still present.
	for old in active_vehicles:
		if is_instance_valid(old):
			old.free()
	var new_generation: Array[CivicVehicleAgent] = []
	for car in prepared["staged"]:
		new_generation.append(car as CivicVehicleAgent)
	active_vehicles = new_generation
	_vehicle_delay = prepared["staged_delay"]
	# A committed checkpoint changes the authoritative traffic generation
	# and may move the logical clock backwards. Never retain a future decision
	# cursor or sensor observations from the generation that was replaced.
	work_budget.reset_runtime()
	_spawn_backpressure_ticks = 0
	current_tick = int(data["current_tick"])
	spawned_total = int(data["spawned_total"])
	completed_total = int(data["completed_total"])
	rejected_total = int(data["rejected_total"])
	total_delay_seconds = float(data["total_delay_seconds"])
	rng.state = int(data["rng_state"])
	return true

## Backwards-compatible one-shot API for isolated GAME-019 traffic tests.
func restore(data: Variant) -> bool:
	if not prepare_restore(data):
		return false
	return commit_restore()

func _exit_tree() -> void:
	# Avoid leaving colliders disabled if a scene is torn down mid-prepare.
	abort_restore()
