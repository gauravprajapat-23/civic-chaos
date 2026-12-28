# Civic Chaos — exact fully optimized cloud host diagnostic (017c4a6)

**Tested review/source ref:** `017c4a65235263073bb12f39b291864728e9ba8a`, tree `9b9bed76e24324e0842a571c224a82d7a574cab9`. This report freezes that exact source after the character visibility and CC-OPT-01/02/03/04 source commits. No source edits following the run. Prior immutable [a6a9 host](CIVIC_CHAOS_EDU_A6A9_HOST_DIAGNOSTIC.md) and [earlier pinned Windows rendered](CIVIC_CHAOS_A6A9_PINNED_RENDERED_ACCEPTANCE.md) remain separate evidence.

**Result: 290/290 executed; 289 strict PASS, 1 FAIL, 0 timeout; all four deterministic replay pairs PASS; deliberate negative PASS.** Sole failure is the byte-identical previously diagnosed original headless wheel-renderer assertion (not waived). Full diagnostic exit1 as intended; do not label 290/290 green or replace the official pinned gate.

## Reproducible exact fixture and execution

- **617/617 relevant tracked Git blobs** exact-match current remote manifest pre-import, original source/scenes/assets/tests and official runner/preflight. Manifest SHA256 `fbecb34e7cdc43a5809c2f62c518009f1f12a123e6f724fe38e5ddefb0702b0f`, 55,608 bytes. No missing original assets. Test UID/cache and generated build files are not source substitutes. Preflight before import **450 source files /1133 static references /125 global classes /0 issues**. Canonical fixture inventory 290, no missing, no duplicates.
- Actual clean Godot editor import PASS, `5a9fce2760a3bbb6b3e93c66bc8af2c86f0e2c8a2a65f343b99f91edd6dc0baa` import raw SHA256. Engine **4.8.stable.official.6b1d9928d** (Linux headless; project pins 4.7.2). No PC, GPU/real rendered pixels, APK or physical device used.
- Same independent diagnostic harness as a6a9, SHA256 `7d6856e6f7a3a304be1ccc21deed5e5cae44195dd4a7309477ae2ec8b2445435`. The harness verifies actual Git blob bytes before import, uses unchanged repository strict runner and canonical inventory, isolated user profiles per fixture, one worker, timeout180s each and normal engine timing (no fixed-fps override). All 290 executed in one sequential process and persisted as completed. No repeat or omission for failed fixture; explicit independent deterministic replay for the four registered fixtures; intentional negative path confirms runner failure detection.
- Raw full report SHA256 `24286dee04df437ed22abc15bb8ff594b46184588600395f808d6d581e3fc6a6`, 102,642 bytes. Sum of individual first-execution elapsed times 2003.343 seconds (excludes replay, import and overhead; **not** game FPS or performance profile).
- Nine tracked `.glb.import` descriptors only drifted as the 4.8 importer regenerated them in the disposable fixture; no product script, scene, asset GLB binary or test source differences. No generated descriptor/sample data committed.

## Original known renderer failure unchanged, not exempted

- `car_art_05f_motion_mirrors_test.gd` exit1: `batched spokes failed to rotate: changed=0/20 max_shift=0.0000 current_lod=0`. Raw log SHA256 `3728db8b27061b504724f120a3a3fde46aed9a42a7e5eeae7821f637b8e81329`, **byte-for-byte equal** to the original a6a9 headless failure. No other failing fixture or engine-error-detected accepted result.
- Same original fixture previously passed on actual pinned Godot4.7.2 Windows GL Compatibility, Intel UHD Graphics630 OpenGL3.3 driver31.0.101.2140, no --headless, earlier a6a9 source. That resolves that older original renderer assertion under actual GL, not a current-source physical render certificate. Current latest real native renderer/character capture and actual wheel/camera appearance still require direct pinned nonheadless testing. Don't alter wheel assertion or combine prior GL with today's headless count to fabricate full green.
- Deliberate negative exact actual log SHA256 `599485d1ead390787c98f35c58fd1cfe6ad5c355ac1e7b33e2399d5b249d01d8`, expected `CIVIC_CHAOS_INTENTIONAL_FAILURE`, strict harness negative PASS (separate from 290).

## New current functionality and optimizations verified as part of full run

| Fixture | Actual checks | Exact evidence on normal engine timing |
|---|---:|---|
| Character visibility | 89/89 | Five existing venue attendants, all eight real walkers, actual original and fair queue residents/retirement and both crowd budgets; host camera/opaque geometry/footprint, **not** pixels. Raw log `6f1f6fb26dd9c6c0ef2f3a2bf540feca1e4f52579f7fdf9cecca47b15db0aad2` |
| Resource parity | 39/39 | 16 complete actual rigs, 384 box parts, 17 distinct geometry resources, same exact fingerprint `4dd9991ecd69a63f9e665844ad1e994a0436541b39a104af8387b33b95e62a11`; 18 essential shells visible, resource release after all residents retire. Raw `cdabbbef7c3f8e85bf0950e766fabea970e3df88f825091f99536f5a8e008b14` |
| Pedestrian sweep reuse | 1063/1063 | 384 actual reference comparisons, 96 blocked/288 clear, same eight walkers, exact per-call current shape/RID/mask/margin, all original queries; raw `22be2f0426a69843633f2fe196d4a5952a1d1d29788289efe18c0c85991ac0b1` |
| Traffic pressure snapshot | 860/860 | Same 840 authored city/legacy state trace ticks, city424 pressure scans and same legacy445, city actual prepare/abort and dense legacy expected physical staging rejection with no mutation; raw `30c9024c1753381325c7acfdd8bff398cb8f1345a8f259f1285b2cc953be18dd` |

These four added fixtures contribute 2051 explicit checks; all original 286 from prior a6a9 rerun, same sole original headless failure. Earlier scoped baseline evidence in [CC_OPTIMIZATION_AUDIT](../development/CC_OPTIMIZATION_AUDIT.md) confirms exact 384→17 resident geometry resources, 18→0 redundant essential LOD distance checks, 384→1 physical query containers across 384 valid calls, and actual city pressure scans1201→424. This independent normal-timing full run matches actual census and seeded trace hashes, not a claim of overall memory/FPS/device improvement.

Original educational five lessons M1–M5, Passport, real shelter/parking, P07 accessibility, SFX/audio shutdown, legacy/current saves, P0 transactions, Switch House actual scene Save/Continue, city route and collision, bike/car/parked vehicle, traffic restoration and road map/geometry all pass. Four official replay pairs: determinism, wrong_way_mission, traffic_budget, npc_decision_stability each exact nonempty replay-state match, 4/4.

## Remaining acceptance and stop boundary

Source-level host functionality and bounded CC-OPT-01–04 practical optimization verification current 289/290 with known headless renderer failure only. No new objective defect to change. Pinned full Godot4.7.2, current direct rendered original CAR-ART-05F, four current actual character screenshot captures, physical Windows/Android input/visual/assistive/audio, real learner/owner backup rehearsal, 30-minute quiet/crowded CPU/GPU/memory/frame pacing and CC-OPT-05/06 remain OPEN. Prior initial M1 rendered intermittent failure remains separately documented; current M1 host PASS is not a physical repeat stress resolution. New concurrency lesson designs/extra physical sites remain gated, no speculative changes. No APK, CI, main merge, signing, deployment, publishing or release approval. **NO-GO** for public release.

## Full per-fixture ledger (actual completion order)

Elapsed is individual first process wall seconds in this diagnostic, not measured rendered performance. Replay column applies only to registered deterministic fixtures.

| # | Fixture | Result | Elapsed(s) | Replay |
|---:|---|---|---:|---|
| 1 | `smoke_test.gd` | PASS | 8.268 | — |
| 2 | `determinism_test.gd` | PASS | 0.491 | PASS |
| 3 | `player_controller_test.gd` | PASS | 1.038 | — |
| 4 | `lifecycle_test.gd` | PASS | 1.956 | — |
| 5 | `lane_graph_test.gd` | PASS | 0.611 | — |
| 6 | `lane_routing_test.gd` | PASS | 0.953 | — |
| 7 | `junction_test.gd` | PASS | 1.364 | — |
| 8 | `vehicle_agent_test.gd` | PASS | 0.683 | — |
| 9 | `car_following_test.gd` | PASS | 1.857 | — |
| 10 | `signal_phases_test.gd` | PASS | 0.927 | — |
| 11 | `intersection_reservations_test.gd` | PASS | 1.797 | — |
| 12 | `traffic_spawner_test.gd` | PASS | 32.358 | — |
| 13 | `npc_personality_test.gd` | PASS | 0.665 | — |
| 14 | `vehicle_behavior_test.gd` | PASS | 1.011 | — |
| 15 | `pedestrian_navigation_test.gd` | PASS | 0.806 | — |
| 16 | `social_influence_test.gd` | PASS | 0.478 | — |
| 17 | `ai_lod_scheduler_test.gd` | PASS | 0.554 | — |
| 18 | `incident_lifecycle_test.gd` | PASS | 0.604 | — |
| 19 | `wrong_way_scenario_test.gd` | PASS | 0.870 | — |
| 20 | `parking_capacity_test.gd` | PASS | 0.539 | — |
| 21 | `deadlock_detector_test.gd` | PASS | 0.735 | — |
| 22 | `deadlock_recovery_test.gd` | PASS | 1.105 | — |
| 23 | `mission_framework_test.gd` | PASS | 0.474 | — |
| 24 | `city_metrics_test.gd` | PASS | 0.854 | — |
| 25 | `player_civic_interactions_test.gd` | PASS | 0.840 | — |
| 26 | `wrong_way_mission_test.gd` | PASS | 0.911 | PASS |
| 27 | `event_director_test.gd` | PASS | 0.496 | — |
| 28 | `neighborhood_test.gd` | PASS | 1.995 | — |
| 29 | `civic_hud_test.gd` | PASS | 0.833 | — |
| 30 | `agent_feedback_test.gd` | PASS | 1.127 | — |
| 31 | `debug_telemetry_test.gd` | PASS | 0.475 | — |
| 32 | `touch_controls_test.gd` | PASS | 0.582 | — |
| 33 | `graphics_lod_test.gd` | PASS | 0.584 | — |
| 34 | `traffic_budget_test.gd` | PASS | 0.495 | PASS |
| 35 | `traffic_stop_line_test.gd` | PASS | 1.497 | — |
| 36 | `traffic_braking_test.gd` | PASS | 0.941 | — |
| 37 | `world_collision_test.gd` | PASS | 1.107 | — |
| 38 | `pedestrian_collision_test.gd` | PASS | 8.762 | — |
| 39 | `vehicle_obstacle_test.gd` | PASS | 4.835 | — |
| 40 | `city_traffic_test.gd` | PASS | 1.487 | — |
| 41 | `surface_player_test.gd` | PASS | 8.176 | — |
| 42 | `player_pedestrian_contact_test.gd` | PASS | 5.682 | — |
| 43 | `player_vehicle_contact_test.gd` | PASS | 7.849 | — |
| 44 | `player_safe_restore_test.gd` | PASS | 2.530 | — |
| 45 | `pedestrian_crowd_avoidance_test.gd` | PASS | 16.651 | — |
| 46 | `pedestrian_spawn_separation_test.gd` | PASS | 10.682 | — |
| 47 | `building_distance_lod_test.gd` | PASS | 2.391 | — |
| 48 | `city_signal_stop_line_test.gd` | PASS | 1.721 | — |
| 49 | `vehicle_world_obstacle_test.gd` | PASS | 3.816 | — |
| 50 | `vehicle_spawn_occupancy_test.gd` | PASS | 1.902 | — |
| 51 | `gameplay_session_test.gd` | PASS | 6.453 | — |
| 52 | `two_way_lane_separation_test.gd` | PASS | 1.261 | — |
| 53 | `pedestrian_crossing_recovery_test.gd` | PASS | 3.588 | — |
| 54 | `gameplay_persistence_test.gd` | PASS | 3.747 | — |
| 55 | `gameplay_incident_card_test.gd` | PASS | 3.499 | — |
| 56 | `wrong_way_live_mission_test.gd` | PASS | 21.416 | — |
| 57 | `wrong_way_report_post_test.gd` | PASS | 1.194 | — |
| 58 | `authorized_tow_route_test.gd` | PASS | 1.755 | — |
| 59 | `authorized_tow_obstacle_test.gd` | PASS | 23.636 | — |
| 60 | `wrong_way_checkpoint_test.gd` | PASS | 49.814 | — |
| 61 | `mission_guide_test.gd` | PASS | 2.997 | — |
| 62 | `mission_guidance_flow_test.gd` | PASS | 2.691 | — |
| 63 | `illegal_parking_live_test.gd` | PASS | 20.422 | — |
| 64 | `illegal_parking_obstacle_test.gd` | PASS | 9.890 | — |
| 65 | `parking_owner_card_test.gd` | PASS | 1.309 | — |
| 66 | `parking_checkpoint_test.gd` | PASS | 22.434 | — |
| 67 | `multi_incident_checkpoint_test.gd` | PASS | 35.409 | — |
| 68 | `save_resilience_test.gd` | PASS | 0.468 | — |
| 69 | `checkpoint_transaction_test.gd` | PASS | 0.425 | — |
| 70 | `save_generation_consistency_test.gd` | PASS | 0.892 | — |
| 71 | `world_traffic_checkpoint_test.gd` | PASS | 1.209 | — |
| 72 | `world_junction_checkpoint_test.gd` | PASS | 2.667 | — |
| 73 | `world_pedestrian_checkpoint_test.gd` | PASS | 1.108 | — |
| 74 | `world_transaction_rollback_test.gd` | PASS | 14.131 | — |
| 75 | `traffic_transaction_stress_test.gd` | PASS | 5.040 | — |
| 76 | `market_cleanup_live_test.gd` | PASS | 3.168 | — |
| 77 | `market_cleanup_checkpoint_test.gd` | PASS | 3.351 | — |
| 78 | `market_cleanup_card_test.gd` | PASS | 0.843 | — |
| 79 | `district_campaign_unlock_test.gd` | PASS | 0.609 | — |
| 80 | `district_finale_ui_test.gd` | PASS | 0.796 | — |
| 81 | `district_finale_checkpoint_test.gd` | PASS | 1.201 | — |
| 82 | `free_roam_director_checkpoint_test.gd` | PASS | 0.757 | — |
| 83 | `free_roam_live_events_test.gd` | PASS | 3.477 | — |
| 84 | `free_roam_event_restart_test.gd` | PASS | 1.604 | — |
| 85 | `free_roam_card_test.gd` | PASS | 0.958 | — |
| 86 | `free_roam_expiry_test.gd` | PASS | 14.306 | — |
| 87 | `free_roam_dynamic_locations_test.gd` | PASS | 10.195 | — |
| 88 | `free_roam_npc_reactions_test.gd` | PASS | 1.471 | — |
| 89 | `free_roam_legacy_migration_test.gd` | PASS | 1.683 | — |
| 90 | `npc_utility_test.gd` | PASS | 0.708 | — |
| 91 | `npc_personality_contract_test.gd` | PASS | 0.786 | — |
| 92 | `vehicle_scene_contract_test.gd` | PASS | 0.980 | — |
| 93 | `vehicle_feedback_optional_test.gd` | PASS | 1.368 | — |
| 94 | `traffic_checkpoint_invariants_test.gd` | PASS | 3.076 | — |
| 95 | `traffic_reconfigure_atomicity_test.gd` | PASS | 1.985 | — |
| 96 | `checkpoint_record_shapes_test.gd` | PASS | 4.140 | — |
| 97 | `checkpoint_load_queue_test.gd` | PASS | 3.113 | — |
| 98 | `checkpoint_orphaned_records_test.gd` | PASS | 2.530 | — |
| 99 | `player_checkpoint_atomicity_test.gd` | PASS | 0.616 | — |
| 100 | `npc_decision_stability_test.gd` | PASS | 1.131 | PASS |
| 101 | `touch_layout_test.gd` | PASS | 0.743 | — |
| 102 | `performance_capture_test.gd` | PASS | 1.908 | — |
| 103 | `city_road_alignment_test.gd` | PASS | 2.073 | — |
| 104 | `outer_intersection_priority_test.gd` | PASS | 0.957 | — |
| 105 | `analog_vehicle_rate_test.gd` | PASS | 67.957 | — |
| 106 | `aud3_character_visual_upgrade_test.gd` | PASS | 5.918 | — |
| 107 | `aud3_city_map_routes_test.gd` | PASS | 2.169 | — |
| 108 | `aud3_city_map_test.gd` | PASS | 4.254 | — |
| 109 | `aud3_cleanup_e_interaction_test.gd` | PASS | 15.329 | — |
| 110 | `aud3_mobile_input_lifecycle_test.gd` | PASS | 14.819 | — |
| 111 | `aud3_responsive_touch_recovery_test.gd` | PASS | 0.874 | — |
| 112 | `aud3_road_marker_clearance_test.gd` | PASS | 6.150 | — |
| 113 | `aud3_secondary_road_clearance_test.gd` | PASS | 2.864 | — |
| 114 | `aud3_wrong_way_signal_recovery_test.gd` | PASS | 1.454 | — |
| 115 | `aud3_wrong_way_tow_gridlock_recovery_test.gd` | PASS | 17.261 | — |
| 116 | `calls_01_accept_gps_test.gd` | PASS | 1.085 | — |
| 117 | `calls_01_live_feed_test.gd` | PASS | 1.188 | — |
| 118 | `calls_02_response_vehicle_test.gd` | PASS | 1.752 | — |
| 119 | `calls_02_service_ui_test.gd` | PASS | 2.461 | — |
| 120 | `calls_02b_gridlock_recovery_test.gd` | PASS | 17.581 | — |
| 121 | `calls_02b_roadside_stop_test.gd` | PASS | 12.963 | — |
| 122 | `calls_02c_lifecycle_test.gd` | PASS | 2.698 | — |
| 123 | `calls_02d_directed_route_test.gd` | PASS | 1.038 | — |
| 124 | `calls_02d_traffic_lifecycle_test.gd` | PASS | 2.124 | — |
| 125 | `calls_game_002_lane_progress_test.gd` | PASS | 2.624 | — |
| 126 | `calls_game_002_lane_route_test.gd` | PASS | 1.473 | — |
| 127 | `car_art_04a_jump_clearance_test.gd` | PASS | 9.109 | — |
| 128 | `car_art_04a_side_contact_test.gd` | PASS | 4.372 | — |
| 129 | `car_art_04bc_visual_test.gd` | PASS | 0.736 | — |
| 130 | `car_art_04d_materials_test.gd` | PASS | 0.750 | — |
| 131 | `car_art_04e_airborne_guard_test.gd` | PASS | 5.410 | — |
| 132 | `car_art_05_driver_cabin_test.gd` | PASS | 3.372 | — |
| 133 | `car_art_05b_cabin_polish_test.gd` | PASS | 1.764 | — |
| 134 | `car_art_05c_exterior_test.gd` | PASS | 1.833 | — |
| 135 | `car_art_05d_driver_variants_test.gd` | PASS | 1.134 | — |
| 136 | `car_art_05e_mobile_lod_test.gd` | PASS | 3.388 | — |
| 137 | `car_art_05f_motion_mirrors_test.gd` | FAIL (headless renderer) | 1.170 | — |
| 138 | `car_character_clearance_test.gd` | PASS | 2.813 | — |
| 139 | `car_safe_04_checkpoint_test.gd` | PASS | 2.852 | — |
| 140 | `car_safe_05_backpressure_test.gd` | PASS | 1.439 | — |
| 141 | `city_access_walk_test.gd` | PASS | 39.214 | — |
| 142 | `city_block_infill_test.gd` | PASS | 1.943 | — |
| 143 | `city_market_chowk_frontage_test.gd` | PASS | 17.342 | — |
| 144 | `city_market_chowk_kit_test.gd` | PASS | 0.510 | — |
| 145 | `city_market_chowk_props_test.gd` | PASS | 25.500 | — |
| 146 | `city_pilot_house_walk_test.gd` | PASS | 47.103 | — |
| 147 | `city_practice_car_test.gd` | PASS | 16.584 | — |
| 148 | `city_street_life_test.gd` | PASS | 4.729 | — |
| 149 | `civic_audio_feedback_test.gd` | PASS | 14.679 | — |
| 150 | `civic_audio_shutdown_test.gd` | PASS | 6.415 | — |
| 151 | `civic_character_visibility_test.gd` | PASS | 18.041 | — |
| 152 | `civic_mission_parked_bike_test.gd` | PASS | 40.781 | — |
| 153 | `civic_skill_passport_finale_test.gd` | PASS | 3.501 | — |
| 154 | `civic_skill_passport_test.gd` | PASS | 1.900 | — |
| 155 | `edu_m1_pedestrian_crossing_test.gd` | PASS | 35.255 | — |
| 156 | `edu_m2_evidence_comparison_test.gd` | PASS | 58.203 | — |
| 157 | `edu_m3_sorting_practice_test.gd` | PASS | 40.561 | — |
| 158 | `edu_m4_queue_practice_test.gd` | PASS | 95.852 | — |
| 159 | `edu_m5_controlled_speed_test.gd` | PASS | 52.398 | — |
| 160 | `edu_p05_parking_choice_feedback_test.gd` | PASS | 63.837 | — |
| 161 | `edu_p07_finale_accessibility_test.gd` | PASS | 2.303 | — |
| 162 | `edu_p07_mission_guide_accessibility_test.gd` | PASS | 2.499 | — |
| 163 | `enterable_city_lot_test.gd` | PASS | 25.491 | — |
| 164 | `enterable_door_checkpoint_test.gd` | PASS | 4.765 | — |
| 165 | `enterable_door_reuse_test.gd` | PASS | 5.618 | — |
| 166 | `enterable_venue_kit_walk_test.gd` | PASS | 81.796 | — |
| 167 | `free_roam_parked_bike_site_test.gd` | PASS | 3.509 | — |
| 168 | `game025_dispatch_board_test.gd` | PASS | 3.321 | — |
| 169 | `game025_exploration_progression_test.gd` | PASS | 5.278 | — |
| 170 | `game025_living_city_routines_test.gd` | PASS | 1.726 | — |
| 171 | `game025_neighborhood_exploration_test.gd` | PASS | 1.380 | — |
| 172 | `game_qa_mission_guide_test.gd` | PASS | 2.471 | — |
| 173 | `junction_fix_03_outbound_capacity_test.gd` | PASS | 1.149 | — |
| 174 | `junction_fix_03b_central_release_test.gd` | PASS | 0.878 | — |
| 175 | `map_challenge_01_bends_and_turns_test.gd` | PASS | 1.971 | — |
| 176 | `map_challenge_02_roadworks_detour_test.gd` | PASS | 1.025 | — |
| 177 | `map_ui_03_pan_zoom_navigation_test.gd` | PASS | 1.355 | — |
| 178 | `market_traffic_variants_test.gd` | PASS | 1.124 | — |
| 179 | `market_vehicle_bodies_test.gd` | PASS | 2.033 | — |
| 180 | `master_hud_004_safe_area_test.gd` | PASS | 0.867 | — |
| 181 | `master_int_003_traffic_binding_test.gd` | PASS | 2.450 | — |
| 182 | `menu_ux_test.gd` | PASS | 0.426 | — |
| 183 | `mobile_joystick_layout_test.gd` | PASS | 0.593 | — |
| 184 | `mobile_joystick_test.gd` | PASS | 0.340 | — |
| 185 | `neighborhood_improvements_test.gd` | PASS | 0.530 | — |
| 186 | `neighborhood_service_test.gd` | PASS | 0.514 | — |
| 187 | `neighborhood_unlocks_test.gd` | PASS | 5.068 | — |
| 188 | `optimization_resource_parity_test.gd` | PASS | 4.164 | — |
| 189 | `outer_intersection_movement_test.gd` | PASS | 7.182 | — |
| 190 | `outer_intersection_restore_test.gd` | PASS | 2.029 | — |
| 191 | `outer_signal_10_four_approach_test.gd` | PASS | 2.171 | — |
| 192 | `p0_free_roam_transaction_test.gd` | PASS | 50.383 | — |
| 193 | `p0_lifecycle_pause_checkpoint_test.gd` | PASS | 12.839 | — |
| 194 | `p0_menu_continue_test.gd` | PASS | 5.166 | — |
| 195 | `p0_stage_recovery_test.gd` | PASS | 7.241 | — |
| 196 | `p1_door_registry_migration_test.gd` | PASS | 6.893 | — |
| 197 | `p1_property_checkpoint_test.gd` | PASS | 13.512 | — |
| 198 | `p1_switch_house_route_continue_test.gd` | PASS | 43.328 | — |
| 199 | `parked_bike_analog_test.gd` | PASS | 17.778 | — |
| 200 | `parked_vehicle_checkpoint_test.gd` | PASS | 5.999 | — |
| 201 | `parking_response_choice_test.gd` | PASS | 3.839 | — |
| 202 | `pedestrian_sweep_query_reuse_test.gd` | PASS | 3.609 | — |
| 203 | `practice_car_contact_test.gd` | PASS | 12.667 | — |
| 204 | `r13_shelter_access_test.gd` | PASS | 52.141 | — |
| 205 | `riverfront_driving_test.gd` | PASS | 16.851 | — |
| 206 | `riverfront_habits_scene_test.gd` | PASS | 5.286 | — |
| 207 | `riverfront_habits_test.gd` | PASS | 1.093 | — |
| 208 | `riverfront_habits_vehicle_guard_test.gd` | PASS | 6.401 | — |
| 209 | `riverfront_right_of_way_test.gd` | PASS | 79.142 | — |
| 210 | `road_diag_02_stop_diagnostics_test.gd` | PASS | 1.887 | — |
| 211 | `road_fix_01_segmented_sidewalks_test.gd` | PASS | 2.155 | — |
| 212 | `road_footpath_01_crossing_test.gd` | PASS | 5.953 | — |
| 213 | `road_game_01_traffic_marshal_test.gd` | PASS | 1.902 | — |
| 214 | `traffic_fix_06_axis_crossing_release_test.gd` | PASS | 2.086 | — |
| 215 | `traffic_fix_06_pedestrian_entry_window_test.gd` | PASS | 2.656 | — |
| 216 | `traffic_fix_07_cross_fleet_junction_test.gd` | PASS | 1.670 | — |
| 217 | `traffic_fix_08_central_spillback_test.gd` | PASS | 2.922 | — |
| 218 | `traffic_fix_08_incident_detour_test.gd` | PASS | 6.616 | — |
| 219 | `traffic_fix_09_single_approach_rules_test.gd` | PASS | 3.222 | — |
| 220 | `traffic_fix_09_visual_marshal_test.gd` | PASS | 6.420 | — |
| 221 | `traffic_fix_11b_municipal_junction_priority_test.gd` | PASS | 4.246 | — |
| 222 | `traffic_fix_11c_tow_priority_lifecycle_test.gd` | PASS | 4.509 | — |
| 223 | `traffic_fix_11d_wrong_way_follower_release_test.gd` | PASS | 2.103 | — |
| 224 | `traffic_fix_12_head_of_line_test.gd` | PASS | 2.482 | — |
| 225 | `traffic_fix_12_marshal_removal_test.gd` | PASS | 3.209 | — |
| 226 | `traffic_fix_13_actual_movement_label_test.gd` | PASS | 1.911 | — |
| 227 | `traffic_fix_13_post_completion_traffic_test.gd` | PASS | 7.809 | — |
| 228 | `traffic_game_02_manual_signal_test.gd` | PASS | 2.645 | — |
| 229 | `traffic_perf_11a_tow_starvation_test.gd` | PASS | 3.092 | — |
| 230 | `traffic_perf_11e_city_admission_test.gd` | PASS | 5.949 | — |
| 231 | `traffic_pressure_snapshot_test.gd` | PASS | 17.035 | — |
| 232 | `traffic_trf_001_service_spillback_test.gd` | PASS | 1.567 | — |
| 233 | `traffic_trf_002_permission_test.gd` | PASS | 2.102 | — |
| 234 | `traffic_trf_003_telemetry_test.gd` | PASS | 2.898 | — |
| 235 | `ui_001_calls_responsive_test.gd` | PASS | 1.481 | — |
| 236 | `ui_002_calls_transition_test.gd` | PASS | 1.206 | — |
| 237 | `ui_002_map_transition_test.gd` | PASS | 1.850 | — |
| 238 | `ui_003_modal_reflow_test.gd` | PASS | 1.302 | — |
| 239 | `ui_003_safe_geometry_test.gd` | PASS | 0.637 | — |
| 240 | `ui_hud_01_compact_minimap_test.gd` | PASS | 1.416 | — |
| 241 | `ui_responsive_civic_test.gd` | PASS | 1.834 | — |
| 242 | `veh_art_08_exterior_design_test.gd` | PASS | 0.820 | — |
| 243 | `veh_ride_08_npc_reverse_recovery_test.gd` | PASS | 1.095 | — |
| 244 | `vehicle_actor_safety_test.gd` | PASS | 4.309 | — |
| 245 | `vehicle_motion_feel_test.gd` | PASS | 6.163 | — |
| 246 | `vehicle_pedestrian_recovery_test.gd` | PASS | 2.230 | — |
| 247 | `vehicle_ride_01_bike_test.gd` | PASS | 4.568 | — |
| 248 | `vehicle_ride_01_mobile_actions_test.gd` | PASS | 1.215 | — |
| 249 | `vehicle_ride_02_wheel_roll_axis_test.gd` | PASS | 1.038 | — |
| 250 | `vehicle_ride_03_design_and_safety_test.gd` | PASS | 1.136 | — |
| 251 | `vehicle_ride_04_steering_lean_mount_test.gd` | PASS | 3.164 | — |
| 252 | `vehicle_ride_05a_mount_and_car_clearance_test.gd` | PASS | 1.492 | — |
| 253 | `vehicle_ride_05a_safe_dismount_test.gd` | PASS | 1.805 | — |
| 254 | `vehicle_ride_05a_swept_turn_clearance_test.gd` | PASS | 2.504 | — |
| 255 | `vehicle_ride_05b_rider_grip_binding_test.gd` | PASS | 1.182 | — |
| 256 | `vehicle_ride_05c_front_design_test.gd` | PASS | 1.046 | — |
| 257 | `vehicle_ride_05c_geometry_test.gd` | PASS | 0.857 | — |
| 258 | `vehicle_ride_05c_ground_exit_test.gd` | PASS | 0.922 | — |
| 259 | `vehicle_ride_05d_camera_suspension_test.gd` | PASS | 4.313 | — |
| 260 | `vehicle_ride_05d_character_reverse_test.gd` | PASS | 0.997 | — |
| 261 | `vehicle_ride_05d_crash_reverse_test.gd` | PASS | 2.692 | — |
| 262 | `vehicle_ride_05d_pedestrian_crash_reverse_test.gd` | PASS | 2.998 | — |
| 263 | `vehicle_ride_05d_remount_cycle_test.gd` | PASS | 2.259 | — |
| 264 | `vehicle_ride_05d_reverse_travel_test.gd` | PASS | 4.630 | — |
| 265 | `vehicle_ride_05d_unnamed_ground_remount_test.gd` | PASS | 3.997 | — |
| 266 | `vehicle_ride_06_mount_walk_remount_continuity_test.gd` | PASS | 4.233 | — |
| 267 | `vehicle_ride_07_impact_contact_stress_test.gd` | PASS | 1.317 | — |
| 268 | `vehicle_ride_07_sustained_grip_stability_test.gd` | PASS | 0.788 | — |
| 269 | `vehicle_visuals_test.gd` | PASS | 2.326 | — |
| 270 | `volunteer_progression_test.gd` | PASS | 1.406 | — |
| 271 | `world_001a_network_compatibility_test.gd` | PASS | 0.741 | — |
| 272 | `world_001b_organic_pilot_test.gd` | PASS | 2.027 | — |
| 273 | `world_001c_priority_junction_test.gd` | PASS | 1.058 | — |
| 274 | `world_001c_responder_yield_test.gd` | PASS | 0.902 | — |
| 275 | `world_001d_neighborhood_identity_test.gd` | PASS | 2.248 | — |
| 276 | `world_001e_map_parity_test.gd` | PASS | 0.790 | — |
| 277 | `world_001f_save_contract_test.gd` | PASS | 0.802 | — |
| 278 | `world_002a_block_layout_test.gd` | PASS | 1.624 | — |
| 279 | `world_002b_public_spaces_test.gd` | PASS | 1.408 | — |
| 280 | `world_002c2_connected_streets_test.gd` | PASS | 1.730 | — |
| 281 | `world_002c_organic_roads_test.gd` | PASS | 1.305 | — |
| 282 | `world_002d_junction_integration_test.gd` | PASS | 1.034 | — |
| 283 | `world_002d_road_surface_test.gd` | PASS | 1.126 | — |
| 284 | `world_003a_facade_test.gd` | PASS | 1.383 | — |
| 285 | `world_003b_north_yard_test.gd` | PASS | 1.507 | — |
| 286 | `world_003c_car_shell_test.gd` | PASS | 0.558 | — |
| 287 | `world_004_traffic_hierarchy_test.gd` | PASS | 3.761 | — |
| 288 | `world_004b_northwest_spacing_test.gd` | PASS | 4.708 | — |
| 289 | `world_005_south_riverfront_test.gd` | PASS | 8.509 | — |
| 290 | `wrong_way_tow_service_priority_test.gd` | PASS | 1.775 | — |
