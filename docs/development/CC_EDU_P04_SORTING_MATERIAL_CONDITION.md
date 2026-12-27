# CC-EDU-P04 — Local material-condition sorting extension
Baseline review/enterable-city e258004bcf7b5d483d7741eca8cda438ff572f09. Source preserves the existing riverfront can receipt and original authored world, queue and driving.

## What the learner actually plays
- First complete original can exercise: actual pickup, existing Cans & Bottles bin, original +6 Trust/+8 Cooperation. A green nonblocking practice point near Riverfront Park then unlocks.
- Use E/USE on either new temporary sample to inspect actual condition: empty clean drinks bottle; folded wrapper with visibly brown food residue. Use again to pick up, one item at a time. The same visible mesh node is reparented to the avatar and carried during real movement. The existing two local bins remain in place. Carry guidance points to the bin-area midpoint without selecting the correct decision.
- For this fictional park's local classification, clean empty drinks bottle goes to Cans & Bottles, food-soiled wrapper to General Waste. Wrong choice preserves the exact item and gives corrective explanation; no disposal, contamination, accusation or partial score. Two correct actual decisions create one separate exercise receipt +4 Trust/+4 Cooperation. Replay cannot farm reward; original can label and score unchanged. This extends original sorting, not a new Free Roam archetype, not a claim about universal municipal regulations or actual recycling processing. Full-bin capacity is not simulated since the original bins have no capacity contract.

## Geometry and safety
- Existing authored anchor (-22,.12,173). Actual existing bins (-20.2,.12,173.2), (-18.5,.12,173.2). Temporary markers/sample props near (-22,.12,171.1), (-24,.12,174.7), (-22,.12,174.7); no permanent geometry, no new bin. Use-only layer16, no solid walking obstruction. Actual floor support (GardenNorthWalk, ParkActivityFloor, DestinationWalk_1_4, OpenLawn), all four sample-to-bin approaches sampled <=.25m across actual world geometry; real clearance mask preserves world/actors and avoids obstruction.
- Real dynamic blocked route cancels, no reward. One item, on-foot park radius, real bike mounting cancels carry, pause freezes 90s expiry; cancel/retry retires only sample/carry props.

## Persistence
Existing ledger receipt `riverfront_sorting:separated_clean_bottle_food_wrapper`, exact reason `riverfront_sorting_verified_material_condition`. Original `riverfront_habits:recycled_can` unchanged.
Existing save schema untouched. Real incomplete carry state intentionally reset on successful Continue, only earned receipts persist. Failed warm load preserves exact mesh/inspection/elapsed/player/ledger when old state and safe placement confirmed, otherwise fail-closed reset. Tested checksum-valid early malformed position and separately actual late occupied saved-player position after staged rollback. Actual cold Menu Continue and separately synthetic flat V1 original-can-only historical checkpoint preserve original receipt and unlock fresh practice with no invented new award.

## Evidence
Godot4.8 actual host, clean import, named synthetic isolated saves. **51/51 checks, failures=0**: `CIVIC_CHAOS_EDU_M3_SORTING_PRACTICE_PASS`.
Real original can pickup and wrong/correct bin, mixed visible condition inspection, exact original same-object carry, continuous normal grounded keyboard movement between actual props/bins, desktop E/mobile USE, both wrong choices, correct pair, no partial/duplicate score, actual bin identity, exact warm rollback and cold earned-only Continue, V1 legacy, replay, actual mounted interruption/dismount, pause/expiry/actual clearance obstruction/cancel/retry.
Prior16/16 suites: World005 original geometry2016, habits30/scene7/vehicle24, driving28/right-of-way23, EDU M1 35, EDU M2 46, e258004 Passport99+finale63, P0 transaction/lifecycle/menu, property door migration35, R13 shelter37, audio59. No accepted ERROR/SCRIPT ERROR.
Host-only: original and cold starts use safe explicit fixture placement; movement between sample and both bin choices is continuous actual player input. Not physical rendered/device, pinned Godot4.7.2, public release or educational efficacy evidence. No CI/APK/main/deploy.
