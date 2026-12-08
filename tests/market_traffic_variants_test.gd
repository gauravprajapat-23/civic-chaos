extends SceneTree

const Car = preload("res://scenes/traffic/vehicle_agent.tscn")
const Junction = preload("res://scripts/world/junction_builder.gd")

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var car := Car.instantiate() as CivicVehicleAgent
    root.add_child(car)
    var visuals := car.get_node("DetailVisuals") as CivicVehicleVisuals
    var graph := Junction.make_city_graph()
    var profile := CivicVehicleProfile.new()
    for lane: int in [105, 108, 109, 105]:
        if not car.configure(graph, PackedInt32Array([lane]), profile):
            push_error("Cannot start traffic on lane %d" % lane)
            quit(1)
            return
        var taxi := visuals.get_node_or_null("MarketTaxi") as Node3D
        var carrier := visuals.get_node_or_null("ParcelCarrier") as Node3D
        if (taxi != null) != (lane == 105) or (carrier != null) != (lane == 108):
            push_error("Unexpected service vehicle on lane %d" % lane)
            quit(1)
            return
        var trim := taxi if taxi != null else carrier
        if trim != null:
            visuals.set_detail_level(visuals.DETAIL_FAR)
            if trim.visible:
                push_error("Distant service trim still visible")
                quit(1)
                return
            visuals.set_detail_level(visuals.DETAIL_NEAR)
            if not trim.visible:
                push_error("Near service trim missing")
                quit(1)
                return
    print("CIVIC_CHAOS_MARKET_TRAFFIC_VARIANTS_PASS")
    quit(0)
