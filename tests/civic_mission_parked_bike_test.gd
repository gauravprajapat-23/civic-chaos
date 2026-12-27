extends SceneTree
## Actual civic mission actors must respect the new full-length parked-bike
## solid while non-solid report markers never become responder road barriers.
const Bike=preload("res://scripts/world/rideable_bike.gd")
const Builder=preload("res://scripts/world/junction_builder.gd")
const Session=preload("res://scripts/civic/gameplay_session.gd")
const Wrong=preload("res://scripts/civic/wrong_way_live_mission.gd")
const Parking=preload("res://scripts/civic/illegal_parking_mission.gd")
const Responder=preload("res://scripts/civic/call_service_response.gd")
var failures:=0
var checks:=0

func _initialize()->void:
    call_deferred("_run")

func check(ok:bool,msg:String)->void:
    checks+=1
    if not ok:
        failures+=1
        push_error(msg)

func frames(n:int)->void:
    for i in range(n):
        await physics_frame

func floor_in(stage:Node3D)->void:
    var b:=StaticBody3D.new()
    b.name="TerrainGround"
    b.collision_layer=1
    b.collision_mask=0
    b.position.y=-0.25
    var c:=CollisionShape3D.new()
    c.name="CollisionShape3D"
    var s:=BoxShape3D.new()
    s.size=Vector3(180,0.5,180)
    c.shape=s
    b.add_child(c)
    stage.add_child(b)

func marker_at(stage:Node3D,at:Vector3)->StaticBody3D:
    var b:=StaticBody3D.new()
    b.collision_layer=16
    b.collision_mask=0
    b.position=at+Vector3.UP*0.76
    var c:=CollisionShape3D.new()
    var s:=BoxShape3D.new()
    s.size=Vector3(0.5,1.2,0.5)
    c.shape=s
    b.add_child(c)
    stage.add_child(b)
    return b

func _wrong_way()->void:
    var stage:=Node3D.new()
    root.add_child(stage)
    floor_in(stage)
    var player:=Node3D.new()
    player.position=Vector3(15,0,15)
    stage.add_child(player)
    var civic:=Session.new()
    stage.add_child(civic)
    check(civic.configure(stage,player),"Wrong-way civic session configured")
    var mission:=Wrong.new()
    stage.add_child(mission)
    var configured:=mission.configure(stage,player,Builder.make_city_graph(),civic)
    check(configured,"Actual wrong-way mission stages actors")
    if not configured:
        stage.queue_free()
        await frames(2)
        return
    mission.set_physics_process(false)
    await frames(4)
    check(mission._marshal_roadside_clear(),"Empty marshal worksite genuinely clear")
    var bike:=Bike.new()
    bike.position=mission.offender.to_global(Vector3(1.43,0,0))
    bike.rotation.y=mission.offender.global_rotation.y
    stage.add_child(bike)
    await frames(4)
    check(not mission._marshal_roadside_clear(),"Parked full-length motorcycle beside offender blocks marshal worksite")
    bike.position=Vector3(35,0,25)
    await frames(4)
    check(mission._marshal_roadside_clear(),"Marshal worksite reopens when bike is removed")
    # Authorize through the existing incident transition path, not an invented reward.
    var report_ok:=civic.incidents.transition(mission.incident_id,CivicIncidentManager.ESCALATED,mission.tick,"test_report")
    var intervention_ok:=civic.incidents.transition(mission.incident_id,CivicIncidentManager.INTERVENTION,mission.tick,"test_marshal")
    mission.reported_tick=mission.tick
    mission.intervention_tick=mission.tick
    check(report_ok and intervention_ok and mission._start_tow_convoy(),"Authorized tow convoy starts normally")
    await frames(4)
    check(mission._tow_service_worksite_clear(),"Initial tow service worksite genuinely clear")
    bike.position=mission.offender.to_global(Vector3(1.43,0,0))
    bike.rotation.y=mission.offender.global_rotation.y
    await frames(4)
    check(not mission._tow_service_worksite_clear(),"Parked motorcycle blocks stationary tow-service worksite")
    check(not mission.blocker_removed and not mission.tow_completed,"Physical worksite probe cannot award or complete recovery")
    stage.queue_free()
    await frames(3)

func _parking()->void:
    var stage:=Node3D.new()
    root.add_child(stage)
    floor_in(stage)
    var player:=Node3D.new()
    player.position=Parking.OWNER_START+Vector3(0,0,1.8)
    stage.add_child(player)
    var civic:=Session.new()
    stage.add_child(civic)
    check(civic.configure(stage,player),"Parking civic session configured")
    var mission:=Parking.new()
    stage.add_child(mission)
    var config:=mission.configure(stage,player,civic)
    check(config,"Actual illegal parking mission stages actors")
    if not config:
        stage.queue_free()
        await frames(2)
        return
    mission.set_physics_process(false)
    var bike:=Bike.new()
    bike.position=Parking.WALK_START+Vector3(2.2,0,0)
    bike.rotation.y=PI*0.5
    stage.add_child(bike)
    await frames(3)
    check(not mission._pedestrian_path_clear(Parking.WALK_START,Parking.WALK_START+Vector3(1.7,0,0)),
        "Actual witness sweep cannot pass through a parked motorcycle")
    for i in range(130):
        mission._advance_witness(1.0/60.0)
        await physics_frame
    check(mission.witness.position.x<Parking.WALK_START.x+0.65,
        "Real moving witness stops before parked motorcycle")
    check(not mission.observed_blockage,"Unrelated motorcycle cannot satisfy authored illegal-car evidence")
    bike.position=Vector3(35,0,25)
    await frames(3)
    for i in range(260):
        mission._advance_witness(1.0/60.0)
        await physics_frame
        if mission.observed_blockage:
            break
    check(mission.observed_blockage and mission.perform_incident_action(player,"inspect") and mission.perform_incident_action(player,"request_owner"),
        "Witness resumes to actual illegal car and owner interaction authorizes relocation")
    # Same point used by the original physical service-route obstruction fixture.
    bike.position=Vector3(24,0,-7.5)
    bike.rotation.y=0.0
    await frames(3)
    mission.set_physics_process(true)
    await frames(370)
    var held_at:=mission.parked_vehicle.position
    check(not mission.relocation_complete and not mission.finished and held_at.z>=-5.9,
        "Owner car cannot relocate through parked motorcycle")
    check(not civic.metrics.processed_events.has("parking:%d:reopened"%mission.incident_id),
        "Blocked relocation cannot award reputation")
    bike.position=Vector3(35,0,25)
    await frames(3)
    for i in range(300):
        await physics_frame
        if mission.parked_vehicle.position.z<held_at.z-0.7:
            break
    check(mission.parked_vehicle.position.z<held_at.z-0.7,
        "Actual owner car resumes legal relocation when parked bike clears")
    stage.queue_free()
    await frames(3)

func _responder()->void:
    var stage:=Node3D.new()
    root.add_child(stage)
    floor_in(stage)
    var graph:=Builder.make_city_graph()
    var spawner:=CivicTrafficSpawner.new()
    stage.add_child(spawner)
    check(spawner.configure(graph,777,true),"Responder binds configured city traffic")
    var signals:=CivicTrafficSignalController.new(12.0,3.0,2.0)
    signals.enable_single_approach_mode()
    spawner.configure_intersection(signals,CivicIntersectionReservations.new())
    var response:=Responder.new()
    stage.add_child(response)
    var configured:=response.configure(graph,50042,"fallen_public_sign",Vector3(9,0,-29))
    check(configured and response.configure_traffic(spawner),"Actual municipal service route starts")
    if not configured:
        stage.queue_free()
        await frames(3)
        return
    await frames(12)
    var initial:=response.position
    var marker:=marker_at(stage,initial)
    await frames(16)
    check(response.position.distance_to(initial)>0.20,
        "Actual moving municipal van is not held by an interaction-only marker")
    # Keep the marker so spawn placement can deliberately avoid visual overlap.
    response.set_physics_process(false)
    marker.position=Vector3(25,0.76,25)
    await frames(3)
    check(not response._space_clear(Vector3(25,0,25),true),"Spawn placement still avoids overlapping an existing interaction marker")
    var bike:=Bike.new()
    bike.position=response.position+Vector3(0,0,2.12)
    stage.add_child(bike)
    await frames(3)
    check(not response._space_clear(response.position),
        "Responder clearance recognizes full rear/front bike envelope beyond USE box")
    bike.position=Vector3(35,0,25)
    await frames(3)
    check(response._space_clear(response.position),"Responder clearance releases when motorcycle moves away")
    stage.queue_free()
    await frames(3)

func _run()->void:
    await _wrong_way()
    await _parking()
    await _responder()
    if failures==0:
        print("CIVIC_CHAOS_CIVIC_MISSION_PARKED_BIKE_PASS checks=%d failures=0"%checks)
    else:
        print("Civic mission parked bike checks=%d failures=%d"%[checks,failures])
    quit(0 if failures==0 else 1)
