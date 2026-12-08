@tool
extends RefCounted
## Physical street furniture on the east side of Market Chowk's north footpath.

const STALL = preload("res://assets/city/market_chowk/market/produce_stall.glb")
const CRATE = preload("res://assets/city/market_chowk/market/mango_crate.glb")
const LITTER_STATION = preload("res://assets/city/market_chowk/street/dual_stream_litter_station.glb")
const SHELTER = preload("res://assets/city/market_chowk/street/market_chowk_bus_shelter.glb")

const PAVEMENT_HEIGHT: float = 0.035
const TERRAIN_HEIGHT: float = -0.05
const PLAZA := Rect2(6.0, -27.0, 10.0, 5.28)
const RAMP_DEPTH: float = 0.60


static func build(neighborhood: Node3D) -> void:
    var group := Node3D.new()
    group.name = "MarketChowkProps"
    neighborhood.add_child(group)
    _pave_plaza(group)

    # Faces the road from beyond the existing sidewalk. The waiting area
    # can be entered between the front posts.
    _build_shelter(_place(group, "BusShelter", SHELTER, Vector2(8.40, -24.60), PI * 0.5))
    # Market counters face the open southern aisle. Keep the north-east
    # Free Roam site and both entrances to the Community Garden clear.
    _build_stall(_place(group, "ProduceStall", STALL, Vector2(13.40, -25.65), PI))
    var crate := _place(group, "MangoCrate", CRATE, Vector2(15.10, -25.36), PI)
    _box(crate, "CrateBody", Vector3(0, 0.105, 0), Vector3(0.68, 0.21, 0.47))
    var bin := _place(group, "LitterStation", LITTER_STATION, Vector2(10.65, -25.85), PI)
    _box(bin, "Plinth", Vector3(0, 0.085, 0), Vector3(1.28, 0.17, 0.55))
    _box(bin, "BinCabinets", Vector3(0, 0.55, 0), Vector3(1.20, 0.79, 0.54))


static func _place(group: Node3D, id: String, scene: PackedScene, at: Vector2,
        yaw: float) -> StaticBody3D:
    var body := _static_body(group, id)
    body.position = Vector3(at.x, PAVEMENT_HEIGHT, at.y)
    body.rotation.y = yaw
    var model := scene.instantiate() as Node3D
    model.name = "Model"
    body.add_child(model)
    return body


static func _build_stall(body: StaticBody3D) -> void:
    for side in [-1.0, 1.0]:
        var x: float = side * 1.04
        _box(body, "FrontPost", Vector3(x, 1.06, -0.63), Vector3(0.13, 2.12, 0.135))
        _box(body, "RearPost", Vector3(x, 1.185, 0.62), Vector3(0.13, 2.37, 0.135))
    _box(body, "Counter", Vector3(0, 0.65, -0.27), Vector3(2.19, 0.19, 0.92))
    _box(body, "RearShelf", Vector3(0, 0.96, 0.30), Vector3(2.11, 0.18, 0.44))
    _box(body, "HangingSign", Vector3(0, 1.82, -0.76), Vector3(1.12, 0.22, 0.055))
    _box(body, "Canopy", Vector3(0, 2.23, 0.0), Vector3(2.34, 0.09, 1.40), -0.20)


static func _build_shelter(body: StaticBody3D) -> void:
    for side in [-1.0, 1.0]:
        var x: float = side * 1.66
        _box(body, "FrontPost", Vector3(x, 1.26, -0.48), Vector3(0.15, 2.52, 0.18))
        _box(body, "RearPost", Vector3(x, 1.26, 0.62), Vector3(0.15, 2.52, 0.18))
    _box(body, "Bench", Vector3(-0.22, 0.43, 0.30), Vector3(2.52, 0.16, 0.47))
    _box(body, "Windbreak", Vector3(0, 1.16, 0.61), Vector3(3.38, 1.49, 0.12))
    _box(body, "Roof", Vector3(0, 2.52, -0.09), Vector3(3.88, 0.16, 1.80))


static func _pave_plaza(group: Node3D) -> void:
    var floor_body := _static_body(group, "PavedPlaza")
    var top := _plaza_corners(PLAZA, PAVEMENT_HEIGHT)
    # The west edge meets the existing sidewalk at its height. The other
    # three edges taper to the terrain, so no curb step is added to entry.
    var bottom_area := Rect2(PLAZA.position - Vector2(0, RAMP_DEPTH),
        PLAZA.size + Vector2(RAMP_DEPTH, RAMP_DEPTH * 2.0))
    var bottom := _plaza_corners(bottom_area, TERRAIN_HEIGHT)
    var slab := ConvexPolygonShape3D.new()
    slab.points = top + bottom
    var collider := CollisionShape3D.new()
    collider.shape = slab
    floor_body.add_child(collider)

    var surface := SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    surface.set_smooth_group(-1)
    surface.add_triangle_fan(top)
    for edge in range(3):
        var next := edge + 1
        surface.add_triangle_fan(PackedVector3Array([top[edge], bottom[edge],
            bottom[next], top[next]]))
    surface.generate_normals()
    var material := StandardMaterial3D.new()
    material.albedo_color = Color("#ad9f86")
    material.roughness = 0.93
    var mesh := MeshInstance3D.new()
    mesh.name = "Paving"
    mesh.mesh = surface.commit()
    mesh.material_override = material
    floor_body.add_child(mesh)


static func _plaza_corners(area: Rect2, height: float) -> PackedVector3Array:
    return PackedVector3Array([
        Vector3(area.position.x, height, area.position.y),
        Vector3(area.end.x, height, area.position.y),
        Vector3(area.end.x, height, area.end.y),
        Vector3(area.position.x, height, area.end.y)
    ])


static func _static_body(parent: Node3D, id: String) -> StaticBody3D:
    var body := StaticBody3D.new()
    body.name = id
    body.collision_layer = 1
    body.collision_mask = 0
    parent.add_child(body)
    return body


static func _box(body: StaticBody3D, id: String, center: Vector3, size: Vector3,
        pitch: float = 0.0) -> void:
    var collider := CollisionShape3D.new()
    collider.name = id
    collider.position = center
    collider.rotation.x = pitch
    var shape := BoxShape3D.new()
    shape.size = size
    collider.shape = shape
    body.add_child(collider, true)
