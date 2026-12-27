# Civic Chaos — game source audit and development tracker

**Repository:** gauravprajapat-23/civic-chaos  
**Branch:** review/enterable-city  
**Audited revision:** 15e255d46043978d435924ab141ad7b81fba8488  
**Status:** Read-only source audit, **NOT release verified**. Gaurav confirmed Civic Chaos and realistic improvements in Godot; no Unreal migration.  
**Current engine:** Godot 4.7-compatible project; repository engineering instructions pin Godot 4.7.2 standard (GDScript), GL Compatibility, desktop + Android, offline-first. No repository changes, migration, build, CI, publishing, or real user save access were performed.

## 1. Executive assessment

Civic Chaos is not an empty prototype. Its source provides a third-person citizen/volunteer, procedural fictional Indian-inspired city (Nagripur), traffic and pedestrians, bike and dedicated player car, four linked civic story missions, district finale and Free Roam, city map/dispatch, and a new enterable pilot home. It can be improved in its existing engine without discarding the game. A full Unreal Engine 5 migration would be a separate reimplementation.

Prioritize correction of verification and state-integrity risks before expanding content. Concrete source defects exist in the test runner, modal/pause ownership, save/restore commit ordering, stage initialization, mobile persistence, and physical obstacle semantics. These findings are source-evidenced, not newly reproduced Godot runtime failures. Each has an acceptance criterion below.

## 2. Exact audit evidence

| Item | Observations |
|---|---|
| Gameplay source | 125 first-party GDScript files, 24,295 source lines read at the exact audited revision; SHA-pinned tree. |
| Scenes/resources | 19 .tscn scenes, 186 literal res:// script references and 20 scene references checked against tree; no missing literal paths observed. This is not Godot import or visual validation. |
| Tests | 255 top-level *_test.gd fixtures, 23,705 lines statically inspected; one helper tests/support/campaign_fixture.gd. Four concrete runner-marker mismatches; 17 legacy fixtures contain bare assertions. |
| Art | 9 GLB files (1.36 MB total), 9 import sidecars, one crowd shader. No tracked conventional PNG/JPG/SVG textures or OGG/WAV/MP3 audio files found. Most buildings, characters and vehicles are code-generated. |
| Historical gate | build/game-024-verification.json is BLOCKED, SHA c634faaf77d0aa8dbb7a93c55eabd3db9eb4ad4e (November 14), 127/127 fixtures executed but exit 1, traffic_spawner and traffic_transaction_stress named failures, source_unchanged false. Not evidence for current 255-fixture revision. |
| Pilot history | docs/development/ENTERABLE_CITY_ROADMAP.md:45,54–59 records historical targeted pilot/car checks including later 24/24. No exact current full regression, rendered desktop, Android or FPS certification. |

Not performed in this audit: Godot 4.7.2 import, full regression, gameplay, rendering, physical device, real historical save migration, Android export, or performance measurements. Do not turn source observations or historical reports into current PASS.

## 3. Actual source architecture

| System | Implementation and source evidence |
|---|---|
| Entry | project.godot:10–24 -> scenes/core/menu.tscn -> scenes/core/main.tscn. scripts/core/main.gd:113–234 dynamically wires traffic, pedestrians, HUD, interactions, map, marshal, dispatch and story. Empty world/NPC/mission root scenes are scaffold, not proof of missing live implementation. |
| Player and vehicles | scripts/player/player_controller.gd third-person movement/camera and mount/dismount; scripts/world/rideable_bike.gd and driveable_city_car.gd. Dedicated player car uses swept translation and steering checks, not a full suspension/drivetrain simulation. |
| World | scripts/world/neighborhood.gd, city_network_definition.gd and procedural route/building builders; Market Chowk, North Depot Yard, South Riverfront, Station Mall, Community Garden. One recent pilot property is enterable, not every building. |
| Pilot home | scripts/world/world_007_pilot_house.gd:84–180 constructs an original 11m two-floor house, level threshold, physical swing gate, kitchen/rooms, stairs/rail and indoor camera. pilot_house_gate.gd uses E/USE and occupied-sweep checks. Reusable kit and door persistence remain open. |
| Story | scripts/core/main.gd:982–1122; scripts/civic/district_campaign.gd:7–17,38–100. Footpath tutorial -> wrong-way rescue -> illegal parking -> market cleanup -> district scorecard and Free Roam. Existing receipt and mission manager owns rewards; reopening scorecard cannot grant more. |
| Free Roam | free_roam_challenges.gd:5–56, free_roam_events.gd, event_director.gd. Repeatable litter, fallen safety sign, misplaced cone; bounded scheduler, expiry, audited outcome. volunteer_progression.gd read-only goals/ranks (3/10/25/50, neighborhood recognition), not a spendable currency economy. |
| Other activities | riverfront_habits.gd tracks real recycling/queue outcomes; riverfront_driving.gd keeps-left/clear-parking practice. living_city_zones.gd:10–19 defines eight current landmarks; guide four-visit goal is separate. Municipal dispatch uses live event IDs and shared traffic-permission binding. |
| Save | scripts/core/save_repository.gd:13–83,85–125 v2 checksum, staged temp, verified previous-generation backup, v1 compatibility. main.gd:535–609,662–970 civic, mission, world, Free Roam, exploration and player restoration; guard/rollback for most earlier actors. Gate and parked-vehicle states absent. |
| Art | low_poly_character.gd shared procedural body/limb identity; vehicle visuals, nine GLB market props, procedural facades, MultiMesh visual-only crowd, GL Compatibility. No full skeletal motion or commercial asset pack established. |
| UI | menu.gd, civic_status_hud.gd, civic_mission_guide.gd, civic_city_map.gd, free_roam_dispatch_board.gd and touch_controls.gd. Keyboard and analog touch controls; device layout unverified. |

## 4. Findings

### P0 — release blockers

**CC-AUD-P0-01 — Full regression harness can falsely reject successful current fixtures.**  
tools/run_regression.py:18–72,93–112,145–153 recognizes exact aliases/summary formats, but lacks four current success outputs:

- tests/city_practice_car_test.gd:131–132 emits CIVIC_PRACTICE_CAR N checks, 0 failures, not expected default marker.
- tests/city_pilot_house_walk_test.gd:151–152 emits CIVIC_PILOT_HOUSE N checks, 0 failures, not expected default marker.
- tests/traffic_fix_13_actual_movement_label_test.gd emits CIVIC_CHAOS_TRAFFIC_FIX_13_ACTUAL_LABEL_PASS; expected ...ACTUAL_MOVEMENT_LABEL_PASS.
- tests/world_001a_network_compatibility_test.gd emits CIVIC_CHAOS_WORLD_001A_NETWORK_PASS; expected ...NETWORK_COMPATIBILITY_PASS.

Fix exact per-fixture aliases or standard outputs. Test positive and negative cases; never accept another fixture's marker, nonzero exit, partial/failing summary, errors or timeout. Checker should verify actual discovered inventory, not merely historical minimum 104. Run current exact SHA with pinned 4.7.2 before enabling further live gameplay changes.

**CC-AUD-P0-02 — Pause/modal ownership may leave simulation advancing.**  
scenes/core/main.tscn root process_mode=3 (ALWAYS); junction inherits, creates SimulationDirector with no override (junction_scene.gd:21–48); simulation_director.gd:19–20 advances clock. Main adds DistrictPedestrians without pausable override (main.gd:150–165), game_lifecycle.gd:26–28 only sets SceneTree.paused. No live caller of set_simulation_paused found. Main ALWAYS _process at 1565–1575 also retries stages. MAP/CALLS pause at 1337–1365,1498–1521; F1 handler 482–510 doesn't check map/dispatch flags; modal inputs consume their own keys only. Reproduce pause/map/CALLS/results with clock tick, car/walker positions, timers, held input and F1/F9; separate pausable world and always UI/queued restoration under one modal authority. Zero gameplay advance during pause, one predictable resume, no stuck input or controls behind modal.

**CC-AUD-P0-03 — Late Free Roam restore can fail after earlier world commit.**  
main.gd:760–767 validates static checkpoint records; 918–968 finishes earlier transaction and ultimately reports successful restore. _start_free_roam_events at 1154–1155 only warns when restore fails, while discovery 1170–1176 can autosave. free_roam_events.gd:608–617 has real site clearance, target staging and director failure returns. A checksum-valid checkpoint can therefore hit a late physical failure after earlier actors/ledger changed. Reproduce blocked saved incident site and injected target/director failure followed by save/reload. Include Free Roam props/director/exploration in true rollback or reject without earlier mutation. No false success, duplicate receipt or overwrite of failed generation. Semantic-backup recovery explicit.

**CC-AUD-P0-04 — Story can stall on failed staging and partial ledger mutation.**  
main.gd:1042–1055 Market Cleanup configure only warns/returns; periodic retry 1565–1575 covers wrong-way/parking but not cleanup. market_cleanup_mission.gd:46–61 creates incident before mission registration/start; subsequent failure risks orphan/duplicate history. Inject staging/registration failure for each stage and test actual recovery. Transactional setup, bounded retry with truthful help, four transitions exactly once or safe explicit failure/reload.

**CC-AUD-P0-05 — Touch-only ordinary save/load and Continue absent.**  
scenes/core/main.tscn PausePanel contains Resume and Main Menu only. touch_controls.gd ACTIONS are jump, sprint, interact, pause. main.gd:501–506 save/load depend on F5/F9; menu.gd:39–56 START STORY/HOW TO PLAY/QUIT no Continue. Add pause Save/Load/Restart and main-menu Continue only with available valid checkpoint, visible backup/error status and confirmation before abandoning unsaved progress. Use same selected generation on safe physics tick. Test every campaign stage, fresh/cold launch, corrupted primary backup and blocked rider save entirely by touch.

**CC-AUD-P0-06 — Analog motion and physical collision semantics.**  
player_controller.gd:181–188 normalizes movement after joystick magnitude, so partial tilt becomes full speed. rideable_bike.gd:33,781 parked bike is layer 16 only; pilot_house_gate.gd:31 sweep mask 2|4|8, vehicle_agent.gd:266 obstacle query 1|2|4|8, district_pedestrians.gd:696 obstacle query 1|4 omit it. Meanwhile driveable_city_car.gd:22 includes layer 16 also used by non-solid civic interaction markers (cleanup_target.gd:21, wrong_way_report_marker.gd:7). Adopt explicit physical-obstacle and interaction semantics, not blind widening of masks. Test 25/50/100% analog incl diagonal/deadzone, keyboard unchanged; physical parked bikes block safely; markers remain interactable without stopping cars; occupied gate sweep rejects. Preserve safe mount/dismount and existing road-physics invariants. Fictional game physics only.

### P1 — major gameplay, persistence and presentation

- **Interior/vehicle checkpoint continuity:** pilot_house_gate.gd:8–15 starts open; main.gd:535–609,615–649 no gate/vehicle state. Existing roadmap expressly says parked car position session-local and gate not persistent. Use stable IDs and versioned validated optional state with safe legacy defaults. Test both floors, closed/open gate, bike/car parked state, old save migration, no trapping/phantom rider. Do not enable save while mounted before coherent mounted-state contract.
- **Reusable enterable spaces (EC-02/03):** existing one pilot home, not universal enterability. Reusable door/room/stair/furniture/prompt/indoor-camera kit; add small house/shop/café/civic row only after pilot route, gate, room, camera and save acceptance. Map clearly distinguishes inaccessible shells.
- **Game feel and reliability:** driveable_city_car.gd:168–196 uses acceleration/speed/yaw plus sweep and ground probe. Improve bounded frame-independent accel/brake/reverse/steering, collision feedback and matched animation, preserve lanes, safe exit, deterministic traffic and same player identity. Compare actual 30/60Hz movement at safe fictional test route; no broad rigid-body rewrite before baseline.
- **Content/replay:** four current story missions and three Free Roam incident archetypes established. Proposed distinct activities: blocked bus stop, obstructed crossing, litter sorting, damaged public sign, queue guidance, accessible-path clearance, delivery parking recovery, fallen market cone, public-space maintenance and school/hospital curb access. Proposed, not implemented. Each needs authored physical target, 2–3 safe actions with outcomes, observable recovery, expiry, guide, exact receipt, restart/save and 3–5 seeded variations. Reuse existing civic ledger, never fake NPC resolution or add unearned points.
- **Audio and visual direction:** agent_feedback.gd:20,36–38 audio node only plays with assigned stream. Across 125 scripts no stream assignment or tracked audio assets found. Add original/license-cleared footstep/UI/engine/market/event cues, volume/mute settings and pause lifecycle. Consistent original stylized Indian-market visual kit, shared materials, clear landmarks, same character identity and restrained lighting. No copyrighted music. Test audible state and volume persistence.
- **Performance:** main.gd:145–149 registers high meshes without low-detail proxies; graphics_lod.gd:42–60 correctly keeps essential shells visible, so generic LOD offers little reduction absent actual proxies. Existing ambient crowd/vehicle batching and facade distance rules useful. core/performance_capture.gd supplies bounded report model, no live caller found. Opt-in real profile capture, then measured material reuse, real proxies/batching/streaming. Desktop 60FPS and Android 30FPS are existing targets, not observed values. Report frame median/p95, CPU/physics/GPU, memory, actor count, resolution/quality/device/seed, 10–30 minute profiles.

### P2 — polish and maintainability

- Consolidate modal/mission UI and accessibility: text scaling, safe area, keyboard focus, visible buttons, non-color-only cues. Current guide describes directional buttons although actual touch uses analog.
- Refresh stale docs: docs/ARCHITECTURE.md describes placeholder foundation; source now has dynamic city. README/ROADMAP older scope and docs/ANDROID_EXPORT.md old Godot4.4.1 differ from current 4.7.2 pin. Preserve history separately, one current tracker.
- Migrate 17 legacy bare-assert fixtures to explicit failure exits without reducing assertions: agent_feedback, ai_lod_scheduler, deadlock_detector, deadlock_recovery, city_metrics, civic_hud, debug_telemetry, event_director, graphics_lod, incident_lifecycle, mission_framework, pedestrian_navigation, parking_capacity, player_civic_interactions, social_influence, vehicle_behavior, wrong_way_scenario. Conditional quit/summary fixtures may already be valid; do not blanket flag.
- Actual export_presets.cfg Android Debug only, arm64-v8a, org.civicchaos.game v0.1.0/code1. Confirm original package and matched templates; debug success not production acceptance. Signing/publishing separately authorized.

## 5. Development and acceptance tracker

All entries OPEN; this audit did not implement or newly execute Godot tests.

| ID | Priority | Work | Dependency | Acceptance |
|---|---|---|---|---|
| CC-R00 (DONE) | P0 | Confirm exact game/repo/branch and engine decision | Owner | Preserve main and current project; no migration by assumption. |
| CC-R01 (DONE — strict source QA) | P0 | Four exact marker fixes, Python runner tests, current inventory gate | R00 | Positive/negative alias tests, fail-closed, 255+ exact discovered fixtures. |
| CC-R02 (BLOCKED — pinned 4.7.2) | P0 | Pinned baseline import/full strict regression and four state replays | R01 | Exact clean SHA, Godot4.7.2, no engine errors/timeouts, complete inventory and logs. |
| CC-R03 (PARTIAL — host fix verified) | P0 | Pause/modal authority, pausable gameplay | R02 | Story/Free Roam pause/map/CALLS/results; zero clock/car/walker/event changes, correct focus, one resume. |
| CC-R04 (PARTIAL — host transaction verified) | P0 | Atomic Free Roam/player/world/checkpoint restore | R02 | Inject blocked site/staging failure; old world/ledger/disk preserved; backup explicit. |
| CC-R05 (PARTIAL — staging recovery verified) | P0 | Stage initialization rollback, retry and exact reward | R02/R04 | All four mission transitions plus injected registration/actor failure, no forever-stall or duplicated receipts. |
| CC-R06 (PARTIAL — host touch/Continue verified) | P0 | Mobile Save/Load/Restart/Continue | R03/R04 | Touch-only all stages, cold launch, corrupt primary backup, unsaved confirmation. |
| CC-R07 (PARTIAL — host proportional controls) | P0 | Analog proportional movement | R02 | 0/25/50/100%, diagonals/deadzone, keyboard unchanged, 30/60Hz. |
| CC-R08 (PARTIAL — host physical taxonomy and mission masks) | P0 | Physical obstacle vs interaction semantics | R02/R07 | Parked bike, gate sweep, marker/physical collider, vehicle/pedestrian/spawn/restore clearance. |
| CC-R09 (PARTIAL — host car handling) | P1 | Player-car/bike steering, braking/reverse, movement feedback | R07/R08 | Contact/recovery, identity, camera, safe exits, old traffic correctness. |
| CC-R10 (PARTIAL — host V1/V2 checkpoint/route verified) | P1 | Versioned gate, parked vehicles and indoor save continuity | R04/R08/R09 | Old save migration, upstairs/downstairs, open/closed gates, parked vehicles, no phantom rider. |
| CC-R11 (PARTIAL — reusable kit used by two live entrances) | P1 | Reusable EC-02 door/interior/stair/camera kit | R08/R10 | Actual street->kitchen->upper->street route, blocked/open gate, camera. |
| CC-R12 (PARTIAL — live corner grocer host verified) | P1 | EC-03 small enterable block and walk/drive/park loop | R09–11 | Continuous sidewalks, drive->park->enter->leave->remount on PC/mobile. |
| CC-R13 (PLANNED — contract assessment) | P1 | Ten proposed activity contracts and original content | R05 | Stable physical targets, safe choices, expiry/reward/state/guide definitions. |
| CC-R14 | P1 | Implement 2–3 content batches, map/dispatch/guide integration | R13 | Each activity start/retry/resolve/expire/save/replay, bounded concurrency. |
| CC-R15 | P1 | Original art/materials/character/vehicles/ambience/UI | R02/R11/R12 | Original license-reviewed assets, rendered player-height comparisons, mute/pause lifecycle. |
| CC-R16 | P1 | Actual CPU/rendering/crowd profile then optimize | R02/R08/R12 | Same-seed/device profiles baseline+after, no safety regressions, measured 60/30 targets separately. |
| CC-R17 (PARTIAL — host fixture integrity + diagnostic) | P2 | Explicit exits, docs and current acceptance record | R01 onward | No test assertions weakened, docs truthful, no stale report. |
| CC-R18 (BLOCKED — release acceptance) | P0 | Complete desktop/Android release candidate verification | All applicable prior | Full strict current SHA + rendered/device playthrough, legacy save, touch/desktop, real profile, export; explicit owner approval. |

## 6. Visual/gameplay direction

Preserve fictional civic-sense identity: a compact readable HUD, real objective evidence, street signs, clear contrast, consistent original architecture/materials, distinctive vehicles/residents, feedback tied to actual interactions. Build constrained commute/market/rest routines, queues and ambient day rhythm rather than unrestricted entity count. Visual crowds may be batched; authoritative pedestrians still own crossings and collisions. Keep four civic metrics Safety/Efficiency/Trust/Cooperation and existing idempotent ledger. New activities cannot score simply entering a venue or reopening a result screen.

## 7. Godot vs Unreal Engine 5 decision

**Confirmed decision: stabilize and refine Godot.** Unreal migration is outside this plan. Current project already targets offline desktop + Android and contains substantial working-source city behavior. Unreal Engine is not an in-place upgrade; a new project would require a separately tested implementation.

| Existing artifact | Migration implications |
|---|---|
| Nine GLB props/material inputs | Potential reusable art; verify Unity/Unreal-independent scale, orientation, pivot, material/license and actual import. |
| Procedural buildings/home/vehicle geometry | Export or rebuild reviewed geometry and engine-native collision/camera components. Godot scenes and GDScript builders do not execute in Unreal. |
| 125 gameplay scripts / 255 fixtures | Preserve behavioral specs, stable IDs, deterministic seeds, safety contracts and outcomes. Reimplement in new engine-native C++/Blueprints with equivalent tests. |
| Traffic graph/NPC/mission/ledger/save | Port data/algorithms with versioned compatibility, replay proof and explicit safe historical save handling. |
| HUD/map/input/renderer/shader/audio/mobile | Recreate using new engine-native APIs; separately profile actual Android target. |
| Validation | New isolated pilot: one home + walk/bike/car + one civic mission + save/load + mobile. Verify before porting whole city; keep existing branch intact. |

No Unreal .uproject/project source found in the audited tree. No install, migration, engine build, CI or deploy was performed. Engine choice alone does not fix game logic or establish realistic art/physics.

## 8. Acceptance sequence

1. Confirmed target: Civic Chaos on Godot. Work in isolated clean review checkout; do not overwrite dirty edits or real saves.
2. Repair harness markers, run Python checks/preflight, import Godot 4.7.2, and execute current full inventory with strict unique PASS markers/summaries, exact matching replay state, zero errors/timeouts. Attach actual SHA and logs.
3. Reproduce each P0 in actual entry scene with synthetic saves and safe fictional physics. Verify bounded fixes, preserve existing invariants and no production state.
4. Rendered desktop: menu -> four missions -> finale -> Free Roam plus added activities; map/CALLS/pause, checkpoint/recovery from each phase; gate/stairs/bike/car loops, real city movement and visual review.
5. Real Android: fresh install, touch-only complete progression, cutouts/rotation, background/resume, pointer cancellation, Save/Load/Continue, indoor/vehicle loop and measured low-end performance. APK export alone is not acceptance.
6. Record exact real evidence and owner approval; never claim production release or publish until required signoffs.

**Conclusion:** source coverage and concrete priorities established. Runtime confirmation and implementation remain pending. Existing documentation/history is evidence of prior work, not current release readiness.

## 9. Implementation status

- CC-R00: DONE — owner confirmed Godot and exact project.
- At original audit CC-R01–CC-R17 were OPEN. The dated implementation evidence and updated status rows below supersede that initial audit snapshot; pinned/device gates remain distinct.
- CC-R18: BLOCKED pending full pinned host and real device/release acceptance. No APK/CI/deploy without separate authorization.

### CC-R01 — runner and evidence contract (source/QA DONE; engine gate OPEN)

- Canonical inventory at audited revision: 255 top-level Godot fixtures; all registered mandatory filenames exist. Future fixtures are discovered automatically.
- Corrected exact four fixture-specific output aliases/summaries. Only one exact expected PASS marker or positive zero-failure summary qualifies; duplicate, unrelated, malformed, timeout, nonzero or engine-error outputs fail.
- Schema 2 report records exact expected names; the final runner checks unchanged inventory and SHA, and independent handoff gate compares exact names against current workflow + disk, per-test exit/timing/error/marker evidence. Old schema/count-only reports cannot qualify.
- Baseline Python unit suite 32/32, revised scoped 39/39 passed, including synthetic CLI entry point with changed source SHA rejected. No Godot runtime or pinned full regression has been run in this QA batch. CC-R02 and R18 remain open/blocked until actual pinned engine evidence. Main, CI, APK and publishing untouched.

### CC-R02 diagnostic / CC-R17 historical regression correction

- In an isolated cloud host with exact gameplay graph (290/290 hash-verified files, all nine GLB assets) and test source (256/256 hash-verified files including helper), source preflight passed 402 sources / 938 resource references / 115 global classes, no issues. Godot 4.8 diagnostic import passed, no engine error. This is same gameplay source as audited 15e255d, plus new QA runner; **NOT** pinned 4.7.2 or release acceptance.
- Two exact actual fixtures that previously lacked registered summary patterns passed with corrected strict runner: city_practice_car and city_pilot_house_walk. Actual traffic_fix_13 label fixture remains red in original source; vehicle movement feedback owner has confirmed separate product defect and is addressing it. No marker or assertion waived.
- WORLD-001A exact old fixture had 17 actual failures: historic grid-only count and NW coordinates no longer describe the deliberately expanded city. WORLD_002C2_CONNECTED_NEIGHBORHOODS documents 26 nodes/42 roads and lane1000–1003; WORLD_004B_NORTHWEST_SPACING_PILOT explicitly moves only node1:1, 4 edges/8 directed lane migration lengths; WORLD_005_SOUTH_RIVERFRONT adds 2 nodes, 3 roads, lane1100–1105, now 28/45/90. The revised fixture requires exact original 25-node/40-road prefix, all 80 legacy IDs/ordering/speeds, old graph endpoint/length and unchanged geometry, only documented NW move/8 migrations, exact expanded inventory and lane IDs, prior legal turn ordering retained, all 90 current lanes connected without immediate U-turn, and duplicate lane rejection. Actual revised Godot4.8 diagnostic exit0, exact PASS. No gameplay source changed. Pinned complete suite, physical acceptance, and release remain open.

### CC-R17 — legacy explicit failure integrity (host diagnostic DONE for this batch)

- Preserved all 262 original predicates and their single evaluation/order across 17 old fixtures; replaced bare assert with a fail-fast explicit error, quit(1), and return, without disabling any conditions. Godot4.8 exact baseline 17/17, revised 17/17, deliberate first-failure injection into each disposable fixture 17/17 returned exit1 and no PASS marker; exact fixture restored after each. All five Python test modules now also passed 43/43 in isolated source QA, including UID-ignore and traffic indentation checks. All three dynamic PASS-format fixtures (WORLD004, WORLD004B, WORLD005) passed actual strict diagnostic marker checks. No gameplay change or pinned acceptance in this QA batch.

### Confirmed parallel changes and outstanding gates

- CC-R07/R08 (proportional controls, physical parked-bike collision taxonomy) source and focused host diagnosis: 48cc6aa. Actual new 23/23 checks vs original 14/23; old 28/28 focused. Analog speeds reflect 20/50/100% input; parked bike blocks genuine physical paths, markers remain non-solid, and actual vehicle stopped feedback no longer incorrectly displays generic alert. Prior traffic label fixture now passes. Physical device and pinned integrated gate remain OPEN; broader car handling (R09) separate.
- CC-R11 staged reusable gate/zone kit and off-map small interior prototype: 1373bfad. Actual diagnostic gate17/17 and staged venue48/48; house24/access7/practice24/bike23 and existing LOD/world collision fixtures passed. See docs/development/EC02_REUSABLE_INTERIOR_STAGING.md. R11 PARTIAL; this is a staged prototype, not live city access. CC-R10 checkpoint persistence, actual small live block R12, native/visual review and pinned gate remain OPEN.
- CC-R13 assessment (not new feature implementation): current CivicFreeRoamChallenges supplies exactly three repeatable archetypes and eight sites; existing riverfront habits already provide recycling/sorting and waiting one's own turn. Sign/cone/recycling improvements must not be marketed as new independent modes; queue guidance is a new authority contract, not reuse of the wait widget; illegal parking is story-only (not a separate repeatable delivery activity). Existing OLD BUS STOP is a static world prop, no bus-stop event. Dedicated accessible-path, logistics and school/hospital curb contracts/verified sites are absent. Keep these activities PLANNED until authoring, real physical targets and evidence/reward/expiry/restore contracts are implemented. Do not invent or count unavailable content.

### CC-R03–R06 lifecycle, checkpoint, staging and Continue (Godot host)

- Exact baseline actual Main Map advanced city clock 3→11 and F1 resumed world behind still-open Map. Corrected pausable junction/world/actors/Free Roam/exploration and main mutation loop, explicit overlay pause ownership, input cancellation and real touch pause controls. Actual Main Map/Calls/pause immobilize city snapshot/player/event timer; F1 closes owner, one resume, correct held-input release. Results UI regression passed; actual rendered modal/focus/device acceptance pending.
- Exact baseline actual failed Market Cleanup configure wrote orphan incident. New failed stage detachment, exact civic history rollback, five bounded 4-second retries and actual Guide retry/reload/restart controls. Actual tutorial completion/marker restoration and injected cleanup registration failure with scoped synthetic prior stages; retry registers one incident, zero unearned/duplicate receipts. Actual all four mission interactions produced valid completed campaign checkpoint in controlled host fixture; independent injected actor failure for every stage still pending.
- Exact baseline genuine completed campaign+Free Roam save loaded into actual Main with blocked physical event site returned success after earlier civic commit. New two-phase Free Roam director/target preparation and precommit exploration, exact in-memory civic rollback, retained old physical tutorial marker/city/player, rejected generation save latch; same persisted selected generation succeeds after blocker removed and unchanged full event/receipt records. Explicit prior Backup restore; first save after recovery preserves known-good backup instead of promoting rejected primary. Actual Menu→Main Continue transfers the exact selected generation across scene change, despite a later synthetic disk generation; no remixed checkpoint. Touch Save/Load/Backup/Restart/Menu confirmations and visible status; no real save was read.
- Four new actual tests all PASS on combined published physics+EC02 source, 25 relevant prior suites PASS on physics-combined source, pilot house/car checkpoint/Free Roam restart/menu PASS on EC02-combined; exact car-contact `06ad4238` latest retest 5/5 (all four new + car checkpoint). Clean import, no ERROR/SCRIPT ERROR in accepted logs. Godot **4.8** cloud available, not pinned4.7.2. Remaining pinned integrated baseline, rendered desktop/results focus, Android touch/device, earlier historical saves, gate/parked vehicle persistence CC-R10, full release remain OPEN. See [P0 lifecycle evidence](development/P0_LIFECYCLE_CHECKPOINT_VERIFICATION.md).

### CC-R01 follow-up — staged interior marker registration and integrated QA

- Exact 27eacd9 combined diagnostic game/test source verified 563/563 relevant blobs and 258 fixtures, preflight407 sources/950 references/115 classes/no issues; actual cloud Godot4.8 import passed. Actual six cross-batch fixtures: traffic movement label, agent feedback, parked-bike analog, door reuse (17 checks), staged venue (48 checks), WORLD-001A. Product outputs exit0 and no engine errors. Two new EC02 summary outputs had previously been omitted from strict runner registration; exact named fixture patterns now recognize these actual logs while still rejecting wrong fixture, bare PASS, zero/failed check count, malformed, duplicated or quoted lines. All five Python modules 44/44 after correction. No generic matcher widening.
- CC-R09 dedicated car handling focused host batch 06ad423: new 8/8 vs original4/8, 10 prior focused suites, exact support under all four tyres, bounded sweep through frame/rotation contact, wheel animation from accepted displacement, curb12cm/reverse retained. Device/render/actual frame-budget verification remains OPEN.
- CC-R03/R04/R05/R06 lifecycle source batch 7e64f47 follows exact verified worker evidence (five latest combined host fixture runs), tracker stage and file details retained above. Pinned engine/device/current full gate remains OPEN. Do not infer full release acceptance from focused passes.

### CC-R08 follow-up and exploration recognition correction

- Mission occupancy consistency dcdc4b7: new mission collision checks actual24/24 (original15/24) and all eight Free Roam site endpoint checks41/41 (original24/41), with focused original mission and combined lifecycle/free-roam tests. Parked bike is a physical obstacle for already-authorized mission targets/events; no unsafe spawn/interaction shortcut. See exact regression fixtures civic_mission_parked_bike_test and free_roam_parked_bike_site_test. This commit is the frozen 265-fixture integrated diagnostic reference, not a pinned release result.
- Expanded exploration revealed a real gameplay-model defect: original fixture assumed four landmarks despite eight authored zone IDs; after checking the eight exact IDs and saved/legacy discovery idempotence, original model actual test exited1 at visit5 because Neighborhood Guide rejected visited>4. New recognition-only model validates 0..actual authored catalog max, preserves the original minimum four visits plus three verified civic event receipts and permits any additional valid visit. No score/reward mutation, new content, fabricated receipt or invalid count accepted. Revised fixture checks exact eight stable discoveries, duplicate/unknown/unsupported save rejection, old four-visit save restored and new four emitted once, all eight save/reload, zero-to-eight thresholds and invalid counts/forged receipts. On combined dcdc source plus only this model/test fix, actual Godot4.8 import zero errors and six strict fixtures PASS (exploration, volunteer progression, Free Roam live/director, P0 Free Roam transaction, parked-bike site). The frozen dcdc full diagnostic remains immutable and may report the old exploration failure; this later fix is separate. Pinned and native acceptance remain OPEN.

### Integrated diagnostic and historical fixture reconciliation

- Frozen revision dcdc4b7a8b245e03a15051fc70cc5755b140a52d: 570/570 relevant source blobs verified pre-import; full 265/265 fixtures executed in isolated cloud Godot 4.8 (not 4.7.2), **251 PASS / 14 FAIL / 0 timeouts**, all 4 deterministic state replays and intentional negative path PASS, import exit0/no engine errors. Source preflight415 files / 981 references / 115 classes / no issues. Nine import sidecars rewritten by engine, no gameplay source change. Immutable raw summary and each fixture's exact result: [dcdc host diagnostic](qa/CIVIC_CHAOS_DCDC_HOST_DIAGNOSTIC.md). Do not reinterpret subsequent targeted passes as the old run being all-green.
- Nine historical test-only corrections verified actual strict PASS on exact dcdc gameplay source plus the separately committed recognition model (be702c), not a full newer suite: game025_neighborhood_exploration (eight stable destinations, true on-foot north, road-to-foot arrivals), map_challenge_01 (16 S-bends, migrated original endpoints/road clearance/warning sign/turn logic, only explicitly authored organic/NE curve types), map_ui_03 (old projection preserved plus exact expanded city and actual pan zoom mouse/pinch/recenter/overview), ui_hud_01 (old compact helper preserved plus real current SafeLayout rect, exclusions, actual 44px launcher), world001b/e/f and world002b (old 80/84 lane prefix and true 45/90 current inventory, live west T Give Way metadata, legacy checkpoint rejection/stage/abort, real plaza/collision constraints), world003a (one documented physical pilot home replaces a solid box, remaining 18 facades retain every geometry/collider/color/determinism invariant and six axis plus analytically required two residential roof normals). No gameplay source modified in this test-only batch.
- Original car_art05f remains **environmental readback BLOCKED**: standalone no-game one-instance MultiMesh set/read of two different nonidentity transforms returns identity both times (buffer size0) in cloud headless renderer, and exact original source reproduces 0/20 spoke changes. Original assertion untouched. No rendered/pinned product pass inferred. Separate physics fixture corrections and lifecycle idempotent restore product fix are worker-owned; later exact branches require their own integrated acceptance.

### Required rendered end-to-end Switch House acceptance (owner/device gate)

1. Launch standard city and walk from street to the existing pilot house with the same player identity; park the bike at a legal clear spot without blocking sidewalks, doors, NPC paths or access to the house.
2. Approach and use the actual gate; traverse downstairs rooms/kitchen and stairs to upstairs room, inspect camera occlusion and movement at genuine scale. Close/open gate only when clear, descend and exit to street; no jumping through collisions or teleporting.
3. Enter the dedicated player car, drive and park beside the bike with valid full footprints, walk back toward the house. Verify no overlap, correct park orientation, wheels/door cues, visible avatar and remount affordances.
4. Save from valid on-foot state, close the game (cold relaunch), select Continue and check exact selected generation, player and house state, parked bike/car poses and door state, original mission/receipt context, no duplicate rider or blocked recovery. Test invalid or blocked restored placement fails closed with prior state preserved. Verify both keyboard/mouse desktop and real Android touchscreen; do not use mounted saves or live state until their explicit release contract is verified.
5. Repeat the full sequence with actual rendered daylight/lighting and real camera, accessibility/cutout and performance checks. This is a user-visible acceptance route, not verified by source host tests or a prior APK. Pinned clean-source 4.7.2 and device proof remain separate; no release, publishing or APK build authorized by this plan.

### CC-R10 property checkpoint and Switch House (actual Godot host)

- Versioned optional door/parked-vehicle records retain legacy missing fields (local current state or fresh authored defaults). Five stable player-owned parked vehicles and pilot_house/front_gate exact registry; strict type, identity, shape, support, target occupancy, gate sweep and saved Free Roam probe preflight. Only commit synchronous prepared parked → door → player after fallible world/civic/roam stages succeed. Invalid or blocked save/restore leaves verified primary and backup or prior live state intact, respectively. Save-side preflight explicitly asks player to move clear and retry; no collision bypass.
- Original R10 baseline lost gate and moved parked poses after successful restore. Actual P1 property fixture verifies real drive/ride/repark, upstairs/closed gate/indoor camera, legacy omission, corrupt/duplicate identities, prospective parked overlap and gate sweep, failed restore save latch, obstructed save disk retention and clear-space retry, exact cold Continue.
- Original full-route diagnostic parked real car beside bike; trying to enter the gate directly physically overlapped the car (independent actual capsule query confirmed hit). Corrected actual route walks clear, not through collision. `p1_switch_house_route_continue_test.gd` final **31 checks, 0 failures**: after synthetic initial placement beside authored bike, actual ride/park → gate/kitchen/rooms/stairs/upstairs → descend/exit → actual car drive/park ~4.7m beside bike → clear sidewalk walk → Save → fresh Menu Continue exact player, open gate, five parked records and no phantom mounts. Prior physical house gate close/reopen/blocked traversal and separate indoor closed-gate cold restore pass.
- Combined actual gate31 and parked40 focused assertions pass, pilot house24 and practice car24 pass; final exact Main six independently rerun old checkpoint/player/lifecycle/menu suites and ten current P0/Free Roam suites pass including actual full campaign property rollback/retry. Repaired a new idempotent Free Roam replay defect (persisted numeric representation + intact actual props): same valid existing physical event keeps exact nodes; missing or different target still preflights real site, never duplicates/respawns or bypasses occupancy. New neighborhood replay regression pass. Clean Godot4.8 import, no accepted ERROR/SCRIPT ERROR logs.
- [R10 verification](development/R10_PROPERTY_CHECKPOINT_VERIFICATION.md). Host **PARTIAL**: pinned4.7.2 clean-source full suite, rendered desktop and Android actual input/visual/performance/legacy migration scenarios still OPEN. No APK/install/CI/release. R12 staged grocer not activated by this change: future explicit registry migration required to preserve pilot-only v1 checkpoints, and actual lot acceptance must be independent.

### EC-03 live corner grocer / CC-R10 explicit V2 migration / CC-R12 (actual host)

- Default city now builds exactly one additional enterable corner grocer on previously empty authored southeast plot via a conservative static clearance guard. Existing lot/infill, protected spaces, actual authored road geometry, meshes, colliders and walkable approach remain unchanged: original world fingerprint 1,942/1,942 exact. The grocer and pilot house use the same physically blocked/open hinged gate and indoor camera kit, stable IDs `southeast_corner_grocer/entrance` and `pilot_house/front_gate`. No activity/reward for merely entering a venue.
- Exact combined latest player + live world + V2 registry: live-city entrance/approach/leave fixture **31/31** actual, explicit road polyline buffered access strip, two physical sides, support/camera/gate occupancy. [EC03 live corner grocer](development/EC03_CORNER_GROCER_LIVE.md).
- Door registry now strict V2 both exact known IDs; V1 exact pilot-only accepted and explicitly defaults newly authored grocer OPEN, preserving historical pilot value regardless of new grocer's current state. Unknown, duplicate, missing, malformed, unsupported future and incomplete live registry reject; V1 cannot sneak in new records. V1 default still must pass same real target leaf/sweep and body pose tests. Old checkpoint completely omitting door record retains both live states. New captures always exact V2.
- Actual `p1_door_registry_migration_test.gd` **35/35**: V2 close both/save/reload, V1 warm/current-closed grocer opens by authored default, blocked default rejected without side effects, exact historical V1 checksum retained through warm/cold Menu Continue, explicit next Save upgrades V2 and preserves verified V1 backup. No automatic migration/rewrite of real saves; only named synthetic test files.
- Exact combined original Switch House + fresh Menu Continue **31/31**, updated actual P1 property/save guard PASS; previous ordinary door17/17 and reusable venue48/48 on activated latest-player world, city access7/7 and pilot24/24. Original world collision and LOD fixtures passed. No collision or prior behavior weakened.
- Final combined focused prior 14/14: p0 lifecycle/staging/full Free Roam transaction/menu, actual gate31/parked40, neighborhood/accounted event replay, Free Roam restart, car checkpoint, player atomicity/safe restore, lifecycle/menu and record shape checks. Clean actual Godot 4.8 import; pinned4.7.2/full strict, rendered desktop/Android actual controls, cold app restart with historical owner saves (only when authorized) and real performance remain OPEN. No APK/CI/device installation, no public release or additional venue expansion.
