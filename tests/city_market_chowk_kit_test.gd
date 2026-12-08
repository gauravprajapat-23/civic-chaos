extends SceneTree
## CITY-01-ART-03: exercise the imported modular kit with repeat placements.

const KIT_PATH := "res://assets/city/market_chowk/"
const PIVOT_TOLERANCE := 0.003
const SIZE_TOLERANCE := Vector3(0.12, 0.08, 0.12)
const ASSETS := {
    "Shopfront": ["frontage/shuttered_shopfront.glb", Vector3(3.20, 2.85, 0.45), 4000],
    "Sign": ["frontage/storefront_sign.glb", Vector3(2.20, 0.42, 0.15), 1800],
    "Signboard": ["pavement/folding_market_signboard.glb", Vector3(0.67, 1.05, 0.75), 2500],
    "Bench": ["pavement/street_bench.glb", Vector3(1.65, 0.88, 0.62), 2500],
    "Ramp": ["pavement/accessible_curb_ramp.glb", Vector3(2.70, 0.16, 3.15), 2500],
}

var checks := 0
var failures := 0


func _initialize() -> void:
    call_deferred("_run")


func _run() -> void:
    var fixture := Node3D.new()
    root.add_child(fixture)
    var modules := {}
    for label: String in ASSETS:
        var asset: Array = ASSETS[label]
        var scene := load(KIT_PATH + asset[0]) as PackedScene
        _check(scene != null, "%s imports as a PackedScene" % label)
        if scene == null:
            continue
        var instances := _check_model(fixture, scene, label, asset[1], asset[2])
        if not instances.is_empty():
            modules[label] = instances

    if modules.has("Shopfront") and modules.has("Sign"):
        _check_sign_mount(modules["Shopfront"], modules["Sign"])
    if modules.has("Ramp"):
        await _check_ramp(fixture, modules["Ramp"][0])

    fixture.free()
    print("Market Chowk modular kit: %d checks, %d failures" % [checks, failures])
    if failures == 0:
        print("CIVIC_CHAOS_CITY_MARKET_CHOWK_KIT_PASS")
    quit(0 if failures == 0 else 1)


func _check_model(fixture: Node3D, scene: PackedScene, label: String,
        expected_size: Vector3, triangle_limit: int) -> Array[Node3D]:
    var first := scene.instantiate() as Node3D
    var repeat := scene.instantiate() as Node3D
    _check(first != null and repeat != null, "%s is a reusable 3D scene" % label)
    if first == null or repeat == null:
        return []
    fixture.add_child(first)
    fixture.add_child(repeat)
    _check(first.transform.is_equal_approx(Transform3D.IDENTITY), "%s has an identity root transform" % label)
    var meshes := _meshes(first)
    var repeat_meshes := _meshes(repeat)
    _check(not meshes.is_empty() and meshes.size() == repeat_meshes.size(),
        "%s has the same visible geometry in every instance" % label)
    if meshes.is_empty() or meshes.size() != repeat_meshes.size():
        return []

    var bounds := _bounds(first)
    var size_error := (bounds.size - expected_size).abs()
    _check(absf(bounds.position.y) <= PIVOT_TOLERANCE,
        "%s has a ground-level pivot at %s" % [label, bounds.position.y])
    _check(size_error.x <= SIZE_TOLERANCE.x and size_error.y <= SIZE_TOLERANCE.y
        and size_error.z <= SIZE_TOLERANCE.z,
        "%s is within its metric dimensions: %s" % [label, bounds.size])
    var triangles := 0
    var surfaces := 0
    for index in meshes.size():
        var mesh := meshes[index].mesh
        _check(mesh == repeat_meshes[index].mesh, "%s copies share imported mesh resources" % label)
        triangles += floori(float(mesh.get_faces().size()) / 3.0)
        surfaces += mesh.get_surface_count()
        for surface_index in mesh.get_surface_count():
            _check(mesh.surface_get_material(surface_index) != null,
                "%s surface %d ships with its material" % [label, surface_index])
    _check(triangles >= 100 and triangles <= triangle_limit,
        "%s triangle count %d is within the construction and mobile bounds" % [label, triangles])
    _check(surfaces <= 8, "%s uses %d render surfaces" % [label, surfaces])

    var first_placement := Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(15, 0.12, -11))
    var repeat_placement := Transform3D(Basis(Vector3.UP, -PI / 4.0), Vector3(-12, 0.23, 10))
    first.transform = first_placement
    repeat.transform = repeat_placement
    _check(first.global_transform.is_equal_approx(first_placement)
        and repeat.global_transform.is_equal_approx(repeat_placement),
        "%s copies accept independent world placements" % label)
    _check(_bounds(first).is_equal_approx(bounds) and _bounds(repeat).is_equal_approx(bounds),
        "%s retains the same local bounds after repeat placement" % label)

    print("  %s: %d triangles, %d surfaces, %s m" % [label, triangles, surfaces, bounds.size])
    return [first, repeat]


func _meshes(model: Node3D) -> Array[MeshInstance3D]:
    var meshes: Array[MeshInstance3D] = []
    if model is MeshInstance3D and model.mesh != null:
        meshes.append(model)
    for child in model.find_children("*", "MeshInstance3D", true, false):
        var instance := child as MeshInstance3D
        if instance.mesh != null:
            meshes.append(instance)
    return meshes


func _bounds(model: Node3D) -> AABB:
    var meshes := _meshes(model)
    var inverse := model.global_transform.affine_inverse()
    var first := meshes[0]
    var result := (inverse * first.global_transform) * first.get_aabb()
    for index in range(1, meshes.size()):
        var instance := meshes[index]
        result = result.merge((inverse * instance.global_transform) * instance.get_aabb())
    return result


func _check_sign_mount(shopfronts: Array[Node3D], signs: Array[Node3D]) -> void:
    # The fascia mounting plane sits behind the face and between the shutter and canopy trim.
    var mount := Vector3(0, 2.311, -0.249)
    var shop_bounds := _bounds(shopfronts[0])
    for index in shopfronts.size():
        var shopfront := shopfronts[index]
        var sign := signs[index]
        sign.reparent(shopfront, false)
        sign.transform = Transform3D(Basis.IDENTITY, mount)
        var sign_bounds := sign.transform * _bounds(sign)
        _check(sign.global_position.is_equal_approx(shopfront.to_global(mount)),
            "storefront sign mount follows frontage placement %d" % (index + 1))
        _check(sign_bounds.position.x >= -1.24 and sign_bounds.end.x <= 1.24
            and sign_bounds.position.y >= 2.299 and sign_bounds.end.y <= 2.705,
            "storefront sign fits between the shutter and canopy trim")
        _check(sign_bounds.position.z < -0.23 and absf(sign_bounds.end.z + 0.1835) <= 0.018,
            "storefront sign faces the street and its rear reaches the fascia studs")

    shopfronts[1].global_transform = shopfronts[0].global_transform.translated_local(Vector3(3.24, 0, 0))
    var relative := shopfronts[0].global_transform.affine_inverse() * shopfronts[1].global_transform
    var next_bay := relative * shop_bounds
    _check(not shop_bounds.intersects(next_bay) and next_bay.position.x - shop_bounds.end.x <= 0.10,
        "adjacent shopfront bays fit with a narrow seam at the 3.24 m repeat pitch")
    _check(signs[1].global_position.is_equal_approx(shopfronts[1].to_global(mount)),
        "sign maintains its mount when the second shopfront is moved into an adjacent bay")


func _check_ramp(fixture: Node3D, ramp: Node3D) -> void:
    # Bake fixture-only physics from the exported geometry and probe its real top surface.
    var body := StaticBody3D.new()
    fixture.add_child(body)
    body.global_transform = ramp.global_transform
    for instance in _meshes(ramp):
        var collision := CollisionShape3D.new()
        body.add_child(collision)
        collision.global_transform = instance.global_transform
        collision.shape = instance.mesh.create_trimesh_shape()
    await physics_frame
    await physics_frame
    var space := body.get_world_3d().direct_space_state
    # Check the center and both edges of the 1.2 m clear strip, 1 cm in from each side.
    for x: float in [-0.59, 0.0, 0.59]:
        var low := _ramp_hit(space, body, x, -1.51)
        var landing := _ramp_hit(space, body, x, 0.34)
        var rises := not low.is_empty() and not landing.is_empty()
        if rises:
            var rise := body.to_local(landing["position"]).y - body.to_local(low["position"]).y
            rises = absf(rise - 0.14) <= 0.012
        _check(rises, "ramp spans a 14 cm curb rise across usable width at x=%s" % x)
        for z: float in [-1.35, -1.12, 0.7, 1.05, 1.52]:
            _ramp_hit(space, body, x, z)

        # Sample the bare incline separately from the raised tactile tiles and landing strips.
        var last_y := -INF
        for step in range(13):
            var z := lerpf(-0.95, 0.25, float(step) / 12.0)
            var hit := _ramp_hit(space, body, x, z)
            if hit.is_empty():
                continue
            var y := body.to_local(hit["position"]).y
            _check(y >= last_y - 0.005, "ramp rises gradually at x=%s z=%s" % [x, z])
            _check(Vector3.UP.angle_to(hit["normal"]) <= atan(1.0 / 12.0) + 0.0005,
                "ramp surface grade is at most 1:12 at x=%s z=%s" % [x, z])
            last_y = y


func _ramp_hit(space: PhysicsDirectSpaceState3D, body: StaticBody3D, x: float, z: float) -> Dictionary:
    var from := body.to_global(Vector3(x, 0.8, z))
    var to := body.to_global(Vector3(x, -0.2, z))
    var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))
    _check(hit.get("collider") == body, "ramp surface is continuous at x=%s z=%s" % [x, z])
    return hit


func _check(condition: bool, message: String) -> void:
    checks += 1
    if not condition:
        failures += 1
        push_error(message)
