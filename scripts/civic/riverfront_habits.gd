class_name CivicRiverfrontHabits
extends Node3D
## Optional civic actions with real objects in the walkable riverfront.
## Only completed habits enter the existing, versioned civic score ledger.
## Short in-progress actions reset when a different checkpoint is loaded.

signal feedback_changed(message: String)

const Target = preload("res://scripts/civic/riverfront_habit_target.gd")
const CharacterArt = preload("res://scripts/rendering/low_poly_character.gd")
const PARK_EVENT: String = "riverfront_habits:recycled_can"
const MALL_EVENT: String = "riverfront_habits:waited_turn"
# Keep the atrium's central city-to-waterfront corridor clear.
const MALL_QUEUE_SHIFT := Vector3(3.65,0,0)
const MAX_REACH: float = 3.0
const WAIT_RADIUS: float = 1.35
const WAIT_TIME: float = 3.2
const AREA_RADIUS: float = 8.0

enum Queue { NOT_JOINED, WAITING, CALLED }

var _player: Node3D
var _session: CivicGameplaySession
var _ledger: CivicCityMetrics
var _park: Node3D
var _mall: Node3D
var _targets: Dictionary = {}
var _carrying_can: bool = false
var sorting_practice: CivicRiverfrontSortingPractice
var queue_practice: CivicStationMallQueuePractice
var _queue: Queue = Queue.NOT_JOINED
var _wait_time: float = 0.0
var _shopper: Node3D
var _shopper_limbs: Dictionary = {}
var _park_feedback: String = ""
var _mall_feedback: String = ""

func configure(actor: Node3D, session: CivicGameplaySession, park_anchor: Node3D, mall_anchor: Node3D) -> bool:
    if not is_inside_tree() or _player != null or actor == null or session == null:
        return false
    if park_anchor == null and mall_anchor == null:
        return false
    process_mode = Node.PROCESS_MODE_PAUSABLE
    _player = actor
    _session = session
    _park = park_anchor
    _mall = mall_anchor
    if is_instance_valid(_park):
        _build_park()
    if is_instance_valid(_mall):
        _build_mall()
    _sync_ledger()
    return true

func _process(delta: float) -> void:
    if not is_instance_valid(_session) or not is_instance_valid(_player):
        return
    _sync_ledger()
    if is_instance_valid(_park) and _carrying_can and _player.global_position.distance_to(_park.global_position) > 22.0:
        _carrying_can = false
        _park_feedback = ""
        _refresh_props()
    if not is_instance_valid(_mall) or _queue == Queue.NOT_JOINED:
        return
    if _on_vehicle() or _player.global_position.distance_to(_mall.global_position) > AREA_RADIUS:
        _reset_queue()
        return
    if _queue != Queue.WAITING:
        return
    var waiting_spot: Node3D = _targets.get("join")
    if _player.global_position.distance_to(waiting_spot.global_position) > WAIT_RADIUS:
        _reset_queue()
        _mall_message("You stepped out of the queue. Return to the wait mark to join again.")
        return
    _wait_time = minf(_wait_time + maxf(0.0, delta), WAIT_TIME)
    _update_shopper(_wait_time)
    if _wait_time >= WAIT_TIME:
        _queue = Queue.CALLED
        _refresh_props()
        _mall_message("Your turn! Walk up to the counter and use it.")

func local_feedback() -> String:
    if not is_instance_valid(_player) or _on_vehicle():
        return ""
    if _inside(_park):
        if _park_done():
            return "Riverfront Park | Clean spot. Keep recyclables out of general waste."
        return _park_feedback if not _park_feedback.is_empty() else "Riverfront Park | Use the discarded can, then choose a bin."
    if _inside(_mall):
        if _mall_done():
            return "Station Mall | Thanks for waiting your turn."
        return _mall_feedback if not _mall_feedback.is_empty() else "Station Mall | Use the wait mark to join the queue."
    return ""

func _inside(anchor: Node3D) -> bool:
    return is_instance_valid(anchor) and _player.global_position.distance_to(anchor.global_position) <= AREA_RADIUS

func _on_vehicle() -> bool:
    if not (_player is CivicPlayerController):
        return false
    var controller := _player as CivicPlayerController
    return is_instance_valid(controller.ridden_bike) or is_instance_valid(controller.city_car)

func _park_done() -> bool:
    return _ledger != null and _ledger.processed_events.has(PARK_EVENT)

func _mall_done() -> bool:
    return _ledger != null and _ledger.processed_events.has(MALL_EVENT)

func _sync_ledger() -> void:
    if _ledger == _session.metrics:
        return
    _ledger = _session.metrics # GameplaySession replaces this object after a restore.
    _carrying_can = false
    _park_feedback = ""
    _reset_queue()

func _reset_queue() -> void:
    _queue = Queue.NOT_JOINED
    _wait_time = 0.0
    _mall_feedback = ""
    _update_shopper(0.0)
    _refresh_props()

func _refresh_props() -> void:
    if _targets.has("can"):
        _targets["can"].set_available(not _carrying_can and not _park_done())
        _targets["recycle"].label.text = "CAN RECYCLED" if _park_done() else "CANS & BOTTLES"
        if is_instance_valid(sorting_practice): sorting_practice.refresh_bin_labels()
    if _targets.has("join"):
        _targets["join"].label.text = "QUEUE COMPLETE" if _mall_done() else (
            "WAIT HERE" if _queue == Queue.WAITING else
            ("YOUR TURN" if _queue == Queue.CALLED else "JOIN QUEUE"))
        _targets["desk"].label.text = "YOUR TURN: USE" if _queue == Queue.CALLED and not _mall_done() else "SERVICE COUNTER"
        if is_instance_valid(queue_practice):queue_practice.refresh_original_labels()
    if is_instance_valid(_shopper):
        _shopper.visible = _queue != Queue.CALLED and not _mall_done()

func _activate(actor: Node, action: String) -> void:
    if actor != _player or not is_instance_valid(_session) or _on_vehicle():
        return
    var target: Node3D = _targets.get(action)
    if not is_instance_valid(target) or not target.visible or _player.global_position.distance_to(target.global_position) > MAX_REACH:
        return
    _sync_ledger()
    if action in ["can", "rubbish", "recycle"]:
        if action!="can" and is_instance_valid(sorting_practice) and sorting_practice.use_bin(actor,action): return
        _park_action(action)
    elif action in ["join", "desk"]:
        if is_instance_valid(queue_practice) and queue_practice.use_original_target(actor,action):return
        _mall_action(action)

func _park_action(action: String) -> void:
    if _park_done():
        _park_message("This spot is clean. Your recycling credit is already saved.")
        return
    if action == "can" and not _carrying_can:
        _carrying_can = true
        _refresh_props()
        _park_message("You picked up an empty drink can. Which bin takes cans and bottles?")
        return
    if not _carrying_can:
        _park_message("Pick up the empty drink can beside the path first.")
        return
    if action == "rubbish":
        _park_message("This bin is for general waste. Keep the can and try the Cans & Bottles bin.")
    elif action == "recycle" and _award(PARK_EVENT, {"trust": 6, "cooperation": 8}, "riverfront_can_sorted"):
        _carrying_can = false
        _refresh_props()
        _park_message("Can recycled! You kept the footpath tidy and spared a recyclable from general waste.")

func _mall_action(action: String) -> void:
    if _mall_done():
        _mall_message("You already earned credit for waiting your turn here.")
        return
    if action == "join":
        if _queue == Queue.CALLED:
            _mall_message("The other shopper is finished. Walk up to the counter.")
        elif _queue == Queue.WAITING:
            _mall_message("Stay on the wait mark while the shopper ahead is served.")
        elif _player.global_position.distance_to((_targets["join"] as Node3D).global_position) <= WAIT_RADIUS:
            _queue = Queue.WAITING
            _wait_time = 0.0
            _refresh_props()
            _mall_message("You joined behind the shopper. Stay here until it’s your turn.")
        else:
            _mall_message("Stand on the marked wait spot, then use it to join the queue.")
    elif _queue != Queue.CALLED:
        _mall_message("Someone ahead of you is still being served. Use the wait mark and wait your turn.")
    elif _award(MALL_EVENT, {"trust": 5, "cooperation": 8}, "station_mall_queue_respected"):
        _refresh_props()
        _mall_message("Your turn was served. Waiting kept access to the counter fair.")

func _award(event_id: String, changes: Dictionary, reason: String) -> bool:
    return _ledger.apply_outcome(event_id, maxi(_session.tick, _ledger.last_tick), changes, reason)

func _park_message(message: String) -> void:
    _park_feedback = message
    feedback_changed.emit("Riverfront Park | " + message)

func _mall_message(message: String) -> void:
    _mall_feedback = message
    feedback_changed.emit("Station Mall | " + message)

func _target(anchor: Node3D, id: String, title: String, offset: Vector3, extent: Vector3, label_y: float) -> CivicRiverfrontHabitTarget:
    var prop := Target.new() as CivicRiverfrontHabitTarget
    prop.name = id.capitalize().replace(" ", "")
    prop.position = offset
    anchor.add_child(prop)
    prop.configure(id, title, extent, label_y)
    prop.activated.connect(_activate)
    _targets[id] = prop
    return prop

func _build_park() -> void:
    var can := _target(_park, "can", "DISCARDED CAN", Vector3(-1.6, 0, 0), Vector3(0.55, 0.35, 0.55), 0.84)
    var shell := CylinderMesh.new()
    shell.top_radius = 0.115
    shell.bottom_radius = 0.115
    shell.height = 0.30
    shell.radial_segments = 10
    var can_mesh := _mesh(can, shell, Vector3(0, 0.14, 0), Color("#df7c30"))
    can_mesh.rotation.z = -PI / 2.0
    var cap := CylinderMesh.new()
    cap.top_radius = 0.117
    cap.bottom_radius = 0.117
    cap.height = 0.045
    cap.radial_segments = 10
    _mesh(can_mesh, cap, Vector3(0, 0.142, 0), Color("#dadadd"))
    _bin("recycle", "CANS & BOTTLES", Vector3(1.8, 0, 0.2), Color("#1b6857"))
    _bin("rubbish", "GENERAL WASTE", Vector3(3.5, 0, 0.2), Color("#384653"))

func _bin(id: String, title: String, offset: Vector3, paint: Color) -> void:
    var bin := _target(_park, id, title, offset, Vector3(0.84, 1.18, 0.74), 1.45)
    _box(bin, Vector3(0, 0.52, 0), Vector3(0.76, 1.03, 0.66), paint)
    _box(bin, Vector3(0, 1.04, 0), Vector3(0.82, 0.12, 0.72), paint.lightened(0.17))
    _box(bin, Vector3(0, 1.105, 0.02), Vector3(0.50, 0.015, 0.18), Color("#152126"))
    _box(bin, Vector3(0, 0.71, 0.334), Vector3(0.30, 0.19, 0.008), Color("#e5ebd1"))

func _build_mall() -> void:
    var wait := _target(_mall, "join", "JOIN QUEUE", MALL_QUEUE_SHIFT + Vector3(-1.6, 0, 0.6), Vector3(1.22, 0.28, 1.10), 1.04)
    _box(wait, Vector3(0, 0.015, 0), Vector3(1.20, 0.024, 1.09), Color("#315683"))
    for bar in [-0.18, 0.18]:
        _box(wait, Vector3(bar, 0.030, 0), Vector3(0.13, 0.010, 0.36), Color("#cbdaf2"))
    var desk := _target(_mall, "desk", "SERVICE COUNTER", MALL_QUEUE_SHIFT + Vector3(0, 0, -2.8), Vector3(1.72, 1.14, 0.84), 1.46)
    _box(desk, Vector3(0, 0.49, 0), Vector3(1.68, 0.98, 0.76), Color("#475b72"))
    _box(desk, Vector3(0, 1.03, 0), Vector3(1.82, 0.12, 0.90), Color("#dccfc0"))
    _box(desk, Vector3(-0.4, 1.21, -0.16), Vector3(0.32, 0.25, 0.12), Color("#252e36"))
    # The service desk remains visibly staffed independently of the lesson
    # lifecycle. It is not another queued body or interaction/reward target.
    CharacterArt.add_attendant(_mall, "QueueServiceAttendant",
        MALL_QUEUE_SHIFT + Vector3(.60,-.075,-3.95), PI,
        Color("#397b79"), Color("#ad7251"), Color("#f1e4bb"))
    _shopper = Node3D.new()
    _shopper.name = "QueuedShopper"
    _mall.add_child(_shopper)
    _shopper_limbs = CharacterArt.build(_shopper, Color("#6f5ba9"), Color("#b97d5d"), Color("#303f51"), Color("#ded4ed"))

func _update_shopper(elapsed: float) -> void:
    if not is_instance_valid(_shopper):
        return
    var start := MALL_QUEUE_SHIFT + Vector3(0, 0, -1.30)
    var at_counter := MALL_QUEUE_SHIFT + Vector3(0, 0, -1.92)
    var exit := MALL_QUEUE_SHIFT + Vector3(1.55, 0, 0.88)
    var still: bool = elapsed >= 0.6 and elapsed <= 1.6
    if elapsed < 0.6:
        _shopper.position = start.lerp(at_counter, clampf(elapsed / 0.6, 0.0, 1.0))
        _shopper.rotation.y = 0.0
    elif still:
        _shopper.position = at_counter
    else:
        _shopper.position = at_counter.lerp(exit, clampf((elapsed - 1.6) / (WAIT_TIME - 1.6), 0.0, 1.0))
        _shopper.rotation.y = atan2(-(exit.x - at_counter.x), -(exit.z - at_counter.z))
    var swing := 0.0 if still else sin(elapsed * 13.0) * 0.28
    (_shopper_limbs["LeftLeg"] as Node3D).rotation.x = swing
    (_shopper_limbs["RightLeg"] as Node3D).rotation.x = -swing
    (_shopper_limbs["LeftArm"] as Node3D).rotation.x = -swing * 0.65
    (_shopper_limbs["RightArm"] as Node3D).rotation.x = swing * 0.65

func _box(parent: Node3D, at: Vector3, size: Vector3, color: Color) -> void:
    var box := BoxMesh.new()
    box.size = size
    _mesh(parent, box, at, color)

func _mesh(parent: Node3D, model: Mesh, at: Vector3, color: Color) -> MeshInstance3D:
    var instance := MeshInstance3D.new()
    instance.position = at
    instance.mesh = model
    var paint := StandardMaterial3D.new()
    paint.albedo_color = color
    paint.roughness = 0.9
    instance.material_override = paint
    instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    parent.add_child(instance)
    return instance
