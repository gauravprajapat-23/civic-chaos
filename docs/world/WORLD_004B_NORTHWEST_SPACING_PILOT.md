# Northwest street spacing pilot

Only northwest local intersection `1:1` moves from `(-46,-46)` to `(-60,-55)`. Its four edge distances are now 56.75–66.49 m (old 46–74 m), so its nearest connected junction is 10.75 m farther away. The citywide minimum remains 46 m. Four genuinely paved corrected streets, curbside walking paths, crossings, markings, NPC lanes, priority triggers, and GPS use the canonical edge endpoints. The two obsolete negative grid strips are removed; unchanged continuations and perimeter connectors stay. No lane IDs, legal turns, central missions, or North Depot access change.

## Checkpoints

Background fleet saves carry a road geometry revision. Old unmarked payloads still validate against the exact previous affected lane lengths. Migration keeps distance from the stop line within the final 10 m, distance from the origin within the first 10 m, and interpolates progress between those sections. On shortened lanes, a staged queue reflow keeps saved order and at least 3.5 m between middle-of-lane vehicles. The existing collision preflight and rollback still reject any unsafe world restore without modifying the saved document. New saves use new geometry and reject old-length out-of-bounds positions. Only eight affected lane directions have migration metadata. Raw on-foot player coordinates still use the normal safe landing controller; former asphalt sites have terrain support and no new obstructions. The playable save path already disallows saving while mounted. There is no independently serialized player car in this branch.

## Validate on Godot 4.7.2

Run `godot --headless --script tests/world_004b_northwest_spacing_test.gd` for exact spacing, stable lane identities and legal turns, real road and footpath raycasts, old strip removal, physical NPC driving, prior JSON fleet restore and actual player-safe placement on three old-road positions. The broader checkpoint, map, and traffic regression suites should remain green. Perform a rendered desktop/physical-phone riding pass before release; the scope is the northwest pilot, not whole-city re-spacing.
