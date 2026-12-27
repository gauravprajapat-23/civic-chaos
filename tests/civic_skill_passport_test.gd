extends SceneTree

const Passport = preload("res://scripts/civic/civic_skill_passport.gd")
const Course = preload("res://scripts/civic/riverfront_pedestrian_crossing.gd")
const Evidence = preload("res://scripts/civic/market_evidence_practice.gd")
var checks: int = 0
var failures: int = 0
var metrics := CivicCityMetrics.new()
var incidents := CivicIncidentManager.new()
var missions := CivicMissionManager.new()

func check(value: bool, label: String) -> void:
    checks += 1
    if not value:
        failures += 1
        push_error(label)

func _init() -> void:
    call_deferred("_run")

func _record(kind: String, prefix: String, suffix: String, reason: String, cause: String, tick: int) -> int:
    var id: int = incidents.create_incident(kind, tick, tick, "fixture")["id"]
    check(incidents.transition(id, CivicIncidentManager.INTERVENTION, tick, "inspect_and_act"), "intervention")
    check(incidents.transition(id, CivicIncidentManager.RESOLVED, tick, cause), "resolution")
    check(metrics.apply_outcome("%s:%d:%s" % [prefix,id,suffix], tick, {"trust": 1}, reason), "receipt")
    return id

func _row(report: Dictionary, id: String) -> Dictionary:
    for row in report.get("skills", []):
        if row["id"] == id:
            return row
    return {}

func _run() -> void:
    var empty := Passport.overview(metrics, incidents, missions)
    check(empty["practiced"] == 0 and empty["total"] == 13, "initial empty")
    check(Passport.overview(null, incidents, missions).is_empty(), "missing ledger")
    check(Passport.overview(metrics, null, missions).is_empty(), "missing incident manager")
    for i in range(8):
        _record("free_roam_civic_litter","free_roam","resolved","physical_civic_intervention","object_placed_in_safe_destination",i+1)
    var result := Passport.overview(metrics, incidents, missions)
    check(result["practiced"] == 1 and _row(result,"clean_space")["verified_actions"] == 8, "farming cannot advance unique skill total")
    check(_row(result,"clean_space")["contexts"] == ["Free Roam"], "no inferred site variants")
    _record("free_roam_fallen_public_sign","free_roam","resolved","physical_civic_intervention","object_placed_in_safe_destination",9)
    _record("free_roam_misplaced_safety_cone","free_roam","resolved","physical_civic_intervention","object_placed_in_safe_destination",10)
    _record("free_roam_shelter_access_inspection","free_roam","resolved","verified_shelter_access","two_inspection_points_route_clear",11)
    result = Passport.overview(metrics, incidents, missions)
    check(result["practiced"] == 4, "four distinct roam skills")
    _record("free_roam_shelter_access_inspection","free_roam","resolved","verified_shelter_access","incident_cleared_without_player_reward",12)
    _record("free_roam_fallen_public_sign","free_roam","resolved","wrong_reason","object_placed_in_safe_destination",13)
    check(metrics.apply_outcome("free_roam:9999:resolved",14,{"trust":1},"physical_civic_intervention"),"fabricated orphan")
    result = Passport.overview(metrics, incidents, missions)
    check(_row(result,"public_sign")["verified_actions"] == 1 and _row(result,"shelter_access")["verified_actions"] == 1,"reject expiry, reason mismatch and orphan receipt")
    var story_id := _record("blocked_sidewalk","incident","cleared","footpath_reopened","world_obstruction_removed",15)
    check(not _row(Passport.overview(metrics,incidents,missions),"footpath")["demonstrated"],"story not claimed")
    check(missions.register_mission({"id":"market_footpath_intro","reward":50,"objectives":[{"event":"path_cleared","target":1}]}),"story fixture register")
    check(missions.start("market_footpath_intro"),"story fixture start")
    check(missions.record_event("market_footpath_intro","path_cleared"),"story fixture objective")
    check(missions.claim_reward("market_footpath_intro") == 50,"story fixture claim")
    check(_row(Passport.overview(metrics,incidents,missions),"footpath")["demonstrated"],"story complete with actual reward")
    check(metrics.apply_outcome("riverfront_habits:waited_turn",16,{"trust":5},"station_mall_queue_respected"), "real habit ID")
    check(metrics.apply_outcome("riverfront_habits:recycled_can",16,{"trust":5},"wrong_reason"),"wrong habit reason")
    result = Passport.overview(metrics,incidents,missions)
    check(result["practiced"] == 6 and not _row(result,"sort_waste")["demonstrated"],"local receipt/reason match")
    check(_row(result,"queue")["last_game_effect"]["trust"] == 5,"actual receipt delta")
    var before_metrics := metrics.snapshot()
    var before_incidents := incidents.snapshot()
    var before_missions := missions.snapshot()
    check(Passport.overview(metrics,incidents,missions) == result,"deterministic repeated view")
    check(metrics.snapshot()==before_metrics and incidents.snapshot()==before_incidents and missions.snapshot()==before_missions,"read only invariants")
    result["skills"][0]["demonstrated"] = false
    check(_row(Passport.overview(metrics,incidents,missions),"footpath")["demonstrated"],"view data cannot modify ledger")
    var old_metrics := CivicCityMetrics.new()
    var old_incidents := CivicIncidentManager.from_json(incidents.to_json())
    check(old_metrics.restore(before_metrics),"restore ledger")
    check(Passport.overview(old_metrics,old_incidents,missions)==Passport.overview(metrics,incidents,missions),"restore parity")
    metrics.history.append(metrics.history[-2].duplicate(true))
    check(not _row(Passport.overview(metrics,incidents,missions),"queue")["demonstrated"],"duplicate receipt invalidates evidence")
    metrics.history.pop_back()
    incidents.event_log.append({"incident_id":story_id,"event":"resolved","tick":15,"cause":"world_obstruction_removed"})
    check(not _row(Passport.overview(metrics,incidents,missions),"footpath")["demonstrated"],"duplicate resolution invalidates evidence")
    check(Passport.overview(metrics,incidents,missions)["note"].contains("In-game practice"),"honest framing")
    var crossing := CivicCityMetrics.new()
    var practice := Passport.overview(crossing,incidents,missions)
    check(not _row(practice,"pedestrian_crossing")["demonstrated"],"unearned walking practice stays hidden")
    check(crossing.apply_outcome(Course.NORTHBOUND_RECEIPT,100,{"safety":Course.SAFE_CROSSING_SCORE},Course.NORTHBOUND_REASON),"northbound exact receipt")
    var north := Passport.overview(crossing,incidents,missions)
    check(north["practiced"] == 1 and _row(north,"pedestrian_crossing")["verified_actions"] == 1,"northbound is a single category")
    check(not _row(north,"zebra_yield")["demonstrated"],"walking does not credit driver yielding")
    check(crossing.apply_outcome(Course.SOUTHBOUND_RECEIPT,101,{"safety":Course.SAFE_CROSSING_SCORE},Course.SOUTHBOUND_REASON),"southbound exact receipt")
    var both := Passport.overview(crossing,incidents,missions)
    check(both["practiced"] == 1 and _row(both,"pedestrian_crossing")["verified_actions"] == 2,"both directions count once for category")
    check(_row(both,"pedestrian_crossing")["contexts"] == ["Riverfront northbound crossing","Riverfront southbound crossing"],"actual direction evidence only")
    check(not crossing.apply_outcome(Course.NORTHBOUND_RECEIPT,102,{"safety":5},Course.NORTHBOUND_REASON),"direction cannot award twice")
    check(Passport.overview(crossing,incidents,missions) == both,"duplicate replay cannot advance passport")
    var invalid := CivicCityMetrics.new()
    check(invalid.apply_outcome(Course.NORTHBOUND_RECEIPT,100,{"safety":5},Course.SOUTHBOUND_REASON),"mismatched direction fixture")
    check(not _row(Passport.overview(invalid,incidents,missions),"pedestrian_crossing")["demonstrated"],"wrong receipt reason rejected")
    var restored := CivicCityMetrics.new()
    check(restored.restore(crossing.snapshot()) and Passport.overview(restored,incidents,missions) == both,"actual crossing receipt restore parity")
    check(_row(both,"pedestrian_crossing")["last_game_effect"]["safety"] == Course.SAFE_CROSSING_SCORE,"last crossing effect only, not accumulated")
    var clamped := CivicCityMetrics.new()
    clamped.scores["safety"] = CivicCityMetrics.MAX_SCORE
    check(clamped.apply_outcome(Course.NORTHBOUND_RECEIPT,100,{"safety":5},Course.NORTHBOUND_REASON),"verified crossing at score ceiling")
    var cap := _row(Passport.overview(clamped,incidents,missions),"pedestrian_crossing")
    check(cap["demonstrated"] and cap["last_game_effect"]["safety"] == 0,"clamp zero not fake positive effect")
    var malformed := CivicCityMetrics.new()
    check(malformed.apply_outcome(Course.NORTHBOUND_RECEIPT,100,{"safety":5},Course.NORTHBOUND_REASON),"malformed feedback fixture starts with receipt")
    malformed.history[0]["applied"]["safety"] = "5"
    var bad := _row(Passport.overview(malformed,incidents,missions),"pedestrian_crossing")
    check(bad["last_game_effect"].is_empty(),"malformed delta unavailable, not zero or bonus")
    check(_row(Passport.overview(crossing,incidents,missions),"pedestrian_crossing")["last_game_effect"]["safety"] == 5,"repeated review never changes audited effect")
    var prior_footpath := Passport.overview(old_metrics,old_incidents,missions)
    check(_row(prior_footpath,"footpath")["demonstrated"],"existing story footpath credited")
    check(old_metrics.apply_outcome(Evidence.RECEIPTS[0],105,{"trust":Evidence.VERIFIED_TRUST},Evidence.REASONS[0]),"verified near comparison")
    check(old_metrics.apply_outcome(Evidence.RECEIPTS[1],106,{"trust":Evidence.VERIFIED_TRUST},Evidence.REASONS[1]),"verified far comparison")
    var compared := Passport.overview(old_metrics,old_incidents,missions)
    check(compared["practiced"] == prior_footpath["practiced"] and compared["total"] == 13,"near/far share prior footpath category")
    check(_row(compared,"footpath")["verified_actions"] == 3 and _row(compared,"footpath")["contexts"] == ["Story mission","Market evidence comparison (near)","Market evidence comparison (far)"],"exact comparison contexts retained")
    check(_row(compared,"footpath")["last_game_effect"]["trust"] == Evidence.VERIFIED_TRUST,"last observed comparison not cumulative")
    check(_row(compared,"shelter_access") == _row(prior_footpath,"shelter_access"),"no shelter overlap")
    var comparison_only := CivicCityMetrics.new()
    check(comparison_only.apply_outcome(Evidence.RECEIPTS[0],100,{"trust":5},Evidence.REASONS[1]),"wrong comparison reason fixture")
    check(Passport.overview(comparison_only,incidents,missions)["practiced"] == 0,"mismatched near/far rejected")
    check(comparison_only.apply_outcome(Evidence.RECEIPTS[1],101,{"trust":5},Evidence.REASONS[1]),"only far verified standalone receipt")
    var standalone := Passport.overview(comparison_only,incidents,missions)
    check(standalone["practiced"] == 1 and _row(standalone,"footpath")["verified_actions"] == 1 and _row(standalone,"footpath")["contexts"] == ["Market evidence comparison (far)"],"only actual comparison credited once")
    check(not comparison_only.apply_outcome(Evidence.RECEIPTS[1],102,{"trust":5},Evidence.REASONS[1]),"actual receipt replay blocked")
    check(Passport.overview(comparison_only,incidents,missions) == standalone,"replayed comparison cannot inflate skill")
    print("CIVIC_SKILL_PASSPORT: %d checks, %d failures" % [checks,failures])
    if failures == 0:
        print("CIVIC_CHAOS_CIVIC_SKILL_PASSPORT_PASS")
    quit(1 if failures else 0)
