# Civic Chaos — immutable integrated host diagnostic (dcdc4b7)

**Reference:** `dcdc4b7a8b245e03a15051fc70cc5755b140a52d` (tree `72cdd783802e6bd99c3c7d0247735c474abd0aad`), review/enterable-city.  
**Engine:** cloud Godot 4.8 stable official 6b1d9928d, headless; **not** repository-pinned Godot 4.7.2.  
**Result:** **251/265 PASS; 14 FAIL; 0 timeouts.** All four exact replay groups and deliberate negative path passed. Import returned 0 with no engine error. This is a nonqualifying diagnostic snapshot, **NO-GO for release**, not a newer revision's full suite, no APK, no CI, no physical render/device or user save verification.

## Reproducibility and evidence

- 570/570 relevant first-party game/source/test/tool/resource blobs matched the reference's Git blob SHA before import, including all original GLB assets. Canonical runner inventory: 265 expected and 265 completed, missing 0. Official static resource preflight: 415 files / 981 references / 115 global classes / 0 issues.
- Actual Godot tests executed using official Python runner's import/run/strict-marker/replay/negative helpers. Two bounded workers, 180s per fixture, each fixture has separate disposable XDG user-data/config/cache; no real user saves. Four replays used the same corresponding isolated fixture profile. Engine errors, nonzero exit, timeout and incorrect markers do not pass.
- Raw fixture diagnostic JSON SHA256: `cd85d49e6697a7f6b8f931955222043e444eb3168398c396f8f9fd2ea238bddc`; exact pre-import blob manifest SHA256: `28bec74b062ede0fd00785a736e93e1ac32fb0a35307bbd242ad4573cef73e8d`. The complete raw report and per-fixture logs remain immutable in the isolated cloud workspace. Sum of first invocation durations 1485.6 seconds (not wall clock; two workers; replay/import durations excluded).
- Post-run differences limited to nine engine-rewritten `.glb.import` descriptors, listed below; **no gameplay, test, Python runner or original binary asset changed**. This is an additional reason not to present the 4.8 result as a clean pinned gate.

## The original 14 failures and separately checked follow-ups

The raw result remains 251/265. Subsequent targeted candidate checks do not retroactively make it 265/265, and a newer exact integrated suite still must run.

| Frozen fixture | Evidence-based disposition |
|---|---|
| `car_art_05f_motion_mirrors_test.gd` | Cloud renderer/readback unavailable: minimal standalone MultiMesh set two distinct transforms but both read back as identity, buffer size 0; original exact test same 0/20. No test/source waiver; actual rendered/pinned validation OPEN. |
| `game025_exploration_progression_test.gd` | Historical 4-count plus real recognition regression >4. Separate pure model + stronger 8-landmark/legacy/receipt fixture PASS (be702c05). |
| `game025_neighborhood_exploration_test.gd` | Documented 8 discovery zones, two north pedestrian-only and actual road-to-foot handoffs. Corrected test-only actual PASS. |
| `map_challenge_01_bends_and_turns_test.gd` | Documented west/east organic curves, NE connector and NW migrated challenge geometry. Exact original/current route invariants preserved, corrected test-only actual PASS. |
| `map_ui_03_pan_zoom_navigation_test.gd` | Documented full overview expanded to north/south, current projection and controls; old helper checks retained. Corrected test-only actual PASS. |
| `neighborhood_unlocks_test.gd` | Real lifecycle idempotent restore regression after occupied achieved prop/actor placement recheck. Lifecycle worker corrected and strengthened actual candidate PASS; current combined publication separate. |
| `road_diag_02_stop_diagnostics_test.gd` | Original constructed inactive car, not genuine configured legal route; physics worker corrected exact actual active/blocked/release test PASS, separate publication. |
| `ui_hud_01_compact_minimap_test.gd` | Superseded live legacy helper by UI003/MASTER-HUD004 SafeLayout; preserved old static check plus actual current safe-area/exclusions. Corrected test-only actual PASS. |
| `vehicle_ride_05d_unnamed_ground_remount_test.gd` | Old direct probe didn't exclude exact own parked-bike RID following physical solid taxonomy; strengthened negative no-exclusion plus real target-only mount and nonexempt car test PASS, separate publication. |
| `world_001b_organic_pilot_test.gd` | Documented expanded 90 IDs and actual live Give Way signs at west T, retained curve asphalt/collision/old continuation. Corrected test-only actual PASS. |
| `world_001e_map_parity_test.gd` | Documented expanded 45 roads, original 42 +3 and exact 90 directed IDs. All actual curve/map assertions retained; corrected test-only actual PASS. |
| `world_001f_save_contract_test.gd` | Documented original 84 ID prefix plus six south IDs; legacy schema/route/stage/abort invalid record checks unchanged. Corrected test-only actual PASS. |
| `world_002b_public_spaces_test.gd` | Documented 45 roads/90 IDs; no plaza collision/clearance, original identities, new lane safety waived. Corrected test-only actual PASS. |
| `world_003a_facade_test.gd` | EC01 one bespoke enterable home replaces old solid shell; 18 standard facades retain colliders/axis normals/material geometry; residential roofs analytically add exactly two slope normals. Corrected test-only actual PASS. |

## Exact completed fixture results

Durations are diagnostic process seconds on the shared cloud host, not FPS or device performance. “PASS” requires exact marker, exit 0 and no engine error. Replay status is the actual second-run state comparison where applicable.

| Fixture | Raw result | Exit | Timeout | Seconds | Replay |
|---|---:|---:|---:|---:|---|
| `smoke_test.gd` | PASS | 0 | NO | 4.998 | — |
| `determinism_test.gd` | PASS | 0 | NO | 0.931 | PASS |
| `player_controller_test.gd` | PASS | 0 | NO | 1.202 | — |
| `lifecycle_test.gd` | PASS | 0 | NO | 1.192 | — |
| `lane_graph_test.gd` | PASS | 0 | NO | 0.919 | — |
| `lane_routing_test.gd` | PASS | 0 | NO | 0.621 | — |
| `junction_test.gd` | PASS | 0 | NO | 1.529 | — |
| `vehicle_agent_test.gd` | PASS | 0 | NO | 0.940 | — |
| `car_following_test.gd` | PASS | 0 | NO | 0.895 | — |
| `signal_phases_test.gd` | PASS | 0 | NO | 0.694 | — |
| `intersection_reservations_test.gd` | PASS | 0 | NO | 1.038 | — |
| `traffic_spawner_test.gd` | PASS | 0 | NO | 32.579 | — |
| `npc_personality_test.gd` | PASS | 0 | NO | 0.783 | — |
| `vehicle_behavior_test.gd` | PASS | 0 | NO | 1.499 | — |
| `pedestrian_navigation_test.gd` | PASS | 0 | NO | 0.800 | — |
| `social_influence_test.gd` | PASS | 0 | NO | 0.472 | — |
| `ai_lod_scheduler_test.gd` | PASS | 0 | NO | 0.985 | — |
| `incident_lifecycle_test.gd` | PASS | 0 | NO | 0.581 | — |
| `wrong_way_scenario_test.gd` | PASS | 0 | NO | 0.742 | — |
| `parking_capacity_test.gd` | PASS | 0 | NO | 0.754 | — |
| `deadlock_detector_test.gd` | PASS | 0 | NO | 1.091 | — |
| `deadlock_recovery_test.gd` | PASS | 0 | NO | 1.297 | — |
| `mission_framework_test.gd` | PASS | 0 | NO | 0.575 | — |
| `city_metrics_test.gd` | PASS | 0 | NO | 0.641 | — |
| `player_civic_interactions_test.gd` | PASS | 0 | NO | 0.576 | — |
| `wrong_way_mission_test.gd` | PASS | 0 | NO | 1.279 | PASS |
| `event_director_test.gd` | PASS | 0 | NO | 0.792 | — |
| `neighborhood_test.gd` | PASS | 0 | NO | 1.958 | — |
| `civic_hud_test.gd` | PASS | 0 | NO | 1.103 | — |
| `agent_feedback_test.gd` | PASS | 0 | NO | 0.617 | — |
| `debug_telemetry_test.gd` | PASS | 0 | NO | 1.166 | — |
| `touch_controls_test.gd` | PASS | 0 | NO | 0.886 | — |
| `graphics_lod_test.gd` | PASS | 0 | NO | 1.155 | — |
| `traffic_budget_test.gd` | PASS | 0 | NO | 0.989 | PASS |
| `traffic_stop_line_test.gd` | PASS | 0 | NO | 0.609 | — |
| `traffic_braking_test.gd` | PASS | 0 | NO | 0.958 | — |
| `world_collision_test.gd` | PASS | 0 | NO | 2.766 | — |
| `pedestrian_collision_test.gd` | PASS | 0 | NO | 7.117 | — |
| `vehicle_obstacle_test.gd` | PASS | 0 | NO | 4.822 | — |
| `city_traffic_test.gd` | PASS | 0 | NO | 1.587 | — |
| `surface_player_test.gd` | PASS | 0 | NO | 3.532 | — |
| `player_pedestrian_contact_test.gd` | PASS | 0 | NO | 4.740 | — |
| `player_vehicle_contact_test.gd` | PASS | 0 | NO | 5.497 | — |
| `player_safe_restore_test.gd` | PASS | 0 | NO | 1.817 | — |
| `pedestrian_crowd_avoidance_test.gd` | PASS | 0 | NO | 16.112 | — |
| `pedestrian_spawn_separation_test.gd` | PASS | 0 | NO | 7.136 | — |
| `building_distance_lod_test.gd` | PASS | 0 | NO | 1.684 | — |
| `city_signal_stop_line_test.gd` | PASS | 0 | NO | 1.104 | — |
| `vehicle_world_obstacle_test.gd` | PASS | 0 | NO | 3.286 | — |
| `vehicle_spawn_occupancy_test.gd` | PASS | 0 | NO | 1.346 | — |
| `gameplay_session_test.gd` | PASS | 0 | NO | 3.241 | — |
| `two_way_lane_separation_test.gd` | PASS | 0 | NO | 1.111 | — |
| `pedestrian_crossing_recovery_test.gd` | PASS | 0 | NO | 1.492 | — |
| `gameplay_persistence_test.gd` | PASS | 0 | NO | 3.430 | — |
| `gameplay_incident_card_test.gd` | PASS | 0 | NO | 3.120 | — |
| `wrong_way_live_mission_test.gd` | PASS | 0 | NO | 16.878 | — |
| `wrong_way_report_post_test.gd` | PASS | 0 | NO | 0.869 | — |
| `authorized_tow_route_test.gd` | PASS | 0 | NO | 1.688 | — |
| `authorized_tow_obstacle_test.gd` | PASS | 0 | NO | 3.950 | — |
| `wrong_way_checkpoint_test.gd` | PASS | 0 | NO | 19.878 | — |
| `mission_guide_test.gd` | PASS | 0 | NO | 0.840 | — |
| `mission_guidance_flow_test.gd` | PASS | 0 | NO | 5.069 | — |
| `illegal_parking_live_test.gd` | PASS | 0 | NO | 25.144 | — |
| `illegal_parking_obstacle_test.gd` | PASS | 0 | NO | 11.593 | — |
| `parking_owner_card_test.gd` | PASS | 0 | NO | 1.541 | — |
| `parking_checkpoint_test.gd` | PASS | 0 | NO | 20.788 | — |
| `multi_incident_checkpoint_test.gd` | PASS | 0 | NO | 40.217 | — |
| `save_resilience_test.gd` | PASS | 0 | NO | 2.699 | — |
| `checkpoint_transaction_test.gd` | PASS | 0 | NO | 1.212 | — |
| `save_generation_consistency_test.gd` | PASS | 0 | NO | 1.996 | — |
| `world_traffic_checkpoint_test.gd` | PASS | 0 | NO | 2.517 | — |
| `world_junction_checkpoint_test.gd` | PASS | 0 | NO | 3.868 | — |
| `world_pedestrian_checkpoint_test.gd` | PASS | 0 | NO | 2.733 | — |
| `world_transaction_rollback_test.gd` | PASS | 0 | NO | 5.528 | — |
| `traffic_transaction_stress_test.gd` | PASS | 0 | NO | 4.663 | — |
| `market_cleanup_live_test.gd` | PASS | 0 | NO | 3.668 | — |
| `market_cleanup_checkpoint_test.gd` | PASS | 0 | NO | 4.000 | — |
| `market_cleanup_card_test.gd` | PASS | 0 | NO | 0.775 | — |
| `district_campaign_unlock_test.gd` | PASS | 0 | NO | 0.616 | — |
| `district_finale_ui_test.gd` | PASS | 0 | NO | 0.951 | — |
| `district_finale_checkpoint_test.gd` | PASS | 0 | NO | 0.954 | — |
| `free_roam_director_checkpoint_test.gd` | PASS | 0 | NO | 0.715 | — |
| `free_roam_live_events_test.gd` | PASS | 0 | NO | 3.086 | — |
| `free_roam_event_restart_test.gd` | PASS | 0 | NO | 1.331 | — |
| `free_roam_card_test.gd` | PASS | 0 | NO | 0.881 | — |
| `free_roam_expiry_test.gd` | PASS | 0 | NO | 13.193 | — |
| `free_roam_dynamic_locations_test.gd` | PASS | 0 | NO | 9.801 | — |
| `free_roam_npc_reactions_test.gd` | PASS | 0 | NO | 2.050 | — |
| `free_roam_legacy_migration_test.gd` | PASS | 0 | NO | 1.098 | — |
| `npc_utility_test.gd` | PASS | 0 | NO | 0.434 | — |
| `npc_personality_contract_test.gd` | PASS | 0 | NO | 0.653 | — |
| `vehicle_scene_contract_test.gd` | PASS | 0 | NO | 0.721 | — |
| `vehicle_feedback_optional_test.gd` | PASS | 0 | NO | 0.771 | — |
| `traffic_checkpoint_invariants_test.gd` | PASS | 0 | NO | 1.197 | — |
| `traffic_reconfigure_atomicity_test.gd` | PASS | 0 | NO | 1.041 | — |
| `checkpoint_record_shapes_test.gd` | PASS | 0 | NO | 2.164 | — |
| `checkpoint_load_queue_test.gd` | PASS | 0 | NO | 2.141 | — |
| `checkpoint_orphaned_records_test.gd` | PASS | 0 | NO | 1.954 | — |
| `player_checkpoint_atomicity_test.gd` | PASS | 0 | NO | 0.538 | — |
| `npc_decision_stability_test.gd` | PASS | 0 | NO | 0.899 | PASS |
| `touch_layout_test.gd` | PASS | 0 | NO | 0.335 | — |
| `performance_capture_test.gd` | PASS | 0 | NO | 0.960 | — |
| `city_road_alignment_test.gd` | PASS | 0 | NO | 1.693 | — |
| `outer_intersection_priority_test.gd` | PASS | 0 | NO | 1.413 | — |
| `aud3_character_visual_upgrade_test.gd` | PASS | 0 | NO | 1.231 | — |
| `aud3_city_map_routes_test.gd` | PASS | 0 | NO | 1.395 | — |
| `aud3_city_map_test.gd` | PASS | 0 | NO | 1.045 | — |
| `aud3_cleanup_e_interaction_test.gd` | PASS | 0 | NO | 1.213 | — |
| `aud3_mobile_input_lifecycle_test.gd` | PASS | 0 | NO | 1.230 | — |
| `aud3_responsive_touch_recovery_test.gd` | PASS | 0 | NO | 1.318 | — |
| `aud3_road_marker_clearance_test.gd` | PASS | 0 | NO | 4.114 | — |
| `aud3_secondary_road_clearance_test.gd` | PASS | 0 | NO | 2.436 | — |
| `aud3_wrong_way_signal_recovery_test.gd` | PASS | 0 | NO | 1.950 | — |
| `aud3_wrong_way_tow_gridlock_recovery_test.gd` | PASS | 0 | NO | 19.721 | — |
| `calls_01_accept_gps_test.gd` | PASS | 0 | NO | 1.163 | — |
| `calls_01_live_feed_test.gd` | PASS | 0 | NO | 0.737 | — |
| `calls_02_response_vehicle_test.gd` | PASS | 0 | NO | 2.466 | — |
| `calls_02_service_ui_test.gd` | PASS | 0 | NO | 1.738 | — |
| `calls_02b_gridlock_recovery_test.gd` | PASS | 0 | NO | 5.032 | — |
| `calls_02b_roadside_stop_test.gd` | PASS | 0 | NO | 2.945 | — |
| `calls_02c_lifecycle_test.gd` | PASS | 0 | NO | 4.520 | — |
| `calls_02d_directed_route_test.gd` | PASS | 0 | NO | 3.902 | — |
| `calls_02d_traffic_lifecycle_test.gd` | PASS | 0 | NO | 5.629 | — |
| `calls_game_002_lane_progress_test.gd` | PASS | 0 | NO | 4.706 | — |
| `calls_game_002_lane_route_test.gd` | PASS | 0 | NO | 5.190 | — |
| `car_art_04a_jump_clearance_test.gd` | PASS | 0 | NO | 7.392 | — |
| `car_art_04a_side_contact_test.gd` | PASS | 0 | NO | 6.033 | — |
| `car_art_04bc_visual_test.gd` | PASS | 0 | NO | 11.589 | — |
| `car_art_04d_materials_test.gd` | PASS | 0 | NO | 11.809 | — |
| `car_art_04e_airborne_guard_test.gd` | PASS | 0 | NO | 2.933 | — |
| `car_art_05_driver_cabin_test.gd` | PASS | 0 | NO | 2.296 | — |
| `car_art_05b_cabin_polish_test.gd` | PASS | 0 | NO | 2.526 | — |
| `car_art_05c_exterior_test.gd` | PASS | 0 | NO | 2.832 | — |
| `car_art_05d_driver_variants_test.gd` | PASS | 0 | NO | 1.828 | — |
| `car_art_05e_mobile_lod_test.gd` | PASS | 0 | NO | 2.244 | — |
| `car_art_05f_motion_mirrors_test.gd` | FAIL | 1 | NO | 0.786 | — |
| `car_character_clearance_test.gd` | PASS | 0 | NO | 1.644 | — |
| `car_safe_04_checkpoint_test.gd` | PASS | 0 | NO | 1.919 | — |
| `car_safe_05_backpressure_test.gd` | PASS | 0 | NO | 1.517 | — |
| `city_access_walk_test.gd` | PASS | 0 | NO | 48.450 | — |
| `city_block_infill_test.gd` | PASS | 0 | NO | 2.699 | — |
| `city_market_chowk_frontage_test.gd` | PASS | 0 | NO | 24.144 | — |
| `city_market_chowk_kit_test.gd` | PASS | 0 | NO | 0.708 | — |
| `city_market_chowk_props_test.gd` | PASS | 0 | NO | 34.680 | — |
| `city_pilot_house_walk_test.gd` | PASS | 0 | NO | 55.924 | — |
| `city_practice_car_test.gd` | PASS | 0 | NO | 15.389 | — |
| `city_street_life_test.gd` | PASS | 0 | NO | 11.832 | — |
| `civic_mission_parked_bike_test.gd` | PASS | 0 | NO | 14.858 | — |
| `enterable_door_reuse_test.gd` | PASS | 0 | NO | 2.347 | — |
| `enterable_venue_kit_walk_test.gd` | PASS | 0 | NO | 117.260 | — |
| `free_roam_parked_bike_site_test.gd` | PASS | 0 | NO | 5.648 | — |
| `game025_dispatch_board_test.gd` | PASS | 0 | NO | 13.522 | — |
| `game025_exploration_progression_test.gd` | FAIL | 1 | NO | 14.287 | — |
| `game025_living_city_routines_test.gd` | PASS | 0 | NO | 13.635 | — |
| `game025_neighborhood_exploration_test.gd` | FAIL | 1 | NO | 22.542 | — |
| `game_qa_mission_guide_test.gd` | PASS | 0 | NO | 31.044 | — |
| `junction_fix_03_outbound_capacity_test.gd` | PASS | 0 | NO | 9.095 | — |
| `junction_fix_03b_central_release_test.gd` | PASS | 0 | NO | 2.536 | — |
| `map_challenge_01_bends_and_turns_test.gd` | FAIL | 1 | NO | 5.569 | — |
| `map_challenge_02_roadworks_detour_test.gd` | PASS | 0 | NO | 6.560 | — |
| `map_ui_03_pan_zoom_navigation_test.gd` | FAIL | 1 | NO | 5.293 | — |
| `market_traffic_variants_test.gd` | PASS | 0 | NO | 2.947 | — |
| `market_vehicle_bodies_test.gd` | PASS | 0 | NO | 17.259 | — |
| `master_hud_004_safe_area_test.gd` | PASS | 0 | NO | 12.519 | — |
| `master_int_003_traffic_binding_test.gd` | PASS | 0 | NO | 8.990 | — |
| `menu_ux_test.gd` | PASS | 0 | NO | 2.792 | — |
| `mobile_joystick_layout_test.gd` | PASS | 0 | NO | 0.956 | — |
| `mobile_joystick_test.gd` | PASS | 0 | NO | 1.094 | — |
| `neighborhood_improvements_test.gd` | PASS | 0 | NO | 0.584 | — |
| `neighborhood_service_test.gd` | PASS | 0 | NO | 0.721 | — |
| `neighborhood_unlocks_test.gd` | FAIL | 1 | NO | 5.851 | — |
| `outer_intersection_movement_test.gd` | PASS | 0 | NO | 6.641 | — |
| `outer_intersection_restore_test.gd` | PASS | 0 | NO | 2.082 | — |
| `outer_signal_10_four_approach_test.gd` | PASS | 0 | NO | 2.907 | — |
| `p0_free_roam_transaction_test.gd` | PASS | 0 | NO | 46.426 | — |
| `p0_lifecycle_pause_checkpoint_test.gd` | PASS | 0 | NO | 7.230 | — |
| `p0_menu_continue_test.gd` | PASS | 0 | NO | 8.780 | — |
| `p0_stage_recovery_test.gd` | PASS | 0 | NO | 7.916 | — |
| `parked_bike_analog_test.gd` | PASS | 0 | NO | 18.200 | — |
| `parking_response_choice_test.gd` | PASS | 0 | NO | 4.344 | — |
| `practice_car_contact_test.gd` | PASS | 0 | NO | 12.246 | — |
| `riverfront_driving_test.gd` | PASS | 0 | NO | 18.409 | — |
| `riverfront_habits_scene_test.gd` | PASS | 0 | NO | 6.212 | — |
| `riverfront_habits_test.gd` | PASS | 0 | NO | 1.055 | — |
| `riverfront_right_of_way_test.gd` | PASS | 0 | NO | 76.090 | — |
| `road_diag_02_stop_diagnostics_test.gd` | FAIL | 1 | NO | 1.508 | — |
| `road_fix_01_segmented_sidewalks_test.gd` | PASS | 0 | NO | 1.826 | — |
| `road_footpath_01_crossing_test.gd` | PASS | 0 | NO | 4.770 | — |
| `road_game_01_traffic_marshal_test.gd` | PASS | 0 | NO | 5.343 | — |
| `traffic_fix_06_axis_crossing_release_test.gd` | PASS | 0 | NO | 3.587 | — |
| `traffic_fix_06_pedestrian_entry_window_test.gd` | PASS | 0 | NO | 1.862 | — |
| `traffic_fix_07_cross_fleet_junction_test.gd` | PASS | 0 | NO | 1.708 | — |
| `traffic_fix_08_central_spillback_test.gd` | PASS | 0 | NO | 2.617 | — |
| `traffic_fix_08_incident_detour_test.gd` | PASS | 0 | NO | 5.995 | — |
| `traffic_fix_09_single_approach_rules_test.gd` | PASS | 0 | NO | 2.775 | — |
| `traffic_fix_09_visual_marshal_test.gd` | PASS | 0 | NO | 2.494 | — |
| `traffic_fix_11b_municipal_junction_priority_test.gd` | PASS | 0 | NO | 2.091 | — |
| `traffic_fix_11c_tow_priority_lifecycle_test.gd` | PASS | 0 | NO | 2.728 | — |
| `traffic_fix_11d_wrong_way_follower_release_test.gd` | PASS | 0 | NO | 4.127 | — |
| `traffic_fix_12_head_of_line_test.gd` | PASS | 0 | NO | 23.102 | — |
| `traffic_fix_12_marshal_removal_test.gd` | PASS | 0 | NO | 6.435 | — |
| `traffic_fix_13_actual_movement_label_test.gd` | PASS | 0 | NO | 1.444 | — |
| `traffic_fix_13_post_completion_traffic_test.gd` | PASS | 0 | NO | 7.508 | — |
| `traffic_game_02_manual_signal_test.gd` | PASS | 0 | NO | 3.332 | — |
| `traffic_perf_11a_tow_starvation_test.gd` | PASS | 0 | NO | 2.728 | — |
| `traffic_perf_11e_city_admission_test.gd` | PASS | 0 | NO | 4.733 | — |
| `traffic_trf_001_service_spillback_test.gd` | PASS | 0 | NO | 2.209 | — |
| `traffic_trf_002_permission_test.gd` | PASS | 0 | NO | 1.751 | — |
| `traffic_trf_003_telemetry_test.gd` | PASS | 0 | NO | 1.223 | — |
| `ui_001_calls_responsive_test.gd` | PASS | 0 | NO | 0.733 | — |
| `ui_002_calls_transition_test.gd` | PASS | 0 | NO | 0.590 | — |
| `ui_002_map_transition_test.gd` | PASS | 0 | NO | 2.447 | — |
| `ui_003_modal_reflow_test.gd` | PASS | 0 | NO | 2.457 | — |
| `ui_003_safe_geometry_test.gd` | PASS | 0 | NO | 0.732 | — |
| `ui_hud_01_compact_minimap_test.gd` | FAIL | 1 | NO | 1.971 | — |
| `ui_responsive_civic_test.gd` | PASS | 0 | NO | 1.232 | — |
| `veh_art_08_exterior_design_test.gd` | PASS | 0 | NO | 1.128 | — |
| `veh_ride_08_npc_reverse_recovery_test.gd` | PASS | 0 | NO | 1.282 | — |
| `vehicle_actor_safety_test.gd` | PASS | 0 | NO | 4.397 | — |
| `vehicle_motion_feel_test.gd` | PASS | 0 | NO | 6.626 | — |
| `vehicle_pedestrian_recovery_test.gd` | PASS | 0 | NO | 2.439 | — |
| `vehicle_ride_01_bike_test.gd` | PASS | 0 | NO | 4.890 | — |
| `vehicle_ride_01_mobile_actions_test.gd` | PASS | 0 | NO | 1.488 | — |
| `vehicle_ride_02_wheel_roll_axis_test.gd` | PASS | 0 | NO | 1.390 | — |
| `vehicle_ride_03_design_and_safety_test.gd` | PASS | 0 | NO | 1.454 | — |
| `vehicle_ride_04_steering_lean_mount_test.gd` | PASS | 0 | NO | 1.086 | — |
| `vehicle_ride_05a_mount_and_car_clearance_test.gd` | PASS | 0 | NO | 0.736 | — |
| `vehicle_ride_05a_safe_dismount_test.gd` | PASS | 0 | NO | 0.782 | — |
| `vehicle_ride_05a_swept_turn_clearance_test.gd` | PASS | 0 | NO | 0.661 | — |
| `vehicle_ride_05b_rider_grip_binding_test.gd` | PASS | 0 | NO | 0.680 | — |
| `vehicle_ride_05c_front_design_test.gd` | PASS | 0 | NO | 0.457 | — |
| `vehicle_ride_05c_geometry_test.gd` | PASS | 0 | NO | 0.719 | — |
| `vehicle_ride_05c_ground_exit_test.gd` | PASS | 0 | NO | 1.193 | — |
| `vehicle_ride_05d_camera_suspension_test.gd` | PASS | 0 | NO | 2.709 | — |
| `vehicle_ride_05d_character_reverse_test.gd` | PASS | 0 | NO | 1.323 | — |
| `vehicle_ride_05d_crash_reverse_test.gd` | PASS | 0 | NO | 1.267 | — |
| `vehicle_ride_05d_pedestrian_crash_reverse_test.gd` | PASS | 0 | NO | 0.836 | — |
| `vehicle_ride_05d_remount_cycle_test.gd` | PASS | 0 | NO | 0.625 | — |
| `vehicle_ride_05d_reverse_travel_test.gd` | PASS | 0 | NO | 2.399 | — |
| `vehicle_ride_05d_unnamed_ground_remount_test.gd` | FAIL | 1 | NO | 0.672 | — |
| `vehicle_ride_06_mount_walk_remount_continuity_test.gd` | PASS | 0 | NO | 5.663 | — |
| `vehicle_ride_07_impact_contact_stress_test.gd` | PASS | 0 | NO | 4.224 | — |
| `vehicle_ride_07_sustained_grip_stability_test.gd` | PASS | 0 | NO | 2.228 | — |
| `vehicle_visuals_test.gd` | PASS | 0 | NO | 2.304 | — |
| `volunteer_progression_test.gd` | PASS | 0 | NO | 2.049 | — |
| `world_001a_network_compatibility_test.gd` | PASS | 0 | NO | 3.848 | — |
| `world_001b_organic_pilot_test.gd` | FAIL | 1 | NO | 3.989 | — |
| `world_001c_priority_junction_test.gd` | PASS | 0 | NO | 2.337 | — |
| `world_001c_responder_yield_test.gd` | PASS | 0 | NO | 1.437 | — |
| `world_001d_neighborhood_identity_test.gd` | PASS | 0 | NO | 3.575 | — |
| `world_001e_map_parity_test.gd` | FAIL | 1 | NO | 2.570 | — |
| `world_001f_save_contract_test.gd` | FAIL | 1 | NO | 3.066 | — |
| `world_002a_block_layout_test.gd` | PASS | 0 | NO | 3.855 | — |
| `world_002b_public_spaces_test.gd` | FAIL | 1 | NO | 6.400 | — |
| `world_002c2_connected_streets_test.gd` | PASS | 0 | NO | 8.487 | — |
| `world_002c_organic_roads_test.gd` | PASS | 0 | NO | 4.627 | — |
| `world_002d_junction_integration_test.gd` | PASS | 0 | NO | 1.782 | — |
| `world_002d_road_surface_test.gd` | PASS | 0 | NO | 3.503 | — |
| `world_003a_facade_test.gd` | FAIL | 1 | NO | 3.737 | — |
| `world_003b_north_yard_test.gd` | PASS | 0 | NO | 3.216 | — |
| `world_003c_car_shell_test.gd` | PASS | 0 | NO | 1.991 | — |
| `world_004_traffic_hierarchy_test.gd` | PASS | 0 | NO | 4.567 | — |
| `world_004b_northwest_spacing_test.gd` | PASS | 0 | NO | 5.625 | — |
| `world_005_south_riverfront_test.gd` | PASS | 0 | NO | 9.896 | — |
| `wrong_way_tow_service_priority_test.gd` | PASS | 0 | NO | 1.536 | — |

## Import metadata changes in isolated Godot 4.8 diagnostic

- `assets/city/market_chowk/frontage/shuttered_shopfront.glb.import` (engine import descriptor only)
- `assets/city/market_chowk/frontage/storefront_sign.glb.import` (engine import descriptor only)
- `assets/city/market_chowk/market/mango_crate.glb.import` (engine import descriptor only)
- `assets/city/market_chowk/market/produce_stall.glb.import` (engine import descriptor only)
- `assets/city/market_chowk/pavement/accessible_curb_ramp.glb.import` (engine import descriptor only)
- `assets/city/market_chowk/pavement/folding_market_signboard.glb.import` (engine import descriptor only)
- `assets/city/market_chowk/pavement/street_bench.glb.import` (engine import descriptor only)
- `assets/city/market_chowk/street/dual_stream_litter_station.glb.import` (engine import descriptor only)
- `assets/city/market_chowk/street/market_chowk_bus_shelter.glb.import` (engine import descriptor only)

## Remaining explicit gates

Run the standard repository-pinned Godot 4.7.2 clean checkout verification with exact current branch and current full fixture list; actual rendered MultiMesh readback, desktop/Android controls and 30-minute profile as specified in the main tracker. Never infer physical-device acceptance or release approval from this snapshot.
