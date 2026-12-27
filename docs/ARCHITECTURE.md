# Civic Chaos — current foundation and architecture

Civic Chaos is an offline-first, third-person 3D civic-sense simulation of a fictional city. The repository pins **Godot 4.7.2 standard/GDScript** with GL Compatibility for desktop and Android. Its original modular foundation is retained; this document describes the implemented review-branch source as of 682fa32 (later scoped changes may add further behavior), not a new engine migration or production claim.

## Design rules

- Scenes own visuals; systems own decisions and authoritative simulation state.
- Main explicitly wires modular systems. Traffic uses a canonical directed lane graph; pedestrians use their own navigation/decision logic.
- Seeded behavior, state replay, safe physical callbacks and transactional restore take precedence over cosmetics or new content.
- Preserve stable IDs and validated legacy save compatibility. No unverified live systems, source-gate bypass, unrelated CI, deployment or release.

## Scene and world structure

- Entry `scenes/core/menu.tscn` with fresh story and validated Continue. `scenes/core/main.tscn` / `scripts/core/main.gd` wires the Neighborhood, Junction, Player, HUD, gameplay session, input and lifecycle. Pause/modal authority separates pausable gameplay from UI and queued safe restoration.
- `scripts/world/city_network_definition.gd` is the canonical road model shared by geometry, map and lane graph. Current authored network: 28 nodes, 45 roads and 90 directed lanes, retaining historic IDs 100–179 plus documented appended 1000–1003 and 1100–1105, including the one migrated NW junction. `junction_builder.gd`, `junction_scene.gd`, `simulation_director.gd`, traffic spawner/signal/reservation/priority controllers and pedestrian systems own actual movement and rules.
- `scripts/player/player_controller.gd` owns player identity, proportional input, movement/camera and safe mount/dismount paths. Dedicated practice bike and player car retain physical parked footprints, accepted movement and route/contact checks; interaction markers are not treated as solid obstacles. They are not autonomous real-world vehicle systems.
- `scripts/world/world_007_pilot_house.gd` is the actual two-floor pilot home, and `world_008_corner_grocer.gd` now provides one live small corner store through the reusable interior/gate kit. Other studio home/workshop designs remain staged; no claim that every city building is enterable.

## Gameplay, goals and presentation

- Four linked civic story missions: footpath tutorial, wrong-way recovery, illegal parking and market cleanup; district finale grants Free Roam. `scripts/civic/gameplay_session.gd`, mission and incident managers, staged world actors and finite event director enforce real action evidence and idempotent civic score receipts.
- `scripts/civic/free_roam_challenges.gd` and `free_roam_events.gd` currently define three repeatable event families (litter, fallen sign, misplaced cone), eight real sites, pickup/handoff, expiry and audited progression. Eight authored landmarks and existing riverfront recycling/queue/drive/parking activities are separate. Walking habit interactions reject mounted vehicle state before receipt mutation; proposed additional activities are not shipped by this architecture.
- `scripts/civic/volunteer_progression.gd` derives recognition from actual visited landmarks and verified civic event receipts, not untrusted counts or extra points. The four-visit minimum stays compatible across all eight discoveries.
- HUD, map and dispatch present canonical mission/route state and safe-area constraints. `civic_city_map.gd` uses actual expanded world geometry, pedestrian-only and road-to-foot arrival paths; `civic_hud_safe_layout.gd` and `master_hud_layout.gd` provide logical viewport/exclusion layouts. Native/rendered usability remains unverified by headless diagnostics.

## Persistence and recovery

- `scripts/core/save_repository.gd`: checksum-protected save version2, validated staged write/backup/recovery, legacy flat version1 readable. Exact chosen generation and transaction validation precede applying world/player/traffic/pedestrian/civic state.
- `scripts/core/door_checkpoint.gd`: version2 stable door registry (pilot + grocer) with version1 compatibility and safe validation/occupancy/rollback; `scripts/world/parked_vehicle_checkpoint.gd`: version1 parked identity/pose model. Actual Main coordinates preflight, commit/rollback and Continue for on-foot valid state; no silent acceptance of unsupported mounted or obstructed placement. Existing activity/receipt schema remains authoritative.
- Free Roam restore reuses only an intact identical active target pair; different/missing targets require clearance and a complete safe staged commit. Reopening UI does not grant scores or alter receipts.

## Verification and open gates

The exact current phase/status and raw diagnostic evidence live in [Civic Chaos realistic improvement tracker](CIVIC_CHAOS_REALISTIC_IMPROVEMENT_TRACKER.md). Official `tools/run_regression.py` discovers the entire registered/current fixture inventory, requires exact fixture-specific success evidence, explicit errors/replay/negative checks and schema2 exact-name report; `tools/check_game024_gate.py` independently verifies the actual matching clean revision and inventory. The cloud Godot4.8 diagnostics and later targeted results are explicitly not the pinned 4.7.2 clean host gate, physical rendered desktop/Android acceptance, measured FPS or release approval. No Unreal migration, APK, CI or publication is implied.
