# Civic Chaos — City improvement tracker

**Branch:** `review/city-street-life` · **Engine:** Godot 4.7.2 / GDScript · **Targets:** Windows PC and Android

**First milestone:** CITY-01, Market Chowk. Make one complete, walkable neighborhood with a recognizable identity, believable residents, working vehicle and pedestrian routes, several interactions, visible civic consequences and reliable Free Roam progression. The existing third-person city, road graph, pedestrian simulation, campaign, map, civic ledger and checkpoints are the starting point.

**Status key:** Planned · In progress · In review (implementation ready for acceptance) · Blocked · Done (evidence recorded). Update each row when its state changes. Record the commit, test command or device, and result in the evidence log before closing work. Assignments are workstream roles that can be picked up in a later agent session.

## CITY-01 assignments and completion checks

| ID | Owner | Status | Depends on | Deliverable and acceptance |
| --- | --- | --- | --- | --- |
| CITY-01-QA-01 | Gate and release QA subagent | Blocked | Windows gate evidence | Recover the documented acceptance route, verify a clean exact commit and attach the verifier and independent checker output. Record current PC and Android frame, traffic and save baselines. |
| CITY-01-ART-01 | Market art subagent | Done | None | Build the produce stall and loaded crate with original shaped geometry, coherent materials, ground pivots and reproducible Blender source. Review silhouettes from gameplay distance and import both in Godot. |
| CITY-01-ART-02 | Streetscape art subagent | Done | None | Build the dual-stream litter station and bus stop shelter with clear functions, crafted construction details, ground pivots and reproducible Blender source. Inspect and import both in Godot. |
| CITY-01-ENV-01 | Placement, physics testing and route review subagents | In review | ART-01, ART-02 | Place the four props in Market Chowk, fit colliders, and verify continuous access from the market entrance through the stall, curb and cleanup area. Preserve the current road, crossing, spawn and mission routes. Review lighting and wayfinding from player height on target devices. |
| CITY-01-ART-03 | Frontage art, pavement art and Godot QA subagents | Done | ENV-01 layout | Build the next market kit based on layout gaps: modular shuttered shopfront, storefront sign, collapsible barricade or signboard, street bench and a curb/ramp module. Validate dimensions, repeat placement and reuse. |
| CITY-01-NPC-01 | Population and traffic subagent | Blocked | QA-01, ENV-01 | Reuse authoritative crossings and reservations. Add safe movement to shop, wait, cross, yield and return. Exercise market queues and deliveries across seeded runs. Check that red signals, unsafe gaps and blocked crossings still override routine decisions. |
| CITY-01-ACT-01 | Activities subagent | Blocked | QA-01, NPC-01 | Give the stall, cleanup point and market pickup/queue point working prompts. Set up open/close and modest market activity changes by time. Verify every prompt remains reachable with keyboard and Android touch. |
| CITY-01-CIVIC-01 | Civic gameplay and persistence subagent | Blocked | QA-01, ACT-01 | Reuse parking, litter and pedestrian-access systems. Introduce a blocked footpath or delivery pickup vignette with distinct volunteer responses. Show actual route/access recovery and one receipt for a resolved outcome. |
| CITY-01-SAVE-01 | Civic gameplay and persistence subagent | Blocked | CIVIC-01 | Verify campaign-to-Free-Roam transition, event repetition, pre-change saves, mid-event F5/F9, relaunch and reload after completion. Check deterministic restores and one-time scoring. |
| CITY-01-QA-02 | Device QA subagent | Blocked | QA-01, ENV-01, NPC-01, ACT-01, CIVIC-01, SAVE-01 | Complete a campaign-to-Free-Roam playthrough on both targets. Walk the loop, observe distinct resident and queue behavior, clear an incident, save/reload, and profile normal and peak market activity. |
| CITY-01-INT-01 | Lead integrator | Done | ART-01, ART-02, QA findings | Keep this tracker current, inspect the first prop pack, confirm standalone load in Godot, commit it on the requested branch and record results. Review and integrate live changes in later batches. |

### Handoffs and integration boundaries

- Art owns `assets/city/market_chowk/` and the associated `tools/art/` Blender builders. Use metres, ground-level pivots, Godot -Z front, embedded materials, readable functions, and a consistent fictional Indian-market palette. Inspect bevels, profiles and materials from player height. Favor a few render surfaces, low triangle counts and no unnecessary texture dependencies for Android.
- Environment owns placement and collision review. Check `scripts/world/neighborhood_details.gd` and `scripts/world/street_furniture.gd` before choosing positions. Market entrance, crossing conflict areas, parking lanes, spawn routes and mission anchors must remain usable. Use the existing city road layout as the authority. The new paved plaza joins the east sidewalk south of Community Garden. Its four props include a roadside-facing shelter and a separate sorting station. The sorting station is decorative street furniture. The cleanup mission continues to use its original bin.
- Population owns pedestrian/vehicle schedules and movement simulations. Activities owns interaction prompts and shop states. Civic gameplay owns incident choices and outcomes. Persistence work uses the existing checkpoint and score receipt paths. Share placement and route identifiers before modifying linked scripts.
- Keep live utility AI, responsive touch/HUD changes and crowd/traffic optimization behind AUD-001. Use [the post-gate sequence](POST_AUD001_IMPLEMENTATION_PLAN.md) and issues [#50](https://github.com/gauravprajapat-23/civic-chaos/issues/50), [#51](https://github.com/gauravprajapat-23/civic-chaos/issues/51) and [#52](https://github.com/gauravprajapat-23/civic-chaos/issues/52). Use `[skip ci]` commits and local verification only.

## First prop pack

Each model is a standalone PackedScene after Godot imports its GLB. All four are ground-pivoted, face Godot -Z in model space and use embedded materials. The [Market Chowk placement builder](../../scripts/world/market_chowk_props.gd) adds them to the playable city with compact world-layer colliders and a paved, flush sidewalk connection.

| Asset | Dimensions, W × H × D (m) | Triangles | Render surfaces |
| --- | --- | ---: | ---: |
| [Produce stall](../../assets/city/market_chowk/market/produce_stall.glb) | 2.44 × 2.38 × 1.51 | 5,462 | 1 |
| [Loaded mango crate](../../assets/city/market_chowk/market/mango_crate.glb) | 0.68 × 0.23 × 0.48 | 1,314 | 1 |
| [Dual-stream litter station](../../assets/city/market_chowk/street/dual_stream_litter_station.glb) | 1.28 × 0.94 × 0.56 | 2,432 | 5 |
| [Market Chowk bus shelter](../../assets/city/market_chowk/street/market_chowk_bus_shelter.glb) | 3.91 × 2.68 × 1.85 | 4,214 | 6 |

Rebuild from the repository root using Blender 4.3 or later.

```sh
blender -b -t 2 --python-exit-code 1 --python tools/art/build_market_props.py
blender -b -t 2 --python-exit-code 1 --python tools/art/build_street_props.py
```

## Full city roadmap

| Phase / ID | Owner | Status | Scope and exit evidence |
| --- | --- | --- | --- |
| 0 / CITY-P0 | Gate and release QA | Blocked | Resolve AUD-001 / GAME-024. Verify movement, vehicles, collisions, save recovery and exact-commit evidence. Capture representative desktop and Android baseline profiles. |
| 1 / CITY-P1 | Environment and art | In progress | Upgrade buildings, sidewalks, storefronts and landmarks at Market Chowk. Deliver reusable props and verify road-to-sidewalk connectivity and collision alignment. Evaluate visual LODs from profiler data. |
| 2 / CITY-P2 | Population and traffic | Blocked | Give residents predictable home/work/shop/break destinations, group movement, safe yielding and crossing. Vary traffic during peak hours. Preserve traffic/pedestrian authority and deterministic replay. |
| 3 / CITY-P3 | Activities and city services | Blocked | Stage market opening/closing, vendors, queues and deliveries, plus buses, traffic marshals and sanitation. Add morning, evening, night and rain with safe visibility. Check schedules, service arrivals and neighborhood responses under normal and peak demand. |
| 4 / CITY-P4 | Civic gameplay and persistence | Blocked | Add branching incidents for blocked stops, signal violations, littering, queue jumping, honking, encroachment, emergency access, water wastage and public property damage. Verify visible physical recovery, distinct consequences and idempotent rewards. |
| 5 / CITY-P5 | Open-world environment and navigation | Blocked | Expand only after CITY-01 acceptance and evidence for collisions, traffic and streaming. Connect new districts by continuous roads and walkable routes with landmarks and transit. Verify district boundaries and checkpoint recovery. |
| 6 / CITY-P6 | Release QA and integration | Blocked | Polish accessibility, animation, sound, Android controls and performance. Verify Windows and Android exports, planned playthroughs, saves, device profiles and release packages. |

### Districts

| Zone | Status | Scope and evidence |
| --- | --- | --- |
| A — Market Chowk | In progress | CITY-01. Shopfront variety, vendors, deliveries, queues, parking and sanitation. |
| B — Residential Colony | Planned | Walkable housing and small parks, garbage collection, noise and blocked paths. Verify continuous sidewalks from the market. |
| C — School and Hospital Road | Planned | Safe school drop-offs and crossings, accessible paths, emergency access and responsible parking. Verify vehicle priority without displacing pedestrians into traffic. |
| D — Bus Stand and Transport Hub | Planned | Timetabled buses, passenger queues, auto-rickshaw stands and lane discipline. Verify an end-to-end boarding and stop-recovery cycle. |
| E — Park and Riverfront | Planned | Walkable park and riverfront, litter handling, trees, public amenity care and recreation. Verify accessible links and observable civic outcomes. |

The visual direction is a stylized fictional Indian-inspired city. Use market awnings, varied local storefronts, housing, street vendors, junctions, gardens and public facilities as the shared visual language. Build original models with a consistent scale and palette.

### Civic incident acceptance example

For **The Blocked Bus Stop** (CITY-P4 / Zone D), show a delivery van preventing a safe stop while the queue grows. Let the neighborhood volunteer inspect the signs and choose a polite conversation or municipal assistance. In each path, visibly move the van and resume service when the stopping area is clear. Compare outcomes using the existing Safety, Efficiency, Trust and Cooperation measures. Validate overlapping traffic and pedestrian safety, repeat play, save/load and no duplicate rewards.

### Performance and release evidence

- Target 60 FPS on a representative Windows PC and at least 30 FPS on a representative Android phone. Record device, resolution, graphics settings, build type, seed, crowd/vehicle counts, median and p95 frame time, draw calls and CPU/physics/GPU hotspots during ordinary and peak activity.
- Evaluate pooling, MultiMesh for visual-only crowds, cheaper distant visuals and AI, district streaming and bounded physics queries against the measured bottleneck. Keep safety decisions authoritative and compare identical runs before and after changes.
- Verify the original campaign and its checkpoints, F5/F9, Free Roam restoration, dynamic city events, civic score history, and Android touch and layout before release.

## Evidence log

| Item | Result |
| --- | --- |
| CITY-01-QA-01 · Base `c5596d8bc18af5d933b199b403e9b6c8e2bd299d` | `python tools/check_game024_gate.py` exited 1 with `ready: false`. The stored reports fail verification, including branch/revision matching and full regression. The historical negative-path test passed. The documented remote gate branch is absent, and historical draft PR [#49](https://github.com/gauravprajapat-23/civic-chaos/pull/49) is closed and unmerged. |
| CITY-01-QA-01 · Required acceptance | Resolve the current Windows verification ref, then run `tools/verify_game024.ps1` on Windows with Godot 4.7.2 and its matching `-ExpectedBranch`. The checker must return `ready: true` and exit 0 on the exact clean revision. Require 104+ Godot fixtures, four matching state replays, 24+ focused checks, 30+ Python QA tests, import, source preflight and the intentional failure case. Record the Windows and Android playthroughs separately. |
| CITY-01-QA-01 · Linux baseline at the base SHA | Godot 4.7.2 import, source preflight, 34 Python checks and both traffic fixtures flagged by the historical report passed. Street Life passed 142 checks and City Block Infill passed 179. Older road alignment and boundary fixtures failed on changed geometry assumptions. A broader local smoke run also exposed failures covering stop lines, lane separation and building LOD. Reconcile the old fixtures with current physical routes and investigate the other failures before a Windows gate attempt. |
| CITY-01-ART-01 / ART-02 / INT-01 · Asset verification | Blender 4.3.2 exported all four models. Godot 4.7.2 Linux headless editor import passed, and all four PackedScenes instantiated, with the displayed ground pivots, bounds and topology verified. |
| CITY-01-ENV-01 · Placement | The produce stall, mango crate, sorting station and bus shelter are installed south of Community Garden. The plaza joins the east sidewalk flush and tapers to the surrounding ground. The shelter is reachable by walking around the existing parked bike on the sidewalk. Windows and Android visual playthroughs remain pending. |
| CITY-01-ENV-01 · Godot 4.7.2 Linux | [Market Chowk regression](../../tests/city_market_chowk_props_test.gd) passed 3,975 checks across 933 walking samples and real player-input traversal from the curbside entrance through all four prop approaches to the cleanup bin via the garden. It checked solid ground, registered colliders, road exclusion and clearance at both Free Roam sites. An independent audit passed 1,035 obstruction queries, including both garden gates, cleanup and parking paths. |
| CITY-01-ENV-01 · Existing regressions | Godot source preflight and headless editor import passed. All nine focused fixtures passed on both `47f934a` and the placement: Market Cleanup Live and Checkpoint, City Street Life, City Block Infill, Neighborhood Identity, Segmented Sidewalks, Footpath Crossing, Free Roam Dynamic Locations and City Access Walk. |
| CITY-01-ART-03 · Reusable kit | The [frontage models](../../assets/city/market_chowk/frontage) include a shuttered shopfront and detachable storefront sign. Mount the sign at shopfront-local `Vector3(0, 2.311, -0.249)` with zero rotation. The [pavement models](../../assets/city/market_chowk/pavement) include a folding market signboard, street bench and curb ramp. The ramp rises 0.14 m over 1.80 m with a 1.20 m central path. All five are standalone models available for placement. |
| CITY-01-ART-03 · Godot 4.7.2 verification | The [kit fixture](../../tests/city_market_chowk_kit_test.gd) checks independent repeat placements, shared meshes, metric bounds, mounting and ramp geometry. Run `godot --headless --fixed-fps 60 --script res://tests/city_market_chowk_kit_test.gd` after editor import. The existing Market Chowk walking fixture also passed all 3,975 checks. Rebuild the models with the [frontage](../../tools/art/build_frontage_props.py) and [pavement](../../tools/art/build_pavement_props.py) Blender scripts. |
| Market traffic variety | Market taxis with roof signs and parcel cars with strapped roof loads now appear on ordinary traffic routes. The starting lane selects the appearance deterministically. The service-variant, driver-variant, mobile LOD, vehicle-agent and Market Chowk walking fixtures passed locally in Godot 4.7.2. |
| Market frontage installation | All five ART-03 models are installed. The frontage fixture passed 114 checks including real player movement over the ramp and around the parked bike. The original four-prop route passed 3,975 checks. Player-height visual review on Windows and Android is pending. |
| Vehicle body prototypes | The [auto-rickshaw](../../scenes/traffic/market_auto_rickshaw_agent.tscn) and [delivery van](../../scenes/traffic/market_delivery_van_agent.tscn) now have standalone traffic-agent scenes with fitted collision boxes and wheels driven by actual travel. Godot 4.7.2 Linux passed 104 checks covering both Market Chowk turns, braking from 4 and 8 m/s, obstacle stops and restarts on player, pedestrian, other vehicle and world layers. Minimum paved margins were 1.89 m and 1.46 m respectively. Live spawning awaits the Windows gate. Device playtesting remains pending. |
| QA gate repairs | Local tests now exercise the current segmented boundaries, 90 directed lanes, left-side separation and active stop-line vehicles. The road test verified 4,464 paved contacts. The runner recognizes fixture-specific success lines and retains deliberate failure and replay checks. Windows exact-commit acceptance remains open. |
| Supplemental Linux regression · frontage and vehicle batch | Godot 4.7.2 passed 236/253 fixtures in the full invocation, all four replay checks and the deliberate failure check. City Access Walk (7/7), Riverfront Right of Way (23/23) and Building Distance LOD passed targeted reruns after the runner and fixture updates. Combined evidence covers 239/253. All 14 outstanding failures also appear in the earlier Linux baseline. This run does not satisfy Windows acceptance. |

Outstanding Linux fixtures from this batch: `car_art_05f_motion_mirrors`, `game025_exploration_progression`, `game025_neighborhood_exploration`, `map_challenge_01_bends_and_turns`, `map_ui_03_pan_zoom_navigation`, `road_diag_02_stop_diagnostics`, `traffic_fix_13_actual_movement_label`, `ui_hud_01_compact_minimap`, `world_001a_network_compatibility`, `world_001b_organic_pilot`, `world_001e_map_parity`, `world_001f_save_contract`, `world_002b_public_spaces`, `world_003a_facade`.

### Ambient pedestrian appearance

The eight ambient zones use the same face, hair, clothing, shoes and shoulder/hip pivots as the district pedestrians. The six MultiMesh batches per visible zone support independent outfit colors. Linux Godot 4.7.2 passed the street-life fixture (166 checks), character visuals and pedestrian navigation. The pose regression compares the batched vertices to the original resident at rest and both stride extremes. Windows and Android visual review remains pending.

### Player and traffic scale

Grounded player height measures 1.753 m in Godot, with a 1.75 m walking capsule and a camera pivot at eye level. District pedestrians and ambient walkers use the same resized rig. The standard traffic car, including taxi and parcel variants, uses a 10% larger visual assembly. Its base model measures 3.422 m long and 2.078 m across the mirrors. The 3.43 × 2.08 m collision footprint follows the resized body. The separately dimensioned auto-rickshaw and delivery van retain their measured sizes.

Godot 4.7.2 Linux headless passed 95 of 96 focused fixtures, including player clearance, mounts and dismounts, Market Chowk walking, traffic stops and checkpoint recovery. The previously recorded batched wheel-spoke animation failure persists in the headless renderer. Windows and Android visual playthroughs remain pending.
