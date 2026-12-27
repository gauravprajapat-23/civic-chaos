extends SceneTree
const Door = preload("res://scripts/world/pilot_house_gate.gd")
var failures := 0
var count := 0

class FixtureActor extends CharacterBody3D:
    signal interaction_message(message: String)

func _initialize() -> void:
    call_deferred("_run")

func check(ok: bool, message: String) -> void:
    count += 1
    if not ok:
        failures += 1
        push_error(message)

func _frames(n: int) -> void:
    for i in range(n):
        await physics_frame

func _body(parent: Node3D, at: Vector3, layer: int, is_actor: bool = false) -> Node3D:
    var body: Node3D = FixtureActor.new() if is_actor else StaticBody3D.new()
    body.collision_layer = layer
    body.collision_mask = 0
    var shape := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = Vector3(0.28, 1.20, 0.28)
    shape.shape = box
    shape.position.y = 0.60
    body.add_child(shape)
    parent.add_child(body)
    body.global_position = at
    return body

func _run() -> void:
    var stage := Node3D.new()
    root.add_child(stage)
    var rotated := Node3D.new()
    stage.add_child(rotated)
    rotated.position = Vector3(9, 0, 6)
    rotated.rotation.y = PI * 0.5
    var gate := Door.new()
    rotated.add_child(gate)
    var actor := _body(stage, rotated.to_global(Vector3(-0.9, 0, 0.9)), 2, true) as FixtureActor
    var events: Array[bool] = []
    var messages: Array[String] = []
    gate.state_changed.connect(func(value: bool) -> void: events.append(value))
    actor.interaction_message.connect(func(message: String) -> void: messages.append(message))
    await _frames(5)
    check(gate.opened and gate.collision_layer == (1 | 16), "legacy gate starts open with collision and interaction")
    check(gate.prompt_text("HOME").contains("close"), "open gate prompt reflects actual state")
    var handle := gate.get_node("DoorInteractionHandle") as StaticBody3D
    check(handle != null and handle.collision_layer == 16 and handle.collision_mask == 0, "hinge affordance is interaction-only, never a solid obstacle")
    gate.interact(actor)
    await _frames(4)
    check(gate.opened and events.is_empty(), "rotated hinge protects player in actual swept region")
    check(not messages.is_empty() and messages.back().contains("Make space"), "blocked gate reports clear feedback")
    actor.global_position = rotated.to_global(Vector3(0.5, 0, -1.4))
    await _frames(4)
    var wall := _body(stage, rotated.to_global(Vector3(0.25,0,-0.7)), 1)
    await _frames(4)
    handle.interact(actor)
    await _frames(4)
    check(gate.opened and events.is_empty() and messages.back().contains("view"), "direct hinge request cannot operate through a solid wall")
    wall.queue_free()
    await _frames(4)
    handle.interact(actor)
    gate.interact(actor)
    await _frames(4)
    check(not gate.opened and events == [false], "two requests in one tick produce just one close")
    check(gate.basis.is_equal_approx(Basis.IDENTITY), "closing restores authored rest orientation")
    check(gate.prompt_text("HOME").contains("open"), "closed prompt offers open")
    var bike := _body(stage, rotated.to_global(Vector3(-0.9, 0, 0.9)), 32)
    await _frames(4)
    gate.interact(actor)
    await _frames(4)
    check(not gate.opened and events.size() == 1, "parked physical bike blocks proposed opening")
    bike.queue_free()
    await _frames(4)
    var marker := _body(stage, rotated.to_global(Vector3(-0.9, 0, 0.9)), 16)
    await _frames(4)
    gate.interact(actor)
    await _frames(4)
    check(gate.opened and events == [false, true], "interaction-only marker does not obstruct door")
    gate.interact(actor)
    actor.global_position = Vector3(30,0,30)
    await _frames(4)
    check(gate.opened and events.size() == 2, "actor moving away before the physics tick cancels stale request")
    actor.global_position = rotated.to_global(Vector3(0.5,0,-1.4))
    await _frames(4)
    gate.interact(actor)
    paused = true
    await process_frame
    paused = false
    await _frames(4)
    check(gate.opened and events.size() == 2, "pause clears pending door request instead of replaying it")
    marker.queue_free()
    await _frames(4)
    # Reuse non-default width, initially closed, outward swing and authored
    # local rotation; test the actual rest-frame transform, not world axes.
    var other_parent := Node3D.new()
    stage.add_child(other_parent)
    other_parent.position = Vector3(-8,0,-6)
    other_parent.rotation.y = -PI * 0.5
    var other := Door.new()
    other.leaf_width = 1.35
    other.leaf_height = 2.2
    other.starts_open = false
    other.swing_inward = false
    other.door_label = "Shop door"
    other.rotation.y = PI / 6.0
    var rest_basis := other.basis
    other_parent.add_child(other)
    var rest := other_parent.global_transform * Transform3D(rest_basis, other.position)
    actor.global_position = rest * Vector3(-0.675,0,-0.675)
    await _frames(4)
    check(not other.opened and other.basis.is_equal_approx(rest_basis), "reused door starts closed at its authored rotation")
    other.interact(actor)
    await _frames(4)
    check(not other.opened, "outward rotated door protects actual sweep")
    actor.global_position = rest * Vector3(0.5,0,1.4)
    await _frames(4)
    other.interact(actor)
    await _frames(4)
    check(other.opened and other.basis.is_equal_approx(rest_basis * Basis(Vector3.UP,-PI*0.5)), "outward reuse opens using authored hinge orientation")
    check(other.get_node("LeafCollision").shape.size.is_equal_approx(Vector3(1.35,2.2,0.085)), "reusable width and height match physical leaf")
    stage.free()
    print("CIVIC_CHAOS_ENTERABLE_DOOR_REUSE_PASS" if failures == 0 else "CIVIC_CHAOS_ENTERABLE_DOOR_REUSE_FAIL", " ", count, " checks, ", failures, " failures")
    quit(0 if failures == 0 else 1)
