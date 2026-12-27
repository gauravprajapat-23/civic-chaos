# CC-EDU-P04/P07 — material-condition practice and usable District Results

Base runtime: `060b73c8b39e38b3e06cdc8a7df5151c0e57189e`. The six changed P04 runtime/fixture blobs match that published revision. Existing clean-can and new material-condition comparison both map to the **existing recycling/sorting skill** (13 categories total). The actual new paired receipt is `riverfront_sorting:separated_clean_bottle_food_wrapper` / `riverfront_sorting_verified_material_condition`; no extra category, award, or simulated practice. Original can context stays recognized. Practice text explains selecting the game's marked bin by material and condition. Verified contexts and latest actual Trust/Cooperation effect are shown; no cumulative score or mastery claim.

## Actual compact-view defect and fix

The old District Results page had fixed 320px width buttons inside the long scrolling evidence, default horizontal scrolling, no follow-focus, and a fixed review control at y344. Reproduced using actual Godot SubViewport geometry:
- 320×240: review y344 was outside viewport; focus on Continue y913, scroll height192; horizontal scrollbar shown.
- 360×640: focus on Continue y913 outside the 592px scroll.
- 640×360: review y344+48 clipped; focus on Continue y727 outside the scroll.
- 1280×720: focus on Continue y763 outside the score panel.

New fixed action footer keeps Continue/Replay reachable while reading, 48+ pixel buttons, vertical-only evidence scroll, visible direct practice jump, safe initial reading focus rather than a navigation action, explicit focus cycle, and compact review bounds. It keeps the originals' Continue/confirmed Replay actions; fresh review resets scroll and focus. In the 320×240 probe the review was y84, Continue y116, and evidence viewport 92px, no horizontal bar. Larger viewport actions also fit. Real pointer events and keyboard Tab/Enter were exercised inside actual SubViewports; this is host Control interaction, not Android screen-reader/touch hardware or physical rendered UI acceptance. No Main or course edits.

## Verification

Official Godot4.8 stable Linux headless diagnostics, final isolated combined candidate:
- Passport model 110/110.
- Existing actual District Finale Controls 70/70.
- New P07 actual SubViewport layout/pointer/keyboard interaction 96/96 across 320×240, 360×640, 640×360 and 1280×720; confirms reachable buttons, safe initial confirm, Tab focus, practice jump, fixed Continue, Replay confirmation, reopening and hidden legacy action.
- Original district campaign unlock, finale UI and finale checkpoint: 3/3 pass.
- Original P04 actual sorting course 51/51; legacy habits 30/30, scene 7/7, vehicle guard 24/24; original P0 lifecycle/pause/checkpoint PASS. All on final combined source.
- Static source preflight: 439 files / 1089 references / 123 classes; zero issues.

Pinned Godot4.7.2, physical Android/Windows rendered checks, screen-reader/text scaling, on-device HUD overlap, and player calibration are not claimed. No CI, APK, release, save/score writes from the passport or main merge.
