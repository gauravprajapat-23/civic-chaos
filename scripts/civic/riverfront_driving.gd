class_name CivicRiverfrontDriving
extends Node
## Optional motorcycle practice on the marked two-way river road.
## Read actual displacement after the controller runs; never change bike input,
## NPC routes, traffic rules, or the campaign. A save only retains earned credit.
signal feedback_changed(message: String)

const South = preload("res://scripts/world/world_005_south_riverfront.gd")
const LANE_EVENT := "riverfront_driving:kept_left"
const PARK_EVENT := "riverfront_driving:parked_clear"
const CLEAN_DISTANCE: float = 24.0
const WRONG_SECONDS: float = 0.45
const STOP_SECONDS: float = 1.25
const DISTRICT_FEEDBACK_S: float = 4.0
enum Lane { OUTSIDE, NEUTRAL, CORRECT, WRONG }

var right_of_way: CivicRiverfrontRightOfWay
var speed_practice: CivicRiverfrontSpeedPractice
var _driver: CivicPlayerController
var _session: CivicGameplaySession
var _ledger: CivicCityMetrics
var _bike: CivicRideableBike
var _previous := Vector3.ZERO
var _clean_m: float = 0.0
var _wrong_time: float = 0.0
var _stop_time: float = 0.0
var _has_ridden: bool = false
var _message: String = ""
var _message_time: float = 0.0

func configure(driver: CivicPlayerController, session: CivicGameplaySession, spawner: CivicTrafficSpawner = null) -> void:
    _driver = driver
    _session = session
    process_mode = Node.PROCESS_MODE_PAUSABLE
    process_physics_priority = 10 # sample after CivicPlayerController has moved
    if is_instance_valid(spawner):
        right_of_way = CivicRiverfrontRightOfWay.new()
        right_of_way.name = "RightOfWay"
        add_child(right_of_way)
        right_of_way.configure(driver, session, spawner)
        right_of_way.feedback_changed.connect(func(copy: String) -> void: feedback_changed.emit(copy))
        var coach:=CivicRiverfrontSpeedPractice.new()
        coach.name="ControlledSpeedPractice"
        add_child(coach)
        if coach.configure(driver,session,spawner.road_graph,right_of_way):
            speed_practice=coach
            coach.feedback_changed.connect(func(copy: String) -> void: feedback_changed.emit(copy))
        else:
            coach.queue_free()

static func lane_state(at: Vector3, travel: Vector3, delta: float) -> Lane:
    var a: Vector3 = South.WEST_ARRIVAL
    var b: Vector3 = South.EAST_ARRIVAL
    var side: float = at.z - a.z
    # Bends, markings at the center, shoulders and vertical overlaps aren't lanes.
    if at.x < a.x + 9.0 or at.x > b.x - 9.0 or absf(at.y - a.y) > 0.7 or absf(side) > South.ROAD_WIDTH * 0.5 - 0.45:
        return Lane.OUTSIDE
    if absf(side) < 0.65 or delta <= 0.0 or absf(travel.x) < 1.4 * delta or absf(travel.z) > absf(travel.x) * 0.45:
        return Lane.NEUTRAL
    # The graph is left-side: eastbound uses the north half (smaller Z).
    return Lane.CORRECT if travel.x * side < 0.0 else Lane.WRONG

static func fits_training_bay(at: Vector3, yaw: float) -> bool:
    return South.training_bay_fits(at,yaw)

func _physics_process(delta: float) -> void:
    if not is_instance_valid(_driver) or not is_instance_valid(_session) or delta <= 0.0:
        return
    _message_time = maxf(0.0, _message_time - delta)
    var next_bike: CivicRideableBike = _driver.ridden_bike
    if _ledger != _session.metrics or _bike != next_bike:
        _ledger = _session.metrics
        _bike = next_bike
        _previous = _driver.global_position
        _reset_progress()
        return
    if not is_instance_valid(_bike):
        return
    var here: Vector3 = _driver.global_position
    var travel: Vector3 = here - _previous
    _previous = here
    if travel.length() > 20.0 * delta + 0.08:
        _reset_progress() # teleports and respawns aren't driving
        return
    var lane: Lane = lane_state(here, travel, delta)
    var forward: Vector3 = -_bike.global_transform.basis.z
    if lane != Lane.OUTSIDE and forward.dot(travel) < -0.001:
        lane = Lane.NEUTRAL # reversing out of trouble is not a drive-through
    if lane == Lane.WRONG:
        _clean_m = 0.0
        var already_warned: bool = _wrong_time >= WRONG_SECONDS
        _wrong_time += delta
        if not already_warned and _wrong_time >= WRONG_SECONDS:
            _say("Wrong way: slow down and follow the left-lane arrows when clear. Don't cut across traffic.")
    else:
        _wrong_time = 0.0
        if lane == Lane.OUTSIDE or (lane == Lane.NEUTRAL and Vector2(travel.x, travel.z).length() > 1.4 * delta):
            _clean_m = 0.0
        elif lane == Lane.CORRECT and not _ledger.processed_events.has(LANE_EVENT):
            _clean_m += absf(travel.x)
            if _clean_m >= CLEAN_DISTANCE:
                if _award(LANE_EVENT, 8, "riverfront_kept_left"):
                    _say("Left lane held. Predictable driving keeps oncoming traffic moving safely.")
    if lane in [Lane.CORRECT, Lane.WRONG]:
        _has_ridden = true
    var parking_near: bool = Vector2(here.x - South.TRAINING_BAY.x, here.z - South.TRAINING_BAY.z).length() <= 7.0
    if not _has_ridden or not parking_near or not fits_training_bay(here, _bike.global_rotation.y) \
            or Vector2(travel.x, travel.z).length() > 0.25 * delta \
            or Vector2(_driver.velocity.x, _driver.velocity.z).length() > 0.3:
        _stop_time = 0.0
    elif not _ledger.processed_events.has(PARK_EVENT):
        _stop_time += delta
        if _stop_time >= STOP_SECONDS and _award(PARK_EVENT, 6, "riverfront_parked_clear"):
            _say("Parked clear! The traffic lane and the waterfront path are both open.")

func local_feedback() -> String:
    if is_instance_valid(right_of_way):
        var priority_copy: String = right_of_way.local_feedback()
        if not priority_copy.is_empty():
            return priority_copy
    if is_instance_valid(speed_practice):
        var speed_copy: String=speed_practice.local_feedback()
        if not speed_copy.is_empty(): return speed_copy
    if _ledger == null or not is_instance_valid(_driver) or not is_instance_valid(_driver.ridden_bike):
        return ""
    var at := _driver.global_position
    var road_z: float = South.WEST_ARRIVAL.z
    if absf(at.x) > 48.0 or at.z < road_z - 5.2 or at.z > road_z + 6.1:
        return ""
    if _message_time > 0.0:
        return _message
    if _wrong_time >= WRONG_SECONDS:
        return "Riverfront Drive | Wrong way. Slow down and follow the left-lane arrows when clear."
    if absf(at.x - South.TRAINING_BAY.x) < 6.0 and at.z > road_z + 2.2 \
            and not _ledger.processed_events.has(PARK_EVENT):
        return "Riverfront Drive | Brake with the whole bike inside the marked bay."
    if not _ledger.processed_events.has(LANE_EVENT):
        return "Riverfront Drive | Follow the arrows and hold the left lane."
    if not _ledger.processed_events.has(PARK_EVENT):
        return "Riverfront Drive | Try stopping entirely inside the marked bike bay."
    return ""

func _reset_progress() -> void:
    _clean_m = 0.0
    _wrong_time = 0.0
    _stop_time = 0.0
    _has_ridden = false
    _message_time = 0.0

func _award(id: String, safety: int, reason: String) -> bool:
    return _ledger.apply_outcome(id, maxi(_session.tick, _ledger.last_tick), {"safety": safety}, reason)

func _say(copy: String) -> void:
    _message = "Riverfront Drive | " + copy
    _message_time = DISTRICT_FEEDBACK_S
    feedback_changed.emit(_message)
