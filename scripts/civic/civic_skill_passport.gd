class_name CivicSkillPassport
extends RefCounted
## Read-only record of demonstrated in-game actions, not real-world mastery.
## No awards, counters, save fields, or incident transitions are owned here.
## Historical Free Roam receipts identify KIND, not the exact site; never infer
## a variant from a seed, instance, current location, or generic receipt count.
const SKILLS := [
    ["footpath", "Keep footpaths clear", "Inspect evidence; report actual walking-route obstruction and leave safely stored items alone."],
    ["traffic_report", "Report traffic hazards", "Observe the hazard and let the authorized team reopen the road."],
    ["parking", "Park without blocking access", "Keep walking routes clear; seek help safely when a vehicle blocks them."],
    ["clean_space", "Care for shared spaces", "Collect safe litter and use the marked disposal point."],
    ["public_sign", "Respect public signs", "Return a loose sign to its designated stand when safe."],
    ["safety_cone", "Keep safety equipment in place", "Return a misplaced loose cone to its designated storage."],
    ["shelter_access", "Check walking access", "Check both markers and the clear route beside the old shelter."],
    ["sort_waste", "Choose the right recycling bin", "Check material and condition: use marked Cans & Bottles for clean drink containers and General Waste for the food-soiled wrapper."],
    ["queue", "Wait your turn", "Join the queue at the tail. If you step aside, rejoin behind the waiting shoppers and wait until they are served."],
    ["zebra_yield", "Give pedestrians space", "Stop for the pedestrian at the marked crossing."],
    ["emergency_yield", "Make room for emergency services", "Yield safely to the simulated emergency vehicle."],
    ["lane", "Respect lane, speed and space", "Keep to the indicated side and the displayed training limit. Leave clear space ahead; stop when blocked and continue only when clear."],
    ["pedestrian_crossing", "Cross safely on foot", "At the marked crossing, check both directions, wait for a clear route, then cross to the opposite curb."]
]
# id prefix, suffix, exact kind, receipt reason, resolution cause, mission, skill
const STORY := [
    ["incident", "cleared", "blocked_sidewalk", "footpath_reopened", "world_obstruction_removed", "market_footpath_intro", "footpath"],
    ["wrong_way", "cleared", "wrong_way_driving", "measured_congestion_recovery", "physical_cars_released", "market_wrong_way_live", "traffic_report"],
    ["parking", "reopened", "illegal_parking", "verified_pedestrian_recovery", "actual_pedestrian_route_reopened", "market_illegal_parking", "parking"],
    ["cleanup", "recovered", "market_litter", "verified_market_litter_cleanup", "all_real_litter_deposited_after_service", "market_cleanup_chain", "clean_space"]
]
const ROAM := {
    "free_roam_civic_litter": ["physical_civic_intervention", "object_placed_in_safe_destination", "clean_space"],
    "free_roam_fallen_public_sign": ["physical_civic_intervention", "object_placed_in_safe_destination", "public_sign"],
    "free_roam_misplaced_safety_cone": ["physical_civic_intervention", "object_placed_in_safe_destination", "safety_cone"],
    "free_roam_shelter_access_inspection": ["verified_shelter_access", "two_inspection_points_route_clear", "shelter_access"]
}
const LOCAL := {
    "riverfront_habits:recycled_can": ["riverfront_can_sorted", "sort_waste", "Riverfront can sorting"],
    "riverfront_sorting:separated_clean_bottle_food_wrapper": ["riverfront_sorting_verified_material_condition", "sort_waste", "Riverfront material and condition comparison"],
    "riverfront_habits:waited_turn": ["station_mall_queue_respected", "queue", "Station Mall wait-your-turn practice"],
    "station_mall_queue:rejoined_tail_after_interruption": ["station_mall_fair_queue_rejoined_visible_tail", "queue", "Station Mall tail rejoin and earlier shoppers served"],
    "riverfront_priority:waited_for_pedestrian": ["riverfront_zebra_wait", "zebra_yield"],
    "riverfront_priority:yielded_for_ambulance": ["riverfront_ambulance_yield", "emergency_yield"],
    "riverfront_driving:kept_left": ["riverfront_kept_left", "lane", "Riverfront lane-direction practice"],
    "riverfront_speed:controlled_eastbound": ["riverfront_controlled_speed_eastbound", "lane", "Riverfront controlled eastbound route"],
    "riverfront_speed:controlled_westbound": ["riverfront_controlled_speed_westbound", "lane", "Riverfront controlled westbound route"],
    "riverfront_driving:parked_clear": ["riverfront_parked_clear", "parking"],
    "riverfront_pedestrian:crossed_northbound": ["riverfront_pedestrian_safe_crossing_northbound", "pedestrian_crossing", "Riverfront northbound crossing"],
    "riverfront_pedestrian:crossed_southbound": ["riverfront_pedestrian_safe_crossing_southbound", "pedestrian_crossing", "Riverfront southbound crossing"],
    "market_evidence:verified_north_near": ["market_evidence_verified_comparison_near", "footpath", "Market evidence comparison (near)"],
    "market_evidence:verified_north_far": ["market_evidence_verified_comparison_far", "footpath", "Market evidence comparison (far)"]
}

static func _whole(value: Variant) -> bool:
    if not (value is int or value is float):
        return false
    var n: float = float(value)
    return is_finite(n) and n >= 0.0 and n <= 1000000000.0 and n == floorf(n)

static func _mission_complete(id: String, missions: CivicMissionManager) -> bool:
    if missions == null or missions.rewarded.get(id) != true:
        return false
    var m: Dictionary = missions.missions.get(id, {})
    if m.get("state") != CivicMissionManager.COMPLETED:
        return false
    var objectives: Variant = m.get("objectives")
    var progress: Variant = m.get("progress")
    if not objectives is Array or objectives.is_empty() or not progress is Dictionary:
        return false
    for objective in objectives:
        if not objective is Dictionary:
            return false
        var target: Variant = objective.get("target")
        var actual: Variant = progress.get(objective.get("event"))
        if not _whole(target) or int(target) < 1 or not _whole(actual) or int(actual) != int(target):
            return false
    return true

static func _incident_id(parts: PackedStringArray) -> int:
    if parts.size() != 3 or not parts[1].is_valid_int():
        return -1
    var id: int = int(parts[1])
    return id if id > 0 and id <= 1000000000 and str(id) == parts[1] else -1

static func _resolved(incident: Dictionary, resolution: Dictionary, tick: int, cause: String) -> bool:
    return incident.get("state") == CivicIncidentManager.RESOLVED and _whole(incident.get("updated_tick")) and int(incident["updated_tick"]) == tick and resolution.get("cause") == cause and _whole(resolution.get("tick")) and int(resolution["tick"]) == tick

# Last actual applied delta, rather than a theoretical award or a total
# farmable by repeating one task. An empty result means missing/unusable
# feedback; an all-zero result means the verified action changed no score.
static func _effect(raw: Variant) -> Dictionary:
    if not raw is Dictionary or raw.size() != CivicCityMetrics.DIMENSIONS.size():
        return {}
    var effect: Dictionary = {}
    for dimension in CivicCityMetrics.DIMENSIONS:
        var value: Variant = raw.get(dimension)
        if not (value is int or value is float):
            return {}
        var amount: float = float(value)
        if not is_finite(amount) or amount < -100.0 or amount > 100.0 or amount != floorf(amount):
            return {}
        effect[dimension] = int(amount)
    return effect

static func overview(metrics: CivicCityMetrics, incidents: CivicIncidentManager, missions: CivicMissionManager = null) -> Dictionary:
    if metrics == null or incidents == null:
        return {}
    var counts: Dictionary = {}
    var evidence: Dictionary = {}
    var latest_effects: Dictionary = {}
    var latest_ticks: Dictionary = {}
    var duplicates: Dictionary = {}
    var resolved_log: Dictionary = {}
    # Build bounded indexes in one pass, not an O(history * incidents) scan.
    for event in incidents.event_log:
        if event.get("event") != CivicIncidentManager.RESOLVED or not _whole(event.get("incident_id")):
            continue
        var iid: int = int(event["incident_id"])
        if resolved_log.has(iid):
            # Ambiguous or repeated resolutions do not count.
            resolved_log[iid] = {}
        else:
            resolved_log[iid] = event
    for record in metrics.history:
        var event_id: Variant = record.get("id")
        if not event_id is String:
            continue
        if duplicates.has(event_id):
            duplicates[event_id] = true
        else:
            duplicates[event_id] = false
    for record in metrics.history:
        var event_id: Variant = record.get("id")
        if not event_id is String or duplicates.get(event_id) != false or metrics.processed_events.get(event_id) != true:
            continue
        if not _whole(record.get("tick")) or int(record["tick"]) > metrics.last_tick:
            continue
        var tick: int = int(record["tick"])
        var reason: Variant = record.get("reason")
        var skill: String = ""
        var context: String = ""
        if LOCAL.has(event_id):
            var local: Array = LOCAL[event_id]
            if reason == local[0]:
                skill = local[1]
                context = str(local[2]) if local.size() > 2 else "Riverfront practice"
        else:
            var parts: PackedStringArray = event_id.split(":")
            var incident_id: int = _incident_id(parts)
            if incident_id < 1:
                continue
            var incident: Dictionary = incidents.incidents.get(incident_id, {})
            var resolution: Dictionary = resolved_log.get(incident_id, {})
            var kind: String = str(incident.get("kind", ""))
            if parts[0] == "free_roam" and parts[2] == "resolved" and ROAM.has(kind):
                var roam: Array = ROAM[kind]
                if reason == roam[0] and _resolved(incident, resolution, tick, roam[1]):
                    skill = roam[2]
                    context = "Free Roam"
            else:
                for story in STORY:
                    if parts[0] == story[0] and parts[2] == story[1] and kind == story[2] and reason == story[3] and _resolved(incident, resolution, tick, story[4]) and _mission_complete(story[5], missions):
                        skill = story[6]
                        context = "Story mission"
                        break
        if skill.is_empty():
            continue
        counts[skill] = int(counts.get(skill, 0)) + 1
        var contexts: Array = evidence.get(skill, [])
        if not contexts.has(context):
            contexts.append(context)
        evidence[skill] = contexts
        if tick >= int(latest_ticks.get(skill, -1)):
            latest_ticks[skill] = tick
            latest_effects[skill] = _effect(record.get("applied"))
    var rows: Array[Dictionary] = []
    var practiced: int = 0
    var next: String = ""
    for definition in SKILLS:
        var id: String = definition[0]
        var count: int = int(counts.get(id, 0))
        if count > 0:
            practiced += 1
        elif next.is_empty():
            next = definition[2]
        rows.append({"id": id, "title": definition[1], "practice_tip": definition[2], "demonstrated": count > 0, "verified_actions": count, "contexts": evidence.get(id, []).duplicate(), "last_game_effect": latest_effects.get(id, {}).duplicate()})
    return {"title": "Civic Skill Passport", "practiced": practiced, "total": rows.size(), "skills": rows, "next_tip": next, "note": "In-game practice only. No bonus points. Exact historic route variants are not recorded."}
