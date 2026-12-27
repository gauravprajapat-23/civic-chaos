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
# Explicit stable save key assigned by the authored venue, not NodePath.
@export var stable_venue_id := ""
@export var stable_door_id := ""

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
    if not Engine.is_editor_hint() and not checkpoint_identity().is_empty():
        add_to_group("checkpoint_doors")
    set_physics_process(false)

func _apply_pose() -> void:
    var direction := 1.0 if swing_inward else -1.0
    basis = _closed_basis * Basis(Vector3.UP, OPEN_ANGLE * direction if opened else 0.0)

## R10: snapshot/restore contract belongs to the checkpoint coordinator.
## Ordinary E/USE still validates its full swing on the next physics tick.
func checkpoint_identity() -> Dictionary:
    if stable_venue_id.is_empty() or stable_door_id.is_empty():
        return {}
    return {"venue_id": stable_venue_id, "door_id": stable_door_id}

func register_checkpoint_identity(venue_id: String, door_id: String) -> bool:
    if venue_id.is_empty() or door_id.is_empty():
        return false
    if not stable_venue_id.is_empty() and stable_venue_id != venue_id:
        return false
    if not stable_door_id.is_empty() and stable_door_id != door_id:
        return false
    stable_venue_id = venue_id
    stable_door_id = door_id
    if is_inside_tree() and not Engine.is_editor_hint():
        add_to_group("checkpoint_doors")
    return true

func checkpoint_open() -> bool:
    return opened

func _checkpoint_leaf_transform(target_open: bool) -> Transform3D:
    var direction := 1.0 if swing_inward else -1.0
    var local := Transform3D(_closed_basis * Basis(Vector3.UP, OPEN_ANGLE * direction if target_open else 0.0), position)
    var parent_3d := get_parent_node_3d()
    return parent_3d.global_transform * local if parent_3d != null else local

## The supported actor shapes have exact local bounding boxes; after a
## rotation the transformed AABB is conservative, so uncertain cases reject.
## A checkpoint restore places poses atomically, not via an animated swing.
static func _actor_local_bounds(shape: Shape3D) -> AABB:
    var size := Vector3.ZERO
    if shape is BoxShape3D:
        size = shape.size
    elif shape is CapsuleShape3D:
        size = Vector3(shape.radius * 2.0,shape.height,shape.radius * 2.0)
    elif shape is CylinderShape3D:
        size = Vector3(shape.radius * 2.0,shape.height,shape.radius * 2.0)
    elif shape is SphereShape3D:
        size = Vector3.ONE * shape.radius * 2.0
    # Unknown or malformed physical actor geometry fails closed, rather
    # than silently permitting a restored leaf to intersect it.
    return AABB(-size * 0.5,size)

func _checkpoint_actor_clear(node: Node, target_actor_poses: Dictionary,
        seen: Dictionary, inverse_leaf: Transform3D, leaf_bounds: AABB) -> bool:
    if node is CollisionObject3D and not (node is Area3D):
        var actor := node as CollisionObject3D
        if (actor.collision_layer & ACTOR_MASK) != 0:
            var key := actor.get_instance_id()
            var at: Transform3D = actor.global_transform
            if target_actor_poses.has(key):
                var supplied: Variant = target_actor_poses[key]
                if not supplied is Transform3D:
                    return false
                at = supplied
                seen[key] = true
            if not at.is_finite() or absf(at.basis.determinant()) <= 0.000001:
                return false
            for owner_id in actor.get_shape_owners():
                if actor.is_shape_owner_disabled(owner_id):
                    continue
                var shape_at := inverse_leaf * at * actor.shape_owner_get_transform(owner_id)
                if not shape_at.is_finite():
                    return false
                for shape_index in range(actor.shape_owner_get_shape_count(owner_id)):
                    var shape := actor.shape_owner_get_shape(owner_id,shape_index)
                    var bounds := _actor_local_bounds(shape)
                    if not bounds.size.is_finite() or bounds.size.x <= 0.0 or bounds.size.y <= 0.0 or bounds.size.z <= 0.0:
                        return false
                    if (shape_at * bounds).intersects(leaf_bounds):
                        return false
    for child in node.get_children():
        if not _checkpoint_actor_clear(child,target_actor_poses,seen,inverse_leaf,leaf_bounds):
            return false
    return true

## Pure preflight against current authoritative Node transforms or explicit
## coordinator-owned prospective actor poses. Do not rely on potentially stale
## PhysicsServer broadphase data after batch actor transforms in a checkpoint.
## Collision layers remain unchanged. Only committed/registered physical actors
## in this world's scope participate. Unknown override IDs reject the batch.
func prepare_checkpoint_restore(target_open: bool, actor_scope: Node,
        target_actor_poses: Dictionary = {}) -> bool:
    if (not is_inside_tree() or actor_scope == null or not is_instance_valid(actor_scope)
            or not actor_scope.is_inside_tree() or not actor_scope.is_ancestor_of(self)
            or checkpoint_identity().is_empty()):
        return false
    var target_leaf := _checkpoint_leaf_transform(target_open)
    if not target_leaf.is_finite() or absf(target_leaf.basis.determinant()) <= 0.000001:
        return false
    var leaf_size := Vector3(leaf_width,leaf_height,0.085)
    var leaf_bounds := AABB(Vector3(-leaf_width,0,-0.0425),leaf_size).grow(0.015)
    var seen := {}
    if (not _checkpoint_actor_clear(actor_scope,target_actor_poses,seen,target_leaf.affine_inverse(),leaf_bounds)
            or seen.size() != target_actor_poses.size()):
        return false
    if target_open != opened:
        # AnimatableBody updates its collision pose on the next physics tick.
        # Keep the full conservative sweep clear during a real pose change.
        var sweep := _sweep_transform()
        var size := Vector3(leaf_width+SWEEP_MARGIN,leaf_height,leaf_width+SWEEP_MARGIN)
        return _checkpoint_actor_clear(actor_scope,target_actor_poses,{},sweep.affine_inverse(),AABB(-size*0.5,size))
    return true

## Called only by the checkpoint coordinator after all preflights pass, or
## during synchronous rollback while actors/mission physics remain suspended.
## Node pose and prompt update synchronously. AnimatableBody collision
## catches up on the next physics tick; callers must not treat an immediate
## PhysicsDirectSpaceState query as the new pose. Pure preflight guards both
## final leaf and sweep. No gameplay reward or interaction is emitted.
func apply_checkpoint_restore(target_open: bool) -> void:
    if not is_inside_tree() or checkpoint_identity().is_empty():
        return
    _pending_actor = null
    set_physics_process(false)
    var changed := opened != target_open
    opened = target_open
    _apply_pose()
    force_update_transform()
    reset_physics_interpolation()
    if changed:
        state_changed.emit(opened)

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
