extends SceneTree
const Campaign = preload("res://scripts/civic/district_campaign.gd")
const Passport = preload("res://scripts/civic/civic_skill_passport.gd")
const Course = preload("res://scripts/civic/riverfront_pedestrian_crossing.gd")
const Evidence = preload("res://scripts/civic/market_evidence_practice.gd")
const Sorting = preload("res://scripts/civic/riverfront_sorting_practice.gd")
const QueuePractice = preload("res://scripts/civic/station_mall_queue_practice.gd")
const Finale = preload("res://scripts/ui/district_finale.gd")
var checks := 0
var failures := 0

func _initialize() -> void:
    call_deferred("_run")

func check(ok: bool, label: String) -> void:
    checks += 1
    if not ok:
        failures += 1
        push_error(label)

func _run() -> void:
    var incidents := CivicIncidentManager.new()
    var metrics := CivicCityMetrics.new()
    var missions := CivicMissionManager.new()
    var ids: Array[int] = []
    for i in range(Passport.STORY.size()):
        var row: Array = Passport.STORY[i]
        var tick: int = 10 + i * 10
        var id: int = incidents.create_incident(row[2],700+i,tick-2,"real_story_fixture")["id"]
        ids.append(id)
        check(incidents.transition(id,CivicIncidentManager.INTERVENTION,tick-1,"verified_action"),"story intervention")
        check(incidents.transition(id,CivicIncidentManager.RESOLVED,tick,row[4]),"story resolution")
        check(missions.register_mission({"id":row[5],"reward":50,"objectives":[{"event":"verified","target":1}]}),"register")
        check(missions.start(row[5]),"start")
        check(missions.record_event(row[5],"verified"),"complete")
        check(missions.claim_reward(row[5])==50,"claim")
        check(metrics.apply_outcome("%s:%d:%s" % [row[0],id,row[1]],tick,{"trust":1},row[3]),"receipt")
    var civic := {"finished":true,"incident_id":ids[0],"metrics":metrics.snapshot(),"missions":missions.snapshot(),"incidents":incidents.snapshot()}
    var traffic := {"finished":true,"incident_id":ids[1]}
    var parking := {"finished":true,"incident_id":ids[2]}
    var cleanup := {"finished":true,"incident_id":ids[3]}
    var evidence_before: Dictionary = civic.duplicate(true)
    var report := Campaign.scorecard(civic,traffic,parking,cleanup)
    check(report.get("skill_passport",{}).get("practiced")==4, "authoritative story report")
    check(report.get("reward_total")==200 and report.get("mission_count")==4, "score contract")
    check(civic == evidence_before,"read only report")
    var finale := Finale.new() as CivicDistrictFinale
    root.add_child(finale)
    await process_frame
    check(not finale.present(report),"locked finale cannot present")
    finale.set_unlocked(true)
    check(finale.present(report),"open actual finale")
    check(finale.passport_summary.visible and finale.passport_summary.text.contains("4 / 13"),"visible practice counter")
    check(finale.passport_details.visible and finale.passport_details.text.contains("Practiced • Keep footpaths clear"),"actual practiced skill visible")
    check(finale.passport_details.text.contains("Try next • Wait your turn"),"unpracticed visible")
    check(finale.passport_details.text.contains("In-game practice only"),"honest educational framing")
    check(finale.passport_details.text.contains("Recorded in: Story mission") and finale.passport_details.text.contains("Last in-game score effect: Trust +1"),"actual story context and applied delta visible")
    var selected := {"count":0}
    finale.continue_selected.connect(func(): selected["count"] += 1)
    finale.continue_button.pressed.emit()
    check(selected["count"] == 1,"original action still works")
    finale.dismiss()
    check(not finale.is_open() and finale.review_button.visible,"review button still works")
    check(metrics.apply_outcome("riverfront_habits:waited_turn",50,{"trust":5},"station_mall_queue_respected"),"new practice")
    civic["metrics"] = metrics.snapshot()
    var reviewed := Campaign.scorecard(civic,traffic,parking,cleanup)
    check(finale.present(reviewed),"reopen updated scorecard")
    check(finale.passport_summary.text.contains("5 / 13") and finale.passport_details.text.contains("Practiced • Wait your turn"),"refresh not stale")
    finale.dismiss()
    check(metrics.apply_outcome(Course.NORTHBOUND_RECEIPT,60,{"safety":Course.SAFE_CROSSING_SCORE},Course.NORTHBOUND_REASON),"walking north")
    check(metrics.apply_outcome(Course.SOUTHBOUND_RECEIPT,61,{"safety":Course.SAFE_CROSSING_SCORE},Course.SOUTHBOUND_REASON),"walking south")
    civic["metrics"] = metrics.snapshot()
    var walking := Campaign.scorecard(civic,traffic,parking,cleanup)
    check(finale.present(walking),"open report with both walks")
    check(finale.passport_summary.text.contains("6 / 13") and finale.passport_details.text.contains("Practiced • Cross safely on foot"),"one visible walking category for two directions")
    check(finale.passport_details.text.contains("Try next • Give pedestrians space"),"separate driver courtesy remains unearned")
    check(finale.passport_details.text.contains("Riverfront northbound crossing • Riverfront southbound crossing"),"verified directions visible without guessing")
    check(finale.passport_details.text.contains("Last in-game score effect: Safety +5") and not finale.passport_details.text.contains("Safety +10"),"single last observed crossing delta not two accumulated grants")
    check(finale._passport_effect_text({"safety":0,"efficiency":0,"trust":0,"cooperation":0}).ends_with("no change"),"zero explicit neutral feedback")
    check(finale._passport_effect_text({"safety":5}).ends_with("unavailable"),"missing feedback not neutral or fabricated")
    check(finale._passport_effect_text({"safety":"5","efficiency":0,"trust":0,"cooperation":0}).ends_with("unavailable"),"invalid feedback cannot invent score")
    finale.dismiss()
    check(metrics.apply_outcome(Evidence.RECEIPTS[0],70,{"trust":Evidence.VERIFIED_TRUST},Evidence.REASONS[0]),"actual near comparison receipt")
    check(metrics.apply_outcome(Evidence.RECEIPTS[1],71,{"trust":Evidence.VERIFIED_TRUST},Evidence.REASONS[1]),"actual far comparison receipt")
    civic["metrics"] = metrics.snapshot()
    var comparisons := Campaign.scorecard(civic,traffic,parking,cleanup)
    check(finale.present(comparisons),"open comparison debrief")
    check(finale.passport_summary.text.contains("6 / 13"),"comparison does not inflate prior footpath completion")
    check(finale.passport_details.text.contains("Story mission • Market evidence comparison (near) • Market evidence comparison (far)"),"both actual comparison contexts visible")
    check(finale.passport_details.text.contains("report actual walking-route obstruction and leave safely stored items alone"),"meaningful discrimination practice tip")
    check(finale.passport_details.text.contains("Last in-game score effect: Trust +5") and not finale.passport_details.text.contains("Trust +10"),"latest comparison delta only")
    check(finale.passport_details.text.contains("Try next • Check walking access"),"shelter remains separately unearned")
    finale.dismiss()
    check(metrics.apply_outcome(Sorting.ORIGINAL_CAN,80,{"trust":6,"cooperation":8},"riverfront_can_sorted"),"original can history")
    check(metrics.apply_outcome(Sorting.RECEIPT,81,{"trust":4,"cooperation":4},Sorting.REASON),"new material comparison")
    civic["metrics"] = metrics.snapshot()
    check(finale.present(Campaign.scorecard(civic,traffic,parking,cleanup)),"open real sorting debrief")
    check(finale.passport_summary.text.contains("7 / 13"),"two observed sort receipts share one category")
    check(finale.passport_details.text.contains("Riverfront can sorting • Riverfront material and condition comparison"),"both sort contexts visible")
    check(finale.passport_details.text.contains("food-soiled wrapper"),"correct condition tip")
    check(finale.passport_details.text.contains("Last in-game score effect: Trust +4 • Cooperation +4"),"actual latest material effect not cumulative")
    finale.dismiss()
    check(metrics.apply_outcome(QueuePractice.RECEIPT,90,{"trust":4,"cooperation":4},QueuePractice.REASON),"actual fair-tail rejoin")
    civic["metrics"] = metrics.snapshot()
    check(finale.present(Campaign.scorecard(civic,traffic,parking,cleanup)),"open fair queue debrief")
    check(finale.passport_summary.text.contains("7 / 13"),"existing queue not counted twice")
    check(finale.passport_details.text.contains("Station Mall wait-your-turn practice • Station Mall tail rejoin and earlier shoppers served"),"both observed queue contexts visible")
    check(finale.passport_details.text.contains("rejoin behind the waiting shoppers and wait until they are served"),"actionable fair rejoin tip")
    check(finale.passport_details.text.contains("Last in-game score effect: Trust +4 • Cooperation +4"),"actual observed effect")
    finale.dismiss()
    var old_report: Dictionary = report.duplicate(true)
    old_report.erase("skill_passport")
    check(finale.present(old_report),"legacy report stays usable")
    check(not finale.passport_summary.visible and not finale.passport_details.visible,"legacy report cannot show stale learning")
    finale.queue_free()
    print("Civic Skill Passport finale: %d checks, %d failures" % [checks,failures])
    if failures == 0:
        print("CIVIC_CHAOS_CIVIC_SKILL_PASSPORT_FINALE_PASS")
    quit(1 if failures else 0)
