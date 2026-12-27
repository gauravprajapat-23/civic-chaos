class_name CivicCleanupTarget
extends StaticBody3D
## GAME-021 interactive litter, two-slot bin, and municipal helper.
## Interaction layer 16 is picked by the existing player E/USE ray.
signal activated(actor: Node, kind: String, slot: int)

var kind: String = "litter"
var slot: int = -1
var description: String = ""
var caption: Label3D

func configure(target_kind: String, target_slot: int, display_name: String) -> void:
    kind = target_kind
    slot = target_slot
    description = display_name
    if caption != null:
        caption.text = display_name

func _ready() -> void:
    add_to_group("civic_cleanup_targets")
    collision_layer = 16
    collision_mask = 0
    var shape := CollisionShape3D.new()
    shape.name = "CollisionShape3D"
    var body := BoxShape3D.new()
    var size := Vector3(0.46, 0.22, 0.46)
    var paint := Color(0.93, 0.62, 0.13)
    if kind == "bin":
        size = Vector3(1.05, 1.30, 1.05)
        paint = Color(0.16, 0.56, 0.28)
    elif kind == "helper":
        size = Vector3(0.60, 1.75, 0.60)
        paint = Color(0.14, 0.51, 0.66)
    elif kind == "sign":
        size = Vector3(0.68, 0.26, 0.42)
        paint = Color(0.89, 0.30, 0.12)
    elif kind == "stand":
        size = Vector3(0.92, 0.40, 0.76)
        paint = Color(0.17, 0.46, 0.73)
    elif kind == "cone":
        size = Vector3(0.46, 0.78, 0.46)
        paint = Color(0.98, 0.41, 0.10)
    elif kind == "rack":
        size = Vector3(0.90, 0.70, 0.85)
        paint = Color(0.18, 0.41, 0.54)
    elif kind == "access_start" or kind == "access_end":
        # Small, nonblocking inspection markers, not a carried object or
        # simulated bus stop obstacle. Shape remains existing USE-only layer.
        size = Vector3(0.62, 0.88, 0.62)
        paint = Color(0.14, 0.53, 0.78) if kind == "access_start" else Color(0.18, 0.68, 0.48)
    body.size = size
    shape.shape = body
    shape.position.y = size.y * 0.5
    add_child(shape)
    var mesh := MeshInstance3D.new()
    mesh.name = "Visual"
    var cube := BoxMesh.new()
    cube.size = size
    mesh.mesh = cube
    mesh.position = shape.position
    if kind == "cone":
        # Make a recognizable road cone rather than another orange box.
        var tapered := CylinderMesh.new()
        tapered.top_radius = 0.08
        tapered.bottom_radius = 0.28
        tapered.height = 0.66
        mesh.mesh = tapered
        mesh.position = Vector3(0.0, 0.40, 0.0)
    var material := StandardMaterial3D.new()
    material.albedo_color = paint
    mesh.material_override = material
    if kind == "access_start" or kind == "access_end":
        var marker := CylinderMesh.new()
        marker.top_radius = 0.29
        marker.bottom_radius = 0.29
        marker.height = 0.07
        var ring := MeshInstance3D.new()
        ring.name = "InspectionFloorMark"
        ring.mesh = marker
        ring.position.y = 0.05
        var contrast := StandardMaterial3D.new()
        contrast.albedo_color = Color(0.86, 0.92, 1.0)
        ring.material_override = contrast
        add_child(ring)
    add_child(mesh)
    caption = Label3D.new()
    caption.name = "Caption"
    caption.text = description
    caption.position = Vector3(0, maxf(0.75, size.y + 0.50), 0)
    caption.font_size = 36
    caption.pixel_size = 0.006
    add_child(caption)

func interact(actor: Node) -> void:
    if collision_layer == 16 and visible:
        activated.emit(actor, kind, slot)
