# CC-EDU-P06 — verified controlled-speed practice evidence

Base: `1a7fe86de3e18b3037e113ac71e06d2765bdbbac`. All six new or changed actual P06 runtime/fixture blobs were verified byte-for-byte against their published Git blobs before the combined host run.

The existing lane-direction skill now reads "Respect lane, speed and space". Exact directional receipt/reason pairs `riverfront_speed:controlled_eastbound` / `riverfront_controlled_speed_eastbound` and `riverfront_speed:controlled_westbound` / `riverfront_controlled_speed_westbound` map to that same category. Original kept-left receipt remains recognized; all three verified contexts can appear but count as only **one** of the existing 13 skill categories. A missing, mismatched or repeated receipt does not earn progress. Pedestrian crossing and driver yielding remain separate evidenced skills. The text refers to the fictional displayed training limit and clear space ahead, stopping when blocked and resuming only when clear; it does not invent a real-world legal speed limit or claim real driving mastery.

The displayed score effect is only the latest actually applied existing ledger delta. No new points, course behavior, checkpoint schema, runtime callers, Main, guide or finale UI changes.

## Verification

Official Godot4.8 stable Linux headless diagnostic:
- Passport model 134/134 checks; original lane and both speed receipts grouped once; exact directional context, wrong reason/replay rejected; latest effect only, no crossing/yield credit.
- Actual District Finale Controls 85/85; correct practice count, observed contexts, actionable training tip, latest Safety delta.
- Actual P07 District Results96/96 and mission guide110/110. Existing district3, guide3 and P0 lifecycle/pause/checkpoint suites have passed.
- Actual P06 course39/39, original driving28/28, right-of-way23/23 and vehicle guard24/24 all exit0. Total 539 explicit checks plus seven unchanged prior district/guide/lifecycle suites passed.
- Source preflight 445 sources / 1121 references / 125 classes, zero issues.

**Open post-EDU08 shutdown diagnostic:** the unchanged original driving and right-of-way fixtures both emit a two-ObjectDB-instance leak warning at exit on the combined speed baseline. The same two exact fixture scripts run on the pre-EDU08 ce29708e baseline returned 28/28 and 23/23 without the warning. New speed component lifetime requires independent investigation; this mapping changes no component lifecycle and does not waive the warning. Actual P06 focused fixture passed without the warning. Physical/device rendered tests, exact pinned Godot4.7.2 run, accessibility hardware and human player calibration remain separate. No CI, APK, signing, main merge or release. EDU-P08 integrated acceptance remains independently owned.
