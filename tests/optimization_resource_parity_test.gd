extends SceneTree
## Actual scene resource census without GPU/FPS claims; exact geometry and
## material/transform parity separately recorded from the resource IDs.
const MainScene = preload("res://scenes/core/main.tscn")
const Art = preload("res://scripts/rendering/low_poly_character.gd")
const LOD = preload("res://scripts/rendering/graphics_lod.gd")
var checks: int = 0
var failures: int = 0
func _initialize() -> void:
    call_deferred("_run")
func check(ok: bool, why: String) -> void:
    checks += 1
    if not ok:
        failures += 1
        push_error(why)
func rigs(node: Node, result: Array[Node3D]) -> void:
    if node is Node3D and node.has_node("Torso/Shirt") and node.has_node("Head/Face") and node.has_node("LeftLeg/Shoe"):
        result.append(node)
        return
    for c in node.get_children():
        rigs(c, result)
func mesh_parts(node: Node, result: Array[MeshInstance3D]) -> void:
    if node is MeshInstance3D:
        result.append(node)
    for c in node.get_children():
        mesh_parts(c,result)
func census(scene: Node3D) -> Dictionary:
    var models: Array[Node3D] = []
    rigs(scene,models)
    var mesh_ids := {}
    var shapes := {}
    var rows: Array[String] = []
    var total: int = 0
    for rig in models:
        var parts: Array[MeshInstance3D] = []
        mesh_parts(rig,parts)
        for m in parts:
            if not (m.mesh is BoxMesh):
                continue
            var b := m.mesh as BoxMesh
            mesh_ids[b.get_instance_id()] = true
            shapes[str(b.size)] = true
            total += 1
            var mat := m.material_override as StandardMaterial3D
            rows.append("%s/%s|%s|%s|%s|%s|%.3f|%s|%s" % [
                scene.get_path_to(rig),rig.get_path_to(m),b.size,
                m.transform,m.get_aabb(),mat.albedo_color,mat.roughness,m.visible,m.cast_shadow])
    rows.sort()
    return {"rigs":models.size(),"box_parts":total,"mesh_resources":mesh_ids.size(),
        "distinct_geometry":shapes.size(),"geometry_fingerprint":"\n".join(rows).sha256_text()}
func _run() -> void:
    var observe := "--observe-baseline" in OS.get_cmdline_user_args()
    var main := MainScene.instantiate() as Node3D
    root.add_child(main)
    for i in range(12):
        await physics_frame
    var c: Dictionary = census(main)
    check(c["rigs"] >= 15 and c["box_parts"] >= 300, "actual Main includes full visible citizen and venue rigs")
    check(c["distinct_geometry"] >= 12,"unique authored shapes preserved")
    var l: CivicGraphicsLOD = main.graphics_lod
    var essential: int = 0
    var proxy: int = 0
    for entry in l.tracked:
        if is_instance_valid(entry["low"]) and entry["low"] != entry["high"]:
            proxy += 1
        else:
            essential += 1
    check(essential > 0, "actual Main registers essential shell meshes")
    if not observe:
        check(c["mesh_resources"] == c["distinct_geometry"], "one immutable geometry resource per distinct resident box size")
    # Every existing mesh remains visible even after an external hide; no
    # visibility/collision or player-agent cap changes are permitted.
    for entry in l.tracked:
        if not is_instance_valid(entry["low"]):
            entry["high"].hide()
    l.update_lod()
    for entry in l.tracked:
        if not is_instance_valid(entry["low"]):
            check(entry["high"].visible, "essential shell still visible")
    print("CIVIC_OPT_RESOURCE_CENSUS ",JSON.stringify(c))
    print("CIVIC_OPT_LOD_CENSUS ",JSON.stringify({"tracks":l.tracked.size(),"actual_proxy_pairs":proxy,"essential":essential}))
    if "--benchmark-lod" in OS.get_cmdline_user_args():
        # This measures only the actual existing LOD method on the exact live
        # tracked set. No frame-rate, GPU or device claim.
        for i in range(30): l.update_lod()
        var lod_samples: Array[int] = []
        for trial in range(5):
            var begin := Time.get_ticks_usec()
            for i in range(300): l.update_lod()
            lod_samples.append(Time.get_ticks_usec()-begin)
        print("CIVIC_OPT_LOD_WALL_US_300 ",lod_samples)
    # Exercise actual high/low proxies and invalid node cleanup, unlike
    # Main's authored essential-only population.
    var lod_root := Node3D.new()
    root.add_child(lod_root)
    var camera := Camera3D.new()
    lod_root.add_child(camera)
    var controller := LOD.new()
    lod_root.add_child(controller)
    check(controller.configure(camera,LOD.Quality.BALANCED),"real proxy controller configured")
    var high := MeshInstance3D.new()
    var proxy_mesh := MeshInstance3D.new()
    lod_root.add_child(high)
    lod_root.add_child(proxy_mesh)
    check(controller.register_mesh(high,proxy_mesh),"real replacement registered")
    for quality in [LOD.Quality.LOW,LOD.Quality.BALANCED,LOD.Quality.HIGH]:
        controller.configure(camera,quality)
        var factor: float = 0.65 if quality==LOD.Quality.LOW else 1.5 if quality==LOD.Quality.HIGH else 1.0
        high.position.z = -(controller.near_distance*factor-0.05)
        controller.update_lod()
        check(high.visible and not proxy_mesh.visible,"original near threshold preserved")
        high.position.z = -(controller.near_distance*factor+0.05)
        controller.update_lod()
        check(not high.visible and proxy_mesh.visible,"original far proxy threshold preserved")
    if not observe:
        proxy_mesh.free()
        controller.update_lod()
        check(high.visible and controller.tracked.size()==1,"freed proxy restores essential high shell")
        high.free()
        controller.update_lod()
        check(controller.tracked.is_empty(),"freed high entry pruned")
    lod_root.free()
    # Test two independent rigs with different palettes and limb posing.
    var a := Node3D.new()
    var b := Node3D.new()
    root.add_child(a)
    root.add_child(b)
    var arms_a := Art.build(a, Color.RED,Color.BISQUE,Color.BLUE,Color.WHITE)
    var arms_b := Art.build(b, Color.GREEN,Color.SIENNA,Color.BLACK,Color.YELLOW)
    var shirt_a := a.get_node("Torso/Shirt") as MeshInstance3D
    var shirt_b := b.get_node("Torso/Shirt") as MeshInstance3D
    if not observe: check(shirt_a.mesh == shirt_b.mesh,"same geometry shared by differently dressed actors")
    check(shirt_a.material_override != shirt_b.material_override,"palettes remain separate per resident")
    check((shirt_a.material_override as StandardMaterial3D).albedo_color == Color.RED and (shirt_b.material_override as StandardMaterial3D).albedo_color == Color.GREEN, "actual colors retained")
    arms_a["LeftArm"].rotation.x = 0.4
    check(is_zero_approx(arms_b["LeftArm"].rotation.x),"individual animation pivot independent")
    var material_a := shirt_a.material_override as StandardMaterial3D
    material_a.albedo_color = Color.AQUA
    check((shirt_b.material_override as StandardMaterial3D).albedo_color == Color.GREEN, "material mutation cannot alter second actor")
    var released_mesh: WeakRef = weakref(shirt_a.mesh)
    a.free()
    b.free()
    var audio := main.get_node_or_null("CivicAudio")
    if audio != null:
        check(await audio.drain_owned_audio(),"scene-owned audio drained")
    main.free()
    await process_frame
    check(released_mesh.get_ref() == null,"resident mesh cache does not retain resources after all actors retire")
    if failures == 0:
        if observe: print("CIVIC_OPT_BASELINE_OBSERVATION checks=%d failures=0"%checks)
        else: print("CIVIC_CHAOS_OPTIMIZATION_RESOURCE_PARITY_PASS checks=%d failures=0"%checks)
    else: print("CIVIC_OPTIMIZATION_RESOURCE_PARITY_FAIL checks=%d failures=%d"%[checks,failures])
    quit(0 if failures == 0 else 1)
