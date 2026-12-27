extends SceneTree
## Actual live Main and both physical entrance doors. Test-only generations
## exercise exact v1 -> v2 defaults without silently rewriting saved files.
const MainScene = preload("res://scenes/core/main.tscn")
const MenuScene = preload("res://scenes/core/menu.tscn")
const Repo = preload("res://scripts/core/save_repository.gd")
const PATH := "user://p1_door_registry_v2_test.json"
const V1 := "user://p1_door_registry_v1_test.json"
const LEGACY := "user://p1_door_registry_legacy_test.json"
const BAD := "user://p1_door_registry_bad_test.json"
var count: int = 0
var failures: int = 0

func _initialize() -> void:
    call_deferred("_run")

func check(ok: bool, reason: String) -> void:
    count += 1
    if not ok:
        failures += 1
        push_error(reason)

func _clean() -> void:
    for path in [PATH, V1, LEGACY, BAD]:
        for suffix in ["", ".bak", ".tmp", ".bak.tmp"]:
            if FileAccess.file_exists(path + suffix):
                DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))

func _frames(n: int) -> void:
    for i in range(n):
        await physics_frame

func _payload(selected: Dictionary) -> Dictionary:
    var value: Dictionary = selected["data"].duplicate(true)
    value.erase("version")
    value.erase("checksum")
    return value

# JSON round-trips integral numbers as floats in Godot. Compare canonical
# persisted values without weakening the precise IDs, booleans or fields.
func _same_record(a: Variant, b: Variant) -> bool:
    return JSON.parse_string(JSON.stringify(a)) == JSON.parse_string(JSON.stringify(b))

func _v1(opened: bool) -> Dictionary:
    return {"schema_version":1,"doors":[{"venue_id":"pilot_house","door_id":"front_gate","opened":opened}]}

func _v2(pilot: bool, grocer: bool) -> Dictionary:
    return {"schema_version":2,"doors":[{"venue_id":"pilot_house","door_id":"front_gate","opened":pilot},
        {"venue_id":"southeast_corner_grocer","door_id":"entrance","opened":grocer}]}

func _set_gate(gate: Node, city: Node, opened: bool) -> bool:
    if not bool(gate.call("prepare_checkpoint_restore",opened,city)):
        return false
    gate.call("apply_checkpoint_restore",opened)
    await _frames(3)
    return bool(gate.call("checkpoint_open")) == opened

func _run() -> void:
    _clean()
    var city: Node3D = MainScene.instantiate() as Node3D
    city.checkpoint_path = PATH
    root.add_child(city)
    await _frames(8)
    var pilot: Node = city.get_node_or_null("Neighborhood/Building_-1_1/FrontGate")
    var grocer: Node = city.get_node_or_null("Neighborhood/SoutheastCornerGrocer/EntranceDoor")
    check(pilot != null and grocer != null,"both live stable venue entrances exist")
    if pilot == null or grocer == null:
        city.free()
        _clean()
        quit(1)
        return
    check(CivicDoorCheckpoint.capture(city) == _v2(true,true),"fresh live V2 capture exact sorted two authored open doors")
    check(CivicDoorCheckpoint.validate_record(_v1(false),city),"exact historic pilot-only V1 record remains valid")
    check(CivicDoorCheckpoint.validate_record(_v2(false,false),city),"known V2 closed doors accepted")
    var unordered: Dictionary = _v2(false,true)
    unordered["doors"].reverse()
    check(CivicDoorCheckpoint.validate_record(unordered,city),"stable identities not positional input order")
    var v1_bad: Array[Dictionary] = [
        {"schema_version":1,"doors":[]},
        {"schema_version":1,"doors":[{"venue_id":"southeast_corner_grocer","door_id":"entrance","opened":false}]},
        {"schema_version":1,"doors":_v2(false,false)["doors"]},
        {"schema_version":1,"doors":[{"venue_id":"pilot_house","door_id":"front_gate","opened":"false"}]},
        {"schema_version":1,"doors":[{"venue_id":"pilot_house","door_id":"front_gate","opened":false,"extra":true}]}
    ]
    for invalid in v1_bad:
        check(not CivicDoorCheckpoint.validate_record(invalid,city),"invalid historic V1 roster/type rejected")
    var duplicate: Dictionary = _v2(false,false)
    duplicate["doors"][1] = duplicate["doors"][0].duplicate(true)
    var unknown: Dictionary = _v2(false,false)
    unknown["doors"][1]["venue_id"] = "unknown_venue"
    var future: Dictionary = _v2(false,false)
    future["schema_version"] = 3
    var missing: Dictionary = _v2(false,false)
    missing["doors"].pop_back()
    var v2_bad: Array[Dictionary] = [duplicate,unknown,future,missing]
    for invalid in v2_bad:
        check(not CivicDoorCheckpoint.validate_record(invalid,city),"invalid V2 or unknown future schema rejected")
    grocer.remove_from_group("checkpoint_doors")
    check(CivicDoorCheckpoint.capture(city).is_empty() and not CivicDoorCheckpoint.validate_record(_v1(false),city) and not CivicDoorCheckpoint.validate_record(_v2(false,false),city),"missing shipped door fails closed even for V1")
    grocer.add_to_group("checkpoint_doors")
    var unknown_node := Node.new()
    city.add_child(unknown_node)
    unknown_node.add_to_group("checkpoint_doors")
    check(CivicDoorCheckpoint.capture(city).is_empty(),"unrecognized live registry participant fails closed")
    unknown_node.free()
    check(await _set_gate(pilot,city,false) and await _set_gate(grocer,city,false),"both actual physical doors close while empty")
    check(city._save_gameplay_checkpoint(),"actual valid V2 checkpoint saved: " + city.status_label.text)
    var selected: Dictionary = Repo.read_save_detail(PATH)
    if not bool(selected.get("ok",false)):
        city.free()
        _clean()
        quit(1)
        return
    check(_same_record(selected["data"].get("door_checkpoint",{}),_v2(false,false)),"V2 records both closed doors in verified file")
    check(await _set_gate(pilot,city,true) and await _set_gate(grocer,city,true),"changed both physical live door states")
    check(city._load_gameplay_checkpoint(selected) and CivicDoorCheckpoint.capture(city) == _v2(false,false),"actual V2 load replays both closed doors")
    await _frames(4)
    var v1_payload: Dictionary = _payload(selected)
    v1_payload["door_checkpoint"] = _v1(false)
    check(Repo.write_save(v1_payload,V1),"synthetic exact historic V1 generation created")
    var historical: Dictionary = Repo.read_save_detail(V1)
    var history_checksum: String = str(historical.get("data",{}).get("checksum",""))
    check(not history_checksum.is_empty(),"verified historic V1 generation checksum")
    # Migration is not a force-open: prospective actor occupying the newly
    # defaulted open leaf must reject before applying either known door.
    var open_leaf: Transform3D = grocer.call("_checkpoint_leaf_transform",true)
    var actor_target := Transform3D(city.player.global_basis,open_leaf * Vector3(-float(grocer.get("leaf_width"))*0.5,0.03,0))
    var before: Dictionary = CivicDoorCheckpoint.capture(city)
    var blocked: Dictionary = CivicDoorCheckpoint.prepare(_v1(false),city,{city.player.get_instance_id():actor_target})
    check(not bool(blocked.get("ok",false)) and CivicDoorCheckpoint.capture(city) == before,"blocked migrated default rejects without moving either door")
    check(city._load_gameplay_checkpoint(historical) and CivicDoorCheckpoint.capture(city) == _v2(false,true),"warm V1 load restores pilot closed and new grocer authored open, not current closed")
    await _frames(4)
    check(not city._checkpoint_save_blocked and str(Repo.read_save(V1).get("checksum","")) == history_checksum,"V1 migration does not rewrite historical disk generation")
    var legacy_payload: Dictionary = _payload(selected)
    legacy_payload.erase("door_checkpoint")
    check(Repo.write_save(legacy_payload,LEGACY) and city._load_gameplay_checkpoint(Repo.read_save_detail(LEGACY)) and CivicDoorCheckpoint.capture(city) == _v2(false,true),"pre-R10 missing door record preserves both actual live states")
    var bad_payload: Dictionary = _payload(selected)
    bad_payload["door_checkpoint"] = future
    var civic_before: Dictionary = city.gameplay_session.snapshot()
    var player_before: Vector3 = city.player.global_position
    var doors_before: Dictionary = CivicDoorCheckpoint.capture(city)
    check(Repo.write_save(bad_payload,BAD) and not city._load_gameplay_checkpoint(Repo.read_save_detail(BAD)),"actual Main rejects future schema")
    check(CivicDoorCheckpoint.capture(city) == doors_before and city.gameplay_session.snapshot() == civic_before and city.player.global_position == player_before,"future-schema refusal preserves all previous states")
    check(city._load_gameplay_checkpoint(historical),"known historic generation still restores after rejection")
    city.queue_free()
    await process_frame
    var menu: Control = MenuScene.instantiate() as Control
    menu.checkpoint_path = V1
    root.add_child(menu)
    current_scene = menu
    check(menu.continue_button.visible and not menu.continue_button.disabled,"actual cold menu recognizes valid V1 generation")
    menu.continue_button.pressed.emit()
    for i in range(12):
        await process_frame
        if is_instance_valid(current_scene) and current_scene.name == "Main":
            break
    if not is_instance_valid(current_scene) or current_scene.name != "Main":
        check(false,"actual cold V1 Continue did not enter Main")
        _clean()
        quit(1)
        return
    var resumed: Node3D = current_scene as Node3D
    resumed.checkpoint_path = V1
    await _frames(12)
    check(not resumed._checkpoint_save_blocked and CivicDoorCheckpoint.capture(resumed) == _v2(false,true),"actual cold V1 Continue preserves pilot and defaults new grocer open")
    check(str(Repo.read_save(V1).get("checksum","")) == history_checksum,"cold Continue leaves exact V1 generation unchanged")
    check(resumed._save_gameplay_checkpoint() and _same_record(Repo.read_save(V1).get("door_checkpoint",{}),_v2(false,true)),"explicit next Save upgrades generation to V2 only after valid migration")
    var backup: Dictionary = Repo.read_backup_detail(V1)
    check(bool(backup.get("ok",false)) and str(backup["data"].get("checksum","")) == history_checksum and _same_record(backup["data"].get("door_checkpoint",{}),_v1(false)),"explicit V2 save retains verified historical V1 backup")
    resumed.queue_free()
    await process_frame
    _clean()
    print(("CIVIC_CHAOS_P1_DOOR_REGISTRY_MIGRATION_PASS" if failures==0 else "CIVIC_CHAOS_P1_DOOR_REGISTRY_MIGRATION_FAIL")+" checks=%d failures=%d" % [count,failures])
    quit(0 if failures==0 else 1)
