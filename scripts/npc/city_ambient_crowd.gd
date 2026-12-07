class_name CivicCityAmbientCrowd
extends Node3D
## Visual-only pedestrians for car-free promenades, parks and plazas.
## The eight authoritative DistrictPedestrians still own crossing/collision/checkpoints.
## MultiMesh keeps up to eight walkers at six batches per active zone.
const Squares = preload("res://scripts/world/world_002_public_spaces.gd")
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

func _ready() -> void:
    var material := StandardMaterial3D.new()
    material.vertex_color_use_as_albedo = true
    material.roughness = 0.89
    var torso := CapsuleMesh.new()
    torso.radius = 0.205
    torso.height = 0.57
    torso.radial_segments = 7
    torso.rings = 3
    var head := SphereMesh.new()
    head.radius = 0.126
    head.height = 0.255
    head.radial_segments = 7
    head.rings = 4
    var arm := CapsuleMesh.new()
    arm.radius = 0.057
    arm.height = 0.49
    arm.radial_segments = 5
    arm.rings = 2
    var leg := CapsuleMesh.new()
    leg.radius = 0.080
    leg.height = 0.69
    leg.radial_segments = 5
    leg.rings = 2
    var meshes: Array[Mesh] = [torso, head, arm, arm, leg, leg]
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
            multimesh.use_colors = true
            multimesh.mesh = meshes[index]
            multimesh.instance_count = count
            multimesh.visible_instance_count = 0
            multimesh.custom_aabb = AABB(Vector3(-area.size.x*0.5, -0.05, -area.size.y*0.5),
                Vector3(area.size.x, 1.9, area.size.y))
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
        var clothes := Color(SHIRTS[(index*3+str(zone["group"].name).length()) % SHIRTS.size()])
        var skin := Color(SKIN[(index*2+str(zone["group"].name).length()) % SKIN.size()])
        var trousers := Color(TROUSERS[index % TROUSERS.size()])
        _part(parts[0], active, rotation, base, Vector3(0.0,1.12,0.0), 0.0, clothes)
        _part(parts[1], active, rotation, base, Vector3(0.0,1.52,0.0), 0.0, skin)
        _part(parts[2], active, rotation, base, Vector3(-0.244,1.02,0.04), gait, clothes.darkened(0.08))
        _part(parts[3], active, rotation, base, Vector3(0.244,1.02,-0.04), -gait, clothes.darkened(0.08))
        _part(parts[4], active, rotation, base, Vector3(-0.09,0.35,-gait*0.24), -gait, trousers)
        _part(parts[5], active, rotation, base, Vector3(0.09,0.35,gait*0.24), gait, trousers)
        active += 1
    for part in parts:
        part.visible_instance_count = active

static func _part(batch: MultiMesh, index: int, turn: Basis, base: Vector3, offset: Vector3, pitch: float, tint: Color) -> void:
    batch.set_instance_transform(index, Transform3D(turn * Basis(Vector3.RIGHT,pitch), base + turn*offset))
    batch.set_instance_color(index, tint)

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
