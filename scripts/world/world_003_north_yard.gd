class_name CivicNorthYard
extends RefCounted
## Walkable extension north of the original city. It never contributes
## drivable roads, traffic lanes, rewards, or mission triggers.
const Facade = preload("res://scripts/world/world_002_facade_identity.gd")
const WEST: float = 14.0
const EAST: float = 86.0
const NORTH: float = -198.0
const SEAM: float = -144.0
const GATE_A: float = 29.0
const GATE_B: float = 73.0
const GATE_HALF: float = 3.1
const PEDESTRIAN_OFFSET: float = 0.72
const PATH_ENTRY: float = -124.5
const PARK_WIDTH: float = 4.0
const OVERVIEW_CENTER := Vector2(0, -38)
const OVERVIEW_SPAN: float = 330.0
const MARKET_POI := Vector3(GATE_A + PEDESTRIAN_OFFSET, 0.06, -162)
const DEPOT_POI := Vector3(GATE_B + PEDESTRIAN_OFFSET, 0.06, -186)

static func enabled(extent: float, road_width: float) -> bool:
    return is_equal_approx(extent, 120.0) and is_equal_approx(road_width, 8.0)

static func wall_spans(half: float) -> Array[Vector2]:
    return [Vector2(-half, GATE_A - GATE_HALF),
        Vector2(GATE_A + GATE_HALF, GATE_B - GATE_HALF),
        Vector2(GATE_B + GATE_HALF, half)]

static func paths() -> Array[PackedVector3Array]:
    return [
        PackedVector3Array([Vector3(GATE_A+PEDESTRIAN_OFFSET,0,PATH_ENTRY), Vector3(GATE_A+PEDESTRIAN_OFFSET,0,-189)]),
        PackedVector3Array([Vector3(GATE_B+PEDESTRIAN_OFFSET,0,PATH_ENTRY), Vector3(GATE_B+PEDESTRIAN_OFFSET,0,-189)]),
        PackedVector3Array([Vector3(GATE_A+PEDESTRIAN_OFFSET,0,-162), Vector3(GATE_B+PEDESTRIAN_OFFSET,0,-162)]),
        PackedVector3Array([Vector3(GATE_A+PEDESTRIAN_OFFSET,0,-186), Vector3(GATE_B+PEDESTRIAN_OFFSET,0,-186)]),
    ]

static func build(parent: Node3D) -> void:
    var yard := Node3D.new()
    yard.name = "NorthDepotQuarter"
    parent.add_child(yard)
    _box(yard, "NorthYardGround", Vector3((WEST + EAST) * 0.5,-0.30,(NORTH + SEAM) * 0.5),
        Vector3(EAST-WEST,0.50,SEAM-NORTH+0.10), Color("#686b55"), true)
    for side: float in [WEST, EAST]:
        _box(yard, "RetainingSide_%d" % int(side), Vector3(side,0.70,(NORTH+SEAM)*0.5),
            Vector3(0.35,1.50,SEAM-NORTH+0.40), Color("#71665a"), true)
    _box(yard, "RetainingNorth", Vector3((WEST+EAST)*0.5,0.70,NORTH),
        Vector3(EAST-WEST,1.50,0.35), Color("#625c51"), true)
    var footpaths: Array[PackedVector3Array] = paths()
    for index in range(footpaths.size()):
        var points: PackedVector3Array = footpaths[index]
        var delta: Vector3 = points[1] - points[0]
        var width: float = PARK_WIDTH if index < 2 else 5.0
        var size := Vector3(absf(delta.x) + width,0.10,absf(delta.z) + width)
        # Do not project surfacing into the existing carriageway.
        if index < 2:
            size.z -= width
        var at: Vector3 = (points[0]+points[1])*0.5
        at.y = -0.012 + float(index) * 0.001
        _box(yard, "CoveredFootpath_%d" % index, at, size, Color("#8f8a76"), true)
    for entrance: float in [GATE_A, GATE_B]:
        # 1.25m clear pedestrian slots. Ordinary cars stay outside the yard.
        for index in range(-2,3):
            _box(yard, "AccessBollard_%d_%d" % [int(entrance), index+2],
                Vector3(entrance+float(index)*1.45,0.44,SEAM),
                Vector3(0.18,0.85,0.18), Color("#514736"), true)
        var sign := Label3D.new()
        sign.name = "DepotEntry_%d" % int(entrance)
        sign.position = Vector3(entrance,2.55,SEAM-1.3)
        sign.text = "NORTH DEPOT • ON FOOT"
        sign.font_size = 46
        sign.pixel_size = 0.011
        sign.outline_size = 7
        yard.add_child(sign)
    _building(yard, "BrickMarketHall", Vector3(48,0,-153), Vector3(23,8.6,10),
        "market", Vector3.FORWARD, 2)
    _building(yard, "OldDepotWorkshop", Vector3(52,0,-174), Vector3(24,10.0,12),
        "mixed", Vector3.BACK, 11)
    _building(yard, "StationOffice", Vector3(62,0,-193), Vector3(14,7.5,6.6),
        "civic", Vector3.BACK, 17)
    for index in range(4):
        var x: float = 35.5+float(index)*8.1
        _box(yard, "PromenadePlanter_%d" % index, Vector3(x,0.40,-189.9),
            Vector3(2.5,0.85,1.6), Color("#777263"), true)
        _box(yard, "PromenadeGreen_%d" % index, Vector3(x,0.88,-189.9),
            Vector3(1.9,0.38,1.1), Color("#515d3d"), false)
    for index in range(3):
        var z: float = -151.5-float(index)*11.5
        _box(yard,"YardLamp_%d"%index, Vector3(76.8,1.95,z),
            Vector3(0.13,3.8,0.13), Color("#55554f"), false)
        _box(yard,"YardLampHead_%d"%index, Vector3(76.55,3.87,z),
            Vector3(0.62,0.16,0.28), Color("#bca57b"), false)

static func _building(parent: Node3D, label: String, base: Vector3, size: Vector3,
        style: String, front: Vector3, variant: int) -> void:
    var shell: Node3D = _box(parent,label,base+Vector3.UP*(size.y*0.5),
        size, Facade.wall_color(style, variant), true)
    Facade.build(shell,size,style,front,variant)

static func _box(parent: Node3D, label: String, at: Vector3, size: Vector3,
        color: Color, solid: bool) -> Node3D:
    var root: Node3D = StaticBody3D.new() if solid else Node3D.new()
    root.name = label
    root.position = at
    parent.add_child(root)
    if solid:
        var collision := CollisionShape3D.new()
        var box_shape := BoxShape3D.new()
        box_shape.size = size
        collision.shape = box_shape
        root.add_child(collision)
    var view := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    view.mesh = mesh
    var paint := StandardMaterial3D.new()
    paint.albedo_color = color
    paint.roughness = 0.96
    view.material_override = paint
    root.add_child(view)
    return root
