class_name CivicWorld002FacadeIdentity
extends RefCounted
## Street-scale facade kit. One vertex-colored mesh per building; no new
## physics bodies or per-window nodes. The original collision shell stays put.

const FACES := [Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK, Vector3.LEFT]
const PALETTES := {
    "market": [Color("#a9886a"), Color("#695649"), Color("#4e4d3c"), Color("#a58155")],
    "residential": [Color("#b3ad98"), Color("#807766"), Color("#545e53"), Color("#7f795a")],
    "civic": [Color("#aaa8a0"), Color("#73736c"), Color("#444d50"), Color("#6d715f")],
    "mixed": [Color("#9e8e80"), Color("#655951"), Color("#4c5559"), Color("#8d765d")],
    "terrace": [Color("#cc9279"), Color("#c8bba4"), Color("#376063"), Color("#735c49")],
    "warehouse": [Color("#827a70"), Color("#646b69"), Color("#343d47"), Color("#cb863d")],
    "apartment": [Color("#809ca9"), Color("#c2c2ad"), Color("#374c65"), Color("#536e7d")],
}

static func wall_color(style: String, variant: int) -> Color:
    var tones: Array = PALETTES.get(style, PALETTES["mixed"])
    var base: Color = tones[0]
    return _variation(base, variant)

static func nearest_frontage(center: Vector3, street_axes: Array[float]) -> Vector3:
    var distance: float = INF
    var facing := Vector3.FORWARD
    for axis in street_axes:
        var dx: float = axis - center.x
        var dz: float = axis - center.z
        if absf(dx) < distance:
            distance = absf(dx)
            facing = Vector3.RIGHT if dx > 0.0 else Vector3.LEFT
        if absf(dz) < distance:
            distance = absf(dz)
            facing = Vector3.BACK if dz > 0.0 else Vector3.FORWARD
    return facing

static func build(parent: Node3D, shape: Vector3, style: String,
        front: Vector3 = Vector3.FORWARD, variant: int = 0) -> void:
    if parent == null or shape.x < 2.5 or shape.y < 4.0 or shape.z < 2.5:
        return
    var frontage := Node3D.new()
    frontage.name = "World002Facade"
    frontage.set_meta("style", style)
    frontage.set_meta("front_direction", front)
    parent.add_child(frontage)

    var mesh := MeshInstance3D.new()
    mesh.name = "ArchitecturalDetail"
    mesh.mesh = detail_mesh(shape, style, front, variant)
    var paint := StandardMaterial3D.new()
    paint.vertex_color_use_as_albedo = true
    paint.roughness = 0.89
    mesh.material_override = paint
    mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    # Keep the physical wall visible at distance; only small detail fades.
    mesh.visibility_range_end = 115.0
    mesh.visibility_range_end_margin = 12.0
    mesh.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
    frontage.add_child(mesh)

static func detail_mesh(shape: Vector3, style: String, front: Vector3, variant: int) -> ArrayMesh:
    var surface := SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    var tones: Array = PALETTES.get(style, PALETTES["mixed"])
    var stone: Color = _variation(tones[1], variant)
    var metal: Color = tones[2]
    var accent: Color = _variation(tones[3], variant * 2)
    var floor_y: float = -shape.y * 0.5
    var roof_y: float = shape.y * 0.5
    for normal in FACES:
        var width: float = shape.x if absf(normal.z) > 0.5 else shape.z
        var depth: float = shape.z if absf(normal.z) > 0.5 else shape.x
        var forward: bool = normal == front
        var tangent: Vector3 = Vector3.UP.cross(normal)
        var origin: Vector3 = normal * (depth * 0.5 + 0.012)
        _panel(surface, origin + Vector3.UP * (floor_y + 0.22), tangent, normal,
            width, 0.44, stone.darkened(0.13))
        _panel(surface, origin + Vector3.UP * (roof_y - 0.34), tangent, normal,
            width, 0.18, stone)
        if forward:
            _entry(surface, origin, tangent, normal, width, floor_y, style, stone, metal, accent)
        elif width > 6.0:
            # Secondary sides read as service elevations, not an identical shop front.
            var vent_at: Vector3 = origin + tangent * width * 0.27 + Vector3.UP * (floor_y + 1.32)
            _panel(surface, vent_at, tangent, normal, 0.95, 0.66, metal.darkened(0.08))
            for slat in range(3):
                _panel(surface, vent_at + normal * 0.012 + Vector3.UP * (float(slat) * 0.12 - 0.12),
                    tangent, normal, 0.80, 0.037, stone)
        var columns: int = clampi(int(floor(width / (2.4 if style == "residential" else 3.1))), 2, 5)
        var step: float = width / float(columns + 1)
        var rows: int = clampi(int(floor((shape.y - 4.0) / 2.7)) + 1, 1, 6)
        for row in range(rows):
            var y: float = floor_y + 3.60 + float(row) * 2.65
            if y + 0.66 > roof_y - 0.60:
                continue
            _panel(surface, origin + Vector3.UP * (y - 0.82), tangent, normal, width, 0.085,
                stone.lightened(0.11))
            for column in range(columns):
                var x: float = -width * 0.5 + step * float(column + 1)
                var at: Vector3 = origin + tangent * x + Vector3.UP * y
                var span: float = minf(step * (0.60 if style == "residential" else 0.73), 1.65)
                var glass: Color = Color("#394247").lightened(float(posmod(variant + row * 3 + column * 5, 7)) * 0.023)
                _window(surface, at, tangent, normal, span, stone, glass)
                if forward and column % 2 == 0 and (style == "apartment" or (style == "residential" and row == 0)):
                    var balcony: Vector3 = at + normal * 0.23 - Vector3.UP * 0.73
                    _box(surface, balcony, _dimensions(normal, span * 1.18, 0.14, 0.46), stone)
                    _panel(surface, balcony + normal * 0.24 + Vector3.UP * 0.25, tangent,
                        normal, span * 1.10, 0.34, metal)
    # Different silhouettes stay in the same lightweight facade mesh.
    _box(surface,Vector3(0,roof_y+0.10,0),Vector3(shape.x+0.22,0.20,shape.z+0.22),stone)
    match style:
        "terrace", "residential":
            _pitched_roof(surface,shape,roof_y+0.18,accent)
        "warehouse":
            for bay in [-1,1]:
                var at := Vector3(float(bay)*shape.x*0.24,roof_y+0.33,0.0)
                _box(surface,at,Vector3(shape.x*0.42,0.36,shape.z*0.82),metal)
                _box(surface,at+Vector3(0,0.29,0),Vector3(shape.x*0.30,0.22,shape.z*0.75),stone)
        "civic":
            _box(surface,Vector3(0,roof_y+0.40,-shape.z*0.10),Vector3(shape.x*0.65,0.6,shape.z*0.55),stone)
            _box(surface,Vector3(0,roof_y+0.91,-shape.z*0.10),Vector3(shape.x*0.42,0.48,shape.z*0.40),stone.lightened(0.12))
        "apartment":
            _box(surface,Vector3(shape.x*0.14,roof_y+0.61,0),Vector3(shape.x*0.45,1.02,shape.z*0.61),metal)
            _box(surface,Vector3(-shape.x*0.30,roof_y+0.49,shape.z*0.23),Vector3(1.5,0.78,1.45),accent)
        _:
            for sign_side in [-1,1]:
                _box(surface,Vector3(0,roof_y+0.28,float(sign_side)*shape.z*0.45),Vector3(shape.x,0.31,0.32),accent)
    return surface.commit()

static func _pitched_roof(surface: SurfaceTool, shape: Vector3, base: float, color: Color) -> void:
    var w: float = shape.x*0.5+0.12
    var d: float = shape.z*0.5+0.13
    var rise: float = minf(2.1,w*0.48)
    var length := Vector3.FORWARD*d
    for side in [-1.0,1.0]:
        var slope := Vector3(w*0.5,-rise*0.5*side,0)
        var normal: Vector3 = slope.cross(length).normalized()
        _quad(surface,Vector3(w*0.5*side,base+rise*0.5,0),slope,length,normal,color)
        var end_normal := Vector3(0,0,side)
        var tip := Vector3(0,base+rise,d*side)
        var left := Vector3(w*side,base,d*side)
        var right := Vector3(-w*side,base,d*side)
        for vertex: Vector3 in [left,right,tip]:
            surface.set_color(color.darkened(0.07))
            surface.set_normal(end_normal)
            surface.add_vertex(vertex)

static func _entry(surface: SurfaceTool, origin: Vector3, tangent: Vector3, normal: Vector3,
        width: float, floor_y: float, style: String, stone: Color, metal: Color, accent: Color) -> void:
    var door_width: float = 2.35 if style == "civic" else 1.45
    var door: Vector3 = origin + Vector3.UP * (floor_y + 1.16)
    _panel(surface, door, tangent, normal, door_width + 0.20, 2.34, stone)
    _panel(surface, door + normal * 0.014, tangent, normal, door_width, 2.19, metal.darkened(0.15))
    _panel(surface, door + normal * 0.028 + tangent * (door_width * 0.31), tangent, normal,
        0.065, 0.29, stone.lightened(0.25))
    var canopy: float = minf(width * 0.70, 5.5 if style == "market" else 3.35)
    _box(surface, origin + normal * 0.24 + Vector3.UP * (floor_y + 2.48),
        _dimensions(normal, canopy, 0.16, 0.47), accent)
    if style == "warehouse":
        var bay: Vector3 = origin + Vector3.UP*(floor_y+1.35)
        var bay_width: float = minf(3.8,width*0.65)
        _panel(surface,bay + normal*0.032,tangent,normal,bay_width,2.55,metal)
        for band in range(7):
            _panel(surface,bay + normal*0.048 + Vector3.UP*(float(band)-3.0)*0.29,
                tangent,normal,bay_width-0.14,0.035,stone)
    if style == "market" or style == "mixed":
        _panel(surface, origin + Vector3.UP * (floor_y + 2.77), tangent, normal,
            canopy, 0.37, metal)
        for side in [-1.0, 1.0]:
            var shop: Vector3 = door + tangent * (minf(2.7, width * 0.27) * side)
            _panel(surface, shop, tangent, normal, minf(width * 0.20, 2.12), 1.77, stone)
            _panel(surface, shop + normal * 0.016, tangent, normal,
                minf(width * 0.18, 1.95), 1.57, Color("#393d3c"))
            _panel(surface, shop + normal * 0.030, tangent, normal, 0.045, 1.58, stone)

static func _window(surface: SurfaceTool, at: Vector3, tangent: Vector3, normal: Vector3,
        width: float, stone: Color, glass: Color) -> void:
    _panel(surface, at, tangent, normal, width + 0.16, 1.31, stone)
    _panel(surface, at + normal * 0.012, tangent, normal, width, 1.14, glass)
    _panel(surface, at + normal * 0.026, tangent, normal, 0.047, 1.16, stone)
    _panel(surface, at + normal * 0.028 + Vector3.UP * 0.21, tangent, normal, width, 0.040, stone)

static func _variation(color: Color, variant: int) -> Color:
    var shift: float = float(posmod(variant, 5) - 2) * 0.028
    return color.lightened(shift) if shift >= 0.0 else color.darkened(-shift)

static func _dimensions(normal: Vector3, width: float, height: float, depth: float) -> Vector3:
    return Vector3(width, height, depth) if absf(normal.z) > 0.5 else Vector3(depth, height, width)

static func _panel(surface: SurfaceTool, origin: Vector3, tangent: Vector3, normal: Vector3,
        width: float, height: float, color: Color) -> void:
    _quad(surface, origin, tangent * width * 0.5, Vector3.UP * height * 0.5, normal, color)

static func _box(surface: SurfaceTool, center: Vector3, size: Vector3, color: Color) -> void:
    for normal in FACES:
        var dim: Vector3 = _dimensions(normal, size.x, size.y, size.z)
        _panel(surface, center + normal * dim.z * 0.5, Vector3.UP.cross(normal), normal, dim.x, dim.y, color)
    _quad(surface, center + Vector3.UP * size.y * 0.5, Vector3.RIGHT * size.x * 0.5,
        Vector3.FORWARD * size.z * 0.5, Vector3.UP, color.lightened(0.09))
    _quad(surface, center - Vector3.UP * size.y * 0.5, Vector3.RIGHT * size.x * 0.5,
        Vector3.BACK * size.z * 0.5, Vector3.DOWN, color.darkened(0.12))

static func _quad(surface: SurfaceTool, center: Vector3, right: Vector3, up: Vector3,
        normal: Vector3, color: Color) -> void:
    var a: Vector3 = center - right - up
    var b: Vector3 = center + right - up
    var c: Vector3 = center + right + up
    var d: Vector3 = center - right + up
    # Godot's front face winding is clockwise.
    for vertex: Vector3 in [a, c, b, a, d, c]:
        surface.set_color(color)
        surface.set_normal(normal)
        surface.add_vertex(vertex)
