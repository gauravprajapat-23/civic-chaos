extends SceneTree
## Real default city registration, independent preexisting lot clearance,
## preserved geometry and ordinary sidewalk/door routes. Synthetic test world only.
const Main = preload("res://scenes/core/main.tscn")
const Lot = preload("res://scripts/world/world_008_corner_grocer.gd")
const Network = preload("res://scripts/world/city_network_definition.gd")
const Infill = preload("res://scripts/world/city_block_infill.gd")
const Zones = preload("res://scripts/world/living_city_zones.gd")
const Challenges = preload("res://scripts/civic/free_roam_challenges.gd")
var count := 0
var failures := 0

func _initialize() -> void:
    call_deferred("_run")

func check(ok: bool, message: String) -> void:
    count += 1
    if not ok:
        failures += 1
        push_error(message)

func _frames(n: int) -> void:
    for i in range(n):
        await physics_frame

func _xz(at: Vector3) -> Vector2:
    return Vector2(at.x, at.z)

func _axis(positive: StringName, negative: StringName, value: float) -> void:
    Input.action_release(positive)
    Input.action_release(negative)
    if absf(value) > 0.02:
        Input.action_press(positive if value > 0 else negative, minf(1.0, absf(value)))

func _stop() -> void:
    _axis(&"move_right", &"move_left", 0.0)
    _axis(&"move_forward", &"move_back", 0.0)

func _walk(driver: CivicPlayerController, points: PackedVector3Array, tolerance: float = 0.20) -> bool:
    for target in points:
        var remaining := _xz(driver.global_position).distance_to(_xz(target))
        for i in range(int(ceilf(remaining / driver.walk_speed * 60.0)) + 145):
            if _xz(driver.global_position).distance_to(_xz(target)) <= tolerance:
                break
            var toward := (_xz(target) - _xz(driver.global_position)).normalized()
            var forward := _xz(-driver.camera.global_transform.basis.z).normalized()
            var right := _xz(driver.camera.global_transform.basis.x).normalized()
            _axis(&"move_right", &"move_left", toward.dot(right))
            _axis(&"move_forward", &"move_back", toward.dot(forward))
            await physics_frame
        _stop()
        if _xz(driver.global_position).distance_to(_xz(target)) > maxf(tolerance+0.15, 0.42):
            print("Blocked approaching ", target, " from ", driver.global_position)
            return false
        await _frames(24)
    return true

func _aim_at_hinge(driver: CivicPlayerController, gate: Node3D) -> void:
    # Rotate the actual camera toward the hinge from the final foot position.
    # Walking deceleration can stop off-center; never snap/teleport the player.
    var toward := (_xz(gate.global_position) - _xz(driver.global_position)).normalized()
    driver.camera_pivot.rotation.y = atan2(-toward.x,-toward.y)


func _scan(node: Node, occupied: Array[String]) -> void:
    var box := AABB()
    var inspect_box := false
    if node is MeshInstance3D and node.mesh != null:
        box = node.global_transform * node.mesh.get_aabb()
        inspect_box = true
    elif node is CollisionShape3D and not node.disabled:
        # Existing standard collision geometry. Non-box shapes have actual
        # physics overlap checks below; no assumption that unknown means empty.
        if node.shape is BoxShape3D:
            var size: Vector3 = node.shape.size
            box = node.global_transform * AABB(-size*0.5,size)
            inspect_box = true
    if inspect_box and box.end.y > 0.16 and box.position.y < 4.0:
        var rect := Rect2(box.position.x,box.position.z,box.size.x,box.size.z)
        if rect.intersects(Lot.BODY.grow(0.5)) or rect.intersects(Lot.APPROACH):
            occupied.append(str(node.get_path()))
    for child in node.get_children():
        _scan(child,occupied)

## The threshold/access corridor may touch a sidewalk but never a driving
## surface. Check actual route polylines with <=0.5m sampling; extra margin
## covers the maximum sampling gap as well as a conservative curb buffer.
func _approach_clears_carriageways() -> bool:
    for road in Network.roads():
        var points: PackedVector3Array = road["centerline"]
        var margin: float = float(road["width_m"])*0.5+0.50
        for index in range(1,points.size()):
            var start: Vector3 = points[index-1]
            var finish: Vector3 = points[index]
            var steps: int = maxi(1,ceili(start.distance_to(finish)/0.50))
            for step in range(steps+1):
                var point: Vector3 = start.lerp(finish,float(step)/float(steps))
                var nearest := Vector2(clampf(point.x,Lot.APPROACH.position.x,Lot.APPROACH.end.x),
                    clampf(point.z,Lot.APPROACH.position.y,Lot.APPROACH.end.y))
                if Vector2(point.x,point.z).distance_to(nearest)<margin:
                    return false
    return true

func _clear_solid(world: Node3D, rect: Rect2) -> bool:
    var query := PhysicsShapeQueryParameters3D.new()
    var box := BoxShape3D.new()
    box.size = Vector3(rect.size.x,3.80,rect.size.y)
    query.shape = box
    query.transform.origin = Vector3(rect.get_center().x,2.10,rect.get_center().y)
    query.collision_mask = 1|2|4|8|32
    query.collide_with_areas = false
    query.collide_with_bodies = true
    var hits := world.get_world_3d().direct_space_state.intersect_shape(query,32)
    if not hits.is_empty():
        for hit in hits:
            print("Lot collision: ",hit.get("collider"))
    return hits.is_empty()

func _snapshot(node: Node3D, data: Dictionary) -> void:
    data[str(node.get_path())] = [node.get_class(),node.global_transform]
    if node is CollisionShape3D and node.shape is BoxShape3D:
        data[str(node.get_path())].append(node.shape.size)
    elif node is MeshInstance3D and node.mesh != null:
        data[str(node.get_path())].append(node.mesh.get_aabb())
    for child in node.get_children():
        if child is Node3D:
            _snapshot(child,data)

func _run() -> void:
    var world := Main.instantiate()
    root.add_child(world)
    await _frames(8)
    var district := world.get_node("Neighborhood") as CivicNeighborhood
    var initial := district.get_node_or_null(Lot.NODE_NAME) as Node3D
    check(initial != null and initial.global_position.is_equal_approx(Lot.ORIGIN),
        "new site registers at exact authored world coordinates in normal Main")
    if initial == null:
        world.free()
        quit(1)
        return
    var actual_gate := initial.get_node("EntranceDoor")
    check(actual_gate.is_in_group("checkpoint_doors") and actual_gate.call("checkpoint_identity")=={"venue_id":Lot.VENUE_ID,"door_id":Lot.DOOR_ID},
        "normal Main registers stable grocer door")
    var existing_pilot := district.get_node("Building_-1_1/FrontGate")
    check(existing_pilot.is_in_group("checkpoint_doors") and existing_pilot.call("checkpoint_identity")=={"venue_id":"pilot_house","door_id":"front_gate"},
        "existing pilot door still registered at original site")
    check(Lot.build(district,district.district_extent,district.road_width,district.sidewalk_width)==null,
        "production builder rejects duplicate venue")
    # Isolated test only: remove just this newly authored venue to independently
    # inspect the original geometry and physical site, then rebuild via the
    # exact production function. No other district node is changed.
    initial.free()
    await _frames(3)
    check(Lot.site_clear(district),"construction guard accepts actual vacant original site")
    check(Infill.clears_streets(Lot.BODY,Network.roads()), "whole body clears true curved road/sidewalk centerlines")
    check(_approach_clears_carriageways(),"actual doorway access approaches sidewalk without overlapping any mapped drivable lane")
    var reserved_clear := true
    for rect in Infill.protected_plots():
        reserved_clear = reserved_clear and not rect.intersects(Lot.BODY.grow(0.5)) and not rect.intersects(Lot.APPROACH)
    for layout in Infill.lots():
        reserved_clear = reserved_clear and not layout.footprint.intersects(Lot.BODY.grow(0.5)) and not layout.footprint.intersects(Lot.APPROACH)
    check(reserved_clear,"protected public space and all accepted city infill plots are unchanged")
    var anchors_clear := true
    for zone in Zones.all():
        for field in ["position","arrival"]:
            if zone.has(field):
                var at: Vector3 = zone[field]
                anchors_clear = anchors_clear and not Lot.BODY.grow(5.0).has_point(Vector2(at.x,at.z)) and not Lot.APPROACH.has_point(Vector2(at.x,at.z))
    for site in Challenges.SITES.values():
        for key in ["source","destination"]:
            var at: Vector3 = site[key]
            anchors_clear = anchors_clear and not Lot.BODY.grow(1.0).has_point(Vector2(at.x,at.z)) and not Lot.APPROACH.has_point(Vector2(at.x,at.z))
    check(anchors_clear,"all existing discovery and free-roam site positions clear")
    var mesh_hits: Array[String] = []
    _scan(world,mesh_hits)
    if not mesh_hits.is_empty():
        print(mesh_hits)
    check(mesh_hits.is_empty(),"whole footprint and approach no existing authored above-ground mesh or box collision")
    check(_clear_solid(district,Lot.BODY.grow(0.5)) and _clear_solid(district,Lot.APPROACH),"actual physics query no preexisting obstacle in full footprint/access")
    var previous: Dictionary = {}
    _snapshot(district,previous)
    var roads := Network.roads()
    var nodes := Network.nodes()
    var locations := Zones.all()
    check(Lot.build(district,district.district_extent,district.road_width+2.0,district.sidewalk_width)==null,
        "noncanonical district dimensions never create venue")
    var blocker := StaticBody3D.new()
    var hit := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(1,2,1)
    hit.shape = shape
    blocker.position = Lot.ORIGIN+Vector3.UP
    blocker.add_child(hit)
    district.add_child(blocker)
    check(not Lot.site_clear(district) and Lot.build(district,district.district_extent,district.road_width,district.sidewalk_width)==null,
        "actual new authored collider rejects future overlapping lot rather than hiding geometry")
    blocker.free()
    var venue := Lot.build(district,district.district_extent,district.road_width,district.sidewalk_width)
    check(venue != null and venue.global_position.is_equal_approx(Lot.ORIGIN),"one staged actual full-city lot builds at fixed authored coordinates")
    if venue == null:
        world.free()
        quit(1)
        return
    check(Lot.build(district,district.district_extent,district.road_width,district.sidewalk_width)==null,"duplicate venue rejected after reconstruction")
    var gate := venue.get_node("EntranceDoor")
    check(venue.get_meta("venue_id") == Lot.VENUE_ID and gate.get_meta("door_id") == Lot.DOOR_ID and gate.get_meta("venue_id") == Lot.VENUE_ID,
        "stable explicit venue and door IDs for future persistence")
    check(venue.to_global(Vector3(0,0,-6.75)).x > 39.70,"frontage faces east sidewalk")
    var now: Dictionary = {}
    _snapshot(district,now)
    var unchanged := true
    for k in previous:
        if not now.has(k) or now[k] != previous[k]:
            unchanged = false
            print("Original geometry changed ",k)
    check(unchanged and now.size()>previous.size(),"every preexisting neighborhood Node3D transform and box/mesh bounds preserved")
    check(Network.roads()==roads and Network.nodes()==nodes and Zones.all()==locations,
        "authoritative road, lane allocation, junction and discovery data identical")
    var driver: CivicPlayerController = world.player
    driver.global_position = Vector3(41.0,0.30,26.0)
    driver.velocity = Vector3.ZERO
    await _frames(25)
    check(await _walk(driver,PackedVector3Array([Lot.SIDEWALK,venue.to_global(Vector3(0,0,-6.75)),venue.to_global(Vector3(0,0,-3.20)),venue.to_global(Vector3(0,0,0.20))])),
        "natural east sidewalk route and entry without teleport after initial test spawn")
    check(driver.is_on_floor() and is_equal_approx(driver.spring_arm.spring_length,1.95),"actual floor and indoor camera")
    check(await _walk(driver,PackedVector3Array([venue.to_global(Vector3(1.40,0,-2.25))])),
        "walk inside to gate interaction position")
    _aim_at_hinge(driver,gate)
    await _frames(8)
    driver.try_interact()
    await _frames(8)
    check(not gate.opened,"ordinary E/USE from inside closes door")
    check(not await _walk(driver,PackedVector3Array([venue.to_global(Vector3(0,0,-6.75))])),
        "closed door collision stops inside exit")
    check(await _walk(driver,PackedVector3Array([venue.to_global(Vector3(1.40,0,-2.25))])),"inside can retreat")
    _aim_at_hinge(driver,gate)
    await _frames(8)
    driver.try_interact()
    await _frames(8)
    check(gate.opened,"ordinary E/USE inside opens door")
    check(await _walk(driver,PackedVector3Array([venue.to_global(Vector3(0,0,-3.20)),venue.to_global(Vector3(0,0,-6.75)),Lot.SIDEWALK,Vector3(41.0,0,39.0)])),
        "walk out and continue along actual sidewalk")
    await _frames(30)
    check(is_equal_approx(driver.spring_arm.spring_length,4.0),"outdoor camera restores")
    check(await _walk(driver,PackedVector3Array([Lot.SIDEWALK,venue.to_global(Vector3(0.90,0,-6.75))]),0.10),
        "actual sidewalk approach to exterior hinge")
    _aim_at_hinge(driver,gate)
    await _frames(8)
    driver.try_interact()
    await _frames(8)
    check(not gate.opened,"ordinary E/USE closes actual world door from outside")
    _aim_at_hinge(driver,gate)
    await _frames(8)
    driver.try_interact()
    await _frames(8)
    check(gate.opened,"ordinary E/USE reopens from outside")
    _stop()
    world.free()
    print(("CIVIC_CHAOS_ENTERABLE_CITY_LOT_PASS" if failures==0 else "CIVIC_CHAOS_ENTERABLE_CITY_LOT_FAIL") + " checks=%d failures=%d" % [count,failures])
    quit(0 if failures==0 else 1)
