# Civic Chaos — pinned Windows rendered QA (a6a9, December 28, 2026)

**Source:** `a6a9c3e584e25ea9b909453bd92f81ea35348bbb` (tree `3bb494f05c0265259a387c30e830b7a6513389f1`), identical game/test source in review docs ref `2c03578b1e1997c7bffdd7b625fb3aeb9d1e3d0d`. No gameplay, fixture or tool source changes in this follow-up.

**Scope:** real Windows GL Compatibility backend, original automated fixtures with their real scene/control/physics assertions and isolated synthetic saves. Not a human visual inspection, physical keyboard/touch, audible-quality test, screen-reader certification, learner acceptance, performance certification or release approval. This supersedes the missing-renderer evidence gate specifically, not the previous immutable headless report.

## Exact preparation

- 613/613 tracked relevant blobs before and **after** the pinned import and all tests, no drift. 488 byte/hash-matched local files copied from an existing older checkout; 125 exact verified remote blobs materialized from the cloud's frozen source archive. Complete assets included. The existing checkout and its Git trust configuration were not changed; the old checkout reported dubious ownership, so its branch/status was not relied upon.
- Source manifest SHA256 `a016aed1b82c42ae31e88ab7dc31adef53859eb409005bf7bed81e675273f4c0`. Transfer archive SHA256 `e67f6ae469f836ca56614ecbb1975fe758896951c53b9ac3d768e31f3fe21f91`, 1,359,303 bytes, exactly manifest paths plus manifest. Isolated Windows test project/profile separate from existing project and saves. Godot's own profile probe confirmed `user://` under the separate test profile.
- Engine: **4.7.2.stable.official.ed1daf0bf**; actual non-headless renderer reported **OpenGL API 3.3.0 — Build 31.0.101.2140 — Compatibility — Intel(R) UHD Graphics 630**. Pinned clean editor import exit 0, no error lines; log SHA256 `0415708cbc4b458362ab8283601edd95c696745a3e5b5239bea75b73ac9ebc5a`.
- Prior cloud 4.8 genuine non-headless startup also attempted on the same exact source: no Xvfb/compositor or DISPLAY, local no-TCP Xorg dummy listener failed, AF_UNIX operation not permitted. Engine failed before any fixture assertion (X11 unavailable, Wayland connection failed, no DisplayServer, exit 1). Raw exit log SHA256 `f3a8423f98dae7c56eaf610de75dbf902ddb1bf0283773013fe2727c1514ad07`; Xorg log `482a32ce1c599493b587c66d230787fbc71a04d695bd51be4cf559cec7561814`. No headless waiver; Windows was reconnected and actual renderer used after resource-safe scheduling.

## Original fixture results

All listed Windows runs use the actual pinned engine. The rendered cases invoke the original script with no `--headless`; deterministic route/UI cases use `--fixed-fps 60` for simulation steps, not a measured frame rate.

| Original fixture / attempt | Outcome | Raw Windows log SHA256 |
|---|---|---|
| `car_art_05f_motion_mirrors_test.gd` rendered | **PASS exit0** `CIVIC_CHAOS_CAR_ART_05F_MOTION_MIRRORS_PASS`; exact original blob `cf2dc6d517af3dfbef1ff6a90a5669a182ff7ecd` | `4aea8b08bbca26864b8182bcad120098a825ed0ed2381aaa2a582972b1f60d78` |
| `p1_switch_house_route_continue_test.gd` rendered | **31/31 PASS exit0** canonical marker; actual authored house route and parked car/bike, gate true, valid local checkpoint, fresh Menu→Main restore and physical actors/pose. | `3c90c810f5bdade0e1f3cd7392b27b7a42b64392d23deca301a1b968f09a47e6` |
| `edu_m1_pedestrian_crossing_test.gd` rendered initial original | **FAIL exit1** `relocation-negative arm failed` at line196, after earlier real Main→Menu→Main, both crossing directions and replay. No canonical PASS; do not disregard. | `f0903e23ff7ac10224794512c48e6d2a384cb0977b199e4d29831580fde3d370` |
| Same original M1, pinned headless | **35/35 PASS exit0** canonical marker. | `84a8ae7120daf9a4750f3928e40f11cc1f306ba9d203996178f71c89745e0425` |
| Same original M1, rendered repeat | **35/35 PASS exit0** canonical marker; exact original blob `3f7011462e57d674c918f630ce9ba8b021b47a10` unchanged. | `65ffbd86dc93310c89dac33be2a8d79c92b7777eef45c3c0f0e01a5f2da2107e` |
| `edu_p07_finale_accessibility_test.gd` rendered | **96/96 PASS exit0** canonical marker, original compact/desktop Control navigation, synthetic pointer and keyboard. | `ffb50b3e91d97c4f4eb9b7a06c427826b7273726a46c33fefd6bbf3b60c1be5c` |
| `edu_p07_mission_guide_accessibility_test.gd` rendered | **110/110 PASS exit0** canonical marker, original compact mission guide Controls, synthetic pointer/keyboard. | `7052d880bbdc069a6591cc7c92923078f61c2834cdaeedd762463e01e57ecf2d` |

**Disposition of old headless renderer failure:** the original fixture, unchanged, performs its MultiMesh transform readback and checks enough wheel spokes move; it also checks wheel/rear tire steering and accepted motion, roof lips, mirror geometry/material and unchanged collider. Exact real GL execution PASS resolves the old headless-only wheel assertion; no code/predicate/tolerance change. Human observation of wheel appearance and camera still requires a real manual play session.

**Intermittent M1 note:** Headless pinned original passes and previous full cloud 4.8 original passed. Two separate diagnostic-only rendered reruns with added failure-reason logging (no predicates weakened, no product edits) also passed 35/35; both logs exactly equal the successful original rendered repeat (same SHA256 above). The initial failure's specific cause was not reproduced. The fixture's helper observes a clear gap, then waits several physics frames while facing/using the marker; runtime intentionally invalidates a newly occupied approach. This is only a possible timing explanation, not established cause. Do not weaken the traffic check or add an unconditional retry to force PASS. Keep intermittent rendered M1 regression/stress open until a repeatable failure reason is captured; first result remains visible.

## Reproduction and next acceptance

After verifying exact source and an isolated save profile, run from standalone Godot 4.7.2, e.g.:

```powershell
& $godot --headless --editor --path $isolatedProject --import
& $godot --path $isolatedProject --rendering-method gl_compatibility --script res://tests/car_art_05f_motion_mirrors_test.gd
& $godot --path $isolatedProject --rendering-method gl_compatibility --fixed-fps 60 --script res://tests/p1_switch_house_route_continue_test.gd
& $godot --path $isolatedProject --rendering-method gl_compatibility --fixed-fps 60 --script res://tests/edu_m1_pedestrian_crossing_test.gd
```

Confirm the engine and GL device/driver lines, exact canonical marker and exit0; preserve both failure and repeat logs. Do not use a different fixture's marker. The original strict full runner hardcodes headless; retain separate exact [285/286 cloud report](CIVIC_CHAOS_EDU_A6A9_HOST_DIAGNOSTIC.md), rather than recombining these into a fictional 286/286 pinned all-green. Full official pinned suite, remaining rendered activities, manual Switch House real controls/visuals, physical Windows/Android input/wheel/camera/audio/assistive usage, owner rehearsal of real-save backup/migration and 30-minute quiet/crowded performance profiles remain open. Independent voluntary learner pilot records actual choice/understanding/retry, not effectiveness claims. EDU07/09 concurrency remains unsupported; no new world content introduced. No APK, CI, signing, main merge, deploy or release approval. **NO-GO for public release**.
