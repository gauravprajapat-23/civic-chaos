extends SceneTree

const Agent = preload("res://scenes/traffic/vehicle_agent.tscn")
const Shell = preload("res://scripts/traffic/civic_street_car_shell.gd")
var checks: int = 0
var failures: int = 0

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var vehicle := Agent.instantiate()
    root.add_child(vehicle)
    var detail := vehicle.get_node("DetailVisuals") as CivicVehicleVisuals
    var chassis := vehicle.get_node("Visual") as MeshInstance3D
    var collision := vehicle.get_node("CollisionBody/CollisionShape3D") as CollisionShape3D
    var previous_size: Vector3 = (collision.shape as BoxShape3D).size
    var previous_transform: Transform3D = collision.transform
    var profiles: Dictionary = {}
    var meshes: Dictionary = {}
    for lane in [101,102,103]:
        detail.set_lane_variant(lane)
        profiles[detail.body_profile()] = true
        meshes[chassis.mesh.get_instance_id()] = true
        var chosen: int = Shell.profile_for_lane(lane)
        _check(chassis.mesh == Shell.mesh_for_profile(chosen), "deterministic shared chassis")
        _check(chassis.mesh.get_surface_count() == 1, "one body surface")
        var size: Vector3 = chassis.mesh.get_aabb().size
        _check(size.x <= 1.6001 and size.y <= 0.5201 and size.z <= 2.9401, "original body envelope")
        var arrays: Array = chassis.mesh.surface_get_arrays(0)
        var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
        var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
        for i in range(0,points.size(),3):
            _check((points[i+1]-points[i]).cross(points[i+2]-points[i]).dot(normals[i]) < 0.0,
                "outward normals match Godot clockwise front faces")
    _check(profiles.size() == 3 and meshes.size() == 3, "three distinct vehicle silhouettes")
    for name in ["FrontArch_L","RearArch_R"]:
        var arch := detail.get_node(name) as MeshInstance3D
        _check(arch.mesh is ArrayMesh and arch.mesh.get_aabb().size.y > 0.35, "curved wheel arch " + name)
    var current: Mesh = chassis.mesh
    detail.set_detail_level(CivicVehicleVisuals.DETAIL_FAR)
    _check(chassis.visible and chassis.mesh == current, "profile survives far LOD")
    _check((collision.shape as BoxShape3D).size == previous_size and collision.transform == previous_transform,
        "visual variation never changes actual collision")
    vehicle.queue_free()
    print("WORLD_003C: %d checks, %d failures" % [checks, failures])
    if failures == 0:
        print("CIVIC_CHAOS_WORLD_003C_CAR_SHELL_PASS")
    quit(0 if failures == 0 else 1)

func _check(ok: bool, reason: String) -> void:
    checks += 1
    if not ok:
        failures += 1
        push_error(reason)
