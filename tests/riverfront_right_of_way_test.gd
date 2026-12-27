extends SceneTree

const Priority = preload("res://scripts/civic/riverfront_right_of_way.gd")
const South = preload("res://scripts/world/world_005_south_riverfront.gd")
const METRICS = preload("res://scripts/civic/city_metrics.gd")
var checks := 0
var failures := 0

func _initialize() -> void:
    call_deferred("_run")

func expect(ok: bool, detail: String) -> void:
    checks += 1
    if not ok:
        failures += 1
        push_error(detail)

func frames(count: int) -> void:
    for i in range(count):
        await physics_frame

func pose(driver: CivicPlayerController, bike: CivicRideableBike, at: Vector3, heading: float) -> void:
    driver.global_position = at
    driver.velocity = Vector3.ZERO
    driver._bike_speed = 0.0
    driver._bike_heading = heading
    bike.global_rotation.y = heading

func brake(for_frames: int) -> void:
    Input.action_press("jump")
    await frames(for_frames)
    Input.action_release("jump")

func _block(parent: Node3D, at: Vector3) -> StaticBody3D:
    var body := StaticBody3D.new()
    body.collision_layer = 4
    body.collision_mask = 0
    body.position = at
    var shape := BoxShape3D.new()
    shape.size = Vector3(1.55,1.1,1.55)
    var hit := CollisionShape3D.new()
    hit.position.y = 0.7
    hit.shape = shape
    body.add_child(hit)
    parent.add_child(body)
    return body

func _run() -> void:
    var world = (load("res://scenes/core/main.tscn") as PackedScene).instantiate()
    root.add_child(world)
    await frames(3)
    var driver: CivicPlayerController = world.player
    var course := world.get_node_or_null("RiverfrontDriving/RightOfWay") as CivicRiverfrontRightOfWay
    var bike := world.get_node_or_null("RiverfrontPracticeBike") as CivicRideableBike
    expect(course != null and bike != null, "Main wires course and bike")
    if course == null or bike == null:
        world.free()
        quit(1)
        return
    var zone := world.get_node("Neighborhood/SouthRiverfront")
    expect(zone.has_node("PracticeZebra_0") and zone.has_node("PracticeStopLine_-1")
        and zone.has_node("CrossingSouthRamp"), "canonical zebra, line and physical foot ramp exist")
    var z: float = South.PRACTICE_CROSSING.z
    var x: float = South.PRACTICE_CROSSING.x
    driver.global_position = Vector3(x-8,0.13,z-1.45)
    await frames(55)
    expect(course._walk == Priority.Walk.WAITING and not course._van_active, "walking past does not trigger either driving lesson")
    driver.global_position = Vector3(-22,0.15,208.45)
    await frames(2)
    world.touch_layer.interact_requested.emit()
    expect(driver.ridden_bike == bike, "mobile Use mounts actual practice bike")
    if driver.ridden_bike != bike:
        world.free()
        quit(1)
        return
    var ledger: CivicCityMetrics = world.gameplay_session.metrics
    var passing_car := _block(world,Vector3(x+5,0.06,z+1.3))
    pose(driver,bike,Vector3(x-10.7,0.05,z-1.45),-PI*0.5)
    Input.action_press("move_forward")
    await frames(45)
    Input.action_release("move_forward")
    expect(course._walk == Priority.Walk.WAITING and driver.velocity.length() > 1.0, "moving bike does not release pedestrian")
    await brake(52)
    expect(course._walk == Priority.Walk.WAITING, "actual opposing road body prevents an unsafe crossing start")
    passing_car.free()
    await frames(45)
    expect(course._walk == Priority.Walk.CROSSING and course._pedestrian.position.z > Priority.PED_START_Z + 0.3,
        "full stop releases animated pedestrian into actual zebra")
    Input.action_press("move_forward")
    await frames(22)
    Input.action_release("move_forward")
    await brake(45)
    expect(not course._kept_stopped and not ledger.processed_events.has(Priority.CROSS_EVENT), "moving early invalidates credit")
    await frames(468)
    expect(not ledger.processed_events.has(Priority.CROSS_EVENT), "failed crossing cannot award at far curb")
    pose(driver,bike,Vector3(x-26,0.05,z-1.45),-PI*0.5)
    await frames(16)
    expect(course._walk == Priority.Walk.WAITING, "leaving practice area resets failed attempt")
    pose(driver,bike,Vector3(x-10.8,0.05,z-1.45),-PI*0.5)
    Input.action_press("move_forward")
    await frames(48)
    Input.action_release("move_forward")
    await brake(57)
    expect(not ledger.processed_events.has(Priority.CROSS_EVENT) and course._walk == Priority.Walk.CROSSING,
        "no credit until the whole crossing is clear")
    await frames(410)
    expect(ledger.processed_events.has(Priority.CROSS_EVENT) and course._pedestrian.position.z >= Priority.PED_END_Z - 0.01,
        "real stop earns credit only after the pedestrian reaches the far side")
    var start_at := Vector3(32,0.05,z+1.25)
    pose(driver,bike,start_at,PI*0.5)
    await frames(150)
    expect(course._van_active and course._van.position.x < Priority.VAN_START_X - 0.65, "westbound approach spawns a moving practice ambulance")
    expect(course._van.position.x > start_at.x + 2.1 and not ledger.processed_events.has(Priority.VAN_EVENT),
        "ambulance physically waits behind the lane-blocking bike; no reward")
    course._van_elapsed = Priority.VAN_TIMEOUT
    await frames(70)
    expect(not course._van_active and not ledger.processed_events.has(Priority.VAN_EVENT),
        "a blocked drill expires without respawning instantly or awarding credit")
    pose(driver,bike,Vector3(35,0.05,z-1.8),-PI*0.5)
    await frames(8)
    pose(driver,bike,start_at,PI*0.5)
    await frames(80)
    expect(course._van_active, "leave and re-enter the approach to retry the ambulance drill")
    # Test setup seeds the approach to the bay after the rider has pulled
    # alongside the kerb. Real throttle and brake complete the maneuver.
    var bay: Vector3 = South.TRAINING_BAY
    pose(driver,bike,bay + Vector3(6.0,0,0),PI*0.5)
    Input.action_press("move_forward")
    for i in range(105):
        await physics_frame
        if driver.global_position.x <= bay.x + 1.5:
            break
    Input.action_release("move_forward")
    await brake(44)
    expect(South.training_bay_fits(driver.global_position,bike.global_rotation.y),
        "real bike enters marked bay through throttle and brake")
    expect(not ledger.processed_events.has(Priority.VAN_EVENT), "being in the bay is not enough before vehicle passes")
    await frames(235)
    expect(ledger.processed_events.has(Priority.VAN_EVENT), "waiting in the lay-by lets actual ambulance pass")
    await frames(360)
    expect(not course._van_active and not course._van.visible and course._van.collision_layer == 0,
        "practice ambulance clears the road and despawns")
    expect(world._active_call_service == null and int(ledger.scores["safety"]) >= 518,
        "drills award safety without requesting false emergency dispatch")
    var restored := METRICS.new()
    expect(restored.restore(ledger.snapshot()) and restored.processed_events.has(Priority.CROSS_EVENT)
        and restored.processed_events.has(Priority.VAN_EVENT), "existing save ledger retains both one-time credits")
    var saved_events: int = ledger.processed_events.size()
    pose(driver,bike,start_at,PI*0.5)
    await frames(120)
    expect(not course._van_active and ledger.processed_events.size() == saved_events,
        "repeat approach cannot spawn a completed drill or farm rewards")
    var audio: CivicAudio = world.get_node("CivicAudio")
    expect(await audio.drain_owned_audio(), "actual scene-owned playback released before deliberate immediate quit")
    world.free()
    print("RIVERFRONT_RIGHT_OF_WAY %d checks, %d failures" % [checks,failures])
    quit(0 if failures == 0 else 1)
