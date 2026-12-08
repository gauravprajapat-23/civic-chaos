class_name CivicCityNetworkDefinition
extends RefCounted
## WORLD-001A: deterministic, read-only *description* of existing city streets.
## This is a compatibility bridge, not a new traffic simulator. Road meshes,
## lane graphs and future MAP rendering will share these edge definitions.
## Do not reorder legacy edges or reuse their lane IDs: checkpoint traffic
## snapshots persist lane identities and distances.
const Layout = preload("res://scripts/world/city_road_layout.gd")
const Organic = preload("res://scripts/world/organic_road_geometry.gd")
const EastCurves = preload("res://scripts/world/world_002_road_curves.gd")
const NeighborhoodLink = preload("res://scripts/world/world_002_neighborhood_connector.gd")
const South = preload("res://scripts/world/world_005_south_riverfront.gd")
const SCHEMA_VERSION: int = 1
const LEGACY_LANE_BASE: int = 100
const FUTURE_LANE_BASE: int = 1000
const NW_JUNCTION_ID: String = "1:1"
const NW_LEGACY_POSITION := Vector3(-46.0, 0.0, -46.0)
const NW_STAGGERED_POSITION := Vector3(-60.0, 0.0, -55.0)
const MAIN_JUNCTION_ID: String = "2:2"
const SIGNALIZED: String = "signalized"
const OUTER_SIGNALS := {"0:2": 0, "4:2": 290}
const PRIORITY: String = "priority"
const BEND: String = "bend"
const PRIORITY_T: String = "priority_t"
const COLLECTOR: String = "collector"
const MARKET: String = "market"

## Stable node keys are legacy grid indexes, not array iteration positions.
static func _node_position(coordinates: Array[float], x: int, z: int, staggered: bool) -> Vector3:
    if staggered and x == 1 and z == 1:
        return NW_STAGGERED_POSITION
    return Vector3(coordinates[x], 0.0, coordinates[z])

static func nodes(staggered: bool = true, south: bool = true) -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    var axes: Array[float] = Layout.coordinates()
    for xi in range(axes.size()):
        for zi in range(axes.size()):
            var key := "%d:%d" % [xi, zi]
            var boundary_axes: int = int(xi == 0 or xi == axes.size() - 1) + int(
                zi == 0 or zi == axes.size() - 1)
            var form: String = "corner" if boundary_axes == 2 else (
                "t" if boundary_axes == 1 else "cross")
            # WORLD-002C2 changes junction degree without moving nodes.
            # 3:0 gains a fourth road; the old northeast corner 4:0
            # becomes a real, unsignalized three-arm junction.
            if key == "3:0":
                form = "cross"
            elif key == "4:0":
                form = "t"
            elif south and key in ["1:4", "3:4"]:
                form = "cross"
            var priority_axis: String = "ns" if xi == 2 else "ew"
            if form == "t" and (xi == 0 or xi == 4):
                priority_axis = "ns"
            var kind: String = BEND if form == "corner" else (
                PRIORITY_T if form == "t" else PRIORITY)
            if key == MAIN_JUNCTION_ID or OUTER_SIGNALS.has(key):
                kind = SIGNALIZED
            result.append({"id": key,
                "position": _node_position(axes, xi, zi, staggered),
                "junction_form": form, "junction_type": kind,
                "priority_axis": priority_axis if kind in [PRIORITY, PRIORITY_T] else "",
                "signal_offset": int(OUTER_SIGNALS.get(key, 0))})
    result.append_array(NeighborhoodLink.nodes())
    if south:
        result.append_array(South.nodes())
    return result

## Each edge is an undirected physical street with TWO directed lane IDs.
## Order is intentionally x -> z -> (x+1, z) then (x, z+1), matching
## CivicJunctionBuilder's pre-WORLD-001A stable lane allocation exactly.
static func roads(staggered: bool = true, south: bool = true) -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    var axes: Array[float] = Layout.coordinates()
    var lane_id: int = LEGACY_LANE_BASE
    for xi in range(axes.size()):
        for zi in range(axes.size()):
            var here: Vector3 = _node_position(axes, xi, zi, staggered)
            var old_here: Vector3 = _node_position(axes, xi, zi, false)
            for neighbor in [Vector2i(xi + 1, zi), Vector2i(xi, zi + 1)]:
                if neighbor.x >= axes.size() or neighbor.y >= axes.size():
                    continue
                var there: Vector3 = _node_position(axes, neighbor.x, neighbor.y, staggered)
                var old_there: Vector3 = _node_position(axes, neighbor.x, neighbor.y, false)
                var challenge: bool = Layout.is_challenge_segment(old_here, old_there)
                var moved: bool = here != old_here or there != old_there
                var organic_pilot: bool = Organic.is_pilot(here, there)
                var world_002_curve: bool = EastCurves.is_curve(here, there)
                result.append({"id": "road:%d" % lane_id,
                    "from_node": "%d:%d" % [xi, zi],
                    "to_node": "%d:%d" % [neighbor.x, neighbor.y],
                    "start": here, "end": there,
                    "legacy_start": old_here, "legacy_end": old_there,
                    "nw_staggered": moved,
                    "centerline": Organic.centerline() if organic_pilot else (
                        EastCurves.centerline(here, there) if world_002_curve else
                        PackedVector3Array([here, there])),
                    "organic_pilot": organic_pilot,
                    "world_002_curve": world_002_curve,
                    "lane_forward": lane_id,
                    "lane_reverse": lane_id + 1,
                    "width_m": Layout.ROAD_WIDTH_M,
                    "speed_limit_mps": 5.5 if challenge else 8.0,
                    "road_type": MARKET if xi == 2 or zi == 2 else COLLECTOR,
                    "challenge": challenge,
                    "vehicle_access": true})
                lane_id += 2
    # Append only: retain all 40 old road IDs and ordering for saves.
    result.append_array(NeighborhoodLink.road_definitions())
    if south:
        result.append_array(South.roads())
    return result

static func bounds(south: bool = true) -> Rect2:
    var southmost: float = South.WEST_ARRIVAL.z if south else Layout.EXTENT_M
    return Rect2(Vector2(-Layout.EXTENT_M, -Layout.EXTENT_M),
        Vector2(Layout.EXTENT_M * 2.0, southmost + Layout.EXTENT_M))

static func validate(nodes_data: Array[Dictionary], roads_data: Array[Dictionary]) -> PackedStringArray:
    var errors := PackedStringArray()
    var positions: Dictionary = {}
    for node in nodes_data:
        var key: String = str(node.get("id", ""))
        var location: Variant = node.get("position")
        if key.is_empty() or positions.has(key):
            errors.append("duplicate or missing node ID: " + key)
        elif not (location is Vector3) or not (location as Vector3).is_finite():
            errors.append("invalid position for node " + key)
        else:
            positions[key] = location
    var used: Dictionary = {}
    var road_keys: Dictionary = {}
    for road in roads_data:
        var key: String = str(road.get("id", ""))
        var source: String = str(road.get("from_node", ""))
        var target: String = str(road.get("to_node", ""))
        if key.is_empty() or road_keys.has(key):
            errors.append("duplicate or missing road ID: " + key)
        road_keys[key] = true
        if source == target or not positions.has(source) or not positions.has(target):
            errors.append("invalid road endpoints: " + key)
            continue
        var points: Variant = road.get("centerline")
        if not (points is PackedVector3Array) or (points as PackedVector3Array).size() < 2:
            errors.append("missing road centerline: " + key)
        else:
            var polyline: PackedVector3Array = points
            if polyline[0].distance_to(positions[source]) > 0.01 or (
                    polyline[polyline.size() - 1].distance_to(positions[target]) > 0.01):
                errors.append("centerline endpoints differ from road nodes: " + key)
            for point in polyline:
                if not point.is_finite():
                    errors.append("nonfinite road point: " + key)
        for id_key in ["lane_forward", "lane_reverse"]:
            var lane_id: int = int(road.get(id_key, -1))
            if lane_id < 0 or used.has(lane_id):
                errors.append("duplicate or negative lane ID on " + key)
            used[lane_id] = true
        if float(road.get("width_m", 0.0)) <= 0.0 or (
                float(road.get("speed_limit_mps", 0.0)) <= 0.0):
            errors.append("invalid physical dimensions: " + key)
    return errors
