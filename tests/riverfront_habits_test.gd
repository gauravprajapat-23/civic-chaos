extends SceneTree
## Smoke the real interaction props, progression, and existing checkpoint ledger.

const Habits = preload("res://scripts/civic/riverfront_habits.gd")
const Gameplay = preload("res://scripts/civic/gameplay_session.gd")
var _checks: int = 0
var _failures: int = 0

func _initialize() -> void:
    call_deferred("_run")

func _expect(ok: bool, detail: String) -> void:
    _checks += 1
    if not ok:
        _failures += 1
        push_error("Riverfront habits: " + detail)

func _approach(actor: Node3D, target: Node3D, offset: Vector3 = Vector3(0, 0.12, 0.5)) -> void:
    actor.global_position = target.global_position + offset

func _run() -> void:
    var world := Node3D.new()
    root.add_child(world)
    var actor := Node3D.new()
    world.add_child(actor)
    var stranger := Node3D.new()
    world.add_child(stranger)
    var park := Node3D.new()
    park.position = Vector3(-22, 0.12, 173)
    world.add_child(park)
    var mall := Node3D.new()
    mall.position = Vector3(22, 0.12, 176)
    world.add_child(mall)
    var civic := Gameplay.new() as CivicGameplaySession
    world.add_child(civic)
    _expect(civic.configure(world, actor), "configure the same civic session that Main uses")
    civic.set_physics_process(false)
    var before := civic.snapshot()
    var habits := Habits.new() as CivicRiverfrontHabits
    world.add_child(habits)
    _expect(habits.configure(actor, civic, park, mall), "both physical anchors configure")
    habits.set_process(false)
    var can := park.get_node("Can") as CivicRiverfrontHabitTarget
    var recycling := park.get_node("Recycle") as CivicRiverfrontHabitTarget
    var rubbish := park.get_node("Rubbish") as CivicRiverfrontHabitTarget
    var join := mall.get_node("Join") as CivicRiverfrontHabitTarget
    var desk := mall.get_node("Desk") as CivicRiverfrontHabitTarget
    for prop in [can, recycling, rubbish, join, desk]:
        _expect(prop.is_in_group("civic_riverfront_targets") and prop.collision_layer == 16 and prop.collision_mask == 0,
            "%s is a real, nonblocking E/USE interaction" % prop.name)
    can.interact(actor)
    _expect(can.visible, "reject activation from far away")
    _approach(stranger, can)
    can.interact(stranger)
    _expect(can.visible, "reject another actor")
    _approach(actor, recycling)
    recycling.interact(actor)
    _expect(habits.local_feedback().contains("first"), "bin requires walking over to pick up the can")
    _approach(actor, can)
    can.interact(actor)
    _expect(not can.visible and habits.local_feedback().contains("Which bin"), "pickup removes the prop and guides sorting")
    _approach(actor, rubbish)
    rubbish.interact(actor)
    _expect(habits.local_feedback().contains("try the Cans") and not civic.metrics.processed_events.has(Habits.PARK_EVENT),
        "wrong bin gives specific feedback, no reward, and lets player try again")
    _expect(not can.visible, "wrong bin does not drop carried item")
    _approach(actor, recycling)
    recycling.interact(actor)
    _expect(civic.metrics.processed_events.has(Habits.PARK_EVENT), "correct bin claims verified civic event")
    var count := civic.metrics.history.size()
    recycling.interact(actor)
    _expect(civic.metrics.history.size() == count, "reusing the bin cannot farm score")

    _approach(actor, desk)
    desk.interact(actor)
    _expect(habits.local_feedback().contains("ahead of you") and not civic.metrics.processed_events.has(Habits.MALL_EVENT),
        "skipping queue gives consequence, not score")
    _approach(actor, join, Vector3(-2, 0, 0))
    join.interact(actor)
    _expect(habits.local_feedback().contains("Stand on"), "must reach the queue line, not just interact nearby")
    _approach(actor, join)
    join.interact(actor)
    _expect(habits.local_feedback().contains("joined behind"), "join the actual marked queue")
    habits._process(0.5)
    var shopper: Node3D = mall.get_node("QueuedShopper")
    _expect(shopper.position.z < -1.3, "the shopper visibly walks forward")
    _approach(actor, desk)
    habits._process(0.2)
    _expect(habits.local_feedback().contains("stepped out"), "leaving the line cancels the wait")
    desk.interact(actor)
    _expect(not civic.metrics.processed_events.has(Habits.MALL_EVENT), "cannot claim the abandoned wait")
    _approach(actor, join)
    join.interact(actor)
    habits._process(Habits.WAIT_TIME - 0.2)
    _expect(shopper.visible and not habits.local_feedback().contains("Your turn"), "the actual wait must finish")
    habits._process(0.3)
    _expect(not shopper.visible and habits.local_feedback().contains("Your turn"), "shopper leaves and next turn is called")
    _expect(not civic.metrics.processed_events.has(Habits.MALL_EVENT), "waiting alone does not claim the counter action")
    _approach(actor, desk)
    desk.interact(actor)
    _expect(civic.metrics.processed_events.has(Habits.MALL_EVENT), "serve only after waiting and reaching the counter")
    var saved: Dictionary = JSON.parse_string(JSON.stringify(civic.snapshot()))
    _expect(civic.restore(saved), "ordinary JSON save restores both civic outcomes")
    habits._process(0.0)
    _expect(not can.visible and not shopper.visible, "both visuals reflect already-claimed ledger after load")
    count = civic.metrics.history.size()
    desk.interact(actor)
    _expect(civic.metrics.history.size() == count, "loading then interacting does not duplicate a reward")
    _expect(civic.restore(before), "a checkpoint from before civic habits remains accepted")
    habits._process(0.0)
    _expect(can.visible and shopper.visible, "older saves have uncompleted civic activities, not corrupted state")
    world.free()
    print("RIVERFRONT_HABITS %d checks, %d failures" % [_checks, _failures])
    quit(1 if _failures else 0)
