extends SceneTree
## Standalone venue acceptance using the actual player scene and ordinary
## walking input. No live lot placement, mission, save or vehicle changes.
const Kit = preload("res://scripts/world/enterable_venue_kit.gd")
const PlayerScene = preload("res://scenes/player/player_root.tscn")
const MainScene = preload("res://scenes/core/main.tscn")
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

func _temporary_wall(stage: Node3D, at: Vector3) -> StaticBody3D:
    var body := StaticBody3D.new()
    body.collision_layer = 1
    body.collision_mask = 0
    var hit := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = Vector3(0.90,2.0,0.90)
    hit.shape = box
    hit.position.y = 1.0
    body.add_child(hit)
    stage.add_child(body)
    body.global_position = at
    return body

func _ground(stage: Node3D) -> void:
    var body := StaticBody3D.new()
    body.collision_layer = 1
    body.collision_mask = 0
    body.position.y = -0.25
    var hit := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = Vector3(40,0.5,40)
    hit.shape = box
    body.add_child(hit)
    stage.add_child(body)

func _walk_venue(kind: String, heading: float, furniture_name: String, gate_loop: bool) -> void:
    var stage := Node3D.new()
    root.add_child(stage)
    _ground(stage)
    var venue := Kit.build(stage, "StagedVenue", Vector3.ZERO, kind, heading)
    check(venue != null and venue.get_meta("venue_kind") == kind, kind + " constructs real variant")
    if venue == null:
        stage.free()
        return
    check(venue.get_node_or_null(furniture_name) is StaticBody3D, kind + " has distinct physical furniture")
    check(venue.get_node_or_null("FrontWindowCollision") is StaticBody3D, kind + " has solid window treatment")
    var gate := venue.get_node_or_null("EntranceDoor")
    var prompt := venue.get_node_or_null("DoorPrompt") as Label3D
    check(gate != null and prompt != null and prompt.text.contains("close"), kind + " has open physical door and contextual prompt")
    var driver := PlayerScene.instantiate() as CivicPlayerController
    stage.add_child(driver)
    var feedback: Array[String] = []
    driver.interaction_message.connect(func(message: String) -> void: feedback.append(message))
    driver.global_position = venue.to_global(Vector3(0,0.25,-6.75))
    driver.camera_pivot.rotation.y = heading + PI
    await _frames(35)
    check(driver.is_on_floor() and is_equal_approx(driver.spring_arm.spring_length,4.0), kind + " outside walking camera and ground")
    var enter := PackedVector3Array([venue.to_global(Vector3(0,0,-2.7)),venue.to_global(Vector3(0,0,2.8))])
    check(await _walk(driver,enter), kind + " actual sidewalk-to-room walking route without jumping")
    check(driver.is_on_floor() and absf(driver.global_position.y-FLOOR_Y()) < 0.20, kind + " player standing on real floor")
    check(is_equal_approx(driver.spring_arm.spring_length,1.95), kind + " actual indoor camera zone")
    var leave := PackedVector3Array([venue.to_global(Vector3(0,0,-3.2)),venue.to_global(Vector3(0,0,-6.75))])
    check(await _walk(driver,leave), kind + " walk back outside")
    await _frames(30)
    check(is_equal_approx(driver.spring_arm.spring_length,4.0), kind + " outside camera restores")
    if gate_loop and gate != null:
        check(await _walk(driver,PackedVector3Array([venue.to_global(Vector3(0.90,0,-6.75))]),0.10), "approach hinge on foot")
        _aim_at_hinge(driver,gate)
        await _frames(8)
        var obstruction := _temporary_wall(stage,(driver.global_position+gate.global_position)*0.5)
        await _frames(4)
        driver.try_interact()
        await _frames(5)
        check(gate.opened, "ordinary E/USE does not target hinge through solid wall")
        obstruction.queue_free()
        await _frames(4)
        # Real parked bike body from R08, not just a synthetic mask fixture.
        var parked_bike := CivicRideableBike.new()
        stage.add_child(parked_bike)
        parked_bike.global_position = venue.to_global(Vector3(-0.45,0,-3.65))
        await _frames(4)
        var physical_bike := parked_bike.get_node_or_null("ParkedBikeSolid") as StaticBody3D
        check(physical_bike != null and physical_bike.collision_layer == 32, "actual parked bike provides the dedicated solid obstacle")
        driver.try_interact()
        await _frames(5)
        check(gate.opened and not feedback.is_empty() and feedback.back().contains("Make space"), "actual parked bike in door sweep prevents closing")
        parked_bike.queue_free()
        await _frames(4)
        driver.try_interact()
        await _frames(5)
        check(not gate.opened and prompt.text.contains("open"), "ordinary E/USE closes reusable venue door and updates prompt")
        check(await _walk(driver,PackedVector3Array([venue.to_global(Vector3(0,0,-6.75))])), "return to centered approach")
        check(not await _walk(driver,PackedVector3Array([venue.to_global(Vector3(0,0,-2.8))])), "closed venue door physically stops the player")
        check(await _walk(driver,PackedVector3Array([venue.to_global(Vector3(0,0,-6.75))])), "back away from closed door on foot")
        _aim_at_hinge(driver,gate)
        await _frames(8)
        driver.try_interact()
        await _frames(5)
        check(gate.opened and prompt.text.contains("close"), "ordinary E/USE reopens venue door")
        check(await _walk(driver,enter), "reopened venue permits walking back inside")
        var inside_approach := PackedVector3Array([venue.to_global(Vector3(1.4,0,-2.25))])
        check(await _walk(driver,inside_approach), "approach open gate naturally from inside, outside swing")
        _aim_at_hinge(driver,gate)
        await _frames(8)
        driver.try_interact()
        await _frames(5)
        check(not gate.opened and prompt.text.contains("open"), "ordinary E/USE closes door from inside")
        check(not await _walk(driver,PackedVector3Array([venue.to_global(Vector3(0,0,-6.75))])), "closed door blocks inside-to-outside traversal")
        check(await _walk(driver,inside_approach), "back away from inside closed door on foot")
        _aim_at_hinge(driver,gate)
        await _frames(8)
        driver.try_interact()
        await _frames(5)
        check(gate.opened and prompt.text.contains("close"), "ordinary E/USE reopens door from inside")
        check(await _walk(driver,leave), "reopened door permits walking outside again")
    _stop()
    stage.free()
    await _frames(5)

func FLOOR_Y() -> float:
    return 0.035

func _run() -> void:
    # The real main scene owns the shared InputMap registration. Invoke only
    # that existing registration on an off-tree instance; do not start a city.
    var input_owner := MainScene.instantiate()
    input_owner._enter_tree()
    input_owner.free()
    check(InputMap.has_action("move_forward") and InputMap.has_action("interact"), "actual game InputMap registered")
    var empty := Node3D.new()
    root.add_child(empty)
    check(Kit.build(empty,"Unknown",Vector3.ZERO,"unimplemented") == null and empty.get_child_count() == 0, "unknown venue is rejected rather than fake placeholder")
    empty.free()
    await _walk_venue("store",0.0,"CheckoutCounter",true)
    await _walk_venue("workshop",PI*0.5,"WorkBench",false)
    await _walk_venue("home",-PI*0.5,"KitchenCounter",false)
    print("CIVIC_CHAOS_ENTERABLE_VENUE_WALK_PASS" if failures == 0 else "CIVIC_CHAOS_ENTERABLE_VENUE_WALK_FAIL", " ", count, " checks, ", failures, " failures")
    quit(0 if failures == 0 else 1)
