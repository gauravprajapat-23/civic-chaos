extends SceneTree
## ART-CAR-01: actual traffic scene gets proper car detail without changing
## the collision box, deterministic route physics or traffic RNG.
const CarScene = preload("res://scenes/traffic/vehicle_agent.tscn")
const Lane = preload("res://scripts/traffic/lane_data.gd")
const Graph = preload("res://scripts/traffic/road_graph.gd")
const Profile = preload("res://scripts/traffic/vehicle_profile.gd")

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var road := Graph.new()
    for id in [11, 12]:
        var lane := Lane.new()
        lane.lane_id = id
        lane.centerline = PackedVector3Array([
            Vector3(0, 0, 0), Vector3(0, 0, -30)
        ])
        if not road.add_lane(lane):
            _fail("vehicle test lane unavailable")
            return
    var car: CivicVehicleAgent = CarScene.instantiate() as CivicVehicleAgent
    if car == null:
        _fail("vehicle scene did not instantiate as a CivicVehicleAgent")
        return
    root.add_child(car)
    var body: StaticBody3D = car.get_node("CollisionBody") as StaticBody3D
    var shape: CollisionShape3D = body.get_node("CollisionShape3D") as CollisionShape3D
    if body.collision_layer != 4 or not (shape.shape is BoxShape3D):
        _fail("original traffic collision contract was modified")
        return
    if (shape.shape as BoxShape3D).size != Vector3(2.08, 1.64, 3.43):
        _fail("visual redesign changed authoritative traffic footprint")
        return
    var envelope := AABB()
    for part: MeshInstance3D in car.find_children("*", "MeshInstance3D", true, false):
        if part.mesh != null and part.is_visible_in_tree():
            var bounds := (car.global_transform.affine_inverse() * part.global_transform) * part.get_aabb()
            envelope = envelope.merge(bounds) if envelope.has_volume() else bounds
    var footprint := (shape.shape as BoxShape3D).size
    if absf(envelope.size.z - 3.42) > 0.02 or absf(envelope.size.x - footprint.x) > 0.02:
        _fail("street car dimensions diverge from its full-size footprint")
        return
    var tire := car.get_node("Wheel_L_Front") as MeshInstance3D
    var hub := car.get_node("DetailVisuals/FrontHub_L") as MeshInstance3D
    if absf(tire.global_position.y - hub.global_position.y) > 0.01 or absf(tire.global_position.z - hub.global_position.z) > 0.01:
        _fail("scaled wheel and hub axle centers diverge")
        return
    var details: CivicVehicleVisuals = car.get_node_or_null("DetailVisuals") as CivicVehicleVisuals
    if details == null or details.get_child_count() < 22:
        _fail("detailed car mesh not attached to vehicle scene")
        return
    for piece_name in [
        "Hood", "Trunk", "Roof", "Windscreen", "RearGlass",
        "FrontSideWindow_L", "FrontSideWindow_R",
        "FrontGrille", "FrontLamp_L", "RearLamp_R",
        "FrontHub_L", "RearHub_R", "Mirror_L"
    ]:
        if not (details.get_node_or_null(piece_name) is MeshInstance3D):
            _fail("missing recognizable car detail: " + piece_name)
            return
    for piece in details.get_children():
        if piece is CollisionObject3D or piece is CollisionShape3D:
            _fail("decorative car mesh contains a gameplay collider")
            return
    for detail_name in [
        "CabinCenterPillar_L", "CabinCenterPillar_R",
        "DoorSeam_L", "RunningBoard_R", "FrontArch_L", "RearArch_R",
        "FogLamp_L", "RearWindowBrakeStrip", "GrilleSlat_0",
        "GrilleSlat_1", "GrilleSlat_2", "FrontBadge",
        "FrontSideMarker_L", "RearSideReflector_R"
    ]:
        if not (details.get_node_or_null(detail_name) is MeshInstance3D):
            _fail("enhanced car missing styling detail: " + detail_name)
            return
    details.set_braking(true)
    var brake: MeshInstance3D = details.get_node("RearWindowBrakeStrip") as MeshInstance3D
    var brake_paint: StandardMaterial3D = brake.material_override as StandardMaterial3D
    if brake_paint == null or brake_paint.emission.r < 0.8:
        _fail("car brake lights did not activate")
        return
    details.set_braking(false)
    if brake_paint.emission.r >= 0.8:
        _fail("car brake lights did not release")
        return
    var visual: MeshInstance3D = car.get_node("Visual") as MeshInstance3D
    if not (visual.mesh is ArrayMesh) or visual.mesh.get_aabb().size.y >= 1.0:
        _fail("tall cuboid body was not reshaped into sedan proportions")
        return
    var cabin: MeshInstance3D = car.get_node("Cabin") as MeshInstance3D
    if not (cabin.mesh is ArrayMesh) or (cabin.mesh as ArrayMesh).get_surface_count() != 1:
        _fail("sedan roof is still a block instead of a tapered 3D mesh")
        return
    if not car.configure(road, PackedInt32Array([11]), Profile.new()):
        _fail("detailed car cannot be configured for a valid route")
        return
    var first_color: int = details.color_variant()
    var initial_position: Vector3 = car.global_position
    car.physics_obstacle_checks_enabled = false
    for step in range(15):
        car.advance_fixed(0.05)
    if car.global_position.distance_to(initial_position) <= 0.1:
        _fail("new vehicle visuals stopped the car from moving")
        return
    if not car.configure(road, PackedInt32Array([11]), Profile.new()):
        _fail("vehicle cannot resume deterministic configuration")
        return
    if details.color_variant() != first_color:
        _fail("same lane selected a nondeterministic paint color")
        return
    if not car.configure(road, PackedInt32Array([12]), Profile.new()):
        _fail("vehicle cannot reconfigure to another legal lane")
        return
    if details.color_variant() == first_color:
        _fail("different lanes have no visual paint variety")
        return
    car.queue_free()
    print("CIVIC_CHAOS_VEHICLE_VISUALS_PASS")
    quit(0)

func _fail(message: String) -> void:
    push_error(message)
    quit(1)
