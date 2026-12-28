@tool
extends RefCounted
## EC-03 single reviewed vacant lot, appended to the canonical city only.
## No preserved world geometry, traffic path or public-space land is replaced.
const CharacterArt = preload("res://scripts/rendering/low_poly_character.gd")
const Kit = preload("res://scripts/world/enterable_venue_kit.gd")
const RoadLayout = preload("res://scripts/world/city_road_layout.gd")
const Infill = preload("res://scripts/world/city_block_infill.gd")
const Network = preload("res://scripts/world/city_network_definition.gd")
const VENUE_ID := "southeast_corner_grocer"
const DOOR_ID := "entrance"
const NODE_NAME := "SoutheastCornerGrocer"
const ORIGIN := Vector3(33.0, 0.0, 33.0)
const HEADING := -PI * 0.5
const BODY := Rect2(28.25, 28.25, 9.50, 9.50)
const APPROACH := Rect2(37.65, 31.45, 3.10, 3.10)
const SIDEWALK := Vector3(41.0, 0.0, 33.0)

## Run only during district construction. The static geometry guard catches
## changed authored lots before creating a new overlapping building; the
## full-city actual physics/route fixture is an independent acceptance gate.
static func _geometry_clear(node: Node) -> bool:
    var bounds := AABB()
    var inspect_bounds := false
    if node is MeshInstance3D and node.mesh != null:
        bounds = node.global_transform * node.mesh.get_aabb()
        inspect_bounds = true
    elif node is CollisionShape3D and not node.disabled and node.shape != null:
        # Use the real shape debug mesh bounds, not just its center. This is
        # construction-time only, never a per-frame player/traffic operation.
        if node.shape is BoxShape3D:
            var size: Vector3 = node.shape.size
            bounds = node.global_transform * AABB(-size*0.5,size)
        else:
            var mesh: ArrayMesh = (node.shape as Shape3D).get_debug_mesh()
            if mesh == null:
                return false
            bounds = node.global_transform * mesh.get_aabb()
        inspect_bounds = true
    if inspect_bounds and bounds.end.y > 0.16 and bounds.position.y < 4.0:
        var rect := Rect2(bounds.position.x,bounds.position.z,bounds.size.x,bounds.size.z)
        if rect.intersects(BODY.grow(0.5)) or rect.intersects(APPROACH):
            return false
    for child in node.get_children():
        if not _geometry_clear(child):
            return false
    return true

static func site_clear(district: Node3D) -> bool:
    if district == null or not district.is_inside_tree() or not district.global_transform.is_equal_approx(Transform3D.IDENTITY):
        return false
    if not Infill.clears_streets(BODY,Network.roads()):
        return false
    for rect in Infill.protected_plots():
        if BODY.grow(0.5).intersects(rect) or APPROACH.intersects(rect):
            return false
    for layout in Infill.lots():
        if BODY.grow(0.5).intersects(layout.footprint) or APPROACH.intersects(layout.footprint):
            return false
    return _geometry_clear(district)

static func build(district: Node3D, extent: float, road_width: float,
        sidewalk_width: float, starts_open: bool = true) -> Node3D:
    if district == null or not district.is_inside_tree():
        return null
    if (not RoadLayout.valid_district_dimensions(extent,road_width)
            or not is_equal_approx(sidewalk_width,2.0)
            or district.get_node_or_null(NODE_NAME) != null
            or not site_clear(district)):
        return null
    var venue := Kit.build(district, NODE_NAME, ORIGIN, "store", HEADING, starts_open)
    if venue == null:
        return null
    var door := venue.get_node_or_null("EntranceDoor")
    if door == null:
        venue.free()
        return null
    venue.set_meta("venue_id", VENUE_ID)
    if not door.call("register_checkpoint_identity", VENUE_ID, DOOR_ID):
        venue.free()
        return null
    door.set_meta("venue_id", VENUE_ID)
    door.set_meta("door_id", DOOR_ID)
    # Existing checkout, no new transaction or obstruction. Local coordinates
    # follow the actual venue heading, rather than a world-space guess.
    CharacterArt.add_attendant(venue,"GrocerAttendant",Vector3(2.75,Kit.FLOOR,4.15),0.0,
        Color("#527c5d"),Color("#9e6548"),Color("#f0d8ad"))
    return venue
