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
        _edge_guard(yard, "NorthSideBoundary_%d" % int(side),
            Vector3(side,5.10,(NORTH+SEAM)*0.5),Vector3(0.35,7.30,SEAM-NORTH+0.40))
    _box(yard, "RetainingNorth", Vector3((WEST+EAST)*0.5,0.70,NORTH),
        Vector3(EAST-WEST,1.50,0.35), Color("#625c51"), true)
    _edge_guard(yard, "NorthEndBoundary", Vector3((WEST+EAST)*0.5,5.10,NORTH),Vector3(EAST-WEST,7.30,0.35))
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
    var market: Node3D = _building(yard, "BrickMarketHall", Vector3(48,0,-153), Vector3(23,8.6,10),
        "market", Vector3.FORWARD, 2)
    _roof(market, "MarketPitchedRoof", 23.25, 10.25, 4.52, 1.55, Color("#765044"))
    var depot: Node3D = _building(yard, "OldDepotWorkshop", Vector3(52,0,-174), Vector3(24,10.0,12),
        "mixed", Vector3.BACK, 11)
    for i in range(3):
        var cap := Node3D.new()
        cap.position.z = -4.0 + float(i)*4.0
        depot.add_child(cap)
        _roof(cap, "WorkshopRoofBay_%d" % i, 24.25, 4.00, 5.22, 1.15, Color("#66645b"))
    _building(yard, "StationOffice", Vector3(62,0,-193), Vector3(14,7.5,6.6),
        "civic", Vector3.BACK, 17)
    for index in range(3):
        var x: float = 40.0 + float(index)*7.5
        _market_cover(yard, x, index)
    for index in range(4):
        var x: float = 21.5 if index % 2 == 0 else 80.5
        var z: float = -155.0 if index < 2 else -180.0
        _shade_tree(yard, Vector3(x,0,z), index)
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
        style: String, front: Vector3, variant: int) -> Node3D:
    var shell: Node3D = _box(parent,label,base+Vector3.UP*(size.y*0.5),
        size, Facade.wall_color(style, variant), true)
    Facade.build(shell,size,style,front,variant)
    if style != "civic":
        var paint := (shell.get_node("Geometry") as MeshInstance3D).material_override as StandardMaterial3D
        paint.albedo_texture = _masonry()
        paint.uv1_scale = Vector3(6,4,1)
    return shell

static var _masonry_texture: ImageTexture
static func _masonry() -> ImageTexture:
    if _masonry_texture == null:
        var image: Image = Image.create_empty(128,64,false,Image.FORMAT_RGB8)
        for y in range(64):
            for x in range(128):
                var row: int = floori(float(y) / 8.0)
                var position: int = posmod(x+16*(row%2),128)
                var brick: int = floori(float(position) / 32.0)
                var tone: float = 0.87 + float(posmod(row*17+brick*3,8))*0.014
                if posmod(y,8) == 0 or posmod(position,32) == 0:
                    tone = 0.68
                image.set_pixel(x,y,Color(tone,tone,tone))
        image.generate_mipmaps()
        _masonry_texture = ImageTexture.create_from_image(image)
    return _masonry_texture

static func _market_cover(parent: Node3D, x: float, index: int) -> void:
    # Behind curb line, outside both the east and west circulation lanes.
    var center := Vector3(x,0,-165.85)
    for side: float in [-1.0,1.0]:
        for fore: float in [-1.0,1.0]:
            _box(parent,"StallPost_%d_%s_%s" % [index,side,fore],
                center+Vector3(side*1.60,1.16,fore*0.60),Vector3(0.07,2.32,0.07),Color("#5e5142"),false)
    var covers := [Color("#795345"),Color("#59634d"),Color("#665542")]
    _box(parent,"StallCover_%d"%index,center+Vector3(0,2.30,0),Vector3(3.45,0.10,1.55),covers[index],false)
    _box(parent,"StallCounter_%d"%index,center+Vector3(0,0.72,0),Vector3(2.72,0.90,0.74),Color("#8d7a59"),true)

static func _shade_tree(parent: Node3D, origin: Vector3, index: int) -> void:
    _box(parent,"TreeTrunk_%d"%index,origin+Vector3.UP*1.42,Vector3(0.22,2.84,0.23),Color("#69604b"),false)
    for crown: int in range(2):
        var view := MeshInstance3D.new()
        view.name = "ShadeCrown_%d_%d" % [index,crown]
        var leaf := SphereMesh.new()
        leaf.radial_segments = 8
        leaf.rings = 4
        leaf.radius = 1.24 + float(crown) * 0.21
        leaf.height = 1.58 + float(crown) * 0.30
        view.mesh = leaf
        view.position = origin + Vector3(float(crown)*0.42,3.15+float(crown)*0.42,0)
        var paint := StandardMaterial3D.new()
        paint.albedo_color = Color("#4e5b3d").lightened(float(crown)*0.08)
        paint.roughness = 0.97
        view.material_override = paint
        parent.add_child(view)

static func _roof(parent: Node3D, label: String, width: float, depth: float,
        base_y: float, rise: float, color: Color) -> void:
    var left: float = -width * 0.5
    var right: float = width * 0.5
    var front: float = -depth * 0.5
    var back: float = depth * 0.5
    var a := Vector3(left,base_y,front)
    var b := Vector3(right,base_y,front)
    var c := Vector3(right,base_y,back)
    var d := Vector3(left,base_y,back)
    var r1 := Vector3(left,base_y+rise,0)
    var r2 := Vector3(right,base_y+rise,0)
    var surface := SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    _roof_triangle(surface,a,b,r1,Vector3.UP)
    _roof_triangle(surface,b,r2,r1,Vector3.UP)
    _roof_triangle(surface,r1,r2,d,Vector3.UP)
    _roof_triangle(surface,r2,c,d,Vector3.UP)
    _roof_triangle(surface,a,r1,d,Vector3.LEFT)
    _roof_triangle(surface,b,c,r2,Vector3.RIGHT)
    var view := MeshInstance3D.new()
    view.name = label
    view.mesh = surface.commit()
    var paint := StandardMaterial3D.new()
    paint.albedo_color = color
    paint.roughness = 0.93
    view.material_override = paint
    parent.add_child(view)

static func _roof_triangle(surface: SurfaceTool, a: Vector3, b: Vector3,
        c: Vector3, outward: Vector3) -> void:
    var cross: Vector3 = (b-a).cross(c-a).normalized()
    var reverse: bool = cross.dot(outward) > 0.0
    for vertex: Vector3 in [a,c,b] if reverse else [a,b,c]:
        surface.set_normal(cross if reverse else -cross)
        surface.add_vertex(vertex)

static func _edge_guard(parent: Node3D, label: String, at: Vector3, size: Vector3) -> void:
    # Planter-height visible retaining walls use the same jump-height safety
    # perimeter as the original city, without introducing a tall visual wall.
    var wall := StaticBody3D.new()
    wall.name = label
    wall.position = at
    var collision := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = size
    collision.shape = box
    wall.add_child(collision)
    parent.add_child(wall)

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
    view.name = "Geometry"
    var mesh := BoxMesh.new()
    mesh.size = size
    view.mesh = mesh
    var paint := StandardMaterial3D.new()
    paint.albedo_color = color
    paint.roughness = 0.96
    view.material_override = paint
    root.add_child(view)
    return root
