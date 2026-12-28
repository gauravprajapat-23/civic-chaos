class_name CivicSouthRiverfront
extends RefCounted
## Three real roads extend the existing city into a walkable park + mall.
## Canonical centerlines serve physical surfaces, routing, NPCs and maps.
const CharacterArt = preload("res://scripts/rendering/low_poly_character.gd")
const WEST_CITY := Vector3(-46.0, 0.0, 120.0)
const EAST_CITY := Vector3(46.0, 0.0, 120.0)
const WEST_ARRIVAL := Vector3(-46.0, 0.0, 205.0)
const EAST_ARRIVAL := Vector3(46.0, 0.0, 205.0)
const WEST_KEY := "world005:southwest"
const EAST_KEY := "world005:southeast"
const PARK_ACTION := Vector3(-22.0, 0.12, 173.0)
const MALL_ACTION := Vector3(22.0, 0.12, 176.0)
const NORTH_MALL_APPROACH := Vector3(22, 0, 153.5)
const NORTH_PARK_APPROACH := Vector3(-22, 0, 153.5)
const NORTH_MALL_DOOR := Vector3(22, 0, 162.0)
const NORTH_PARK_GATE := Vector3(-22, 0, 157.7)
const PRACTICE_CROSSING := Vector3(-12.0, 0.04, 205.0)
const TRAINING_BAY := Vector3(22.0, 0.05, 209.75)
const TRAINING_BAY_SIZE := Vector2(4.75, 2.23)
const ROAD_WIDTH: float = 8.0
const TERRAIN_WEST: float = -59.0
const TERRAIN_EAST: float = 59.0
const TERRAIN_NORTH: float = 143.0
const TERRAIN_SOUTH: float = 233.0
const GATE_HALF_WIDTH: float = 8.0
const LANE_BASE: int = 1100
const MIN_OVERVIEW_Z: float = -211.0
const MAX_OVERVIEW_Z: float = 241.0
const OVERVIEW_SPAN: float = MAX_OVERVIEW_Z - MIN_OVERVIEW_Z
const OVERVIEW_CENTER := Vector2(0.0, (MIN_OVERVIEW_Z + MAX_OVERVIEW_Z) * 0.5)

static func training_bay_fits(at: Vector3, yaw: float) -> bool:
    var shape: Vector3 = CivicRideableBike.FOOTPRINT_SIZE
    var origin: Vector3 = at + Basis(Vector3.UP, yaw) * CivicRideableBike.FOOTPRINT_CENTER
    var extent_x: float = (absf(cos(yaw)) * shape.x + absf(sin(yaw)) * shape.z) * 0.5
    var extent_z: float = (absf(sin(yaw)) * shape.x + absf(cos(yaw)) * shape.z) * 0.5
    var bay: Vector3 = TRAINING_BAY
    # The full bike, not just the seat, must clear the travel lane and promenade.
    return absf(at.y - bay.y) < 0.65 and absf(sin(yaw)) >= 0.9 \
        and absf(origin.x - bay.x) + extent_x <= TRAINING_BAY_SIZE.x * 0.5 \
        and absf(origin.z - bay.z) + extent_z <= TRAINING_BAY_SIZE.y * 0.5

static func nodes() -> Array[Dictionary]:
    return [
        {"id": WEST_KEY, "position": WEST_ARRIVAL, "junction_form": "corner", "junction_type": "bend"},
        {"id": EAST_KEY, "position": EAST_ARRIVAL, "junction_form": "corner", "junction_type": "bend"}
    ]

static func roads() -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    for entry in [
        ["1:4", WEST_KEY, WEST_CITY, WEST_ARRIVAL],
        [WEST_KEY, EAST_KEY, WEST_ARRIVAL, EAST_ARRIVAL],
        [EAST_KEY, "3:4", EAST_ARRIVAL, EAST_CITY]
    ]:
        var lane_id: int = LANE_BASE + result.size() * 2
        result.append({"id": "road:%d" % lane_id, "from_node": entry[0], "to_node": entry[1],
            "start": entry[2], "end": entry[3], "centerline": PackedVector3Array([entry[2], entry[3]]),
            "lane_forward": lane_id, "lane_reverse": lane_id + 1, "width_m": ROAD_WIDTH,
            "speed_limit_mps": 6.5, "road_type": "collector", "challenge": false,
            "organic_pilot": false, "world_002_curve": false, "south_riverfront": true,
            "vehicle_access": true})
    return result

static func wall_spans(half: float) -> Array[Vector2]:
    return [Vector2(-half, WEST_CITY.x - GATE_HALF_WIDTH),
        Vector2(WEST_CITY.x + GATE_HALF_WIDTH, EAST_CITY.x - GATE_HALF_WIDTH),
        Vector2(EAST_CITY.x + GATE_HALF_WIDTH, half)]

## Axis-aligned sidewalk/plaza routes used by both geometry and map guides.
## The few angled first/last legs remain walkable crossings/atrium floors.
static func paths() -> Array[PackedVector3Array]:
    return [
        PackedVector3Array([WEST_ARRIVAL, Vector3(-40.5,0,199.5), Vector3(-22,0,199.5), Vector3(-22,0,191), PARK_ACTION]),
        PackedVector3Array([EAST_ARRIVAL, Vector3(40.5,0,199.5), Vector3(22,0,199.5), Vector3(22,0,188), MALL_ACTION]),
        PackedVector3Array([Vector3(-40.5,0,122), Vector3(-40.5,0,199.5), Vector3(40.5,0,199.5), Vector3(40.5,0,122)]),
        PackedVector3Array([Vector3(-31.5,0,163), Vector3(-13.5,0,163), Vector3(-13.5,0,187), Vector3(-31.5,0,187), Vector3(-31.5,0,163)]),
        PackedVector3Array([Vector3(-40.5,0,153.5),NORTH_PARK_APPROACH,NORTH_PARK_GATE,PARK_ACTION]),
        PackedVector3Array([Vector3(40.5,0,153.5),NORTH_MALL_APPROACH,NORTH_MALL_DOOR,MALL_ACTION])
    ]

static func _paint(color: String, illuminated: bool = false) -> StandardMaterial3D:
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(color)
    mat.roughness = 0.86
    if illuminated:
        mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    return mat

static func _box(parent: Node3D, label: String, at: Vector3, size: Vector3,
        mat: StandardMaterial3D, collision: bool = false, yaw: float = 0.0) -> Node3D:
    var part: Node3D = StaticBody3D.new() if collision else Node3D.new()
    part.name = label
    part.position = at
    part.rotation.y = yaw
    parent.add_child(part)
    var mesh := MeshInstance3D.new()
    mesh.name = "Mesh"
    var shape := BoxMesh.new()
    shape.size = size
    mesh.mesh = shape
    mesh.material_override = mat
    part.add_child(mesh)
    if collision:
        var collider := CollisionShape3D.new()
        collider.name = "CollisionShape3D"
        var extent := BoxShape3D.new()
        extent.size = size
        collider.shape = extent
        part.add_child(collider)
    return part

static func _label(parent: Node3D, name: String, copy: String, at: Vector3,
        scale: float = 0.009, angle: float = 0.0) -> void:
    var sign := Label3D.new()
    sign.name = name
    sign.text = copy
    sign.position = at
    sign.rotation.y = angle
    sign.font_size = 53
    sign.outline_size = 7
    sign.pixel_size = scale
    sign.modulate = Color("#fff3d2")
    parent.add_child(sign)

static func _flat_strip(parent: Node3D, name: String, begin: Vector3, finish: Vector3,
        width: float, top: float, mat: StandardMaterial3D, collides: bool, extend: float = 0.0) -> void:
    var delta := Vector3(finish.x - begin.x, 0.0, finish.z - begin.z)
    if delta.length_squared() < 0.001:
        return
    var center := Vector3((begin.x+finish.x)*0.5, top - 0.04, (begin.z+finish.z)*0.5)
    _box(parent,name,center,Vector3(width,0.08,delta.length()+extend),mat,collides,atan2(-delta.x,-delta.z))

static func _marker(parent: Node3D, name: String, position: Vector3) -> void:
    var anchor := Node3D.new()
    anchor.name = name
    anchor.position = position
    parent.add_child(anchor)

static func build(parent: Node3D) -> void:
    var group := Node3D.new()
    group.name = "SouthRiverfront"
    parent.add_child(group)
    var turf := _paint("#556a4b")
    var road := _paint("#272e36")
    var path := _paint("#c9c0aa")
    var pale := _paint("#f3e5c6")
    var rail := _paint("#344746")
    var stone := _paint("#757e76")
    var river := _paint("#427a84")
    _box(group,"SouthGround",Vector3(0,-0.30,(TERRAIN_NORTH+TERRAIN_SOUTH)*0.5),
        Vector3(TERRAIN_EAST-TERRAIN_WEST,0.50,TERRAIN_SOUTH-TERRAIN_NORTH),turf,true)
    # All far edges are physically closed, with a water/green buffer inside.
    for side in [TERRAIN_WEST,TERRAIN_EAST]:
        var suffix: int = int(side)
        _box(group,"SideRetaining_%d" % suffix,Vector3(side,0.6,188.0),Vector3(0.7,1.3,90.0),stone,true)
        _box(group,"SideSafety_%d" % suffix,Vector3(side,4.6,188.0),Vector3(0.7,6.7,90.0),stone,true).visible = false
    _box(group,"CanalSurface",Vector3(0,0.006,225),Vector3(116,0.025,16),river)
    _box(group,"CanalRail",Vector3(0,0.67,216.5),Vector3(117,1.32,0.54),rail,true)
    _box(group,"CanalEdgeGuard",Vector3(0,4.55,216.5),Vector3(117,6.5,0.5),rail,true).visible = false
    _flat_strip(group,"WaterfrontPromenade",Vector3(-57,0,212.3),Vector3(57,0,212.3),4.0,0.03,path,true)
    for rd in roads():
        var id: int = int(rd["lane_forward"])
        var a: Vector3 = rd["start"]
        var b: Vector3 = rd["end"]
        _flat_strip(group,"SouthRoad_%d" % id,a,b,ROAD_WIDTH,0.03,road,true,0.12)
        for index in range(1,int(a.distance_to(b)/7.0)):
            var mid: Vector3 = a.move_toward(b,float(index)*7.0)
            var orientation: Vector3 = (b-a).normalized()
            if mid.distance_to(b) < 7.0 or (id == LANE_BASE + 2 and absf(mid.x-PRACTICE_CROSSING.x) < 2.6):
                continue
            _flat_strip(group,"SouthLaneDash_%d_%d" % [id,index],mid-orientation,mid+orientation,0.10,0.036,pale,false)
    for arrival in [WEST_ARRIVAL,EAST_ARRIVAL]:
        _box(group,"SouthRoadJoin_%d" % int(arrival.x),Vector3(arrival.x,-0.01,arrival.z),
            Vector3(8.15,0.082,8.15),road,true)
        for i in range(-3,4):
            _box(group,"Crossing_%d_%d" % [int(arrival.x),i],
                Vector3(arrival.x+float(i)*1.0,0.04,199.2),Vector3(0.62,0.012,1.5),pale)
    for i in range(1,3):
        var route: PackedVector3Array = paths()[i-1]
        for segment in range(2,route.size()):
            _flat_strip(group,"DestinationWalk_%d_%d" % [i,segment],route[segment-1],route[segment],
                3.5,0.034 + float(segment)*0.0012 + float(i-1)*0.0005,path,true,0.16)
    for path_id in [2,3]:
        var walk: PackedVector3Array = paths()[path_id]
        for i in range(1,walk.size()):
            # Neighboring strips overlap by a few centimetres at turns.
            # Distinct millimetre heights avoid shimmering coplanar corners.
            var top: float = 0.041 + float(path_id-2)*0.005 + float(i)*0.0011
            _flat_strip(group,"DistrictWalk_%d_%d" % [path_id,i],walk[i-1],walk[i],
                2.8,top,path,true,0.19)
    for index in [4,5]:
        var city_walk: PackedVector3Array = paths()[index]
        for point in range(1,city_walk.size()-1):
            _flat_strip(group,"CitySideApproach_%d_%d" % [index,point],city_walk[point-1],city_walk[point],
                4.0,0.043+float(point)*0.003,path,true,0.2)
        if index == 4:
            _flat_strip(group,"GardenNorthWalk",NORTH_PARK_GATE,PARK_ACTION,3.8,0.048,path,true,0.18)
    for x in [-22.0,22.0]:
        # On the south edge there is enough room to pull over without
        # blocking the main road or crossing the walk from curb to entrance.
        var suffix: int = int(x)
        _box(group,"ParkingLayby_%d" % suffix,Vector3(x,-0.013,209.7),
            Vector3(17,0.08,2.7),road,true)
        for i in range(-3,4):
            if x == TRAINING_BAY.x and absi(i) <= 1:
                continue # This part of the lay-by is one long motorcycle bay.
            _box(group,"ParkingPaint_%d_%d" % [suffix,i],Vector3(x+float(i)*2.4,0.036,209.75),
                Vector3(0.07,0.012,2.1),pale)
    _build_driving_practice(group)
    _build_priority_crossing(group,path,pale)
    _build_park(group,turf,path,stone)
    _build_mall(group,stone,path)
    _marker(group,"RiverParkActionAnchor",PARK_ACTION)
    _marker(group,"MallLobbyActionAnchor",MALL_ACTION)

static func _build_driving_practice(parent: Node3D) -> void:
    var paint := _paint("#eee5cb")
    var bay_paint := _paint("#8ad8c5")
    var axis := (EAST_ARRIVAL - WEST_ARRIVAL).normalized()
    var left := Vector3(axis.z, 0, -axis.x)
    for direction in [-1, 1]:
        for x in [-29.0, 0.0, 29.0]:
            var center := Vector3(x, 0.038, WEST_ARRIVAL.z) + left * float(direction) * 1.55
            var front := axis * float(direction)
            var key := "RiverLaneArrow_%d_%d" % [direction, int(x)]
            _flat_strip(parent, key + "_Stem", center-front*0.68,center+front*0.67,0.15,0.044,paint,false)
            for side in [-1, 1]:
                _flat_strip(parent, key + "_Head%d" % side,
                    center+front*0.20+left*float(side)*0.33,center+front*0.68,0.15,0.045,paint,false)
    for offset in [-1, 1]:
        _box(parent,"BikeBayEdge_%d" % offset,TRAINING_BAY + Vector3(0,-0.009, float(offset) * TRAINING_BAY_SIZE.y / 2.0),
            Vector3(TRAINING_BAY_SIZE.x,0.012,0.13),bay_paint)
        _box(parent,"BikeBayEnd_%d" % offset,TRAINING_BAY + Vector3(float(offset) * TRAINING_BAY_SIZE.x / 2.0,-0.007,0),
            Vector3(0.13,0.012,TRAINING_BAY_SIZE.y),bay_paint)
    _practice_sign(parent,"BikePracticeSign","P  |  BIKE PRACTICE",Vector3(22,0,215.74),PI,4.0)
    _practice_sign(parent,"RiverfrontKeepLeftWest","KEEP LEFT",Vector3(-41.8,0,200.55),PI * 0.5,2.3)
    _practice_sign(parent,"RiverfrontKeepLeftEast","KEEP LEFT",Vector3(41.8,0,210.0),-PI * 0.5,2.3)
    _marker(parent,"PracticeBikeAnchor",Vector3(-22.0,0.12,209.75))

static func _build_priority_crossing(parent: Node3D, paving: StandardMaterial3D, paint: StandardMaterial3D) -> void:
    var x: float = PRACTICE_CROSSING.x
    var z: float = PRACTICE_CROSSING.z
    for i in range(-3,4):
        _box(parent,"PracticeZebra_%d" % i,Vector3(x,0.047,z+float(i)*1.03),Vector3(2.2,0.012,0.61),paint)
    for direction in [-1,1]:
        _box(parent,"PracticeStopLine_%d" % direction,Vector3(x+float(direction)*2.55,0.043,z+float(direction)*2.22),
            Vector3(0.22,0.01,3.45),paint)
    _flat_strip(parent,"CrossingNorthRamp",Vector3(x,0,z-7.0),Vector3(x,0,z-3.9),2.8,0.044,paving,true)
    _flat_strip(parent,"CrossingSouthRamp",Vector3(x,0,z+3.9),Vector3(x,0,z+6.6),2.8,0.052,paving,true)
    _practice_sign(parent,"ZebraPracticeSign","ZEBRA  |  WAIT",Vector3(x-5.8,0,z-4.65),-PI*0.5,2.85)

static func _practice_sign(parent: Node3D, key: String, copy: String, at: Vector3, yaw: float, width: float) -> void:
    var sign := Node3D.new()
    sign.name = key
    sign.position = at
    sign.rotation.y = yaw
    parent.add_child(sign)
    _box(sign,"Pole",Vector3(0,0.66,0),Vector3(0.09,1.32,0.09),_paint("#54646b"))
    _box(sign,"Plate",Vector3(0,1.45,0),Vector3(width,0.46,0.10),_paint("#234b58"))
    _label(sign,"Face",copy,Vector3(0,1.45,0.057),0.006)

static func _build_park(parent: Node3D, turf: StandardMaterial3D, paving: StandardMaterial3D,
        stone: StandardMaterial3D) -> void:
    var park := Node3D.new()
    park.name = "RiverfrontPark"
    parent.add_child(park)
    var wood := _paint("#79573c")
    var grass := _paint("#648c51")
    var leaves := _paint("#356844")
    var water := _paint("#5a9ca5", true)
    _box(park,"OpenLawn",Vector3(-22,-0.023,174.8),Vector3(31,0.06,34),grass,true)
    _box(park,"ParkEntranceSign",Vector3(-22,2.5,191.3),Vector3(7.0,0.65,0.26),_paint("#314c41"))
    _label(park,"ParkTitle","RIVERFRONT PARK",Vector3(-22,2.52,191.46))
    for x in [-26.4,-17.6]:
        _box(park,"ParkGate_%d" % int(x),Vector3(x,1.25,191.3),Vector3(0.45,2.6,0.45),stone,true)
    for position in [Vector3(-34.8,0,169),Vector3(-33.5,0,181),Vector3(-10.7,0,170),Vector3(-10.7,0,185),Vector3(-25,0,158.8),Vector3(-16,0,158.2)]:
        var idx: int = park.get_child_count()
        _box(park,"TreeBase_%d" % idx,position+Vector3.UP*0.24,Vector3(1.3,0.48,1.3),stone,true)
        _box(park,"TreeTrunk_%d" % idx,position+Vector3.UP*1.20,Vector3(0.27,2.4,0.28),wood)
        var crown := MeshInstance3D.new()
        crown.name = "TreeCrown_%d" % idx
        crown.position = position + Vector3.UP * 2.95
        var mesh := SphereMesh.new()
        mesh.radial_segments = 9
        mesh.rings = 5
        mesh.radius = 1.35
        mesh.height = 2.65
        crown.mesh = mesh
        crown.material_override = leaves
        park.add_child(crown)
    for x in [-28.4,-15.8]:
        var xname: int = int(x)
        _box(park,"Bench_%d" % xname,Vector3(x,0.48,184),Vector3(3.1,0.17,0.68),wood,true)
        _box(park,"BenchBack_%d" % xname,Vector3(x,0.81,183.70),Vector3(3.1,0.54,0.14),wood,true)
        for side in [-1,1]:
            _box(park,"BenchLeg_%d_%d" % [xname,side],Vector3(x+float(side)*1.09,0.23,184),
                Vector3(0.15,0.42,0.47),stone)
    _box(park,"RainGardenBasin",Vector3(-29.0,0.16,171.5),Vector3(3.6,0.36,4.0),stone,true)
    _box(park,"RainGardenWater",Vector3(-29,0.36,171.5),Vector3(3.3,0.025,3.68),water)
    # Retaining planters frame the paths without obstructing the wide gate.
    for position in [Vector3(-35.8,0,162),Vector3(-35.8,0,187.4),
            Vector3(-8.4,0,161.8),Vector3(-8.4,0,189.8),Vector3(-28.4,0,156.3)]:
        var index: int = park.get_child_count()
        _box(park,"PlantGarden_%d" % index,position+Vector3.UP*0.14,Vector3(1.55,0.28,2.9),stone,true)
        for i in [-1,0,1]:
            var shrub := MeshInstance3D.new()
            shrub.name = "Shrub_%d_%d" % [index,i]
            var crown := SphereMesh.new()
            crown.radial_segments = 8
            crown.rings = 4
            crown.radius = 0.48 if i == 0 else 0.42
            crown.height = 0.62 if i == 0 else 0.48
            shrub.mesh = crown
            shrub.position = position + Vector3(0,0.49,0.83*float(i))
            shrub.material_override = leaves if i == 0 else turf
            park.add_child(shrub)
    _box(park,"PavilionRoof",Vector3(-17,2.70,166),Vector3(5.3,0.21,3.6),wood)
    for x in [-19.2,-14.8]:
        _box(park,"PavilionPost_%d" % int(x),Vector3(x,1.33,164.6),Vector3(0.28,2.7,0.28),wood,true)
    _box(park,"GardenNorthHeader",Vector3(-22,2.6,157.7),Vector3(5.8,0.55,0.23),_paint("#314c41"))
    _label(park,"GardenNorthLabel","RAIN GARDEN",Vector3(-22,2.61,157.56),0.0068,PI)
    for x in [-24.65,-19.35]:
        _box(park,"GardenNorthPost_%d" % int(x),Vector3(x,1.20,157.7),Vector3(0.30,2.42,0.30),stone,true)
    _box(park,"ParkActivityFloor",Vector3(-22,-0.02,173),Vector3(4.7,0.11,5.6),paving,true)

static func _build_mall(parent: Node3D, concrete: StandardMaterial3D,
        paving: StandardMaterial3D) -> void:
    var mall := Node3D.new()
    mall.name = "StationMall"
    parent.add_child(mall)
    var cream := _paint("#e3dcc8")
    var dark := _paint("#475566")
    var glass := _paint("#6b9bab")
    var blue := _paint("#324b77")
    var warm := _paint("#ffe8be",true)
    var oak := _paint("#946d4c")
    _box(mall,"MallLobbyFloor",Vector3(22,-0.005,175.3),Vector3(31.4,0.10,26.4),paving,true)
    _box(mall,"AtriumRoof",Vector3(22,6.4,175),Vector3(31.8,0.45,27),concrete,true)
    # City-side opening sits on the approach axis instead of behind a solid wall.
    for x in [12.8,31.2]:
        _box(mall,"CityEntranceWing_%d" % int(x),Vector3(x,3.07,162.0),Vector3(11.9,6.2,0.42),cream,true)
    _box(mall,"CityEntranceLintel",Vector3(22,5.34,162.0),Vector3(6.75,1.66,0.42),blue,true)
    _box(mall,"CityEntranceCanopy",Vector3(22,3.84,160.7),Vector3(8.7,0.20,3.0),dark)
    _box(mall,"CityEntryThreshold",Vector3(22,-0.004,161.6),Vector3(6.5,0.085,1.4),paving,true)
    _label(mall,"CityEntranceName","STATION MALL  •  OPEN",Vector3(22,4.77,161.72),0.0079,PI)
    for x in [7.0,37.0]:
        _box(mall,"SideWall_%d" % int(x),Vector3(x,3.07,175.0),Vector3(0.42,6.2,26.2),cream,true)
        _box(mall,"OuterWallBand_%d" % int(x),Vector3(x,4.8,175.15),Vector3(0.55,1.1,26.5),dark)
    # Open central entrance (18.7..25.3), not a transparent collision wall.
    for x in [12.85,31.15]:
        _box(mall,"FrontWing_%d" % int(x),Vector3(x,2.83,188),Vector3(11.7,5.7,0.42),glass,true)
        for i in [-3,-1,1,3]:
            _box(mall,"FrontMullion_%d_%d" % [int(x),i],Vector3(x+float(i)*1.4,2.8,188.23),Vector3(0.12,5.36,0.08),dark)
    _box(mall,"EntryLintel",Vector3(22,5.21,188),Vector3(6.7,1.0,0.42),blue,true)
    _box(mall,"ArrivalCanopy",Vector3(22,3.77,189.6),Vector3(9.2,0.22,3.5),dark)
    _box(mall,"FrontMarquee",Vector3(22,5.86,188.27),Vector3(17.5,0.83,0.18),blue)
    _box(mall,"RoofCrown",Vector3(22,6.73,175.0),Vector3(26.8,0.25,23.3),dark)
    for edge in [-1,1]:
        var side: float = float(edge)
        _box(mall,"RainCapSide_%d" % edge,Vector3(22+side*15.68,6.80,175.0),
            Vector3(0.22,0.28,26.9),cream)
        _box(mall,"RainCapEnd_%d" % edge,Vector3(22,6.80,175.0+side*13.35),
            Vector3(31.45,0.28,0.22),cream)
    for base_x in [12.85,31.15]:
        for rib in [-3,-2,-1,1,2,3]:
            var pane_crest: float = 3.15 if rib%2==0 else 3.67
            var pane := _paint("#6f929d" if rib%2==0 else "#8aa6ae")
            _box(mall,"FacadeGlazing_%d_%d" % [int(base_x),rib],
                Vector3(base_x+float(rib)*1.37,pane_crest,188.222),
                Vector3(1.16,3.12,0.035),pane)
    _box(mall,"AtriumSkylight",Vector3(22,6.98,175.0),Vector3(11.6,0.32,14.4),glass)
    for rib in range(6):
        _box(mall,"SkylightRib_%d" % rib,Vector3(22,7.165,169.3+float(rib)*2.25),
            Vector3(11.6,0.08,0.09),cream)
    _label(mall,"MallTitle","STATION MALL",Vector3(22,5.86,188.40),0.012)
    _label(mall,"MallEntrySign","ATRIUM  •  OPEN ENTRY",Vector3(22,3.89,191.39),0.0067)
    for z in [166.5,171.0,177.8,184.8]:
        _box(mall,"CeilingStrip_%d" % int(z),Vector3(22,6.10,z),Vector3(20.0,0.10,0.30),warm)
    for x in [12.0,32.0]:
        var name: int = int(x)
        _box(mall,"ShopRear_%d" % name,Vector3(x,1.25,168.0),Vector3(5.5,2.6,0.23),oak,true)
        _box(mall,"FrontCounter_%d" % name,Vector3(x,0.55,173.6),Vector3(4.7,1.1,0.9),cream,true)
        _box(mall,"ShopHeader_%d" % name,Vector3(x,2.70,171.3),Vector3(5.0,0.54,0.20),blue)
        _label(mall,"ShopSign_%d" % name,"BOOKS & PRESS" if x<22 else "FOOD COURT",Vector3(x,2.71,171.44),0.0049)
        _box(mall,"AtriumSeat_%d" % name,Vector3(x+2.1 if x<22 else x-2.1,0.50,180.6),
            Vector3(1.85,0.34,0.73),oak,true)
    _box(mall,"VisitorInfoCounter",Vector3(28.4,0.51,166.0),Vector3(4.7,1.05,1.2),blue,true)
    _label(mall,"LobbyDirection","INFORMATION  •  SHOPS",Vector3(28.4,2.44,166.72),0.0057)
    # Authored standing positions behind the three physical counters,
    # outside the central atrium/queue and ambient pedestrian route.
    CharacterArt.add_attendant(mall,"BooksAttendant",Vector3(12,.045,172.45),PI,
        Color("#784d70"),Color("#bf8b6b"),Color("#e4dac2"))
    CharacterArt.add_attendant(mall,"FoodAttendant",Vector3(32,.045,172.45),PI,
        Color("#735c97"),Color("#8d593f"),Color("#eadcca"))
    CharacterArt.add_attendant(mall,"InformationAttendant",Vector3(28.4,.045,164.9),PI,
        Color("#536a98"),Color("#dbaf8b"),Color("#ebdfc6"))
