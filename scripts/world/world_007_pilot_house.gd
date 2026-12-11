@tool
extends RefCounted
## First enterable house. All geometry is in metres and stays within one city lot
## except the level walkway that connects the north-facing gate to the sidewalk.
const FOOTPRINT := 11.0
const GROUND := 0.035
const UPPER := 2.835
const STAIR_X := 3.45
const STAIR_HALF := 0.94
const STAIR_NORTH := -1.80
const STAIR_SOUTH := 3.80
const WALL := 0.20
const PilotGate = preload("res://scripts/world/pilot_house_gate.gd")

static func _paint(hex: String) -> StandardMaterial3D:
    var surface := StandardMaterial3D.new()
    surface.albedo_color = Color(hex)
    surface.roughness = 0.88
    return surface

static func _piece(parent: Node3D, label: String, at: Vector3, size: Vector3,
        paint: StandardMaterial3D, solid: bool = true, pitch: float = 0.0) -> Node3D:
    var node: Node3D
    if solid:
        var body := StaticBody3D.new()
        body.collision_layer = 1
        body.collision_mask = 0
        var hit := CollisionShape3D.new()
        var shape := BoxShape3D.new()
        shape.size = size
        hit.shape = shape
        body.add_child(hit)
        node = body
    else:
        node = Node3D.new()
    node.name = label
    node.position = at
    node.rotation.x = pitch
    if paint != null:
        var visual := MeshInstance3D.new()
        var mesh := BoxMesh.new()
        mesh.size = size
        mesh.material = paint
        visual.mesh = mesh
        node.add_child(visual)
    parent.add_child(node)
    return node

static func _deck(parent: Node3D, label: String, x0: float, x1: float, z0: float, z1: float,
        floor_y: float, paint: StandardMaterial3D) -> void:
    _piece(parent, label, Vector3((x0+x1)*0.5, floor_y-0.08, (z0+z1)*0.5),
        Vector3(x1-x0, 0.16, z1-z0), paint)

static func _lamp(parent: Node3D, label: String, at: Vector3) -> void:
    var light := OmniLight3D.new()
    light.name = label
    light.position = at
    light.light_color = Color("#fff3d9")
    light.light_energy = 0.48
    light.omni_range = 8.8
    light.shadow_enabled = false
    parent.add_child(light)

static func _add_indoor_camera_zone(home: Node3D) -> void:
    var area := Area3D.new()
    area.name = "IndoorCameraZone"
    area.collision_layer = 0
    area.collision_mask = 2
    area.monitorable = false
    area.position = Vector3(0, 2.85, 0.18)
    var collider := CollisionShape3D.new()
    var bounds := BoxShape3D.new()
    bounds.size = Vector3(10.45, 5.70, 10.02)
    collider.shape = bounds
    area.add_child(collider)
    area.body_entered.connect(func(body: Node3D) -> void:
        if body is CivicPlayerController:
            body.set_interior_camera_zone(area, true))
    area.body_exited.connect(func(body: Node3D) -> void:
        if body is CivicPlayerController:
            body.set_interior_camera_zone(area, false))
    home.add_child(area)

static func build(parent: Node3D, label: String, origin: Vector3) -> Node3D:
    var home := Node3D.new()
    home.name = label
    home.position = origin
    parent.add_child(home)
    if not Engine.is_editor_hint():
        _add_indoor_camera_zone(home)
    var plaster := _paint("#dbc9ad")
    var trim := _paint("#4d5b52")
    var concrete := _paint("#82786b")
    var timber := _paint("#9c603d")
    var tile := _paint("#c0af95")
    var indoor := _paint("#e8dec7")
    var textile := _paint("#426a68")
    var glass := _paint("#638787")

    _deck(home, "GroundFloor", -5.5, 5.5, -5.5, 5.5, GROUND, tile)
    _deck(home, "SidewalkThreshold", -1.18, 1.18, -7.16, -5.49, GROUND, concrete)
    for side in [-1.0, 1.0]:
        _piece(home, "SideWall", Vector3(side*5.4, 2.95, 0), Vector3(WALL,5.90,11.0), plaster)
        _piece(home, "FrontDoorWing", Vector3(side*3.17,1.35,-5.4),
            Vector3(4.46,2.70,WALL), plaster)
        _piece(home, "DoorFrame", Vector3(side*0.91,1.11,-5.44),
            Vector3(0.10,2.20,0.27), trim, false)
        _piece(home, "UpperWindowFrame", Vector3(side*2.85,4.13,-5.52),
            Vector3(1.68,1.20,0.08), trim, false)
        _piece(home, "UpperWindowShade", Vector3(side*2.85,4.13,-5.58),
            Vector3(1.42,0.96,0.07), glass, false)
        _piece(home, "UpperWindowLintel", Vector3(side*2.85,4.82,-5.60),
            Vector3(1.77,0.14,0.21), concrete, false)
    _piece(home, "OuterRearWall", Vector3(0,2.95,5.4), Vector3(11,5.90,WALL), plaster)
    _piece(home, "FrontEntryLintel", Vector3(0,2.48,-5.4), Vector3(1.90,0.54,WALL), plaster)
    _piece(home, "UpperFrontWall", Vector3(0,4.29,-5.4), Vector3(11,3.30,WALL), plaster)
    _piece(home, "EntryCanopy", Vector3(0,2.46,-5.87), Vector3(2.65,0.13,0.86), trim, false)
    _piece(home, "RoofSlab", Vector3(0,5.92,0), Vector3(11.0,0.20,11.0), concrete)

    var gate := PilotGate.new()
    gate.name = "FrontGate"
    gate.position = Vector3(0.90, GROUND, -5.43)
    home.add_child(gate)
    _piece(gate, "GateTop", Vector3(-0.90,1.99,0), Vector3(1.80,0.09,0.075), trim, false)
    _piece(gate, "GateBottom", Vector3(-0.90,0.10,0), Vector3(1.80,0.09,0.075), trim, false)
    for n in range(10):
        _piece(gate, "GateBar", Vector3(-0.035-0.19*n,1.04,0),
            Vector3(0.05,1.90,0.055), trim, false)
    var caption := Label3D.new()
    caption.name = "GateHelp"
    caption.text = "HOME  •  E / USE at gate"
    caption.font_size = 27
    caption.pixel_size = 0.006
    caption.position = Vector3(0,2.19,-5.56)
    caption.rotation.y = PI
    home.add_child(caption)

    _piece(home, "KitchenWallFront", Vector3(-1.62,1.38,-3.43),Vector3(0.14,2.69,3.76),indoor)
    _piece(home, "KitchenWallRear", Vector3(-1.62,1.38,2.48),Vector3(0.14,2.69,5.60),indoor)
    _piece(home, "KitchenCounter", Vector3(-4.92,0.48,-3.42),Vector3(0.65,0.90,2.50),timber)
    _piece(home, "KitchenCounterTop", Vector3(-4.91,0.97,-3.42),Vector3(0.73,0.10,2.58),concrete,false)
    _piece(home, "LivingBench", Vector3(0.05,0.27,2.55),Vector3(1.75,0.46,0.58),timber)
    _piece(home, "LivingCushion", Vector3(0.05,0.55,2.55),Vector3(1.70,0.13,0.53),textile)
    _lamp(home, "DownstairsLamp", Vector3(0.25,2.36,-1.1))

    var shaft_left := STAIR_X-STAIR_HALF
    var shaft_right := STAIR_X+STAIR_HALF
    _deck(home, "UpperWestFloor", -5.38, shaft_left, -5.38, 5.38, UPPER, tile)
    _deck(home, "UpperEastStrip", shaft_right, 5.38, -5.38, 5.38, UPPER, tile)
    _deck(home, "UpperNorthLanding", shaft_left, shaft_right, -5.38, STAIR_NORTH, UPPER, tile)
    _deck(home, "UpperRearLanding", shaft_left, shaft_right, STAIR_SOUTH, 5.38, UPPER, tile)
    var travel := STAIR_SOUTH-STAIR_NORTH
    var rise := UPPER-GROUND
    var pitch := atan2(rise, travel)
    var normal := Vector3(0,cos(pitch),sin(pitch))
    var surface_mid := Vector3(STAIR_X,(UPPER+GROUND)*0.5,(STAIR_SOUTH+STAIR_NORTH)*0.5)
    _piece(home, "ContinuousStairCollision", surface_mid-normal*0.1,
        Vector3(STAIR_HALF*2.0,0.2,sqrt(rise*rise+travel*travel)),null,true,pitch)
    const TREADS := 18
    var run := travel/float(TREADS)
    for n in range(TREADS):
        var tread_height := GROUND+rise*float(n)/float(TREADS)
        _piece(home, "StairTread", Vector3(STAIR_X,tread_height-0.075,STAIR_SOUTH-run*(float(n)+0.5)),
            Vector3(STAIR_HALF*2.0,0.15,run),timber,false)
    for side in [-1.0,1.0]:
        var rail_at := surface_mid+Vector3(side*(STAIR_HALF+0.035),0.55,0)
        _piece(home, "StairSafetyRail", rail_at,
            Vector3(0.085,0.95,sqrt(rise*rise+travel*travel)-0.12),trim,true,pitch)
        _piece(home, "UpperShaftGuard", Vector3(STAIR_X+side*(STAIR_HALF+0.060),UPPER+0.5,1.0),
            Vector3(0.09,1.0,STAIR_SOUTH-STAIR_NORTH-0.20),trim)
    _piece(home, "UpperBackShaftGuard", Vector3(STAIR_X,UPPER+0.5,STAIR_SOUTH+0.05),
        Vector3(STAIR_HALF*2.0,1.0,0.10),trim)
    _piece(home, "UpperRoomWallWest",Vector3(-3.73,4.18,1.36),Vector3(3.24,2.69,0.14),indoor)
    _piece(home, "UpperRoomWallEast",Vector3(0.60,4.18,1.36),Vector3(3.37,2.69,0.14),indoor)
    _piece(home, "BedroomBed",Vector3(-3.72,3.08,3.87),Vector3(1.52,0.48,2.04),timber)
    _piece(home, "BedroomMattress",Vector3(-3.72,3.38,3.87),Vector3(1.45,0.18,1.96),textile)
    _piece(home, "StudyTable",Vector3(-4.36,3.25,-3.10),Vector3(1.26,0.79,0.72),timber)
    _lamp(home, "UpstairsLamp", Vector3(-1.35,5.30,0))
    return home
