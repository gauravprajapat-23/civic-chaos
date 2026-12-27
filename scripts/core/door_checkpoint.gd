class_name CivicDoorCheckpoint
extends RefCounted
## Stable, versioned door registry for a single Main scene. Missing record is
## a legacy caller decision; an explicitly supplied record must cover every
## currently registered door exactly once. Never infer a door from its path.
const SCHEMA_VERSION: int = 1
const GROUP: StringName = &"checkpoint_doors"
const MAX_DOORS: int = 16

static func _safe_id(value: Variant) -> bool:
    return value is String and not value.is_empty() and value.length() <= 80 and value.is_valid_identifier()

static func _key(venue_id: String, door_id: String) -> String:
    return venue_id + "/" + door_id

static func _registry(scope: Node) -> Dictionary:
    if not is_instance_valid(scope) or not scope.is_inside_tree():
        return {}
    var known: Dictionary = {}
    for node in scope.get_tree().get_nodes_in_group(GROUP):
        if not scope.is_ancestor_of(node):
            continue
        for method in ["checkpoint_identity", "checkpoint_open", "prepare_checkpoint_restore", "apply_checkpoint_restore"]:
            if not node.has_method(method):
                return {}
        var identity: Variant = node.call("checkpoint_identity")
        if not (identity is Dictionary) or not _safe_id(identity.get("venue_id")) or not _safe_id(identity.get("door_id")):
            return {}
        var key: String = _key(identity["venue_id"], identity["door_id"])
        if known.has(key) or known.size() >= MAX_DOORS:
            return {}
        known[key] = {"node": node, "venue_id": identity["venue_id"], "door_id": identity["door_id"]}
    return {"known": known}

static func capture(scope: Node) -> Dictionary:
    var registry: Dictionary = _registry(scope)
    if registry.is_empty():
        return {}
    var known: Dictionary = registry["known"]
    var ids: Array = known.keys()
    ids.sort()
    var doors: Array[Dictionary] = []
    for key in ids:
        var entry: Dictionary = known[key]
        var gate: Node = entry["node"]
        var opened: Variant = gate.call("checkpoint_open")
        if not (opened is bool):
            return {}
        doors.append({"venue_id": entry["venue_id"], "door_id": entry["door_id"], "opened": opened})
    return {"schema_version": SCHEMA_VERSION, "doors": doors}

static func _parse(raw: Variant, scope: Node) -> Dictionary:
    if not (raw is Dictionary):
        return {}
    var data: Dictionary = raw
    if data.size() != 2 or not (data.get("schema_version") is int or data.get("schema_version") is float) or float(data["schema_version"]) != float(SCHEMA_VERSION) or not (data.get("doors") is Array):
        return {}
    var registry: Dictionary = _registry(scope)
    if registry.is_empty():
        return {}
    var known: Dictionary = registry["known"]
    var records: Array = data["doors"]
    if records.size() != known.size() or records.size() > MAX_DOORS:
        return {}
    var selected: Dictionary = {}
    for raw_entry in records:
        if not (raw_entry is Dictionary):
            return {}
        var entry: Dictionary = raw_entry
        if entry.size() != 3 or not _safe_id(entry.get("venue_id")) or not _safe_id(entry.get("door_id")) or not (entry.get("opened") is bool):
            return {}
        var key: String = _key(entry["venue_id"], entry["door_id"])
        if selected.has(key) or not known.has(key):
            return {}
        selected[key] = entry["opened"]
    return {"known": known, "selected": selected}

static func validate_record(raw: Variant, scope: Node) -> bool:
    return not _parse(raw, scope).is_empty()

## Evaluate actual target leaf/sweep occupancy using the prospective
## physical actor transforms resolved by the Main checkpoint transaction.
## No pose, prompt or collision server state changes until apply_prepared.
static func prepare(raw: Variant, scope: Node, actor_pose_overrides: Dictionary) -> Dictionary:
    var parsed: Dictionary = _parse(raw, scope)
    if parsed.is_empty():
        return {"ok": false, "reason": "Invalid or unknown saved door registry."}
    var known: Dictionary = parsed["known"]
    var selected: Dictionary = parsed["selected"]
    var ids: Array = known.keys()
    ids.sort()
    var entries: Array[Dictionary] = []
    for key in ids:
        var gate: Node = known[key]["node"]
        var before: Variant = gate.call("checkpoint_open")
        var after: bool = selected[key]
        if not (before is bool) or not bool(gate.call("prepare_checkpoint_restore", after, scope, actor_pose_overrides)):
            return {"ok": false, "reason": "A saved door or its swept path is occupied. Move clear and retry."}
        entries.append({"gate": gate, "before": before, "after": after})
    return {"ok": true, "entries": entries}

## Receipt is prepared from the same live scene and consumed without a
## physics tick or asynchronous callback between validation and commit.
static func apply_prepared(receipt: Dictionary, use_before: bool = false) -> void:
    if not bool(receipt.get("ok", false)):
        return
    for entry in receipt["entries"]:
        var gate: Node = entry["gate"]
        gate.call("apply_checkpoint_restore", bool(entry["before"] if use_before else entry["after"]))
