@tool
extends Node3D
## Standalone visual. Y is up, -Z is forward, and the origin sits on the road.
## FrontSteer turns about Y and the named wheel meshes roll about local +X.

const BODY := Color("#3c7955")
const EDGE := Color("#254d38")
const STRIPE := Color("#d4be62")
const CANVAS := Color("#d5a44f")
const CANVAS_EDGE := Color("#a17439")
const FRAME := Color("#333b39")
const RUBBER := Color("#2c302f")
const TREAD := Color("#393f3d")
const STEEL := Color("#929a92")
const UPHOLSTERY := Color("#7b503c")
const SEAM := Color("#a27557")
const PLATE := Color("#ead082")
const SKIN := Color("#a76f4f")
const HAIR := Color("#30302f")
const SHIRT := Color("#42778a")
const COLLAR := Color("#b6cfcc")
const DENIM := Color("#394354")

static var _shell: ArrayMesh
static var _driver: ArrayMesh
static var _screen: ArrayMesh
static var _wheel: ArrayMesh


func _ready() -> void:
	if _shell == null:
		_shell = _build_shell()
		_driver = _build_driver()
		_screen = _build_screen()
		_wheel = _build_wheel()
	$VehicleShell.mesh = _shell
	$SeatedDriver.mesh = _driver
	$Windscreen.mesh = _screen
	$FrontSteer/Wheel.mesh = _wheel
	$RearLeftWheel.mesh = _wheel
	$RearRightWheel.mesh = _wheel


static func _build_shell() -> ArrayMesh:
	var surface := _begin()
	# Rounded lower shell, step apertures and narrower tipped front apron.
	_loft(surface, [
		Vector4(-1.30, 0.290, 0.41, 0.88),
		Vector4(-1.16, 0.374, 0.38, 0.99),
		Vector4(-0.88, 0.447, 0.39, 1.02),
		Vector4(-0.53, 0.493, 0.39, 0.89),
		Vector4(-0.43, 0.491, 0.41, 0.78),
	], BODY, 0.065)
	_box(surface, Vector3(0, 0.378, 0.39), Vector3(1.18, 0.15, 1.67), EDGE, 0.040)
	_box(surface, Vector3(0, 0.466, 0.22), Vector3(0.99, 0.055, 1.38), FRAME, 0.014)
	_loft(surface, [
		Vector4(0.47, 0.579, 0.35, 0.76),
		Vector4(0.64, 0.621, 0.34, 0.86),
		Vector4(1.01, 0.620, 0.36, 0.91),
		Vector4(1.25, 0.572, 0.37, 0.87),
		Vector4(1.32, 0.506, 0.39, 0.81),
	], BODY, 0.055)
	_box(surface, Vector3(0, 0.372, 1.328), Vector3(1.092, 0.10, 0.085), FRAME, 0.026)
	_box(surface, Vector3(0, 0.595, 1.326), Vector3(0.255, 0.118, 0.022), PLATE, 0.013)
	_box(surface, Vector3(0, 0.482, -1.31), Vector3(0.267, 0.103, 0.044), PLATE, 0.012)
	_box(surface, Vector3(0, 0.921, -1.184), Vector3(0.195, 0.029, 0.033), STRIPE, 0.008)
	_box(surface, Vector3(0, 0.96, -0.524), Vector3(0.794, 0.092, 0.165), FRAME, 0.020)
	_box(surface, Vector3(0, 0.83, -0.202), Vector3(0.676, 0.12, 0.324), UPHOLSTERY, 0.034)
	_box(surface, Vector3(0, 0.712, 0.855), Vector3(0.955, 0.154, 0.367), UPHOLSTERY, 0.037)
	_box(surface, Vector3(0, 0.922, 1.014), Vector3(0.934, 0.435, 0.126), UPHOLSTERY, 0.037)
	for index in range(-2, 3):
		var x := float(index) * 0.167
		_box(surface, Vector3(x, 0.794, 0.814), Vector3(0.009, 0.008, 0.261), SEAM, 0.003)
		_box(surface, Vector3(x, 0.941, 0.947), Vector3(0.009, 0.272, 0.008), SEAM, 0.003)
	_box(surface, Vector3(0, 0.746, 0.515), Vector3(0.906, 0.079, 0.076), STRIPE, 0.015)

	# Clear side door apertures between the front pillars and the rear bodywork.
	for side in [-1.0, 1.0]:
		var x: float = side * 0.565
		_box(surface, Vector3(x, 0.48, 0.045), Vector3(0.112, 0.073, 0.92), BODY, 0.022)
		for groove in range(4):
			_box(surface, Vector3(x, 0.52, -0.25 + groove * 0.124), Vector3(0.082, 0.005, 0.017), FRAME, 0.002)
		_box(surface, Vector3(side * 0.596, 0.674, 0.881), Vector3(0.014, 0.064, 0.57), STRIPE, 0.006)
		_tube(surface, Vector3(side * 0.449, 0.884, -0.649), Vector3(side * 0.507, 1.59, -0.606), 0.030, FRAME, 8)
		_tube(surface, Vector3(side * 0.565, 0.80, 1.116), Vector3(side * 0.548, 1.60, 0.971), 0.027, FRAME, 8)
		_tube(surface, Vector3(side * 0.486, 1.58, -0.432), Vector3(side * 0.561, 1.58, 0.785), 0.034, CANVAS_EDGE, 8)
		_tube(surface, Vector3(side * 0.439, 1.51, 0.654), Vector3(side * 0.455, 1.56, 0.377), 0.014, STEEL, 6)
		_tube(surface, Vector3(side * 0.438, 1.023, -0.57), Vector3(side * 0.567, 1.158, -0.624), 0.013, FRAME, 7)
		_box(surface, Vector3(side * 0.6, 1.167, -0.633), Vector3(0.117, 0.083, 0.049), FRAME, 0.022)
		_box(surface, Vector3(side * 0.6, 1.167, -0.608), Vector3(0.091, 0.061, 0.009), STEEL, 0.014)
		_arc_fender(surface, side * 0.505, side * 0.632, 0.245, 0.76, 0.282, 0.322, BODY)
		_box(surface, Vector3(side * 0.536, 0.238, 1.045), Vector3(0.159, 0.157, 0.045), FRAME, 0.014)
		_box(surface, Vector3(side * 0.421, 0.721, 1.30), Vector3(0.127, 0.164, 0.056), FRAME, 0.019)
		_box(surface, Vector3(side * 0.421, 0.74, 1.329), Vector3(0.093, 0.068, 0.017), Color("#be4a42"), 0.012)
		_box(surface, Vector3(side * 0.421, 0.681, 1.331), Vector3(0.089, 0.036, 0.015), Color("#e2a343"), 0.009)
		_box(surface, Vector3(side * 0.213, 0.656, -1.295), Vector3(0.092, 0.065, 0.041), Color("#e3a846"), 0.014)
		_box(surface, Vector3(side * 0.159, 0.327, -0.61), Vector3(0.081, 0.035, 0.212), FRAME, 0.012)

	_box(surface, Vector3(0, 1.577, -0.611), Vector3(1.024, 0.061, 0.058), FRAME, 0.014)
	_box(surface, Vector3(0, 1.037, -0.652), Vector3(0.933, 0.044, 0.045), FRAME, 0.013)
	_box(surface, Vector3(0, 1.024, 1.136), Vector3(1.081, 0.309, 0.091), CANVAS_EDGE, 0.031)
	_box(surface, Vector3(0, 1.503, 1.051), Vector3(1.122, 0.182, 0.062), CANVAS_EDGE, 0.033)
	_tube(surface, Vector3(-0.526, 1.23, 1.121), Vector3(0.526, 1.23, 1.121), 0.016, FRAME, 8)
	_canopy(surface)
	_arc_fender(surface, -0.122, 0.122, 0.245, -1.07, 0.276, 0.305, BODY)
	_tube(surface, Vector3(-0.099, 0.245, -1.07), Vector3(-0.074, 0.69, -0.99), 0.022, STEEL, 7)
	_tube(surface, Vector3(0.099, 0.245, -1.07), Vector3(0.074, 0.69, -0.99), 0.022, STEEL, 7)
	_tube(surface, Vector3(0, 0.758, -1.286), Vector3(0, 0.758, -1.342), 0.132, FRAME, 12)
	_tube(surface, Vector3(0, 0.758, -1.343), Vector3(0, 0.758, -1.361), 0.111, STEEL, 12)
	_tube(surface, Vector3(0, 0.758, -1.362), Vector3(0, 0.758, -1.378), 0.094, Color("#fbdf9c"), 12)
	_tube(surface, Vector3(-0.31, 1.05, -0.464), Vector3(0.31, 1.05, -0.464), 0.021, FRAME, 9)
	_tube(surface, Vector3(0, 0.92, -0.594), Vector3(0, 1.04, -0.464), 0.024, STEEL, 9)
	return _finish(surface)


static func _canopy(surface: SurfaceTool) -> void:
	# Crowned fabric follows the rails and rounds down toward the front visor.
	var rings: Array[Vector4] = [
		Vector4(-0.746, 0.452, 1.56, 1.66),
		Vector4(-0.617, 0.516, 1.60, 1.72),
		Vector4(-0.324, 0.582, 1.63, 1.76),
		Vector4(0.660, 0.596, 1.63, 1.76),
		Vector4(0.989, 0.588, 1.61, 1.74),
		Vector4(1.150, 0.548, 1.58, 1.68),
		Vector4(1.188, 0.512, 1.56, 1.62),
	]
	var previous := PackedVector3Array()
	for ring in rings:
		var points := PackedVector3Array()
		for column in range(9):
			var across := (float(column) - 4.0) / 4.0
			var crown := pow(1.0 - across * across, 0.6)
			points.append(Vector3(across * ring.y, lerpf(ring.z, ring.w, crown), ring.x))
		if not previous.is_empty():
			for column in range(8):
				var a := previous[column]
				var b := previous[column + 1]
				var c := points[column + 1]
				var d := points[column]
				var paint := CANVAS_EDGE if column == 0 or column == 7 else CANVAS
				_quad(surface, a, b, c, d, paint, Vector3.UP)
				_quad(surface, a - Vector3.UP * 0.013, b - Vector3.UP * 0.013,
					c - Vector3.UP * 0.013, d - Vector3.UP * 0.013, CANVAS_EDGE, Vector3.DOWN)
			for edge in [0, 8]:
				var a := previous[edge]
				var b := points[edge]
				_quad(surface, a, b, b - Vector3.UP * 0.051, a - Vector3.UP * 0.051,
					CANVAS_EDGE, Vector3(signf(a.x), 0, 0))
		previous = points


static func _build_driver() -> ArrayMesh:
	var surface := _begin()
	_capsule_shape(surface, Vector3(0, 0.883, -0.202), Vector3(0.216, 0.102, 0.142), DENIM)
	_tube(surface, Vector3(-0.11, 0.879, -0.264), Vector3(-0.14, 0.721, -0.431), 0.072, DENIM, 8)
	_tube(surface, Vector3(0.11, 0.879, -0.264), Vector3(0.14, 0.721, -0.431), 0.072, DENIM, 8)
	_tube(surface, Vector3(-0.14, 0.721, -0.431), Vector3(-0.14, 0.515, -0.459), 0.065, DENIM, 8)
	_tube(surface, Vector3(0.14, 0.721, -0.431), Vector3(0.14, 0.515, -0.459), 0.065, DENIM, 8)
	_box(surface, Vector3(-0.147, 0.51, -0.51), Vector3(0.127, 0.073, 0.167), FRAME, 0.028)
	_box(surface, Vector3(0.147, 0.51, -0.51), Vector3(0.127, 0.073, 0.167), FRAME, 0.028)
	_capsule_shape(surface, Vector3(0, 1.095, -0.193), Vector3(0.202, 0.233, 0.131), SHIRT)
	_tube(surface, Vector3(0, 1.269, -0.198), Vector3(0, 1.349, -0.198), 0.081, COLLAR, 9)
	_capsule_shape(surface, Vector3(0, 1.409, -0.215), Vector3(0.115, 0.146, 0.103), SKIN)
	_capsule_shape(surface, Vector3(0, 1.497, -0.184), Vector3(0.114, 0.066, 0.097), HAIR)
	_capsule_shape(surface, Vector3(0, 1.416, -0.317), Vector3(0.026, 0.032, 0.035), SKIN)
	for side in [-1.0, 1.0]:
		_capsule_shape(surface, Vector3(side * 0.109, 1.40, -0.209), Vector3(0.022, 0.036, 0.028), SKIN)
		_capsule_shape(surface, Vector3(side * 0.042, 1.447, -0.303), Vector3(0.016, 0.008, 0.009), HAIR)
		var shoulder := Vector3(side * 0.174, 1.207, -0.19)
		var elbow := Vector3(side * 0.207, 1.068, -0.311)
		var hand := Vector3(side * 0.255, 1.058, -0.461)
		_tube(surface, shoulder, elbow, 0.059, SHIRT, 8)
		_capsule_shape(surface, elbow, Vector3(0.042, 0.044, 0.039), SKIN)
		_tube(surface, elbow, hand, 0.038, SKIN, 8)
		_capsule_shape(surface, hand, Vector3(0.048, 0.034, 0.040), SKIN)
	return _finish(surface)


static func _build_wheel() -> ArrayMesh:
	var surface := _begin()
	_turn(surface, Vector3.ZERO, Vector3.RIGHT, [
		Vector2(-0.084, 0.116), Vector2(-0.082, 0.206), Vector2(-0.063, 0.237),
		Vector2(-0.041, 0.245), Vector2(0.041, 0.245), Vector2(0.063, 0.237),
		Vector2(0.082, 0.206), Vector2(0.084, 0.116),
	], RUBBER, 16, false)
	_tube(surface, Vector3(-0.083, 0, 0), Vector3(0.083, 0, 0), 0.119, FRAME, 16)
	for side in [-1.0, 1.0]:
		_tube(surface, Vector3(side * 0.082, 0, 0), Vector3(side * 0.091, 0, 0), 0.101, STEEL, 12)
		_tube(surface, Vector3(side * 0.090, 0, 0), Vector3(side * 0.100, 0, 0), 0.062, FRAME, 12)
		_tube(surface, Vector3(side * 0.099, 0, 0), Vector3(side * 0.111, 0, 0), 0.036, STEEL, 10)
		for bolt in range(5):
			var angle := TAU * float(bolt) / 5.0
			var at := Vector3(side * 0.09, sin(angle) * 0.082, cos(angle) * 0.082)
			_tube(surface, at, at + Vector3.RIGHT * (side * 0.01), 0.011, FRAME, 6)
	for groove in range(16):
		var angle := TAU * (float(groove) + 0.43) / 16.0
		var left := Vector3(-0.051, sin(angle) * 0.244, cos(angle) * 0.244)
		var right := Vector3(0.051, sin(angle + 0.10) * 0.244, cos(angle + 0.10) * 0.244)
		var direction := Vector3(0, cos(angle), -sin(angle)) * 0.012
		_quad(surface, left, right, right + direction, left + direction, TREAD, left + right)
	return _finish(surface)


static func _build_screen() -> ArrayMesh:
	var surface := _begin()
	var low_left := Vector3(-0.446, 1.055, -0.664)
	var low_right := Vector3(0.446, 1.055, -0.664)
	var high_right := Vector3(0.474, 1.551, -0.624)
	var high_left := Vector3(-0.474, 1.551, -0.624)
	_quad(surface, low_left, low_right, high_right, high_left, Color(0.55, 0.72, 0.73, 0.25), Vector3.FORWARD)
	return _finish(surface, true)


static func _begin() -> SurfaceTool:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	return surface


static func _finish(surface: SurfaceTool, transparent := false) -> ArrayMesh:
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 0.87
	if transparent:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
	surface.set_material(material)
	surface.index()
	return surface.commit()


static func _quad(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color, outward: Vector3) -> void:
	_triangle(surface, a, b, c, color, outward)
	_triangle(surface, a, c, d, color, outward)


static func _triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, color: Color, outward: Vector3) -> void:
	var face := (b - a).cross(c - a).normalized()
	var reverse := face.dot(outward) > 0.0
	var normal := face if reverse else -face
	for point in [a, c, b] if reverse else [a, b, c]:
		surface.set_normal(normal)
		surface.set_color(color)
		surface.add_vertex(point)


static func _box(surface: SurfaceTool, center: Vector3, size: Vector3, color: Color, cut: float) -> void:
	var half := size * 0.5
	_loft(surface, [
		Vector4(center.z - half.z, half.x, center.y - half.y, center.y + half.y),
		Vector4(center.z + half.z, half.x, center.y - half.y, center.y + half.y),
	], color, cut, center.x)


static func _loft(surface: SurfaceTool, rings: Array[Vector4], color: Color, cut: float, offset_x := 0.0) -> void:
	var previous := PackedVector3Array()
	for ring in rings:
		var z := ring.x
		var width := ring.y
		var bottom := ring.z
		var top := ring.w
		var bevel := minf(cut, (top - bottom) * 0.34)
		var points := PackedVector3Array([
			Vector3(offset_x - width + bevel, bottom, z), Vector3(offset_x + width - bevel, bottom, z),
			Vector3(offset_x + width, bottom + bevel, z), Vector3(offset_x + width, top - bevel, z),
			Vector3(offset_x + width - bevel, top, z), Vector3(offset_x - width + bevel, top, z),
			Vector3(offset_x - width, top - bevel, z), Vector3(offset_x - width, bottom + bevel, z),
		])
		if previous.is_empty():
			_cap(surface, points, color, Vector3.FORWARD)
		else:
			var mid_y := (bottom + top) * 0.5
			for i in range(8):
				var j := (i + 1) % 8
				var mid := (points[i] + points[j]) * 0.5
				_quad(surface, previous[i], previous[j], points[j], points[i], color, Vector3(mid.x - offset_x, mid.y - mid_y, 0))
		previous = points
	_cap(surface, previous, color, Vector3.BACK)


static func _cap(surface: SurfaceTool, ring: PackedVector3Array, color: Color, normal: Vector3) -> void:
	for i in range(1, ring.size() - 1):
		_triangle(surface, ring[0], ring[i], ring[i + 1], color, normal)


static func _arc_fender(surface: SurfaceTool, left: float, right: float, y: float, z: float, inner: float, outer: float, color: Color) -> void:
	var x_min := minf(left, right)
	var x_max := maxf(left, right)
	for segment in range(10):
		var angle := lerpf(0.14, PI - 0.14, float(segment) / 10.0)
		var next := lerpf(0.14, PI - 0.14, float(segment + 1) / 10.0)
		var r_a := Vector3(0, sin(angle), cos(angle))
		var r_b := Vector3(0, sin(next), cos(next))
		var low := Vector3(x_min, y, z)
		var high := Vector3(x_max, y, z)
		for side in [low, high]:
			var outward := Vector3.LEFT if side == low else Vector3.RIGHT
			_quad(surface, side + r_a * inner, side + r_b * inner, side + r_b * outer,
				side + r_a * outer, color, outward)
		_quad(surface, low + r_a * outer, high + r_a * outer, high + r_b * outer,
			low + r_b * outer, color, r_a + r_b)


static func _tube(surface: SurfaceTool, from: Vector3, to: Vector3, radius: float, color: Color, sides: int) -> void:
	var axis := (to - from).normalized()
	_turn(surface, from, axis, [Vector2(0, radius), Vector2(from.distance_to(to), radius)], color, sides, true)


static func _turn(surface: SurfaceTool, origin: Vector3, axis: Vector3, profile: Array[Vector2], color: Color, sides: int, close: bool) -> void:
	var tangent := axis.cross(Vector3.UP).normalized() if absf(axis.y) < 0.95 else axis.cross(Vector3.RIGHT).normalized()
	var bitangent := axis.cross(tangent).normalized()
	var previous := PackedVector3Array()
	for section in profile:
		var points := PackedVector3Array()
		var center := origin + axis * section.x
		for i in range(sides):
			var angle := TAU * float(i) / float(sides)
			points.append(center + (tangent * cos(angle) + bitangent * sin(angle)) * section.y)
		if previous.is_empty():
			if close:
				_cap(surface, points, color, -axis)
		else:
			for i in range(sides):
				var j := (i + 1) % sides
				_quad(surface, previous[i], previous[j], points[j], points[i], color, (points[i] + points[j]) * 0.5 - center)
		previous = points
	if close:
		_cap(surface, previous, color, axis)


static func _capsule_shape(surface: SurfaceTool, center: Vector3, radius: Vector3, color: Color) -> void:
	# Ellipsoid with flattened end rings. Shared low resolution keeps facial features cheap.
	var previous := PackedVector3Array()
	for ring in range(4):
		var angle := lerpf(-1.21, 1.21, float(ring) / 3.0)
		var points := PackedVector3Array()
		for i in range(10):
			var spin := TAU * float(i) * 0.1
			points.append(center + radius * Vector3(cos(spin) * cos(angle), sin(angle), sin(spin) * cos(angle)))
		if previous.is_empty():
			_cap(surface, points, color, Vector3.DOWN)
		else:
			for i in range(10):
				var j := (i + 1) % 10
				var outward := (previous[i] + points[j]) * 0.5 - center
				_quad(surface, previous[i], previous[j], points[j], points[i], color, outward)
		previous = points
	_cap(surface, previous, color, Vector3.UP)

## Signed travel in metres since the last update; steer in radians.
func advance_wheels(travel_m: float, steer: float) -> void:
	$FrontSteer.rotation.y = steer
	for wheel: Node3D in [$FrontSteer/Wheel, $RearLeftWheel, $RearRightWheel]:
		wheel.rotate_object_local(Vector3.RIGHT, -travel_m / 0.245)


func update_motion_visuals(actual_travel_m: float, yaw_delta_rad: float) -> void:
	advance_wheels(actual_travel_m, clampf(yaw_delta_rad * 3.0, -0.38, 0.38))
