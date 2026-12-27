@tool
extends RefCounted
## Reusable bounded camera zone; the existing player owns spring-arm easing,
## collision and restoration. No player, controller or save rule is changed.
static func add(parent: Node3D, center: Vector3, size: Vector3) -> Area3D:
    if Engine.is_editor_hint():
        return null
    var area := Area3D.new()
    area.name = "IndoorCameraZone"
    area.collision_layer = 0
    area.collision_mask = 2
    area.monitorable = false
    area.position = center
    var collider := CollisionShape3D.new()
    var bounds := BoxShape3D.new()
    bounds.size = size
    collider.shape = bounds
    area.add_child(collider)
    area.body_entered.connect(func(body: Node3D) -> void:
        if body is CivicPlayerController:
            body.set_interior_camera_zone(area, true))
    area.body_exited.connect(func(body: Node3D) -> void:
        if body is CivicPlayerController:
            body.set_interior_camera_zone(area, false))
    parent.add_child(area)
    return area
