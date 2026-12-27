extends SceneTree
const Drive = preload("res://scripts/civic/riverfront_driving.gd")
const South = preload("res://scripts/world/world_005_south_riverfront.gd")
var checks: int = 0
var failures: int = 0

func _initialize() -> void:
    call_deferred("_run")

func expect(ok: bool, detail: String) -> void:
    checks += 1
    if not ok:
        failures += 1
        push_error(detail)

func sample(at: Vector3, step: Vector3) -> Drive.Lane:
    return Drive.lane_state(at, step, 0.1)

func frames(count: int) -> void:
    for i in range(count):
        await physics_frame

func pose(driver: CivicPlayerController, bike: CivicRideableBike, at: Vector3, yaw: float) -> void:
    driver.global_position = at
    driver.velocity = Vector3.ZERO
    driver._bike_speed = 0.0
    driver._bike_heading = yaw
    bike.global_rotation.y = yaw

func _run() -> void:
    var z: float = South.WEST_ARRIVAL.z
    var east := Vector3(0.5,0,0)
    var west := -east
    var north := Vector3(0,0.15,z-1.4)
    var south := Vector3(0,0.15,z+1.4)
    expect(sample(north,east) == Drive.Lane.CORRECT, "north lane goes east")
    expect(sample(south,west) == Drive.Lane.CORRECT, "south lane goes west")
    expect(sample(north,west) == Drive.Lane.WRONG and sample(south,east) == Drive.Lane.WRONG, "wrong-way in either lane")
    expect(sample(north,Vector3.ZERO) == Drive.Lane.NEUTRAL, "parked vehicles aren't wrong way")
    expect(sample(north,Vector3(0.3,0,0.28)) == Drive.Lane.NEUTRAL, "cross-lane maneuver isn't wrong way")
    expect(sample(Vector3(0,0,z),east) == Drive.Lane.NEUTRAL, "centerline is neutral")
    expect(sample(Vector3(42,0,z-1.4),west) == Drive.Lane.OUTSIDE, "ignore bends")
    expect(sample(Vector3(0,0,z+4.7),east) == Drive.Lane.OUTSIDE, "ignore bay and shoulders")
    expect(sample(Vector3(0,2.0,z-1.4),west) == Drive.Lane.OUTSIDE, "ignore overhead")
    expect(Drive.fits_training_bay(South.TRAINING_BAY,PI*0.5), "parallel motorcycle fits")
    expect(not Drive.fits_training_bay(South.TRAINING_BAY,0.0), "perpendicular motorcycle intrudes")
    expect(not Drive.fits_training_bay(South.TRAINING_BAY - Vector3(0,0,0.85),PI*0.5), "partially outside bay does not count")
    var world = (load("res://scenes/core/main.tscn") as PackedScene).instantiate()
    root.add_child(world)
    await frames(3)
    var driver: CivicPlayerController = world.player
    var practice := world.get_node_or_null("RiverfrontDriving") as CivicRiverfrontDriving
    var bike := world.get_node_or_null("RiverfrontPracticeBike") as CivicRideableBike
    expect(practice != null and bike != null, "shipped Main creates coach and starter bike")
    if practice == null or bike == null:
        world.free()
        quit(1)
        return
    var graph: CivicRoadGraph = world.get_node("FourWayJunction").get("road_graph")
    expect(sample(graph.get_lane(1102).centerline[1] + Vector3(10,0,0),east) == Drive.Lane.CORRECT,
        "coach east arrow agrees with actual NPC graph")
    expect(sample(graph.get_lane(1103).centerline[1] - Vector3(10,0,0),west) == Drive.Lane.CORRECT,
        "coach west arrow agrees with actual NPC graph")
    driver.global_position = Vector3(-22,0.15,208.45)
    await frames(2)
    world.touch_layer.interact_requested.emit()
    expect(driver.ridden_bike == bike, "mobile USE mounts the visibly parked starter motorcycle")
    if driver.ridden_bike != bike:
        world.free()
        quit(1)
        return
    var ledger: CivicCityMetrics = world.gameplay_session.metrics
    pose(driver,bike,Vector3(5,0.05,z-1.4),PI*0.5)
    await frames(2)
    Input.action_press("move_forward")
    await frames(95)
    Input.action_release("move_forward")
    expect(driver.global_position.x < 0, "wrong-way sample actually rode west with real player physics")
    expect(practice.local_feedback().contains("Wrong way"), "real sustained wrong-way ride shows warning")
    expect(not ledger.processed_events.has(Drive.LANE_EVENT), "unsafe ride earns no reward")
    pose(driver,bike,Vector3(-27,0.05,z-1.4),-PI*0.5)
    await frames(2)
    Input.action_press("move_forward")
    await frames(202)
    Input.action_release("move_forward")
    expect(driver.global_position.x > -2, "correct run actually covered the lane with player physics")
    expect(ledger.processed_events.has(Drive.LANE_EVENT), "stable real ride earns lane credit")
    pose(driver,bike,South.TRAINING_BAY - Vector3(0,0,0.9),PI*0.5)
    await frames(85)
    expect(not ledger.processed_events.has(Drive.PARK_EVENT), "standing partly in traffic cannot earn parking credit")
    # A test-only reposition resets attempt progress. Enter the bay from
    # a moving rider pose without teleporting again while the coach samples.
    pose(driver,bike,Vector3(34,0.05,z+1.85),PI*0.5)
    await frames(2)
    Input.action_press("move_forward")
    await frames(74)
    Input.action_release("move_forward")
    expect(practice._has_ridden, "actual ride arms the parking lesson")
    practice.set_physics_process(false)
    pose(driver,bike,South.TRAINING_BAY + Vector3(6.0,0,0),PI*0.5)
    await frames(2)
    practice._previous = driver.global_position
    practice.set_physics_process(true)
    Input.action_press("move_forward")
    for i in range(130):
        await physics_frame
        if driver.global_position.x <= South.TRAINING_BAY.x + 1.5:
            break
    Input.action_release("move_forward")
    Input.action_press("jump")
    await frames(125)
    Input.action_release("jump")
    expect(Drive.fits_training_bay(driver.global_position,bike.global_rotation.y),
        "real throttle and brake stop the bike inside the painted bay")
    expect(ledger.processed_events.has(Drive.PARK_EVENT), "stationary aligned bike inside actual bay earns parking credit")
    expect(int(ledger.scores["safety"]) == 514, "both activities award exactly 14 safety")
    await frames(94)
    expect(int(ledger.scores["safety"]) == 514, "parking does not award repeated credit")
    var saved := CivicCityMetrics.new()
    expect(saved.restore(ledger.snapshot()) and saved.processed_events.has(Drive.LANE_EVENT)
        and saved.processed_events.has(Drive.PARK_EVENT), "ledger preserves both lessons on restore")
    var audio: CivicAudio = world.get_node("CivicAudio")
    expect(await audio.drain_owned_audio(), "actual scene-owned playback released before deliberate immediate quit")
    world.free()
    print("RIVERFRONT_DRIVING %d checks, %d failures" % [checks,failures])
    quit(1 if failures > 0 else 0)
