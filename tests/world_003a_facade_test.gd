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
    var frontages: Dictionary = {}
    for child in city.get_children():
        if not (child.name.begins_with("Building_") or child.name.begins_with("OuterBuilding_")):
            continue
        count += 1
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
        var faces: Dictionary = {}
        for color in baked_colors:
            colors[color.to_html()] = true
        for normal in normals:
            faces[str(normal)] = true
        _check(colors.size() >= 7 and faces.size() == 6, str(child.name) + " readable details on four sides")
        _check(vertices.size() > 180 and vertices.size() < 4500, str(child.name) + " bounded geometry")
    _check(count == 19 and frontages.size() >= 3, "19 distinct physical building frontages")
    _check(Network.roads().size() == 42 and city.has_node("CommunityPark"), "roads and park remain")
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
