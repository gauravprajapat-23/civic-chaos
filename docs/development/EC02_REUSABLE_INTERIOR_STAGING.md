# EC-02 / staged EC-03 reusable interior acceptance

Scope: CC-R11 door/interior kit and **isolated** CC-R12 venue preparation. The live standard city still has its existing pilot house and practice vehicles. No new city lots, map markers, missions, economy, NPC routes or save format are enabled by this batch.

## What changed

- The existing pilot hinge keeps its original default open state, name, physical leaf and E/USE interaction contract. The same script now accepts authored local orientation, dimensions, opening side and initial state. The conservative swept box follows the closed hinge frame rather than world axes.
- Input queues one request to the next physics tick. Range, visibility through solid world, occupied sweep, invalid actor, repeat requests and pause are checked before mutation. The gate uses the shared physical actor masks (player/pedestrian/traffic/parked-bike child layer 32) and does not mistake interaction-only layer 16 for a physical obstruction.
- A small layer-16-only hinge affordance forwards E/USE to the same door; physical movement remains blocked only by the actual closed leaf. The pilot door prompt now reflects its actual open/closed state. No player/vehicle controller edits are included in this batch.
- The pilot and staged venue kit use one bounded indoor camera-zone helper; the existing player owns spring-arm easing and world collision. Door state is still session-local; checkpoint persistence belongs to CC-R10.
- The staged reusable venue builder constructs three distinct collision-backed layouts: corner grocer (shelves, checkout and produce crates), repair workshop (workbench, parts cabinet and repair table), and single-floor home (kitchen, lounge, bed and dining table). They have real floors, solid windows/walls/roof, walkable approaches, warm lighting, original low-poly geometry and dynamic door prompts. Unknown variants are rejected. There is no fictitious purchase or repair transaction, and the builder is not called by the live neighborhood.

## Verification evidence

The source/asset fixture was the exact baseline `15e255d46043978d435924ab141ad7b81fba8488` (290 hash-verified source/asset objects, all nine GLBs), plus this batch and the coordinated physical layer-32 R08 candidate. The five physics blobs below exactly match the published review-branch commit `48cc6aaecbfe5a9f88d934c45a7fb7aaccfa59d9`; no other script source changed between the baseline and that ref. Existing player/vehicle/NPC source hashes used in the combined fixture:

| Source | Git blob |
| --- | --- |
| scripts/player/player_controller.gd | ae429b3b003999b3fee0ab67ba2bfa48a184e16f |
| scripts/world/rideable_bike.gd | f683410e95860bc967c7c04f651e5c837ef6090a |
| scripts/world/driveable_city_car.gd | 148afebe240c7906b5ee47b7cc084c390cbee823 |
| scripts/traffic/vehicle_agent.gd | cad3fe9132ac8c2af824d5c8943ea1151c1b0a72 |
| scripts/npc/district_pedestrians.gd | 0706eb76fd84ff85fc0b91612aaf1dbb163eb9f4 |

Actual installed **Godot 4.8 headless diagnostic** asset import completed. This is explicitly **not** the project's pinned Godot 4.7.2 release gate. The prior exact gate reproduced a rotated-sweep defect: a character in the actual swept region did not stop the door. The new stand-alone fixture passed 17/17. The real continuous staged venue fixture also exposed the old layer-16 player sweep trapping a character after a closed-gate collision; with the coordinated R08 physical layer-32 fix, it passes without repositioning the player after initial spawn.

| Actual diagnostic fixture | Result |
| --- | --- |
| `enterable_door_reuse_test.gd` | **17/17**: rotated/outward authored hinge, leaf dimensions, shared interaction, queue de-duplication, actor movement/pause cancellation, solid-wall line of sight, physical layer 32 vs marker 16, prompt/state |
| `enterable_venue_kit_walk_test.gd` | **48/48**: actual player scene and existing game InputMap registration, continuous walk in/out of all three layouts, rotated rooms, indoor/outdoor camera restoration, real E/USE from outside and inside, solid-wall occlusion, closed blocking both directions, backing away, reopen, actual parked bike child layer 32 blocks door |
| `city_pilot_house_walk_test.gd` | **24/24**, existing main scene and actual bike/house/upstairs/car route |
| `city_access_walk_test.gd` | **7/7**, existing venues |
| `city_practice_car_test.gd` | **24/24**, existing practice car |
| `parked_bike_analog_test.gd` | **23/23**, coordinated R08 fixture |
| `building_distance_lod_test.gd`, `world_collision_test.gd` | Both passed |

Tests ran without real user saves: isolated user-data/config/cache directories; actual game scenes and synthetic fixture actors only. Expected "Blocked approaching" lines in closed-door tests confirm collision, not failed cases. No native build, rendered visual review, device install, CI, deployment or production publication was performed.

## Gates before live EC-03 expansion

Do not enable the staged venues in city lots until CC-R08/09/10/11 dependencies and exact pinned 4.7.2 regression evidence are complete. Review safe lot geometry and continuous sidewalks, map wayfinding, NPC paths, actual indoor save/load and door state recovery, vehicles remaining outside, camera visuals, frame time and memory. Then test the full route on the same Windows and Android candidate. CC-R11/12 remain partial until those gates; no claim of universal enterability or finished art.

For matching-engine local verification, import the actual project and run the fixtures above with `godot --headless --fixed-fps 60 --script res://tests/<fixture>.gd`. Record exact revision, engine version, exit codes, unique success markers and any failures; do not infer release acceptance from this diagnostic.
