extends SceneTree
## Test-only placement beside the actual mall queue; actual player/car mount
## APIs and authored targets. No fake mounted pointer or award injection.
const MainScene = preload("res://scenes/core/main.tscn")
const Habits = preload("res://scripts/civic/riverfront_habits.gd")
const Repo = preload("res://scripts/core/save_repository.gd")
const PATH := "user://riverfront_habits_vehicle_guard_test.json"
var count: int = 0
var failures: int = 0

func _initialize() -> void:
    call_deferred("_run")

func check(ok: bool, why: String) -> void:
    count += 1
    if not ok:
        failures += 1
        push_error(why)

func _frames(n: int) -> void:
    for i in range(n):
        await physics_frame

func _clean() -> void:
    for suffix in ["", ".bak", ".tmp", ".bak.tmp"]:
        if FileAccess.file_exists(PATH + suffix):
            DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH + suffix))

func _run() -> void:
    _clean()
    var city: Node3D = MainScene.instantiate() as Node3D
    city.checkpoint_path = PATH
    root.add_child(city)
    await _frames(6)
    city.set_process(false)
    city.gameplay_session.set_physics_process(false)
    var actor: CivicPlayerController = city.player
    actor.set_physics_process(false)
    var habits: CivicRiverfrontHabits = city.get_node("RiverfrontHabits")
    habits.set_process(false)
    var mall: Node3D = city.get_node("Neighborhood/SouthRiverfront/MallLobbyActionAnchor")
    var join: Node3D = mall.get_node("Join")
    var desk: Node3D = mall.get_node("Desk")
    var shopper: Node3D = mall.get_node("QueuedShopper")
    var car: CivicDriveableCityCar = city.get_node("PilotPracticeCar")
    var original_car: Transform3D = car.global_transform
    # Synthetic test-only scenario places the existing car in the clear
    # mall floor space beside the real mark; use normal mount validation.
    var car_at: Vector3 = car.ground_at(join.global_position + Vector3(0,0.20,0))
    check(car_at.is_finite(),"actual mall floor supports the parked test car")
    if not car_at.is_finite():
        city.free()
        quit(1)
        return
    car.global_position = car_at
    car.global_rotation = Vector3.ZERO
    actor.global_position = car.to_global(Vector3(1.20,0.07,0))
    actor.velocity = Vector3.ZERO
    await _frames(3)
    check(actor.global_position.distance_to(join.global_position) <= Habits.WAIT_RADIUS,"on-foot avatar reaches actual queue mark within waiting radius")
    join.call("interact",actor)
    check(habits.local_feedback().contains("joined behind"),"actual queue begins while on foot")
    habits._process(0.5)
    check(habits._queue == Habits.Queue.WAITING,"initial waiting progression exists")
    var mounted: bool = actor.enter_city_car(car)
    check(mounted and actor.city_car == car and car.has_driver(),"normal real player/car mount succeeds beside queue")
    if not mounted:
        city.free()
        quit(1)
        return
    check(actor.global_position.distance_to(join.global_position) <= Habits.WAIT_RADIUS,"mounted car is still within actual wait region")
    check(habits.local_feedback().is_empty(),"on-foot activity prompt hidden while car-mounted")
    habits._process(Habits.WAIT_TIME + 0.2)
    check(habits._queue == Habits.Queue.NOT_JOINED and is_zero_approx(habits._wait_time),"car mount abandons on-foot wait rather than earning a turn")
    check(shopper.visible and not city.gameplay_session.metrics.processed_events.has(Habits.MALL_EVENT),"waiting shopper remains and mounted avatar earns no queue receipt")
    join.call("interact",actor)
    check(habits._queue == Habits.Queue.NOT_JOINED,"even a direct existing queue target interaction rejects a mounted car")
    actor.set_physics_process(true)
    await _frames(40)
    check(actor.exit_city_car() and actor.city_car == null,"actual valid stopped car dismount restores on-foot state")
    if actor.city_car != null:
        city.free()
        quit(1)
        return
    actor.set_physics_process(false)
    car.global_transform = original_car
    car.force_update_transform()
    actor.global_position = join.global_position + Vector3(0,0.07,0.50)
    await _frames(3)
    join.call("interact",actor)
    check(habits._queue == Habits.Queue.WAITING and is_zero_approx(habits._wait_time),"dismounted player must rejoin from zero")
    habits._process(0.25)
    # Preserve the earlier actual bike interruption contract as well.
    var bike: CivicRideableBike = city.get_node("PilotPracticeBike")
    var original_bike: Transform3D = bike.global_transform
    bike.global_position = car_at
    bike.global_rotation = Vector3.ZERO
    bike.force_update_transform()
    actor.global_position = bike.global_position + Vector3(0.95,0.07,0)
    await _frames(3)
    var bike_mounted: bool = actor.mount_bike(bike)
    check(bike_mounted and actor.ridden_bike == bike and bike.rider == actor,"actual existing bike mount succeeds beside the queue")
    if not bike_mounted:
        city.free()
        quit(1)
        return
    check(habits.local_feedback().is_empty(),"earlier bike-mounted prompt suppression unchanged")
    habits._process(Habits.WAIT_TIME + 0.2)
    check(habits._queue == Habits.Queue.NOT_JOINED and is_zero_approx(habits._wait_time) and shopper.visible,"earlier bike interruption resets waiting without rewarding")
    actor.set_physics_process(true)
    await _frames(40)
    check(actor.dismount_bike() and actor.ridden_bike == null,"normal stopped bike dismount succeeds")
    if actor.ridden_bike != null:
        city.free()
        quit(1)
        return
    actor.set_physics_process(false)
    bike.global_transform = original_bike
    bike.force_update_transform()
    actor.global_position = join.global_position + Vector3(0,0.07,0.50)
    await _frames(3)
    join.call("interact",actor)
    check(habits._queue == Habits.Queue.WAITING and is_zero_approx(habits._wait_time),"after both real vehicle interruptions the on-foot wait restarts from zero")
    habits._process(Habits.WAIT_TIME)
    check(habits._queue == Habits.Queue.CALLED and not city.gameplay_session.metrics.processed_events.has(Habits.MALL_EVENT),"real repeated on-foot wait calls turn but does not award yet")
    actor.global_position = desk.global_position + Vector3(0,0.07,0.50)
    desk.call("interact",actor)
    check(city.gameplay_session.metrics.processed_events.has(Habits.MALL_EVENT),"reaching real counter after valid wait earns existing receipt")
    var receipt_count: int = city.gameplay_session.metrics.history.size()
    desk.call("interact",actor)
    check(city.gameplay_session.metrics.history.size() == receipt_count,"no repeated receipt even after vehicle interruption")
    check(city._save_gameplay_checkpoint(),"actual V2 generation saves valid on-foot earned receipt: " + city.status_label.text)
    var selected: Dictionary = Repo.read_save_detail(PATH)
    check(bool(selected.get("ok",false)) and city._load_gameplay_checkpoint(selected),"actual selected V2 checkpoint reloads earned activity receipt")
    habits._process(0.0)
    check(city.gameplay_session.metrics.processed_events.has(Habits.MALL_EVENT) and city.gameplay_session.metrics.history.size() == receipt_count and not shopper.visible,"restored queue receipt and physical completed shopper state retained")
    desk.call("interact",actor)
    check(city.gameplay_session.metrics.history.size() == receipt_count,"reload and counter retry cannot duplicate reward")
    city.free()
    _clean()
    print(("CIVIC_CHAOS_RIVERFRONT_HABITS_VEHICLE_GUARD_PASS" if failures==0 else "CIVIC_CHAOS_RIVERFRONT_HABITS_VEHICLE_GUARD_FAIL") + " checks=%d failures=%d" % [count,failures])
    quit(0 if failures==0 else 1)
