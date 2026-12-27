# CC-EDU-P05/P07 — fair queue practice / compact mission guidance

Queue baseline `78e60a7d54353022a80a22a50c09a4727287dca7`; all six changed M4 runtime/fixture blobs matched the published source. Exact fair-queue receipt `station_mall_queue:rejoined_tail_after_interruption` with reason `station_mall_fair_queue_rejoined_visible_tail` maps to the **existing Wait your turn category**. Original wait receipt remains recognized; same 13 skill categories, no added awards or service simulation. The new context records returning to the visible tail and earlier shoppers served (the actual completed course contract). Last real in-game Trust/Cooperation delta is displayed, not a combined nominal reward. The practice tip describes tail rejoin and waiting. No change to course, save, scores, or Main from this mapping.

## Actual guide issue and fix

In actual Godot SubViewports, the previous 240×240 guide expanded to **303 px** wide (intended224), Restart x163..303 escaped the viewport. At 240/320 the objective wrapped to 4 lines but could display only two; at 360/640 it wrapped to three but also displayed only two. Scrolling could never recover the discarded trailing instruction. The old guide also did not follow keyboard focus.

The existing guide now adapts recovery actions to vertical stacking below 320px guide width, keeps buttons >=48px, and follows focus in the existing vertical-only scroll. Actual 240×240 guide bounds now x8..232 width224; the probe's five-line objective has all five accessible. Full mission/waypoint/objective copy remains scrollable, short strips prioritize NEXT, and routine per-frame guide updates do not reset reading position or steal focus. Existing health/recovery authorization, retry/reload signals and confirmed Restart behavior remain unchanged. No duplicate radio copy was enabled.

## Host verification

Official Godot4.8 stable Linux headless diagnostic:
- Passport model 120/120 and actual finale Controls 76/76.
- District Results viewport/pointer/keyboard 96/96.
- New mission guide actual SubViewport/pointer/keyboard 110/110 across 240×240, 320×240, 360×640, 640×360 and 1280×720. Full line count, scroll to end, bounded guide, focus-following actual Tab, actual Retry/Reload pointer actions, explicit Restart confirmation, no focus steal or stale permission, preserve reading position and hidden duplicate chatter.
- Prior district three suites, original mission guide, game QA guide, mission guidance flow, P0 stage recovery and P0 lifecycle/pause/checkpoint pass unchanged.
- Original M4 actual fair-queue course 51/51, P04 actual sorting 51/51, old habits30/30, scene7/7, vehicle guard24/24 all PASS in the final pre-feedback combined run.
- Source preflight 442 sources / 1100 resource references / 124 classes, zero issues on queue+guide candidate. Separately rebase onto independently verified parking/shelter feedback commit ce29708e093171c8c6d2462ec853c1a948be7a79; seven runtime/test blobs exact. Post-rebase source preflight 443/1112/124 clean; combined requested targeted rerun **13/13 suites PASS** on exact feedback baseline + this change: model120, finale76, District Results96, guide110, actual parking23, shelter41, queue51 and sorting51 = 568 explicit checks; five unchanged guide/guidance/P0 stage and pause suites passed. No errors/timeouts observed in those runs.

Rendered/device text scaling, screen reader and physical touch are separate acceptance gates. No new score/reward/save mechanism, real civic intervention, CI, APK, main merge or deployment.
