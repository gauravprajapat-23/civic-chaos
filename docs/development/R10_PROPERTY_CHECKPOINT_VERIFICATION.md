# CC-R10 — Property checkpoint verification

This records actual Godot 4.8 headless host evidence for the review branch, integrating R03–06 lifecycle, R08/R09 vehicle safety, and R11 reusable pilot gate. Godot **4.7.2** is the project-pinned engine and was unavailable on the cloud host. All file operations used synthetic named test generations in isolated XDG profiles, never user saves. No APK, CI, install or publication.

## Contract

- Door v1: `door_checkpoint = {schema_version: 1, doors: [{venue_id, door_id, opened}]}`. Exact registered current pilot_house/front_gate. Parked v1: `parked_vehicles_checkpoint = {schema_version: 1, vehicles: [{id, kind, position:[x,y,z], yaw}]}`. Exact five stable IDs: city_bike_0, city_bike_1, riverfront_practice_bike, pilot_practice_car, pilot_practice_bike.
- New valid saves write both records. Legacy saves without records retain session-local property state, or authored defaults on a fresh launch. No invented actor, mounted state or silent identity replacement. Unknown, duplicate, missing, nonfinite, unsupported or wrong-shape values reject before property mutation.
- Actual vehicle shape/ground and prospective pair/actor bounds, pure grounded player placement, gate final leaf/full swept arc and saved active Free Roam source/destination separation must all pass. Current actor transforms supplement engine broadphase (may lag inside one physics tick). Existing current gate/world query can conservatively reject; clear the destination and retry, never disable collisions.
- Commit parked → gate → player only after all fallible transaction stages succeed; earlier world/civic stages roll back on rejection. Save-side uses identical property preflight before writing, so an immediately nonrestorable pose cannot overwrite a verified generation. Player can move clear and retry without a global load-error latch. Paused touch save remains covered.
- Same existing physical Free Roam event restoration compares actual canonical serialized details plus intact exact target evidence, reusing nodes without unnecessary fresh-site occupancy check. New/different/missing targets still require real physical preflight, including parked-bike collision layer32. No duplicate event credit or site bypass.

## Observed reproductions and acceptance

| Fixture/evidence | Actual result |
| --- | --- |
| Previous R10 baseline, selected generation with no property records | Restore returned success but ignored changed gate and parked car; red reproduced. |
| Actual registered gate helper | 31/31; prospective actor overrides, full sweep, real parked-bike collision, queued interaction reset, same-tick rollback and later physical collider sync. |
| Actual parked vehicle helper | 40/40; five stable actual actors, invalid registry, mounted denial, support/wall, same-tick NPC/prospective pair/player/site geometry, apply and rollback. |
| P1 property integration | PASS; actual moved parked vehicles plus upstairs closed gate restore, exact cold Continue, legacy omission, bad IDs, prospective collision/sweep rollback, prior save latch, obstructed Save preserves verified primary and backup and succeeds after move clear. |
| Full actual Switch House route | Final 31/31; initial synthetic placement beside authored bike only, all later input/physics movement real. Ride/park, walk gate to kitchen and rooms, climb actual stairs, exit, drive/park car beside bike, walk clear of both parked vehicles (no teleport), Save, fresh Menu Continue; exact player/door/parked records and no phantom mounts. |
| Direct route diagnostic | Direct approach past parked car fails: actual car and avatar capsule overlap, independent engine query hit1, corner distance 0.214m < physical player radius 0.35m. Pure local preflight and cold Continue reject. Save guard fixes earlier write of this unrecoverable generation; legal route detours to clear sidewalk. No shape tolerance relaxed. |
| Original neighborhood unlock fixture | Old 15e255d PASS, lifecycle/mission-mask dcdc red when identical current target site required new placement; fixed canonical numeric replay and exact intact prop evidence. Strengthened serialized replay, missing-target obstruction and prior ledger retained PASS. |
| Full prior P0 Free Roam transaction | PASS final; entire four mission progression, actual same-event replay, property receipt prevents otherwise valid parked bike overlapping incident site, scene/disk unchanged on rejection and exact recovery. |
| Final independent six old suites | car_safe_04_checkpoint, player_checkpoint_atomicity, player_safe_restore, lifecycle, menu_ux, checkpoint_record_shapes: PASS against Main cb277b2. |
| Final ten P0/Free Roam suites | p0_lifecycle_pause_checkpoint, p0_stage_recovery, p0_free_roam_transaction, p0_menu_continue, neighborhood_unlocks, free_roam_event_restart, free_roam_dynamic_locations, free_roam_legacy_migration, free_roam_expiry, free_roam_live_events: PASS against Main cb277b2. |
| Prior exact property integration | House walking24, practice car24, gate31, parked40, world junction/pedestrian/traffic checkpoints PASS on combined candidate; helper sources unchanged. |
| Import and final source | Clean actual editor import; no accepted ERROR/SCRIPT ERROR. Main blob cb277b2, P1 property test 9b94798, full route test 8ac488a. |

## Remaining

Pinned engine integrated baseline, rendered desktop keyboard/mouse and Android touch/device/visual acceptance remain separate. This is not a release approval. Pilot-only v1 door registry must be explicitly migrated when adding a new real venue; no live grocer activation here. Rendered route should start at actual street, not synthetic initial setup; verify full parking clearance, lighting, visual camera/occlusion, physical device controls and cold app restart. Existing user saves and the prior QA APK were not changed.
