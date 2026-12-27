class_name CivicParkedVehicleCheckpoint
extends RefCounted
## Optional checkpoint record for this city's stable, player-owned vehicles.
## Prepare is pure: existing broadphase queries are supplemented with actual
## node-transform actor bounds and prospective pair checks. No driving state,
## new object identity or mission rewards are created by restoring a pose.
const VERSION := 1
const MAX_VEHICLES := 16
const MAX_POSITION_M := 500.0
const MIN_VEHICLE_Y := -0.5
const MAX_VEHICLE_Y := 1.25 # Current city roads/sidewalks, not house upper floors.
const MAX_GROUND_GAP_M := 0.30
const ACTOR_MASK := 2 | 4 | 8 | 32
const SOLID_MASK := 1 | ACTOR_MASK
const EPS := 0.015

static func _id_for(actor: Node3D) -> String:
    if not is_instance_valid(actor) or not actor.is_inside_tree() or not actor.has_meta("checkpoint_id"):
        return ""
    var raw: Variant = actor.get_meta("checkpoint_id")
    if not (raw is String or raw is StringName):
        return ""
    var id := str(raw)
    if id.is_empty() or id.length() > 64:
        return ""
    for letter in id:
        if not "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_-".contains(letter):
            return ""
    return id

static func _kind(actor: Node3D) -> String:
    if actor is CivicRideableBike:
        return "bike"
    if actor is CivicDriveableCityCar:
        return "car"
    return ""

static func _actor_map(vehicles: Array[Node3D]) -> Dictionary:
    var actors := {}
    if vehicles.size() > MAX_VEHICLES:
        return {}
    for actor in vehicles:
        var id := _id_for(actor)
        if id.is_empty() or _kind(actor).is_empty() or actors.has(id):
            return {}
        actors[id] = actor
    return actors

static func _parked(actor: Node3D) -> bool:
    if actor is CivicRideableBike:
        return actor.rider == null and actor.collision_layer == 16
    if actor is CivicDriveableCityCar:
        return not actor.has_driver() and absf(actor.speed_mps) < 0.001
    return false

static func _numeric(value: Variant) -> bool:
    return (value is int or value is float) and is_finite(float(value))

static func _valid_position(position: Variant) -> bool:
    if not (position is Array) or position.size() != 3:
        return false
    for coordinate in position:
        if not _numeric(coordinate) or absf(float(coordinate)) > MAX_POSITION_M:
            return false
    return float(position[1]) >= MIN_VEHICLE_Y and float(position[1]) <= MAX_VEHICLE_Y

static func capture(vehicles: Array[Node3D]) -> Dictionary:
    var actors := _actor_map(vehicles)
    if actors.size() != vehicles.size():
        return {}
    var ids := actors.keys()
    ids.sort()
    var records: Array[Dictionary] = []
    for id in ids:
        var actor: Node3D = actors[id]
        if not _parked(actor) or not actor.global_transform.is_finite():
            return {}
        var pos := actor.global_position
        records.append({"id": id, "kind": _kind(actor), "position": [pos.x,pos.y,pos.z],
            "yaw": wrapf(actor.global_rotation.y,-PI,PI)})
    var raw := {"schema_version": VERSION, "vehicles": records}
    return raw if validate_record(raw, vehicles) else {}

static func validate_record(raw: Variant, vehicles: Array[Node3D]) -> bool:
    if not (raw is Dictionary) or raw.size() != 2 or not _numeric(raw.get("schema_version")) or float(raw["schema_version"]) != float(VERSION):
        return false
    var records: Variant = raw.get("vehicles")
    if not (records is Array) or records.size() != vehicles.size() or records.size() > MAX_VEHICLES:
        return false
    var actors := _actor_map(vehicles)
    if actors.size() != vehicles.size():
        return false
    var seen := {}
    for record in records:
        if not (record is Dictionary) or record.size() != 4 or not (record.get("id") is String):
            return false
        var id: String = record["id"]
        if not actors.has(id) or seen.has(id) or record.get("kind") != _kind(actors[id]):
            return false
        if not _valid_position(record.get("position")) or not _numeric(record.get("yaw")) or absf(float(record["yaw"])) > PI + 0.00001:
            return false
        seen[id] = true
    return seen.size() == actors.size()

static func _geometry(actor: Node3D) -> Dictionary:
    var body := actor as CollisionObject3D
    var body_relative := Transform3D.IDENTITY
    if actor is CivicRideableBike:
        body = actor.get_node_or_null("ParkedBikeSolid") as CollisionObject3D
        if body == null or body.collision_layer != 32:
            return {}
        body_relative = body.transform
    if body == null:
        return {}
    var collider := body.get_node_or_null("CollisionShape3D") as CollisionShape3D
    if collider == null or collider.disabled or not (collider.shape is BoxShape3D):
        return {}
    return {"body":body,"body_relative":body_relative,"relative":body_relative * collider.transform,
        "shape":collider.shape,"size":(collider.shape as BoxShape3D).size}

static func _target(record: Dictionary) -> Transform3D:
    var p: Array = record["position"]
    return Transform3D(Basis(Vector3.UP,float(record["yaw"])),Vector3(float(p[0]),float(p[1]),float(p[2])))

static func _reject(reason: String) -> Dictionary:
    return {"ok":false,"reason":reason}

static func _bike_ground_supported(bike: CivicRideableBike, pose: Transform3D) -> bool:
    for offset in [Vector3.ZERO,Vector3(0,0,-0.95),Vector3(0,0,0.95)]:
        var at: Vector3 = pose * offset
        var ray := PhysicsRayQueryParameters3D.create(at+Vector3.UP*0.60,at+Vector3.DOWN*0.60,1,[bike.get_rid()])
        var hit := bike.get_world_3d().direct_space_state.intersect_ray(ray)
        if hit.is_empty() or (hit["normal"] as Vector3).y < 0.80 or absf((hit["position"] as Vector3).y - at.y) > MAX_GROUND_GAP_M:
            return false
    return true

static func _ground_and_world_clear(actor: Node3D, pose: Transform3D, geometry: Dictionary, omitted: Array[RID]) -> bool:
    if actor is CivicRideableBike:
        return _bike_ground_supported(actor,pose) and actor.footprint_clear_at(pose.origin,pose.basis.get_euler().y,omitted)
    if actor is CivicDriveableCityCar:
        var ground: Vector3 = actor._supported_ground(pose.origin,pose.basis)
        if not ground.is_finite() or absf(ground.y-pose.origin.y)>MAX_GROUND_GAP_M:
            return false
    var object := actor as CollisionObject3D
    var q := PhysicsShapeQueryParameters3D.new()
    q.shape = geometry["shape"]
    q.transform = pose * geometry["relative"]
    q.collision_mask = SOLID_MASK
    q.exclude = omitted
    q.margin = EPS
    return object.get_world_3d().direct_space_state.intersect_shape(q,1).is_empty()

static func _body_rids(actors: Dictionary, geometry: Dictionary, player: CollisionObject3D=null) -> Array[RID]:
    var omitted: Array[RID] = []
    if is_instance_valid(player):
        omitted.append(player.get_rid())
    for id in actors:
        var actor: CollisionObject3D = actors[id]
        omitted.append(actor.get_rid())
        var physical: CollisionObject3D = geometry[id]["body"]
        if physical != actor:
            omitted.append(physical.get_rid())
    return omitted

static func prepare(raw: Variant, vehicles: Array[Node3D], player: CollisionObject3D) -> Dictionary:
    if not validate_record(raw,vehicles) or not is_instance_valid(player) or not player.is_inside_tree():
        return _reject("Invalid parked vehicle checkpoint")
    var actors := _actor_map(vehicles)
    var geometry := {}
    var before := {}
    var after := {}
    for record in raw["vehicles"]:
        var id: String = record["id"]
        var actor: Node3D = actors[id]
        if not _parked(actor):
            return _reject("Vehicle is mounted or moving: "+id)
        var g := _geometry(actor)
        if g.is_empty():
            return _reject("Missing physical vehicle footprint: "+id)
        geometry[id] = g
        before[id] = actor.global_transform
        after[id] = _target(record)
    var omitted := _body_rids(actors,geometry,player)
    var ids := actors.keys()
    for i in range(ids.size()):
        var id: String = ids[i]
        var actor: Node3D = actors[id]
        var pose: Transform3D = after[id]
        var physical_pose: Transform3D = pose * geometry[id]["relative"]
        if not _ground_and_world_clear(actor,pose,geometry[id],omitted):
            return _reject("Vehicle target is unsupported or obstructed: "+id)
        if actual_actor_overlap(player.get_parent(),physical_pose,geometry[id]["size"],omitted):
            return _reject("Vehicle target overlaps an incoming actor: "+id)
        for j in range(i):
            var other: String = ids[j]
            if _boxes_overlap(physical_pose,geometry[id]["size"],after[other]*geometry[other]["relative"],geometry[other]["size"]):
                return _reject("Parked vehicle target overlap: "+id+" / "+other)
    return {"ok":true,"actors":actors,"geometry":geometry,"before":before,"after":after}

## Centralize real physical actor pose checks. Physics broadphase may still
## hold old transforms after a transactional world restore in the same tick.
## These conservative box bounds use actual authoritative node transforms,
## including shape-local offset, and never include USE-only layer 16.
static func actual_actor_overlap(scope: Node, target: Transform3D, size: Vector3, omitted: Array[RID]=[]) -> bool:
    if not is_instance_valid(scope) or not target.is_finite() or not size.is_finite() or size.x<=0.0 or size.y<=0.0 or size.z<=0.0:
        return true
    var pending: Array[Node] = [scope]
    while not pending.is_empty():
        var current: Node = pending.pop_back()
        pending.append_array(current.get_children())
        var actor := current as CollisionObject3D
        if actor == null or (actor.collision_layer & ACTOR_MASK)==0 or omitted.has(actor.get_rid()):
            continue
        for owner_id in actor.get_shape_owners():
            if actor.is_shape_owner_disabled(owner_id):
                continue
            var owner: Object = actor.shape_owner_get_owner(owner_id)
            var shape_pose: Transform3D = owner.global_transform if owner is Node3D else actor.global_transform * actor.shape_owner_get_transform(owner_id)
            for i in range(actor.shape_owner_get_shape_count(owner_id)):
                var shape: Shape3D = actor.shape_owner_get_shape(owner_id,i)
                var bounds := _shape_bounds(shape)
                if bounds.is_empty():
                    return true # Unknown physical actor shape fails closed.
                var box_pose := shape_pose.translated_local(bounds["centre"])
                if _boxes_overlap(target,size,box_pose,bounds["size"]):
                    return true
    return false

static func _shape_bounds(shape: Shape3D) -> Dictionary:
    if shape is BoxShape3D:
        return {"centre":Vector3.ZERO,"size":shape.size}
    if shape is CapsuleShape3D or shape is CylinderShape3D:
        return {"centre":Vector3.ZERO,"size":Vector3(shape.radius*2.0,shape.height,shape.radius*2.0)}
    if shape is SphereShape3D:
        return {"centre":Vector3.ZERO,"size":Vector3.ONE*shape.radius*2.0}
    if shape == null:
        return {}
    var mesh := shape.get_debug_mesh()
    if mesh == null:
        return {}
    var bounds: AABB = mesh.get_aabb()
    return {"centre":bounds.get_center(),"size":bounds.size} if bounds.size.x>0.0 and bounds.size.y>0.0 and bounds.size.z>0.0 else {}

## For upright actors use their oriented X/Z bounds, including scale.
## For a tilted or sheared actor use a conservative world AABB.
static func _horizontal_box(pose: Transform3D, size: Vector3) -> Dictionary:
    var x := pose.basis.x
    var y := pose.basis.y
    var z := pose.basis.z
    if absf(y.normalized().dot(Vector3.UP))>0.999 and absf(x.normalized().dot(z.normalized()))<0.001 and absf(x.y)<0.001 and absf(z.y)<0.001:
        return {"centre":pose.origin,"half":Vector3(size.x*x.length(),size.y*y.length(),size.z*z.length())*0.5,
            "x":Vector2(x.x,x.z).normalized(),"z":Vector2(z.x,z.z).normalized()}
    var h := size * 0.5
    var world_half := x.abs()*h.x + y.abs()*h.y + z.abs()*h.z
    return {"centre":pose.origin,"half":world_half,"x":Vector2.RIGHT,"z":Vector2.DOWN}

static func _boxes_overlap(a_pose: Transform3D, a_size: Vector3, b_pose: Transform3D, b_size: Vector3) -> bool:
    if not a_pose.is_finite() or not b_pose.is_finite() or not a_size.is_finite() or not b_size.is_finite():
        return true
    var a := _horizontal_box(a_pose,a_size)
    var b := _horizontal_box(b_pose,b_size)
    var gap: Vector3 = b["centre"]-a["centre"]
    var ah: Vector3 = a["half"]
    var bh: Vector3 = b["half"]
    if absf(gap.y)>ah.y+bh.y+EPS:
        return false
    var flat := Vector2(gap.x,gap.z)
    for axis in [a["x"],a["z"],b["x"],b["z"]]:
        var ra: float=absf(axis.dot(a["x"]))*ah.x+absf(axis.dot(a["z"]))*ah.z
        var rb: float=absf(axis.dot(b["x"]))*bh.x+absf(axis.dot(b["z"]))*bh.z
        if absf(flat.dot(axis))>ra+rb+EPS:
            return false
    return true

static func validate_player_target(receipt: Dictionary, player: CollisionObject3D, prospective_transform: Transform3D) -> bool:
    if not bool(receipt.get("ok",false)) or not is_instance_valid(player) or not prospective_transform.is_finite():
        return false
    var collider := player.get_node_or_null("CollisionShape3D") as CollisionShape3D
    if collider == null or collider.disabled:
        return false
    var bounds := _shape_bounds(collider.shape)
    if bounds.is_empty():
        return false
    var pose := (prospective_transform * collider.transform).translated_local(bounds["centre"])
    var actors: Dictionary = receipt["actors"]
    var geometry: Dictionary = receipt["geometry"]
    for id in actors:
        if _boxes_overlap(pose,bounds["size"],receipt["after"][id]*geometry[id]["relative"],geometry[id]["size"]):
            return false
    return not actual_actor_overlap(player.get_parent(),pose,bounds["size"],_body_rids(actors,geometry,player))

static func intersects_target_probe(receipt: Dictionary, centre: Vector3, size: Vector3) -> bool:
    if not bool(receipt.get("ok",false)) or not centre.is_finite() or not size.is_finite() or size.x<=0.0 or size.y<=0.0 or size.z<=0.0:
        return true
    var geometry: Dictionary = receipt["geometry"]
    for id in receipt["actors"]:
        if _boxes_overlap(Transform3D(Basis.IDENTITY,centre),size,receipt["after"][id]*geometry[id]["relative"],geometry[id]["size"]):
            return true
    return false

static func actor_pose_overrides(receipt: Dictionary) -> Dictionary:
    var overrides := {}
    if not bool(receipt.get("ok",false)):
        return overrides
    for id in receipt["actors"]:
        var geometry: Dictionary = receipt["geometry"][id]
        var body: CollisionObject3D = geometry["body"]
        overrides[body.get_instance_id()] = receipt["after"][id] * geometry["body_relative"]
    return overrides

## Same frozen transaction and same registered actors as prepare. No new
## queries or fallible resource creation after apply; rollback exact before.
static func apply_prepared(receipt: Dictionary, use_before: bool=false) -> void:
    if not bool(receipt.get("ok",false)):
        return
    var actors: Dictionary = receipt["actors"]
    var poses: Dictionary = receipt["before"] if use_before else receipt["after"]
    for id in actors:
        if not is_instance_valid(actors[id]) or not poses.has(id):
            return # Cannot partially apply a stale internal receipt.
    for id in actors:
        var actor: Node3D = actors[id]
        actor.global_transform = poses[id]
        actor.force_update_transform()
        var body: CollisionObject3D = receipt["geometry"][id]["body"]
        body.force_update_transform()
        if actor is CivicDriveableCityCar:
            actor.speed_mps = 0.0
            actor.velocity = Vector3.ZERO
        actor.reset_physics_interpolation()
