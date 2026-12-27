# Civic Chaos — final 6f04 exact-source host diagnostic

**NON-QUALIFYING HOST DIAGNOSTIC — NOT RELEASE EVIDENCE.**  
Source commit: `6f04a320904d73df6a0be250b9ed55f8429ffd21`  
Tree: `73f2cdbfc5dacc02f0dc5ebd4f44ab53fe0010fc`  
Branch at freeze: `review/enterable-city`. Engine actually run: Godot 4.8 stable official 6b1d9928d, Linux headless compatibility. Required 4.7.2 pinned rendered/device gate is separate. Earlier [38f diagnostic](CIVIC_CHAOS_38F_HOST_DIAGNOSTIC.md) and [dcdc diagnostic](CIVIC_CHAOS_DCDC_HOST_DIAGNOSTIC.md) are unchanged.

## Exact final source evidence

- 590/590 relevant tracked blobs verified against this exact Git tree before both independent imports, using the same inventory filter as earlier reports (all game source, scenes, original assets/import descriptors, fixture source and QA tools; excludes generated test UID/cache bytecode from the fixture manifest). No code, scene, binary asset or test changed during diagnostic; Godot 4.8 regenerated nine GLB import descriptors, the only observed post-run tracked-reference differences. Separate disposable XDG user profiles per fixture, two concurrent workers, 180-second cap each. No owner saves or device/build/CI/release actions.
- Official static source preflight: 429 source files, 1,044 references, 119 classes, zero issues. Actual editor import exit0, no engine errors. Strict official inventory 275, no missing test. Both targeted and full runs use the repository runner's exact accepted markers and error rejection; no marker updates or assertion weakening.
- Full result **274 PASS / 1 FAIL / 0 timeout**; all **275/275** discovered test fixtures executed; four deterministic replay comparisons positive; deliberate failure negative-control PASS. Sum first process durations 1,847.339 seconds, not wall time or performance/FPS evidence. Exit 1 because the original CAR-ART-05F failure remains.
- Independent targeted **12/12 PASS**, deliberate negative PASS, no failure/error/timeout, exact same source hash and clean import. The actual SFX59/59, shelter37/37, Switch House31/31, V2 door migration35/35, property checkpoint, Free Roam card/dynamic/legacy/live/P0 transaction, save resilience, and checkpoint record shapes were repeated again in the full run.
- Full raw diagnostic JSON SHA256 `c2f1144c9449a5699a927466fc3a2465e98b905dd18242436f352e81c2b294dc`. Targeted raw SHA256 `02ee859171a05bc430520f6f47c1daa44fa4946b16d4d7933ea36a246130711e`. Identical source manifest SHA256 `8a4f9d710fc40fb65924dc2e87df15a1b53736e98f0f72140e72288d64a196c6`. Raw records retained separately from earlier frozen runs.

## Sole remaining failure and required rendered test

`car_art_05f_motion_mirrors_test.gd`: exit1, ERROR batched spokes failed to rotate: changed=0/20 max_shift=0.0000 current_lod=0; no PASS marker. Earlier independent original-source backend probe, documented in the 38f report, demonstrated the headless MultiMesh transform readback returns identity and empty buffer despite setting distinct transforms. This is the same expected headless limitation, not evidence that the actual rendered wheel works. No waiver of original test or prior rendered defect. Strict runner hardcodes headless. On Windows, prepare clean isolated project at the final source SHA, pinned Godot4.7.2 and actual renderer; after clean import run the original fixture directly (no --headless):

```powershell
& $godot --path $isolatedProject --rendering-method gl_compatibility --script res://tests/car_art_05f_motion_mirrors_test.gd
$LASTEXITCODE
```

Record exact source SHA, engine, graphics adapter/driver, exit status, original PASS marker/full log, actual rendered wheel/route evidence. Even if this direct render succeeds, the separately pinned full runner and other device/appearance/profile gates remain required. Do not edit assertions to manufacture pass.

## Current functional scope and remaining gates

- V3 here is the **Free Roam activity checkpoint schema**, not a new live-property registry. One distinct shelter inspection activity (four measured safe variants at existing visual shelter, no simulated boarding/repair); previous three event archetypes preserved. Explicit V1/V2 old event migration, last-site persisted across event types and cold Continue, one verified receipt after real on-foot route and clearance, no credit while mounted/blocked/expired. No ten-activity claim.
- Original six procedural non-musical audio effects, actual pause/suspend/mute/volume controls, movement/accepted speed and lifecycle gating, persisted standalone preferences; real audible listening, Android audio routing and accessibility review still pending.
- Two live enterable venues only (pilot house and added corner grocer). Workshop and residence staged; documented 1,243-cell conservative same-block scan found zero clear positive-area sites for current kit. No new live lot, forced relocation or shrink; owner-approved alternative after pinned render/device/profile gate.
- Physical Windows and Android, keyboard/touch, actual Switch House street→bike park→gate/kitchen/stairs→exit→car park beside bike→save/close→fresh Continue, rendered visuals/wheel/camera and on-device audio, accessibility, backup-safe migration, and quiet/crowded 30-minute real CPU/GPU/frame-time/memory targets remain **NOT RUN**. No APK, signing, CI, publishing, deployment or main merge. Release NO-GO.

## Independent 12-target rerun (all PASS)

| Fixture | Result |
|---|---|
| `civic_audio_feedback_test.gd` | PASS |
| `r13_shelter_access_test.gd` | PASS |
| `p1_switch_house_route_continue_test.gd` | PASS |
| `p1_property_checkpoint_test.gd` | PASS |
| `p1_door_registry_migration_test.gd` | PASS |
| `free_roam_card_test.gd` | PASS |
| `free_roam_dynamic_locations_test.gd` | PASS |
| `free_roam_legacy_migration_test.gd` | PASS |
| `free_roam_live_events_test.gd` | PASS |
| `p0_free_roam_transaction_test.gd` | PASS |
| `save_resilience_test.gd` | PASS |
| `checkpoint_record_shapes_test.gd` | PASS |

## Full official fixture inventory and observed result (immutable 6f04)

| # | Fixture | Strict result | Deterministic replay | Process seconds |
|---:|---|---|---|---:|
| 1 | `smoke_test.gd` | PASS | — | 8.419 |
| 2 | `determinism_test.gd` | PASS | PASS | 2.171 |
| 3 | `player_controller_test.gd` | PASS | — | 1.338 |
| 4 | `lifecycle_test.gd` | PASS | — | 2.360 |
| 5 | `lane_graph_test.gd` | PASS | — | 0.747 |
| 6 | `lane_routing_test.gd` | PASS | — | 0.618 |
| 7 | `junction_test.gd` | PASS | — | 2.918 |
| 8 | `vehicle_agent_test.gd` | PASS | — | 2.378 |
| 9 | `car_following_test.gd` | PASS | — | 0.688 |
| 10 | `signal_phases_test.gd` | PASS | — | 0.565 |
| 11 | `intersection_reservations_test.gd` | PASS | — | 1.372 |
| 12 | `traffic_spawner_test.gd` | PASS | — | 152.202 |
| 13 | `npc_personality_test.gd` | PASS | — | 1.758 |
| 14 | `vehicle_behavior_test.gd` | PASS | — | 1.678 |
| 15 | `pedestrian_navigation_test.gd` | PASS | — | 1.192 |
| 16 | `social_influence_test.gd` | PASS | — | 1.371 |
| 17 | `ai_lod_scheduler_test.gd` | PASS | — | 1.343 |
| 18 | `incident_lifecycle_test.gd` | PASS | — | 1.195 |
| 19 | `wrong_way_scenario_test.gd` | PASS | — | 1.314 |
| 20 | `parking_capacity_test.gd` | PASS | — | 0.929 |
| 21 | `deadlock_detector_test.gd` | PASS | — | 0.806 |
| 22 | `deadlock_recovery_test.gd` | PASS | — | 2.503 |
| 23 | `mission_framework_test.gd` | PASS | — | 2.051 |
| 24 | `city_metrics_test.gd` | PASS | — | 1.454 |
| 25 | `player_civic_interactions_test.gd` | PASS | — | 4.905 |
| 26 | `wrong_way_mission_test.gd` | PASS | PASS | 17.913 |
| 27 | `event_director_test.gd` | PASS | — | 5.800 |
| 28 | `neighborhood_test.gd` | PASS | — | 12.884 |
| 29 | `civic_hud_test.gd` | PASS | — | 2.815 |
| 30 | `agent_feedback_test.gd` | PASS | — | 2.268 |
| 31 | `debug_telemetry_test.gd` | PASS | — | 13.350 |
| 32 | `touch_controls_test.gd` | PASS | — | 4.527 |
| 33 | `graphics_lod_test.gd` | PASS | — | 3.034 |
| 34 | `traffic_budget_test.gd` | PASS | PASS | 10.006 |
| 35 | `traffic_stop_line_test.gd` | PASS | — | 12.127 |
| 36 | `traffic_braking_test.gd` | PASS | — | 9.613 |
| 37 | `world_collision_test.gd` | PASS | — | 11.786 |
| 38 | `pedestrian_collision_test.gd` | PASS | — | 21.882 |
| 39 | `vehicle_obstacle_test.gd` | PASS | — | 14.358 |
| 40 | `city_traffic_test.gd` | PASS | — | 5.879 |
| 41 | `surface_player_test.gd` | PASS | — | 14.201 |
| 42 | `player_pedestrian_contact_test.gd` | PASS | — | 8.346 |
| 43 | `player_vehicle_contact_test.gd` | PASS | — | 5.575 |
| 44 | `player_safe_restore_test.gd` | PASS | — | 2.919 |
| 45 | `pedestrian_crowd_avoidance_test.gd` | PASS | — | 16.620 |
| 46 | `pedestrian_spawn_separation_test.gd` | PASS | — | 8.042 |
| 47 | `building_distance_lod_test.gd` | PASS | — | 5.377 |
| 48 | `city_signal_stop_line_test.gd` | PASS | — | 2.254 |
| 49 | `vehicle_world_obstacle_test.gd` | PASS | — | 4.433 |
| 50 | `vehicle_spawn_occupancy_test.gd` | PASS | — | 2.265 |
| 51 | `gameplay_session_test.gd` | PASS | — | 3.696 |
| 52 | `two_way_lane_separation_test.gd` | PASS | — | 2.541 |
| 53 | `pedestrian_crossing_recovery_test.gd` | PASS | — | 3.038 |
| 54 | `gameplay_persistence_test.gd` | PASS | — | 4.542 |
| 55 | `gameplay_incident_card_test.gd` | PASS | — | 3.863 |
| 56 | `wrong_way_live_mission_test.gd` | PASS | — | 17.047 |
| 57 | `wrong_way_report_post_test.gd` | PASS | — | 1.220 |
| 58 | `authorized_tow_route_test.gd` | PASS | — | 4.351 |
| 59 | `authorized_tow_obstacle_test.gd` | PASS | — | 5.662 |
| 60 | `wrong_way_checkpoint_test.gd` | PASS | — | 18.628 |
| 61 | `mission_guide_test.gd` | PASS | — | 0.487 |
| 62 | `mission_guidance_flow_test.gd` | PASS | — | 2.776 |
| 63 | `illegal_parking_live_test.gd` | PASS | — | 19.638 |
| 64 | `illegal_parking_obstacle_test.gd` | PASS | — | 10.298 |
| 65 | `parking_owner_card_test.gd` | PASS | — | 0.898 |
| 66 | `parking_checkpoint_test.gd` | PASS | — | 19.807 |
| 67 | `multi_incident_checkpoint_test.gd` | PASS | — | 36.150 |
| 68 | `save_resilience_test.gd` | PASS | — | 0.541 |
| 69 | `checkpoint_transaction_test.gd` | PASS | — | 0.962 |
| 70 | `save_generation_consistency_test.gd` | PASS | — | 0.812 |
| 71 | `world_traffic_checkpoint_test.gd` | PASS | — | 2.163 |
| 72 | `world_junction_checkpoint_test.gd` | PASS | — | 3.882 |
| 73 | `world_pedestrian_checkpoint_test.gd` | PASS | — | 1.730 |
| 74 | `world_transaction_rollback_test.gd` | PASS | — | 4.741 |
| 75 | `traffic_transaction_stress_test.gd` | PASS | — | 4.625 |
| 76 | `market_cleanup_live_test.gd` | PASS | — | 3.359 |
| 77 | `market_cleanup_checkpoint_test.gd` | PASS | — | 3.613 |
| 78 | `market_cleanup_card_test.gd` | PASS | — | 0.797 |
| 79 | `district_campaign_unlock_test.gd` | PASS | — | 0.575 |
| 80 | `district_finale_ui_test.gd` | PASS | — | 0.669 |
| 81 | `district_finale_checkpoint_test.gd` | PASS | — | 0.476 |
| 82 | `free_roam_director_checkpoint_test.gd` | PASS | — | 0.466 |
| 83 | `free_roam_live_events_test.gd` | PASS | — | 3.060 |
| 84 | `free_roam_event_restart_test.gd` | PASS | — | 1.424 |
| 85 | `free_roam_card_test.gd` | PASS | — | 1.062 |
| 86 | `free_roam_expiry_test.gd` | PASS | — | 14.280 |
| 87 | `free_roam_dynamic_locations_test.gd` | PASS | — | 12.230 |
| 88 | `free_roam_npc_reactions_test.gd` | PASS | — | 3.851 |
| 89 | `free_roam_legacy_migration_test.gd` | PASS | — | 6.291 |
| 90 | `npc_utility_test.gd` | PASS | — | 3.640 |
| 91 | `npc_personality_contract_test.gd` | PASS | — | 6.356 |
| 92 | `vehicle_scene_contract_test.gd` | PASS | — | 10.067 |
| 93 | `vehicle_feedback_optional_test.gd` | PASS | — | 7.897 |
| 94 | `traffic_checkpoint_invariants_test.gd` | PASS | — | 4.391 |
| 95 | `traffic_reconfigure_atomicity_test.gd` | PASS | — | 0.885 |
| 96 | `checkpoint_record_shapes_test.gd` | PASS | — | 1.939 |
| 97 | `checkpoint_load_queue_test.gd` | PASS | — | 2.142 |
| 98 | `checkpoint_orphaned_records_test.gd` | PASS | — | 1.816 |
| 99 | `player_checkpoint_atomicity_test.gd` | PASS | — | 0.528 |
| 100 | `npc_decision_stability_test.gd` | PASS | PASS | 0.793 |
| 101 | `touch_layout_test.gd` | PASS | — | 0.333 |
| 102 | `performance_capture_test.gd` | PASS | — | 1.194 |
| 103 | `city_road_alignment_test.gd` | PASS | — | 1.655 |
| 104 | `outer_intersection_priority_test.gd` | PASS | — | 1.272 |
| 105 | `analog_vehicle_rate_test.gd` | PASS | — | 61.068 |
| 106 | `aud3_character_visual_upgrade_test.gd` | PASS | — | 0.553 |
| 107 | `aud3_city_map_routes_test.gd` | PASS | — | 1.362 |
| 108 | `aud3_city_map_test.gd` | PASS | — | 0.890 |
| 109 | `aud3_cleanup_e_interaction_test.gd` | PASS | — | 0.967 |
| 110 | `aud3_mobile_input_lifecycle_test.gd` | PASS | — | 0.743 |
| 111 | `aud3_responsive_touch_recovery_test.gd` | PASS | — | 0.541 |
| 112 | `aud3_road_marker_clearance_test.gd` | PASS | — | 3.310 |
| 113 | `aud3_secondary_road_clearance_test.gd` | PASS | — | 2.426 |
| 114 | `aud3_wrong_way_signal_recovery_test.gd` | PASS | — | 1.306 |
| 115 | `aud3_wrong_way_tow_gridlock_recovery_test.gd` | PASS | — | 16.608 |
| 116 | `calls_01_accept_gps_test.gd` | PASS | — | 1.488 |
| 117 | `calls_01_live_feed_test.gd` | PASS | — | 1.468 |
| 118 | `calls_02_response_vehicle_test.gd` | PASS | — | 2.824 |
| 119 | `calls_02_service_ui_test.gd` | PASS | — | 1.752 |
| 120 | `calls_02b_gridlock_recovery_test.gd` | PASS | — | 8.542 |
| 121 | `calls_02b_roadside_stop_test.gd` | PASS | — | 16.226 |
| 122 | `calls_02c_lifecycle_test.gd` | PASS | — | 12.644 |
| 123 | `calls_02d_directed_route_test.gd` | PASS | — | 5.688 |
| 124 | `calls_02d_traffic_lifecycle_test.gd` | PASS | — | 8.584 |
| 125 | `calls_game_002_lane_progress_test.gd` | PASS | — | 2.387 |
| 126 | `calls_game_002_lane_route_test.gd` | PASS | — | 1.285 |
| 127 | `car_art_04a_jump_clearance_test.gd` | PASS | — | 4.549 |
| 128 | `car_art_04a_side_contact_test.gd` | PASS | — | 3.965 |
| 129 | `car_art_04bc_visual_test.gd` | PASS | — | 1.838 |
| 130 | `car_art_04d_materials_test.gd` | PASS | — | 1.891 |
| 131 | `car_art_04e_airborne_guard_test.gd` | PASS | — | 1.925 |
| 132 | `car_art_05_driver_cabin_test.gd` | PASS | — | 1.547 |
| 133 | `car_art_05b_cabin_polish_test.gd` | PASS | — | 0.812 |
| 134 | `car_art_05c_exterior_test.gd` | PASS | — | 0.851 |
| 135 | `car_art_05d_driver_variants_test.gd` | PASS | — | 0.637 |
| 136 | `car_art_05e_mobile_lod_test.gd` | PASS | — | 1.819 |
| 137 | `car_art_05f_motion_mirrors_test.gd` | FAIL — original headless readback | — | 0.875 |
| 138 | `car_character_clearance_test.gd` | PASS | — | 1.623 |
| 139 | `car_safe_04_checkpoint_test.gd` | PASS | — | 1.819 |
| 140 | `car_safe_05_backpressure_test.gd` | PASS | — | 1.455 |
| 141 | `city_access_walk_test.gd` | PASS | — | 40.305 |
| 142 | `city_block_infill_test.gd` | PASS | — | 1.600 |
| 143 | `city_market_chowk_frontage_test.gd` | PASS | — | 19.819 |
| 144 | `city_market_chowk_kit_test.gd` | PASS | — | 1.165 |
| 145 | `city_market_chowk_props_test.gd` | PASS | — | 34.566 |
| 146 | `city_pilot_house_walk_test.gd` | PASS | — | 57.479 |
| 147 | `city_practice_car_test.gd` | PASS | — | 15.486 |
| 148 | `city_street_life_test.gd` | PASS | — | 10.221 |
| 149 | `civic_audio_feedback_test.gd` | PASS | — | 18.319 |
| 150 | `civic_mission_parked_bike_test.gd` | PASS | — | 16.187 |
| 151 | `enterable_city_lot_test.gd` | PASS | — | 42.801 |
| 152 | `enterable_door_checkpoint_test.gd` | PASS | — | 9.434 |
| 153 | `enterable_door_reuse_test.gd` | PASS | — | 2.847 |
| 154 | `enterable_venue_kit_walk_test.gd` | PASS | — | 80.704 |
| 155 | `free_roam_parked_bike_site_test.gd` | PASS | — | 10.953 |
| 156 | `game025_dispatch_board_test.gd` | PASS | — | 13.624 |
| 157 | `game025_exploration_progression_test.gd` | PASS | — | 37.731 |
| 158 | `game025_living_city_routines_test.gd` | PASS | — | 5.060 |
| 159 | `game025_neighborhood_exploration_test.gd` | PASS | — | 3.636 |
| 160 | `game_qa_mission_guide_test.gd` | PASS | — | 2.552 |
| 161 | `junction_fix_03_outbound_capacity_test.gd` | PASS | — | 3.203 |
| 162 | `junction_fix_03b_central_release_test.gd` | PASS | — | 3.026 |
| 163 | `map_challenge_01_bends_and_turns_test.gd` | PASS | — | 3.600 |
| 164 | `map_challenge_02_roadworks_detour_test.gd` | PASS | — | 2.646 |
| 165 | `map_ui_03_pan_zoom_navigation_test.gd` | PASS | — | 1.333 |
| 166 | `market_traffic_variants_test.gd` | PASS | — | 1.115 |
| 167 | `market_vehicle_bodies_test.gd` | PASS | — | 5.977 |
| 168 | `master_hud_004_safe_area_test.gd` | PASS | — | 3.018 |
| 169 | `master_int_003_traffic_binding_test.gd` | PASS | — | 5.262 |
| 170 | `menu_ux_test.gd` | PASS | — | 0.796 |
| 171 | `mobile_joystick_layout_test.gd` | PASS | — | 0.651 |
| 172 | `mobile_joystick_test.gd` | PASS | — | 0.813 |
| 173 | `neighborhood_improvements_test.gd` | PASS | — | 0.860 |
| 174 | `neighborhood_service_test.gd` | PASS | — | 0.368 |
| 175 | `neighborhood_unlocks_test.gd` | PASS | — | 6.895 |
| 176 | `outer_intersection_movement_test.gd` | PASS | — | 8.417 |
| 177 | `outer_intersection_restore_test.gd` | PASS | — | 3.549 |
| 178 | `outer_signal_10_four_approach_test.gd` | PASS | — | 2.145 |
| 179 | `p0_free_roam_transaction_test.gd` | PASS | — | 45.979 |
| 180 | `p0_lifecycle_pause_checkpoint_test.gd` | PASS | — | 6.955 |
| 181 | `p0_menu_continue_test.gd` | PASS | — | 10.509 |
| 182 | `p0_stage_recovery_test.gd` | PASS | — | 9.841 |
| 183 | `p1_door_registry_migration_test.gd` | PASS | — | 9.579 |
| 184 | `p1_property_checkpoint_test.gd` | PASS | — | 13.619 |
| 185 | `p1_switch_house_route_continue_test.gd` | PASS | — | 47.029 |
| 186 | `parked_bike_analog_test.gd` | PASS | — | 18.070 |
| 187 | `parked_vehicle_checkpoint_test.gd` | PASS | — | 7.617 |
| 188 | `parking_response_choice_test.gd` | PASS | — | 4.551 |
| 189 | `practice_car_contact_test.gd` | PASS | — | 12.651 |
| 190 | `r13_shelter_access_test.gd` | PASS | — | 56.137 |
| 191 | `riverfront_driving_test.gd` | PASS | — | 18.332 |
| 192 | `riverfront_habits_scene_test.gd` | PASS | — | 7.055 |
| 193 | `riverfront_habits_test.gd` | PASS | — | 1.944 |
| 194 | `riverfront_habits_vehicle_guard_test.gd` | PASS | — | 11.846 |
| 195 | `riverfront_right_of_way_test.gd` | PASS | — | 49.101 |
| 196 | `road_diag_02_stop_diagnostics_test.gd` | PASS | — | 2.114 |
| 197 | `road_fix_01_segmented_sidewalks_test.gd` | PASS | — | 2.901 |
| 198 | `road_footpath_01_crossing_test.gd` | PASS | — | 6.695 |
| 199 | `road_game_01_traffic_marshal_test.gd` | PASS | — | 2.032 |
| 200 | `traffic_fix_06_axis_crossing_release_test.gd` | PASS | — | 1.884 |
| 201 | `traffic_fix_06_pedestrian_entry_window_test.gd` | PASS | — | 1.918 |
| 202 | `traffic_fix_07_cross_fleet_junction_test.gd` | PASS | — | 2.025 |
| 203 | `traffic_fix_08_central_spillback_test.gd` | PASS | — | 2.635 |
| 204 | `traffic_fix_08_incident_detour_test.gd` | PASS | — | 4.965 |
| 205 | `traffic_fix_09_single_approach_rules_test.gd` | PASS | — | 1.643 |
| 206 | `traffic_fix_09_visual_marshal_test.gd` | PASS | — | 1.867 |
| 207 | `traffic_fix_11b_municipal_junction_priority_test.gd` | PASS | — | 1.676 |
| 208 | `traffic_fix_11c_tow_priority_lifecycle_test.gd` | PASS | — | 1.545 |
| 209 | `traffic_fix_11d_wrong_way_follower_release_test.gd` | PASS | — | 1.060 |
| 210 | `traffic_fix_12_head_of_line_test.gd` | PASS | — | 1.322 |
| 211 | `traffic_fix_12_marshal_removal_test.gd` | PASS | — | 1.754 |
| 212 | `traffic_fix_13_actual_movement_label_test.gd` | PASS | — | 0.965 |
| 213 | `traffic_fix_13_post_completion_traffic_test.gd` | PASS | — | 6.067 |
| 214 | `traffic_game_02_manual_signal_test.gd` | PASS | — | 1.557 |
| 215 | `traffic_perf_11a_tow_starvation_test.gd` | PASS | — | 1.610 |
| 216 | `traffic_perf_11e_city_admission_test.gd` | PASS | — | 4.156 |
| 217 | `traffic_trf_001_service_spillback_test.gd` | PASS | — | 2.254 |
| 218 | `traffic_trf_002_permission_test.gd` | PASS | — | 1.333 |
| 219 | `traffic_trf_003_telemetry_test.gd` | PASS | — | 1.447 |
| 220 | `ui_001_calls_responsive_test.gd` | PASS | — | 0.551 |
| 221 | `ui_002_calls_transition_test.gd` | PASS | — | 1.047 |
| 222 | `ui_002_map_transition_test.gd` | PASS | — | 1.459 |
| 223 | `ui_003_modal_reflow_test.gd` | PASS | — | 1.189 |
| 224 | `ui_003_safe_geometry_test.gd` | PASS | — | 1.020 |
| 225 | `ui_hud_01_compact_minimap_test.gd` | PASS | — | 1.195 |
| 226 | `ui_responsive_civic_test.gd` | PASS | — | 0.490 |
| 227 | `veh_art_08_exterior_design_test.gd` | PASS | — | 0.977 |
| 228 | `veh_ride_08_npc_reverse_recovery_test.gd` | PASS | — | 1.165 |
| 229 | `vehicle_actor_safety_test.gd` | PASS | — | 4.113 |
| 230 | `vehicle_motion_feel_test.gd` | PASS | — | 6.131 |
| 231 | `vehicle_pedestrian_recovery_test.gd` | PASS | — | 1.731 |
| 232 | `vehicle_ride_01_bike_test.gd` | PASS | — | 4.392 |
| 233 | `vehicle_ride_01_mobile_actions_test.gd` | PASS | — | 0.809 |
| 234 | `vehicle_ride_02_wheel_roll_axis_test.gd` | PASS | — | 0.962 |
| 235 | `vehicle_ride_03_design_and_safety_test.gd` | PASS | — | 0.906 |
| 236 | `vehicle_ride_04_steering_lean_mount_test.gd` | PASS | — | 1.587 |
| 237 | `vehicle_ride_05a_mount_and_car_clearance_test.gd` | PASS | — | 0.895 |
| 238 | `vehicle_ride_05a_safe_dismount_test.gd` | PASS | — | 0.794 |
| 239 | `vehicle_ride_05a_swept_turn_clearance_test.gd` | PASS | — | 0.777 |
| 240 | `vehicle_ride_05b_rider_grip_binding_test.gd` | PASS | — | 0.822 |
| 241 | `vehicle_ride_05c_front_design_test.gd` | PASS | — | 0.713 |
| 242 | `vehicle_ride_05c_geometry_test.gd` | PASS | — | 0.963 |
| 243 | `vehicle_ride_05c_ground_exit_test.gd` | PASS | — | 1.021 |
| 244 | `vehicle_ride_05d_camera_suspension_test.gd` | PASS | — | 2.546 |
| 245 | `vehicle_ride_05d_character_reverse_test.gd` | PASS | — | 0.907 |
| 246 | `vehicle_ride_05d_crash_reverse_test.gd` | PASS | — | 1.697 |
| 247 | `vehicle_ride_05d_pedestrian_crash_reverse_test.gd` | PASS | — | 1.161 |
| 248 | `vehicle_ride_05d_remount_cycle_test.gd` | PASS | — | 1.198 |
| 249 | `vehicle_ride_05d_reverse_travel_test.gd` | PASS | — | 2.150 |
| 250 | `vehicle_ride_05d_unnamed_ground_remount_test.gd` | PASS | — | 0.867 |
| 251 | `vehicle_ride_06_mount_walk_remount_continuity_test.gd` | PASS | — | 3.731 |
| 252 | `vehicle_ride_07_impact_contact_stress_test.gd` | PASS | — | 1.696 |
| 253 | `vehicle_ride_07_sustained_grip_stability_test.gd` | PASS | — | 1.533 |
| 254 | `vehicle_visuals_test.gd` | PASS | — | 1.111 |
| 255 | `volunteer_progression_test.gd` | PASS | — | 1.496 |
| 256 | `world_001a_network_compatibility_test.gd` | PASS | — | 1.592 |
| 257 | `world_001b_organic_pilot_test.gd` | PASS | — | 2.574 |
| 258 | `world_001c_priority_junction_test.gd` | PASS | — | 1.206 |
| 259 | `world_001c_responder_yield_test.gd` | PASS | — | 1.530 |
| 260 | `world_001d_neighborhood_identity_test.gd` | PASS | — | 1.867 |
| 261 | `world_001e_map_parity_test.gd` | PASS | — | 1.053 |
| 262 | `world_001f_save_contract_test.gd` | PASS | — | 1.920 |
| 263 | `world_002a_block_layout_test.gd` | PASS | — | 2.354 |
| 264 | `world_002b_public_spaces_test.gd` | PASS | — | 3.419 |
| 265 | `world_002c2_connected_streets_test.gd` | PASS | — | 4.867 |
| 266 | `world_002c_organic_roads_test.gd` | PASS | — | 3.195 |
| 267 | `world_002d_junction_integration_test.gd` | PASS | — | 0.960 |
| 268 | `world_002d_road_surface_test.gd` | PASS | — | 1.549 |
| 269 | `world_003a_facade_test.gd` | PASS | — | 1.549 |
| 270 | `world_003b_north_yard_test.gd` | PASS | — | 2.375 |
| 271 | `world_003c_car_shell_test.gd` | PASS | — | 0.742 |
| 272 | `world_004_traffic_hierarchy_test.gd` | PASS | — | 5.602 |
| 273 | `world_004b_northwest_spacing_test.gd` | PASS | — | 8.111 |
| 274 | `world_005_south_riverfront_test.gd` | PASS | — | 11.824 |
| 275 | `wrong_way_tow_service_priority_test.gd` | PASS | — | 0.869 |
