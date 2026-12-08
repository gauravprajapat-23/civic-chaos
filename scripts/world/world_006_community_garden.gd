class_name CivicCommunityGarden
extends RefCounted
## Permanent public garden. The legacy discovery coordinate stays unchanged.
const CENTER := Vector3(13.0, 0.0, -33.0)
const WEST_APPROACH := Vector3(5.15, 0, -33.0)
const NORTH_APPROACH := Vector3(13.0, 0, -40.6)
const WEST_THRESHOLD := Vector3(8.1, 0, -33.0)

static func paths() -> Array[PackedVector3Array]:
    return [
        PackedVector3Array([WEST_APPROACH,WEST_THRESHOLD,CENTER]),
        PackedVector3Array([NORTH_APPROACH,Vector3(13,0,-38.8),CENTER])
    ]

static func build(neighborhood: Node3D) -> void:
    if neighborhood == null or neighborhood.has_node("CommunityGarden"):
        return
    var group := Node3D.new()
    group.name = "CommunityGarden"
    group.position = CENTER
    neighborhood.add_child(group)
    var grass := _paint("#68835a")
    var stone := _paint("#c6b391")
    var rail := _paint("#405b4f")
    var timber := _paint("#8c5b3f")
    var soil := _paint("#614c3e")
    var leaf := _paint("#65924f")
    var flower := _paint("#d6a14d")
    _box(group,"GardenGround",Vector3(0,-0.057,0),Vector3(10.0,0.065,11.0),grass,true)
    # Both low lips meet the central district's sidewalks and use real floor.
    _box(group,"WestPath",Vector3(-3.9,-0.035,0),Vector3(8.05,0.082,2.75),stone,true)
    _box(group,"NorthSouthPath",Vector3(0,-0.025,-0.8),Vector3(2.8,0.072,13.7),stone,true)
    _box(group,"RestArea",Vector3(0,-0.024,3.7),Vector3(7.6,0.075,2.1),stone,true)
    for side in [-1,1]:
        var sign_value: float = float(side)
        # The west fence has a full-width centre opening, not an invisible gate.
        _box(group,"WestFence_%d" % side,Vector3(-4.92,0.35,sign_value*3.6),Vector3(0.14,0.78,3.55),rail,true)
        _box(group,"NorthFence_%d" % side,Vector3(sign_value*3.2,0.35,-5.4),Vector3(3.45,0.78,0.14),rail,true)
        _box(group,"WestGatePost_%d" % side,Vector3(-4.9,0.94,sign_value*1.62),Vector3(0.20,1.92,0.20),rail,true)
        for row in [-1,1]:
            var garden_pos := Vector3(sign_value*3.1,0.24,float(row)*3.5)
            _box(group,"RaisedBed_%d_%d" % [side,row],garden_pos,Vector3(2.18,0.52,1.48),timber,true)
            _box(group,"Soil_%d_%d" % [side,row],garden_pos+Vector3.UP*0.27,Vector3(1.94,0.05,1.24),soil)
            for item in range(5):
                _box(group,"Plant_%d_%d_%d" % [side,row,item],
                    garden_pos+Vector3(-0.70+float(item)*0.35,0.49,0),
                    Vector3(0.22,0.49 if item%2==0 else 0.35,0.42),leaf if item%2==0 else flower)
    _box(group,"GardenGateLintel",Vector3(-4.90,2.44,0),Vector3(0.18,0.53,3.64),rail)
    _sign(group,"GardenEntry","COMMUNITY GARDEN",Vector3(-5.01,2.43,0),-PI*0.5,0.0055)
    _sign(group,"GardenNorthEntry","GARDEN  •  OPEN",Vector3(0,2.12,-5.42),PI,0.0048)
    _box(group,"EastFence",Vector3(4.96,0.35,0),Vector3(0.14,0.78,10.95),rail,true)
    _box(group,"Bench",Vector3(3.62,0.44,0.6),Vector3(0.57,0.18,1.95),timber,true)

static func _paint(color: String) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = Color(color)
    material.roughness = 0.91
    return material

static func _box(parent: Node3D, id: String, at: Vector3, size: Vector3, paint: Material, solid: bool = false) -> void:
    var mesh := MeshInstance3D.new()
    mesh.name = id if not solid else "Mesh"
    mesh.mesh = BoxMesh.new()
    mesh.mesh.size = size
    mesh.material_override = paint
    mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    if not solid:
        mesh.position = at
        parent.add_child(mesh)
        return
    var body := StaticBody3D.new()
    body.name = id
    body.position = at
    parent.add_child(body)
    body.add_child(mesh)
    var collider := CollisionShape3D.new()
    collider.shape = BoxShape3D.new()
    collider.shape.size = size
    body.add_child(collider)

static func _sign(parent: Node3D, id: String, title: String, at: Vector3, yaw: float, size: float) -> void:
    var label := Label3D.new()
    label.name = id
    label.text = title
    label.position = at
    label.rotation.y = yaw
    label.font_size = 44
    label.pixel_size = size
    label.outline_size = 6
    label.modulate = Color("#f6eacf")
    parent.add_child(label)
