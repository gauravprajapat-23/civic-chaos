# Civic Chaos — cloud optimization audit and first verified batch

**Base:** `faa705c84205b9e97ab088bc45a54e25fe2a237d`, tree `15d2c0ba7c4ddd1cfb021ca163add21162c4e471`. User requested cloud-only continued optimization; Windows not used. Actual disposable canonical Main on Godot **4.8.stable.official.6b1d9928d**, headless, exact 614 relevant base source/asset/test files. All original actor counts, art dimensions, gameplay, mission/queue receipts, collision, physics, saves and scoring retained.

## Prioritized audit

| ID | Actual evidence / likely cost | Decision and acceptance |
|---|---|---|
| CC-OPT-01 (P1) | `scripts/rendering/low_poly_character.gd`: every rig created a separate BoxMesh per visual part; actual default Main **16 rigs, 384 parts, 384 mesh resource IDs, just 17 distinct authored box geometries**. | VERIFIED: weak, bounded (32 keys) exact-size geometry reuse. Preserve unique actor nodes, own palette/material and animation pivots, exact meshes/AABBs/paint and collision. |
| CC-OPT-02 (P2) | `scripts/rendering/graphics_lod.gd` updated every quarter-second: all 18 actual registered city shells have no proxy; each did an unused distance/quality computation, redundant visible writes and a new retained-array copy. | VERIFIED: essential shell unconditional visibility, sample camera/quality only for actual high/low pairs, rebuild array only on actual invalid high entries, restore externally hidden shell; preserve exact threshold and far proxy behavior. |
| CC-OPT-03 (P1 follow-up candidate) | `traffic_spawner.gd:advance_fixed` freezes real observations for each live car, nearest lead scans entire road-user set; `vehicle_agent.gd:_sample_route_pose/_sample_route_offset` repeatedly computes lengths and centerline samples; `lane_data.gd:length_m` iterates mutable centerline. | OPEN for a **measured** traffic/route-specific pass. No stale observation, skip collision/sensor, or change merge order/ID ties/signal contract. Any length cache must handle assignment, alias mutation, geometry revision, old save chainage and route changes. Test exact seeded routes, lane geometry mutations, physical obstacles, transactions and restored fleet; compare actual calls/cost before adopting. |
| CC-OPT-04 (P1 safety-critical follow-up) | `district_pedestrians.gd:_swept_path_blocked` allocates live shape queries and samples physical city/car/parked bike layers each step; 8 authoritative walkers own reservations and collision. | OPEN pending isolated measurement. Query resource reuse may be feasible with exact fresh exclusion/mask/shape transforms, but don't thin pedestrians or reduce actual sweep/reservation/checkpoint safety. Need real parked bike/player/car crossings, same paths/reservation/receipt and no blocked restore regressions. |
| CC-OPT-05 (P2 renderer) | `city_ambient_crowd.gd` already uses six MultiMesh batches per selected zone and existing quality budgets; all eight physical walkers, five new venue residents and active fair queue actors separate. Existing graphics light budget; static procedural-world builders create many mesh/material resources. | OPEN pending actual GL/device profiling of generated geometry, draws, shadows and loading. No fewer real or ambient residents, no disappearance of service staff or reduction of authored detail. Audit immutable asset/material reuse only with exact bounds/appearance/collider parity and rendered proof. |
| CC-OPT-06 (P2 real experience) | `main.gd:_process` already throttles guide/HUD/dispatch refresh 0.5s; `street_furniture.gd:_process` only changes lamps after signal aspect transition. Prior fixed-host profile had noisy frame timings. | OPEN profile first. Only optimize proven redundant update/geometry loading, not polling frequency/state freshness by assumption. Real quiet/crowded 30-minute CPU/GPU, memory and frame pacing, actual input, visual/learner acceptance on target devices. |

## Actual baseline/candidate resource and update evidence

Exact old Main and candidate were built from an independent manifest rather than an older working tree. Manifest SHA256 `ffa715542ccb8702abce8449d3c55fa21b2bc2157f2acadb4655a0a425ffa1bc`. Two intended source differences; nine generated `.glb.import` descriptor changes caused by 4.8 import not committed; all other base relevant bytes match. New fixture and UID separate. Neither branch nor profiles were shared with the existing game.

| Actual deterministic census | Baseline | Candidate |
|---|---:|---:|
| complete actual resident roots | 16 | 16 |
| box-shaped visual parts | 384 | 384 |
| distinct mesh geometry sizes | 17 | 17 |
| live unique BoxMesh resource IDs | 384 | **17** |
| actual LOD entries, essential/proxy | 18/0 | 18/0 |
| distance evaluations for the actual 18 essential entries by the corresponding method | 18/update | **0/update** |
| temporary tracking-array rebuild in ordinary no-invalid update by corresponding method | 1/update | 0/update |

95.6% fewer distinct mesh resource objects for resident box geometry (367 fewer), not a claim of 95.6% whole-game RAM/VRAM or draw calls, since all nodes and actual geometry remain. Exact collected part path/dimensions/local transform/AABB/material-color/roughness/visibility/shadow fingerprint same: `4dd9991ecd69a63f9e665844ad1e994a0436541b39a104af8387b33b95e62a11`. Materials still separate; fixture changes one actor color and pivot while verifying other actor untouched. Weak refs expire after all models are freed, no static strong retention; only the bounded key map persists. The actual original art uses immutable geometry (audited all builder call sites: no character mesh geometry mutation); don't change shared mesh dimensions from an individual actor—use a new actor-local resource if future art customization requires it.

On the isolated host, baseline and candidate same actual LOD method on 18 registered shells, 30 warmups, five batches of 300 calls, sequential single-engine slot coordinated with other tasks:
- Before wall µs/300: `[5908,6035,4693,5921,5742]` median 5908.
- After wall µs/300: `[1667,2410,1453,1580,1795]` median 1667.
- ~72% less measured *method-only* wall time in this specific run, ~14µs/call less. This is **not** whole-scene FPS/Android/renderer evidence; the method runs every 0.25s and the absolute saved work is small. Prior full host profile remains distinct. Raw timing SHA256 before `05b1f1f4497ac092f027605613bfb869515361dc27f9f405249a7638a82d706a`; after `d4a69faf6a6f230f7edc6b5adcde320b796ad7de8d81fce2619c71bd88f3608d`. The timing fixture initially had observation marker output before final tightening; the final baseline observation mode deliberately emits a noncanonical diagnostic marker, not accepted by strict optimized test checker.

## Verification

New actual optimized fixture `tests/optimization_resource_parity_test.gd` final strict **39/39** (canonical marker, exit0, no errors; raw SHA256 `cdabbbef7c3f8e85bf0950e766fabea970e3df88f825091f99536f5a8e008b14`). Real Main 16 roots / 384 parts, exact retained rigs/geometry, all 18 initially hidden essential shells restored; actual dedicated proxy thresholds across low/balanced/high, freed proxy restores original essential high and freed high pruned, separate materials/anim pivots, scene-owned audio drainage, weak mesh release after all actors free. Earlier timing baseline observation34 and candidate38, final fixture adds weak resource-release check with explicit WeakRef type; no gameplay/source changes after timing.
- Source preflight **449 files /1131 references /125 classes /0 issues**. Current canonical inventory **288**, no missing tests, strict negative rejects baseline observation marker. Actual clean import exit0.
- Focused final result: **16/16 strict PASS**, 0 failures/timeouts, all 15 original fixtures unchanged, strict source markers (not exit-code-only). Actual unchanged character visibility89/89, M1 35/35, M4 51/51, Switch House31/31. Report SHA256 `b383ea7375f6abeac790be73fd1a4e022aed546f05fcf3ac5aedd83659208add`.

| Focused fixture | Result | Raw SHA256 |
|---|---|---|
| `optimization_resource_parity_test.gd` | PASS | `cdabbbef7c3f8e85bf0950e766fabea970e3df88f825091f99536f5a8e008b14` |
| `graphics_lod_test.gd` | PASS | `b72fa289d2a83c2799b107f5feff32f3401ca6f9a958a40f32978fff34635a59` |
| `building_distance_lod_test.gd` | PASS | `5d364635a1b3203a7c9c0247804b423fdd2cb87ad88401f8e7e0b65d6df1660d` |
| `civic_character_visibility_test.gd` | PASS | `6f1f6fb26dd9c6c0ef2f3a2bf540feca1e4f52579f7fdf9cecca47b15db0aad2` |
| `aud3_character_visual_upgrade_test.gd` | PASS | `69f818de13ffb88646de3c0ed2fe5b6dd69e6c0b70dd3c1397df7dfa51995986` |
| `pedestrian_crowd_avoidance_test.gd` | PASS | `12ada2b763cc27ef3dc0d912fffa1cdaa2847d1d215357e093f60e2b20163cc8` |
| `car_art_05e_mobile_lod_test.gd` | PASS | `cf0047d4384f35de078d08faa2fb4c8ca813a685f078c6374efd4a516e6beace` |
| `car_character_clearance_test.gd` | PASS | `7065e23de7958d5209209370bcdf51a0560133eff05327bf2995f782339e1d80` |
| `vehicle_ride_05d_character_reverse_test.gd` | PASS | `fbbe1f90b4327ee2037a589282140582ad74b26f0afb6dbd5d4cc3f57857ffd5` |
| `edu_m1_pedestrian_crossing_test.gd` | PASS | `1e78f4bac225b5943fde066f52a05e5d4f50342eb8cd131601c24d517b2c959e` |
| `edu_m4_queue_practice_test.gd` | PASS | `222d28cbd1a0357b6f1df53bfc702d8684f9f98a6310959bef6d5158a6c45969` |
| `riverfront_habits_scene_test.gd` | PASS | `4ff746ab7f7f232084735b99047e67fa90bb856f07b0e817ef88d8831341a052` |
| `p1_switch_house_route_continue_test.gd` | PASS | `dbbb99aab368581f3660262af1848f1ca9e849b78ab6fb3d409b996cdaa9eaba` |
| `enterable_venue_kit_walk_test.gd` | PASS | `0fac8d3fa241bfb1f6a98e3fd6d7cb5e5ebc9c465d6476c541ece64ec1901c4a` |
| `free_roam_npc_reactions_test.gd` | PASS | `057accf3d26c1cb4ffadd30cb993cda3c804f0f01a566dfe7b51e6686133239b` |
| `p0_free_roam_transaction_test.gd` | PASS | `751b7426fd1af6c87a988976bb24ff800338add43e3ff1a6a66cb3b4f8ffc187` |

- Art/scene/lesson presence tests are host structural/behavioral, not new rendered captures. The pre-existing Windows original wheel and Switch House rendered evidence belongs to earlier a6a9; latest character screenshots remain pending. Do not claim full 288 executed, rendered mobile or release approval. No Windows use, APK, CI, main, deployment, signing or public release. **NO-GO** pending pinned/full and physical/device/learner/performance gates.

## Reproduction

In a fresh source-pinned disposable project, use independent user:// and fixed simulation:
```bash
godot --headless --editor --path "$isolatedProject" --import
godot --headless --path "$isolatedProject" --fixed-fps 60 --script res://tests/optimization_resource_parity_test.gd
# Optional method-only timing (not FPS):
godot --headless --path "$isolatedProject" --fixed-fps 60 --script res://tests/optimization_resource_parity_test.gd -- --benchmark-lod
```
At exact unoptimized base, the same diagnostic fixture copied only for analysis uses `--observe-baseline` to census baseline without marking it optimized. Keep actual result counts and hashes separate.
