extends SceneTree
const District = preload("res://scenes/world/neighborhood.tscn")
const Junction = preload("res://scenes/world/four_way_junction.tscn")
const PlayerScene = preload("res://scenes/player/player_root.tscn")
const Builder = preload("res://scripts/world/junction_builder.gd")
const Vehicle = preload("res://scenes/traffic/vehicle_agent.tscn")
const Profile = preload("res://scripts/traffic/vehicle_profile.gd")
const Fleet = preload("res://scripts/traffic/traffic_spawner.gd")
const Network = preload("res://scripts/world/city_network_definition.gd")
const South = preload("res://scripts/world/world_005_south_riverfront.gd")
const Map = preload("res://scripts/ui/civic_city_map.gd")
const Zones = preload("res://scripts/world/living_city_zones.gd")
const Explore = preload("res://scripts/world/living_city_exploration.gd")
const North = preload("res://scripts/world/world_003_north_yard.gd")
var checks: int = 0
var failures: int = 0

func _initialize() -> void:
    call_deferred("_run")

func _check(ok: bool, message: String) -> void:
    checks += 1
    if not ok:
        failures += 1
        push_error("WORLD-005: "+message)

func _surface(space: PhysicsDirectSpaceState3D, position: Vector3) -> Dictionary:
    var flat := Vector3(position.x,0,position.z)
    var q := PhysicsRayQueryParameters3D.create(flat+Vector3.UP*1.5,flat-Vector3.UP*1.0,1)
    return space.intersect_ray(q)

func _probe_walk(space: PhysicsDirectSpaceState3D, route: PackedVector3Array, description: String) -> void:
    for i in range(1,route.size()):
        var distance: float = route[i-1].distance_to(route[i])
        var samples: int = maxi(1,int(ceilf(distance/0.65)))
        for j in range(samples+1):
            var sample: Vector3 = route[i-1].lerp(route[i],float(j)/float(samples))
            var floor: Dictionary = _surface(space,sample)
            _check(not floor.is_empty() and absf((floor.get("position",Vector3.INF) as Vector3).y)<0.18,
                "%s unsupported ground at %s" % [description,sample])
            var player_shape := CapsuleShape3D.new()
            player_shape.radius = 0.36
            player_shape.height = 1.76
            var q := PhysicsShapeQueryParameters3D.new()
            q.shape = player_shape
            q.transform = Transform3D(Basis.IDENTITY,Vector3(sample.x,1.03,sample.z))
            q.collision_mask = 1
            _check(space.intersect_shape(q,2).is_empty(),"%s blocked 1.76 m player at %s" % [description,sample])

func _traffic_probe(junction: Node3D) -> void:
    var fleet: CivicTrafficSpawner = junction.traffic_spawner
    var graph: CivicRoadGraph = fleet.road_graph
    var car := Vehicle.instantiate() as CivicVehicleAgent
    fleet.add_child(car)
    var route := PackedInt32Array([1100,1102,1104])
    _check(car.configure(graph,route,Profile.new()),"physical NPC loop route did not configure")
    car.physics_obstacle_checks_enabled = true
    car.lane_distance_m = graph.get_lane(1100).length_m()-10.0
    car._place_on_lane()
    fleet.active_vehicles.append(car)
    fleet.spawn_interval_ticks = 10000
    await physics_frame
    await physics_frame
    var crossed: bool = false
    for tick in range(1,461):
        fleet.advance_fixed(tick,0.05)
        if car.current_route_index==2 and car.lane_distance_m>10.0:
            crossed=true
            break
        await physics_frame
    _check(crossed and not car.footprint_blocked_at(car.global_transform),"real NPC could not drive around both new bends")
    fleet.active_vehicles.clear()
    car.free()

func _legacy_save(level: Node3D, graph: CivicRoadGraph, old: CivicRoadGraph) -> void:
    var prior := Fleet.new()
    var current := Fleet.new()
    level.add_child(prior)
    level.add_child(current)
    _check(prior.configure(old,914,true) and current.configure(graph,914,true),"old/new spawner did not configure")
    var car := Vehicle.instantiate() as CivicVehicleAgent
    prior.add_child(car)
    var route := PackedInt32Array([100,110])
    # Use the historic first outgoing lane, not an invented connection.
    route[1] = old.outgoing_legal_lanes(100,1)[0]
    _check(car.configure(old,route,Profile.new()),"pre-riverfront route is not available")
    car.lane_distance_m=17.0
    car._place_on_lane()
    prior.active_vehicles.append(car)
    prior.spawned_total=1
    var checkpoint: Variant = JSON.parse_string(JSON.stringify(prior.snapshot()))
    prior.free()
    await physics_frame
    var restored: bool = current.restore(checkpoint)
    _check(restored,"pre-riverfront JSON traffic save rejected")
    if restored:
        var actor: CivicVehicleAgent = current.active_vehicles[0]
        _check(actor.route==route and is_equal_approx(actor.lane_distance_m,17.0),"legacy route/distance changed")
    current.free()

func _run() -> void:
    var level := Node3D.new()
    var district := District.instantiate()
    var junction := Junction.instantiate()
    level.add_child(district)
    level.add_child(junction)
    root.add_child(level)
    junction.simulation.set_physics_process(false)
    await physics_frame
    await physics_frame
    var graph: CivicRoadGraph = junction.road_graph
    var prior: CivicRoadGraph = Builder.make_city_graph(true,false)
    _check(prior.lane_count()==84 and graph.lane_count()==90 and graph.validate().is_empty(),"expected only six new directed lanes")
    _check(Network.validate(Network.nodes(),Network.roads()).is_empty(),"topology not canonical")
    for id in prior.sorted_lane_ids():
        var previous: CivicLaneData = prior.get_lane(id)
        var now: CivicLaneData = graph.get_lane(id)
        _check(now!=null and now.centerline==previous.centerline, "existing lane %d moved" % id)
        for onward in previous.next_lane_ids:
            _check(now.next_lane_ids.has(onward),"legacy turn from %d to %d disappeared" % [id,onward])
    var space: PhysicsDirectSpaceState3D = level.get_world_3d().direct_space_state
    for rd in South.roads():
        var a: Vector3 = rd["start"]
        var b: Vector3 = rd["end"]
        for i in range(1,35):
            var point: Vector3 = a.lerp(b,float(i)/35.0)
            var surface: Dictionary = _surface(space,point)
            _check(not surface.is_empty() and str(surface["collider"].name).begins_with("SouthRoad"),
                "new advertised road lacks its actual asphalt at %s" % point)
    for direction in [-1.0,1.0]:
        var axis: float = 46.0*float(direction)
        var gate := PhysicsRayQueryParameters3D.create(Vector3(axis,1.1,140),Vector3(axis,1.1,148),1)
        _check(space.intersect_ray(gate).is_empty(),"physical entrance is still walled off")
    var barred := PhysicsRayQueryParameters3D.create(Vector3(0,3.2,140),Vector3(0,3.2,148),1)
    _check(not space.intersect_ray(barred).is_empty(),"south retaining wall vanished between the gates")
    var rail := PhysicsRayQueryParameters3D.create(Vector3(0,4.0,214),Vector3(0,4.0,223),1)
    _check(not space.intersect_ray(rail).is_empty(),"fall edge over canal was not guarded")
    for walk in South.paths():
        _probe_walk(space,walk,"physical walk")
    var park: Node3D = district.get_node("SouthRiverfront/RiverParkActionAnchor")
    var mall: Node3D = district.get_node("SouthRiverfront/MallLobbyActionAnchor")
    _check(park.global_position==South.PARK_ACTION and mall.global_position==South.MALL_ACTION,"civic gameplay anchors moved")
    var player := PlayerScene.instantiate() as CivicPlayerController
    player.position=Vector3(3,0.2,3)
    level.add_child(player)
    player.set_physics_process(false)
    await physics_frame
    _check(player.restore_now_safe(park.global_position,0.0),"real player cannot stand in park activity square")
    _check(player.restore_now_safe(mall.global_position,0.0),"real player cannot stand inside mall lobby")
    player.free()
    var map := Map.new()
    level.add_child(map)
    map.set_road_graph(graph)
    var park_index: int = 0
    var mall_index: int = 0
    for index in range(Zones.LOCATIONS.size()):
        if Zones.LOCATIONS[index]["id"]=="riverfront_park": park_index=index
        if Zones.LOCATIONS[index]["id"]=="station_mall": mall_index=index
    for entry in [[park_index,South.WEST_ARRIVAL,South.PARK_ACTION],[mall_index,South.EAST_ARRIVAL,South.MALL_ACTION]]:
        map.call("_select_location",Map.LANDMARKS.size()+int(entry[0]))
        var info: Dictionary = map.route_state
        _check(bool(info.get("ok",false)),"selected destination has no drivable route")
        var points: PackedVector3Array = info.get("points",PackedVector3Array())
        _check(not points.is_empty() and points[-1]==entry[1],"map route does not end at road/footpath handoff")
        _check("dashed footpath" in map.navigation_label.text,"map fails to disclose final on-foot route")
        var visible_rect := Rect2(0,0,360,360)
        _check(visible_rect.has_point(Map.exploration_view_project(entry[2],visible_rect,South.OVERVIEW_CENTER,1.0)),
            "new destination clipped in default map view")
    _check(Rect2(0,0,360,360).has_point(Map.exploration_view_project(North.DEPOT_POI,Rect2(0,0,360,360),South.OVERVIEW_CENTER,1.0)),
        "expanded map clips existing North Depot")
    _check(Zones.valid_layout() and Zones.nearby(South.PARK_ACTION).has("riverfront_park") and
        Zones.nearby(South.MALL_ACTION).has("station_mall"),"arrival discovery IDs are not registered")
    _check(Explore.checkpoint_valid({"schema_version":1,"visited_ids":["garden","north_depot"]}) and
        Explore.checkpoint_valid({"schema_version":1,"visited_ids":["riverfront_park","station_mall"]}),
        "old or new discovery checkpoint rejected")
    map.free()
    await _legacy_save(level,graph,prior)
    await _traffic_probe(junction)
    print("CIVIC_CHAOS_WORLD_005_SOUTH_RIVERFRONT_%s checks=%d failures=%d" % [
        "PASS" if failures==0 else "FAIL",checks,failures])
    quit(0 if failures==0 else 1)
