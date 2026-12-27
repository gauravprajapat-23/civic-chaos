extends SceneTree

const Passport = preload("res://scripts/civic/civic_skill_passport.gd")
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
    check(empty["practiced"] == 0 and empty["total"] == 12, "initial empty")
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
    print("CIVIC_SKILL_PASSPORT: %d checks, %d failures" % [checks,failures])
    if failures == 0:
        print("CIVIC_CHAOS_CIVIC_SKILL_PASSPORT_PASS")
    quit(1 if failures else 0)
