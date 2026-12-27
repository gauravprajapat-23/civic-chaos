# CC-R13/R14 — Shelter access inspection

## Scope and physical ground truth

The existing city already provides the old shelter visual `Neighborhood/OldBusStopIdentity` at (-92,0,11). It is a visual street identity, **not** an operational bus route, bus vehicle, boarding queue or maintenance simulation. This bounded first R14 activity extends the existing Free Roam director and civic ledger without adding roads, buildings or a simulated bus/response service.

A full actual Godot4.8 city diagnostic measured six possible exterior corridors at ≤0.25m intervals against supported ground, body collisions, visible geometry and mapped road polylines with clearance buffer; all six clear. Four distinct routes retained:

| Stable ID | Source (world x,y,z) | End | Length |
| --- | --- | --- | --- |
| shelter_west_front | (-96,0.12,8) | (-91.5,0.12,8) | 4.5m |
| shelter_east_side | (-87.5,0.12,13) | (-87.5,0.12,8) | 5m |
| shelter_west_side | (-96.5,0.12,13) | (-96.5,0.12,8) | 5m |
| shelter_east_rear | (-87.5,0.12,14) | (-92,0.12,14) | 4.5m |

The shipped site selector deterministically samples these exact known IDs when the actual shelter anchor is present. Existing three generic archetypes retain their original eight generic and legacy sites. A new event requires three verified completions; no invented tour/visit credit. If the prior shelter route is the only currently available one, placement defers, not silently repeats.

## Actual activity contract

1. **Inspect** the source marker physically within 1.35m, grounded and on foot; both real car and bike mounted states excluded. Remote/incorrect actor/other action cannot advance.
2. **Record inspection point** using exact typed card action `record_access_check`. Source remains visible RECORDed but USE layer retired. No item pickup, no repair, no reward.
3. **Walk to the separated end**, then `verify_access_route` via its actual marker (tight 1.35m so the two points cannot overlap). Requery all supported route samples at ≤0.25m; verify normal/floor height, 1.35m-wide low-to-upper collision probe, own markers/player excluded, actual authoritative actor bounds/parked layer32 included to supplement broadphase. An obstruction refuses the reward with explicit wait/clear and retry feedback; no fake clearance. Deadline or incomplete inspection expires with no score.

Existing typed card/guide/map/dispatch point target retained. This is a player walking inspection, not a claim of repaired shelter, automatic accessibility certification or vehicle dispatch. One active event, exact director cost/lifetime/cooldown and unique civic receipt `free_roam:<incident_id>:resolved`; specific causal ledger reason `verified_shelter_access`. Existing credits remain unchanged.

## Checkpoint and replay

Free Roam schema V3 records unique active kind/site/stage and last shelter ID; V1/V2 historic original events migrate to in-memory V3 when loaded, retain old scores/IDs and no new credit. Old schema cannot masquerade as new event, foreign/unknown/future route rejected. Real V3 pending Save/Continue restores exact recorded input marker and separate end; identical current event reuses intact exact physical nodes. Persisted prior shelter site is restored even across intervening generic events, avoiding immediate repetition. Unrelated middle-corridor temporary obstacle does not cause hidden loss of pending progress; verification still requires actual now-clear route. Save uses existing actual Main/property transaction; no changes to owner's save files.

## Verification (actual headless cloud Godot4.8; pinned 4.7.2 unavailable)

- Actual full-world scan 6/6 clear; four retained routes independently sampled against road, support, body and visible geometry again in full fixture. 16 selector seeds reach all four. No claim all four routes physically walked by a device player.
- Full `tests/r13_shelter_access_test.gd` final **37 checks, 0 failures** against actual latest audio scene: original tutorial/wrong-way/parking/cleanup interactions produce prerequisite campaign snapshot; actual Main restores V2 original event; three physical existing completions unlock; real scheduler stages shelter east_side. Real supported test-only bike mount at physical marker rejected (no card/progress); legitimate on-foot touch USE/typed record; mid-stage V3 Save and cold Menu Continue; actual walking movement to distinct end, low solid obstacle refuses; clear retry releases actual budget and grants one receipt; resolved V3 Save/reload no duplicate; next actual scheduler after intervening generic expiries selects different west_front route and timed expiry earns no score. Initial synthetic placements are test setup, not a claim of rendered user playthrough.
- Exact initial full fixture stopped solving a later unrelated generic task (not a product shelter result); changed scheduler fixture to let unrelated events naturally expire, no extra award injection. Full 33/33 then confirmed core; extended 36/37 revealed new last-site value captured but omitted in commit assignment; fixed and final 37/37 proves warm/cold and no-repeat.
- Prior exact gameplay candidate 13/13: typed card, V1 migration, event restart/expiry/live/dynamic/director/reactions, neighborhood, calls service UI, full P0 Free Roam transaction, door migration, pause. Latest merged audio + last-site candidate 8/8. Final exact last-site restore assignment rerun five PASS: V1 migration, dynamic locations, neighborhood, full P0 transaction, actual audio feedback. No accepted ERROR/SCRIPT ERROR logs. Clean actual editor import on merged scene.

No music or commercial recording added. No APK/CI/native installation, deployment or main merge. Pinned clean-source Godot4.7.2 and owner rendered desktop/Android input, real visual/accessibility/profile remain OPEN. Only one new distinct activity shipped to the review branch; other proposed contracts remain planned, no count inflation.
