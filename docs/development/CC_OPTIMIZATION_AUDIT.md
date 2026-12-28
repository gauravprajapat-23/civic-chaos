# Civic Chaos — cloud optimization audit and first verified batch

**Base:** `faa705c84205b9e97ab088bc45a54e25fe2a237d`, tree `15d2c0ba7c4ddd1cfb021ca163add21162c4e471`. User requested cloud-only continued optimization; Windows not used. Actual disposable canonical Main on Godot **4.8.stable.official.6b1d9928d**, headless, exact 614 relevant base source/asset/test files. All original actor counts, art dimensions, gameplay, mission/queue receipts, collision, physics, saves and scoring retained.

## Prioritized audit

| ID | Actual evidence / likely cost | Decision and acceptance |
|---|---|---|
| CC-OPT-01 (P1) | `scripts/rendering/low_poly_character.gd`: every rig created a separate BoxMesh per visual part; actual default Main **16 rigs, 384 parts, 384 mesh resource IDs, just 17 distinct authored box geometries**. | VERIFIED: weak, bounded (32 keys) exact-size geometry reuse. Preserve unique actor nodes, own palette/material and animation pivots, exact meshes/AABBs/paint and collision. |
| CC-OPT-02 (P2) | `scripts/rendering/graphics_lod.gd` updated every quarter-second: all 18 actual registered city shells have no proxy; each did an unused distance/quality computation, redundant visible writes and a new retained-array copy. | VERIFIED: essential shell unconditional visibility, sample camera/quality only for actual high/low pairs, rebuild array only on actual invalid high entries, restore externally hidden shell; preserve exact threshold and far proxy behavior. |
| CC-OPT-03 (P1 traffic) | `traffic_spawner.gd:advance_fixed` repeats same synchronous post-movement queue scans; nearest lead and route centerline also deserve a measured audit. | VERIFIED host for redundant queue sampling only: same live fleet pressure shared within single decision, public methods fresh; exact 840-tick city/legacy traces and actual restore parity. No speculative persistent route cache or sensor index. Separate route-length/lookup tuning remains measurement-gated. |
| CC-OPT-04 (P1 safety-critical follow-up) | `district_pedestrians.gd:_swept_path_blocked` allocates live shape queries and samples physical city/car/parked bike layers each step; 8 authoritative walkers own reservations and collision. | VERIFIED host: one manager-owned query, exact per-call shape/RID/mask/margin and all original samples/hits, 1063/1063 direct parity, original physical and checkpoint tests; pinned/device performance remains OPEN. See follow-up below. |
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


## CC-OPT-04 actual physical sweep optimization — second cloud batch

**Exact base** `d79c242ac4d3bfe5bd757fc2610a6e1d59f0c165`, tree `a59883d82e9a421ffacb70d40a606f800a56f6da`; 615/615 relevant verified source/test/asset blobs before separate clean imports, manifest SHA256 `e74e51d96cae34cbd7f509a1c468157b2da38d548cb1fa52009800b57b4ca42a`. Candidate modifies only `scripts/npc/district_pedestrians.gd` (base blob0706eb76fd84ff85fc0b91612aaf1dbb163eb9f4 → actual candidate8dae14fd70ea019788ffd74f3e6d77c539a37750) plus new exact fixture and UID. Nine generated 4.8 import descriptors not committed. Cloud-only Godot4.8 official6b1d9928d; no Windows/device used.

### What changed and what did not

Before, each valid invocation of `_swept_path_blocked` allocated a new PhysicsShapeQueryParameters3D container, looked up the same walker basis and world direct-space state for every sample, and transformed the same trial into global space again inside floor-hit checks. This is called by routine help, overlap recovery, normal movement, and restore (all actual physics authority). It is synchronous; no await/callback or query result persists.

After, reuse one manager-owned query object, refreshing its **actual current collider shape, self RID exclusion, exact layer mask 1|4|32, margin .015, and transform** on every valid call and every original sample. A missing collider shape still fails closed before any query. Cache only the query container, never physical hit/actor/path/clearance data or decisions. Hoist basis and world-state handle for this synchronous call, and compute the same world trial once per sample. Keep original .2m sample spacing, wrapping behavior, max16 physical hits, original floor top tolerance, layer4/32 solid results, route, player/people clearance, checkpoint and traffic/reservation policy. No more/fewer pedestrians, no changes to visual model, animation, collision shape, safety masks, traffic signals, input, saves, rewards or gameplay.

### Exact direct actual physics parity

New `tests/pedestrian_sweep_query_reuse_test.gd` independently copies the **original method in test only**, compares both against the same actual Main physics state (eight authoritative walkers) plus explicitly synthetic local obstacles. 128 cases/pass ×3 alternating order = **384** parity evaluations; **96 blocked, 288 clear** in both old/new. Cases include real current walker location, zero-length and very short movement, multi-sample/wrap, layer1 solid, layer4 vehicle, layer32 parked motorcycle, layer16 interaction, layer8 person ignored here (original separate people policy unchanged), and a second walker with a different temporary test-only capsule; missing/restore shape fails closed/resets actual query and no stale RID leaks. Candidate verifies same manager query instance, exact actual shape, self exclusion, mask and margin on every case; original reference always creates a fresh query. Original test suites also verify real bike/car/walker collisions, crossing/reservations, current checkpoint transaction rollback and continued learning.

| Direct actual test | Baseline observation | Candidate strict |
|---|---:|---:|
| Explicit checks | 677/677 | **1063/1063** |
| Physical sweep outcomes | 384 | 384 exact |
| Blocked/clear | 96/288 | 96/288 |
| Container allocations across these 384 valid production calls by source and verified candidate identity | 384 | 1 per manager |
| Optional timed method workload (5 batches ×1024 same cases) | checksum1280 | checksum1280 |

Baseline observation emits noncanonical `CIVIC_SWEEP_BASELINE_OBSERVATION` (strict checker rejects); candidate original canonical `CIVIC_CHAOS_PEDESTRIAN_SWEEP_QUERY_REUSE_PASS checks=1063 failures=0`. Real measured source method wall µs per1024 calls (isolated sequential engine timing slot, same synthetic setup):
- before `[22398,21247,16758,25534,16099]`, median21247;
- after `[14559,11742,26182,28174,15958]`, median15958;
- about 25% lower median in this run, samples overlap and shared-host noise prevents general performance claims; deterministic elimination of one container allocation per valid call after manager creation is the primary evidence. All original intersection queries still execute. No FPS, GPU or physical Android/Windows speed claim.

Raw baseline benchmark SHA256 `48f58cf850ea19e9e5334bf2624743ae0043e85028a0066d9552456ac2940573`; candidate `9da0ed3a725e8eb11c418485d513723c02d31f975349eb0c6dbcfc235add0c89`. Separate strict final fixture raw hash `22be2f0426a69843633f2fe196d4a5952a1d1d29788289efe18c0c85991ac0b1`, same 1063 checks.

Source preflight **450/1132/125/0 issues**, clean actual imports, canonical current test inventory **289**, no missing, strict baseline observation rejection confirmed. Focused result: **18/18 strict PASS**, 0 failures/timeouts; 17 original fixtures unchanged. Raw report SHA256 `0c9a16d40e5aad3574b56cf5f9c4384dda1beba7a67ecb92897d7f40e2c055a4`.

| Focused fixture | Canonical result | Raw SHA256 |
|---|---|---|
| `pedestrian_sweep_query_reuse_test.gd` | PASS | `22be2f0426a69843633f2fe196d4a5952a1d1d29788289efe18c0c85991ac0b1` |
| `pedestrian_collision_test.gd` | PASS | `aaf810c8ec547745e816da2956201a4b269df142abed1eed1174af427d3bc032` |
| `pedestrian_crossing_recovery_test.gd` | PASS | `89be284c5abf18ded2842c41976ca899bf0edf40540c457f9073e70242378e39` |
| `pedestrian_crowd_avoidance_test.gd` | PASS | `12ada2b763cc27ef3dc0d912fffa1cdaa2847d1d215357e093f60e2b20163cc8` |
| `pedestrian_navigation_test.gd` | PASS | `b83c76a953284e43827a9a15317a2f0f48adddf87f13628119fedd1e8723fda9` |
| `pedestrian_spawn_separation_test.gd` | PASS | `45785b6ce6399cfef0cc3923be7726a7b526a26c56275a08daac6202d5fb92cd` |
| `player_pedestrian_contact_test.gd` | PASS | `870d6f2007a9ebf76a17d638be541174ec29a62ff57606ab853bd786eacfe21d` |
| `vehicle_pedestrian_recovery_test.gd` | PASS | `cdf32e082398b004b6ae49c3381e33e434fa55214a5f280179d64f85f211e813` |
| `parked_bike_analog_test.gd` | PASS | `3dc97b8e1fd12e77538d6d5ae52c983340d0bce839e80a0a1f46efd279b9fff4` |
| `world_pedestrian_checkpoint_test.gd` | PASS | `30e2638b41f24399855c06196ec3bdffc2a12b2b534dff09e72cecad37963184` |
| `world_transaction_rollback_test.gd` | PASS | `5135984600e7789605619930de8aa06b833821cc39507a3e0da95a2718dbdf64` |
| `checkpoint_transaction_test.gd` | PASS | `faf6a1ba529b5f444571b8a4162093a2a108d3d9c6b502d08a481048ef97b4c0` |
| `free_roam_npc_reactions_test.gd` | PASS | `057accf3d26c1cb4ffadd30cb993cda3c804f0f01a566dfe7b51e6686133239b` |
| `riverfront_right_of_way_test.gd` | PASS | `03138943ec76d98e28b97e7ba57b4ded4726beaf5338d50b5957a9fdb91a8926` |
| `edu_m1_pedestrian_crossing_test.gd` | PASS | `1e78f4bac225b5943fde066f52a05e5d4f50342eb8cd131601c24d517b2c959e` |
| `p1_switch_house_route_continue_test.gd` | PASS | `dbbb99aab368581f3660262af1848f1ca9e849b78ab6fb3d409b996cdaa9eaba` |
| `optimization_resource_parity_test.gd` | PASS | `cdabbbef7c3f8e85bf0950e766fabea970e3df88f825091f99536f5a8e008b14` |
| `civic_character_visibility_test.gd` | PASS | `6f1f6fb26dd9c6c0ef2f3a2bf540feca1e4f52579f7fdf9cecca47b15db0aad2` |

**Remaining:** CC-OPT-03 actual traffic route/sensor candidate must measure real fleet workload and prove mutation/snapshot/ID tie parity, not speculative geometry cache. CC-OPT-05/06 actual rendering/loading/device profiling separate. Earlier CC-OPT-01/02 resident count and geometry parity, and original a6a9 pinned/rendered evidence retained separately. Full current 289 not executed; still no current rendered char pixel capture or physical device/human visual/learner/performance/release claim. No APK, CI, main, deploy, signing or user computer. **NO-GO** for public release.

Reproduce in exact isolated profile: original `--observe-baseline --benchmark-sweep` diagnostic only; candidate
```bash
godot --headless --path "$isolatedProject" --fixed-fps 60 --script res://tests/pedestrian_sweep_query_reuse_test.gd
godot --headless --path "$isolatedProject" --fixed-fps 60 --script res://tests/pedestrian_sweep_query_reuse_test.gd -- --benchmark-sweep
```


## CC-OPT-03 actual traffic admission snapshot — third cloud batch

**Exact base:** `7b4340b2278a36a11863c8be1d2f6565047798c4`, tree `cc425f7e4abe4f7fbba7d158c9387e10d3b93621`; 616/616 relevant verified source, test and asset files before separate clean imports. Manifest SHA256 `7db028a1ba591e34c4191b3050c8a38524202c957102c2c75a86770c36062fc8`. Only existing product path modified is `scripts/traffic/traffic_spawner.gd`; candidate blob `b33741b2a0cbd88e676ad615b34892db96a59e79`. New test + UID and audit/tracker; nine regenerated 4.8 import descriptors not committed. Cloud-only actual Godot4.8 stable official6b1d9928d.

### Redundancy and narrow optimization

Existing fixed traffic tick runs every real following/stop-line observation, car movement, collision/footprint check and inactive cleanup first. After that, `_update_city_drain`, `queue_pressure`, `city_admission_blocked` could scan the same unchanged live fleet separately up to three times; public `try_spawn` made another pressure scan and another admission scan. The only change between the post-movement scans is the drain deadline, not vehicle membership/speed/route. The dictionary measures raw active-count, active stopped speed threshold and existing congestion formula. Reuse a local fresh post-movement observation for private synchronous pressure-dependent decisions. Independent public admission/try_spawn and private legacy-call drain wrapper still compute current pressure (and no scan when their existing short-circuit holds); nothing persists across ticks or transactions. Actual spawn-pacing, metering, service/recovery admission holds, congestion thresholds/deadline, RNG/rejection counters, sensor evaluations, actor routes, collisions and saves are unchanged. Internal spawning still rechecks its public fresh admission; don't bypass guard for the remaining four duplicate scan ticks.

**Rejected speculative path:** persistent lane length, centerline, route or traffic observation caches are not introduced. Lane resources expose mutable packed centerlines and graph revisions/closures; exact mutation and old-save chainage semantics must be proven before caching. Nearest-lead indexing would also have to preserve original candidate order, approximate gap/instance-ID tie, external service users and snapshot ordering. Actual city sample ended with four active vehicles; no large indexing win demonstrated. Don't tune these merely for theoretical complexity; profile real dense device workload first. No trims, quality cuts, NPC reduction or changing signal/physical authority.

### Actual deterministic baseline/candidate comparison

New `tests/traffic_pressure_snapshot_test.gd` instruments only actual `queue_pressure()` call count through a fixture subclass, then executes unchanged real spawner physics/route/observation methods with authored city and original legacy graphs, actual physical VehicleScene instances, identical seed433 and 420 ticks each. At every tick records complete saved state (route, chainage, speed, profile, RNG and counters) plus actual pressure, admission and drain deadline; exact SHA across all 420 trace rows per mode. Exercises real service/admitted follower holds, metering, stop/release, direct public fresh lookups, save prepare/abort and next accepted tick.

| Actual fixed-tick trace | Original | Candidate |
|---|---:|---:|
| City ticks | 420 | 420 |
| Actual city pressure scans during fixed tick | 1201 | **424** |
| City per-tick scan histogram | 2:67, 3:349, 5:4 | 1:416, 2:4 |
| Spawned/completed/rejected/active city | 4/0/0/4 | 4/0/0/4 |
| Legacy ticks / pressure scans | 420/445 | 420/445 |
| Legacy per-tick scan histogram | 1:395, 2:25 | 1:395, 2:25 |
| Spawned/completed/rejected/active legacy | 16/3/9/13 | 16/3/9/13 |
| Original exact city trace | `e16a697d169b6e2d49ef823a27f0c1fd598811b8e5e94eb13c0b381f69393946` | identical |
| Original exact legacy trace | `b9b3130c008e8cdf0a7f9b545639ebe1d75d3a6172d7abb71c8993e1799bbf0b` | identical |

**64.7% fewer actual city queue scans (777 eliminated)** and no legacy change. Counts exclude separate test evidence inspection itself. This reduces repeated lookup/allocation work, not actual following/collision measurements. Isolated method-only median tick wall µs city 485→460, legacy 1816→1963; noisy and not comparable to device frame time, no overall speed claim. Deterministic exact counts and trace parity justify this narrow removal independently of wall-time variance.

The initial exact baseline probe emitted failure at dense legacy checkpoint preparation because the fixture incorrectly demanded success there (`a8f0763d147abbaa163c41d24ffbf04a1971e9dd16002d48a9baa17601e5d432`). Verified original and candidate both static-valid dense legacy snapshot, **physical prepare rejected**, unchanged snapshot/RNG/generation; real city snapshot static-valid and physical prepare passes, no tick/pressure scans while prepared, exact abort, next tick fresh. The final fixture explicitly requires that original distinction; no product fix to admission/restore semantics and no waived failure. Actual old transaction tests also verify successful commit, replacement, rollback and workload invariants.

Baseline observation20/20, actual candidate strict **860/860**, noncanonical baseline marker rejected by official checker. Final comparison raw before `be9025ec93e67388cb353e31ca246c26932f56cad3a915845d6f407880d4b763` and after `bda259dda5e6742e11f739ae21c104aa187068a3853bc105e0d269be4a94ef8b`. Separate strict candidate raw `8fb7574b05da8341df52de8046c66c3e6518a5d4571ba9445c1ced7513df3584`, same 860 checks.

### Current focused verification

Clean actual imports, source preflight **451/1133/125/0 issues**, canonical inventory **290** no missing, expected exact strict marker and diagnostic-negative. Existing Python traffic spawn indentation and safety-before-append tests **2/2 PASS**. **24/24 strict focused PASS**, 23 unchanged original tests, two deterministic replay pairs identical. Raw focused report SHA256 `5f0ab6d8fd8b9d51c07a36c626cdb849dcda8d05914b159d5c60fe37e3cc688f`:

| Focused fixture | Outcome | SHA256 raw |
|---|---|---|
| `traffic_pressure_snapshot_test.gd` | PASS | `8fb7574b05da8341df52de8046c66c3e6518a5d4571ba9445c1ced7513df3584` |
| `traffic_perf_11e_city_admission_test.gd` | PASS | `37f564057dfe62421135751806e34a973f2cddc7e1e3fa9fbc26d30b829f4271` |
| `traffic_spawner_test.gd` | PASS | `6389be1c32976df45636f20a7a8082353480943d9ece7e8d6d2b3512f9533282` |
| `car_safe_05_backpressure_test.gd` | PASS | `c2697d4f55e97c4c20e763731e0530a6a2dcf1bb4d408c85125e522142125d65` |
| `road_game_01_traffic_marshal_test.gd` | PASS | `1df3707578318bcefa12438a7c6446bf1b7f50bc44005f7a24a68fca748364f0` |
| `traffic_fix_08_incident_detour_test.gd` | PASS | `5e6a42877de21efd0e8216f54ac3e14126d4e3280f40d5c2d29938efca3b6d67` |
| `traffic_fix_08_central_spillback_test.gd` | PASS | `97b14580be386a245fc12f306791559fd65ec3e8bce9f96ae84848446d2d2593` |
| `traffic_transaction_stress_test.gd` | PASS | `ab32d0c62b50d5af5eb33c3395fae8068036ef2852ad3e018b35c537566b71bf` |
| `traffic_reconfigure_atomicity_test.gd` | PASS | `f90ab85bcde8ddd1204ce8f6c9ca5d594b4f5d9826ebc5be8c45f35f7680efbc` |
| `vehicle_spawn_occupancy_test.gd` | PASS | `02b99f8e3e78f8fd61bf5923880f3a81a28cb7acb8903869f87bb7bbfe418598` |
| `outer_intersection_restore_test.gd` | PASS | `204d25e7917c597d4c87222d378d5f5489a4454c94643d31edf284d97fb9805d` |
| `city_traffic_test.gd` | PASS | `3f6b64b1bb1c542aa8508394cdce36ca196242edde0396a9ad908108aaaca2ac` |
| `traffic_budget_test.gd` | PASS + identical replay | `67845fc8268f9dd600efc27c677a1bddf2fea7d137f90dc3d0d988508236ba22` |
| `determinism_test.gd` | PASS + identical replay | `33f3d6f8789543c23e1b5b3416a0d3c04ae763a0e058a5fa24186eedd270ea84` |
| `traffic_checkpoint_invariants_test.gd` | PASS | `7fd9ac8c9b00c26b27eba489d43ef08ba23980cbccf5936e077895d9faaced5b` |
| `lane_graph_test.gd` | PASS | `bd69c07b16e6fb7658401282b53efbd6275e39be1e1681add19ac2d999ce518e` |
| `lane_routing_test.gd` | PASS | `96a4e861c01baf6dca2ed0db3720b4bf1e79b55cb3700b458703dbc6490d63fc` |
| `traffic_stop_line_test.gd` | PASS | `df9c08d328141293541c0a7bc01d069bd18921d70ea12d83f4b023163ca26f88` |
| `traffic_braking_test.gd` | PASS | `f517cb756029878a13d156f325df4aa405be5a6ef1c7be863230bf50f09ba515` |
| `world_traffic_checkpoint_test.gd` | PASS | `a4d87b7cb8b4f3ffbcae735f652ba07e56c27b218b492f1ea13816eaeb0b3709` |
| `traffic_fix_11d_wrong_way_follower_release_test.gd` | PASS | `309c10abfd63e466e9113278209657f8221c6827a115e8317eb83fb00abbc0d4` |
| `traffic_trf_001_service_spillback_test.gd` | PASS | `ed5232f9148a9fac5231e08f690c43fb4178bed3bbbbbbfd386ef5a61bf7e1ff` |
| `pedestrian_sweep_query_reuse_test.gd` | PASS | `22be2f0426a69843633f2fe196d4a5952a1d1d29788289efe18c0c85991ac0b1` |
| `civic_character_visibility_test.gd` | PASS | `6f1f6fb26dd9c6c0ef2f3a2bf540feca1e4f52579f7fdf9cecca47b15db0aad2` |

Full 290-fixture inventory not executed as a full current suite. Earlier source-specific diagnostics remain immutable. CC-OPT-01–04 actual scoped source optimizations are verified; avoid speculation on future traffic route caches and static geometry. CC-OPT-05/06 actual rendered loading/shadows/profile and real 30-minute frame/CPU/GPU/memory on pinned Windows/Android remain separate; prior final rendered character screenshots and physical/human learner/accessibility/audio/owner save evidence remain open. No APK, CI, main, deploy, PC, signing or public release. **NO-GO** pending real release gates.


## Independent final full host rerun — 017c4a6

[Exact immutable full 290 ledger and evidence](../qa/CIVIC_CHAOS_017C4A6_FULL_HOST_DIAGNOSTIC.md). Exact 617/617 current tracked game/test/asset blobs, clean actual Godot4.8 Linux headless, preflight450/1133/125/0. One sequential worker, unchanged strict canonical runner, normal timing, isolated profiles: **290/290 executed; 289 PASS /1 original byte-identical CAR-ART-05F headless FAIL /0 timeout**, all4 exact deterministic replay pairs and negative PASS, no new failure. The independent new visibility89, resource39, sweep1063 and traffic860 checks pass including same actual 16 rigs/384 parts/17 mesh resources, 384 exact sweep outcomes96/288, actual city pressure424 and identical 840 seeded route/RNG/restore trace. Raw report `24286dee04df437ed22abc15bb8ff594b46184588600395f808d6d581e3fc6a6`, manifest `fbecb34e7cdc43a5809c2f62c518009f1f12a123e6f724fe38e5ddefb0702b0f`. Original wheel raw hash unchanged from a6a9; earlier 4.7.2 real GL PASS is separate. CC-OPT-01–04 scoped source/host work verified, not device performance. No further speculative fix; current pinned/rendered/physical/human/30min and scoped renderer/loading profile remain open. NO-GO; no PC, APK, CI/main/deploy.
