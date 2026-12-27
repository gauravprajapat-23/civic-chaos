@tool
class_name CivicNeighborhood
extends Node3D
## Reusable deterministic district around the existing four-way junction.
## The playable traffic graph and district roads share one set of city axes.
const CityNetwork = preload("res://scripts/world/city_network_definition.gd")
const CityRoadLayout = preload("res://scripts/world/city_road_layout.gd")
const OrganicRoad = preload("res://scripts/world/organic_road_geometry.gd")
const Details = preload("res://scripts/world/neighborhood_details.gd")
const MarketChowkProps = preload("res://scripts/world/market_chowk_props.gd")
const World002Layout = preload("res://scripts/world/world_002_building_layout.gd")
const World002Facades = preload("res://scripts/world/world_002_facade_identity.gd")
const South = preload("res://scripts/world/world_005_south_riverfront.gd")
const PilotHouse = preload("res://scripts/world/world_007_pilot_house.gd")
const CornerGrocer = preload("res://scripts/world/world_008_corner_grocer.gd")
const NorthYard = preload("res://scripts/world/world_003_north_yard.gd")
const CityInfill = preload("res://scripts/world/city_block_infill.gd")
const World002Spaces = preload("res://scripts/world/world_002_public_spaces.gd")
const World002Curves = preload("res://scripts/world/world_002_road_curves.gd")
const NeighborhoodLink = preload("res://scripts/world/world_002_neighborhood_connector.gd")
@export var district_extent: float = 120.0
@export var road_width: float = 8.0
@export var sidewalk_width: float = 2.0
@export var building_height: float = 8.0

func _ready() -> void:
    rebuild()

func rebuild() -> void:
    for child in get_children():
        child.free()
    if district_extent < 20.0 or road_width < 4.0 or sidewalk_width < 1.0:
        push_warning("Invalid neighborhood dimensions")
        return
    if not CityRoadLayout.valid_district_dimensions(district_extent, road_width):
        push_warning("This district preset differs from the playable city traffic grid; road alignment requires matching axes/width")
    var half := district_extent
    var road_half := road_width * 0.5
    var terrain_half: float = half + 24.0
    _block("TerrainGround", Vector3(0, -0.30, 0), Vector3(terrain_half * 2.0, 0.5, terrain_half * 2.0))
    _world_boundary(terrain_half)
    if NorthYard.enabled(district_extent, road_width):
        NorthYard.build(self)
        South.build(self)
    _block("NorthRoad", Vector3(0, -0.005, -half * 0.5), Vector3(road_width, 0.08, half))
    _block("SouthRoad", Vector3(0, -0.005, half * 0.5), Vector3(road_width, 0.08, half))
    _block("EastRoad", Vector3(half * 0.5, -0.012, 0), Vector3(half, 0.08, road_width))
    _block("WestRoad", Vector3(-half * 0.5, -0.012, 0), Vector3(half, 0.08, road_width))
    # ROAD-FIX-01: walkable, solid slabs *between* intersections.
    # Never span an east/west road with the north/south sidewalk (or vice versa).
    # Leave a full carriageway plus 1.5 m turning clearance at each cross street.
    _sidewalk_sections(half, road_half)
    for x in [-1, 1]:
        for z in [-1, 1]:
            var variation: int = (int(x) + 1) / 2 + (int(z) + 1)
            var height: float = building_height * [1.0, 1.25, 0.85, 1.5][variation]
            var width: float = [10.0, 9.0, 11.0, 9.5][variation]
            var center := Vector3(float(x) * (road_half + 9.0), height * 0.5, float(z) * (road_half + 9.0))
            var label := "Building_%d_%d" % [x, z]
            if x == -1 and z == 1 and CityRoadLayout.valid_district_dimensions(district_extent, road_width) and is_equal_approx(sidewalk_width, 2.0):
                PilotHouse.build(self, label, Vector3(center.x, 0.0, center.z))
            else:
                _block(label, center, Vector3(width, height, width))
    _outer_blocks(half)
    _northwest_replacement_streets()
    _organic_road_pilot()
    _world002_east_curves()
    _world002_connected_roads()
    _lane_markings(half, road_half)
    _curb_accents(half, road_half)
    _stop_bars(road_half)
    _challenge_road_markings()
    # Purely visual neighborhood identity; roads, curb collision and saved
    # mission anchors stay owned by their existing systems.
    Details.build(self)
    # WORLD-002B: visual-only public spaces in validated empty blocks.
    World002Spaces.build(self)
    if CityRoadLayout.valid_district_dimensions(district_extent, road_width):
        CityInfill.build(self)
        if is_equal_approx(sidewalk_width, 2.0):
            MarketChowkProps.build(self)
    # Paint individual zebra stripes instead of a single white slab.
    var crossing_material := _material(Color(0.96, 0.96, 0.91))
    for arm in range(4):
        var crossing := Node3D.new()
        crossing.name = "Crossing_%d" % arm
        var offset: float = road_half + sidewalk_width + 2.0
        crossing.position = [
            Vector3(0, 0.055, -offset), Vector3(offset, 0.055, 0),
            Vector3(0, 0.055, offset), Vector3(-offset, 0.055, 0)
        ][arm]
        add_child(crossing)
        for stripe_index in range(7):
            var stripe := MeshInstance3D.new()
            stripe.name = "ZebraStripe_%d" % stripe_index
            var stripe_mesh := BoxMesh.new()
            var across: float = -3.2 + float(stripe_index) * 1.05
            if arm % 2 == 0:
                stripe_mesh.size = Vector3(0.62, 0.012, 1.8)
                stripe.position.x = across
            else:
                stripe_mesh.size = Vector3(1.8, 0.012, 0.62)
                stripe.position.z = across
            stripe.mesh = stripe_mesh
            stripe.material_override = crossing_material
            crossing.add_child(stripe)
    var info_scene := load("res://scenes/world/interaction_marker.tscn") as PackedScene
    if info_scene != null:
        var info := info_scene.instantiate() as Node3D
        info.name = "DistrictInfoPoint"
        info.position = Vector3(road_half + sidewalk_width + 1.0, 0.2, -12)
        add_child(info)
    # EC-03: one independently cleared, stable-ID venue. Append only.
    if CityRoadLayout.valid_district_dimensions(district_extent,road_width) and is_equal_approx(sidewalk_width,2.0):
        if CornerGrocer.build(self,district_extent,road_width,sidewalk_width) == null:
            push_warning("Corner grocer lot no longer clears existing city geometry; venue not registered")

## MAP-CHALLENGE-01: warning stripes, chevrons and roadside S-bend
## boards match the lane graph. These are visual-only: no collider or
## traversable road obstruction, so the past gridlock bugs stay fixed.
func _challenge_road_markings() -> void:
    var yellow := _material(Color(1.0, 0.73, 0.16))
    var white := _material(Color(0.96, 0.93, 0.82))
    var dark := _material(Color(0.15, 0.17, 0.18))
    var index: int = 0
    for section in CityNetwork.roads():
        if not bool(section["challenge"]):
            continue
        var start: Vector3 = section["start"]
        var finish: Vector3 = section["end"]
        var axis: Vector3 = (finish - start).normalized()
        var right: Vector3 = Vector3(-axis.z, 0, axis.x)
        var perpendicular: float = atan2(-axis.x, -axis.z)
        var mid: Vector3 = (start + finish) * 0.5
        # The visual arrows sit on the asphalt and indicate the REAL bend
        # ahead. They must not create a static physical blocker.
        for step in range(3):
            var along: float = 0.30 + 0.20 * float(step)
            var position: Vector3 = start.lerp(finish, along)
            var marker: MeshInstance3D = MeshInstance3D.new()
            marker.name = "ChicaneChevron_%d_%d" % [index, step]
            marker.mesh = BoxMesh.new()
            (marker.mesh as BoxMesh).size = Vector3(0.15, 0.012, 1.2)
            marker.position = position + Vector3.UP * 0.061
            marker.rotation.y = perpendicular + PI * 0.25 * (1.0 if step != 1 else -1.0)
            marker.material_override = yellow
            marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            add_child(marker)
        # Keep the board beyond the road's 4m half-width, with no
        # collider: it is environmental guidance rather than a trap.
        var board := Node3D.new()
        board.name = "ChicaneWarning_%d" % index
        board.position = mid + right * 6.2
        add_child(board)
        _facade_panel(board, "WarningPole", Vector3(0, 1.0, 0),
            Vector3(0.12, 2.0, 0.12), dark)
        var warning := MeshInstance3D.new()
        warning.name = "S_Bend_Sign"
        var sign_mesh := BoxMesh.new()
        sign_mesh.size = Vector3(1.5, 0.95, 0.10)
        warning.mesh = sign_mesh
        warning.position = Vector3(0, 2.1, 0)
        warning.rotation.y = perpendicular
        warning.material_override = yellow
        board.add_child(warning)
        var turn_label := Label3D.new()
        turn_label.name = "SharpTurnLabel"
        turn_label.text = "S BEND"
        turn_label.font_size = 36
        turn_label.pixel_size = 0.005
        turn_label.position = Vector3(0, 2.1, 0.08)
        turn_label.rotation.y = perpendicular
        board.add_child(turn_label)
        index += 1

func _sidewalk_sections(half: float, road_half: float) -> void:
    var spans: Array[Vector2] = CityRoadLayout.sidewalk_intervals(half, road_half)
    for side in [-1, 1]:
        var offset: float = float(side) * (road_half + sidewalk_width * 0.5)
        for index in range(spans.size()):
            var interval: Vector2 = spans[index]
            var length: float = interval.y - interval.x
            var middle: float = (interval.x + interval.y) * 0.5
            # ROAD-FOOTPATH-01: make the walking/cycling transition
            # continuous instead of an abrupt 20 cm collision lip.
            # The adjoining central road has top Y = 0.035. Preserve
            # real, solid footpath support at exactly the same elevation.
            # Decorative curb strips below have NO physics collider.
            const WALKWAY_TOP_Y: float = 0.035
            const WALKWAY_THICKNESS: float = 0.04
            var walkway_center_y: float = WALKWAY_TOP_Y - WALKWAY_THICKNESS * 0.5
            _block("SidewalkX%d_%d" % [side, index],
                Vector3(offset, walkway_center_y, middle),
                Vector3(sidewalk_width, WALKWAY_THICKNESS, length))
            _block("SidewalkZ%d_%d" % [side, index],
                Vector3(middle, walkway_center_y, offset),
                Vector3(length, WALKWAY_THICKNESS, sidewalk_width))

func _outer_blocks(half: float) -> void:
    # The 5x5 city graph drives on x/z = 0, +/-46 and +/-120. Paint *every*
    # noncentral axis, including perimeter streets, using the graph's
    # shared grid. Keep historical SecondaryRoad_* names for scene contracts.
    # Road caps extend beyond the far junctions to support lane turns.
    var span: float = CityRoadLayout.road_span_m(road_width)
    for axis in CityRoadLayout.coordinates():
        if is_zero_approx(axis):
            continue # Existing North/South/East/West roads form axis zero.
        var side: int = -1 if axis < 0.0 else 1
        var category: String = "PerimeterRoad" if CityRoadLayout.is_perimeter_axis(axis) else "SecondaryRoad"
        if is_equal_approx(axis, -CityRoadLayout.EXTENT_M):
            # Organic pilot replaces just z=-120..-46; avoid leaving the
            # original straight asphalt/collider across the new bend.
            var continuing_start: float = -CityRoadLayout.SECONDARY_M
            var continuing_end: float = CityRoadLayout.EXTENT_M + road_width * 0.5
            _block("%s_NS_%d" % [category, side],
                Vector3(axis, -0.018, (continuing_start + continuing_end) * 0.5),
                Vector3(road_width, 0.08, continuing_end - continuing_start))
            _block("PerimeterRoad_PilotCap", Vector3(axis, -0.018,
                -CityRoadLayout.EXTENT_M - road_width * 0.25),
                Vector3(road_width, 0.08, road_width * 0.5))
        elif is_equal_approx(axis, CityRoadLayout.EXTENT_M):
            # WORLD-002C: split east perimeter where the authoritative
            # street now bends inward. Old straight asphalt must NOT sit
            # underneath curved drivable/physical roads.
            _block("PerimeterRoad_NS_1",
                Vector3(axis, -0.018, 0), Vector3(road_width, 0.08, 92.0))
            _block("PerimeterRoad_EastNorthCap",
                Vector3(axis, -0.018, -half - road_width * 0.25),
                Vector3(road_width, 0.08, road_width * 0.5))
            _block("PerimeterRoad_EastSouthCap",
                Vector3(axis, -0.018, half + road_width * 0.25),
                Vector3(road_width, 0.08, road_width * 0.5))
        elif is_equal_approx(axis, -CityRoadLayout.SECONDARY_M):
            # Retire the negative halves of the two continuous old streets.
            # Only their unchanged positive sections and tiny perimeter caps survive.
            var positive: float = half + road_width * 0.5
            _block("SecondaryRoad_NS_-1", Vector3(axis, -0.018, positive * 0.5),
                Vector3(road_width, 0.08, positive))
            _block("SecondaryRoad_EW_-1", Vector3(positive * 0.5, -0.026, axis),
                Vector3(positive, 0.08, road_width))
            _block("SecondaryRoad_NorthCap", Vector3(axis, -0.018, -half - road_width * 0.25),
                Vector3(road_width, 0.08, road_width * 0.5))
            _block("SecondaryRoad_WestCap", Vector3(-half - road_width * 0.25, -0.026, axis),
                Vector3(road_width * 0.5, 0.08, road_width))
        else:
            _block("%s_NS_%d" % [category, side],
                Vector3(axis, -0.018, 0), Vector3(road_width, 0.08, span))
        if not is_equal_approx(axis, -CityRoadLayout.SECONDARY_M):
            _block("%s_EW_%d" % [category, side],
                Vector3(0, -0.026, axis), Vector3(span, 0.08, road_width))
    # WORLD-002A: vary the REAL physical outer-building footprints.
    # Every placement is deterministic and separated from active road axes.
    # The historical node names/park anchor remain stable for older scenes.
    if not World002Layout.valid_layout(building_height):
        push_error("WORLD-002A: invalid outer-building placement")
        return
    for row in range(World002Layout.BASES.size()):
        for column in range(World002Layout.BASES.size()):
            if row == 1 and column == 2:
                _park_block(Vector3(World002Layout.BASES[column], 0,
                    World002Layout.BASES[row]))
                continue
            var layout: Dictionary = World002Layout.building(
                row, column, building_height)
            _block(str(layout["name"]), layout["center"], layout["size"])
            var building: Node3D = get_node_or_null(str(layout["name"])) as Node3D
            _apply_building_facade(building, layout["size"], str(layout["style"]), row * 4 + column)

## The graph's four authoritatively moved edges own road, collision and feet.
## Their old straight strips are absent, not buried under new asphalt.
func _northwest_replacement_streets() -> void:
    var road_paint := _material(Color(0.15, 0.18, 0.21))
    var walkway_paint := _material(Color(0.65, 0.65, 0.60))
    var curb_paint := _material(Color(0.77, 0.74, 0.66))
    var stripe_paint := _material(Color(0.90, 0.84, 0.66))
    for edge in CityNetwork.roads():
        if not bool(edge.get("nw_staggered", false)):
            continue
        var begin: Vector3 = edge["start"]
        var finish: Vector3 = edge["end"]
        var mid: Vector3 = (begin + finish) * 0.5
        var forward: Vector3 = (finish - begin).normalized()
        var lateral := Vector3(forward.z, 0, -forward.x)
        var length_m: float = begin.distance_to(finish)
        var lane_id: int = int(edge["lane_forward"])
        _nw_slab("NWStaggerRoad_%d" % lane_id, mid + Vector3.UP * -0.012,
            Vector3(road_width, 0.08, length_m), forward, road_paint, true)
        for side in [-1.0, 1.0]:
            var offset: Vector3 = lateral * float(side)
            _nw_slab("NWFootpath_%d_%d" % [lane_id, int(side)],
                mid + offset * (road_width * 0.5 + sidewalk_width * 0.5) + Vector3.UP * 0.012,
                Vector3(sidewalk_width, 0.04, length_m - 13.0), forward, walkway_paint, true)
            _nw_slab("NWCurb_%d_%d" % [lane_id, int(side)],
                mid + offset * (road_width * 0.5 + 0.08) + Vector3.UP * 0.064,
                Vector3(0.16, 0.10, length_m - 13.0), forward, curb_paint, false)
        for step in range(1, int(length_m / 6.0)):
            var along_m: float = float(step) * 6.0
            if along_m <= 7.0 or length_m - along_m <= 7.0:
                continue
            _nw_slab("NWDash_%d_%d" % [lane_id, step],
                begin + forward * along_m + Vector3.UP * 0.035,
                Vector3(0.12, 0.012, 2.0), forward, stripe_paint, false)
        var junction_a: bool = str(edge["from_node"]) == CityNetwork.NW_JUNCTION_ID
        var at: Vector3 = begin + forward * 6.55 if junction_a else finish - forward * 6.55
        for stripe in range(7):
            _nw_slab("NWCrosswalk_%d_%d" % [lane_id, stripe],
                at + lateral * (float(stripe - 3) * 1.04) + Vector3.UP * 0.04,
                Vector3(0.62, 0.012, 1.55), forward, stripe_paint, false)
    var center: Vector3 = CityNetwork.NW_STAGGERED_POSITION
    _nw_slab("NWStaggerJunction", center + Vector3.UP * -0.010,
        Vector3(9.0, 0.08, 9.0), Vector3.FORWARD, road_paint, true)

func _nw_slab(label: String, at: Vector3, dimensions: Vector3, forward: Vector3,
        paint: StandardMaterial3D, solid: bool) -> void:
    if solid:
        _block(label, at, dimensions)
        var slab: Node3D = get_node(NodePath(label)) as Node3D
        slab.rotation.y = atan2(-forward.x, -forward.z)
        (slab.get_node("MeshInstance3D") as MeshInstance3D).material_override = paint
    else:
        _facade_panel(self, label, at, dimensions, paint)
        var accent: Node3D = get_node(NodePath(label)) as Node3D
        accent.rotation.y = atan2(-forward.x, -forward.z)

## WORLD-002C: actual drivable east-perimeter S-bends, using the
## SAME points as the road graph, map and NPC lane offset calculation.
## Underlying original straight road portions are removed above.
func _world002_east_curves() -> void:
    for entry in [
        [World002Curves.NORTH_START, World002Curves.NORTH_END],
        [World002Curves.SOUTH_START, World002Curves.SOUTH_END]
    ]:
        var start: Vector3 = entry[0]
        var finish: Vector3 = entry[1]
        var asphalt: ArrayMesh = World002Curves.asphalt_mesh(start, finish)
        var body := StaticBody3D.new()
        body.name = "World002EastRoad_%s" % ("North" if start.z < 0.0 else "South")
        add_child(body)
        var mesh := MeshInstance3D.new()
        mesh.name = "Asphalt"
        mesh.mesh = asphalt
        mesh.material_override = _material(Color(0.15, 0.18, 0.21))
        body.add_child(mesh)
        var collider := CollisionShape3D.new()
        collider.name = "CollisionShape3D"
        collider.shape = asphalt.create_trimesh_shape()
        body.add_child(collider)

## WORLD-002C2: connected low-speed streets. They share the same
## world-space sampled geometry with CivicCityNetworkDefinition and NPC
## lane data. Old northern-road asphalt continues at the joining nodes.
func _world002_connected_roads() -> void:
    if not NeighborhoodLink.valid_clearances():
        push_error("WORLD-002C2: neighborhood connector obstructs a plot")
        return
    for edge in NeighborhoodLink.road_definitions():
        var surface: ArrayMesh = NeighborhoodLink.asphalt_mesh(
            edge["start"], edge["end"])
        var body := StaticBody3D.new()
        body.name = "World002ConnectedRoad_%d" % int(edge["lane_forward"])
        add_child(body)
        var mesh := MeshInstance3D.new()
        mesh.name = "Asphalt"
        mesh.mesh = surface
        mesh.material_override = _material(Color(0.19, 0.23, 0.26))
        body.add_child(mesh)
        var collider := CollisionShape3D.new()
        collider.name = "CollisionShape3D"
        collider.shape = surface.create_trimesh_shape()
        body.add_child(collider)
    var marker := Node3D.new()
    marker.name = "World002NeighborhoodJunction"
    marker.position = NeighborhoodLink.JUNCTION
    add_child(marker)

## Shared pilot asphalt, using the exact polyline that generates both
## traffic directions. A real trimesh static collider supports foot/bike/
## vehicle contact; it adds no obstacles outside the paved road ribbon.
func _organic_road_pilot() -> void:
    var points: PackedVector3Array = OrganicRoad.centerline()
    var asphalt: ArrayMesh = OrganicRoad.surface_mesh(points, road_width)
    var body := StaticBody3D.new()
    body.name = "OrganicWestRoad"
    add_child(body)
    var mesh := MeshInstance3D.new()
    mesh.name = "Asphalt"
    mesh.mesh = asphalt
    mesh.material_override = _material(Color(0.15, 0.18, 0.21))
    body.add_child(mesh)
    var collider := CollisionShape3D.new()
    collider.name = "CollisionShape3D"
    collider.shape = asphalt.create_trimesh_shape()
    body.add_child(collider)

func _park_block(center: Vector3) -> void:
    _block("CommunityPark", center + Vector3(0, -0.06, 0), Vector3(24.0, 0.12, 24.0))
    var path_material := _material(Color(0.73, 0.68, 0.57))
    _facade_panel(self, "ParkFootpath", center + Vector3(0, 0.014, 0),
        Vector3(2.4, 0.025, 22.0), path_material)

func _world_boundary(terrain_half: float) -> void:
    var wall_height: float = 9.0
    for side in [-1, 1]:
        var sign_value: float = float(side)
        if side < 0 and NorthYard.enabled(district_extent, road_width):
            var spans: Array[Vector2] = NorthYard.wall_spans(terrain_half)
            for index in range(spans.size()):
                var span: Vector2 = spans[index]
                _boundary_wall("BoundaryEW_North_%d" % index,
                    Vector3((span.x + span.y) * 0.5, wall_height * 0.5, -terrain_half),
                    Vector3(span.y - span.x, wall_height, 2.0))
        elif side > 0 and NorthYard.enabled(district_extent, road_width):
            var spans: Array[Vector2] = South.wall_spans(terrain_half)
            for index in range(spans.size()):
                var span: Vector2 = spans[index]
                _boundary_wall("BoundaryEW_South_%d" % index,
                    Vector3((span.x + span.y) * 0.5, wall_height * 0.5, terrain_half),
                    Vector3(span.y - span.x, wall_height, 2.0))
        else:
            _boundary_wall("BoundaryEW_%d" % side, Vector3(0, wall_height * 0.5, sign_value * terrain_half), Vector3(terrain_half * 2.0, wall_height, 2.0))
        _boundary_wall("BoundaryNS_%d" % side, Vector3(sign_value * terrain_half, wall_height * 0.5, 0), Vector3(2.0, wall_height, terrain_half * 2.0))

func _boundary_wall(wall_name: String, center: Vector3, dimensions: Vector3) -> void:
    var body := StaticBody3D.new()
    body.name = wall_name
    body.position = center
    add_child(body)
    var collider := CollisionShape3D.new()
    collider.name = "CollisionShape3D"
    var shape := BoxShape3D.new()
    shape.size = dimensions
    collider.shape = shape
    body.add_child(collider)

func _block(block_name: String, center: Vector3, size: Vector3) -> void:
    var body := StaticBody3D.new()
    body.name = block_name
    body.position = center
    # Sidewalk sections are actual solid pedestrian support, but their
    # footprints never cover a traversable intersection or vehicle lane.
    add_child(body)
    var shape := CollisionShape3D.new()
    shape.name = "CollisionShape3D"
    var box := BoxShape3D.new()
    box.size = size
    shape.shape = box
    body.add_child(shape)
    var mesh := MeshInstance3D.new()
    mesh.name = "MeshInstance3D"
    var cube := BoxMesh.new()
    cube.size = size
    mesh.mesh = cube
    body.add_child(mesh)
    if block_name == "CommunityPark":
        mesh.material_override = _material(Color(0.25, 0.48, 0.25))
    elif block_name == "TerrainGround":
        mesh.material_override = _material(Color(0.30, 0.39, 0.28))
    elif block_name.ends_with("Road") or block_name.begins_with("SecondaryRoad_") or block_name.begins_with("PerimeterRoad_"):
        mesh.material_override = _material(Color(0.15, 0.18, 0.21))
    elif block_name.begins_with("Sidewalk"):
        mesh.material_override = _material(Color(0.64, 0.65, 0.61))
    elif block_name.begins_with("Building_") or block_name.begins_with("OuterBuilding_"):
        mesh.add_to_group("lod_meshes")
        if block_name.begins_with("Building_"):
            var style_index: int = int(center.x > 0.0) + 2 * int(center.z > 0.0)
            var styles := ["market", "mixed", "residential", "civic"]
            _apply_building_facade(body, size, styles[style_index], style_index)

func _material(color: Color) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = 0.92
    return material

func _lane_markings(half: float, road_half: float) -> void:
    var marking_material := _material(Color(0.97, 0.83, 0.28))
    for axis in range(2):
        for side in [-1, 1]:
            for step in range(1, int(half / 4.0)):
                var distance: float = float(step) * 4.0 + 2.0
                if distance > half - 2.0:
                    continue
                var marking := MeshInstance3D.new()
                marking.name = "LaneDash_%d_%d_%d" % [axis, side, step]
                var mesh := BoxMesh.new()
                mesh.size = Vector3(0.12, 0.025, 1.7) if axis == 0 else Vector3(1.7, 0.025, 0.12)
                marking.mesh = mesh
                marking.material_override = marking_material
                marking.position = Vector3(0, 0.025, float(side) * distance) if axis == 0 else Vector3(float(side) * distance, 0.025, 0)
                add_child(marking)

func _stop_bars(road_half: float) -> void:
    var paint := _material(Color(0.93, 0.91, 0.82))
    var offset: float = road_half + sidewalk_width + 4.5
    for side in [-1, 1]:
        var sign_value: float = float(side)
        _facade_panel(self, "StopBar_NS_%d" % side,
            Vector3(0, 0.052, sign_value * offset),
            Vector3(road_width - 0.7, 0.012, 0.24), paint)
        _facade_panel(self, "StopBar_EW_%d" % side,
            Vector3(sign_value * offset, 0.052, 0),
            Vector3(0.24, 0.012, road_width - 0.7), paint)

func _curb_accents(half: float, road_half: float) -> void:
    # Curb accents are decorative (no physics), but must also stop at cross
    # streets so that an open carriageway looks open in PC/Android builds.
    var curb_material := _material(Color(0.81, 0.78, 0.69))
    var spans: Array[Vector2] = CityRoadLayout.sidewalk_intervals(half, road_half)
    for side in [-1, 1]:
        var offset: float = float(side) * (road_half + 0.08)
        for index in range(spans.size()):
            var interval: Vector2 = spans[index]
            var length: float = interval.y - interval.x
            var middle: float = (interval.x + interval.y) * 0.5
            _facade_panel(self, "CurbNorthSouth_%d_%d" % [side, index],
                Vector3(offset, 0.13, middle),
                Vector3(0.16, 0.18, length), curb_material)
            _facade_panel(self, "CurbEastWest_%d_%d" % [side, index],
                Vector3(middle, 0.13, offset),
                Vector3(length, 0.18, 0.16), curb_material)

func _apply_building_facade(building: Node3D, shape: Vector3, style: String, variant: int) -> void:
    var shell := building.get_node("MeshInstance3D") as MeshInstance3D
    shell.material_override = _material(World002Facades.wall_color(style, variant))
    var front: Vector3 = World002Facades.nearest_frontage(building.position, CityRoadLayout.coordinates())
    World002Facades.build(building, shape, style, front, variant)

func _facade_panel(parent: Node3D, panel_name: String, location: Vector3, dimensions: Vector3, material: StandardMaterial3D) -> void:
    var panel := MeshInstance3D.new()
    panel.name = panel_name
    panel.position = location
    var panel_mesh := BoxMesh.new()
    panel_mesh.size = dimensions
    panel.mesh = panel_mesh
    panel.material_override = material
    parent.add_child(panel)
