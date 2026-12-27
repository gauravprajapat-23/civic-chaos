# CC-EDU-P03 — verified evidence comparison in the practice record

Baseline: `602fbe65179c7502dcbb246b89203391a5a37e2a` — actual Market Evidence practice course. The six changed runtime/test blobs for M2 were individually verified against that commit before the isolated combined run.

Both verified near/far evidence-comparison receipt/reason pairs now map to the **existing Keep footpaths clear category**, rather than adding a new skill count on top of the blocked-footpath story. Practicing either context earns that skill once; completing the other context or repeating the story cannot inflate unique progress. Both actual variant contexts appear in the existing district-results debrief. The practice tip distinguishes reporting real walking-route obstruction from leaving safely stored items alone. Separate shelter route verification, vehicle parking and driver-yield categories remain independent.

The displayed last in-game effect comes only from the actual audited ledger delta (not cumulative nominal Trust). No new reward, route logic, Main/card edits, persistent progression fields or save writes. Near/far mismatch, orphaned or repeated receipts are not new evidence. This is in-game practice, not proof of real-world skill.

## Verification

Official Godot4.8 Linux headless diagnostic on the isolated combined candidate:
- Passport model 99/99 (story + both variants same category, two exact contexts, direction mismatch, replay, no shelter overlap, actual last effect).
- Actual District Finale Controls 63/63 (recorded near/far contexts and updated tip, no extra category count, latest Trust effect, unearned shelter).
- Existing district unlock, finale UI and finale checkpoint: 3/3 PASS unchanged.
- Original pedestrian course M1: 35/35 PASS.
- Original evidence course M2: **46/46 PASS** final combined run, including both real comparisons, actual benign/hazard decisions, unsafe abort, no partial reward/replay, and cold Continue.
- Static source preflight: 436 sources / 1077 references / 122 classes; zero issues.

Pinned4.7.2 and rendered PC/Android verification and player calibration remain separate unrun acceptance gates. No CI, APK, release or main merge.
