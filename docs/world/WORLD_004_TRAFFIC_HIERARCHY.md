# WORLD-004: selective signals and calmer local streets

The old outer controller timed every minor road and even two-arm bends. The renderer placed four heads at each applicable grid coordinate regardless of actual arms. The new traffic hierarchy uses the same city-network records for street signs and NPC decisions.

- Three signalized junctions: the existing central crossing and the two east/west arterial T junctions at `(-120,0)` and `(120,0)`. Six outer heads serve their six real approaches. The nearest signal pair is now 120 m apart rather than 46 m.
- Local four-way and T junctions use collector priority and signed side-street Give Way, without red phases. Two-arm bends have no timed lights and still serialize physical conflicts. There are 30 actual side-street yield signs.
- Downstream clearance, same-lane tie resolution, pedestrian collision reservations, already-entered vehicles, and saved-tick replay remain enforced. Clear competing exits can proceed even when a higher-ranked approach's exit is blocked.
- There is no map geometry, route ID, saved-distance, mission anchor, or collision change in this commit: 42 physical road segments, 84 directed lanes. The closest **physical** intersections remain 46 m apart.

## Physical spacing: next testable map slice

Several interior pairs tie at 46 m, including NW junction `1:1 (-46,-46)` and its east/south neighbors. A candidate stagger moves only this minor junction to `(-60,-55)`. Its short east/south legs would become approximately 60.67/56.75 m while the two old 74 m legs become 60.67/66.49 m: the shortest adjacent leg at this junction would improve from 46 to 56.75 m. A straight centerline sample against current authored outer building/plaza/park footprints leaves at least 10.84 m of centerline-to-footprint clearance. This is a preflight estimate; it is not a playable road or a change to the citywide minimum.

To implement it safely, replace the four affected roads' continuous legacy X/Z asphalt portions with the new canonical edge meshes and collision; move markings, roadside models and curbs with the same edges. Preserve lane IDs, migrate saved lane progress on altered lanes (absolute world positions where required), and validate routes, real asphalt/sidewalk raycasts, prior-revision save restoration, pedestrian and mission paths, and Android driving. Do not delete the NE alternate as a shortcut: that road really carries traffic via saved lane IDs 1000–1003. Its 39.56 m segments are split at a two-arm bend, not another crossroads.

## Verification

Run Godot 4.7.2 headless against `tests/world_004_traffic_hierarchy_test.gd`: the real district and playable junction scene validate visible phase/actual NPC movement, including a side-street vehicle that waits for the primary driver and then proceeds. Also run `outer_intersection_movement`, `outer_intersection_priority`, `outer_intersection_restore`, `outer_signal_10_four_approach`, `junction_fix_03_outbound_capacity`, `world_001c_priority_junction`, `world_002d_junction_integration`, and `world_junction_checkpoint` regression scripts under `tests/`. Rendered driving and physical Android testing remain separate.
