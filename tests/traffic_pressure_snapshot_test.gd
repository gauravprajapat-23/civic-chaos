extends SceneTree
## Actual authored graph, physical spawned vehicles, public admission and
## exact seeded save/decision traces. Counts only real calls to original
## queue_pressure; never fakes fleet counts or skips safety checks.
const Builder=preload("res://scripts/world/junction_builder.gd")
class CountingSpawner extends CivicTrafficSpawner:
    var pressure_scans: int=0
    func queue_pressure() -> Dictionary:
        pressure_scans += 1
        return super.queue_pressure()
var checks:int=0
var failures:int=0
var observe:bool="--observe-baseline" in OS.get_cmdline_user_args()
func _initialize()->void: call_deferred("_run")
func check(ok:bool,label:String)->void:
    checks+=1
    if not ok:
        failures+=1
        push_error(label)
func _run()->void:
    var all_traces:Array[String]=[]
    for city in [true,false]:
        var spawner:=CountingSpawner.new()
        spawner.maximum_active=20
        spawner.spawn_interval_ticks=15
        root.add_child(spawner)
        var graph:CivicRoadGraph=Builder.make_city_graph() if city else Builder.make_test_graph()
        check(spawner.configure(graph,433,true if city else false),"actual authored graph configured")
        var scan_total:int=0
        var max_scan:int=0
        var tick_scan_counts:Dictionary={}
        var timings:Array[int]=[]
        var trace:Array[String]=[]
        var service:CivicVehicleAgent
        # Use actual scene instantiation and movement on the existing
        # authored graph. All traffic physics and observations still run.
        for tick in range(1,421):
            await physics_frame
            if city and tick==160 and not spawner.active_vehicles.is_empty():
                service=CivicVehicleAgent.new()
                service.active=true
                service.route=spawner.active_vehicles[0].route.duplicate()
                spawner.set_central_service_priority(service)
            if city and tick==200:
                spawner.clear_central_service_priority(service)
                if is_instance_valid(service): service.free()
            if city and tick==220 and not spawner.active_vehicles.is_empty():
                var followers:Array[CivicVehicleAgent]=[spawner.active_vehicles[0]]
                check(spawner.start_central_recovery(followers,300),"actual post-tow follower admission hold")
            if city and tick==250:
                spawner.clear_central_recovery()
            if tick==260:
                check(spawner.request_marshal_metering(20),"actual authorized admission meter")
            if tick==290:
                spawner.clear_marshal_metering()
            if tick==300 or tick==330:
                for car in spawner.active_vehicles:
                    car.stop_requested=tick==300
            var old_scans:int=spawner.pressure_scans
            var start:=Time.get_ticks_usec()
            spawner.advance_fixed(tick,.05)
            timings.append(Time.get_ticks_usec()-start)
            var scans:int=spawner.pressure_scans-old_scans
            scan_total+=scans
            max_scan=maxi(max_scan,scans)
            tick_scan_counts[scans]=int(tick_scan_counts.get(scans,0))+1
            if not observe:
                check(scans>=1 and scans<=2,"one tick pressure plus at most fresh public spawn snapshot")
            var snap:Dictionary=spawner.snapshot()
            trace.append(JSON.stringify({"state":snap,"pressure":spawner.queue_pressure(),
                "admission":spawner.city_admission_blocked(),"drain":spawner._city_drain_until_tick}, "", true, true))
        check(spawner.spawned_total>0,"actual live authored routes spawned traffic")
        var fingerprint: String="\n".join(trace).sha256_text()
        all_traces.append(fingerprint)
        timings.sort()
        print("CIVIC_TRAFFIC_PRESSURE_CENSUS ",JSON.stringify({"city":city,"ticks":420,
            "pressure_scans":scan_total,"max_scans":max_scan,"histogram":tick_scan_counts,
            "trace":fingerprint,"spawned":spawner.spawned_total,"completed":spawner.completed_total,
            "rejected":spawner.rejected_total,"active":spawner.active_vehicles.size(),
            "median_method_us":timings[floori(timings.size()*0.5)]}))
        # No stale state can cross a prepared transaction boundary.
        var checkpoint:Dictionary=spawner.snapshot()
        check(not spawner.active_vehicles.is_empty(),"actual fleet for save/restore boundary")
        var static_ok: bool=spawner.can_restore(checkpoint)
        var prepared: bool=spawner.prepare_restore(checkpoint)
        print("CIVIC_TRAFFIC_RESTORE_CENSUS ",JSON.stringify({"city":city,"static":static_ok,"prepared":prepared}))
        # The exact baseline city succeeds; dense legacy snapshot may be
        # valid statically but blocked during physical staging. Preserve its
        # safe rejection and existing generation instead of faking success.
        if city: check(prepared,"actual city checkpoint preparation accepted")
        else: check(not prepared,"original densely occupied legacy staging rejects")
        if prepared:
            var prepared_scans:int=spawner.pressure_scans
            var prepared_tick:int=spawner.current_tick
            spawner.advance_fixed(prepared_tick+1,.05)
            check(spawner.pressure_scans==prepared_scans and spawner.current_tick==prepared_tick,"no observations or movement while transaction prepared")
            spawner.abort_restore()
            check(not spawner.restore_prepared() and spawner.snapshot()==checkpoint,"actual abort restores exact traffic state")
            await physics_frame
            var fresh:=spawner.pressure_scans
            spawner.advance_fixed(prepared_tick+1,.05)
            check(spawner.pressure_scans>fresh and spawner.current_tick==prepared_tick+1,"next accepted tick measures fresh fleet")
        else:
            check(not spawner.restore_prepared() and spawner.snapshot()==checkpoint,"failed actual staging preserves generation, RNG and all live state")
        # Public API must never use a previously sampled local tick.
        var prior_scan:=spawner.pressure_scans
        var pressure:Dictionary=spawner.queue_pressure()
        check(spawner.pressure_scans==prior_scan+1 and pressure["active"]==spawner.active_vehicles.size(),"external pressure always recomputes")
        if city:
            var direct_before:=spawner.pressure_scans
            spawner.current_tick=maxi(spawner.current_tick,spawner._city_drain_until_tick)
            for car in spawner.active_vehicles: car.speed_mps=4.0
            check(not spawner.city_admission_blocked() and spawner.pressure_scans==direct_before+1,"external admission refreshes current moving fleet")
            # Real service hold must not consume RNG/rejections or observe
            # a stale earlier pressure/meter decision.
            var municipal:=CivicVehicleAgent.new()
            municipal.active=true
            municipal.route=spawner.active_vehicles[0].route.duplicate()
            spawner.set_central_service_priority(municipal)
            var rng_before:int=spawner.rng.state
            var reject_before:int=spawner.rejected_total
            check(spawner.city_admission_blocked() and not spawner.try_spawn()
                and spawner.rng.state==rng_before and spawner.rejected_total==reject_before,"explicit service admission guard unchanged")
            spawner.clear_central_service_priority(municipal)
            municipal.free()
        spawner.free()
        await physics_frame
    check(all_traces.size()==2 and all_traces[0]!=all_traces[1],"city and legacy actual seeded traces distinct")
    if failures==0:
        if observe: print("CIVIC_TRAFFIC_PRESSURE_BASELINE_OBSERVATION checks=%d failures=0"%checks)
        else: print("CIVIC_CHAOS_TRAFFIC_PRESSURE_SNAPSHOT_PASS checks=%d failures=0"%checks)
    else: print("CIVIC_TRAFFIC_PRESSURE_FAIL checks=%d failures=%d"%[checks,failures])
    quit(0 if failures==0 else 1)
