@tool
extends RefCounted
## Meter-scale, collision-backed standalone venue kit. Not registered in the
## live city yet: lot placement and save/vehicle gates belong to EC-03.
const Door = preload("res://scripts/world/pilot_house_gate.gd")
const InteriorZone = preload("res://scripts/world/enterable_interior_zone.gd")
const FLOOR := 0.035
const HALF := 4.75
const WALL := 0.20
const HEIGHT := 3.20
const DOOR_HALF := 0.90
const ENTRY_Z := -4.65
const KINDS := ["store", "workshop", "home"]
const NAMES := {"store": "CORNER GROCER", "workshop": "LOCAL REPAIR WORKSHOP", "home": "RESIDENTIAL HOME"}
const COLORS := {
    "store": ["#e3dfcc", "#496f61", "#b08b58"],
    "workshop": ["#c2c5ba", "#55636d", "#94704d"],
    "home": ["#dfc9aa", "#5d7066", "#9c603d"],
}

static func _paint(hex: String) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = Color(hex)
    material.roughness = 0.87
    return material

static func _piece(parent: Node3D, label: String, at: Vector3, size: Vector3,
        material: StandardMaterial3D, solid: bool = true) -> Node3D:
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
    if material != null:
        var visual := MeshInstance3D.new()
        var mesh := BoxMesh.new()
        mesh.size = size
        mesh.material = material
        visual.mesh = mesh
        node.add_child(visual)
    parent.add_child(node)
    return node

static func _sign(parent: Node3D, label: String, text: String, at: Vector3,
        face_north: bool = false) -> Label3D:
    var sign := Label3D.new()
    sign.name = label
    sign.text = text
    sign.font_size = 34
    sign.pixel_size = 0.0055
    sign.position = at
    sign.rotation.y = PI if face_north else 0.0
    sign.modulate = Color("#fff5e4")
    sign.outline_size = 4
    sign.no_depth_test = false
    parent.add_child(sign)
    return sign

static func _furnish(venue: Node3D, kind: String, wood: StandardMaterial3D,
        trim: StandardMaterial3D) -> void:
    var fabric := _paint("#426a68")
    if kind == "store":
        # Physical shelves at the side walls, wide continuous central aisle.
        for side in [-1.0, 1.0]:
            for row in range(2):
                var shelf_z := -0.25 + float(row) * 2.15
                var shelf_x: float = float(side) * 3.58
                _piece(venue, "GroceryShelf", Vector3(shelf_x, 0.82, shelf_z), Vector3(0.78, 1.55, 1.95), wood)
                for level in range(2):
                    _piece(venue, "ShelfStock", Vector3(shelf_x, 1.65 + float(level) * 0.23, shelf_z), Vector3(0.65, 0.18, 1.65), _paint("#c58e52" if level == 0 else "#839159"), false)
        _piece(venue, "CheckoutCounter", Vector3(2.75,0.55,3.40), Vector3(2.25,1.10,0.75), wood)
        _piece(venue, "CounterTop", Vector3(2.75,1.13,3.40), Vector3(2.32,0.10,0.82), trim, false)
        _piece(venue, "ProduceCrates", Vector3(-2.85,0.37,3.45), Vector3(1.75,0.70,0.85), wood)
    elif kind == "workshop":
        # Different functional floor plan: workbench, tools and parts storage,
        # with no vehicle action or fake repair transaction.
        _piece(venue, "WorkBench", Vector3(-3.53,0.57,0.65), Vector3(0.92,1.12,4.45), wood)
        _piece(venue, "BenchTop", Vector3(-3.53,1.15,0.65), Vector3(1.0,0.12,4.55), trim, false)
        _piece(venue, "PartsCabinet", Vector3(3.52,0.93,1.25), Vector3(0.90,1.84,2.45), trim)
        for row in range(3):
            _piece(venue, "CabinetDrawer", Vector3(3.02,0.48+float(row)*0.48,1.25), Vector3(0.08,0.38,2.15), wood, false)
        _piece(venue, "RepairTable", Vector3(2.90,0.53,-1.15), Vector3(1.55,1.03,1.18), wood)
        _piece(venue, "PartsCrates", Vector3(-2.65,0.46,3.48), Vector3(1.7,0.88,0.9), trim)
    else:
        _piece(venue, "KitchenCounter", Vector3(-3.52,0.48,-1.35), Vector3(0.78,0.91,2.35), wood)
        _piece(venue, "KitchenWorktop", Vector3(-3.52,0.98,-1.35), Vector3(0.85,0.10,2.42), trim, false)
        _piece(venue, "LivingBench", Vector3(3.45,0.37,-0.35), Vector3(0.83,0.72,2.1), wood)
        _piece(venue, "LivingCushion", Vector3(3.45,0.79,-0.35), Vector3(0.76,0.15,2.0), fabric, false)
        _piece(venue, "Bed", Vector3(-3.0,0.30,2.87), Vector3(1.50,0.56,2.10), wood)
        _piece(venue, "Mattress", Vector3(-3.0,0.66,2.87), Vector3(1.44,0.15,2.02), fabric, false)
        _piece(venue, "DiningTable", Vector3(2.80,0.48,2.92), Vector3(1.65,0.92,1.05), wood)

static func build(parent: Node3D, label: String, origin: Vector3,
        kind: String, heading: float = 0.0, starts_open: bool = true) -> Node3D:
    if parent == null or not KINDS.has(kind) or not is_finite(heading):
        return null
    var venue := Node3D.new()
    venue.name = label
    venue.position = origin
    venue.rotation.y = heading
    venue.set_meta("venue_kind", kind)
    venue.set_meta("venue_name", NAMES[kind])
    parent.add_child(venue)
    var palette: Array = COLORS[kind]
    var wall_paint := _paint(str(palette[0]))
    var trim := _paint(str(palette[1]))
    var wood := _paint(str(palette[2]))
    var tile := _paint("#bdb6a2")
    var glass := _paint("#7e9995")
    var concrete := _paint("#82786b")
    _piece(venue, "GroundFloor", Vector3(0,FLOOR-0.08,0), Vector3(HALF*2.0,0.16,HALF*2.0), tile)
    _piece(venue, "SidewalkThreshold", Vector3(0,FLOOR-0.08,-5.83), Vector3(2.40,0.16,2.16), concrete)
    for side in [-1.0, 1.0]:
        _piece(venue, "SideWall", Vector3(side*(HALF-WALL*0.5),HEIGHT*0.5,0), Vector3(WALL,HEIGHT,HALF*2.0), wall_paint)
        var wing_center: float = float(side) * ((DOOR_HALF+HALF)*0.5)
        var wing_width := HALF-DOOR_HALF
        _piece(venue, "FrontLowerWall", Vector3(wing_center,0.45,ENTRY_Z), Vector3(wing_width,0.90,WALL), wall_paint)
        _piece(venue, "FrontWindowCollision", Vector3(wing_center,1.60,ENTRY_Z), Vector3(wing_width,1.40,WALL), glass)
        _piece(venue, "FrontUpperWall", Vector3(wing_center,2.75,ENTRY_Z), Vector3(wing_width,0.90,WALL), wall_paint)
        _piece(venue, "WindowSill", Vector3(wing_center,0.91,ENTRY_Z-0.12), Vector3(wing_width,0.09,0.16), trim, false)
        _piece(venue, "WindowMullion", Vector3(wing_center,1.60,ENTRY_Z-0.12), Vector3(0.075,1.42,0.12), trim, false)
    _piece(venue, "RearWall", Vector3(0,HEIGHT*0.5,HALF-WALL*0.5), Vector3(HALF*2.0,HEIGHT,WALL), wall_paint)
    _piece(venue, "EntryLintel", Vector3(0,2.70,ENTRY_Z), Vector3(DOOR_HALF*2.0,1.0,WALL), wall_paint)
    _piece(venue, "RoofSlab", Vector3(0,HEIGHT+0.10,0), Vector3(HALF*2.0,0.20,HALF*2.0), concrete)
    _piece(venue, "EntryCanopy", Vector3(0,2.47,ENTRY_Z-0.38), Vector3(2.55,0.13,0.94), trim, false)
    _piece(venue, "VenueSignBoard", Vector3(0,2.88,ENTRY_Z-0.16), Vector3(5.0,0.36,0.10), trim, false)
    _sign(venue, "VenueSign", str(NAMES[kind]), Vector3(0,2.88,ENTRY_Z-0.23), true)
    for side in [-1.0,1.0]:
        _piece(venue, "EntryFramePost", Vector3(float(side)*DOOR_HALF,1.10,ENTRY_Z-0.10), Vector3(0.13,2.12,0.13), trim, false)
    var door := Door.new()
    door.name = "EntranceDoor"
    door.position = Vector3(DOOR_HALF,FLOOR,ENTRY_Z-0.03)
    door.starts_open = starts_open
    door.door_label = "Door"
    venue.add_child(door)
    _piece(door, "DoorLowerPanel", Vector3(-DOOR_HALF,0.41,0), Vector3(DOOR_HALF*2.0,0.82,0.075), wood, false)
    _piece(door, "DoorWindow", Vector3(-DOOR_HALF,1.42,0), Vector3(DOOR_HALF*2.0,1.17,0.075), glass, false)
    var prompt := _sign(venue, "DoorPrompt", door.prompt_text(str(NAMES[kind])), Vector3(0,2.19,ENTRY_Z-0.14), true)
    prompt.font_size = 25
    door.state_changed.connect(func(_is_open: bool) -> void:
        prompt.text = door.prompt_text(str(NAMES[kind])))
    _furnish(venue,kind,wood,trim)
    var light := OmniLight3D.new()
    light.name = "IndoorLamp"
    light.position = Vector3(0,2.85,0.5)
    light.light_color = Color("#fff3d9")
    light.light_energy = 0.50
    light.omni_range = 8.5
    light.shadow_enabled = false
    venue.add_child(light)
    InteriorZone.add(venue, Vector3(0,1.60,0.08), Vector3(9.10,3.20,9.05))
    return venue
