class_name CivicOuterTrafficLights
extends Node3D
## AUD2-MAP-04: visual signal heads driven ONLY by the restored logical tick.
## A presentation node: no physics bodies, persisted data, or traffic authority.
const Network = preload("res://scripts/world/city_network_definition.gd")
const Policy = preload("res://scripts/traffic/outer_intersection_priority.gd")
const LocalRules = preload("res://scripts/traffic/junction_priority_rules.gd")

var _lamps: Array[Dictionary] = []
var displayed_tick: int = -1
var _red_material: StandardMaterial3D
var _amber_material: StandardMaterial3D
var _green_material: StandardMaterial3D
var _dim_material: StandardMaterial3D

func _ready() -> void:
    _red_material = _material(Color(0.95, 0.10, 0.07))
    _amber_material = _material(Color(1.0, 0.62, 0.08))
    _green_material = _material(Color(0.07, 0.92, 0.25))
    _dim_material = _material(Color(0.16, 0.17, 0.18))
    _build()
    sync_tick(0)

static func _material(color: Color) -> StandardMaterial3D:
    var result := StandardMaterial3D.new()
    result.albedo_color = color
    result.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    return result

func _build() -> void:
    for node in Network.nodes():
        var location: Vector3 = node["position"]
        if not LocalRules.is_outer_signal(location) and not LocalRules.is_priority(location):
            continue
        for outward in LocalRules.outward_vectors(location):
            var vector: Vector3 = (outward as Vector3).normalized()
            if LocalRules.is_outer_signal(location):
                _add_head(location, vector)
            elif LocalRules.direction_yields(vector, location):
                _add_yield_sign(location, vector)

func _approach_root(label: String, junction: Vector3, out: Vector3, distance: float) -> Node3D:
    var head := Node3D.new()
    head.name = "%s_%d" % [label, get_child_count()]
    var left := Vector3(-out.z, 0.0, out.x)
    # A perimeter sidewalk may be narrower than the one inside the block.
    # Put the pole at the inner shoulder rather than beyond the district wall.
    if absf((junction + out * distance + left * 4.4).x) > 124.0 or (
            absf((junction + out * distance + left * 4.4).z) > 124.0):
        left = -left
    head.position = junction + out * distance + left * 4.4
    # Bulbs and sign face use local -Z, facing the oncoming driver.
    head.rotation.y = atan2(-out.x, -out.z)
    head.set_meta("junction", junction)
    head.set_meta("approach", LocalRules.approach_from_outward(out))
    add_child(head)
    return head

func _add_yield_sign(junction: Vector3, out: Vector3) -> void:
    var sign: Node3D = _approach_root("GiveWay", junction, out, 7.5)
    var post := MeshInstance3D.new()
    post.name = "Post"
    var cylinder := CylinderMesh.new()
    cylinder.top_radius = 0.055
    cylinder.bottom_radius = 0.055
    cylinder.height = 2.15
    post.mesh = cylinder
    post.position.y = 1.075
    post.material_override = _dim_material
    sign.add_child(post)
    var front_material: StandardMaterial3D = _material(Color(0.97, 0.94, 0.87))
    front_material.cull_mode = BaseMaterial3D.CULL_DISABLED
    var border_material: StandardMaterial3D = _material(Color(0.78, 0.08, 0.06))
    border_material.cull_mode = BaseMaterial3D.CULL_DISABLED
    _add_triangle(sign, "Border", 0.53, -0.045, border_material)
    _add_triangle(sign, "Face", 0.39, -0.049, front_material)

static func _add_triangle(root: Node3D, label: String, size: float, depth: float,
        material: StandardMaterial3D) -> void:
    var flags: Array = []
    flags.resize(Mesh.ARRAY_MAX)
    flags[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-size, size * 0.45, depth),
        Vector3(size, size * 0.45, depth), Vector3(0, -size, depth)])
    var mesh := ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, flags)
    var face := MeshInstance3D.new()
    face.name = label
    face.position.y = 2.17
    face.mesh = mesh
    face.material_override = material
    root.add_child(face)

func _add_head(junction: Vector3, out: Vector3) -> void:
    var head: Node3D = _approach_root("Signal", junction, out, 5.7)
    var pole := MeshInstance3D.new()
    pole.name = "Pole"
    pole.position = Vector3(0.0, 1.65, 0.0)
    var cylinder := CylinderMesh.new()
    cylinder.top_radius = 0.075
    cylinder.bottom_radius = 0.075
    cylinder.height = 3.3
    pole.mesh = cylinder
    head.add_child(pole)
    var housing := MeshInstance3D.new()
    housing.name = "SignalHousing"
    housing.position = Vector3(0.0, 3.2, 0.0)
    var housing_mesh := BoxMesh.new()
    housing_mesh.size = Vector3(0.6, 1.2, 0.4)
    housing.mesh = housing_mesh
    head.add_child(housing)
    var red := _bulb(head, "RedBulb", Vector3(0, 3.50, -0.24))
    var amber := _bulb(head, "AmberBulb", Vector3(0, 3.22, -0.24))
    var green := _bulb(head, "GreenBulb", Vector3(0, 2.94, -0.24))
    _lamps.append({"junction": junction, "approach": head.get_meta("approach"),
        "red": red, "amber": amber, "green": green})

func _bulb(head: Node3D, label: String, position: Vector3) -> MeshInstance3D:
    var light := MeshInstance3D.new()
    light.name = label
    light.position = position
    var mesh := SphereMesh.new()
    mesh.radius = 0.115
    mesh.height = 0.23
    light.mesh = mesh
    head.add_child(light)
    return light

func sync_tick(tick: int) -> void:
    displayed_tick = tick
    for head in _lamps:
        var aspect: String = Policy.aspect_at(head["junction"], str(head["approach"]), tick)
        (head["green"] as MeshInstance3D).material_override = _green_material if aspect == "green" else _dim_material
        (head["amber"] as MeshInstance3D).material_override = _amber_material if aspect == "amber" else _dim_material
        (head["red"] as MeshInstance3D).material_override = _red_material if aspect == "red" else _dim_material

func head_count() -> int:
    return _lamps.size()

func displayed_aspect(approach: String, junction: Vector3 = Vector3.INF) -> String:
    if junction.is_finite():
        return Policy.aspect_at(junction, approach, displayed_tick)
    # Compatibility for legacy debug callers that only inspect the old clock.
    return Policy.aspect(approach, displayed_tick)
