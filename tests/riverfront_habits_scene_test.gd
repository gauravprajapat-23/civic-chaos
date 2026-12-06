extends SceneTree
## Verify desktop E and mobile USE both interact with objects in the shipped world.

const Habits = preload("res://scripts/civic/riverfront_habits.gd")
var _failures: int = 0
var _checks: int = 0

func _initialize() -> void:
    call_deferred("_run")

func _need(ok: bool, detail: String) -> void:
    _checks += 1
    if not ok:
        _failures += 1
        push_error("Riverfront scene: " + detail)

func _approach(actor: CivicPlayerController, prop: Node3D) -> void:
    actor.global_position = prop.global_position + Vector3(0, 0.2, 0.95)
    actor.rotation = Vector3.ZERO
    await physics_frame
    await process_frame

func _press_e(actor: CivicPlayerController) -> void:
    # The shipped desktop input handler uses the project's E-bound action.
    var action := InputEventAction.new()
    action.action = &"interact"
    action.pressed = true
    actor._unhandled_input(action)

func _run() -> void:
    var scene := load("res://scenes/core/main.tscn") as PackedScene
    var world = scene.instantiate()
    root.add_child(world)
    await physics_frame
    await process_frame
    var habits := world.get_node_or_null("RiverfrontHabits") as CivicRiverfrontHabits
    _need(habits != null, "real Main wires both activities")
    if habits == null:
        world.free()
        quit(1)
        return
    habits.set_process(false)
    var actor: CivicPlayerController = world.player
    actor.set_physics_process(false)
    var park: Node3D = world.get_node("Neighborhood/SouthRiverfront/RiverParkActionAnchor")
    var mall: Node3D = world.get_node("Neighborhood/SouthRiverfront/MallLobbyActionAnchor")
    var can: Node3D = park.get_node("Can")
    var recycle: Node3D = park.get_node("Recycle")
    var join: Node3D = mall.get_node("Join")
    var desk: Node3D = mall.get_node("Desk")

    await _approach(actor, can)
    var wall := StaticBody3D.new()
    wall.collision_layer = 1
    wall.position = (actor.global_position + can.global_position) * 0.5
    var wall_shape := BoxShape3D.new()
    wall_shape.size = Vector3(1.2, 3.0, 0.13)
    var collision := CollisionShape3D.new()
    collision.shape = wall_shape
    wall.add_child(collision)
    world.add_child(wall)
    await physics_frame
    await process_frame
    _press_e(actor)
    _need(can.visible, "normal E cannot pick up through a solid wall")
    wall.free()
    await physics_frame
    await process_frame
    _press_e(actor)
    _need(not can.visible, "normal E physically picks up the floor can")
    await _approach(actor, recycle)
    world.touch_layer.interact_requested.emit()
    _need(world.gameplay_session.metrics.processed_events.has(Habits.PARK_EVENT),
        "mobile USE recycles the carried can through the live scene")
    await _approach(actor, join)
    world.touch_layer.interact_requested.emit()
    _need(habits.local_feedback().contains("joined behind"), "mobile USE starts the queue at its floor mark")
    habits._process(Habits.WAIT_TIME)
    _need(habits.local_feedback().contains("Your turn"), "waiting on the marked spot calls your turn")
    await _approach(actor, desk)
    _press_e(actor)
    _need(world.gameplay_session.metrics.processed_events.has(Habits.MALL_EVENT),
        "desktop E finishes the actual mall queue")
    world.free()
    print("RIVERFRONT_HABITS_SCENE %d checks, %d failures" % [_checks, _failures])
    quit(1 if _failures else 0)
