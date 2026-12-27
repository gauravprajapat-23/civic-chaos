extends SceneTree
## Free Roam's actual site selector must see full parked-bike geometry while
## retaining the intentional overlap rule for an existing USE target.
const Bike=preload("res://scripts/world/rideable_bike.gd")
const FreeRoam=preload("res://scripts/civic/free_roam_events.gd")
const Session=preload("res://scripts/civic/gameplay_session.gd")
const Challenges=preload("res://scripts/civic/free_roam_challenges.gd")
var count:=0
var failures:=0

func _initialize()->void:
    call_deferred("_run")

func check(ok:bool,label:String)->void:
    count+=1
    if not ok:
        failures+=1
        push_error(label)

func frames(n:int)->void:
    for i in range(n):
        await physics_frame

func place_full_wheel_near(bike:CivicRideableBike,site:Dictionary,key:String)->void:
    var point:Vector3=site[key]
    var other:Vector3=site["destination" if key=="source" else "source"]
    var away:Vector3=(point-other)
    away.y=0.0
    away=away.normalized()
    bike.position=point+away*1.98
    bike.rotation.y=atan2(-away.x,-away.z)

func _run()->void:
    var stage:=Node3D.new()
    root.add_child(stage)
    var player:=Node3D.new()
    player.position=Vector3(60,0,60)
    stage.add_child(player)
    var civic:=Session.new()
    stage.add_child(civic)
    civic.set_physics_process(false)
    check(civic.configure(stage,player),"Actual free roam civic session configured")
    var roam:=FreeRoam.new()
    stage.add_child(roam)
    roam.set_physics_process(false)
    check(roam.configure(player,civic),"Actual free roam director configured")
    var bike:=Bike.new()
    bike.position=Vector3(55,0,55)
    stage.add_child(bike)
    await frames(4)
    for site_id in Challenges.site_names():
        var site:=Challenges.site(site_id)
        check(roam._site_is_safe(site_id),"Empty authored site clear: "+site_id)
        for key in ["source","destination"]:
            place_full_wheel_near(bike,site,key)
            await frames(3)
            check(not roam._site_is_safe(site_id),"Full bike wheel blocks "+site_id+" "+key+" beyond old USE shape")
        bike.position=Vector3(55,0,55)
        await frames(3)
        check(roam._site_is_safe(site_id),"Site becomes available once parked bike moves: "+site_id)
    var first:=Challenges.choose_site(1,"",Callable(roam,"_site_is_safe"))
    check(not first.is_empty(),"Actual first director site determined from clear candidates")
    if first.is_empty():
        stage.queue_free()
        quit(1)
        return
    var marker:=StaticBody3D.new()
    marker.collision_layer=16
    marker.collision_mask=0
    marker.position=Challenges.site(first)["source"]+Vector3.UP*1.0
    var collision:=CollisionShape3D.new()
    var shape:=BoxShape3D.new()
    shape.size=Vector3(0.5,1.0,0.5)
    collision.shape=shape
    marker.add_child(collision)
    stage.add_child(marker)
    await frames(3)
    check(not roam._site_is_safe(first),"Site placement still avoids overlapping an existing interaction target")
    marker.queue_free()
    await frames(3)
    check(roam._site_is_safe(first),"Removing interaction marker frees site")
    place_full_wheel_near(bike,Challenges.site(first),"source")
    await frames(3)
    for i in range(100):
        roam._physics_process(0.25)
        await physics_frame
        if not roam.active_event.is_empty():
            break
    check(not roam.active_event.is_empty(),"Actual director starts a real event despite one occupied site")
    if not roam.active_event.is_empty():
        check(str(roam.active_event["site_id"])!=first,"Actual event never spawns its evidence through full parked bike")
        check(roam.primary!=null and roam.receiver!=null,"Safe alternate event has two physical interaction targets")
        check(roam.resolved_total==0,"Choosing safe site does not award any completion")
    stage.queue_free()
    await frames(2)
    if failures==0:
        print("CIVIC_CHAOS_FREE_ROAM_PARKED_BIKE_SITE_PASS checks=%d failures=0"%count)
    else:
        print("Free roam parked-bike site checks=%d failures=%d"%[count,failures])
    quit(0 if failures==0 else 1)
