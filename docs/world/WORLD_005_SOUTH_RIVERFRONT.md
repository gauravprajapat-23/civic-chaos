# WORLD-005: South Riverfront

The world now extends beyond the old south wall. You can enter by either of two street openings and drive the loop along the waterfront. New asphalt, bounds, lane graph, sidewalks, and city map are grounded in the same data.

- **Riverfront Park:** an actual open-air park with a rain garden, grass, benches, trees, pavilion and a walking circuit. The entry and activity patch are not behind a trigger or teleport.
- **Station Mall:** walk through the open south entry into the ground-floor atrium. Interior floor, roof, side walls, bookstore/food-court fronts, seating and information counter all exist in the 3D scene. No upper floor or functional shops are implied.
- Road arrival is one route, and the dashed walking path to each entrance is its own overlay. The minimap remains player-centered and the full-map view includes both new south venues and the existing north district. Both can register as exploration discoveries.
- `Neighborhood/SouthRiverfront/RiverParkActionAnchor` at `(-22,0.12,173)` and `Neighborhood/SouthRiverfront/MallLobbyActionAnchor` at `(22,0.12,176)` are stable, collision-checked civic activity anchors.

Three road edges add lane IDs 1100–1105. The older 84 lane centerlines, IDs and legal connections are preserved exactly; only new allowable connections were added to the two southern junctions. No additional geometry migration is necessary for the existing background traffic save. The playable district now has 45 road edges and 90 directed lanes. The new junctions are low-speed priority crossings/bends, not another row of signals.

## Verification

Godot 4.7.2: `godot --headless --script tests/world_005_south_riverfront_test.gd` uses the district/junction scenes, real raycasts and standing capsules, checks old road geometry and actual pre-expansion JSON restore, drives a real collidable NPC through both new bends, and verifies road route and walking overlay handoff for both map pins. Rendered traversal and physical device performance remain separate checks.
