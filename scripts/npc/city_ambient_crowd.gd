class_name CivicCityAmbientCrowd
extends Node3D
## Visual-only pedestrians for car-free promenades, parks and plazas.
## The eight authoritative DistrictPedestrians still own crossing/collision/checkpoints.
## MultiMesh keeps up to eight walkers at six batches per active zone.
const Squares = preload("res://scripts/world/world_002_public_spaces.gd")
const Resident = preload("res://scripts/rendering/low_poly_character.gd")
const OutfitShader = preload("res://scripts/rendering/ambient_resident.gdshader")
const OUTFIT_COUNT := 40
const STRIDE_DIRECTION := [0.0, 0.0, 1.0, -1.0, -1.0, 1.0]
const ACCENT := Color(0.93, 0.80, 0.55)
const MAX_ZONE_COUNT := 8
const MOBILE_ZONE_LIMIT := 2
const DESKTOP_ZONE_LIMIT := 3
const MOBILE_DRAW_DISTANCE := 53.0
const DESKTOP_DRAW_DISTANCE := 75.0
const SELECTION_INTERVAL := 0.25
const PERSON_CLEARANCE := 1.50
const SHIRTS := ["#b56847","#467289","#8e5260","#758653","#be9f53","#547669","#8b7a9e","#b8adb0"]
const SKIN := ["#956040","#cc9972","#694936","#dfad88","#ab7954"]
const TROUSERS := ["#333b4a","#52534e","#3e4b59","#575044"]
const COMPONENTS := ["Torso","Head","LeftArm","RightArm","LeftLeg","RightLeg"]

@export var mobile_budget: bool = false
var observer: Node3D
var _zones: Array[Dictionary] = []
var _selection_elapsed: float = SELECTION_INTERVAL
var _clock: float = 0.0

static func _rectangle(x1: float, z1: float, x2: float, z2: float) -> PackedVector2Array:
    return PackedVector2Array([Vector2(x1,z1), Vector2(x2,z1), Vector2(x2,z2), Vector2(x1,z2)])

## Coordinates are centered in existing car-free spaces rather than generated on a road.
static func route_specs() -> Array[Dictionary]:
    var routes: Array[Dictionary] = [
        {"id":"CivicCorner", "points":_rectangle(-34.0,-15.8,-26.0,-9.0), "people":4, "floor":-0.046},
        {"id":"NorthDepot", "points":PackedVector2Array([Vector2(29.72,-162),Vector2(73.72,-162),Vector2(73.72,-186),Vector2(29.72,-186)]), "people":8, "floor":0.038},
        {"id":"RainGarden", "points":_rectangle(-31.5,163,-13.5,187), "people":8, "floor":0.05},
        {"id":"MallAtrium", "points":_rectangle(18.0,164.4,25.4,171.5), "people":4, "floor":0.048},
        {"id":"Waterfront", "points":_rectangle(-34.0,211.55,35.5,213.10), "people":8, "floor":0.032}
    ]
    for plaza in Squares.plots():
        var center: Vector3 = plaza["center"]
        routes.append({ "id": "Square_" + str(plaza["id"]),
            "points":_rectangle(center.x-2.30,center.z-1.8,center.x+2.30,center.z+2.35),
            "people":4, "floor":0.030 })
    return routes

static func route_metrics(points: PackedVector2Array) -> Dictionary:
    var lengths := PackedFloat32Array([0.0])
    for index in range(points.size()):
        var extent := points[index].distance_to(points[(index + 1) % points.size()])
        lengths.append(lengths[lengths.size()-1] + extent)
    return {"lengths":lengths, "total":float(lengths[lengths.size()-1])}

static func route_sample(points: PackedVector2Array, lengths: PackedFloat32Array, distance: float) -> Vector3:
    for index in range(points.size()):
        if distance <= lengths[index+1] or index == points.size()-1:
            var next := points[(index+1) % points.size()]
            var tangent := next - points[index]
            var position := points[index].lerp(next, clampf((distance - lengths[index]) / tangent.length(), 0.0, 1.0))
            return Vector3(position.x, atan2(-tangent.x, -tangent.y), position.y)
    return Vector3.ZERO

var _pivots := PackedVector3Array()

## Merge the district pedestrian's actual meshes into six rigid batches.
## UV.x selects the source material. Each walker selects one outfit row.
func _resident_meshes() -> Array[Mesh]:
    var model := Node3D.new()
    var shirt := Color(SHIRTS[0])
    var skin := Color(SKIN[0])
    var pants := Color(TROUSERS[0])
    var colors := Resident.outfit_colors(shirt, skin, pants, ACCENT)
    Resident.build(model, shirt, skin, pants, ACCENT)
    var meshes: Array[Mesh] = []
    for component in COMPONENTS:
        var pivot := model.get_node(component) as Node3D
        var surface := SurfaceTool.new()
        surface.begin(Mesh.PRIMITIVE_TRIANGLES)
        var pivot_geometry := Transform3D(pivot.basis, Vector3.ZERO)
        _append_geometry(surface, pivot, pivot_geometry, colors)
        if component == "Torso":
            for name_in_body in ["Hips", "Neck"]:
                var joint := model.get_node(name_in_body) as Node3D
                _append_geometry(surface, joint, pivot_geometry * pivot.transform.affine_inverse() * joint.transform, colors)
        surface.index()
        meshes.append(surface.commit())
        _pivots.append(pivot.position)
    model.free()
    return meshes

static func _append_geometry(surface: SurfaceTool, node: Node3D, pose: Transform3D, colors: PackedColorArray) -> void:
    if node is MeshInstance3D:
        var visual := node as MeshInstance3D
        var material := visual.material_override as StandardMaterial3D
        var slot := colors.find(material.albedo_color)
        var arrays := visual.mesh.surface_get_arrays(0)
        var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
        var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
        var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
        for index in indices:
            surface.set_uv(Vector2((slot + 0.5) / colors.size(), 0.0))
            surface.set_normal((pose.basis * normals[index]).normalized())
            surface.add_vertex(pose * vertices[index])
    for child: Node3D in node.get_children():
        _append_geometry(surface, child, pose * child.transform, colors)

static func _outfit_material() -> ShaderMaterial:
    var image := Image.new()
    for row in range(OUTFIT_COUNT):
        var colors := Resident.outfit_colors(Color(SHIRTS[row % SHIRTS.size()]),
            Color(SKIN[row % SKIN.size()]), Color(TROUSERS[row % TROUSERS.size()]), ACCENT)
        if row == 0:
            image = Image.create_empty(colors.size(), OUTFIT_COUNT, false, Image.FORMAT_RGBA8)
        for col in range(colors.size()):
            image.set_pixel(col, row, colors[col])
    var material := ShaderMaterial.new()
    material.shader = OutfitShader
    material.set_shader_parameter("outfits", ImageTexture.create_from_image(image))
    return material

func _ready() -> void:
    var material := _outfit_material()
    var meshes := _resident_meshes()
    for spec in route_specs().slice(0, MAX_ZONE_COUNT):
        var points: PackedVector2Array = spec["points"]
        var area := Rect2(points[0], Vector2.ZERO)
        for point in points:
            area = area.expand(point)
        area = area.grow(1.0)
        var count: int = mini(int(spec["people"]), 5) if mobile_budget else int(spec["people"])
        var floor_height: float = spec["floor"]
        var group := Node3D.new()
        group.name = spec["id"]
        group.position = Vector3(area.get_center().x, floor_height, area.get_center().y)
        add_child(group)
        var parts: Array[MultiMesh] = []
        for index in range(COMPONENTS.size()):
            var multimesh := MultiMesh.new()
            multimesh.transform_format = MultiMesh.TRANSFORM_3D
            multimesh.use_custom_data = true
            multimesh.mesh = meshes[index]
            multimesh.instance_count = count
            multimesh.visible_instance_count = 0
            multimesh.custom_aabb = AABB(Vector3(-area.size.x*0.5, -0.05, -area.size.y*0.5),
                Vector3(area.size.x, 2.2, area.size.y))
            var batch := MultiMeshInstance3D.new()
            batch.name = COMPONENTS[index]
            batch.multimesh = multimesh
            batch.material_override = material
            batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            group.add_child(batch)
            parts.append(multimesh)
        var metrics := route_metrics(points)
        _zones.append({"group":group, "parts":parts, "points":points, "lengths":metrics["lengths"],
            "total":metrics["total"], "area":area, "count":count, "elapsed":0.0, "enabled":false, "range":INF})
        group.hide()

func _process(delta: float) -> void:
    if not is_instance_valid(observer):
        return
    _clock += delta
    var local_observer := to_local(observer.global_position)
    _selection_elapsed += delta
    if _selection_elapsed >= SELECTION_INTERVAL:
        _selection_elapsed = 0.0
        _select_zones(Vector2(local_observer.x, local_observer.z))
    for zone in _zones:
        if not zone["enabled"]:
            continue
        zone["elapsed"] = float(zone["elapsed"]) + delta
        var close := float(zone["range"]) < 24.0
        if float(zone["elapsed"]) >= (0.032 if close else 0.10):
            zone["elapsed"] = 0.0
            _pose_zone(zone, local_observer)

func _select_zones(at: Vector2) -> void:
    var nearby: Array[Dictionary] = []
    var threshold := MOBILE_DRAW_DISTANCE if mobile_budget else DESKTOP_DRAW_DISTANCE
    for zone in _zones:
        var area: Rect2 = zone["area"]
        var nearest := Vector2(clampf(at.x,area.position.x,area.end.x),clampf(at.y,area.position.y,area.end.y))
        zone["range"] = at.distance_to(nearest)
        if float(zone["range"]) <= threshold:
            nearby.append(zone)
    nearby.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["range"]) < float(b["range"]))
    var limit := MOBILE_ZONE_LIMIT if mobile_budget else DESKTOP_ZONE_LIMIT
    var kept: Array = nearby.slice(0, limit)
    for zone in _zones:
        var enabled := kept.has(zone)
        if enabled and not zone["enabled"]:
            zone["elapsed"] = 1.0
        zone["enabled"] = enabled
        zone["group"].visible = enabled

func _pose_zone(zone: Dictionary, local_observer: Vector3) -> void:
    var origin: Vector3 = zone["group"].position
    var parts: Array[MultiMesh] = zone["parts"]
    var count: int = zone["count"]
    var length: float = zone["total"]
    var active: int = 0
    # A common route speed preserves spacing. Vary stride, height and colors,
    # not speed enough to converge and overlap on the same loop.
    var speed: float = 1.04 + float(str(zone["group"].name).length() % 4) * 0.085
    for index in range(count):
        var distance := fposmod(_clock*speed + (float(index)+0.45)*length/float(count), length)
        var sample := route_sample(zone["points"], zone["lengths"], distance)
        if Vector2(sample.x,sample.z).distance_to(Vector2(local_observer.x,local_observer.z)) < PERSON_CLEARANCE:
            continue
        var gait := sin(_clock*speed*6.8 + float(index)*1.8) * 0.30
        var stature := 0.92 + float((index*5) % 7) * 0.022
        var rotation := Basis(Vector3.UP, sample.y).scaled(Vector3.ONE * stature)
        var base := Vector3(sample.x-origin.x, absf(gait)*0.045, sample.z-origin.z)
        var outfit_row := (index * 3 + str(zone["group"].name).length()) % OUTFIT_COUNT
        var outfit := Color((outfit_row + 0.5) / OUTFIT_COUNT, 0, 0, 1)
        # Pivot at the model's shoulders and hips for the whole stride.
        for part_index in range(parts.size()):
            var pose := _component_pose(part_index, rotation, base, gait)
            parts[part_index].set_instance_transform(active, pose)
            parts[part_index].set_instance_custom_data(active, outfit)
        active += 1
    for part in parts:
        part.visible_instance_count = active

func _component_pose(index: int, rotation: Basis, base: Vector3, gait: float) -> Transform3D:
    return Transform3D(rotation * Basis(Vector3.RIGHT, gait * STRIDE_DIRECTION[index]),
        base + rotation * _pivots[index])

func summary() -> Dictionary:
    var shown_groups := 0
    var shown_walkers := 0
    var walker_capacity := 0
    for zone in _zones:
        walker_capacity += int(zone["count"])
        if zone["enabled"]:
            shown_groups += 1
            var parts: Array[MultiMesh] = zone["parts"]
            shown_walkers += parts[0].visible_instance_count
    return {"zones":_zones.size(), "shown_zones":shown_groups, "shown_walkers":shown_walkers,
        "capacity":walker_capacity, "draw_batches":shown_groups*COMPONENTS.size()}
