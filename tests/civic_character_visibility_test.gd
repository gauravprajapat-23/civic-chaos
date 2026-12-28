extends SceneTree
## Actual canonical city, actor mesh/placement/line-of-sight and lifecycle.
## No dummy rendering pass: physical rays and actual node properties are host evidence.
const MainScene = preload("res://scenes/core/main.tscn")
const Habits = preload("res://scripts/civic/riverfront_habits.gd")
var checks: int = 0
var failures: int = 0
var capture: bool = "--capture-visibility" in OS.get_cmdline_user_args()
func _initialize() -> void: call_deferred("_run")
func check(ok: bool, message: String) -> void:
    checks += 1
    if not ok:
        failures += 1
        push_error(message)
func frames(n: int) -> void:
    for i in range(n):
        await physics_frame
func visible_meshes(node: Node) -> int:
    var count: int = 0
    if node is MeshInstance3D and node.mesh != null and node.is_visible_in_tree() and node.layers & 1 != 0:
        var mat: Material = node.material_override
        if mat is StandardMaterial3D and mat.albedo_color.a >= .99:
            count += 1
    for child in node.get_children():
        count += visible_meshes(child)
    return count
func colliders(node: Node) -> int:
    var count: int = 1 if node is CollisionObject3D else 0
    for child in node.get_children(): count += colliders(child)
    return count
func check_staff(city: Node3D, node: Node3D, observation: Vector3, floor_name: String, label: String) -> void:
    check(is_instance_valid(node), label + " authored staff exists")
    if not is_instance_valid(node): return
    check(node.is_visible_in_tree() and visible_meshes(node) >= 20, label + " complete opaque visible resident rig")
    check(node.get_node_or_null("Head/Face") != null and node.get_node_or_null("LeftLeg/Shoe") != null, label + " identifiable face and standing feet")
    check(colliders(node) == 0 and not node.has_method("interact"), label + " ambient staff cannot obstruct player or fake service")
    var state := city.get_world_3d().direct_space_state
    var at: Vector3 = node.global_position
    var floor := state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP*.55, at - Vector3.UP*.35, 1))
    check(not floor.is_empty() and str(floor["collider"].name) == floor_name and absf(floor["position"].y-at.y) < .08,
        label + " feet supported on actual venue floor")
    var shape := BoxShape3D.new()
    shape.size = Vector3(.88,1.66,.52)
    var probe := PhysicsShapeQueryParameters3D.new()
    probe.shape = shape
    probe.transform = Transform3D(node.global_basis, at + Vector3.UP*.88)
    probe.collision_mask = 1
    check(state.intersect_shape(probe,1).is_empty(), label + " resident footprint clears solid furnishings")
    var face: Node3D = node.get_node("Head/Face")
    var sight := state.intersect_ray(PhysicsRayQueryParameters3D.create(observation,face.global_position,1))
    check(sight.is_empty(), label + " face unobstructed from customer side")
func capture_view(label: String) -> void:
    if not capture: return
    if DisplayServer.get_name()=="headless":
        check(false,"render capture requested with headless display")
        return
    await RenderingServer.frame_post_draw
    var image: Image = root.get_texture().get_image()
    check(image != null and not image.is_empty() and image.get_width()>0, "rendered viewport image: "+label)
    if image==null or image.is_empty(): return
    var path: String = "user://visibility_"+label.replace(" ","_")+".png"
    check(image.save_png(path)==OK, "rendered screenshot saved: "+path)
    print("CIVIC_CHARACTER_CAPTURE ",ProjectSettings.globalize_path(path))
func camera_view(city: Node3D, at: Vector3, targets: Array, label: String) -> void:
    var actor: CivicPlayerController = city.player
    actor.set_physics_process(true)
    check(actor.restore_now_safe(at,0), label + " safe customer viewpoint")
    if targets.is_empty(): return
    var center := Vector3.ZERO
    for target in targets: center += target.global_position
    center /= targets.size()
    var direction: Vector3 = center - actor.global_position
    actor.camera_pivot.rotation.y = atan2(-direction.x,-direction.z)
    await frames(18)
    var camera := actor.camera
    for target in targets:
        var face: Node3D = target.get_node("Head/Face")
        check(camera.is_position_in_frustum(face.global_position), label + " actual camera frustum: "+str(target.name))
        var ray := city.get_world_3d().direct_space_state.intersect_ray(
            PhysicsRayQueryParameters3D.create(camera.global_position,face.global_position,1))
        check(ray.is_empty(), label + " actual camera sightline: "+str(target.name))
    await capture_view(label)
func _run() -> void:
    var city := MainScene.instantiate() as Node3D
    root.add_child(city)
    await frames(12)
    var mall := city.get_node("Neighborhood/SouthRiverfront/StationMall") as Node3D
    var anchor := city.get_node("Neighborhood/SouthRiverfront/MallLobbyActionAnchor") as Node3D
    var grocer := city.get_node("Neighborhood/SoutheastCornerGrocer") as Node3D
    check_staff(city, anchor.get_node_or_null("QueueServiceAttendant"), Vector3(26.1,1.56,175.2), "MallLobbyFloor", "mall queue")
    check_staff(city, mall.get_node_or_null("BooksAttendant"), Vector3(12,1.56,175.2), "MallLobbyFloor", "books counter")
    check_staff(city, mall.get_node_or_null("FoodAttendant"), Vector3(32,1.56,175.2), "MallLobbyFloor", "food counter")
    check_staff(city, mall.get_node_or_null("InformationAttendant"), Vector3(28.4,1.56,167.8), "MallLobbyFloor", "information counter")
    check_staff(city, grocer.get_node_or_null("GrocerAttendant"), grocer.to_global(Vector3(2.75,1.56,1.95)), "GroundFloor", "grocer counter")
    var staff := anchor.get_node_or_null("QueueServiceAttendant") as Node3D
    if is_instance_valid(staff): await camera_view(city, Vector3(26.2,.12,175.1), [staff], "queue counter")
    var grocer_staff := grocer.get_node_or_null("GrocerAttendant") as Node3D
    if is_instance_valid(grocer_staff): await camera_view(city, grocer.to_global(Vector3(2.2,.10,1.90)), [grocer_staff], "grocer")
    var walkers: Node = city.get_node("DistrictPedestrians")
    check(walkers._walkers.size()==8, "all eight authoritative district citizens present")
    for walker in walkers._walkers:
        var body: Node3D = walker["root"]
        check(body.is_visible_in_tree() and visible_meshes(body)>=20, "district citizen actual visible rig "+str(body.name))
    var crossing: Node3D = city.riverfront_driving.right_of_way._pedestrian
    check(is_instance_valid(crossing) and crossing.is_visible_in_tree() and visible_meshes(crossing)>=20,
        "existing driver right-of-way training pedestrian visible")
    var habits: CivicRiverfrontHabits = city.get_node("RiverfrontHabits")
    var shopper := habits._shopper
    check(shopper.is_visible_in_tree() and visible_meshes(shopper)>=20, "existing initial queued shopper visible and fully meshed")
    await camera_view(city, Vector3(24.05,.12,177.55), [shopper], "original queue customer")
    var player: CivicPlayerController = city.player
    player.set_physics_process(false)
    player.global_position = Vector3(24.05,.12,177.55)
    await frames(3)
    habits._activate(player,"join")
    check(shopper.is_visible_in_tree() and visible_meshes(shopper)>=20, "waiting preserves actual original shopper")
    habits._process(Habits.WAIT_TIME)
    check(not shopper.is_visible_in_tree(), "served shopper leaves rather than becoming fake queue member")
    player.global_position = Vector3(25.65,.12,174.0)
    await frames(3)
    habits._activate(player,"desk")
    check(city.gameplay_session.metrics.processed_events.has(Habits.MALL_EVENT), "original earned receipt remains")
    check(not shopper.is_visible_in_tree(), "served shopper remains absent after credit")
    var attendant := anchor.get_node_or_null("QueueServiceAttendant") as Node3D
    check(is_instance_valid(attendant) and attendant.is_visible_in_tree(), "counter not abandoned after original receipt")
    player.set_physics_process(true)
    player.restore_now_safe(Vector3(28.05,.12,177),0)
    await frames(15)
    var practice: CivicStationMallQueuePractice = city.station_mall_queue_practice
    practice._on_mark(player,"start")
    check(practice.active and practice.order == ["a","b"], "practice uses real ordered shoppers only")
    for id in ["a","b"]:
        var body := practice._body(id)
        check(is_instance_valid(body) and body.is_visible_in_tree() and visible_meshes(body)>=20 and body.collision_layer==8,
            "practice shopper "+id+" actual visible body and collider")
    if practice.active:
        await camera_view(city, Vector3(28.05,.12,178.0), [practice._body("a"),practice._body("b")], "active fair queue shoppers")
        check(player.restore_now_safe(practice._mark.global_position+Vector3(0,.04,.35),0),"actual tail mark placement")
        await frames(12)
        practice._on_mark(player,"position")
        check(practice.phase==CivicStationMallQueuePractice.Phase.ARRIVING, "real later arrival spawned")
        var later := practice._body("c")
        check(is_instance_valid(later) and later.is_visible_in_tree() and visible_meshes(later)>=20, "later arrival actual visible rig")
        if is_instance_valid(later):
            check(later.collision_layer==8, "later arrival preserves physical evidence")
    practice._retire("fixture reset")
    await frames(2)
    check(practice._actors.is_empty() and not practice.active, "practice removes only temporary shoppers")
    check(is_instance_valid(attendant) and attendant.is_visible_in_tree(), "staff retained after practice")
    var crowd: CivicCityAmbientCrowd = city.get_node("CityAmbientCrowd")
    for mobile in [false,true]:
        crowd.mobile_budget = mobile
        crowd._process(.30)
        var atrium := crowd.get_node("MallAtrium") as Node3D
        check(atrium.is_visible_in_tree(), "mall ambient zone selected under mobile="+str(mobile))
        for part in atrium.get_children():
            check(part is MultiMeshInstance3D and part.is_visible_in_tree() and part.multimesh.visible_instance_count > 0,
                "ambient resident part visible under mobile="+str(mobile)+": "+str(part.name))
    var audio := city.get_node_or_null("CivicAudio")
    if audio != null: check(await audio.drain_owned_audio(), "owned audio drained")
    city.free()
    if failures==0:print("CIVIC_CHAOS_CIVIC_CHARACTER_VISIBILITY_PASS checks=%d failures=0"%checks)
    else:print("CIVIC_CHARACTER_VISIBILITY checks=%d failures=%d"%[checks,failures])
    quit(0 if failures==0 else 1)
