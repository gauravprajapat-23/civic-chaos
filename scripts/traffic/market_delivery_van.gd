@tool
extends Node3D
## Standalone visual prototype. Origin is on the road and the front faces -Z.
## Wheels have local X axles and stable sockets for optional later animation.

const AXLE_HEIGHT := 0.305
const TRACK_HALF_WIDTH := 0.718
const FRONT_AXLE_Z := -1.14
const REAR_AXLE_Z := 1.16

var _wheel_roll := 0.0

static var _body_mesh: ArrayMesh
static var _left_wheel: ArrayMesh
static var _right_wheel: ArrayMesh


class MeshBatch:
	var surfaces: Dictionary[String, SurfaceTool] = {}

	func face(material: String, vertices: PackedVector3Array, triangles: PackedInt32Array, outward: Vector3) -> void:
		if not surfaces.has(material):
			var surface := SurfaceTool.new()
			surface.begin(Mesh.PRIMITIVE_TRIANGLES)
			surfaces[material] = surface
		var target := surfaces[material]
		for offset in range(0, triangles.size(), 3):
			var a := vertices[triangles[offset]]
			var b := vertices[triangles[offset + 1]]
			var c := vertices[triangles[offset + 2]]
			var normal := (c - a).cross(b - a).normalized()
			if normal.dot(outward) < 0.0:
				var previous := b
				b = c
				c = previous
				normal = -normal
			target.set_normal(normal)
			target.add_vertex(a)
			target.set_normal(normal)
			target.add_vertex(b)
			target.set_normal(normal)
			target.add_vertex(c)

	func quad(material: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, outward: Vector3) -> void:
		face(material, PackedVector3Array([a, b, c, d]), PackedInt32Array([0, 1, 2, 0, 2, 3]), outward)

	func box(material: String, center: Vector3, half: Vector3) -> void:
		for direction in [Vector3.RIGHT, Vector3.UP, Vector3.BACK]:
			var axis: Vector3 = direction
			var right := Vector3.UP if axis == Vector3.RIGHT else Vector3.RIGHT
			var up := axis.cross(right)
			var u := right * half.dot(right.abs())
			var v := up * half.dot(up.abs())
			for side in [-1.0, 1.0]:
				var normal: Vector3 = axis * side
				var point := center + normal * half.dot(axis)
				quad(material, point - u - v, point + u - v, point + u + v, point - u + v, normal)

	func mesh(materials: Dictionary[String, StandardMaterial3D]) -> ArrayMesh:
		var result := ArrayMesh.new()
		for material in surfaces:
			var target := surfaces[material]
			target.set_material(materials[material])
			target.index()
			target.commit(result)
			result.surface_set_name(result.get_surface_count() - 1, material)
		return result


func _ready() -> void:
	if get_node_or_null("Body") != null:
		return
	if _body_mesh == null:
		var palette := _build_palette()
		_body_mesh = _build_body(palette)
		_left_wheel = _build_wheel(palette, -1.0)
		_right_wheel = _build_wheel(palette, 1.0)
	_add_mesh(self, "Body", _body_mesh)
	for side in [-1.0, 1.0]:
		var is_left: bool = side < 0.0
		var prefix := "Wheel_L_" if is_left else "Wheel_R_"
		var wheel := _left_wheel if is_left else _right_wheel
		_add_wheel(prefix + "Front", Vector3(TRACK_HALF_WIDTH * side, AXLE_HEIGHT, FRONT_AXLE_Z), wheel)
		_add_wheel(prefix + "Rear", Vector3(TRACK_HALF_WIDTH * side, AXLE_HEIGHT, REAR_AXLE_Z), wheel)
		_add_parcel_wordmark(side)


func _add_mesh(parent: Node3D, node_name: String, mesh: ArrayMesh) -> void:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	parent.add_child(instance)


func _add_wheel(node_name: String, position_on_van: Vector3, mesh: ArrayMesh) -> void:
	var socket := Node3D.new()
	socket.name = node_name
	socket.position = position_on_van
	add_child(socket)
	_add_mesh(socket, "TireAndRim", mesh)


func _add_parcel_wordmark(side: float) -> void:
	var wordmark := Label3D.new()
	wordmark.name = "ParcelWordmarkLeft" if side < 0.0 else "ParcelWordmarkRight"
	wordmark.text = "CHOWK PARCEL"
	wordmark.font_size = 44
	wordmark.pixel_size = 0.00122
	wordmark.outline_size = 0
	wordmark.shaded = true
	wordmark.modulate = Color("#28514e")
	wordmark.position = Vector3(0.832 * side, 1.368, 0.88)
	wordmark.rotation.y = PI * 0.5 * side
	add_child(wordmark)


static func _build_palette() -> Dictionary[String, StandardMaterial3D]:
	return {
		"cream": _paint("Warm Ivory", "#e4d5ae", 0.39),
		"teal": _paint("Market Teal", "#397e75", 0.4),
		"edge": _paint("Forest Door Joints", "#47635d", 0.67),
		"trim": _paint("Graphite Moldings", "#2d3839", 0.65),
		"glass": _paint("Smoked Ocean Glass", "#344d58", 0.21, 0.16),
		"reflection": _paint("Glazing Reflection", "#53747c", 0.25, 0.12),
		"rubber": _paint("Tread Rubber", "#262a2c", 0.97),
		"metal": _paint("Brushed Alloy", "#899494", 0.4, 0.65),
		"headlamp": _paint("Opal Headlamp Lens", "#fcf0c8", 0.28, 0.08),
		"signal": _paint("Amber Indicator Lens", "#dea045", 0.33),
		"tail": _paint("Oxide Red Tail Lamp", "#ae4638", 0.31),
	}


static func _paint(title: String, hex_color: String, roughness: float, metallic: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.resource_name = title
	material.albedo_color = Color(hex_color)
	material.roughness = roughness
	material.metallic = metallic
	return material


static func _width_at(y: float, z: float) -> float:
	return 0.845 - maxf(y - 1.27, 0.0) * 0.107 - maxf(-z - 1.65, 0.0) * 0.31 - maxf(z - 1.70, 0.0) * 0.22


static func _side(yz: Vector2, side: float, offset: float = 0.0) -> Vector3:
	return Vector3((_width_at(yz.x, yz.y) + offset) * side, yz.x, yz.y)


static func _side_face(batch: MeshBatch, material: String, outline: PackedVector2Array, side: float, inset: float) -> void:
	var vertices := PackedVector3Array()
	for point in outline:
		vertices.append(_side(point, side, inset))
	batch.face(material, vertices, Geometry2D.triangulate_polygon(outline), Vector3.RIGHT * side)


static func _wheel_arc(axle_z: float, radius_z: float, arch_height: float) -> PackedVector2Array:
	var arc := PackedVector2Array()
	for index in range(9):
		var angle := PI * float(index) / 8.0
		arc.append(Vector2(0.365 + arch_height * sin(angle), axle_z + radius_z * cos(angle)))
	return arc


static func _shell_outline() -> PackedVector2Array:
	var outline := PackedVector2Array([
		Vector2(0.445, -1.91), Vector2(0.85, -1.92), Vector2(1.025, -1.735), Vector2(1.19, -1.46),
		Vector2(1.89, -0.87), Vector2(1.965, -0.72), Vector2(1.965, 1.69), Vector2(1.85, 1.88),
		Vector2(0.48, 1.94), Vector2(0.365, 1.73),
	])
	outline.append_array(_wheel_arc(REAR_AXLE_Z, 0.345, 0.322))
	outline.append_array(_wheel_arc(FRONT_AXLE_Z, 0.345, 0.322))
	outline.append(Vector2(0.365, -1.70))
	return outline


static func _build_body(palette: Dictionary[String, StandardMaterial3D]) -> ArrayMesh:
	var batch := MeshBatch.new()
	var outline := _shell_outline()
	for side in [-1.0, 1.0]:
		_side_face(batch, "cream", outline, side, 0.0)
		_side_details(batch, side)
	var center := Vector2(1.16, 0.0)
	for index in range(outline.size()):
		var start := outline[index]
		var end := outline[(index + 1) % outline.size()]
		var away := Vector2(end.y - start.y, start.x - end.x)
		if away.dot((start + end) * 0.5 - center) < 0.0 and minf(start.x, end.x) > 0.72:
			away = -away
		batch.quad("cream" if minf(start.x, end.x) > 0.72 else "trim",
			_side(start, -1.0), _side(end, -1.0), _side(end, 1.0), _side(start, 1.0),
			Vector3(0.0, away.x, away.y))
	batch.box("trim", Vector3(0, 0.39, 0), Vector3(0.575, 0.055, 1.74))
	_fascia(batch)
	_rear_doors(batch)
	return batch.mesh(palette)


static func _side_details(batch: MeshBatch, side: float) -> void:
	_side_face(batch, "teal", PackedVector2Array([
		Vector2(0.755, -1.882), Vector2(0.907, -1.857), Vector2(0.904, 1.914),
		Vector2(0.626, 1.933), Vector2(0.619, 1.645), Vector2(0.746, 1.53),
		Vector2(0.75, -1.50), Vector2(0.62, -1.63), Vector2(0.63, -1.86),
	]), side, 0.004)
	for axle in [FRONT_AXLE_Z, REAR_AXLE_Z]:
		var base := _wheel_arc(axle, 0.345, 0.322)
		var trim := _wheel_arc(axle, 0.391, 0.356)
		for index in range(base.size() - 1):
			batch.quad("trim", _side(base[index], side, 0.014), _side(base[index + 1], side, 0.014),
				_side(trim[index + 1], side, 0.011), _side(trim[index], side, 0.011), Vector3.RIGHT * side)
	_side_face(batch, "trim", PackedVector2Array([
		Vector2(1.19, -1.435), Vector2(1.827, -0.871), Vector2(1.82, -0.411),
		Vector2(1.255, -0.414), Vector2(1.177, -0.512),
	]), side, 0.01)
	_side_face(batch, "glass", PackedVector2Array([
		Vector2(1.231, -1.333), Vector2(1.791, -0.847), Vector2(1.78, -0.455),
		Vector2(1.274, -0.454), Vector2(1.219, -0.522),
	]), side, 0.018)
	_side_face(batch, "reflection", PackedVector2Array([
		Vector2(1.243, -1.224), Vector2(1.433, -1.147), Vector2(1.765, -0.522),
		Vector2(1.783, -0.695),
	]), side, 0.023)
	_side_face(batch, "edge", PackedVector2Array([
		Vector2(0.907, -0.342), Vector2(1.859, -0.351), Vector2(1.86, -0.329),
		Vector2(0.905, -0.315),
	]), side, 0.012)
	_side_face(batch, "edge", PackedVector2Array([
		Vector2(0.937, 1.565), Vector2(1.858, 1.566), Vector2(1.862, 1.585),
		Vector2(0.933, 1.581),
	]), side, 0.012)
	for z in [-0.462, 0.31]:
		var x := _width_at(1.135, z) * side
		batch.box("trim", Vector3(x, 1.143, z), Vector3(0.029, 0.019, 0.090))
		batch.box("metal", Vector3(x + side * 0.031, 1.143, z - 0.015), Vector3(0.008, 0.009, 0.055))
	batch.box("trim", Vector3(0.879 * side, 1.213, -1.244), Vector3(0.055, 0.024, 0.039))
	batch.box("trim", Vector3(0.956 * side, 1.25, -1.274), Vector3(0.041, 0.049, 0.095))
	batch.box("reflection", Vector3(0.956 * side, 1.25, -1.173), Vector3(0.033, 0.036, 0.007))
	_side_face(batch, "teal", PackedVector2Array([
		Vector2(1.326, 0.06), Vector2(1.452, 0.06), Vector2(1.484, 0.185),
		Vector2(1.451, 0.31), Vector2(1.327, 0.31), Vector2(1.289, 0.185),
	]), side, 0.012)
	_side_face(batch, "headlamp", PackedVector2Array([
		Vector2(1.387, 0.08), Vector2(1.399, 0.08), Vector2(1.399, 0.29), Vector2(1.387, 0.29),
	]), side, 0.018)
	_side_face(batch, "headlamp", PackedVector2Array([
		Vector2(1.301, 0.178), Vector2(1.470, 0.178), Vector2(1.470, 0.193), Vector2(1.301, 0.193),
	]), side, 0.019)


static func _windshield_point(x: float, y: float, offset: float) -> Vector3:
	return Vector3(x, y, -1.46 + (y - 1.19) * (0.59 / 0.70) - offset)


static func _windshield(batch: MeshBatch, material: String, points: Array[Vector2], depth: float) -> void:
	batch.quad(material, _windshield_point(points[0].x, points[0].y, depth),
		_windshield_point(points[1].x, points[1].y, depth),
		_windshield_point(points[2].x, points[2].y, depth),
		_windshield_point(points[3].x, points[3].y, depth), Vector3.FORWARD)


static func _fascia(batch: MeshBatch) -> void:
	_windshield(batch, "trim", [Vector2(-0.762, 1.213), Vector2(0.762, 1.213),
		Vector2(0.684, 1.85), Vector2(-0.684, 1.85)], 0.019)
	_windshield(batch, "glass", [Vector2(-0.719, 1.25), Vector2(0.719, 1.25),
		Vector2(0.650, 1.819), Vector2(-0.650, 1.819)], 0.023)
	_windshield(batch, "reflection", [Vector2(-0.617, 1.25), Vector2(-0.401, 1.25),
		Vector2(0.239, 1.818), Vector2(0.055, 1.818)], 0.029)
	_windshield(batch, "trim", [Vector2(-0.60, 1.279), Vector2(-0.14, 1.321),
		Vector2(-0.139, 1.333), Vector2(-0.60, 1.291)], 0.039)
	_windshield(batch, "trim", [Vector2(0.02, 1.279), Vector2(0.49, 1.318),
		Vector2(0.49, 1.33), Vector2(0.02, 1.292)], 0.039)
	batch.box("trim", Vector3(0, 0.507, -1.928), Vector3(0.730, 0.066, 0.062))
	batch.box("teal", Vector3(0, 0.482, -1.992), Vector3(0.715, 0.027, 0.009))
	batch.box("trim", Vector3(0, 0.72, -1.925), Vector3(0.374, 0.093, 0.018))
	for y in [0.671, 0.718, 0.765]:
		batch.box("metal", Vector3(0, y, -1.949), Vector3(0.335, 0.008, 0.005))
	for side in [-1.0, 1.0]:
		batch.box("trim", Vector3(0.552 * side, 0.736, -1.925), Vector3(0.137, 0.085, 0.019))
		batch.box("headlamp", Vector3(0.521 * side, 0.744, -1.950), Vector3(0.091, 0.047, 0.009))
		batch.box("signal", Vector3(0.647 * side, 0.744, -1.950), Vector3(0.026, 0.047, 0.009))
	batch.box("headlamp", Vector3(0.010, 0.541, -1.994), Vector3(0.133, 0.034, 0.008))


static func _rear_point(x: float, y: float, offset: float) -> Vector3:
	return Vector3(x, y, 1.94 - (y - 0.48) * (0.06 / 1.37) + offset)


static func _rear_panel(batch: MeshBatch, material: String, x0: float, x1: float, y0: float, y1: float, gap: float) -> void:
	batch.quad(material, _rear_point(x0, y0, gap), _rear_point(x1, y0, gap),
		_rear_point(x1, y1, gap), _rear_point(x0, y1, gap), Vector3.BACK)


static func _rear_doors(batch: MeshBatch) -> void:
	_rear_panel(batch, "edge", -0.675, 0.675, 0.64, 1.765, 0.013)
	_rear_panel(batch, "cream", -0.661, -0.010, 0.655, 1.75, 0.019)
	_rear_panel(batch, "cream", 0.010, 0.661, 0.655, 1.75, 0.019)
	for side in [-1.0, 1.0]:
		var x: float = 0.70 * side
		_rear_panel(batch, "trim", x - 0.037, x + 0.037, 0.615, 1.04, 0.015)
		_rear_panel(batch, "tail", x - 0.025, x + 0.025, 0.765, 1.023, 0.023)
		_rear_panel(batch, "signal", x - 0.025, x + 0.025, 0.662, 0.750, 0.023)
		for y in [0.845, 1.505]:
			batch.box("metal", _rear_point(0.649 * side, y, 0.021), Vector3(0.038, 0.023, 0.015))
	for x in [-0.075, 0.075]:
		batch.box("trim", _rear_point(x, 1.056, 0.034), Vector3(0.023, 0.080, 0.012))
	batch.box("trim", Vector3(0, 0.505, 1.95), Vector3(0.722, 0.057, 0.049))
	batch.box("metal", Vector3(0, 0.512, 2.003), Vector3(0.255, 0.022, 0.007))
	batch.box("headlamp", _rear_point(0.24, 0.751, 0.026), Vector3(0.125, 0.028, 0.010))


static func _wheel_ring(x: float, radius: float) -> PackedVector3Array:
	var vertices := PackedVector3Array()
	for index in range(16):
		var angle := TAU * float(index) / 16.0
		vertices.append(Vector3(x, radius * cos(angle), radius * sin(angle)))
	return vertices


static func _connect_rings(batch: MeshBatch, material: String, inner: PackedVector3Array, outer: PackedVector3Array,
		normal: Vector3, radial: bool = false) -> void:
	for index in range(inner.size()):
		var next := (index + 1) % inner.size()
		var outward := normal
		if radial:
			# Relative hub centre is the origin in a wheel mesh.
			outward += Vector3(0.0, outer[index].y + outer[next].y, outer[index].z + outer[next].z)
		batch.quad(material, inner[index], inner[next], outer[next], outer[index], outward)


static func _build_wheel(palette: Dictionary[String, StandardMaterial3D], side: float) -> ArrayMesh:
	var batch := MeshBatch.new()
	var bead := _wheel_ring(0.101 * side, 0.261)
	var shoulder := _wheel_ring(0.074 * side, AXLE_HEIGHT)
	var inner_shoulder := _wheel_ring(-0.074 * side, AXLE_HEIGHT)
	var inner_bead := _wheel_ring(-0.101 * side, 0.261)
	var rim := _wheel_ring(0.106 * side, 0.177)
	var hub := _wheel_ring(0.117 * side, 0.067)
	var axis := Vector3.RIGHT * side
	_connect_rings(batch, "rubber", rim, bead, axis)
	_connect_rings(batch, "rubber", bead, shoulder, axis * 0.5, true)
	_connect_rings(batch, "rubber", shoulder, inner_shoulder, Vector3.ZERO, true)
	_connect_rings(batch, "rubber", inner_shoulder, inner_bead, -axis * 0.5, true)
	_connect_rings(batch, "rubber", inner_bead, _wheel_ring(-0.102 * side, 0.0), -axis)
	_connect_rings(batch, "metal", hub, rim, axis)
	_connect_rings(batch, "trim", hub, _wheel_ring(0.121 * side, 0.0), axis)
	for index in range(5):
		var angle := TAU * float(index) / 5.0
		batch.box("trim", Vector3(0.113 * side, 0.121 * cos(angle), 0.121 * sin(angle)),
			Vector3(0.003, 0.012, 0.012))
	return batch.mesh(palette)

## Apply steering around the chassis Y axis and roll around each local X axle.
func advance_wheels(travel_m: float, steer: float) -> void:
	_wheel_roll = fposmod(_wheel_roll - travel_m / AXLE_HEIGHT, TAU)
	for wheel: Node3D in [$Wheel_L_Front, $Wheel_R_Front, $Wheel_L_Rear, $Wheel_R_Rear]:
		var yaw := steer if wheel.position.z < 0.0 else 0.0
		wheel.basis = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, _wheel_roll)


func update_motion_visuals(actual_travel_m: float, yaw_delta_rad: float) -> void:
	advance_wheels(actual_travel_m, clampf(yaw_delta_rad * 3.0, -0.38, 0.38))
