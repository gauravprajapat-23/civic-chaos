extends Node3D
## Walking prototype entry point and lifecycle controls.

@onready var status_label: Label = $CanvasLayer/HUD/VBoxContainer/Status
@onready var player: CivicPlayerController = $PlayerRoot
@onready var lifecycle: CivicGameLifecycle = $GameLifecycle
@onready var pause_panel: Control = $CanvasLayer/PausePanel
const StatusHUD = preload("res://scripts/ui/civic_status_hud.gd")
const DebugOverlay = preload("res://scripts/debug/debug_overlay.gd")
const GraphicsLOD = preload("res://scripts/rendering/graphics_lod.gd")
const DistrictPedestrians = preload("res://scripts/npc/district_pedestrians.gd")
const AmbientCrowd = preload("res://scripts/npc/city_ambient_crowd.gd")
const StreetFurniture = preload("res://scripts/world/street_furniture.gd")
const GameplaySession = preload("res://scripts/civic/gameplay_session.gd")
const WrongWayLiveMission = preload("res://scripts/civic/wrong_way_live_mission.gd")
const TrafficMarshalAssist = preload("res://scripts/civic/traffic_marshal_assist.gd")
const MarshalControl = preload("res://scripts/civic/traffic_marshal_control.gd")
const MarshalPanel = preload("res://scripts/ui/traffic_marshal_panel.gd")
const Roadworks = preload("res://scripts/world/roadworks_detour.gd")
const PracticeCar = preload("res://scripts/world/driveable_city_car.gd")
const RideableBike = preload("res://scripts/world/rideable_bike.gd")
const TrafficMarshalPost = preload("res://scripts/civic/wrong_way_report_marker.gd")
const ParkingMission = preload("res://scripts/civic/illegal_parking_mission.gd")
const CleanupMission = preload("res://scripts/civic/market_cleanup_mission.gd")
const DistrictCampaign = preload("res://scripts/civic/district_campaign.gd")
const DistrictFinale = preload("res://scripts/ui/district_finale.gd")
const FreeRoamEvents = preload("res://scripts/civic/free_roam_events.gd")
const IncidentCard = preload("res://scripts/ui/civic_incident_card.gd")
const MissionGuide = preload("res://scripts/ui/civic_mission_guide.gd")
const CityMap = preload("res://scripts/ui/civic_city_map.gd")
const DispatchBoard = preload("res://scripts/ui/free_roam_dispatch_board.gd")
const MasterHudLayout = preload("res://scripts/core/master_hud_layout.gd")
const CallServiceResponse = preload("res://scripts/civic/call_service_response.gd")
const LivingExploration = preload("res://scripts/world/living_city_exploration.gd")
const CommunityGarden = preload("res://scripts/world/world_006_community_garden.gd")
const RiverfrontDriving = preload("res://scripts/civic/riverfront_driving.gd")
const RiverfrontPedestrianCrossing = preload("res://scripts/civic/riverfront_pedestrian_crossing.gd")
const MarketEvidencePractice = preload("res://scripts/civic/market_evidence_practice.gd")
const RiverfrontHabits = preload("res://scripts/civic/riverfront_habits.gd")
const RiverfrontSortingPractice = preload("res://scripts/civic/riverfront_sorting_practice.gd")
const StationMallQueuePractice = preload("res://scripts/civic/station_mall_queue_practice.gd")
const VolunteerProgression = preload("res://scripts/civic/volunteer_progression.gd")
const SaveRepo = preload("res://scripts/core/save_repository.gd")
const CheckpointTransaction = preload("res://scripts/core/checkpoint_transaction.gd")
const CheckpointLoadQueue = preload("res://scripts/core/checkpoint_load_queue.gd")
var graphics_lod: CivicGraphicsLOD
var debug_overlay: CivicDebugOverlay
var civic_hud: CivicStatusHUD
var gameplay_session: CivicGameplaySession
var wrong_way_world: CivicWrongWayLiveMission
var parking_world: CivicIllegalParkingMission
var cleanup_world: CivicMarketCleanupMission
var district_finale: CivicDistrictFinale
var free_roam_world: CivicFreeRoamEvents
var free_roam_unlocked: bool = false
var _finale_acknowledged: bool = false
var _card_source: Node
var incident_card: CivicIncidentDetailCard
var mission_guide: CivicMissionGuide
var city_map: CivicCityMap
var exploration_world: CivicLivingCityExploration
var riverfront_habits: CivicRiverfrontHabits
var riverfront_sorting_practice: CivicRiverfrontSortingPractice
var station_mall_queue_practice: CivicStationMallQueuePractice
var riverfront_driving: CivicRiverfrontDriving
var riverfront_pedestrian_crossing: CivicRiverfrontPedestrianCrossing
var market_evidence_practice: CivicMarketEvidencePractice
var dispatch_board: CivicFreeRoamDispatchBoard
var _dispatch_open: bool = false
var _active_call_service: CivicCallServiceResponse
var _map_open: bool = false
var touch_layer: CanvasLayer
var _traffic_display_elapsed: float = 0.0
var _marshal_post: CivicWrongWayReportMarker
var _marshal_panel: CivicTrafficMarshalPanel
var _roadworks: CivicRoadworksDetour
var _marshal_assist_pending: bool = false
var _marshal_assist_start_tick: int = 0
var _marshal_assist_completed: int = 0
var _marshal_assist_stopped: int = 0
var _marshal_assist_center_blockers: int = 0
var _wrong_way_retry_elapsed: float = 0.0
const STAGE_RETRY_SECONDS: float = 4.0
const MAX_STAGE_RETRIES: int = 5
var _stage_retry_message: String = ""
var _stage_retry_attempts: int = 0
var _stage_retry_key: String = ""
var _checkpoint_save_blocked: bool = false
var _preserve_recovered_backup: bool = false
var checkpoint_path: String = SaveRepo.DEFAULT_PATH
var _pause_confirmation: ConfirmationDialog
var _pause_pending_action: String = ""
const CONTINUE_META: StringName = &"civic_continue_checkpoint"
var _checkpoint_load_queue: CivicCheckpointLoadQueue = CheckpointLoadQueue.new()

## Retire outstanding service authority before the scene's traffic owner
## disappears. The van must not keep callbacks or physical collision state.
func _exit_tree() -> void:
    if is_instance_valid(_active_call_service):
        var exiting_service: CivicCallServiceResponse = _active_call_service
        _active_call_service = null
        exiting_service.retire()

func _enter_tree() -> void:
    _bind_key("move_forward", KEY_W)
    _bind_key("move_back", KEY_S)
    _bind_key("move_left", KEY_A)
    _bind_key("move_right", KEY_D)
    _bind_key("sprint", KEY_SHIFT)
    _bind_key("jump", KEY_SPACE)
    _bind_key("interact", KEY_E)
    _bind_key("pause_game", KEY_F1)
    _bind_key("district_results", KEY_F2)
    _bind_key("save_game", KEY_F5)
    _bind_key("load_game", KEY_F9)
    _bind_key("restart_game", KEY_F10)
    _bind_key("return_to_menu", KEY_F12)
    _bind_key("toggle_ai_debug", KEY_F3)
    _bind_key("export_ai_debug", KEY_F4)
    for action in ["look_left", "look_right", "look_up", "look_down"]:
        if not InputMap.has_action(action):
            InputMap.add_action(action)

func _bind_key(action: StringName, keycode: Key) -> void:
    if not InputMap.has_action(action):
        InputMap.add_action(action)
    var event := InputEventKey.new()
    event.physical_keycode = keycode
    if not InputMap.action_has_event(action, event):
        InputMap.action_add_event(action, event)

func _ready() -> void:
    CommunityGarden.build(get_node_or_null("Neighborhood") as Node3D)
    player.interaction_message.connect(_on_interaction_message)
    player.riding_changed.connect(_on_player_riding_changed)
    lifecycle.lifecycle_message.connect(_on_interaction_message)
    status_label.text = "F1 pause | F5 save | F9 load | F10 restart | F12 menu"
    # Old scene debug banner contained permanent title, keyboard commands
    # and raw status text across the top-center. Keep its data for code
    # compatibility, but remove the overlapping legacy presentation.
    $CanvasLayer/HUD.visible = false
    civic_hud = StatusHUD.new()
    civic_hud.name = "CivicStatusHUD"
    $CanvasLayer.add_child(civic_hud)
    civic_hud.render_state({"feedback": "Explore district | E interact"})
    var touch_script: Script = load("res://scripts/ui/touch_controls.gd") as Script
    if touch_script == null:
        push_error("Touch controls script failed to load")
        return
    touch_layer = touch_script.new() as CanvasLayer
    touch_layer.name = "TouchControls"
    add_child(touch_layer)
    # On-screen TouchScreenButton emits action state, not a keyboard event.
    # Route Pause and USE through explicit signals; desktop shortcuts retain
    # the original _unhandled_key_input handler without duplicate toggles.
    (touch_layer as CivicTouchControls).pause_requested.connect(_on_mobile_pause_requested)
    (touch_layer as CivicTouchControls).interact_requested.connect(_on_mobile_interact_requested)
    debug_overlay = DebugOverlay.new()
    debug_overlay.name = "AIDebugOverlay"
    add_child(debug_overlay)
    graphics_lod = GraphicsLOD.new()
    graphics_lod.name = "GraphicsLOD"
    add_child(graphics_lod)
    graphics_lod.configure(player.camera, CivicGraphicsLOD.Quality.LOW if OS.has_feature("mobile") else CivicGraphicsLOD.Quality.HIGH)
    for mesh in get_tree().get_nodes_in_group("lod_meshes"):
        if mesh is MeshInstance3D:
            graphics_lod.register_mesh(mesh)
    graphics_lod.apply_light_budget(self)
    var pedestrians := DistrictPedestrians.new()
    pedestrians.name = "DistrictPedestrians"
    pedestrians.process_mode = Node.PROCESS_MODE_PAUSABLE
    add_child(pedestrians)
    if get_node_or_null("Neighborhood/NorthDepotQuarter") != null:
        var crowd := AmbientCrowd.new()
        crowd.name = "CityAmbientCrowd"
        crowd.mobile_budget = OS.has_feature("mobile") or OS.has_feature("web")
        crowd.observer = player
        crowd.process_mode = Node.PROCESS_MODE_PAUSABLE
        add_child(crowd)
    var junction: Node = get_node_or_null("FourWayJunction")
    if junction != null:
        var signals: CivicTrafficSignalController = junction.get("traffic_signals") as CivicTrafficSignalController
        var spawner: CivicTrafficSpawner = junction.get("traffic_spawner") as CivicTrafficSpawner
        var reservations: CivicIntersectionReservations = junction.get("intersection_reservations") as CivicIntersectionReservations
        if signals != null:
            pedestrians.configure_traffic(signals, spawner, reservations)
    var furniture := StreetFurniture.new()
    furniture.name = "StreetFurniture"
    furniture.process_mode = Node.PROCESS_MODE_PAUSABLE
    add_child(furniture)
    if junction != null:
        var live_signals: CivicTrafficSignalController = junction.get("traffic_signals") as CivicTrafficSignalController
        if live_signals != null:
            furniture.configure_signals(live_signals)
    gameplay_session = GameplaySession.new() as CivicGameplaySession
    gameplay_session.name = "CivicGameplaySession"
    gameplay_session.process_mode = Node.PROCESS_MODE_PAUSABLE
    add_child(gameplay_session)
    if not gameplay_session.configure(self, player, civic_hud):
        push_error("Civic gameplay session could not start")
    else:
        gameplay_session.feedback_changed.connect(_on_interaction_message)
        gameplay_session.incident_card_requested.connect(_on_incident_card_requested)
        gameplay_session.tutorial_completed.connect(_on_footpath_tutorial_completed)
        _setup_riverfront_habits()
    incident_card = IncidentCard.new() as CivicIncidentDetailCard
    incident_card.name = "CivicIncidentCard"
    add_child(incident_card)
    incident_card.action_selected.connect(_on_incident_card_action)
    incident_card.dismissed.connect(_on_incident_card_dismissed)
    _create_traffic_marshal_station()
    _spawn_rideable_bikes()
    _spawn_pilot_car()
    _setup_riverfront_driving()
    _setup_riverfront_pedestrian_crossing()
    _setup_market_evidence_practice()
    _marshal_panel = MarshalPanel.new() as CivicTrafficMarshalPanel
    _marshal_panel.name = "TrafficMarshalPanel"
    add_child(_marshal_panel)
    _marshal_panel.axis_requested.connect(_on_marshal_axis_requested)
    _marshal_panel.metering_requested.connect(_on_marshal_meter_requested)
    _marshal_panel.wrong_way_clearance_requested.connect(_on_marshal_wrong_way_clearance_requested)
    _marshal_panel.roadworks_clearance_requested.connect(_on_marshal_roadworks_requested)
    _marshal_panel.closed.connect(_on_marshal_panel_closed)
    if junction != null:
        _roadworks = Roadworks.new() as CivicRoadworksDetour
        _roadworks.name = "DynamicRoadworks"
        _roadworks.process_mode = Node.PROCESS_MODE_PAUSABLE
        add_child(_roadworks)
        if _roadworks.configure(junction.get("traffic_spawner") as CivicTrafficSpawner):
            _roadworks.changed.connect(_on_interaction_message)
    mission_guide = MissionGuide.new() as CivicMissionGuide
    mission_guide.name = "CivicMissionGuide"
    add_child(mission_guide)
    mission_guide.recovery_action_requested.connect(_on_mission_recovery_action)
    city_map = CityMap.new() as CivicCityMap
    city_map.name = "CivicCityMap"
    add_child(city_map)
    city_map.toggle_requested.connect(_on_city_map_toggle)
    dispatch_board = DispatchBoard.new() as CivicFreeRoamDispatchBoard
    dispatch_board.name = "FreeRoamDispatchBoard"
    add_child(dispatch_board)
    dispatch_board.toggle_requested.connect(_on_dispatch_toggle)
    dispatch_board.accept_requested.connect(_on_dispatch_accept_requested)
    dispatch_board.service_requested.connect(_on_dispatch_service_requested)
    dispatch_board.route_requested.connect(_on_dispatch_route_requested)
    # Main owns live viewport/touch arbitration; UI widgets only place controls.
    get_viewport().size_changed.connect(_sync_hud_constraints)
    _sync_hud_constraints()
    if junction != null:
        city_map.set_road_graph(junction.get("road_graph") as CivicRoadGraph)
    district_finale = DistrictFinale.new() as CivicDistrictFinale
    district_finale.name = "DistrictFinale"
    add_child(district_finale)
    district_finale.continue_selected.connect(_on_finale_continue)
    district_finale.replay_selected.connect(_on_finale_replay)
    district_finale.review_selected.connect(_present_campaign_finale)
    _setup_pause_actions()
    _refresh_mission_guide()
    # Continue is a one-time exact verified document selected by the menu.
    # Never reread a newer file during the fresh scene's first physics tick.
    if get_tree().has_meta(CONTINUE_META):
        var chosen: Variant = get_tree().get_meta(CONTINUE_META)
        get_tree().remove_meta(CONTINUE_META)
        if chosen is Dictionary:
            _checkpoint_load_queue.request(chosen)
            _on_interaction_message("Checking saved progress on the next physics tick...")
    print("CIVIC_CHAOS_MAIN_READY")

func _setup_riverfront_habits() -> void:
    var park := get_node_or_null("Neighborhood/SouthRiverfront/RiverParkActionAnchor") as Node3D
    var mall := get_node_or_null("Neighborhood/SouthRiverfront/MallLobbyActionAnchor") as Node3D
    if park == null and mall == null:
        return
    riverfront_habits = RiverfrontHabits.new() as CivicRiverfrontHabits
    riverfront_habits.name = "RiverfrontHabits"
    riverfront_habits.process_mode = Node.PROCESS_MODE_PAUSABLE
    add_child(riverfront_habits)
    if riverfront_habits.configure(player, gameplay_session, park, mall):
        riverfront_habits.feedback_changed.connect(_on_interaction_message)
        if is_instance_valid(park):
            var practice:=RiverfrontSortingPractice.new() as CivicRiverfrontSortingPractice
            practice.name="RiverfrontSortingPractice"
            add_child(practice)
            if practice.configure(player,gameplay_session,park,{"recycle":riverfront_habits._targets.get("recycle"),"rubbish":riverfront_habits._targets.get("rubbish")}):
                riverfront_sorting_practice=practice
                riverfront_habits.sorting_practice=practice
                practice.feedback_changed.connect(_on_interaction_message)
            else:
                practice.queue_free()
        if is_instance_valid(mall):
            var queue:=StationMallQueuePractice.new() as CivicStationMallQueuePractice
            queue.name="StationMallQueuePractice"
            add_child(queue)
            if queue.configure(player,gameplay_session,mall,riverfront_habits._targets.get("join"),riverfront_habits._targets.get("desk")):
                station_mall_queue_practice=queue
                riverfront_habits.queue_practice=queue
                queue.feedback_changed.connect(_on_interaction_message)
            else:
                queue.queue_free()

## Roadside player action, independent of campaign mission progression.
## Does not change signals, pedestrian ownership or physical road agents.
## VEHICLE-RIDE-01: street-side motorcycles, outside 8m traffic
## lanes and the existing central civic worksite. Interact with E/USE.
## Presentation-only reflow on startup, rotation and viewport resize.
## Uses the same logical safe-area scaling and joystick planner as mobile
## touch controls. Never modifies an accepted call or selected MAP route.
func _sync_hud_constraints() -> void:
    if not is_instance_valid(city_map) or not is_instance_valid(dispatch_board):
        return
    var viewport_size: Vector2 = get_viewport().get_visible_rect().size
    var safe := Rect2()
    var mobile: bool = OS.has_feature("mobile")
    if mobile:
        safe = MasterHudLayout.logical_safe_area(viewport_size,
            DisplayServer.get_display_safe_area(), DisplayServer.screen_get_size())
    var layout: Dictionary = MasterHudLayout.plan(viewport_size, safe, mobile)
    var map_reserved: Array[Rect2] = layout["map_reserved"]
    var calls_reserved: Array[Rect2] = layout["calls_reserved"]
    city_map.set_hud_constraints(safe, map_reserved)
    dispatch_board.set_hud_constraints(safe, calls_reserved)

func _on_player_riding_changed(active: bool) -> void:
    if is_instance_valid(touch_layer) and touch_layer is CivicTouchControls:
        (touch_layer as CivicTouchControls).set_riding(active)

func _setup_riverfront_driving() -> void:
    var spawn := get_node_or_null("Neighborhood/SouthRiverfront/PracticeBikeAnchor") as Node3D
    if spawn == null or gameplay_session == null:
        return
    var bike := RideableBike.new() as CivicRideableBike
    bike.name = "RiverfrontPracticeBike"
    _register_checkpoint_vehicle(bike, "riverfront_practice_bike")
    bike.position = spawn.global_position
    bike.rotation.y = PI * 0.5
    bike.add_to_group("civic_rideable_bikes")
    bike.process_mode = Node.PROCESS_MODE_PAUSABLE
    add_child(bike)
    riverfront_driving = RiverfrontDriving.new() as CivicRiverfrontDriving
    riverfront_driving.name = "RiverfrontDriving"
    riverfront_driving.process_mode = Node.PROCESS_MODE_PAUSABLE
    add_child(riverfront_driving)
    var fleet := get_node_or_null("FourWayJunction")
    var spawner := fleet.get("traffic_spawner") as CivicTrafficSpawner if fleet != null else null
    riverfront_driving.configure(player, gameplay_session, spawner)
    riverfront_driving.feedback_changed.connect(_on_interaction_message)

func _setup_riverfront_pedestrian_crossing() -> void:
    var fleet := get_node_or_null("FourWayJunction")
    var spawner := fleet.get("traffic_spawner") as CivicTrafficSpawner if fleet != null else null
    if not is_instance_valid(gameplay_session) or not is_instance_valid(spawner):
        return
    var course := RiverfrontPedestrianCrossing.new() as CivicRiverfrontPedestrianCrossing
    course.name = "RiverfrontPedestrianCrossing"
    course.process_mode = Node.PROCESS_MODE_PAUSABLE
    add_child(course)
    if not course.configure(self,player,gameplay_session,spawner):
        course.queue_free()
        return
    riverfront_pedestrian_crossing = course
    course.feedback_changed.connect(_on_interaction_message)

func _setup_market_evidence_practice() -> void:
    if not is_instance_valid(gameplay_session):
        return
    var course := MarketEvidencePractice.new() as CivicMarketEvidencePractice
    course.name = "MarketEvidencePractice"
    course.process_mode = Node.PROCESS_MODE_PAUSABLE
    add_child(course)
    if not course.configure(self,player,gameplay_session):
        course.queue_free()
        return
    market_evidence_practice = course
    course.feedback_changed.connect(func(message: String) -> void:
        _on_interaction_message(message)
        if _card_source==course and incident_card != null and incident_card.is_open():
            incident_card.render_card(course.incident_card_state()))
    course.incident_card_requested.connect(func(state: Dictionary) -> void: _show_incident_card(state,course))

func _spawn_rideable_bikes() -> void:
    for index in range(2):
        var bike := RideableBike.new() as CivicRideableBike
        bike.name = "PlayerBike_%d" % index
        _register_checkpoint_vehicle(bike, "city_bike_%d" % index)
        bike.position = Vector3(6.6, 0.16, -24.0) if index == 0 else Vector3(-6.6, 0.16, 33.0)
        bike.rotation.y = -PI * 0.5
        bike.add_to_group("civic_rideable_bikes")
        bike.process_mode = Node.PROCESS_MODE_PAUSABLE
        add_child(bike)

func _spawn_pilot_car() -> void:
    if get_node_or_null("Neighborhood/Building_-1_1/IndoorCameraZone") == null:
        return
    var car := PracticeCar.new() as CivicDriveableCityCar
    car.name = "PilotPracticeCar"
    _register_checkpoint_vehicle(car, "pilot_practice_car")
    car.position = Vector3(-20.7,0.085,6.4)
    car.rotation.y = PI * 0.5
    car.process_mode = Node.PROCESS_MODE_PAUSABLE
    add_child(car)
    var bike := RideableBike.new() as CivicRideableBike
    bike.name = "PilotPracticeBike"
    _register_checkpoint_vehicle(bike, "pilot_practice_bike")
    bike.position = Vector3(-8.5,0.16,5.95)
    bike.rotation.y = PI * 0.5
    bike.add_to_group("civic_rideable_bikes")
    bike.process_mode = Node.PROCESS_MODE_PAUSABLE
    add_child(bike)

## Persistent IDs are authored at creation, independent of SceneTree paths.
## Traffic/service vehicles and mounted player ownership are not serialized
## by this parked-vehicle registry.
func _register_checkpoint_vehicle(vehicle: Node3D, id: String) -> void:
    vehicle.set_meta(&"checkpoint_id", id)
    vehicle.add_to_group(&"checkpoint_parked_vehicles")

func _checkpoint_vehicles() -> Array[Node3D]:
    var vehicles: Array[Node3D] = []
    for node in get_tree().get_nodes_in_group(&"checkpoint_parked_vehicles"):
        if node is Node3D and is_ancestor_of(node):
            vehicles.append(node as Node3D)
    return vehicles

func _create_traffic_marshal_station() -> void:
    _marshal_post = TrafficMarshalPost.new() as CivicWrongWayReportMarker
    _marshal_post.name = "CivicTrafficMarshalPost"
    _marshal_post.position = Vector3(-5.5, 0.21, -10.0)
    add_child(_marshal_post)
    _marshal_post.activated.connect(_on_traffic_marshal_activated)
    var sign: Label3D = _marshal_post.get_node_or_null("WrongWaySign") as Label3D
    if sign != null:
        sign.text = "TRAFFIC MARSHAL\nE / USE | MANAGE QUEUE"

func _set_traffic_marshal_sign(message: String) -> void:
    if is_instance_valid(_marshal_post):
        var sign: Label3D = _marshal_post.get_node_or_null("WrongWaySign") as Label3D
        if sign != null:
            sign.text = message

func _on_traffic_marshal_activated(actor: Node) -> void:
    if get_tree().paused or (incident_card != null and incident_card.is_open()) or actor != player or gameplay_session == null or not is_instance_valid(_marshal_post):
        return
    if player.global_position.distance_to(_marshal_post.global_position) > 3.5:
        _on_interaction_message("Move closer to the Traffic Marshal post.")
        return
    if _marshal_panel == null:
        return
    var junction: Node = get_node_or_null("FourWayJunction")
    if junction == null:
        return
    var signals: CivicTrafficSignalController = junction.get("traffic_signals") as CivicTrafficSignalController
    if signals == null:
        return
    _marshal_panel.show_panel("LIVE SIGNAL | %s. Only one approach green: N -> E -> S -> W. Request the NEXT turn after minimum green, or meter arrivals." % signals.phase_name())
    _cancel_mobile_input()
    player.set_physics_process(false)
    player.set_process_unhandled_input(false)
    _set_mobile_controls_visible(false)
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _on_marshal_panel_closed() -> void:
    player.set_physics_process(true)
    player.set_process_unhandled_input(true)
    _set_mobile_controls_visible(true)
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if OS.has_feature("mobile") else Input.MOUSE_MODE_CAPTURED

func _on_marshal_axis_requested(axis: String) -> void:
    var junction: Node = get_node_or_null("FourWayJunction")
    if junction == null:
        return
    var signals: CivicTrafficSignalController = junction.get("traffic_signals") as CivicTrafficSignalController
    var reservations: CivicIntersectionReservations = junction.get("intersection_reservations") as CivicIntersectionReservations
    var spawner: CivicTrafficSpawner = junction.get("traffic_spawner") as CivicTrafficSpawner
    var mission_cars: Array[CivicVehicleAgent] = []
    if is_instance_valid(wrong_way_world):
        for car in wrong_way_world.followers:
            if is_instance_valid(car) and car.active:
                mission_cars.append(car)
        if is_instance_valid(wrong_way_world.tow_vehicle):
            mission_cars.append(wrong_way_world.tow_vehicle)
    var result: Dictionary = MarshalControl.request_axis(axis, signals, reservations, spawner, mission_cars)
    var message: String = MarshalControl.message(result)
    if _marshal_panel != null:
        _marshal_panel.set_status(message)
    _on_interaction_message(message)

## Player-directed civic enforcement, not signal manipulation. Report and
## marshal arrival are compulsory; worksite collision remains authoritative.
## Roadworks are a civic management challenge, not a teleport or a
## signal override. Player verifies two REAL completed road journeys.
func _on_marshal_roadworks_requested() -> void:
    if not is_instance_valid(_roadworks):
        _marshal_panel.set_status("Roadworks controller unavailable.")
        return
    var result: Dictionary = _roadworks.request_player_reopen()
    var message: String = ""
    if bool(result.get("accepted", false)):
        message = "Detour verified. Roadworks street reopened."
        if gameplay_session != null:
            gameplay_session.metrics.apply_outcome(
                "map_challenge_02:roadworks_verified",
                maxi(gameplay_session.tick, gameplay_session.metrics.last_tick),
                {"safety": 5, "efficiency": 10, "cooperation": 5},
                "two_real_city_vehicles_finished_during_detour")
    elif str(result.get("reason", "")) == "need_two_real_arrivals":
        message = "Wait for two real traffic journeys to finish before signing off roadworks."
    else:
        message = "No active roadworks closure to reopen."
    _marshal_panel.set_status(message)
    _on_interaction_message(message)

func _on_marshal_wrong_way_clearance_requested() -> void:
    if not is_instance_valid(wrong_way_world):
        _marshal_panel.set_status("No active Wrong Way incident to clear.")
        return
    var outcome: Dictionary = wrong_way_world.request_marshal_clearance()
    var message: String = ""
    if bool(outcome.get("accepted", false)):
        message = "Marshal securing the wrong-way car. Keep the worksite clear for two seconds."
    else:
        match str(outcome.get("reason", "")):
            "report_and_marshal_required":
                message = "First inspect and report the offence at its evidence post; wait for the officer."
            "people_or_cars_at_worksite":
                message = "Clear nearby pedestrians or vehicles before removal."
            "already_handled":
                message = "Removal already underway or the obstruction is gone."
            _:
                message = "The vehicle is not available for authorized removal."
    _marshal_panel.set_status(message)
    _on_interaction_message(message)

func _on_marshal_meter_requested() -> void:
    if _marshal_assist_pending:
        _marshal_panel.set_status("Already metering arrivals. Wait for actual traffic to clear.")
        return
    var junction: Node = get_node_or_null("FourWayJunction")
    if junction == null:
        return
    var spawner: CivicTrafficSpawner = junction.get("traffic_spawner") as CivicTrafficSpawner
    if spawner == null:
        return
    var rewarded: bool = gameplay_session.metrics.processed_events.has(TrafficMarshalAssist.EVENT_ID)
    if rewarded:
        _marshal_panel.set_status("Civic reward already claimed. You can still request safe directions.")
        return
    var pressure: Dictionary = spawner.queue_pressure()
    if not TrafficMarshalAssist.eligible(pressure, spawner.stop_diagnostics(), rewarded):
        _marshal_panel.set_status("Metering requires a persistent physical jam. Red light alone is not a violation.")
        return
    if not spawner.request_marshal_metering(TrafficMarshalAssist.METER_TICKS):
        _marshal_panel.set_status("Unable to start traffic metering safely.")
        return
    _marshal_assist_pending = true
    _marshal_assist_start_tick = spawner.current_tick
    _marshal_assist_completed = spawner.completed_total
    _marshal_assist_stopped = int(pressure["stopped"])
    _marshal_assist_center_blockers = TrafficMarshalAssist.center_obstruction_count(spawner.stop_diagnostics())
    _set_traffic_marshal_sign("MARSHAL ACTIVE\nHOLDING NEW ARRIVALS")
    _marshal_panel.set_status("New arrivals held for 20 seconds. Traffic still obeys all signals and pedestrians.")
    _on_interaction_message("TRAFFIC MARSHAL | Holding new arrivals for 20 seconds. Existing signals and collisions stay active.")

func _update_traffic_marshal_assist() -> void:
    if not _marshal_assist_pending or gameplay_session == null:
        return
    var junction: Node = get_node_or_null("FourWayJunction")
    if junction == null:
        _marshal_assist_pending = false
        return
    var spawner: CivicTrafficSpawner = junction.get("traffic_spawner") as CivicTrafficSpawner
    if spawner == null:
        _marshal_assist_pending = false
        return
    var pressure: Dictionary = spawner.queue_pressure()
    if TrafficMarshalAssist.verified(_marshal_assist_completed, spawner.completed_total,
            _marshal_assist_stopped, int(pressure["stopped"]),
            _marshal_assist_center_blockers,
            TrafficMarshalAssist.center_obstruction_count(spawner.stop_diagnostics())):
        if gameplay_session.metrics.apply_outcome(TrafficMarshalAssist.EVENT_ID,
                maxi(gameplay_session.tick, gameplay_session.metrics.last_tick),
                {"safety": 10, "efficiency": 15, "cooperation": 10},
                "player_assisted_verified_vehicle_clearance"):
            _set_traffic_marshal_sign("TRAFFIC CLEARED\nCIVIC REPUTATION +")
            _on_interaction_message("TRAFFIC MARSHAL COMPLETE | Two real cars exited and the queue shrank. Civic reputation earned!")
        _marshal_assist_pending = false
    elif spawner.current_tick - _marshal_assist_start_tick >= TrafficMarshalAssist.REVIEW_TICKS:
        _marshal_assist_pending = false
        _set_traffic_marshal_sign("TRAFFIC MARSHAL\nE / USE | TRY AGAIN")
        _on_interaction_message("Traffic Marshal: No verified queue recovery yet. No reward awarded; inspect the blocker and retry.")

func _unhandled_key_input(event: InputEvent) -> void:
    if not event.pressed or event.echo or (district_finale != null and district_finale.is_open()) or (_pause_confirmation != null and _pause_confirmation.visible):
        return
    # MAP/CALLS own the pause until their own close action. F1 cannot
    # accidentally unpause the city or reveal another menu behind them.
    if _map_open or _dispatch_open:
        if event.is_action_pressed("pause_game"):
            if _map_open:
                _on_city_map_toggle()
            else:
                _on_dispatch_toggle()
        get_viewport().set_input_as_handled()
        return
    if _marshal_panel != null and _marshal_panel.is_open():
        if event is InputEventKey and (event as InputEventKey).keycode == KEY_ESCAPE:
            _marshal_panel.close_panel()
            get_viewport().set_input_as_handled()
        return
    if event.is_action_pressed("district_results"):
        if free_roam_unlocked and not get_tree().paused:
            _present_campaign_finale()
            get_viewport().set_input_as_handled()
        return
    if event.is_action_pressed("toggle_ai_debug"):
        debug_overlay.set_enabled(not debug_overlay.enabled)
    elif event.is_action_pressed("export_ai_debug"):
        _on_interaction_message("AI telemetry exported" if debug_overlay.export_snapshot() else "AI telemetry export failed")
    elif event.is_action_pressed("pause_game"):
        _toggle_pause()
    elif event.is_action_pressed("save_game"):
        _save_gameplay_checkpoint()
    elif event.is_action_pressed("load_game"):
        if incident_card != null and incident_card.is_open():
            incident_card.dismiss()
        _queue_gameplay_checkpoint_load()
    elif event.is_action_pressed("restart_game"):
        _request_pause_action("restart")
    elif event.is_action_pressed("return_to_menu"):
        _request_pause_action("menu")

## Input and guide callbacks are not guaranteed to run with an unlocked
## PhysicsDirectSpaceState3D. Snapshot the document once at request time,
## then stage cars/walkers only on this node's next physics tick.
func _queue_gameplay_checkpoint_load(use_backup: bool = false) -> bool:
    if _checkpoint_load_queue.has_pending():
        _on_interaction_message("A checkpoint load is already queued.")
        return false
    var chosen: Dictionary = SaveRepo.read_backup_detail(checkpoint_path) if use_backup else SaveRepo.read_save_detail(checkpoint_path)
    if not _checkpoint_load_queue.request(chosen):
        return false
    _on_interaction_message("Checking previous backup on the next physics tick..." if use_backup else "Checking checkpoint on the next physics tick...")
    return true

func _physics_process(_delta: float) -> void:
    if not get_tree().paused and is_instance_valid(_roadworks) and is_instance_valid(_roadworks.traffic):
        _roadworks.advance_to(_roadworks.traffic.current_tick)
    if not _checkpoint_load_queue.has_pending():
        return
    var chosen: Dictionary = _checkpoint_load_queue.consume()
    _load_gameplay_checkpoint(chosen)
    if pause_panel.visible:
        _refresh_pause_actions()

## GAME-014: F5/F9 saves one coherent player+civic+wrong-way document.
## Restore is preflighted before the live game world is changed.
func _save_gameplay_checkpoint() -> bool:
    if _checkpoint_save_blocked or _checkpoint_load_queue.has_pending():
        _on_interaction_message("Checkpoint not saved: a pending or rejected restore needs recovery. Load a valid checkpoint or restart first.")
        return false
    # VEHICLE-RIDE-01 does not alter the existing atomic save schema.
    # A rider must park before saving until vehicle ownership has a
    # dedicated serialized checkpoint, rather than writing a phantom bike.
    if is_instance_valid(player.city_car):
        _on_interaction_message("Park the car with E / EXIT before saving.")
        return false
    if is_instance_valid(player.ridden_bike):
        _on_interaction_message("Park the bike with E / EXIT before saving.")
        return false
    if gameplay_session == null:
        return false
    if is_instance_valid(riverfront_pedestrian_crossing):
        var crossing_save_block: String = riverfront_pedestrian_crossing.save_block_reason()
        if not crossing_save_block.is_empty():
            _on_interaction_message(crossing_save_block)
            return false
    var civic: Dictionary = gameplay_session.snapshot()
    var payload: Dictionary = {"civic_session": civic}
    if is_instance_valid(wrong_way_world):
        var live_state: Dictionary = wrong_way_world.snapshot()
        var junction: Node = get_node_or_null("FourWayJunction")
        var graph: CivicRoadGraph = null
        if junction != null:
            graph = junction.get("road_graph") as CivicRoadGraph
        if not CivicWrongWayLiveMission.checkpoint_valid(live_state, graph, civic):
            _on_interaction_message("Checkpoint rejected: incomplete wrong-way mission state")
            return false
        payload["wrong_way_checkpoint"] = live_state
    if is_instance_valid(parking_world):
        if not is_instance_valid(wrong_way_world) or not wrong_way_world.finished:
            _on_interaction_message("Parking save rejected: previous traffic incident not completed")
            return false
        var parking_state: Dictionary = parking_world.snapshot()
        var reasons: Array = []
        if not CivicIllegalParkingMission.checkpoint_valid(parking_state, civic, reasons):
            _on_interaction_message("Parking save rejected: %s" % str(reasons))
            return false
        payload["parking_checkpoint"] = parking_state
    if is_instance_valid(cleanup_world):
        if not is_instance_valid(parking_world) or not parking_world.finished:
            _on_interaction_message("Cleanup save rejected: parking mission is incomplete")
            return false
        var cleanup_state: Dictionary = cleanup_world.snapshot()
        var cleanup_errors: Array = []
        if not CivicMarketCleanupMission.checkpoint_valid(cleanup_state, civic, cleanup_errors):
            _on_interaction_message("Cleanup save rejected: %s" % str(cleanup_errors))
            return false
        payload["cleanup_checkpoint"] = cleanup_state
        if cleanup_world.finished:
            if not _campaign_ready():
                _on_interaction_message("Finale save refused: campaign ledger is incomplete")
                return false
            payload["campaign_checkpoint"] = DistrictCampaign.checkpoint(_finale_acknowledged)
            if is_instance_valid(free_roam_world):
                var roaming: Dictionary = free_roam_world.checkpoint_state()
                if not CivicFreeRoamEvents.checkpoint_valid(roaming, civic):
                    _on_interaction_message("Free Roam save rejected: event state disagrees with civic ledger")
                    return false
                payload["free_roam_checkpoint"] = roaming
                if is_instance_valid(exploration_world):
                    var exploration: Dictionary = exploration_world.checkpoint_state()
                    if not CivicLivingCityExploration.checkpoint_valid(exploration):
                        _on_interaction_message("Exploration save rejected: invalid visited places")
                        return false
                    payload["exploration_checkpoint"] = exploration
    # GAME-019: a generation includes the background world as well as civic
    # mission actors. Reject an incoherent background tick instead of storing
    # an apparently valid player file with incomplete world state.
    var city_junction: Node = get_node_or_null("FourWayJunction")
    var walkers: Node3D = get_node_or_null("DistrictPedestrians") as Node3D
    if city_junction == null or walkers == null:
        _on_interaction_message("Checkpoint refused: city simulation unavailable")
        return false
    var world_state: Dictionary = city_junction.call("checkpoint_state", walkers)
    if not bool(city_junction.call("checkpoint_valid", world_state, walkers)):
        _on_interaction_message("Checkpoint refused: unsafe or inconsistent traffic world state")
        return false
    payload["world_checkpoint"] = world_state
    var door_state: Dictionary = CivicDoorCheckpoint.capture(self)
    var parked_state: Dictionary = CivicParkedVehicleCheckpoint.capture(_checkpoint_vehicles())
    if door_state.is_empty() or parked_state.is_empty():
        _on_interaction_message("Checkpoint refused: a saved door or parked vehicle has invalid identity or pose.")
        return false
    payload["door_checkpoint"] = door_state
    payload["parked_vehicles_checkpoint"] = parked_state
    # Refuse a newly authored generation that already fails its own pure
    # property restore preflight. In particular, a player stopped against
    # a parked vehicle can be safely standing in the live world yet lack
    # the conservative clearance required for cold restoration. Keep the
    # previous verified disk generation and allow the player to move clear.
    var save_pose: Vector3 = player.global_position
    payload["player"] = {"x": save_pose.x, "y": save_pose.y, "z": save_pose.z, "yaw": player.rotation.y}
    var property_check: Dictionary = _prepare_property_checkpoint(payload)
    payload.erase("player") # Lifecycle owns the canonical player record.
    if not bool(property_check.get("ok", false)):
        _on_interaction_message("Checkpoint not saved: " + str(property_check.get("reason", "Player or parked property is unsafe.")) + " Move clear of vehicles, doors and pedestrians, then try Save again. Previous checkpoint retained.")
        return false
    var saved_ok: bool = lifecycle.save_player(player, checkpoint_path, payload, _preserve_recovered_backup)
    if saved_ok:
        _preserve_recovered_backup = false
    return saved_ok

## Reject malformed but otherwise checksum-valid nested records before any
## branch reads `.get()` or passes data to mission/resource validators.
## A shape check is deliberately separate from stage-specific validation:
## legacy player-only saves may legitimately omit all these fields.
static func checkpoint_record_types_valid(saved: Dictionary) -> bool:
    for record in [
        "civic_session",
        "wrong_way_checkpoint",
        "parking_checkpoint",
        "cleanup_checkpoint",
        "campaign_checkpoint",
        "free_roam_checkpoint",
        "exploration_checkpoint",
        "world_checkpoint",
        "door_checkpoint",
        "parked_vehicles_checkpoint"
    ]:
        if saved.has(record) and not (saved[record] is Dictionary):
            return false
    return true

## Legacy player-only saves are valid, but they cannot also contain orphaned
## civic, campaign, traffic or Free Roam records. Such fields would otherwise
## be silently skipped by the no-civic-session early return in the loader.
static func checkpoint_envelope_valid(saved: Dictionary) -> bool:
    if not checkpoint_record_types_valid(saved):
        return false
    if saved.has("civic_session"):
        return true
    for record in [
        "wrong_way_checkpoint",
        "parking_checkpoint",
        "cleanup_checkpoint",
        "campaign_checkpoint",
        "free_roam_checkpoint",
        "exploration_checkpoint",
        "world_checkpoint",
        "door_checkpoint",
        "parked_vehicles_checkpoint"
    ]:
        if saved.has(record):
            return false
    return true

## Null means "select latest from disk" for explicit legacy callers.
## An empty Dictionary is a completed selection of *no* checkpoint, not an
## instruction to reread. This protects the queued generation boundary even
## when a caller supplies an empty/unavailable selected document.
static func checkpoint_selected_document(selected: Variant = null) -> Dictionary:
    if selected == null:
        return SaveRepo.read_save_detail()
    if selected is Dictionary:
        return (selected as Dictionary).duplicate(true)
    return {}

func _load_gameplay_checkpoint(selected: Variant = null) -> bool:
    # Temporary evidence-training geometry is not a persistent city actor.
    # Preserve its exact live attempt until the original transaction either
    # commits or rolls back; never silently lose it on rejected restore.
    var token: Dictionary = market_evidence_practice.suspend_for_checkpoint() if is_instance_valid(market_evidence_practice) else {}
    var sorting_token: Dictionary = riverfront_sorting_practice.checkpoint_token() if is_instance_valid(riverfront_sorting_practice) else {}
    var queue_token: Dictionary = station_mall_queue_practice.suspend_for_checkpoint() if is_instance_valid(station_mall_queue_practice) else {}
    var loaded: bool = _load_gameplay_checkpoint_impl(selected)
    if is_instance_valid(market_evidence_practice):
        market_evidence_practice.finish_checkpoint(token,loaded)
    if is_instance_valid(riverfront_sorting_practice):
        riverfront_sorting_practice.finish_checkpoint(sorting_token,loaded)
    if is_instance_valid(station_mall_queue_practice):
        station_mall_queue_practice.finish_checkpoint(queue_token,loaded)
    return loaded

func _load_gameplay_checkpoint_impl(selected: Variant = null) -> bool:
    if is_instance_valid(player.city_car):
        _on_interaction_message("Park the car with E / EXIT before loading a checkpoint.")
        return false
    if is_instance_valid(player.ridden_bike):
        _on_interaction_message("Park the bike with E / EXIT before loading a checkpoint.")
        return false
    # F9 and mission-guide callers supply the already-read document. Never
    # select a newer file based on whether that document happens to be empty.
    var checkpoint: Dictionary = SaveRepo.read_save_detail(checkpoint_path) if selected == null else checkpoint_selected_document(selected)
    var saved: Dictionary = checkpoint.get("data", {})
    if saved.is_empty():
        _on_interaction_message("No valid checkpoint found")
        return false
    # A checksum-valid generation can still fail semantic/physical restore.
    # Preserve it on disk until a complete load or explicit level restart.
    _checkpoint_save_blocked = true
    if not lifecycle.can_load_player_snapshot(player, saved):
        _on_interaction_message("Checkpoint rejected: player cannot safely accept this save")
        return false
    if not checkpoint_envelope_valid(saved):
        _on_interaction_message("Checkpoint rejected: malformed or orphaned save record")
        return false
    # New optional scene records are validated before any mission, world
    # or player mutation. Absence means legacy session/authored defaults,
    # never manufacture persistent states for an old generation.
    if saved.has("door_checkpoint") and not CivicDoorCheckpoint.validate_record(saved["door_checkpoint"], self):
        _on_interaction_message("Checkpoint rejected: invalid or unknown saved door registry.")
        return false
    if saved.has("parked_vehicles_checkpoint") and not CivicParkedVehicleCheckpoint.validate_record(saved["parked_vehicles_checkpoint"], _checkpoint_vehicles()):
        _on_interaction_message("Checkpoint rejected: invalid or unknown parked vehicle registry.")
        return false
    if str(checkpoint.get("source", "primary")) == "backup":
        _on_interaction_message("Primary checkpoint is invalid or missing. Recovering the verified backup.")
    if not saved.has("civic_session"):
        if is_instance_valid(wrong_way_world) or is_instance_valid(parking_world) or is_instance_valid(cleanup_world):
            _on_interaction_message("Old player-only save cannot replace an active civic incident")
            return false
        var legacy_ok: bool = lifecycle.restore_player_snapshot_now(player, saved)
        if legacy_ok:
            _checkpoint_save_blocked = false
            _preserve_recovered_backup = str(checkpoint.get("source", "")) == "backup"
            _clear_stage_retry()
        return legacy_ok
    var civic: Variant = saved["civic_session"]
    if gameplay_session == null or not gameplay_session.can_restore(civic):
        _on_interaction_message("Checkpoint rejected: invalid civic session")
        return false
    var has_live: bool = saved.has("wrong_way_checkpoint")
    var has_parking: bool = saved.has("parking_checkpoint")
    var has_cleanup: bool = saved.has("cleanup_checkpoint")
    var has_finale: bool = saved.has("campaign_checkpoint")
    var has_roam: bool = saved.has("free_roam_checkpoint")
    var has_exploration: bool = saved.has("exploration_checkpoint")
    if has_exploration and (not has_roam or not CivicLivingCityExploration.checkpoint_valid(saved["exploration_checkpoint"])):
        _on_interaction_message("Checkpoint rejected: invalid or orphaned neighborhood discoveries")
        return false
    if has_roam and (not has_finale or not bool(saved["campaign_checkpoint"].get("finale_acknowledged", false))):
        _on_interaction_message("Checkpoint rejected: active Free Roam requires an acknowledged ending")
        return false
    if not has_roam and is_instance_valid(free_roam_world):
        _on_interaction_message("Checkpoint predates current Free Roam events. Restart level to load this earlier stage.")
        return false
    if has_finale and not has_cleanup:
        _on_interaction_message("Checkpoint rejected: Free Roam without completed cleanup")
        return false
    if has_cleanup and not has_parking:
        _on_interaction_message("Checkpoint rejected: cleanup requires finished parking history")
        return false
    if not has_cleanup and is_instance_valid(cleanup_world):
        _on_interaction_message("Checkpoint predates active cleanup; restart level to restore an earlier campaign stage")
        return false
    if has_parking and not has_live:
        _on_interaction_message("Checkpoint rejected: parking requires completed wrong-way history")
        return false
    if not has_parking and is_instance_valid(parking_world):
        _on_interaction_message("Checkpoint has no parking world; restart the level to load the earlier campaign stage")
        return false
    if not has_live and is_instance_valid(wrong_way_world):
        _on_interaction_message("Checkpoint has no active wrong-way mission; restart the level to load it")
        return false
    var junction: Node = get_node_or_null("FourWayJunction")
    var graph: CivicRoadGraph = null
    var spawner: CivicTrafficSpawner = null
    if junction != null:
        graph = junction.get("road_graph") as CivicRoadGraph
        spawner = junction.get("traffic_spawner") as CivicTrafficSpawner
    if has_live and not CivicWrongWayLiveMission.checkpoint_valid(saved["wrong_way_checkpoint"], graph, civic):
        _on_interaction_message("Checkpoint rejected: wrong-way incident data is inconsistent")
        return false
    if has_parking:
        if not bool(saved["wrong_way_checkpoint"].get("finished", false)):
            _on_interaction_message("Checkpoint rejected: parking started before traffic recovered")
            return false
        var reasons: Array = []
        if not CivicIllegalParkingMission.checkpoint_valid(saved["parking_checkpoint"], civic, reasons):
            _on_interaction_message("Checkpoint rejected: invalid parking mission %s" % str(reasons))
            return false
    if has_cleanup:
        if not bool(saved["parking_checkpoint"].get("finished", false)):
            _on_interaction_message("Checkpoint rejected: market cleanup requires a reopened footpath")
            return false
        var cleanup_failures: Array = []
        if not CivicMarketCleanupMission.checkpoint_valid(saved["cleanup_checkpoint"], civic, cleanup_failures):
            _on_interaction_message("Checkpoint rejected: invalid market cleanup %s" % str(cleanup_failures))
            return false
    if has_finale and not DistrictCampaign.checkpoint_valid(
            saved["campaign_checkpoint"], civic, saved.get("wrong_way_checkpoint"),
            saved.get("parking_checkpoint"), saved.get("cleanup_checkpoint")):
        _on_interaction_message("Checkpoint rejected: forged or inconsistent Free Roam unlock")
        return false
    if has_cleanup and bool(saved["cleanup_checkpoint"].get("finished", false)) and not DistrictCampaign.can_unlock(
            civic, saved["wrong_way_checkpoint"], saved["parking_checkpoint"], saved["cleanup_checkpoint"]):
        _on_interaction_message("Checkpoint rejected: completed cleanup is missing campaign achievements")
        return false
    if has_roam and not CivicFreeRoamEvents.checkpoint_valid(saved["free_roam_checkpoint"], civic):
        _on_interaction_message("Checkpoint rejected: invalid Free Roam events or duplicated civic resolution")
        return false
    var has_world: bool = saved.has("world_checkpoint")
    var pedestrian_world: Node3D = get_node_or_null("DistrictPedestrians") as Node3D
    if has_world and (junction == null or pedestrian_world == null or not bool(junction.call("checkpoint_valid", saved["world_checkpoint"], pedestrian_world))):
        _on_interaction_message("Checkpoint rejected: corrupted or incompatible city simulation")
        return false
    # Capture the original world before any checkpoint actors are staged.
    # Wrong-way prepare_restore registers road users/closures immediately.
    var old_world_state: Dictionary = {}
    if has_world:
        old_world_state = junction.call("checkpoint_state", pedestrian_world)
    var restored_world: CivicWrongWayLiveMission = wrong_way_world
    var newly_prepared: bool = false
    if has_live and not is_instance_valid(restored_world):
        restored_world = WrongWayLiveMission.new() as CivicWrongWayLiveMission
        restored_world.name = "WrongWayLiveMission"
        add_child(restored_world)
        if not restored_world.prepare_restore(self, player, graph, gameplay_session, spawner):
            _retire_staged_actor(restored_world)
            _on_interaction_message("Checkpoint deferred: can't safely reconstruct road vehicles")
            return false
        newly_prepared = true
    var restored_parking: CivicIllegalParkingMission = parking_world
    var newly_prepared_parking: bool = false
    if has_parking and not is_instance_valid(restored_parking):
        restored_parking = ParkingMission.new() as CivicIllegalParkingMission
        restored_parking.name = "IllegalParkingMission"
        add_child(restored_parking)
        if not restored_parking.prepare_restore(self, player, gameplay_session):
            _retire_staged_actor(restored_parking)
            if newly_prepared:
                _retire_staged_actor(restored_world)
            _on_interaction_message("Checkpoint deferred: parking vehicle space is occupied")
            return false
        newly_prepared_parking = true
    var restored_cleanup: CivicMarketCleanupMission = cleanup_world
    var newly_prepared_cleanup: bool = false
    if has_cleanup and not is_instance_valid(restored_cleanup):
        restored_cleanup = CleanupMission.new() as CivicMarketCleanupMission
        restored_cleanup.name = "MarketCleanupMission"
        add_child(restored_cleanup)
        if not restored_cleanup.prepare_restore(self, player, gameplay_session):
            _retire_staged_actor(restored_cleanup)
            if newly_prepared_parking:
                _retire_staged_actor(restored_parking)
            if newly_prepared:
                _retire_staged_actor(restored_world)
            _on_interaction_message("Checkpoint deferred: cannot stage market cleanup props")
            return false
        newly_prepared_cleanup = true
    # GAME-018: pause the involved civic and physical actors for the entire
    # multi-manager application/rollback; restore their previous processing
    # state on every success or failure path.
    var background_director: Node = null
    if junction != null:
        background_director = junction.get("simulation") as Node
    var restore_guard: CivicCheckpointTransaction = CheckpointTransaction.new()
    if not restore_guard.begin([gameplay_session, restored_world, restored_parking, restored_cleanup, free_roam_world, background_director, pedestrian_world]):
        return false
    var old_civic: Dictionary = gameplay_session.snapshot()
    var old_live: Dictionary = wrong_way_world.snapshot() if is_instance_valid(wrong_way_world) else {}
    var old_parking: Dictionary = parking_world.snapshot() if is_instance_valid(parking_world) else {}
    var old_cleanup: Dictionary = cleanup_world.snapshot() if is_instance_valid(cleanup_world) else {}
    if not gameplay_session.restore(civic):
        if newly_prepared:
            _retire_staged_actor(restored_world)
        if newly_prepared_parking:
            _retire_staged_actor(restored_parking)
        if newly_prepared_cleanup:
            _retire_staged_actor(restored_cleanup)
        restore_guard.finish()
        _on_interaction_message("Checkpoint rejected: civic restore failed")
        return false
    if has_live and not restored_world.restore(saved["wrong_way_checkpoint"]):
        gameplay_session.restore(old_civic)
        if newly_prepared:
            _retire_staged_actor(restored_world)
        elif is_instance_valid(wrong_way_world):
            wrong_way_world.restore(old_live)
        if newly_prepared_parking:
            _retire_staged_actor(restored_parking)
        if newly_prepared_cleanup:
            _retire_staged_actor(restored_cleanup)
        restore_guard.finish()
        _on_interaction_message("Checkpoint rejected: wrong-way world could not be rebuilt")
        return false
    if has_parking and not restored_parking.restore(saved["parking_checkpoint"]):
        gameplay_session.restore(old_civic)
        if newly_prepared:
            _retire_staged_actor(restored_world)
        elif is_instance_valid(wrong_way_world):
            wrong_way_world.restore(old_live)
        if newly_prepared_parking:
            _retire_staged_actor(restored_parking)
        elif is_instance_valid(parking_world):
            parking_world.restore(old_parking)
        if newly_prepared_cleanup:
            _retire_staged_actor(restored_cleanup)
        restore_guard.finish()
        _on_interaction_message("Checkpoint rejected: parked vehicle or pedestrian could not be reconstructed")
        return false
    if has_cleanup and not restored_cleanup.restore(saved["cleanup_checkpoint"]):
        gameplay_session.restore(old_civic)
        if newly_prepared:
            _retire_staged_actor(restored_world)
        elif is_instance_valid(wrong_way_world):
            wrong_way_world.restore(old_live)
        if newly_prepared_parking:
            _retire_staged_actor(restored_parking)
        elif is_instance_valid(parking_world):
            parking_world.restore(old_parking)
        if newly_prepared_cleanup:
            _retire_staged_actor(restored_cleanup)
        elif is_instance_valid(cleanup_world):
            cleanup_world.restore(old_cleanup)
        restore_guard.finish()
        _on_interaction_message("Checkpoint rejected: litter, bin or worker state could not be restored")
        return false
    # The background world uses the same verified document and is also
    # restored under the director/pedestrian physics guard. Missing world
    # checkpoints are legacy saves: keep the current background simulation.
    if has_world and not bool(junction.call("restore_checkpoint", saved["world_checkpoint"], pedestrian_world)):
        gameplay_session.restore(old_civic)
        if newly_prepared:
            _retire_staged_actor(restored_world)
        elif is_instance_valid(wrong_way_world):
            wrong_way_world.restore(old_live)
        if newly_prepared_parking:
            _retire_staged_actor(restored_parking)
        elif is_instance_valid(parking_world):
            parking_world.restore(old_parking)
        if newly_prepared_cleanup:
            _retire_staged_actor(restored_cleanup)
        elif is_instance_valid(cleanup_world):
            cleanup_world.restore(old_cleanup)
        restore_guard.finish()
        _on_interaction_message("Checkpoint rejected: background vehicles or pedestrians cannot be staged safely")
        return false
    # Door/parked/player pose, Free Roam and exploration are all staged
    # against the incoming background before any target pose is applied.
    # Same-tick physics broadphase can lag a door or vehicle transform:
    # validate actual prospective actor shapes, never a speculative move.
    var property_stage: Dictionary = _prepare_property_checkpoint(saved)
    var property_ok: bool = bool(property_stage.get("ok", false))
    var acknowledged: bool = bool(saved["campaign_checkpoint"]["finale_acknowledged"]) if has_finale else false
    var roam_stage: Dictionary = _prepare_free_roam_restore(saved, acknowledged) if property_ok else {}
    var roam_ok: bool = not roam_stage.is_empty()
    var player_ok: bool = false
    if roam_ok and property_ok:
        if bool(property_stage.get("needed", false)):
            # Pure grounded placement checked above; applied only on commit.
            player_ok = true
        else:
            player_ok = lifecycle.restore_player_snapshot_now(player, saved)
    if not property_ok or not roam_ok or not player_ok:
        _discard_free_roam_restore(roam_stage)
        var rollback_ok: bool = gameplay_session.restore(old_civic)
        if newly_prepared:
            _retire_staged_actor(restored_world)
        elif is_instance_valid(wrong_way_world):
            rollback_ok = wrong_way_world.restore(old_live) and rollback_ok
        if newly_prepared_parking:
            _retire_staged_actor(restored_parking)
        elif is_instance_valid(parking_world):
            rollback_ok = parking_world.restore(old_parking) and rollback_ok
        if newly_prepared_cleanup:
            _retire_staged_actor(restored_cleanup)
        elif is_instance_valid(cleanup_world):
            rollback_ok = cleanup_world.restore(old_cleanup) and rollback_ok
        if has_world:
            rollback_ok = bool(junction.call("restore_checkpoint", old_world_state, pedestrian_world)) and rollback_ok
        restore_guard.finish()
        if not rollback_ok:
            _on_interaction_message("Checkpoint rejected; previous world rollback could not be confirmed. Load a valid backup or restart. Saving is blocked.")
        elif not property_ok:
            _on_interaction_message("Checkpoint rejected: " + str(property_stage.get("reason", "Saved door, parked vehicle or player pose is unsafe.")) + " Previous progress retained. Load a valid backup or retry.")
        elif not roam_ok:
            _on_interaction_message("Checkpoint rejected: Free Roam site or exploration could not be staged. Previous progress retained. Load a valid backup or retry.")
        else:
            _on_interaction_message("Saved position unsafe; previous progress retained. Load a valid backup or retry.")
        _refresh_mission_guide()
        return false
    # Every fallible stage succeeded; only synchronous, prepared property
    # poses and actor publication remain. No physics tick between them.
    _commit_property_checkpoint(property_stage)
    if newly_prepared_parking:
        parking_world = restored_parking
        _connect_parking_signals(restored_parking)
    if newly_prepared_cleanup:
        cleanup_world = restored_cleanup
        _connect_cleanup_signals(restored_cleanup)
    if newly_prepared:
        wrong_way_world = restored_world
        _connect_wrong_way_signals(restored_world)
    free_roam_unlocked = has_cleanup and is_instance_valid(restored_cleanup) and restored_cleanup.finished and _campaign_ready()
    _finale_acknowledged = acknowledged
    _sync_living_city_npcs()
    _publish_free_roam_restore(roam_stage)
    restore_guard.finish()
    _checkpoint_save_blocked = false
    _preserve_recovered_backup = str(checkpoint.get("source", "")) == "backup"
    _clear_stage_retry()
    if is_instance_valid(_active_call_service):
        _active_call_service.retire()
        _active_call_service = null
    if dispatch_board != null:
        _dispatch_open = false
        dispatch_board.set_available(free_roam_unlocked and _finale_acknowledged and is_instance_valid(free_roam_world))
        if is_instance_valid(free_roam_world):
            dispatch_board.update_feed(free_roam_world.dispatch_state())
    if district_finale != null:
        district_finale.set_unlocked(free_roam_unlocked)
    if free_roam_unlocked and not _finale_acknowledged:
        call_deferred("_present_campaign_finale")
    if has_parking and not has_cleanup and is_instance_valid(restored_parking) and restored_parking.finished:
        call_deferred("_start_market_cleanup_mission")
    if has_live and not has_parking and is_instance_valid(restored_world) and restored_world.finished:
        call_deferred("_start_illegal_parking_mission")
    if not has_live and gameplay_session.finished:
        call_deferred("_start_wrong_way_mission")
    if civic_hud != null and is_instance_valid(wrong_way_world):
        var state: Dictionary = civic_hud.current_state()
        state.merge(wrong_way_world.hud_state(), true)
        civic_hud.render_state(state)
    _marshal_assist_pending = false
    if _marshal_panel != null and _marshal_panel.is_open():
        _marshal_panel.close_panel()
    var resumed_junction: Node = get_node_or_null("FourWayJunction")
    if resumed_junction != null:
        var resumed_spawner: CivicTrafficSpawner = resumed_junction.get("traffic_spawner") as CivicTrafficSpawner
        if resumed_spawner != null:
            resumed_spawner.clear_marshal_metering()
    _on_interaction_message("Checkpoint restored. All active civic incidents and physical actors resumed.")
    _refresh_mission_guide()
    return true

## This helper never moves an actor, gate or parked body. Existing-world
## collision queries are deliberately conservative if a current door or
## vehicle obstructs a saved destination; prefer explicit retry to clipping.
func _prepare_property_checkpoint(saved: Dictionary) -> Dictionary:
    var has_doors: bool = saved.has("door_checkpoint")
    var has_parked: bool = saved.has("parked_vehicles_checkpoint")
    if not has_doors and not has_parked:
        return {"ok": true, "needed": false}
    var position_record: Dictionary = saved["player"]
    var requested := Vector3(float(position_record["x"]), float(position_record["y"]), float(position_record["z"]))
    var actor_poses: Dictionary = {}
    var moved_vehicle_rids: Array[RID] = []
    # A door-only historical record keeps current parked poses, but still
    # checks those exact prospective footprints before applying the door.
    var registered_vehicles: Array[Node3D] = _checkpoint_vehicles()
    var parked_state: Dictionary = saved["parked_vehicles_checkpoint"] if has_parked else CivicParkedVehicleCheckpoint.capture(registered_vehicles)
    var parked_plan: Dictionary = CivicParkedVehicleCheckpoint.prepare(parked_state, registered_vehicles, player)
    if not bool(parked_plan.get("ok", false)):
        return {"ok": false, "reason": str(parked_plan.get("reason", "A saved parked vehicle cannot be placed safely."))}
    actor_poses = CivicParkedVehicleCheckpoint.actor_pose_overrides(parked_plan)
    # Only actual, registered moving bodies are excluded from the
    # player's current-world probe; target geometry is checked explicitly
    # below. Never ignore static walls, traffic or pedestrians.
    for body_id in actor_poses.keys():
        var body := instance_from_id(int(body_id)) as CollisionObject3D
        if not is_instance_valid(body) or not is_ancestor_of(body):
            return {"ok": false, "reason": "Saved parked vehicle body identity changed."}
        moved_vehicle_rids.append(body.get_rid())
    if not _parked_clear_of_saved_roam(parked_plan, saved):
        return {"ok": false, "reason": "A saved parked vehicle blocks the saved Free Roam incident site."}
    var player_plan: Dictionary = player.prepare_checkpoint_placement(requested, float(position_record["yaw"]), moved_vehicle_rids)
    if not bool(player_plan.get("ok", false)):
        return {"ok": false, "reason": "Saved player destination is blocked or unsupported."}
    var prospective: Transform3D = player_plan["transform"]
    if not CivicParkedVehicleCheckpoint.validate_player_target(parked_plan, player, prospective):
        return {"ok": false, "reason": "A saved parked vehicle overlaps the saved player destination."}
    actor_poses[player.get_instance_id()] = prospective
    # A parked-only record still must be clear of the actual existing door
    # leaves. Copy their current state for validation, but do not alter it.
    var door_state: Dictionary = saved["door_checkpoint"] if has_doors else CivicDoorCheckpoint.capture(self)
    var door_plan: Dictionary = CivicDoorCheckpoint.prepare(door_state, self, actor_poses)
    if not bool(door_plan.get("ok", false)):
        return {"ok": false, "reason": str(door_plan.get("reason", "Saved actor poses conflict with a door."))}
    return {"ok": true, "needed": true, "player_transform": prospective,
        "parked": parked_plan, "doors": door_plan, "apply_doors": has_doors, "apply_parked": has_parked}

func _parked_clear_of_saved_roam(parked_plan: Dictionary, saved: Dictionary) -> bool:
    if not saved.has("free_roam_checkpoint"):
        return true
    var roaming: Dictionary = saved["free_roam_checkpoint"]
    var active: Dictionary = roaming["active_event"]
    if active.is_empty():
        return true
    var kind: String = str(active["kind"])
    var site_id: String = str(active.get("site_id", "legacy_litter" if kind == CivicFreeRoamChallenges.LITTER else "legacy_sign"))
    var site: Dictionary = CivicFreeRoamChallenges.site(site_id, kind)
    if site.is_empty():
        return false
    for key in ["source", "destination"]:
        var at: Vector3 = to_global(site[key]) + Vector3(0.0, 1.05, 0.0)
        if CivicParkedVehicleCheckpoint.intersects_target_probe(parked_plan, at, Vector3(1.35, 1.35, 1.35)):
            return false
    return true

func _commit_property_checkpoint(stage: Dictionary) -> void:
    if not bool(stage.get("needed", false)):
        return
    if bool(stage.get("apply_parked", false)):
        CivicParkedVehicleCheckpoint.apply_prepared(stage["parked"])
    if bool(stage.get("apply_doors", false)):
        CivicDoorCheckpoint.apply_prepared(stage["doors"])
    player.apply_checkpoint_placement(stage["player_transform"])

func _retire_staged_actor(actor: Node) -> void:
    if not is_instance_valid(actor):
        return
    if actor.get_parent() != null:
        actor.get_parent().remove_child(actor)
    actor.queue_free()

## New or existing roaming actors are not published until both their
## checkpoint and the player's physical destination have been accepted.
func _prepare_free_roam_restore(saved: Dictionary, acknowledged: bool) -> Dictionary:
    if not acknowledged:
        return {"needed": false}
    var stage: Dictionary = {"needed": true, "new_world": false, "new_exploration": false,
        "prepared": {}, "exploration_changed": false}
    var roaming: CivicFreeRoamEvents = free_roam_world
    if not is_instance_valid(roaming):
        roaming = FreeRoamEvents.new() as CivicFreeRoamEvents
        roaming.name = "FreeRoamEvents"
        add_child(roaming)
        stage["new_world"] = true
        stage["world"] = roaming
        if not roaming.configure(player, gameplay_session):
            _discard_free_roam_restore(stage)
            return {}
        roaming.set_physics_process(false)
    stage["world"] = roaming
    if saved.has("free_roam_checkpoint"):
        var prepared: Dictionary = roaming.prepare_checkpoint_restore(saved["free_roam_checkpoint"])
        if prepared.is_empty():
            _discard_free_roam_restore(stage)
            return {}
        stage["prepared"] = prepared
    var exploration: CivicLivingCityExploration = exploration_world
    if not is_instance_valid(exploration):
        exploration = LivingExploration.new() as CivicLivingCityExploration
        exploration.name = "LivingCityExploration"
        exploration.process_mode = Node.PROCESS_MODE_PAUSABLE
        add_child(exploration)
        stage["new_exploration"] = true
        stage["exploration"] = exploration
        if not exploration.configure(player):
            _discard_free_roam_restore(stage)
            return {}
    stage["exploration"] = exploration
    stage["previous_exploration"] = exploration.checkpoint_state()
    var desired: Variant = saved.get("exploration_checkpoint", {"schema_version": 1, "visited_ids": []})
    if not exploration.restore_checkpoint(desired):
        _discard_free_roam_restore(stage)
        return {}
    stage["exploration_changed"] = true
    return stage

func _discard_free_roam_restore(stage: Dictionary) -> void:
    if not bool(stage.get("needed", false)):
        return
    var roaming: CivicFreeRoamEvents = stage.get("world") as CivicFreeRoamEvents
    if is_instance_valid(roaming):
        roaming.discard_checkpoint_restore(stage.get("prepared", {}))
        if bool(stage.get("new_world", false)):
            _retire_staged_actor(roaming)
    var exploration: CivicLivingCityExploration = stage.get("exploration") as CivicLivingCityExploration
    if is_instance_valid(exploration):
        if bool(stage.get("new_exploration", false)):
            _retire_staged_actor(exploration)
        elif bool(stage.get("exploration_changed", false)):
            exploration.restore_checkpoint(stage["previous_exploration"])
    stage.clear()

func _publish_free_roam_restore(stage: Dictionary) -> void:
    if not bool(stage.get("needed", false)):
        return
    var roaming: CivicFreeRoamEvents = stage["world"] as CivicFreeRoamEvents
    var exploration: CivicLivingCityExploration = stage["exploration"] as CivicLivingCityExploration
    if bool(stage.get("new_world", false)):
        free_roam_world = roaming
        _connect_free_roam_signals(roaming)
    if bool(stage.get("new_exploration", false)):
        exploration_world = exploration
        exploration.zone_discovered.connect(_on_living_city_zone_discovered)
    var prepared: Dictionary = stage["prepared"]
    if not prepared.is_empty():
        roaming.commit_checkpoint_restore(prepared)
    if bool(stage.get("new_world", false)):
        roaming.set_physics_process(true)
    stage.clear()

func _connect_free_roam_signals(world: CivicFreeRoamEvents) -> void:
    world.incident_card_requested.connect(_on_free_roam_card_requested)
    world.feedback_changed.connect(_on_interaction_message)
    world.incident_resolved.connect(_on_free_roam_event_resolved)
    world.npc_reaction_requested.connect(_on_free_roam_npc_reaction)

func _connect_wrong_way_signals(live: CivicWrongWayLiveMission) -> void:
    if not live.incident_card_requested.is_connected(_on_wrong_way_card_requested):
        live.incident_card_requested.connect(_on_wrong_way_card_requested)
    if not live.feedback_changed.is_connected(_on_interaction_message):
        live.feedback_changed.connect(_on_interaction_message)
    if not live.mission_completed.is_connected(_on_wrong_way_mission_completed):
        live.mission_completed.connect(_on_wrong_way_mission_completed)

## Once the first playable tutorial is complete, stage a second physical
## mission on the same west approach of the existing city road graph.
func _on_footpath_tutorial_completed() -> void:
    call_deferred("_start_wrong_way_mission")

func _pending_story_stage() -> String:
    if gameplay_session == null or not gameplay_session.finished:
        return ""
    if not is_instance_valid(wrong_way_world):
        return "wrong_way"
    if wrong_way_world.finished and not is_instance_valid(parking_world):
        return "parking"
    if is_instance_valid(parking_world) and parking_world.finished and not is_instance_valid(cleanup_world):
        return "cleanup"
    return ""

func _retire_failed_stage(actor: Node, before: Dictionary, stage: String, reason: String) -> void:
    # Detach staged nodes immediately (including wrong-way traffic authority)
    # before a later retry can observe failed actors or orphaned registrations.
    if is_instance_valid(actor):
        if actor.get_parent() != null:
            actor.get_parent().remove_child(actor)
        actor.queue_free()
    if gameplay_session == null or not gameplay_session.restore(before):
        _checkpoint_save_blocked = true
        _stage_retry_attempts = MAX_STAGE_RETRIES
        _stage_retry_message = "Mission rollback could not be confirmed. Reload a checkpoint or restart; saving is blocked."
    else:
        if _stage_retry_key != stage:
            _stage_retry_attempts = 0
        _stage_retry_key = stage
        _stage_retry_attempts += 1
        _wrong_way_retry_elapsed = 0.0
        _stage_retry_message = reason + (" Move clear; retrying shortly." if _stage_retry_attempts < MAX_STAGE_RETRIES else " Automatic retries paused. Use Retry staging, reload or restart.")
    _on_interaction_message(_stage_retry_message)
    _refresh_mission_guide()

func _clear_stage_retry() -> void:
    _stage_retry_key = ""
    _stage_retry_attempts = 0
    _stage_retry_message = ""
    _wrong_way_retry_elapsed = 0.0

func _try_pending_story_stage() -> void:
    if get_tree().paused or _checkpoint_save_blocked or _stage_retry_attempts >= MAX_STAGE_RETRIES:
        return
    match _pending_story_stage():
        "wrong_way": _start_wrong_way_mission()
        "parking": _start_illegal_parking_mission()
        "cleanup": _start_market_cleanup_mission()

func _start_wrong_way_mission() -> void:
    if get_tree().paused:
        return
    if _checkpoint_save_blocked or is_instance_valid(wrong_way_world) or gameplay_session == null:
        return
    var junction: Node = get_node_or_null("FourWayJunction")
    if junction == null:
        _retire_failed_stage(null, gameplay_session.snapshot(), "wrong_way", "Wrong-way staging delayed: junction unavailable.")
        return
    var graph: CivicRoadGraph = junction.get("road_graph") as CivicRoadGraph
    if graph == null:
        _retire_failed_stage(null, gameplay_session.snapshot(), "wrong_way", "Wrong-way staging delayed: road graph unavailable.")
        return
    var before: Dictionary = gameplay_session.snapshot()
    var live: CivicWrongWayLiveMission = WrongWayLiveMission.new() as CivicWrongWayLiveMission
    live.name = "WrongWayLiveMission"
    add_child(live)
    var traffic_system: CivicTrafficSpawner = junction.get("traffic_spawner") as CivicTrafficSpawner
    if not live.configure(self, player, graph, gameplay_session, traffic_system):
        _retire_failed_stage(live, before, "wrong_way", "Wrong-way mission could not stage a clear, safe road scenario.")
        return
    _clear_stage_retry()
    wrong_way_world = live
    _connect_wrong_way_signals(live)
    _on_interaction_message("NEW MISSION: Wrong Way, Wrong Day. Follow the west road to the yellow report post.")
    _refresh_mission_guide()


## GAME-016 starts only after real GAME-012/013 traffic recovery.
func _on_wrong_way_mission_completed() -> void:
    call_deferred("_start_illegal_parking_mission")

func _start_illegal_parking_mission() -> void:
    if get_tree().paused:
        return
    if _checkpoint_save_blocked or is_instance_valid(parking_world) or gameplay_session == null or not is_instance_valid(wrong_way_world) or not wrong_way_world.finished:
        return
    var before: Dictionary = gameplay_session.snapshot()
    var live: CivicIllegalParkingMission = ParkingMission.new() as CivicIllegalParkingMission
    live.name = "IllegalParkingMission"
    add_child(live)
    if not live.configure(self, player, gameplay_session):
        _retire_failed_stage(live, before, "parking", "Illegal parking could not be staged safely.")
        return
    _clear_stage_retry()
    parking_world = live
    _connect_parking_signals(live)
    _on_interaction_message("NEW MISSION: Footpath First. Watch the pedestrian and talk to the nearby car owner.")
    _refresh_mission_guide()

func _connect_parking_signals(live: CivicIllegalParkingMission) -> void:
    if not live.mission_completed.is_connected(_on_parking_mission_completed):
        live.mission_completed.connect(_on_parking_mission_completed)
    if not live.incident_card_requested.is_connected(_on_parking_card_requested):
        live.incident_card_requested.connect(_on_parking_card_requested)
    var feedback_handler: Callable = _on_parking_feedback.bind(live)
    if not live.feedback_changed.is_connected(feedback_handler):
        live.feedback_changed.connect(feedback_handler)

func _on_parking_feedback(message: String, live: CivicIllegalParkingMission) -> void:
    _on_interaction_message(message)
    # Refresh only this exact open card as the real owner/vehicle/witness
    # changes stage. Never retain a stale obstruction claim or choice.
    if _card_source==live and incident_card!=null and incident_card.is_open():
        incident_card.render_card(live.incident_card_state())

## GAME-021 begins only after the real pedestrian has crossed the
## previously occupied footpath, not merely when the owner says yes.
func _on_parking_mission_completed() -> void:
    call_deferred("_start_market_cleanup_mission")

func _start_market_cleanup_mission() -> void:
    if get_tree().paused:
        return
    if _checkpoint_save_blocked or is_instance_valid(cleanup_world) or gameplay_session == null or not is_instance_valid(parking_world) or not parking_world.finished:
        return
    var before: Dictionary = gameplay_session.snapshot()
    var cleanup: CivicMarketCleanupMission = CleanupMission.new() as CivicMarketCleanupMission
    cleanup.name = "MarketCleanupMission"
    add_child(cleanup)
    if not cleanup.configure(self, player, gameplay_session):
        _retire_failed_stage(cleanup, before, "cleanup", "Market Clean-Up could not stage its physical items.")
        return
    _clear_stage_retry()
    cleanup_world = cleanup
    _connect_cleanup_signals(cleanup)
    _on_interaction_message("NEW MISSION: Market Clean-Up Chain. Inspect wrappers and use the limited-capacity green bin.")
    _refresh_mission_guide()

func _connect_cleanup_signals(cleanup: CivicMarketCleanupMission) -> void:
    if not cleanup.mission_completed.is_connected(_on_cleanup_mission_completed):
        cleanup.mission_completed.connect(_on_cleanup_mission_completed)
    if not cleanup.incident_card_requested.is_connected(_on_cleanup_card_requested):
        cleanup.incident_card_requested.connect(_on_cleanup_card_requested)
    if not cleanup.feedback_changed.is_connected(_on_interaction_message):
        cleanup.feedback_changed.connect(_on_interaction_message)

## GAME-022: Free Roam is earned by four real mission completions.
## Scorecard is derived from manager history; reopening cannot grant points.
func _campaign_ready() -> bool:
    if gameplay_session == null or not is_instance_valid(wrong_way_world) or not is_instance_valid(parking_world) or not is_instance_valid(cleanup_world):
        return false
    return DistrictCampaign.can_unlock(gameplay_session.snapshot(), wrong_way_world.snapshot(),
        parking_world.snapshot(), cleanup_world.snapshot())

func _on_cleanup_mission_completed() -> void:
    if not _campaign_ready():
        push_warning("District finale deferred: mission rewards or incident history incomplete")
        return
    free_roam_unlocked = true
    _finale_acknowledged = false
    if district_finale != null:
        district_finale.set_unlocked(true)
    # Save the earned unlock before opening a paused results screen.
    # A failed write leaves the reward in memory and permits a later F5.
    if not _save_gameplay_checkpoint():
        _on_interaction_message("Free Roam unlocked, but autosave was unavailable. Press F5 after continuing.")
    call_deferred("_present_campaign_finale")

func _present_campaign_finale() -> void:
    if _map_open or _dispatch_open or pause_panel.visible or (_marshal_panel != null and _marshal_panel.is_open()):
        return
    if not free_roam_unlocked or not _campaign_ready() or district_finale == null or district_finale.is_open():
        return
    var report: Dictionary = DistrictCampaign.scorecard(gameplay_session.snapshot(),
        wrong_way_world.snapshot(), parking_world.snapshot(), cleanup_world.snapshot())
    if report.is_empty():
        return
    if incident_card != null and incident_card.is_open():
        incident_card.dismiss()
    if not district_finale.present(report):
        return
    lifecycle.set_paused(true)
    pause_panel.visible = false
    if civic_hud != null:
        civic_hud.visible = false
    if mission_guide != null:
        mission_guide.visible = false
    _cancel_mobile_input()
    _set_mobile_controls_visible(false)

func _on_finale_continue() -> void:
    if district_finale == null or not district_finale.is_open() or not free_roam_unlocked:
        return
    _finale_acknowledged = true
    district_finale.dismiss()
    lifecycle.set_paused(false)
    pause_panel.visible = false
    if civic_hud != null:
        civic_hud.visible = true
    if mission_guide != null:
        mission_guide.visible = true
    _set_mobile_controls_visible(true)
    _refresh_mission_guide()
    _start_free_roam_events()
    _on_interaction_message("FREE ROAM UNLOCKED | Explore Market Chowk. Civic events will appear periodically.")
    call_deferred("_save_free_roam_acknowledgement")

## GAME-025 must not affect the original campaign's walker behavior.
## The same toggle applies on Free Roam entry and after checkpoint restore.
func _sync_living_city_npcs() -> void:
    var pedestrians: Node = get_node_or_null("DistrictPedestrians")
    if pedestrians != null and pedestrians.has_method("set_living_city_active"):
        pedestrians.call("set_living_city_active", free_roam_unlocked and _finale_acknowledged)

func _living_city_summary() -> Dictionary:
    var pedestrians: Node = get_node_or_null("DistrictPedestrians")
    if pedestrians != null and pedestrians.has_method("living_city_summary"):
        return pedestrians.call("living_city_summary")
    return {"active": false, "walkers": 0, "activities": {}}

func _start_free_roam_events(saved_state: Dictionary = {}) -> void:
    if not free_roam_unlocked or not _finale_acknowledged or gameplay_session == null or player == null:
        return
    _sync_living_city_npcs()
    if not is_instance_valid(free_roam_world):
        var world: CivicFreeRoamEvents = FreeRoamEvents.new() as CivicFreeRoamEvents
        world.name = "FreeRoamEvents"
        add_child(world)
        if not world.configure(player, gameplay_session):
            world.queue_free()
            push_warning("Free Roam events could not start; district exploration remains available")
            return
        free_roam_world = world
        _connect_free_roam_signals(world)
    if not saved_state.is_empty() and not free_roam_world.restore_checkpoint(saved_state):
        _checkpoint_save_blocked = true
        _on_interaction_message("Free Roam checkpoint could not be restored. Saving is blocked until recovery.")
        return
    if not is_instance_valid(exploration_world):
        var exploration := LivingExploration.new() as CivicLivingCityExploration
        exploration.name = "LivingCityExploration"
        exploration.process_mode = Node.PROCESS_MODE_PAUSABLE
        add_child(exploration)
        if exploration.configure(player):
            exploration_world = exploration
            exploration.zone_discovered.connect(_on_living_city_zone_discovered)
        else:
            exploration.queue_free()
    if dispatch_board != null:
        dispatch_board.set_available(true)
        dispatch_board.update_feed(free_roam_world.dispatch_state())

func _on_living_city_zone_discovered(_zone_id: String, title: String) -> void:
    if not free_roam_unlocked or not _finale_acknowledged:
        return
    _on_interaction_message("NEIGHBORHOOD DISCOVERED | %s | Explore more city landmarks on MAP." % title)
    # Queue a best-effort checkpoint after the discovery callback completes.
    # World/civic preflight remains authoritative; failed saves are not
    # reported as successful and no score is granted for visiting a sign.
    call_deferred("_save_gameplay_checkpoint")

func _on_free_roam_npc_reaction(at: Vector3, kind: String, phase: String, instance_id: int) -> void:
    var walkers: Node = get_node_or_null("DistrictPedestrians")
    if walkers != null and walkers.has_method("react_to_incident"):
        walkers.call("react_to_incident", at, kind, phase, instance_id)

func _on_free_roam_card_requested(state: Dictionary) -> void:
    _show_incident_card(state, free_roam_world)

func _on_free_roam_event_resolved(kind: String) -> void:
    _on_interaction_message("CIVIC ACTION COMPLETE | %s | City scores updated from verified civic action." % kind)
    _refresh_mission_guide()

func _save_free_roam_acknowledgement() -> void:
    if free_roam_unlocked and _finale_acknowledged:
        if not _save_gameplay_checkpoint():
            _on_interaction_message("Free Roam active. Autosave unavailable; try F5 later.")

func _on_finale_replay() -> void:
    if district_finale != null and district_finale.is_open():
        district_finale.dismiss()
    lifecycle.restart_game()

func _on_cleanup_card_requested(state: Dictionary) -> void:
    _show_incident_card(state, cleanup_world)

func _on_parking_card_requested(state: Dictionary) -> void:
    _show_incident_card(state, parking_world)

func _on_incident_card_requested(state: Dictionary) -> void:
    _show_incident_card(state, gameplay_session)

func _on_wrong_way_card_requested(state: Dictionary) -> void:
    _show_incident_card(state, wrong_way_world)

func _show_incident_card(state: Dictionary, source: Node) -> void:
    if get_tree().paused or (_marshal_panel != null and _marshal_panel.is_open()) or incident_card == null or incident_card.is_open() or source == null:
        return
    _card_source = source
    incident_card.present(state)
    _cancel_mobile_input()
    player.set_physics_process(false)
    player.set_process_unhandled_input(false)
    _set_mobile_controls_visible(false)
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _on_incident_card_action(action: String) -> void:
    if incident_card == null or not incident_card.is_open() or not is_instance_valid(_card_source):
        return
    var accepted: bool = bool(_card_source.call("perform_incident_action", player, action))
    var state: Dictionary = _card_source.call("incident_card_state")
    incident_card.render_card(state)
    if accepted and action == "inspect" and not incident_card.report_button.disabled:
        incident_card.report_button.grab_focus()
    elif accepted and ["report", "request_owner", "collect_litter", "deposit_litter", "request_service", "collect_sign", "place_sign", "collect_cone", "store_cone", "record_access_check", "verify_access_route", "report_verified_obstruction", "leave_evidence_clear"].has(action):
        incident_card.close_button.grab_focus()

func _on_incident_card_dismissed() -> void:
    _card_source = null
    player.set_physics_process(true)
    player.set_process_unhandled_input(true)
    _set_mobile_controls_visible(true)
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if OS.has_feature("mobile") else Input.MOUSE_MODE_CAPTURED

## GAME-015: mission directions are based on physical marker positions.
## No live queue values are guessed or modified by the UI.
func _refresh_mission_guide() -> void:
    if mission_guide == null or gameplay_session == null:
        return
    var state: Dictionary = {}
    if free_roam_unlocked:
        if is_instance_valid(free_roam_world):
            state = free_roam_world.guidance_state()
            var city_activity: Dictionary = _living_city_summary()
            if bool(city_activity.get("active", false)):
                var activities: Dictionary = city_activity.get("activities", {})
                state["dialogue"] = "%s\nLIVING CITY | %d residents: %d commuting, %d at market, %d resting, %d heading home." % [
                    str(state.get("dialogue", "")), int(city_activity.get("walkers", 0)),
                    int(activities.get("commute", 0)), int(activities.get("market", 0)),
                    int(activities.get("break", 0)), int(activities.get("return_home", 0))]
        else:
            state = {
                "title": "Free Roam | Market Chowk",
                "objective": "Campaign complete. Explore the city or press F2 / District Results.",
                "speaker": "Neighborhood Radio",
                "dialogue": "Public-space civic activities will appear while you explore.",
                "has_target": false, "recovery_available": false
            }
    elif is_instance_valid(cleanup_world):
        state = cleanup_world.guidance_state()
    elif is_instance_valid(parking_world):
        state = parking_world.guidance_state()
    elif is_instance_valid(wrong_way_world):
        state = wrong_way_world.guidance_state()
    elif gameplay_session.finished:
        state = {
            "title": "Wrong Way, Wrong Day",
            "objective": "Traffic is clearing. Municipal staff are preparing the next incident.",
            "speaker": "Neighborhood Radio",
            "dialogue": "Stay on the sidewalk while city vehicles enter.",
            "has_target": false,
            "recovery_available": false
        }
    else:
        state = gameplay_session.guidance_state()
    if free_roam_unlocked and is_instance_valid(exploration_world):
        var visits: Dictionary = exploration_world.visit_state()
        var recognition: Dictionary = {}
        if is_instance_valid(free_roam_world) and gameplay_session != null:
            recognition = VolunteerProgression.exploration_goal(
                int(visits["count"]), free_roam_world.resolved_total,
                gameplay_session.metrics.processed_events)
        state["dialogue"] = "%s\nEXPLORE | %d / %d landmarks visited. %s" % [
            str(state.get("dialogue", "")), int(visits["count"]), int(visits["total"]),
            "Neighborhood Guide earned!" if bool(recognition.get("earned", false)) else
            "Guide goal: 4 visits and 3 verified civic activities. Open MAP to explore."]
    if free_roam_unlocked and is_instance_valid(market_evidence_practice):
        var practice_guide: Dictionary = market_evidence_practice.guidance_state()
        if not practice_guide.is_empty():
            state = practice_guide
    if is_instance_valid(riverfront_sorting_practice):
        var sorting_guide: Dictionary = riverfront_sorting_practice.guidance_state()
        if not sorting_guide.is_empty(): state=sorting_guide
    if is_instance_valid(station_mall_queue_practice):
        var queue_guide: Dictionary=station_mall_queue_practice.guidance_state()
        if not queue_guide.is_empty():state=queue_guide
    if is_instance_valid(riverfront_driving) and is_instance_valid(riverfront_driving.speed_practice):
        var speed_guide: Dictionary=riverfront_driving.speed_practice.guidance_state()
        if not speed_guide.is_empty():state=speed_guide
    # CALLS-01: only an explicitly accepted, still-live incident owns
    # the GPS mission target. The event itself still advances normally.
    if dispatch_board != null and is_instance_valid(free_roam_world):
        var live_call: Dictionary = free_roam_world.dispatch_state()
        dispatch_board.update_feed(live_call)
        if dispatch_board.accepted_live_call() and (
                bool(live_call.get("has_target", false))):
            state["title"] = "DISPATCH | " + str(live_call.get("title", "Civic call"))
            state["objective"] = str(live_call.get("objective", "Visit incident")) + (
                " | %ds left" % int(live_call.get("seconds_left", 0)))
            state["target"] = live_call["target"]
            state["has_target"] = true
    if not _stage_retry_message.is_empty() and not _pending_story_stage().is_empty():
        state["objective"] = "Preparing the next civic mission."
        state["has_target"] = false
        state["recovery_available"] = true
        state["recovery_reason"] = _stage_retry_message
        state["retry_stage_available"] = not _checkpoint_save_blocked
    var forward: Vector3 = -player.global_transform.basis.z
    if player.camera != null:
        forward = -player.camera.global_transform.basis.z
    mission_guide.update_guide(state, player.global_position, forward)
    if city_map != null:
        city_map.update_position(player.global_position, -player.global_transform.basis.z, state)

func _on_mission_recovery_action(action: String) -> void:
    var pending_stage: bool = not _stage_retry_message.is_empty() and not _pending_story_stage().is_empty()
    if action == "retry_stage" and pending_stage and not _checkpoint_save_blocked:
        _clear_stage_retry()
        call_deferred("_try_pending_story_stage")
        return
    if not pending_stage and (not is_instance_valid(wrong_way_world) or not wrong_way_world.recovery_help_needed()):
        return
    match action:
        "reload_checkpoint":
            if incident_card != null and incident_card.is_open():
                incident_card.dismiss()
            if not _queue_gameplay_checkpoint_load():
                _on_interaction_message("Checkpoint load already pending. You can restart the level instead.")
        "restart_level":
            # Confirmation is handled by the guide's ConfirmationDialog.
            lifecycle.restart_game()

func _cancel_mobile_input() -> void:
    if touch_layer != null and touch_layer.has_method("cancel_active_touches"):
        touch_layer.call("cancel_active_touches")
    if player != null:
        player.cancel_mobile_look()

func _set_mobile_controls_visible(enabled: bool) -> void:
    if touch_layer != null and touch_layer.has_method("set_controls_active"):
        touch_layer.call("set_controls_active", enabled)

## GAME-025: the dispatch board reads actual Free Roam incidents and
## never schedules events, updates scores or changes campaign state.
func _on_dispatch_toggle() -> void:
    if dispatch_board == null or not dispatch_board.enabled:
        return
    if not _dispatch_open:
        if (_marshal_panel != null and _marshal_panel.is_open()) or get_tree().paused or _map_open or (incident_card != null and incident_card.is_open()) or (district_finale != null and district_finale.is_open()):
            return
        if not is_instance_valid(free_roam_world):
            return
        dispatch_board.update_feed(free_roam_world.dispatch_state())
        _cancel_mobile_input()
        _dispatch_open = true
        dispatch_board.set_expanded(true)
        _set_mobile_controls_visible(false)
        if civic_hud != null:
            civic_hud.visible = false
        if mission_guide != null:
            mission_guide.visible = false
        lifecycle.set_paused(true)
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    else:
        _dispatch_open = false
        dispatch_board.set_expanded(false)
        lifecycle.set_paused(false)
        _set_mobile_controls_visible(true)
        if civic_hud != null:
            civic_hud.visible = true
        if mission_guide != null:
            mission_guide.visible = true
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if OS.has_feature("mobile") else Input.MOUSE_MODE_CAPTURED

## Accept only the existing live Free Roam incident. No synthetic
## events, timer reset, score adjustment or extra scheduler.
func _on_dispatch_accept_requested() -> void:
    if not _dispatch_open or dispatch_board == null or (
            not is_instance_valid(free_roam_world)):
        return
    var report: Dictionary = free_roam_world.dispatch_state()
    # Never accept from a cached panel snapshot: re-read the actual
    # incident at click time, then ensure its ID still matches.
    dispatch_board.update_feed(report)
    if not bool(report.get("has_event", false)) or (
            not bool(report.get("has_target", false))):
        return
    if dispatch_board.accept_live_call(int(report.get("call_id", -1))):
        _refresh_mission_guide()
        _on_interaction_message("CALL ACCEPTED | Follow the gold marker on MAP to " + (
            str(report.get("location", "the incident"))))

## MASTER-INT-003: Bind the SAME live road authority used by junction cars.
## Never silently fall back to a permissive responder or an unconfigured
## Traffic controller. This helper is also exercised by the native test.
static func _bind_dispatch_traffic(service: CivicCallServiceResponse,
        graph: CivicRoadGraph, spawner: CivicTrafficSpawner,
        signals: CivicTrafficSignalController,
        reservations: CivicIntersectionReservations) -> bool:
    if not is_instance_valid(service) or not is_instance_valid(spawner) or (
            graph == null or signals == null or reservations == null):
        return false
    if spawner.road_graph != graph or spawner.traffic_signals != signals or (
            spawner.crossing_reservations != reservations):
        return false
    return service.configure_traffic(spawner)

## One municipal responder per accepted, currently live Free Roam call.
## Dispatch does not change incident progress, create rewards, or request
## emergency transport for non-emergency public-space incidents.
func _on_dispatch_service_requested() -> void:
    if not _dispatch_open or dispatch_board == null or (
            not is_instance_valid(free_roam_world)):
        return
    var report: Dictionary = free_roam_world.dispatch_state()
    dispatch_board.update_feed(report)
    if not dispatch_board.accepted_live_call() or (
            not bool(report.get("has_target", false))):
        return
    var call_id: int = int(report.get("call_id", -1))
    if call_id <= 0 or is_instance_valid(_active_call_service):
        return
    var junction: Node = get_node_or_null("FourWayJunction")
    var graph: CivicRoadGraph = junction.get("road_graph") as CivicRoadGraph if (
        junction != null) else null
    var spawner: CivicTrafficSpawner = junction.get("traffic_spawner") as CivicTrafficSpawner if (
        junction != null) else null
    var signals: CivicTrafficSignalController = junction.get("traffic_signals") as CivicTrafficSignalController if (
        junction != null) else null
    var reservations: CivicIntersectionReservations = junction.get("intersection_reservations") as CivicIntersectionReservations if (
        junction != null) else null
    if graph == null or not is_instance_valid(spawner) or signals == null or reservations == null:
        _on_interaction_message("MUNICIPAL SERVICE | Traffic authority unavailable.")
        return
    var kind: String = str(free_roam_world.active_event.get("kind", ""))
    var service: CivicCallServiceResponse = CallServiceResponse.new() as CivicCallServiceResponse
    service.name = "MunicipalCallService"
    service.process_mode = Node.PROCESS_MODE_PAUSABLE
    add_child(service)
    if not service.configure(graph, call_id, kind, report["target"]):
        service.queue_free()
        _on_interaction_message("No safe municipal service route is available yet.")
        return
    # Configure() makes the responder fail closed by default. Bind the live
    # Traffic adapter BEFORE publishing EN ROUTE or allowing its first tick.
    if not _bind_dispatch_traffic(service, graph, spawner, signals, reservations):
        service.retire()
        _on_interaction_message("MUNICIPAL SERVICE | No valid Traffic permission controller.")
        return
    _active_call_service = service
    service.status_changed.connect(_on_dispatch_service_status)
    dispatch_board.service_requested_for(call_id, "EN ROUTE")
    _on_interaction_message("%s SERVICE DISPATCHED | A municipal van is traveling toward the call." % (
        service.service_label))

func _on_dispatch_service_status(value: String) -> void:
    if not is_instance_valid(_active_call_service):
        return
    if dispatch_board != null:
        dispatch_board.service_requested_for(_active_call_service.call_id, value)
    if value == "ON SCENE":
        _on_interaction_message("%s VEHICLE ON SCENE | Complete the civic task yourself." % (
            _active_call_service.service_label))
    elif value == "WAITING FOR CLEAR ROAD":
        _on_interaction_message("MUNICIPAL SERVICE | Delayed by traffic or pedestrians.")
    elif value == "SERVICE UNAVAILABLE":
        _on_interaction_message("MUNICIPAL SERVICE | No safe approach. Retry after traffic clears.")
        _active_call_service = null
    elif value == "SERVICE CLEARED":
        _active_call_service = null

## Retire old responders when the underlying authoritative call ends or
## changes. This never clears or resolves any live civic incident.
func _sync_dispatch_service() -> void:
    if not is_instance_valid(_active_call_service):
        return
    if not is_instance_valid(free_roam_world):
        var stale_service: CivicCallServiceResponse = _active_call_service
        _active_call_service = null
        stale_service.retire()
        return
    var report: Dictionary = free_roam_world.dispatch_state()
    if not bool(report.get("has_event", false)) or (
            int(report.get("call_id", -1)) != _active_call_service.call_id):
        var replaced_service: CivicCallServiceResponse = _active_call_service
        _active_call_service = null
        replaced_service.retire()

func _on_dispatch_route_requested() -> void:
    if not _dispatch_open or dispatch_board == null:
        return
    if not is_instance_valid(free_roam_world):
        return
    var report: Dictionary = free_roam_world.dispatch_state()
    dispatch_board.update_feed(report)
    if not dispatch_board.accepted_live_call() or (
            not bool(report.get("has_target", false))):
        return
    _on_dispatch_toggle()
    if city_map != null:
        city_map._select_location(-1)
        _refresh_mission_guide()
        _on_city_map_toggle()

## Map is a non-gameplay overlay. Pause simulation and cancel all held
## controls while browsing, then resume at the exact same player position.
func _on_city_map_toggle() -> void:
    if not _map_open:
        if (_marshal_panel != null and _marshal_panel.is_open()) or get_tree().paused or _dispatch_open or (incident_card != null and incident_card.is_open()) or (district_finale != null and district_finale.is_open()):
            return
        _cancel_mobile_input()
        _map_open = true
        city_map.set_expanded(true)
        _set_mobile_controls_visible(false)
        if civic_hud != null:
            civic_hud.visible = false
        if mission_guide != null:
            mission_guide.visible = false
        lifecycle.set_paused(true)
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    else:
        _map_open = false
        city_map.set_expanded(false)
        lifecycle.set_paused(false)
        _set_mobile_controls_visible(true)
        if civic_hud != null:
            civic_hud.visible = true
        if mission_guide != null:
            mission_guide.visible = true
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if OS.has_feature("mobile") else Input.MOUSE_MODE_CAPTURED

func _on_mobile_pause_requested() -> void:
    if not get_tree().paused:
        _toggle_pause()

func _on_mobile_interact_requested() -> void:
    if not get_tree().paused and (incident_card == null or not incident_card.is_open()) and (district_finale == null or not district_finale.is_open()):
        player.try_interact()

func _toggle_pause() -> void:
    if _map_open or _dispatch_open or (_marshal_panel != null and _marshal_panel.is_open()) or (_pause_confirmation != null and _pause_confirmation.visible):
        return
    if district_finale != null and district_finale.is_open():
        return
    if incident_card != null and incident_card.is_open():
        incident_card.dismiss()
    if get_tree().paused and not pause_panel.visible:
        return
    _cancel_mobile_input()
    lifecycle.set_paused(not get_tree().paused)
    _set_mobile_controls_visible(not get_tree().paused)
    pause_panel.visible = get_tree().paused
    if pause_panel.visible:
        _refresh_pause_actions()
        var resume := pause_panel.get_node_or_null("VBoxContainer/ResumeButton") as Button
        if resume != null:
            resume.grab_focus()
    if civic_hud != null:
        civic_hud.visible = not get_tree().paused
    if mission_guide != null:
        mission_guide.visible = not get_tree().paused

func _on_resume_pressed() -> void:
    if (_pause_confirmation != null and _pause_confirmation.visible) or not pause_panel.visible or _map_open or _dispatch_open or (district_finale != null and district_finale.is_open()):
        return
    _cancel_mobile_input()
    lifecycle.set_paused(false)
    _set_mobile_controls_visible(true)
    pause_panel.visible = false
    if civic_hud != null:
        civic_hud.visible = true
    if mission_guide != null:
        mission_guide.visible = true

func _setup_pause_actions() -> void:
    _pause_confirmation = ConfirmationDialog.new()
    _pause_confirmation.name = "PauseConfirmation"
    _pause_confirmation.process_mode = Node.PROCESS_MODE_ALWAYS
    _pause_confirmation.confirmed.connect(_confirm_pause_action)
    _pause_confirmation.canceled.connect(func() -> void: _pause_pending_action = "")
    add_child(_pause_confirmation)

func _refresh_pause_actions() -> void:
    var load_button := pause_panel.get_node_or_null("VBoxContainer/CheckpointActions/LoadButton") as Button
    var backup_button := pause_panel.get_node_or_null("VBoxContainer/RecoveryActions/BackupButton") as Button
    var save_button := pause_panel.get_node_or_null("VBoxContainer/CheckpointActions/SaveButton") as Button
    if load_button != null:
        load_button.disabled = not bool(SaveRepo.read_save_detail(checkpoint_path).get("ok", false)) or _checkpoint_load_queue.has_pending()
    if backup_button != null:
        backup_button.disabled = not bool(SaveRepo.read_backup_detail(checkpoint_path).get("ok", false)) or _checkpoint_load_queue.has_pending()
    if save_button != null:
        save_button.disabled = _checkpoint_save_blocked or _checkpoint_load_queue.has_pending()

func _on_pause_save_pressed() -> void:
    if pause_panel.visible and not _map_open and not _dispatch_open:
        _save_gameplay_checkpoint()
        _refresh_pause_actions()

func _on_pause_load_pressed() -> void:
    _request_pause_action("load")

func _on_pause_backup_pressed() -> void:
    _request_pause_action("backup")

func _on_pause_restart_pressed() -> void:
    _request_pause_action("restart")

func _on_menu_pressed() -> void:
    _request_pause_action("menu")

func _request_pause_action(action: String) -> void:
    if _map_open or _dispatch_open or (_marshal_panel != null and _marshal_panel.is_open()) or (district_finale != null and district_finale.is_open()) or _pause_confirmation == null or _pause_confirmation.visible:
        return
    if not pause_panel.visible:
        if action == "load" or action == "backup" or get_tree().paused:
            return
        _toggle_pause()
    if not pause_panel.visible:
        return
    match action:
        "load":
            _pause_confirmation.title = "Load checkpoint?"
            _pause_confirmation.dialog_text = "Replace current unsaved progress with the verified checkpoint?"
        "backup":
            _pause_confirmation.title = "Load previous backup?"
            _pause_confirmation.dialog_text = "Replace unsaved progress with the older verified backup? The primary file stays untouched."
        "restart":
            _pause_confirmation.title = "Restart level?"
            _pause_confirmation.dialog_text = "Restart the city? Unsaved progress will be lost; saved files stay available."
        "menu":
            _pause_confirmation.title = "Return to menu?"
            _pause_confirmation.dialog_text = "Unsaved progress will be lost. Save first if you want to continue later."
        _:
            return
    _pause_pending_action = action
    _pause_confirmation.popup_centered()

func _confirm_pause_action() -> void:
    var action: String = _pause_pending_action
    _pause_pending_action = ""
    if not pause_panel.visible or _map_open or _dispatch_open:
        return
    match action:
        "load": _queue_gameplay_checkpoint_load()
        "backup": _queue_gameplay_checkpoint_load(true)
        "restart": lifecycle.restart_game()
        "menu": lifecycle.return_to_menu()
    _refresh_pause_actions()

func _on_interaction_message(message: String) -> void:
    status_label.text = message
    var pause_status := pause_panel.get_node_or_null("VBoxContainer/PauseStatus") as Label
    if pause_status != null:
        pause_status.text = message
    if civic_hud != null:
        var state := civic_hud.current_state()
        state["feedback"] = message
        civic_hud.render_state(state)

func _process(delta: float) -> void:
    if get_tree().paused:
        return
    if not _checkpoint_save_blocked and not _pending_story_stage().is_empty() and _stage_retry_attempts < MAX_STAGE_RETRIES:
        _wrong_way_retry_elapsed += delta
        if _wrong_way_retry_elapsed >= STAGE_RETRY_SECONDS:
            _wrong_way_retry_elapsed = 0.0
            call_deferred("_try_pending_story_stage")
    _traffic_display_elapsed += delta
    if _traffic_display_elapsed < 0.5 or civic_hud == null:
        return
    _traffic_display_elapsed = 0.0
    _sync_dispatch_service()
    _update_traffic_marshal_assist()
    _refresh_mission_guide()
    var junction := get_node_or_null("FourWayJunction")
    if junction == null:
        return
    var spawner: CivicTrafficSpawner = junction.get("traffic_spawner") as CivicTrafficSpawner
    if spawner == null:
        return
    var metrics: Dictionary = spawner.metrics()
    var state: Dictionary = civic_hud.current_state()
    if is_instance_valid(wrong_way_world):
        metrics["wrong_way_queue"] = wrong_way_world.stopped_count
        metrics["wrong_way_peak"] = wrong_way_world.peak_stopped
        state.merge(wrong_way_world.hud_state(), true)
    if is_instance_valid(parking_world):
        var parking_mission: Dictionary = gameplay_session.missions.missions.get(CivicIllegalParkingMission.MISSION_ID, {})
        state["mission"] = parking_mission.duplicate(true)
        state["incidents"] = 0 if parking_world.finished else 1
        state["feedback"] = parking_world.feedback
        state["scores"] = gameplay_session.metrics.scores.duplicate(true)
        state["reputation"] = gameplay_session.metrics.reputation()
    if is_instance_valid(cleanup_world):
        var cleanup_mission: Dictionary = gameplay_session.missions.missions.get(CivicMarketCleanupMission.MISSION_ID, {})
        state["mission"] = cleanup_mission.duplicate(true)
        state["incidents"] = 0 if cleanup_world.finished else 1
        state["feedback"] = cleanup_world.feedback
        state["scores"] = gameplay_session.metrics.scores.duplicate(true)
        state["reputation"] = gameplay_session.metrics.reputation()
    if free_roam_unlocked:
        state["mission"] = {"id": "district_free_roam", "state": "unlocked",
            "progress": {}, "objectives": []}
        if is_instance_valid(free_roam_world):
            var roam_metrics: Dictionary = free_roam_world.hud_state()
            state.merge(roam_metrics, true)
            state["living_city"] = _living_city_summary()
            if is_instance_valid(exploration_world):
                state["city_discoveries"] = exploration_world.visit_state()
                state["exploration_goal"] = VolunteerProgression.exploration_goal(
                    int(state["city_discoveries"]["count"]), free_roam_world.resolved_total,
                    gameplay_session.metrics.processed_events)
            state["incidents"] = 1 if not free_roam_world.active_event.is_empty() else 0
            state["scores"] = gameplay_session.metrics.scores.duplicate(true)
            state["reputation"] = gameplay_session.metrics.reputation()
            state["feedback"] = free_roam_world.feedback
        else:
            state["incidents"] = 0
            state["feedback"] = "FREE ROAM UNLOCKED  |  F2 District Results"
    if is_instance_valid(riverfront_habits):
        var habit_feedback: String = riverfront_habits.local_feedback()
        if not habit_feedback.is_empty():
            state["feedback"] = habit_feedback
            state["scores"] = gameplay_session.metrics.scores.duplicate(true)
            state["reputation"] = gameplay_session.metrics.reputation()
    if is_instance_valid(riverfront_sorting_practice):
        var sorting_feedback: String = riverfront_sorting_practice.local_feedback()
        if not sorting_feedback.is_empty():
            state["feedback"]=sorting_feedback
            state["scores"]=gameplay_session.metrics.scores.duplicate(true)
            state["reputation"]=gameplay_session.metrics.reputation()
    if is_instance_valid(station_mall_queue_practice):
        var queue_feedback: String=station_mall_queue_practice.local_feedback()
        if not queue_feedback.is_empty():
            state["feedback"]=queue_feedback
            state["scores"]=gameplay_session.metrics.scores.duplicate(true)
            state["reputation"]=gameplay_session.metrics.reputation()
    if is_instance_valid(riverfront_driving):
        var driving_feedback: String = riverfront_driving.local_feedback()
        if not driving_feedback.is_empty():
            state["feedback"] = driving_feedback
            state["scores"] = gameplay_session.metrics.scores.duplicate(true)
            state["reputation"] = gameplay_session.metrics.reputation()
    if is_instance_valid(riverfront_pedestrian_crossing):
        var crossing_feedback: String = riverfront_pedestrian_crossing.local_feedback()
        if not crossing_feedback.is_empty():
            state["feedback"] = crossing_feedback
            state["scores"] = gameplay_session.metrics.scores.duplicate(true)
            state["reputation"] = gameplay_session.metrics.reputation()
    if is_instance_valid(market_evidence_practice):
        var evidence_feedback: String = market_evidence_practice.local_feedback()
        if not evidence_feedback.is_empty():
            state["feedback"] = evidence_feedback
            state["scores"] = gameplay_session.metrics.scores.duplicate(true)
            state["reputation"] = gameplay_session.metrics.reputation()
    state["traffic"] = metrics
    civic_hud.render_state(state)
