# CC-EDU-P02 — On-foot pedestrian crossing practice

## Existing physical site (no new world geometry)

The actual riverfront zebra is an unsignalized 2.2m-wide authored striped crossing at x=-12,z=205, with matching existing north and south ramps and an 8m real collector road. No fake walk signal, bus or traffic override. The previously existing driver-only yielding/ambulance drill stays unchanged.

Actual default world diagnostic sampled supported floor and body clearance at ≤0.25m across both narrow tracks x=-12.72 and x=-11.28, existing practice pedestrian at (-12,0.06,200.2) retained. Both tracks clear. Actual avatar walked west track from north to south and back; final strict endpoints and grounding succeeded using real movement input and proportional stopping. The chosen west track uses waiting mark north z199.20 and south z211.15, both beyond carriageway edge. New small USE-only curb markers are runtime children, not world colliders or replacement crossing geometry.

## Learning loop and observable consequences

| Phase | Actual evidence / player choice |
| --- | --- |
| Start | On-foot, grounded, within 1.25m of either safe curb mark; actual desktop E or mobile USE. |
| Observe | Stop, use actual camera yaw to look both east and west, stationarity and short real held observation required. Use start marker again after both checks. Trying to walk into road early invalidates; incomplete/remote/mounted inputs gain no points. |
| Check gap | Read-only measured approach occupancy (real collector, active vehicle positions, parked-bike layer and route support/actor bounds). Physical obstruction/traffic refuses confirmation, resets observations; move nothing, change no signals or vehicle permissions. |
| Walk | Normal on-foot contiguous actual movement inside zebra. Near traffic is checked continuously by actual live world and authoritative traffic positions, physical nearby contacts reject. Sprint, prolonged air, sudden relocation, leaving zebra, major backtrack or new near vehicle invalidate. No forced avatar movement. Clear contextual feedback tells learner to reach a safe curb and retry. |
| Arrive | Traverse both actual road edges in order, sufficient observed movement, grounded far curb within marker radius. Use its real mark to finish. No receipt from merely approaching, waiting or touching far prop. |

Initial game gap uses conservative ±26m approach at the existing 6.5m/s collector, then ±8m close check during crossing; **game-specific training heuristic**, not a universal real-life safe distance or guarantee. No real-world instruction to enter an unsafe road. Ground clearance sampled and observed actor geometry supplements broadphase; actual physical collisions and other road users retain authority.

Each direction earns +5 existing Safety once, via exact existing ledger IDs `riverfront_pedestrian:crossed_northbound` and `riverfront_pedestrian:crossed_southbound`, exact typed reasons `riverfront_pedestrian_safe_crossing_northbound` / `riverfront_pedestrian_safe_crossing_southbound`. Existing score ceiling/metrics rules apply. Valid repetition provides practice feedback without duplicate score. Each attempt expires after 90 active seconds; actual pause freezes time. Local HUD shows actual stop/east/west checklist, progress instruction and verified direction count. No new Free Roam incident or artificial score on visit.

## Save and Continue

No new checkpoint schema or new arbitrary persisted mastery flag. Only existing verified direction receipts persist. The normal civic session restores its validated ledger; incomplete observation/crossing deliberately resets because stale traffic checks cannot authorize a new attempt. Existing safe-curb Save remains accepted, while an active/failed learner in the exercise carriageway gets a clear refusal preserving previous verified generation. The learner may move to a clear curb and retry Save. Other legacy and current games retain their checkpoint contract.

## Verified actual host acceptance

Godot **4.8** cloud (project-pinned 4.7.2 was not available). Exact merged source at Main blob `6a2c6eb`, course `81af13a` on latest independently verified Passport/audio/world/Free Roam graph.

- `tests/edu_m1_pedestrian_crossing_test.gd` **35 checks, 0 failures**. Actual Main/real two markers, supported authored zebra, genuine mounted bike near curb rejected; desktop start and early unsafe movement with no reward, real existing car in approach refuses gap, real camera looks, actual later physical car appears after valid arm and invalidates crossing, clear-curb retry. Both directions actually walked by input, safe checkpoint retained when crossing, two unique directional reasons, actual cold Menu Continue keeps only earned receipt and resets observations, valid replay no duplicate, injected sudden relocation rejected, actual touch Pause+Resume timer, accelerated actual attempt expiry and fresh retry. Test-only synthetic initial actor/car/bike placement, never fake receipt or forced traffic permission, no real user save.
- Original diagnostics both physical tracks clear; strict two-direction walking succeeded. First full lesson29/29; enhanced33/33; final Passport-merged35/35 includes receipt reason and invalid relocation proof.
- 11 prior exact merged regressions PASS: riverfront driving28, right_of_way23, Main E/USE scene7, mounted habits24, unchanged WORLD005 geometry2016, P0 pause, P0 menu Continue, V2 door migration35, Passport67 and finale44, original audio59. Clean editor import; no accepted engine script errors.

Actual Windows keyboard/mouse rendered course, physical Android touch/visual/accessibility, human learner enjoyment/understanding, pinned4.7.2 consolidated gate and actual device profile still OPEN. Host results establish gameplay behavior, not educational efficacy or ready-for-public-release certification. No new road, music, CI, APK/build/install, main/production changes.
