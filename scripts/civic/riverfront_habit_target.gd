class_name CivicRiverfrontHabitTarget
extends StaticBody3D
## Interaction-only shape: the props do not obstruct the sidewalk.

signal activated(actor: Node, action: String)

var action: String = ""
var label: Label3D
var hitbox: CollisionShape3D

func configure(id: String, title: String, extent: Vector3, label_y: float) -> void:
    action = id
    collision_layer = 16 # Same ray layer as the market clean-up.
    collision_mask = 0
    add_to_group("civic_riverfront_targets")
    hitbox = CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = extent
    hitbox.shape = box
    hitbox.position.y = extent.y * 0.5
    add_child(hitbox)
    label = Label3D.new()
    label.text = title
    label.position.y = label_y
    label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    label.font_size = 32
    label.outline_size = 7
    label.pixel_size = 0.0048
    add_child(label)

func set_available(active: bool) -> void:
    visible = active
    # Called from both interaction events and processing; defer the physics
    # write so it also works when player input is delivered in a physics tick.
    hitbox.set_deferred("disabled", not active)

func interact(actor: Node) -> void:
    if visible and collision_layer == 16:
        activated.emit(actor, action)
