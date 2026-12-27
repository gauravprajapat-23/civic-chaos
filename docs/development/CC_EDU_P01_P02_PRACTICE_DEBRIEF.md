# CC-EDU-P01/P02 — pedestrian practice and observed effects

Base: `24222b198de8b4009a9ad679fd43f3d36f5a898d` (actual pedestrian course). All five relevant course/Main/test blobs matched the published exact source before these read-only changes.

The existing district-results passport now has **13 grouped practice categories**. Walking across the marked zebra safely is distinct from a driver yielding at the crossing. The northbound and southbound receipt/reason contracts are mapped to a single walking category. Both directions remain actual recorded contexts; neither can grant an extra category or new score.

Each practiced card shows known contexts and the **last recorded in-game score effect** using the existing ledger's actual `applied` deltas. This is not the nominal award, cumulative farming score, real-world safety estimate or new reward. A successful action at a score ceiling honestly reports no change; malformed/missing effect evidence is shown as unavailable. Existing generic Free Roam receipts do not identify historic sites, so no route variation or mastery is inferred. No changes to actual course, physics, input, Main, existing score awards, save schema, persistence, or external services.

## Isolated Godot 4.8 Linux headless evidence

- Passport model: **86/86** checks, including exact directional IDs/reasons from the actual course, wrong-direction rejection, one category across both directions, no driver-yield credit, replay/restore, no cumulative effect, ceiling clamp and malformed effect.
- Actual district finale Controls: **55/55** checks, visible direction context, observed effect, no score duplication, unavailable versus no change, previous report compatibility and unchanged actions.
- Existing district campaign unlock, finale UI and finale checkpoint tests retained unchanged.
- The original EDU-M1 course is separate actual world-route coverage. Its exact original fixture passed **35/35** in the final combined run, including physical traversal, unsafe route refusal, replay, and cold Continue with previously earned direction evidence.
- Existing three district suites all PASS in the final combined run.
- Static source preflight: 434 source files, 1058 resource references, 121 classes, zero issues.

Pinned 4.7.2, rendered desktop/Android and player calibration remain unverified. No CI, APK, signing, main merge or deployment.
