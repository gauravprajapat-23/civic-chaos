class_name CivicLowPolyCharacter
extends RefCounted
## Original low-poly city resident art. Visual-only; NEVER changes collider
## layers, locomotion, interaction policy, or physics shape size.
## The four named limb pivot nodes match legacy player/NPC walk animation.

## Convert the original 2.04-unit rig into a 1.75 m adult, about the foot pivot.
const RESIDENT_SCALE := 0.87
const SHOE_SOLE_Y := 0.025
# Only shared immutable geometry. Every visual node, animation pivot and
# outfit material remains actor-local. Weak refs do not retain meshes after
# a scene is freed; the bound also protects future custom authored shapes.
const MAX_CACHED_BOX_SHAPES := 32
static var _box_shapes: Dictionary = {}

static func _resident_box_mesh(size: Vector3) -> BoxMesh:
    var previous: WeakRef = _box_shapes.get(size) as WeakRef
    if previous != null:
        var live_mesh := previous.get_ref() as BoxMesh
        if live_mesh != null:
            return live_mesh
    var box := BoxMesh.new()
    box.size = size
    if _box_shapes.has(size) or _box_shapes.size() < MAX_CACHED_BOX_SHAPES:
        _box_shapes[size] = weakref(box)
    return box

static func _mat(color: Color) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = 0.88
    return material

static func _box(parent: Node3D, name: String, at: Vector3, size: Vector3,
        material: Material) -> MeshInstance3D:
    var visual := MeshInstance3D.new()
    visual.name = name
    visual.position = at
    visual.mesh = _resident_box_mesh(size)
    visual.material_override = material
    parent.add_child(visual)
    return visual

static func _sphere(parent: Node3D, name: String, at: Vector3, radius: float,
        material: Material) -> MeshInstance3D:
    var visual := MeshInstance3D.new()
    visual.name = name
    visual.position = at
    var sphere := SphereMesh.new()
    sphere.radius = radius
    sphere.height = radius * 2.0
    sphere.radial_segments = 8
    sphere.rings = 4
    visual.mesh = sphere
    visual.material_override = material
    parent.add_child(visual)
    return visual

## Shared material order for individual residents and batched ambient outfits.
static func outfit_colors(clothing: Color, skin: Color, pants: Color, accent: Color) -> PackedColorArray:
    return PackedColorArray([clothing, skin, pants, accent, Color(0.13, 0.11, 0.12),
        Color(0.105, 0.13, 0.17), Color(0.10, 0.10, 0.12), clothing.darkened(0.25)])

## y_origin converts a ground-based design into the player scene's
## existing Visual pivot (y=.9). For walkers/owner/marshal pass 0.
static func build(parent: Node3D, clothing: Color, skin: Color, pants: Color,
        accent: Color, y_origin: float = 0.0) -> Dictionary:
    var first_art_child := parent.get_child_count()
    var colors := outfit_colors(clothing, skin, pants, accent)
    var shirt := _mat(colors[0])
    var skin_mat := _mat(colors[1])
    var trouser := _mat(colors[2])
    var trim := _mat(colors[3])
    var hair := _mat(colors[4])
    var shoe := _mat(colors[5])
    var eye := _mat(colors[6])
    var clothing_shadow := _mat(colors[7])

    var torso := Node3D.new()
    torso.name = "Torso"
    torso.position.y = y_origin + 1.18
    parent.add_child(torso)
    _box(torso, "Shirt", Vector3.ZERO, Vector3(0.57, 0.65, 0.31), shirt)
    _box(torso, "Shoulders", Vector3(0, 0.22, 0), Vector3(0.66, 0.16, 0.34), shirt)
    _box(torso, "Collar", Vector3(0, 0.34, -0.08), Vector3(0.25, 0.08, 0.19), trim)
    _box(torso, "Hem", Vector3(0, -0.32, 0), Vector3(0.53, 0.09, 0.32), clothing_shadow)
    _box(parent, "Hips", Vector3(0, y_origin + 0.79, 0), Vector3(0.48, 0.24, 0.3), trouser)

    var neck := _box(parent, "Neck", Vector3(0, y_origin + 1.55, 0),
        Vector3(0.19, 0.18, 0.19), skin_mat)
    neck.visible = true
    var head := Node3D.new()
    head.name = "Head"
    head.position = Vector3(0, y_origin + 1.73, 0)
    parent.add_child(head)
    _box(head, "Face", Vector3(0, 0, 0), Vector3(0.39, 0.43, 0.34), skin_mat)
    _box(head, "HairCap", Vector3(0, 0.235, 0.005), Vector3(0.43, 0.15, 0.37), hair)
    _box(head, "HairFringe", Vector3(0, 0.155, -0.19), Vector3(0.42, 0.10, 0.055), hair)
    _box(head, "LeftEar", Vector3(-0.21, -0.015, 0), Vector3(0.07, 0.15, 0.11), skin_mat)
    _box(head, "RightEar", Vector3(0.21, -0.015, 0), Vector3(0.07, 0.15, 0.11), skin_mat)
    _box(head, "EyeL", Vector3(-0.095, 0.025, -0.178), Vector3(0.047, 0.045, 0.025), eye)
    _box(head, "EyeR", Vector3(0.095, 0.025, -0.178), Vector3(0.047, 0.045, 0.025), eye)
    _box(head, "Nose", Vector3(0, -0.072, -0.19), Vector3(0.07, 0.09, 0.07), skin_mat)

    var limbs: Dictionary = {}
    for side in [-1, 1]:
        var left: bool = side < 0
        var prefix := "Left" if left else "Right"
        var arm := Node3D.new()
        arm.name = prefix + "Arm"
        arm.position = Vector3(float(side) * 0.36, y_origin + 1.38, 0)
        parent.add_child(arm)
        _box(arm, "Sleeve", Vector3(0, -0.16, 0), Vector3(0.20, 0.38, 0.25), shirt)
        _box(arm, "Forearm", Vector3(0, -0.43, 0), Vector3(0.16, 0.22, 0.18), skin_mat)
        _box(arm, "Hand", Vector3(0, -0.58, 0), Vector3(0.16, 0.16, 0.17), skin_mat)
        var leg := Node3D.new()
        leg.name = prefix + "Leg"
        leg.position = Vector3(float(side) * 0.15, y_origin + 0.74, 0)
        parent.add_child(leg)
        _box(leg, "Trouser", Vector3(0, -0.30, 0), Vector3(0.21, 0.54, 0.25), trouser)
        _box(leg, "Shoe", Vector3(0, -0.64, -0.085), Vector3(0.24, 0.15, 0.37), shoe)
        limbs[prefix + "Arm"] = arm
        limbs[prefix + "Leg"] = leg
    var ground := Vector3.UP * y_origin
    for index in range(first_art_child, parent.get_child_count()):
        var part := parent.get_child(index) as Node3D
        part.position = ground + (part.position - ground - Vector3.UP * SHOE_SOLE_Y) * RESIDENT_SCALE
        part.scale *= RESIDENT_SCALE
    return limbs

## Bounded, authored venue staff: scene dressing, not a mission target or a
## collision actor. Keep an existing service counter occupied after its
## temporary training shoppers have legitimately departed.
static func add_attendant(parent: Node3D, label: String, at: Vector3,
        heading: float, clothing: Color, skin: Color, accent: Color) -> Node3D:
    if Engine.is_editor_hint() or not is_instance_valid(parent) or parent.has_node(NodePath(label)):
        return null
    var resident := Node3D.new()
    resident.name = label
    resident.position = at
    resident.rotation.y = heading
    resident.set_meta("civic_venue_attendant", true)
    parent.add_child(resident)
    var limbs := build(resident, clothing, skin, Color("#343d48"), accent)
    # A relaxed standing pose, without new collision, interaction or AI.
    (limbs["LeftArm"] as Node3D).rotation.x = -.09
    (limbs["RightArm"] as Node3D).rotation.x = -.09
    return resident
