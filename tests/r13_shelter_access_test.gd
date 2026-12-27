extends SceneTree
## Produce real prerequisite campaign receipts using the existing mission
## interactions. Main then exercises the distinct authored shelter walk,
## actual UI, expiry, checkpoint and replay contract. Synthetic save only.
const MainScene = preload("res://scenes/core/main.tscn")
const Builder = preload("res://scripts/world/junction_builder.gd")
const Session = preload("res://scripts/civic/gameplay_session.gd")
const WrongWay = preload("res://scripts/civic/wrong_way_live_mission.gd")
const Parking = preload("res://scripts/civic/illegal_parking_mission.gd")
const Cleanup = preload("res://scripts/civic/market_cleanup_mission.gd")
const FreeRoam = preload("res://scripts/civic/free_roam_events.gd")
const Campaign = preload("res://scripts/civic/district_campaign.gd")
const Repo = preload("res://scripts/core/save_repository.gd")
const PATH: String = "user://r13_shelter_access_test.json"
const PROPERTY_BLOCKED: String = "user://r13_shelter_access_legacy_test.json"
const MenuScene = preload("res://scenes/core/menu.tscn")
const Challenges = preload("res://scripts/civic/free_roam_challenges.gd")
const Network = preload("res://scripts/world/city_network_definition.gd")
var count: int = 0
var failures: int = 0

func _initialize() -> void:
    call_deferred("_run")

func _clean() -> void:
    for path in [PATH, PROPERTY_BLOCKED]:
        for suffix in ["", ".bak", ".tmp", ".bak.tmp"]:
            if FileAccess.file_exists(path + suffix):
                DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))

func _flat_world() -> Node3D:
    var world := Node3D.new()
    root.add_child(world)
    var floor := StaticBody3D.new()
    floor.position.y = -0.25
    floor.collision_layer = 1
    floor.collision_mask = 0
    var collision := CollisionShape3D.new()
    var slab := BoxShape3D.new()
    slab.size = Vector3(180, 0.5, 120)
    collision.shape = slab
    floor.add_child(collision)
    world.add_child(floor)
    return world

func _cleanup_action(cleanup: CivicMarketCleanupMission, actor: Node3D, kind: String, index: int) -> void:
    var target: CivicCleanupTarget = cleanup._target(kind, index)
    actor.position = target.position + Vector3(0, 0, 1.5)
    target.interact(actor)

func _produce_checkpoint() -> Dictionary:
    var world := _flat_world()
    var actor := Node3D.new()
    world.add_child(actor)
    var session := Session.new() as CivicGameplaySession
    world.add_child(session)
    if not session.configure(world, actor):
        return {}
    actor.position = session.marker.position + Vector3(0, 0, 1.5)
    if not session.perform_incident_action(actor, "inspect") or not session.perform_incident_action(actor, "report"):
        return {}
    for frame in range(180):
        await physics_frame
        if session.finished:
            break
    if not session.finished:
        return {}
    var wrong := WrongWay.new() as CivicWrongWayLiveMission
    world.add_child(wrong)
    if not wrong.configure(world, actor, Builder.make_city_graph(), session):
        return {}
    for frame in range(620):
        await physics_frame
        if wrong.stopped_count >= WrongWay.REQUIRED_STOPPED:
            break
    actor.position = wrong.marker.position + Vector3(0, 0, 1.8)
    if wrong.stopped_count < WrongWay.REQUIRED_STOPPED or not wrong.perform_incident_action(actor, "inspect") or not wrong.perform_incident_action(actor, "report"):
        return {}
    for frame in range(1500):
        await physics_frame
        if wrong.finished:
            break
    if not wrong.finished:
        return {}
    var parking := Parking.new() as CivicIllegalParkingMission
    world.add_child(parking)
    if not parking.configure(world, actor, session):
        return {}
    actor.position = parking.parking_owner.position + Vector3(0, 0, 1.8)
    for frame in range(430):
        await physics_frame
        if parking.observed_blockage:
            break
    if not parking.observed_blockage or not parking.perform_incident_action(actor, "inspect") or not parking.perform_incident_action(actor, "request_owner"):
        return {}
    for frame in range(1400):
        await physics_frame
        if parking.finished:
            break
    if not parking.finished:
        return {}
    var cleanup := Cleanup.new() as CivicMarketCleanupMission
    world.add_child(cleanup)
    if not cleanup.configure(world, actor, session):
        return {}
    for index in range(2):
        _cleanup_action(cleanup, actor, "litter", index)
        _cleanup_action(cleanup, actor, "bin", -1)
    _cleanup_action(cleanup, actor, "helper", -1)
    for frame in range(480):
        await physics_frame
        if cleanup.service_completed:
            break
    if not cleanup.service_completed:
        return {}
    _cleanup_action(cleanup, actor, "litter", 2)
    _cleanup_action(cleanup, actor, "bin", -1)
    if not cleanup.finished or not Campaign.can_unlock(session.snapshot(), wrong.snapshot(), parking.snapshot(), cleanup.snapshot()):
        return {}
    session.set_physics_process(false)
    wrong.set_physics_process(false)
    parking.set_physics_process(false)
    cleanup.set_physics_process(false)
    var roaming := FreeRoam.new() as CivicFreeRoamEvents
    world.add_child(roaming)
    roaming.set_physics_process(false)
    actor.position = Vector3(40, 0, 40)
    if not roaming.configure(actor, session):
        return {}
    for i in range(40):
        await physics_frame
        roaming._physics_process(0.25)
        if not roaming.active_event.is_empty():
            break
    if roaming.active_event.is_empty() or not FreeRoam.checkpoint_valid(roaming.checkpoint_state(), session.snapshot()):
        return {}
    var payload: Dictionary = {
        "player": {"x": 5.7, "y": 0.25, "z": -8.0, "yaw": 0.0},
        "civic_session": session.snapshot(),
        "wrong_way_checkpoint": wrong.snapshot(),
        "parking_checkpoint": parking.snapshot(),
        "cleanup_checkpoint": cleanup.snapshot(),
        "campaign_checkpoint": Campaign.checkpoint(true),
        "free_roam_checkpoint": roaming.checkpoint_state(),
        "exploration_checkpoint": {"schema_version": 1, "visited_ids": []}
    }
    world.queue_free()
    await process_frame
    await physics_frame
    return payload

func _check(ok: bool, reason: String) -> void:
    count += 1
    if not ok:
        failures += 1
        push_error(reason)

func _frames(n: int) -> void:
    for i in range(n):
        await physics_frame

func _freeze_clock(main: Node3D) -> void:
    main.set_process(false)
    main.gameplay_session.set_physics_process(false)
    var junction: Node = main.get_node("FourWayJunction")
    junction.get("simulation").set_physics_process(false)
    main.get_node("DistrictPedestrians").set_physics_process(false)
    if is_instance_valid(main.free_roam_world):
        main.free_roam_world.set_physics_process(false)

func _sync_clock(main: Node3D) -> void:
    var roam: CivicFreeRoamEvents = main.free_roam_world
    var session: CivicGameplaySession = main.gameplay_session
    session.tick = maxi(session.tick,maxi(roam.tick,maxi(session.incidents.current_tick,session.metrics.last_tick)))

func _next(roam: CivicFreeRoamEvents) -> bool:
    for i in range(1200):
        if not roam.active_event.is_empty():
            return true
        roam._physics_process(0.25)
        if i % 20 == 0:
            await physics_frame
    return not roam.active_event.is_empty()

func _seed(main: Node3D, at: Vector3) -> bool:
    var actor: CivicPlayerController = main.player
    actor.set_physics_process(false)
    var ok: bool = actor.restore_now_safe(at,0.0)
    actor.set_physics_process(true)
    await _frames(12)
    return ok and actor.is_on_floor()

func _act_generic(main: Node3D, target: CivicCleanupTarget, action: String) -> bool:
    if not await _seed(main,target.global_position + Vector3(0,0.10,1.5)):
        return false
    target.interact(main.player)
    var accepted: bool = main.free_roam_world.perform_incident_action(main.player,action)
    if main.incident_card.is_open():
        main.incident_card.dismiss()
    return accepted

func _solve_generic(main: Node3D) -> bool:
    var roam: CivicFreeRoamEvents = main.free_roam_world
    var info: Dictionary = Challenges.details(str(roam.active_event["kind"]))
    if not await _act_generic(main,roam.primary,"inspect"):
        return false
    if not await _act_generic(main,roam.primary,str(info["collect"])):
        return false
    return await _act_generic(main,roam.receiver,str(info["deposit"]))

func _seek_shelter(main: Node3D) -> bool:
    var roam: CivicFreeRoamEvents = main.free_roam_world
    # After three genuine receipts, leave the district's physical event
    # marks clear. Intervening unrelated generic events may naturally
    # expire; no additional receipt or fake scheduler instance is injected.
    if not await _seed(main,Vector3(5.7,0.25,-8.0)):
        return false
    for attempt in range(24):
        if not await _next(roam):
            return false
        print("R13 actual scheduled ",roam.active_event["kind"]," site ",roam.active_event["site_id"]," resolved ",roam.resolved_total)
        if str(roam.active_event["kind"]) == Challenges.SHELTER_ACCESS:
            return true
        for tick_step in range(760):
            if roam.active_event.is_empty():
                break
            roam._physics_process(0.25)
        if not roam.active_event.is_empty():
            return false
        await _frames(3)
    return false

func _xz(p: Vector3) -> Vector2:
    return Vector2(p.x,p.z)
func _axis(positive: StringName, negative: StringName, value: float) -> void:
    Input.action_release(positive)
    Input.action_release(negative)
    if absf(value) > 0.025:
        Input.action_press(positive if value > 0 else negative,minf(1.0,absf(value)))
func _walk(actor: CivicPlayerController,to: Vector3) -> bool:
    for step in range(260):
        if _xz(actor.global_position).distance_to(_xz(to)) <= 0.35:
            break
        var toward: Vector2 = (_xz(to)-_xz(actor.global_position)).normalized()
        _axis(&"move_forward",&"move_back",toward.dot(_xz(-actor.camera.global_transform.basis.z).normalized()))
        _axis(&"move_right",&"move_left",toward.dot(_xz(actor.camera.global_transform.basis.x).normalized()))
        await physics_frame
    _axis(&"move_forward",&"move_back",0)
    _axis(&"move_right",&"move_left",0)
    await _frames(20)
    return _xz(actor.global_position).distance_to(_xz(to))<=0.58 and actor.is_on_floor()
func _use(main: Node3D,target: Node3D) -> bool:
    var toward: Vector2 = (_xz(target.global_position)-_xz(main.player.global_position)).normalized()
    main.player.camera_pivot.rotation.y = atan2(-toward.x,-toward.y)
    await _frames(3)
    main.touch_layer.interact_requested.emit()
    return main.incident_card.is_open()
func _low_blocker(main: Node3D,at: Vector3) -> StaticBody3D:
    var body := StaticBody3D.new()
    body.collision_layer = 1
    body.collision_mask = 0
    body.position = at + Vector3(0,0.08,0)
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(0.85,0.28,0.85)
    collision.shape = shape
    body.add_child(collision)
    main.add_child(body)
    return body
func _road_clear(at: Vector3) -> bool:
    for road in Network.roads():
        var points: PackedVector3Array = road["centerline"]
        for i in range(1,points.size()):
            if Geometry2D.get_closest_point_to_segment(_xz(at),_xz(points[i-1]),_xz(points[i])).distance_to(_xz(at)) < float(road["width_m"])*0.5+1.4:
                return false
    return true
func _visual_clear(node: Node,rect: Rect2) -> bool:
    if node is MeshInstance3D and node.mesh != null:
        var b: AABB = node.global_transform * node.mesh.get_aabb()
        if b.end.y > 0.28 and b.position.y < 2.3 and Rect2(b.position.x,b.position.z,b.size.x,b.size.z).intersects(rect):
            return false
    for child in node.get_children():
        if not _visual_clear(child,rect):
            return false
    return true

func _run() -> void:
    _clean()
    var payload: Dictionary = await _produce_checkpoint()
    if payload.is_empty():
        _fail("real prerequisite campaign interactions failed")
        return
    # Explicit historical V2 generation: original event kind, exact existing
    # director state and site; no new activity is smuggled into old schema.
    payload["free_roam_checkpoint"]["schema_version"] = 2
    payload["free_roam_checkpoint"].erase("last_shelter_site_id")
    var main: Node3D = MainScene.instantiate() as Node3D
    main.checkpoint_path = PATH
    root.add_child(main)
    _freeze_clock(main)
    await _frames(4)
    var junction: Node = main.get_node("FourWayJunction")
    payload["world_checkpoint"] = junction.call("checkpoint_state",main.get_node("DistrictPedestrians"))
    _check(Repo.write_save(payload,PROPERTY_BLOCKED) and FreeRoam.checkpoint_valid(payload["free_roam_checkpoint"],payload["civic_session"]),"historical pure V2 original event remains valid")
    if not main._load_gameplay_checkpoint(Repo.read_save_detail(PROPERTY_BLOCKED)):
        _fail("actual Main could not restore historical V2: " + main.status_label.text)
        return
    _freeze_clock(main)
    var roam: CivicFreeRoamEvents = main.free_roam_world
    _check(roam.checkpoint_state()["schema_version"]==3 and roam.resolved_total==0,"actual Main migrates V2 to in-memory V3 without granting receipts")
    _check(Challenges.site_names(Challenges.SHELTER_ACCESS).size()==4 and Challenges.site_names().size()==8,"four separate shelter variants preserved original eight generic sites")
    var variants: Array[String] = []
    for instance in range(1,17):
        var chosen: String = Challenges.choose_site(instance,"",null,Challenges.SHELTER_ACCESS)
        if not variants.has(chosen):
            variants.append(chosen)
    _check(variants.size()==4,"all four seeded shelter variants deterministic and reachable by selector")
    for sid in variants:
        var site: Dictionary = Challenges.site(sid,Challenges.SHELTER_ACCESS)
        var a: Vector3 = site["source"]
        var b: Vector3 = site["destination"]
        var clear: bool = roam._access_route_clear(site) and not Challenges.site_valid(sid,Challenges.LITTER)
        for i in range(ceili(a.distance_to(b)/0.25)+1):
            var at: Vector3 = a.lerp(b,minf(1.0,float(i)*0.25/a.distance_to(b)))
            clear = clear and _road_clear(at) and _visual_clear(main.get_node("Neighborhood"),Rect2(at.x-0.675,at.z-0.675,1.35,1.35))
        _check(clear and a.distance_to(b)>Challenges.SHELTER_MARK_RADIUS*2,"actual support/body/visible/road clear for measured shelter variant " + sid)
    # Real existing receipts unlock the course; no direct score injection.
    for i in range(Challenges.SHELTER_UNLOCK_RECEIPTS):
        if not await _next(roam) or str(roam.active_event["kind"])==Challenges.SHELTER_ACCESS or not await _solve_generic(main):
            _fail("existing verified events could not unlock shelter inspection")
            return
        await _frames(3)
    _check(roam.resolved_total==Challenges.SHELTER_UNLOCK_RECEIPTS,"three existing verified completions unlock new distinct contract")
    if not await _seek_shelter(main):
        _fail("actual seeded scheduler could not stage shelter event")
        return
    var site_id: String = str(roam.active_event["site_id"])
    var instance: int = int(roam.active_event["instance"])
    var incident: int = int(roam.active_event["incident_id"])
    var receipt: String = "free_roam:%d:resolved" % incident
    var score_before: Dictionary = main.gameplay_session.metrics.scores.duplicate(true)
    var resolved_before: int = roam.resolved_total
    var from: Vector3 = roam.primary.global_position
    var to: Vector3 = roam.receiver.global_position
    var direction: Vector3 = (to-from).normalized()
    _check(Challenges.SHELTER_SITES.has(site_id) and roam.dispatch_state()["has_target"] and roam.dispatch_state()["target"] == roam.primary.position and str(roam.dispatch_state()["service_type"]).is_empty(),"real seeded site and dispatch route with no fictional service van")
    _check(roam.guidance_state()["objective"].contains("Inspect") or roam.guidance_state()["objective"].contains("inspect"),"real guide points to the inspection mark")
    _check(not roam.perform_incident_action(main.player,"verify_access_route") and not roam.perform_incident_action(main.player,"record_access_check"),"remote and wrong-order actions cannot grant receipt")
    # Genuine mounted-bike negative in synthetic supported placement at
    # the new marker, then restore original parked bike and start on foot.
    var bike: CivicRideableBike = main.get_node("PilotPracticeBike")
    var original_bike: Transform3D = bike.global_transform
    var away: Vector3 = from-Challenges.SHELTER_ANCHOR
    away.y = 0.0
    away = away.normalized()
    var bike_at: Vector3 = from + away*0.55
    var ground_query := PhysicsRayQueryParameters3D.create(bike_at+Vector3.UP*0.7,bike_at+Vector3.DOWN*0.7,1)
    var bike_ground: Dictionary = main.get_world_3d().direct_space_state.intersect_ray(ground_query)
    if bike_ground.is_empty():
        _fail("actual shelter mounted-negative test floor unavailable")
        return
    bike.global_position = bike_ground["position"]
    bike.global_rotation = Vector3.ZERO
    bike.force_update_transform()
    await _frames(3)
    if not await _seed(main,bike.global_position+Vector3(signf(away.x)*0.95,0.08,0)) or not main.player.mount_bike(bike):
        _fail("actual sheltered mounted-negative bike setup failed")
        return
    _check(main.player.ridden_bike==bike and main.player.global_position.distance_to(from)<Challenges.SHELTER_MARK_RADIUS and not roam._can_interact(main.player,roam.primary.kind),"genuine mounted rider inside physical point cannot inspect")
    roam.primary.interact(main.player)
    _check(not main.incident_card.is_open() and int(roam.active_event["stage"])==0,"mounted direct target does not open card or progress")
    await _frames(40)
    if not main.player.dismount_bike():
        _fail("actual mounted-negative bike dismount failed")
        return
    bike.global_transform = original_bike
    bike.force_update_transform()
    await _frames(4)
    if not await _seed(main,from+direction*0.70+Vector3.UP*0.08):
        _fail("safe actual initial shelter marker placement failed")
        return
    _check(await _use(main,roam.primary) and not main.incident_card.inspect_button.disabled,"touch USE opens actual physical source inspection card")
    if not main.incident_card.is_open():
        _fail("actual shelter source card not opened")
        return
    _check(main.incident_card.evidence_label.text.contains("actual physical clearance") and main.incident_card.evidence_label.text.contains("No bus or boarding"),"actual shelter card teaches measured route and no fictional boarding")
    main.incident_card.inspect_button.pressed.emit()
    _check(main.incident_card.hint_label.text.contains("appearance alone is not clearance"),"actual inspection feedback rejects appearance-only assumption")
    _check(int(roam.active_event["stage"])==1 and main.incident_card.report_button.get_meta("report_action")=="record_access_check","real typed inspect action enables record step")
    main.incident_card.report_button.pressed.emit()
    _check(int(roam.active_event["stage"])==2 and roam.primary.visible and roam.primary.collision_layer==0 and roam.primary.description=="INSPECTION RECORDED","recorded marker stays physically visible; no carried item")
    _check(main.incident_card.hint_label.text.contains("supported, unobstructed clearance"),"actual recorded point teaches supported, unobstructed route before verifying")
    main.incident_card.dismiss()
    await _frames(4)
    _check(roam.guidance_state()["target"]==roam.receiver.position and roam.resolved_total==resolved_before and main.gameplay_session.metrics.scores==score_before,"guide switches to distinct destination; no premature receipt")
    _sync_clock(main)
    _check(main._save_gameplay_checkpoint(),"actual mid-inspection V3 checkpoint saves: " + main.status_label.text)
    var pending: Dictionary = Repo.read_save_detail(PATH)
    if not bool(pending.get("ok",false)):
        _fail("missing pending V3 generation")
        return
    var raw: Dictionary = pending["data"]["free_roam_checkpoint"]
    var forged: Dictionary = raw.duplicate(true)
    forged["schema_version"] = 2
    _check(not FreeRoam.checkpoint_valid(forged,pending["data"]["civic_session"]),"new access record cannot masquerade as old V2")
    forged = raw.duplicate(true)
    forged["schema_version"] = 4
    _check(not FreeRoam.checkpoint_valid(forged,pending["data"]["civic_session"]),"unknown future schema rejected")
    forged = raw.duplicate(true)
    forged["active_event"]["site_id"] = "north_east"
    forged["last_location_id"] = "north_east"
    _check(not FreeRoam.checkpoint_valid(forged,pending["data"]["civic_session"]),"access event cannot use unrelated generic site")
    forged = raw.duplicate(true)
    forged["last_shelter_site_id"] = "north_east"
    _check(not FreeRoam.checkpoint_valid(forged,pending["data"]["civic_session"]),"unrecognized last shelter route identity rejected")
    var original_primary: Node = roam.primary
    _check(main._load_gameplay_checkpoint(pending) and main.free_roam_world.primary==original_primary,"identical V3 pending replay preserves intact exact physical marker")
    main.queue_free()
    await process_frame
    var menu: Control = MenuScene.instantiate() as Control
    menu.checkpoint_path = PATH
    root.add_child(menu)
    current_scene = menu
    _check(menu.continue_button.visible and not menu.continue_button.disabled,"actual fresh Menu exposes selected V3 Continue")
    menu.continue_button.pressed.emit()
    for i in range(12):
        await process_frame
        if is_instance_valid(current_scene) and current_scene.name=="Main":
            break
    if not is_instance_valid(current_scene) or current_scene.name!="Main":
        _fail("actual cold shelter Continue did not open Main")
        return
    main = current_scene as Node3D
    main.checkpoint_path = PATH
    _freeze_clock(main)
    await _frames(8)
    roam = main.free_roam_world
    _check(not main._checkpoint_save_blocked and is_instance_valid(roam) and int(roam.active_event.get("instance",-1))==instance and str(roam.active_event.get("site_id",""))==site_id and int(roam.active_event.get("stage",-1))==2 and roam.primary.description=="INSPECTION RECORDED" and roam.last_shelter_site_id==site_id,"actual cold Continue restores exact pending route, last shelter identity and visible recorded marker")
    var start: Vector3 = main.player.global_position
    _check(await _walk(main.player,to-direction*0.55) and main.player.global_position.distance_to(start)>2.4,"actual on-foot movement traverses the separate measured corridor without teleport")
    var blocker: StaticBody3D = _low_blocker(main,from.lerp(to,0.5))
    await _frames(4)
    _check(await _use(main,roam.receiver) and main.incident_card.report_button.get_meta("report_action")=="verify_access_route","real destination USE opens typed verification action")
    main.incident_card.report_button.pressed.emit()
    _check(not roam.active_event.is_empty() and roam.resolved_total==resolved_before and not main.gameplay_session.metrics.processed_events.has(receipt) and roam.feedback.contains("obstructed"),"low physical obstruction on path refuses receipt and leaves retry available")
    _check(main.incident_card.hint_label.text.contains("Do not claim usable access from appearances") and main.incident_card.hint_label.text.contains("No credit yet"),"actual blocked destination shows precise no-false-clearance retry explanation")
    blocker.free()
    await _frames(4)
    main.incident_card.report_button.pressed.emit()
    _check(roam.active_event.is_empty() and roam.resolved_total==resolved_before+1 and main.gameplay_session.metrics.processed_events.has(receipt) and roam.director.budget==1,"clear route retry awards exactly one real audited receipt")
    if main.incident_card.is_open():
        main.incident_card.dismiss()
    await _frames(4)
    _check(not roam.perform_incident_action(main.player,"verify_access_route"),"completed marker cannot grant second receipt")
    _sync_clock(main)
    _check(main._save_gameplay_checkpoint(),"resolved V3 generation saves valid ledger exactly once")
    var resolved_save: Dictionary = Repo.read_save_detail(PATH)
    _check(bool(resolved_save.get("ok",false)) and main._load_gameplay_checkpoint(resolved_save) and main.free_roam_world.resolved_total==resolved_before+1 and main.gameplay_session.metrics.processed_events.has(receipt),"resolved generation replay preserves exact receipt without respawn")
    _freeze_clock(main)
    roam = main.free_roam_world
    if not await _seek_shelter(main):
        _fail("could not schedule another actual shelter inspection for expiry")
        return
    _check(str(roam.active_event["site_id"]) != site_id and roam.last_shelter_site_id==str(roam.active_event["site_id"]),"new seeded shelter event selects a different measured route after intervening generic events and cold restore")
    var expiry_id: int = int(roam.active_event["incident_id"])
    var expired_before: int = roam.expired_total
    var deadline: int = int(roam.active_event["deadline_tick"])
    var before_expiry: Dictionary = main.gameplay_session.metrics.scores.duplicate(true)
    for i in range(760):
        if roam.active_event.is_empty():
            break
        roam._physics_process(0.25)
    _check(roam.tick>=deadline and roam.active_event.is_empty() and roam.expired_total==expired_before+1 and roam.director.budget==1,"actual second shelter event expires and releases single scheduler slot")
    _check(main.gameplay_session.metrics.scores==before_expiry and not main.gameplay_session.metrics.processed_events.has("free_roam:%d:resolved"%expiry_id),"expired inspection grants no reward")
    _sync_clock(main)
    _check(FreeRoam.checkpoint_valid(roam.checkpoint_state(),main.gameplay_session.snapshot()),"resolved/expired V3 combined ledger remains valid")
    main.queue_free()
    await process_frame
    _clean()
    print(("CIVIC_CHAOS_R13_SHELTER_ACCESS_PASS" if failures==0 else "CIVIC_CHAOS_R13_SHELTER_ACCESS_FAIL")+" checks=%d failures=%d" % [count,failures])
    quit(0 if failures==0 else 1)

func _fail(reason: String) -> void:
    _clean()
    push_error(reason)
    quit(1)
