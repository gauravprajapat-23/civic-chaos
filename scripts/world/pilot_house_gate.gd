@tool
extends AnimatableBody3D
## Reusable inward/outward hinged door. Keyboard E and touch USE call interact;
## occupancy and movement are evaluated only on the next physics tick.
signal state_changed(is_open: bool)

const OPEN_ANGLE := PI * 0.5
const LEAF_WIDTH := 1.80
const LEAF_HEIGHT := 2.06
const ACTOR_MASK := 2 | 4 | 8 | 32 # player, pedestrian, traffic, parked physical bike
const INTERACTION_DISTANCE := 3.0
const SWEEP_MARGIN := 0.23

@export var leaf_width: float = LEAF_WIDTH
@export var leaf_height: float = LEAF_HEIGHT
@export var starts_open := true
@export var swing_inward := true
@export var door_label := "Gate"

var opened := true
var _closed_basis := Basis.IDENTITY
var _pending_actor: WeakRef

## Small interaction-only hinge target. The open leaf's thin edge otherwise
## demands pixel-perfect aim from a moving player. It never blocks actors.
class DoorHandle extends StaticBody3D:
    func interact(actor: Node) -> void:
        var hinge := get_parent()
        if is_instance_valid(hinge):
            hinge.call("interact", actor)

func _ready() -> void:
    sync_to_physics = false
    collision_layer = 1 | 16
    collision_mask = 0
    leaf_width = clampf(leaf_width, 0.80, 3.0)
    leaf_height = clampf(leaf_height, 1.90, 3.0)
    _closed_basis = basis
    opened = starts_open
    _apply_pose()
    var collider := get_node_or_null("LeafCollision") as CollisionShape3D
    if collider == null:
        collider = CollisionShape3D.new()
        collider.name = "LeafCollision"
        add_child(collider)
    var leaf_shape := BoxShape3D.new()
    leaf_shape.size = Vector3(leaf_width, leaf_height, 0.085)
    collider.position = Vector3(-leaf_width * 0.5, leaf_height * 0.5, 0)
    collider.shape = leaf_shape
    var handle := DoorHandle.new()
    handle.name = "DoorInteractionHandle"
    handle.collision_layer = 16
    handle.collision_mask = 0
    var handle_hit := CollisionShape3D.new()
    var handle_shape := BoxShape3D.new()
    handle_shape.size = Vector3(0.46, leaf_height, 0.46)
    handle_hit.position.y = leaf_height * 0.5
    handle_hit.shape = handle_shape
    handle.add_child(handle_hit)
    add_child(handle)
    set_physics_process(false)

func _apply_pose() -> void:
    var direction := 1.0 if swing_inward else -1.0
    basis = _closed_basis * Basis(Vector3.UP, OPEN_ANGLE * direction if opened else 0.0)

func prompt_text(place: String) -> String:
    return "%s  •  E / USE to %s" % [place, "close" if opened else "open"]

## The box is expressed in the closed hinge frame, not world axes or
## the currently rotated leaf. It conservatively covers the quarter-turn.
func _sweep_transform() -> Transform3D:
    var closed := Transform3D(_closed_basis, position)
    var parent_3d := get_parent_node_3d()
    if parent_3d != null:
        closed = parent_3d.global_transform * closed
    var side := 1.0 if swing_inward else -1.0
    closed.origin = closed * Vector3(-leaf_width * 0.5, leaf_height * 0.5, side * leaf_width * 0.5)
    return closed

## Recheck on the physics tick: even a direct or stale interaction cannot
## operate a hinge from behind a solid wall. Stop at the visible near face
## of the small handle rather than raycasting into the frame itself.
func _approach_clear(actor: CharacterBody3D) -> bool:
    var height := minf(leaf_height * 0.5, 1.25)
    var origin := actor.global_position + Vector3.UP * height
    var target := global_position + Vector3.UP * height
    var toward_actor := origin - target
    toward_actor.y = 0.0
    if toward_actor.length_squared() > 0.000001:
        target += toward_actor.normalized() * minf(0.23, toward_actor.length() * 0.5)
    if origin.distance_squared_to(target) < 0.000001:
        return true
    var query := PhysicsRayQueryParameters3D.create(origin, target)
    query.collision_mask = 1
    query.exclude = [actor.get_rid(), get_rid()]
    return get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func _occupied() -> bool:
    var volume := BoxShape3D.new()
    volume.size = Vector3(leaf_width + SWEEP_MARGIN, leaf_height, leaf_width + SWEEP_MARGIN)
    var query := PhysicsShapeQueryParameters3D.new()
    query.shape = volume
    query.transform = _sweep_transform()
    query.collision_mask = ACTOR_MASK
    return not get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()

func _report(actor: Node, message: String) -> void:
    if is_instance_valid(actor) and actor.has_signal("interaction_message"):
        actor.emit_signal("interaction_message", message)

func interact(actor: Node) -> void:
    if Engine.is_editor_hint() or get_tree().paused or _pending_actor != null or not (actor is CharacterBody3D):
        return
    if (actor as CharacterBody3D).global_position.distance_to(global_position) > INTERACTION_DISTANCE:
        return
    _pending_actor = weakref(actor)
    set_physics_process(true)

func _physics_process(_delta: float) -> void:
    var request := _pending_actor
    _pending_actor = null
    set_physics_process(false)
    if request == null:
        return
    var actor := request.get_ref() as CharacterBody3D
    if not is_instance_valid(actor) or not actor.is_inside_tree():
        return
    if actor.global_position.distance_to(global_position) > INTERACTION_DISTANCE:
        _report(actor, "Move closer to the %s." % door_label.to_lower())
        return
    if not _approach_clear(actor):
        _report(actor, "Move into view of the %s." % door_label.to_lower())
        return
    if _occupied():
        _report(actor, "Make space for the %s." % door_label.to_lower())
        return
    opened = not opened
    _apply_pose()
    state_changed.emit(opened)
    _report(actor, "%s %s" % [door_label, "opened" if opened else "closed"])

func _notification(what: int) -> void:
    if what == NOTIFICATION_PAUSED:
        _pending_actor = null
        set_physics_process(false)
