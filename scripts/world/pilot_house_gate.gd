@tool
extends AnimatableBody3D
## One hinge serving the existing keyboard E and Android USE interaction ray.
## A conservative swept box prevents either move from intersecting actors.
const OPEN_ANGLE := PI * 0.5
const LEAF_WIDTH := 1.80
const LEAF_HEIGHT := 2.06
var opened := true
var _moving := false

func _ready() -> void:
    sync_to_physics = false
    collision_layer = 1 | 16
    collision_mask = 0
    rotation.y = OPEN_ANGLE
    var leaf_shape := BoxShape3D.new()
    leaf_shape.size = Vector3(LEAF_WIDTH, LEAF_HEIGHT, 0.085)
    var collider := CollisionShape3D.new()
    collider.name = "LeafCollision"
    collider.position = Vector3(-LEAF_WIDTH * 0.5, LEAF_HEIGHT * 0.5, 0)
    collider.shape = leaf_shape
    add_child(collider)

func _occupied() -> bool:
    var volume := BoxShape3D.new()
    volume.size = Vector3(LEAF_WIDTH+0.23, LEAF_HEIGHT, LEAF_WIDTH+0.23)
    var query := PhysicsShapeQueryParameters3D.new()
    query.shape = volume
    query.transform = Transform3D(Basis.IDENTITY,
        global_position + Vector3(-LEAF_WIDTH*0.5, LEAF_HEIGHT*0.5, LEAF_WIDTH*0.5))
    query.collision_mask = 2 | 4 | 8
    return not get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()

func _report(actor: Node, message: String) -> void:
    if is_instance_valid(actor) and actor.has_signal("interaction_message"):
        actor.emit_signal("interaction_message", message)

func interact(actor: Node) -> void:
    if Engine.is_editor_hint() or _moving or not (actor is CharacterBody3D):
        return
    if (actor as CharacterBody3D).global_position.distance_to(global_position) > 3.0:
        return
    if _occupied():
        _report(actor, "Make space for the gate.")
        return
    _moving = true
    call_deferred("_toggle_if_clear", actor)

func _toggle_if_clear(actor: Node) -> void:
    _moving = false
    if not is_instance_valid(actor) or _occupied():
        _report(actor, "Make space for the gate.")
        return
    opened = not opened
    rotation.y = OPEN_ANGLE if opened else 0.0
    _report(actor, "Gate opened" if opened else "Gate closed")
