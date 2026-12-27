extends SceneTree

const Facades = preload("res://scripts/world/world_002_facade_identity.gd")
const World = preload("res://scripts/world/neighborhood.gd")
const Network = preload("res://scripts/world/city_network_definition.gd")
var checks: int = 0
var failures: int = 0

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var city := World.new()
    root.add_child(city)
    var count: int = 0
    var bespoke_count: int = 0
    var standard_count: int = 0
    var frontages: Dictionary = {}
    for child in city.get_children():
        if not (child.name.begins_with("Building_") or child.name.begins_with("OuterBuilding_")):
            continue
        count += 1
        if child.name == "Building_-1_1":
            # EC-01 replaced exactly this standard lot with an enterable
            # two-floor home; a single solid facade box would be a regression.
            bespoke_count += 1
            _check(child.position == Vector3(-13,0,13) and child.get_node_or_null("World002Facade") == null,
                "pilot home lot/solid-shell replacement changed")
            for label in ["GroundFloor", "UpperWestFloor", "ContinuousStairCollision"]:
                var part := child.get_node_or_null(label) as StaticBody3D
                _check(part != null and not part.find_children("*", "CollisionShape3D", true, false).is_empty(),
                    "pilot home missing actual support " + label)
            _check(child.get_node_or_null("FrontGate") is AnimatableBody3D and
                child.get_node_or_null("IndoorCameraZone") is Area3D,
                "pilot home lost functional gate or indoor camera zone")
            continue
        standard_count += 1
        var facade := child.get_node_or_null("World002Facade") as Node3D
        _check(facade != null, str(child.name) + " facade exists")
        if facade == null:
            continue
        frontages[str(facade.get_meta("front_direction"))] = true
        _check(facade.get_child_count() == 1, str(child.name) + " detail draw call is batched")
        var colliders := child.find_children("*", "CollisionShape3D", false, false)
        _check(colliders.size() == 1, str(child.name) + " keeps one original collider")
        var detail := facade.get_node_or_null("ArchitecturalDetail") as MeshInstance3D
        _check(detail != null and detail.mesh.get_surface_count() == 1, str(child.name) + " detail surface")
        if detail == null or detail.mesh == null:
            continue
        var col := child.get_node("CollisionShape3D") as CollisionShape3D
        var size: Vector3 = (col.shape as BoxShape3D).size
        var extents: AABB = detail.mesh.get_aabb()
        _check(extents.size.x <= size.x + 1.10 and extents.size.z <= size.z + 1.10,
            str(child.name) + " no wide pieces into streets")
        var geometry: Array = detail.mesh.surface_get_arrays(0)
        var baked_colors: PackedColorArray = geometry[Mesh.ARRAY_COLOR]
        var vertices: PackedVector3Array = geometry[Mesh.ARRAY_VERTEX]
        var normals: PackedVector3Array = geometry[Mesh.ARRAY_NORMAL]
        var colors: Dictionary = {}
        var expected_normals: Array[Vector3] = [Vector3.FORWARD, Vector3.BACK,
            Vector3.LEFT, Vector3.RIGHT, Vector3.UP, Vector3.DOWN]
        var style: String = str(facade.get_meta("style"))
        if style == "residential" or style == "terrace":
            # Authored pitched roof adds exactly two opposing slope normals.
            var w: float = size.x * 0.5 + 0.12
            var rise: float = minf(2.1, w * 0.48)
            for side in [-1.0, 1.0]:
                expected_normals.append(Vector3(rise * side, w, 0).normalized())
        var faces: Dictionary = {}
        var all_normals_known: bool = true
        for color in baked_colors:
            colors[color.to_html()] = true
        for normal in normals:
            var found: int = -1
            for index in range(expected_normals.size()):
                # Packed mesh normals are quantized by Godot. Compare their
                # direction, not the string spelling of tiny +/-0.00002 offsets.
                if normal.is_finite() and normal.dot(expected_normals[index]) > 0.99999:
                    found = index
                    break
            if found == -1:
                all_normals_known = false
            else:
                faces[found] = true
        _check(colors.size() >= 7 and all_normals_known and faces.size() == expected_normals.size(),
            str(child.name) + " all six axis faces and only authored roof normals")
        _check(vertices.size() > 180 and vertices.size() < 4500, str(child.name) + " bounded geometry")
    _check(count == 19 and standard_count == 18 and bespoke_count == 1 and frontages.size() >= 3,
        "18 original batched facades and one intentionally enterable home")
    _check(Network.roads().size() == 45 and city.has_node("CommunityPark"), "roads and park remain")
    var shape := Vector3(10,9,11)
    var first := Facades.detail_mesh(shape, "market", Vector3.RIGHT, 2).surface_get_arrays(0)
    var second := Facades.detail_mesh(shape, "market", Vector3.RIGHT, 2).surface_get_arrays(0)
    var third := Facades.detail_mesh(shape, "residential", Vector3.RIGHT, 2).surface_get_arrays(0)
    _check(first[Mesh.ARRAY_VERTEX] == second[Mesh.ARRAY_VERTEX] and first[Mesh.ARRAY_COLOR] == second[Mesh.ARRAY_COLOR],
        "same building renders deterministically")
    _check(first[Mesh.ARRAY_VERTEX] != third[Mesh.ARRAY_VERTEX] and first[Mesh.ARRAY_COLOR] != third[Mesh.ARRAY_COLOR],
        "styles differ in shape and color, not just paint")
    city.queue_free()
    print("WORLD_003A: %d checks, %d failures" % [checks, failures])
    if failures == 0:
        print("CIVIC_CHAOS_WORLD_003A_FACADE_PASS")
    quit(0 if failures == 0 else 1)

func _check(ok: bool, reason: String) -> void:
    checks += 1
    if not ok:
        failures += 1
        push_error(reason)
