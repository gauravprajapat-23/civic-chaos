extends SceneTree

const World = preload("res://scripts/world/neighborhood.gd")
const Yard = preload("res://scripts/world/world_003_north_yard.gd")
const Map = preload("res://scripts/ui/civic_city_map.gd")
const Network = preload("res://scripts/world/city_network_definition.gd")
const Zones = preload("res://scripts/world/living_city_zones.gd")
const Exploration = preload("res://scripts/world/living_city_exploration.gd")
var checks: int = 0
var failures: int = 0

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var city := World.new()
    root.add_child(city)
    await physics_frame
    await physics_frame
    _check(city.get_node_or_null("NorthDepotQuarter") != null, "real depot district built")
    _check(city.get_node_or_null("CommunityPark") != null and Network.roads().size() == 42,
        "legacy park and road inventory preserved")
    _check(city.has_node("NorthDepotQuarter/BrickMarketHall/MarketPitchedRoof"),
        "market has a recognizable pitched roof")
    _check(city.has_node("NorthDepotQuarter/StallCover_1") and city.has_node("NorthDepotQuarter/ShadeCrown_0_0"),
        "district street details exist beyond the original wall")
    var space: PhysicsDirectSpaceState3D = city.get_world_3d().direct_space_state
    for path in Yard.paths():
        var segments: int = int(ceil(path[0].distance_to(path[1])))
        for i in range(segments+1):
            var point: Vector3 = path[0].lerp(path[1],float(i)/float(segments))
            var query := PhysicsRayQueryParameters3D.create(point+Vector3.UP*2.2,point-Vector3.UP)
            var hit: Dictionary = space.intersect_ray(query)
            var support: Vector3 = hit.get("position",Vector3.INF)
            _check(not hit.is_empty() and support.y >= 0.02 and support.y <= 0.08,
                "continuous supported route (no wall/prop): %s" % point)
    for gate: float in [Yard.GATE_A, Yard.GATE_B]:
        var stop := PhysicsRayQueryParameters3D.create(Vector3(gate,0.5,Yard.SEAM+1.5),
            Vector3(gate,0.5,Yard.SEAM-1.5))
        var blocked: Dictionary = space.intersect_ray(stop)
        _check(not blocked.is_empty() and str(blocked["collider"].name).begins_with("AccessBollard"),
            "vehicle-width opening interrupted by solid bollards")
        var walking_x: float = gate + Yard.PEDESTRIAN_OFFSET
        var walk := PhysicsRayQueryParameters3D.create(Vector3(walking_x,1.10,Yard.SEAM+2.0),
            Vector3(walking_x,1.10,Yard.SEAM-2.0))
        _check(space.intersect_ray(walk).is_empty(), "head clearance through real pedestrian opening")
    var upper_edge := PhysicsRayQueryParameters3D.create(Vector3(42,3.0,Yard.NORTH+2.0),
        Vector3(42,3.0,Yard.NORTH-2.0))
    var edge_hit: Dictionary = space.intersect_ray(upper_edge)
    _check(not edge_hit.is_empty() and edge_hit["collider"].name == "NorthEndBoundary",
        "jump-height guard at the true edge of the expanded world")
    _check(Zones.valid_layout(), "legacy and new discoveries remain off road")
    _check(Zones.nearby(Yard.MARKET_POI).has("north_arcade"), "market discovery stored at walkable site")
    _check(Zones.nearby(Yard.DEPOT_POI).has("north_depot"), "depot discovery stored at walkable site")
    _check(Exploration.checkpoint_valid({"schema_version":1,"visited_ids":["garden","north_depot"]}),
        "old and new stable location ids are loadable")
    var area := Rect2(0,0,330,330)
    _check(area.has_point(Map.exploration_view_project(Yard.DEPOT_POI,area,Yard.OVERVIEW_CENTER,1.0)),
        "enlarged full map contains northern district pin")
    _check(area.has_point(Map.exploration_view_project(Vector3(120,0,120),area,Yard.OVERVIEW_CENTER,1.0)),
        "south-east legacy road remains visible")
    var ui := Map.new()
    root.add_child(ui)
    ui.call("_select_location", Map.LANDMARKS.size() + Zones.LOCATIONS.size() - 1)
    _check(ui.navigation_label.text.contains("On foot") and ui.route_state.is_empty(),
        "does not route vehicles into the pedestrian district")
    ui.queue_free()
    city.queue_free()
    print("WORLD_003B: %d checks, %d failures" % [checks, failures])
    if failures == 0:
        print("CIVIC_CHAOS_WORLD_003B_NORTH_YARD_PASS")
    quit(0 if failures == 0 else 1)

func _check(ok: bool, reason: String) -> void:
    checks += 1
    if not ok:
        failures += 1
        push_error(reason)
