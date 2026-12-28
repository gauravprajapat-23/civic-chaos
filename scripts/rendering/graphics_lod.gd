class_name CivicGraphicsLOD
extends Node
## Distance-based detail swaps and mobile lighting budgets.
## Essential meshes stay visible when no lower-detail proxy exists.
enum Quality { LOW, BALANCED, HIGH }
@export var quality: Quality = Quality.BALANCED
@export var near_distance: float = 28.0
@export var far_distance: float = 70.0
@export var update_interval: float = 0.25
var camera: Camera3D
var tracked: Array[Dictionary] = []
var _elapsed: float = 0.0

func configure(view_camera: Camera3D, selected_quality: Quality) -> bool:
    if view_camera == null or near_distance <= 0.0 or far_distance <= near_distance:
        return false
    camera = view_camera
    quality = selected_quality
    return true

func register_mesh(mesh: MeshInstance3D, low_detail: MeshInstance3D = null) -> bool:
    if mesh == null or not is_instance_valid(mesh):
        return false
    for entry in tracked:
        if entry["high"] == mesh:
            return false
    tracked.append({"high": mesh, "low": low_detail})
    return true

func _process(delta: float) -> void:
    _elapsed += delta
    if _elapsed < update_interval:
        return
    _elapsed = 0.0
    update_lod()

func update_lod() -> void:
    if camera == null or not is_instance_valid(camera):
        return
    var needs_cleanup: bool = false
    # Only a real high/low pair needs a distance computation. Main currently
    # registers essential building shells without replacements.
    var camera_sampled: bool = false
    var camera_position := Vector3.ZERO
    var switch_distance: float = 0.0
    for entry in tracked:
        if not is_instance_valid(entry["high"]):
            needs_cleanup = true
            continue
        var high: MeshInstance3D = entry["high"]
        if is_instance_valid(entry["low"]) and entry["low"] != high:
            var low: MeshInstance3D = entry["low"]
            # Beyond the near LOD range, a low-cost proxy stays visible at
            # *any* distance. The far budget must not remove entire buildings.
            if not camera_sampled:
                camera_position = camera.global_position
                var scale: float = 0.65 if quality == Quality.LOW else 1.5 if quality == Quality.HIGH else 1.0
                switch_distance = near_distance * scale
                camera_sampled = true
            var show_high: bool = camera_position.distance_to(high.global_position) <= switch_distance
            high.visible = show_high
            low.visible = not show_high
        else:
            # An essential mesh is never culled. Avoid redundant writes for
            # already-visible shells while still restoring externally hidden
            # ones exactly as before.
            if not high.visible:
                high.show()
    # Most updates have no freed entries; don't allocate/copy the tracking
    # array each interval. Preserve original order when cleanup is required.
    if needs_cleanup:
        var kept: Array[Dictionary] = []
        for entry in tracked:
            if is_instance_valid(entry["high"]):
                kept.append(entry)
        tracked = kept

func apply_light_budget(root_node: Node) -> void:
    var lights: Array[Light3D] = []
    _collect_lights(root_node, lights)
    var allowed := 1 if quality == Quality.LOW else 2 if quality == Quality.BALANCED else 4
    for index in range(lights.size()):
        lights[index].shadow_enabled = index < allowed and quality != Quality.LOW

func _collect_lights(node: Node, result: Array[Light3D]) -> void:
    if node is Light3D:
        result.append(node)
    for child in node.get_children():
        _collect_lights(child, result)
