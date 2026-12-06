class_name CivicLivingCityZones
extends RefCounted
## GAME-025-03 — non-authoritative, offline neighborhood destinations.
## Shared by visual signposts, map routing and discovery. All markers are
## placed on existing walking-area locations, not the driving lanes.
const NorthYard = preload("res://scripts/world/world_003_north_yard.gd")
const Garden = preload("res://scripts/world/world_006_community_garden.gd")
const South = preload("res://scripts/world/world_005_south_riverfront.gd")
const LOCATIONS: Array[Dictionary] = [
    {"id": "garden", "title": "Community Garden", "description": "Enter the permanent public planting area from the west sidewalk.", "position": Garden.CENTER, "arrival": Garden.WEST_APPROACH, "walk_hint": "Walk in from the west sidewalk or north gate", "color": Color(0.28, 0.76, 0.43)},
    {"id": "kiosk", "title": "Community Kiosk", "description": "Explore the neighborhood information point.", "position": Vector3(33.0, 0.0, 13.0), "color": Color(0.25, 0.68, 0.88)},
    {"id": "solar", "title": "Solar Corner", "description": "Discover the solar lighting demonstration.", "position": Vector3(-33.0, 0.0, 13.0), "color": Color(0.97, 0.76, 0.24)},
    {"id": "south", "title": "South Market Walk", "description": "Explore the south market sidewalk.", "position": Vector3(11.0, 0.0, 31.5), "color": Color(0.90, 0.56, 0.34)},
    {"id": "north_arcade", "title": "North Market Arcade", "description": "Cross the north city boundary and explore the old market on foot.", "position": NorthYard.MARKET_POI, "color": Color(0.84, 0.62, 0.40), "on_foot": true},
    {"id": "north_depot", "title": "Old Depot Yard", "description": "Follow either north pedestrian entrance to the historic depot.", "position": NorthYard.DEPOT_POI, "color": Color(0.62, 0.75, 0.60), "on_foot": true},
    {"id": "riverfront_park", "title": "Riverfront Park", "description": "Visit the rain garden and follow the quiet walking loop.",
        "position": South.PARK_ACTION, "arrival": South.WEST_ARRIVAL, "walk_hint": "Follow the dashed footpath through either garden entrance", "color": Color(0.52, 0.84, 0.61)},
    {"id": "station_mall", "title": "Station Mall", "description": "Enter the open atrium and explore its shops and seating.",
        "position": South.MALL_ACTION, "arrival": South.EAST_ARRIVAL, "walk_hint": "Follow the dashed footpath to the city-side or waterfront door", "color": Color(0.67, 0.82, 0.99)}
]
const DISCOVERY_RADIUS_M: float = 5.0

static func all() -> Array[Dictionary]:
    return LOCATIONS.duplicate(true)

static func by_id(id: String) -> Dictionary:
    for entry in LOCATIONS:
        if str(entry["id"]) == id:
            return entry.duplicate(true)
    return {}

static func nearby(at: Vector3) -> Array[String]:
    var result: Array[String] = []
    if not at.is_finite():
        return result
    for entry in LOCATIONS:
        var target: Vector3 = entry["position"]
        var distance: Vector2 = Vector2(at.x - target.x, at.z - target.z)
        if distance.length_squared() <= DISCOVERY_RADIUS_M * DISCOVERY_RADIUS_M:
            result.append(str(entry["id"]))
    return result

static func valid_layout() -> bool:
    var seen: Dictionary = {}
    for entry in LOCATIONS:
        var id: String = str(entry.get("id", ""))
        var position: Vector3 = entry.get("position", Vector3.INF)
        if id.is_empty() or seen.has(id) or not position.is_finite():
            return false
        seen[id] = true
        # The layout's 8m roads follow X/Z = 0, ±46 and ±120.
        # These destinations must stay outside the driving surface.
        for axis in [-120.0, -46.0, 0.0, 46.0, 120.0]:
            if absf(position.x - axis) < 5.0 or absf(position.z - axis) < 5.0:
                return false
    return true
