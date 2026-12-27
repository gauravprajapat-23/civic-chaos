extends SceneTree
## GAME-025-04: persistence and recognition must be idempotent, and
## tampered checkpoints/reward counters cannot grant repeated points.
const Exploration = preload("res://scripts/world/living_city_exploration.gd")
const Zones = preload("res://scripts/world/living_city_zones.gd")
const Progression = preload("res://scripts/civic/volunteer_progression.gd")
const Repository = preload("res://scripts/core/save_repository.gd")
const Main = preload("res://scripts/core/main.gd")
const PATH: String = "user://game025_exploration_progression_test.json"

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var stage := Node3D.new()
    root.add_child(stage)
    var player := Node3D.new()
    stage.add_child(player)
    var area := Exploration.new() as CivicLivingCityExploration
    stage.add_child(area)
    if not area.configure(player):
        _fail("could not configure exploration")
        return
    var signals: Array[String] = []
    area.zone_discovered.connect(func(id: String, _title: String) -> void:
        signals.append(id)
    )
    # WORLD-003 and WORLD-005 appended four destinations. Preserve the
    # original four IDs while exercising the entire authored catalog.
    var expected_ids: Array[String] = ["garden", "kiosk", "solar", "south",
        "north_arcade", "north_depot", "riverfront_park", "station_mall"]
    var actual_ids: Array[String] = []
    for zone in Zones.all():
        actual_ids.append(str(zone["id"]))
        area.scan_position(zone["position"])
        area.scan_position(zone["position"])
    if (actual_ids != expected_ids or signals != expected_ids or int(area.visit_state()["count"]) != expected_ids.size()
            or int(area.visit_state()["total"]) != expected_ids.size()):
        _fail("repeat visits generated duplicate discoveries")
        return
    var checkpoint: Dictionary = area.checkpoint_state()
    if checkpoint.get("visited_ids") != expected_ids or not Exploration.checkpoint_valid(checkpoint):
        _fail("valid exploration checkpoint was rejected")
        return
    var corrupted: Dictionary = checkpoint.duplicate(true)
    corrupted["visited_ids"].append("unlisted_zone")
    if Exploration.checkpoint_valid(corrupted):
        _fail("unlisted discovery accepted")
        return
    corrupted = checkpoint.duplicate(true)
    corrupted["visited_ids"][0] = corrupted["visited_ids"][1]
    if Exploration.checkpoint_valid(corrupted):
        _fail("duplicate discovery accepted")
        return
    corrupted = checkpoint.duplicate(true)
    corrupted["schema_version"] = 3
    if Exploration.checkpoint_valid(corrupted):
        _fail("unsupported checkpoint schema accepted")
        return

    if not Repository.write_save({"player": {"x": 0.0, "y": 0.0, "z": 0.0, "yaw": 0.0},
            "exploration_checkpoint": checkpoint}, PATH):
        _fail("checksum-protected exploration save failed")
        return
    var saved: Dictionary = Repository.read_save(PATH)
    if Main.checkpoint_envelope_valid(saved):
        _fail("orphaned exploration accepted without campaign/civic history")
        return
    if Main.checkpoint_record_types_valid({"exploration_checkpoint": []}):
        _fail("malformed exploration record type accepted")
        return
    if saved.is_empty() or not Exploration.checkpoint_valid(saved.get("exploration_checkpoint")):
        _fail("saved exploration did not survive JSON round trip")
        return
    var restored := Exploration.new() as CivicLivingCityExploration
    stage.add_child(restored)
    if not restored.configure(player) or not restored.restore_checkpoint(saved["exploration_checkpoint"]):
        _fail("saved exploration was not restored")
        return
    if int(restored.visit_state()["count"]) != expected_ids.size():
        _fail("visits disappeared after restore")
        return
    var repeat_notices: Array[String] = []
    restored.zone_discovered.connect(func(id: String, _title: String) -> void:
        repeat_notices.append(id)
    )
    for zone in Zones.all():
        restored.scan_position(zone["position"])
    if not repeat_notices.is_empty():
        _fail("restored visits emitted discovery twice")
        return
    # A historical four-visit save remains valid and discovering new places
    # cannot erase old recognition or emit old discoveries again.
    var legacy := Exploration.new() as CivicLivingCityExploration
    stage.add_child(legacy)
    if not legacy.configure(player) or not legacy.restore_checkpoint({"schema_version": 1,
            "visited_ids": expected_ids.slice(0, 4)}):
        _fail("old four-landmark checkpoint no longer restores")
        return
    var new_notices: Array[String] = []
    legacy.zone_discovered.connect(func(id: String, _title: String) -> void: new_notices.append(id))
    for zone in Zones.all():
        legacy.scan_position(zone["position"])
    if new_notices != expected_ids.slice(4) or legacy.checkpoint_state() != checkpoint:
        _fail("new landmarks replayed old notices or changed saved IDs")
        return
    if not Progression.exploration_goal(4, 3, {
        "free_roam:1:resolved": true,
        "free_roam:2:resolved": true,
        "free_roam:3:resolved": true
    }).get("earned", false):
        _fail("valid civic receipts did not unlock earned explorer recognition")
        return
    if bool(Progression.exploration_goal(4, 3, {}).get("earned", false)):
        _fail("fabricated activity count unlocked explorer recognition")
        return
    if bool(Progression.exploration_goal(4, 2, {
        "free_roam:1:resolved": true, "free_roam:2:resolved": true
    }).get("earned", false)):
        _fail("unmet civic activity minimum unlocked recognition")
        return
    if bool(Progression.exploration_goal(3, 3, {
        "free_roam:1:resolved": true,
        "free_roam:2:resolved": true,
        "free_roam:3:resolved": true
    }).get("earned", false)):
        _fail("unvisited landmark unlocked recognition")
        return
    var verified: Dictionary = {"free_roam:1:resolved": true,
        "free_roam:2:resolved": true, "free_roam:3:resolved": true}
    var before: Dictionary = verified.duplicate(true)
    for visited in range(expected_ids.size() + 1):
        var recognition: Dictionary = Progression.exploration_goal(visited, 3, verified)
        if (recognition.is_empty() or recognition.get("visited") != visited
                or recognition.get("visit_target") != 4 or recognition.get("activity_target") != 3
                or bool(recognition.get("earned")) != (visited >= 4)):
            _fail("recognition disappeared or changed threshold at %d visits" % visited)
            return
    if (not Progression.exploration_goal(-1, 3, verified).is_empty()
            or not Progression.exploration_goal(expected_ids.size() + 1, 3, verified).is_empty()
            or bool(Progression.exploration_goal(expected_ids.size(), 3, {}).get("earned", false))
            or verified != before):
        _fail("invalid visit count, fabricated receipts or receipt mutation accepted")
        return
    for suffix in ["", ".tmp", ".bak", ".bak.tmp"]:
        if FileAccess.file_exists(PATH + suffix):
            DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH + suffix))
    stage.queue_free()
    print("CIVIC_CHAOS_GAME025_EXPLORATION_PROGRESSION_PASS")
    quit(0)

func _fail(message: String) -> void:
    push_error(message)
    quit(1)
