extends SceneTree
const Infill = preload("res://scripts/world/city_block_infill.gd")
const Network = preload("res://scripts/world/city_network_definition.gd")
const Shell = preload("res://scenes/world/neighborhood.tscn")
var count: int
var failures: int

func _initialize() -> void:
    call_deferred("_run")

func expect(ok: bool, label: String) -> void:
    count += 1
    if not ok:
        failures += 1
        push_error(label)

func _run() -> void:
    var district := Shell.instantiate()
    root.add_child(district)
    await physics_frame
    var lots: Array[Dictionary] = Infill.lots()
    var styles: Dictionary = {}
    var quadrants: Dictionary = {}
    var roads: Array[Dictionary] = Network.roads()
    var reserved: Array[Rect2] = Infill.protected_plots()
    var group: Node3D = district.get_node_or_null("CityBlockInfill")
    expect(lots.size() == 35 and group != null and group.get_child_count() == lots.size(),
        "all 35 vetted building lots are actually instantiated")
    for lot in lots:
        var footprint: Rect2 = lot["footprint"]
        var center: Vector3 = lot["center"]
        styles[lot["style"]] = true
        quadrants[Vector2i(signi(int(center.x)),signi(int(center.z)))] = true
        var clear := true
        for keep in reserved:
            if keep.intersects(footprint.grow(2.2)):
                clear = false
                break
        expect(clear and Infill.clears_streets(footprint,roads),
            "lot preserves roads, sidewalks, garden and public plots")
        reserved.append(footprint)
        var body: Node3D = group.get_node("CityInfill_" + str(lot["id"]))
        expect(body is StaticBody3D and body.get_child_count()==3,
            "one shell and collider, with a separate facade group")
        var facade: MeshInstance3D = body.get_node("World002Facade/ArchitecturalDetail")
        expect(facade.mesh != null and facade.mesh.get_surface_count()==1
            and facade.mesh.get_aabb().end.y > float(lot["size"].y)*0.5,
            "one batched facade mesh with visible roof form")
    expect(styles.size() >= 5 and quadrants.size()==4,"visible variety across all four city quadrants")
    district.free()
    print("CIVIC_CITY_BLOCK_INFILL %d checks, %d failures; %d new buildings, %d styles" % [count,failures,lots.size(),styles.size()])
    quit(0 if failures==0 else 1)
