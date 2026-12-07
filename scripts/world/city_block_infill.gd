extends RefCounted
## Additional small city blocks. Buildings are one shell + one batched facade
## each. Parking, plazas, discovery spaces and mission approaches stay open.
const Network = preload("res://scripts/world/city_network_definition.gd")
const Original = preload("res://scripts/world/world_002_building_layout.gd")
const Facades = preload("res://scripts/world/world_002_facade_identity.gd")
const Squares = preload("res://scripts/world/world_002_public_spaces.gd")
const PLOTS := [
    Vector4(-79,-103,8,9), Vector4(-103,-75,12,9), Vector4(-99,-63,8,9),
    Vector4(-29,-103,11,10), Vector4(-17,-87,12,9), Vector4(-13,-67,9,8),
    Vector4(17,-103,9,8), Vector4(21,-59,11,10), Vector4(29,-95,9,8),
    Vector4(63,-95,9,8), Vector4(103,-75,9,8), Vector4(59,-59,8,9),
    Vector4(-103,-29,9,8), Vector4(-87,-17,11,10), Vector4(-103,-17,8,9),
    Vector4(91,-29,8,9), Vector4(59,-29,9,8), Vector4(103,-17,12,9),
    Vector4(-103,25,8,9), Vector4(-87,29,8,9),
    Vector4(87,17,8,9), Vector4(103,29,9,8), Vector4(59,33,9,8),
    Vector4(-103,63,11,10), Vector4(-63,87,8,9), Vector4(-79,103,8,9),
    Vector4(-29,83,11,10), Vector4(-17,103,9,8), Vector4(-29,95,9,8),
    Vector4(17,91,11,10), Vector4(13,59,8,9), Vector4(17,103,9,8),
    Vector4(83,63,8,9), Vector4(63,87,12,9), Vector4(103,75,10,11)
]
# Neighborhood-scale buildings on tested, formerly empty plots.
# These IDs append to the 35 original lots; they do not replace a building.
const STREET_LIFE_PLOTS := [
    Vector4(-64,-95,8,7), Vector4(-76,-85,7.6,7), Vector4(-88,-75,8,6.8),
    Vector4(-34,-64,7.6,7), Vector4(-80,-35,8,7), Vector4(-36,-35,7.7,7),
    Vector4(76,-95,8,6.8), Vector4(60,-85,8,7), Vector4(12,-85,7.5,6.8),
    Vector4(88,-75,8,7), Vector4(100,-64,7.5,7), Vector4(68,-13,8,7),
    Vector4(-88,64,8,7), Vector4(-104,75,7.7,7), Vector4(-60,75,8,6.8),
    Vector4(-80,85,8,7), Vector4(-16,85,7.7,7), Vector4(-108,95,7.3,7),
    Vector4(88,30,8,7), Vector4(104,13,7.4,7), Vector4(12,75,8,7),
    Vector4(84,75,8,7), Vector4(76,85,7.7,7), Vector4(32,95,7.8,6.8)
]
const STREET_LIFE_STYLES := [
    "warehouse","mixed","market","residential","market","civic",
    "civic","apartment","market","warehouse","terrace","mixed",
    "residential","terrace","market","apartment","terrace","civic",
    "civic","mixed","terrace","terrace","apartment","residential"
]
const KEEP_OPEN := [
    Rect2(5,-44,19,21), Rect2(12,-36,24,24), Rect2(84,83,23,19),
    Rect2(-98,7,12,8), Rect2(-19,-19,38,38),
    Rect2(-22,-32,9,12), Rect2(14,-31,10,12), Rect2(30,-15,15,11),
    Rect2(-39,7,12,13), Rect2(27,7,12,13), Rect2(5,25,12,13)
]

static func bounds(x: float,z: float,w: float,d: float) -> Rect2:
    return Rect2(x-w*0.5,z-d*0.5,w,d)

static func protected_plots() -> Array[Rect2]:
    var occupied: Array[Rect2] = []
    for reserved in KEEP_OPEN:
        occupied.append(reserved)
    for item in Original.all_buildings():
        var at: Vector3 = item["center"]
        var size: Vector3 = item["size"]
        occupied.append(bounds(at.x,at.z,size.x,size.z))
    for square in Squares.plots():
        occupied.append(Squares.bounds(square))
    return occupied

static func clears_streets(rect: Rect2,roads: Array[Dictionary]) -> bool:
    # Read the actual staggered and curved road polylines, plus sidewalks.
    for road in roads:
        var points: PackedVector3Array = road["centerline"]
        var min_gap: float = float(road["width_m"])*0.5+3.55
        for i in range(1,points.size()):
            var a: Vector3 = points[i-1]
            var b: Vector3 = points[i]
            var steps: int = maxi(1,ceili(a.distance_to(b)/1.5))
            for s in range(steps+1):
                var pt: Vector3 = a.lerp(b,float(s)/float(steps))
                var near := Vector2(clampf(pt.x,rect.position.x,rect.end.x),clampf(pt.z,rect.position.y,rect.end.y))
                if Vector2(pt.x,pt.z).distance_to(near) < min_gap:
                    return false
    return true

static func lots() -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    var occupied: Array[Rect2] = protected_plots()
    var roads: Array[Dictionary] = Network.roads()
    var all_plots := PLOTS + STREET_LIFE_PLOTS
    for i in range(all_plots.size()):
        var item: Vector4 = all_plots[i]
        var box: Rect2 = bounds(item.x,item.y,item.z,item.w)
        var blocked: bool = false
        for reserved in occupied:
            if box.grow(2.2).intersects(reserved):
                blocked = true
                break
        if blocked or not clears_streets(box,roads):
            continue
        var style: String
        if i >= PLOTS.size():
            style = STREET_LIFE_STYLES[i-PLOTS.size()]
        elif item.y < -48.0:
            style = ["warehouse","market","civic"][i % 3]
        elif item.y > 48.0:
            style = ["terrace","terrace","apartment"][i % 3]
        else:
            style = ["market","mixed","apartment","civic"][i % 4]
        var height: float = 7.5
        match style:
            "warehouse": height = 6.3+float(i % 3)*0.65
            "terrace": height = 5.15+float(i % 3)*0.55
            "residential": height = 6.1+float(i % 3)*1.15
            "apartment": height = 10.6+float(i % 4)*1.55
            "civic": height = 8.0+float(i % 3)*0.75
            "market": height = 5.8+float(i % 3)*1.25
        result.append({"id":i,"footprint":box,"center":Vector3(item.x,height*0.5,item.y),
            "size":Vector3(item.z,height,item.w),"style":style})
        occupied.append(box)
    return result

static func build(parent: Node3D) -> void:
    var district := Node3D.new()
    district.name = "CityBlockInfill"
    parent.add_child(district)
    for item in lots():
        var body := StaticBody3D.new()
        body.name = "CityInfill_" + str(item["id"])
        body.position = item["center"]
        body.set_meta("style",item["style"])
        district.add_child(body)
        var dimensions: Vector3 = item["size"]
        var collision := CollisionShape3D.new()
        var extent := BoxShape3D.new()
        extent.size = dimensions
        collision.shape = extent
        body.add_child(collision)
        var visual := MeshInstance3D.new()
        var shell := BoxMesh.new()
        shell.size = dimensions
        visual.mesh = shell
        var paint := StandardMaterial3D.new()
        paint.albedo_color = Facades.wall_color(item["style"],item["id"])
        paint.roughness = 0.9
        visual.material_override = paint
        body.add_child(visual)
        Facades.build(body,dimensions,item["style"],Facades.nearest_frontage(body.position,Original.AXES),item["id"])
