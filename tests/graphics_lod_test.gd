extends SceneTree
const LOD = preload("res://scripts/rendering/graphics_lod.gd")

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var root_node := Node3D.new()
    root.add_child(root_node)
    var camera := Camera3D.new()
    root_node.add_child(camera)
    var controller := LOD.new()
    root_node.add_child(controller)
    if not (controller.configure(camera, LOD.Quality.LOW)):
        push_error("Failed requirement (original line 14): controller.configure(camera, LOD.Quality.LOW)")
        quit(1)
        return
    var high := MeshInstance3D.new()
    high.position = Vector3(0, 0, -12)
    root_node.add_child(high)
    var low := MeshInstance3D.new()
    low.position = high.position
    root_node.add_child(low)
    if not (controller.register_mesh(high, low)):
        push_error("Failed requirement (original line 21): controller.register_mesh(high, low)")
        quit(1)
        return
    if not (not controller.register_mesh(high, low)):
        push_error("Failed requirement (original line 22): not controller.register_mesh(high, low)")
        quit(1)
        return
    controller.update_lod()
    if not (high.visible):
        push_error("Failed requirement (original line 24): high.visible")
        quit(1)
        return
    if not (not low.visible):
        push_error("Failed requirement (original line 25): not low.visible")
        quit(1)
        return
    high.position = Vector3(0, 0, -30)
    low.position = high.position
    controller.update_lod()
    if not (not high.visible):
        push_error("Failed requirement (original line 29): not high.visible")
        quit(1)
        return
    if not (low.visible):
        push_error("Failed requirement (original line 30): low.visible")
        quit(1)
        return
    high.position = Vector3(0, 0, -100)
    low.position = high.position
    controller.update_lod()
    if high.visible or not low.visible:
        _fail("distant mesh with a low-detail replacement must keep its proxy visible")
        return
    # Building shells are registered without a low-detail proxy in main.gd.
    # They must never be culled, including on mobile LOW quality.
    var building_shell := MeshInstance3D.new()
    building_shell.name = "BuildingShell"
    root_node.add_child(building_shell)
    if not (controller.register_mesh(building_shell)):
        push_error("Failed requirement (original line 42): controller.register_mesh(building_shell)")
        quit(1)
        return
    for selected_quality in [LOD.Quality.LOW, LOD.Quality.BALANCED, LOD.Quality.HIGH]:
        if not (controller.configure(camera, selected_quality)):
            push_error("Failed requirement (original line 44): controller.configure(camera, selected_quality)")
            quit(1)
            return
        for distance in [12.0, 70.0, 140.0, 400.0]:
            building_shell.position = Vector3(0, 0, -distance)
            controller.update_lod()
            if not building_shell.visible:
                _fail("building without proxy disappeared at distance %s (quality %s)" % [distance, selected_quality])
                return
    if not (controller.configure(camera, LOD.Quality.LOW)):
        push_error("Failed requirement (original line 51): controller.configure(camera, LOD.Quality.LOW)")
        quit(1)
        return
    var light := DirectionalLight3D.new()
    root_node.add_child(light)
    controller.apply_light_budget(root_node)
    if not (not light.shadow_enabled):
        push_error("Failed requirement (original line 55): not light.shadow_enabled")
        quit(1)
        return
    root_node.queue_free()
    print("CIVIC_CHAOS_GRAPHICS_LOD_PASS")
    quit(0)

func _fail(reason: String) -> void:
    push_error(reason)
    quit(1)
