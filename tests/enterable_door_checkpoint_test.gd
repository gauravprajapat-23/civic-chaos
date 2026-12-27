extends SceneTree
const Gate = preload("res://scripts/world/pilot_house_gate.gd")
const PlayerScene = preload("res://scenes/player/player_root.tscn")
const Kit = preload("res://scripts/world/enterable_venue_kit.gd")
const Main = preload("res://scenes/core/main.tscn")
var count := 0
var failures := 0

func _initialize() -> void:
    call_deferred("_run")
func check(ok: bool, why: String) -> void:
    count += 1
    if not ok:
        failures += 1
        push_error(why)
func frames(n: int) -> void:
    for i in range(n):
        await physics_frame
func body(parent: Node3D, at: Vector3, layer: int, shape: Shape3D) -> StaticBody3D:
    var b := StaticBody3D.new()
    b.position = at
    b.collision_layer = layer
    b.collision_mask = 0
    var collider := CollisionShape3D.new()
    collider.shape = shape
    b.add_child(collider)
    parent.add_child(b)
    return b
func _run() -> void:
    var input_owner := Main.instantiate()
    input_owner._enter_tree()
    input_owner.free()
    var stage := Node3D.new()
    root.add_child(stage)
    var venue := Kit.build(stage,"RotatedVenue",Vector3(10,0,16),"store",PI*0.5)
    var gate = venue.get_node("EntranceDoor")
    check(gate.checkpoint_identity().is_empty() and not gate.prepare_checkpoint_restore(false,stage),
        "unregistered door cannot enter checkpoint contract")
    gate.apply_checkpoint_restore(false)
    check(gate.opened,"unregistered door cannot be mutated by checkpoint apply")
    check(gate.register_checkpoint_identity("synthetic_store","entrance") and gate.is_in_group("checkpoint_doors"),"explicit door registers in checkpoint group")
    check(not gate.register_checkpoint_identity("different_store","entrance"),"registered stable identity cannot be overwritten")
    check(gate.checkpoint_identity()=={"venue_id":"synthetic_store","door_id":"entrance"} and gate.checkpoint_open(),
        "explicit stable IDs and legacy authored open default")
    var closed_center: Vector3 = gate._checkpoint_leaf_transform(false) * Vector3(-0.9,1.0,0)
    var open_center: Vector3 = gate._checkpoint_leaf_transform(true) * Vector3(-0.9,1.0,0)
    var small := BoxShape3D.new()
    small.size = Vector3(0.3,0.4,0.3)
    var ground := BoxShape3D.new()
    ground.size = Vector3(26,0.2,26)
    body(stage,Vector3(10,-0.1,16),1,ground)
    var actor := PlayerScene.instantiate() as CivicPlayerController
    actor.position = venue.to_global(Vector3(0,0,-6.75))
    stage.add_child(actor)
    await frames(4)
    check(gate.prepare_checkpoint_restore(false,stage),"clear rotated closed leaf permits preparation")
    var actual_pose := actor.global_transform
    var planned := actual_pose
    planned.origin = closed_center-Vector3.UP
    check(not gate.prepare_checkpoint_restore(false,stage,{actor.get_instance_id():planned}),
        "prospective real player inside rotated final closed leaf rejected before mutation")
    check(actor.global_transform==actual_pose and gate.checkpoint_open(),"failed preflight has no side effects")
    check(not gate.prepare_checkpoint_restore(false,stage,{123:planned}),"unknown override ID rejected")
    check(not gate.prepare_checkpoint_restore(false,stage,{actor.get_instance_id():"invalid"}),"malformed transform rejected")
    planned.basis = Basis(Vector3.ZERO,Vector3.ZERO,Vector3.ZERO)
    check(not gate.prepare_checkpoint_restore(false,stage,{actor.get_instance_id():planned}),"singular transform rejected")
    var wrong_scope := Node3D.new()
    root.add_child(wrong_scope)
    check(not gate.prepare_checkpoint_restore(false,wrong_scope),"wrong world scope rejected")
    wrong_scope.free()
    var marker := body(stage,closed_center,16,small)
    check(gate.prepare_checkpoint_restore(false,stage),"interaction-only marker never treated as solid actor")
    marker.collision_layer = 32
    check(not gate.prepare_checkpoint_restore(false,stage),"dedicated parked obstacle prevents restored close")
    marker.position += Vector3(0,0,12)
    check(gate.prepare_checkpoint_restore(false,stage),"same-tick authoritative actor transform accepted; no stale broadphase")
    marker.global_position = open_center
    check(not gate.prepare_checkpoint_restore(true,stage),"same-tick occupied rotated target open leaf rejects")
    marker.global_position = gate._sweep_transform().origin
    check(not gate.prepare_checkpoint_restore(false,stage),"actual changing leaf sweep remains occupied until actor clear")
    marker.free()
    var bike := CivicRideableBike.new()
    bike.position = closed_center-Vector3.UP
    stage.add_child(bike)
    check(not gate.prepare_checkpoint_restore(false,stage),"actual parked-bike child solid participates")
    var bike_solid := bike.get_node("ParkedBikeSolid") as StaticBody3D
    var bike_pose := bike_solid.global_transform
    bike_pose.origin += Vector3(0,0,12)
    check(gate.prepare_checkpoint_restore(false,stage,{bike_solid.get_instance_id():bike_pose}),
        "actual prospective parked child pose accepted without mutating existing bike")
    bike.free()
    var bad := ConvexPolygonShape3D.new()
    bad.points = PackedVector3Array([Vector3.ZERO,Vector3.RIGHT,Vector3.UP,Vector3.BACK])
    var unknown := body(stage,Vector3(15,1,15),8,bad)
    check(not gate.prepare_checkpoint_restore(false,stage),"unsupported physical actor shape fails closed")
    unknown.free()
    var before_basis: Basis = gate.basis
    var prompt := venue.get_node("DoorPrompt") as Label3D
    var old_open: bool = gate.checkpoint_open()
    check(gate.prepare_checkpoint_restore(false,stage),"batch known state prepared")
    gate.apply_checkpoint_restore(false)
    check(not gate.checkpoint_open() and prompt.text.contains("open") and gate.basis!=before_basis,
        "apply updates exact pose and existing visible prompt")
    # Actual immediate physics collision must match new leaf without waiting.
    var ray := PhysicsRayQueryParameters3D.create(closed_center-Vector3(1.0,0,0),closed_center+Vector3(1.0,0,0),1)
    var hit := stage.get_world_3d().direct_space_state.intersect_ray(ray)
    # AnimatableBody collision changes on the next physics tick, not after
    # node transform alone; the pure preflight guards the actual target.
    await frames(2)
    var later := stage.get_world_3d().direct_space_state.intersect_ray(ray)
    check(later.get("collider")==gate,"actual collision server reports restored closed pose on the next physics tick")
    gate.apply_checkpoint_restore(old_open)
    check(gate.checkpoint_open() and prompt.text.contains("close") and gate.basis==before_basis,
        "rollback restores exact prior pose/open state and prompt")
    await frames(2)
    var reopened := stage.get_world_3d().direct_space_state.intersect_ray(ray)
    check(reopened.get("collider")!=gate,"actual collision returns to prior open pose")
    gate.apply_checkpoint_restore(false)
    gate.apply_checkpoint_restore(true)
    await frames(2)
    check(gate.checkpoint_open() and gate.basis==before_basis and stage.get_world_3d().direct_space_state.intersect_ray(ray).get("collider")!=gate,
        "same-transaction rollback before any physics step preserves prior actual collision")
    actor.global_position = venue.to_global(Vector3(0.90,0,-6.75))
    gate.interact(actor)
    check(gate._pending_actor != null,"ordinary interaction genuinely queued before checkpoint")
    gate.apply_checkpoint_restore(true)
    check(gate._pending_actor == null and not gate.is_physics_processing(),"checkpoint cancels pending door toggle synchronously")
    await frames(5)
    check(gate.checkpoint_open(),"checkpoint application clears pending ordinary door interaction")
    stage.free()
    var city := Main.instantiate()
    root.add_child(city)
    await frames(8)
    var real_gate := city.get_node("Neighborhood/Building_-1_1/FrontGate")
    check(real_gate.checkpoint_identity()=={"venue_id":"pilot_house","door_id":"front_gate"}
        and real_gate.is_in_group("checkpoint_doors") and real_gate.checkpoint_open(),"actual existing pilot house uses stable legacy-open ID")
    check(real_gate.prepare_checkpoint_restore(false,city),"actual complete city actor shape scope clears pilot gate when empty")
    city.free()
    print(("CIVIC_CHAOS_ENTERABLE_DOOR_CHECKPOINT_PASS" if failures==0 else "CIVIC_CHAOS_ENTERABLE_DOOR_CHECKPOINT_FAIL")+" checks=%d failures=%d" % [count,failures])
    quit(0 if failures==0 else 1)
