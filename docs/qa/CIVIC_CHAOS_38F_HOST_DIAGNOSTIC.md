# Civic Chaos — exact integrated diagnostic and later targeted evidence

**Full reference:** `38f66c19d9be3adc307dd4a30e0293539b52e337` (tree `ee63675b931554eb2b2cab677ee643985fb83f24`), review/enterable-city.  
**Engine:** Godot 4.8 stable official 6b1d9928d, cloud headless; **not** repository-pinned Godot 4.7.2.  
**Full result:** **269/270 PASS, 1 FAIL, 0 timeouts.** Four required deterministic replay pairs PASS, intentional negative PASS, actual import exit0 with no engine errors. The sole failure is CAR-ART-05F MultiMesh readback under unavailable headless renderer (not an assertion waiver, not a real device/render pass). **NO-GO for production release** until pinned clean-source and actual rendered/device acceptance.

## 1. Exact full source QA

- 579/579 relevant source/test/tool/resource/asset blobs matched Git reference before import; full inventory 270, completed 270, missing 0. Official static preflight 422 sources / 1010 refs / 117 classes / 0 issues.
- Actual Godot import, official strict runner run/test/replay/negative helpers, two bounded workers, 180s process limit; synthetic separate XDG user-data/config/cache for each fixture. No user saves contacted or used.
- Raw full JSON SHA256 `ee51ca70be3f36046bcb02699b30ea2916f80b18232f6f00e522ce8474c86640`; pre-import source manifest SHA256 `a986f44a49e855409ca103fb6354d1d473ce4eb11244a0d86a5bf4677c89360b`. Sum first invocation durations 1512.267s (not wall-clock or FPS; excludes separate import and replay calls). All per-fixture actual logs remain in isolated QA evidence. Post-run source differences were solely nine engine import descriptor rewrites, no gameplay/test/runner or original binary asset change.
- Four actual identical replay-state groups: determinism, wrong-way mission, traffic budget and NPC decision stability. Deliberate Godot failure returned expected negative result.
- Earlier frozen [dcdc diagnostic](CIVIC_CHAOS_DCDC_HOST_DIAGNOSTIC.md) remains 251/265 raw result. All 13 previous non-renderer failures passed again in this full current reference, including lifecycle restore and recognition product fixes and documented historical fixture corrections. Physical rendered acceptance not inferred.

### Sole raw failure — CAR-ART-05F

Exact test `car_art_05f_motion_mirrors_test.gd` returned1 at its original MultiMesh spoke transform check (0/20 changed, max shift0). Source already caches rest transforms and rotates accepted travel. Independent standalone one-instance Godot4.8 headless probe used two distinct nonidentity transforms; both `get_instance_transform(0)` read identity, `buffer.size()==0`. Exact original pre-improvement visual test failed identically. This proves the cloud headless readback is unavailable, not that visual wheel spokes pass. No test or source weakened. Actual pinned 4.7.2 and rendered readback must be checked with a real graphics backend.

## 2. Exact completed full fixture results

| Fixture | Raw result | Exit | Timeout | Seconds | Replay |
|---|---:|---:|---:|---:|---|
| `smoke_test.gd` | PASS | 0 | NO | 7.367 | — |
| `determinism_test.gd` | PASS | 0 | NO | 2.740 | PASS |
| `player_controller_test.gd` | PASS | 0 | NO | 2.581 | — |
| `lifecycle_test.gd` | PASS | 0 | NO | 1.297 | — |
| `lane_graph_test.gd` | PASS | 0 | NO | 0.909 | — |
| `lane_routing_test.gd` | PASS | 0 | NO | 0.861 | — |
| `junction_test.gd` | PASS | 0 | NO | 2.736 | — |
| `vehicle_agent_test.gd` | PASS | 0 | NO | 1.530 | — |
| `car_following_test.gd` | PASS | 0 | NO | 1.435 | — |
| `signal_phases_test.gd` | PASS | 0 | NO | 0.784 | — |
| `intersection_reservations_test.gd` | PASS | 0 | NO | 0.995 | — |
| `traffic_spawner_test.gd` | PASS | 0 | NO | 57.887 | — |
| `npc_personality_test.gd` | PASS | 0 | NO | 1.254 | — |
| `vehicle_behavior_test.gd` | PASS | 0 | NO | 1.590 | — |
| `pedestrian_navigation_test.gd` | PASS | 0 | NO | 0.853 | — |
| `social_influence_test.gd` | PASS | 0 | NO | 0.792 | — |
| `ai_lod_scheduler_test.gd` | PASS | 0 | NO | 0.866 | — |
| `incident_lifecycle_test.gd` | PASS | 0 | NO | 1.394 | — |
| `wrong_way_scenario_test.gd` | PASS | 0 | NO | 3.542 | — |
| `parking_capacity_test.gd` | PASS | 0 | NO | 2.441 | — |
| `deadlock_detector_test.gd` | PASS | 0 | NO | 1.101 | — |
| `deadlock_recovery_test.gd` | PASS | 0 | NO | 2.576 | — |
| `mission_framework_test.gd` | PASS | 0 | NO | 0.937 | — |
| `city_metrics_test.gd` | PASS | 0 | NO | 0.844 | — |
| `player_civic_interactions_test.gd` | PASS | 0 | NO | 1.402 | — |
| `wrong_way_mission_test.gd` | PASS | 0 | NO | 2.131 | PASS |
| `event_director_test.gd` | PASS | 0 | NO | 1.397 | — |
| `neighborhood_test.gd` | PASS | 0 | NO | 9.037 | — |
| `civic_hud_test.gd` | PASS | 0 | NO | 3.252 | — |
| `agent_feedback_test.gd` | PASS | 0 | NO | 2.411 | — |
| `debug_telemetry_test.gd` | PASS | 0 | NO | 3.582 | — |
| `touch_controls_test.gd` | PASS | 0 | NO | 2.265 | — |
| `graphics_lod_test.gd` | PASS | 0 | NO | 1.944 | — |
| `traffic_budget_test.gd` | PASS | 0 | NO | 1.689 | PASS |
| `traffic_stop_line_test.gd` | PASS | 0 | NO | 2.838 | — |
| `traffic_braking_test.gd` | PASS | 0 | NO | 2.400 | — |
| `world_collision_test.gd` | PASS | 0 | NO | 3.364 | — |
| `pedestrian_collision_test.gd` | PASS | 0 | NO | 8.841 | — |
| `vehicle_obstacle_test.gd` | PASS | 0 | NO | 5.078 | — |
| `city_traffic_test.gd` | PASS | 0 | NO | 2.955 | — |
| `surface_player_test.gd` | PASS | 0 | NO | 6.580 | — |
| `player_pedestrian_contact_test.gd` | PASS | 0 | NO | 4.960 | — |
| `player_vehicle_contact_test.gd` | PASS | 0 | NO | 5.413 | — |
| `player_safe_restore_test.gd` | PASS | 0 | NO | 1.123 | — |
| `pedestrian_crowd_avoidance_test.gd` | PASS | 0 | NO | 16.331 | — |
| `pedestrian_spawn_separation_test.gd` | PASS | 0 | NO | 8.776 | — |
| `building_distance_lod_test.gd` | PASS | 0 | NO | 4.349 | — |
| `city_signal_stop_line_test.gd` | PASS | 0 | NO | 2.527 | — |
| `vehicle_world_obstacle_test.gd` | PASS | 0 | NO | 4.048 | — |
| `vehicle_spawn_occupancy_test.gd` | PASS | 0 | NO | 3.046 | — |
| `gameplay_session_test.gd` | PASS | 0 | NO | 6.388 | — |
| `two_way_lane_separation_test.gd` | PASS | 0 | NO | 5.280 | — |
| `pedestrian_crossing_recovery_test.gd` | PASS | 0 | NO | 1.003 | — |
| `gameplay_persistence_test.gd` | PASS | 0 | NO | 3.344 | — |
| `gameplay_incident_card_test.gd` | PASS | 0 | NO | 3.082 | — |
| `wrong_way_live_mission_test.gd` | PASS | 0 | NO | 15.684 | — |
| `wrong_way_report_post_test.gd` | PASS | 0 | NO | 0.664 | — |
| `authorized_tow_route_test.gd` | PASS | 0 | NO | 1.443 | — |
| `authorized_tow_obstacle_test.gd` | PASS | 0 | NO | 4.996 | — |
| `wrong_way_checkpoint_test.gd` | PASS | 0 | NO | 18.321 | — |
| `mission_guide_test.gd` | PASS | 0 | NO | 0.639 | — |
| `mission_guidance_flow_test.gd` | PASS | 0 | NO | 1.808 | — |
| `illegal_parking_live_test.gd` | PASS | 0 | NO | 19.099 | — |
| `illegal_parking_obstacle_test.gd` | PASS | 0 | NO | 9.792 | — |
| `parking_owner_card_test.gd` | PASS | 0 | NO | 0.761 | — |
| `parking_checkpoint_test.gd` | PASS | 0 | NO | 19.622 | — |
| `multi_incident_checkpoint_test.gd` | PASS | 0 | NO | 35.002 | — |
| `save_resilience_test.gd` | PASS | 0 | NO | 0.734 | — |
| `checkpoint_transaction_test.gd` | PASS | 0 | NO | 1.098 | — |
| `save_generation_consistency_test.gd` | PASS | 0 | NO | 0.789 | — |
| `world_traffic_checkpoint_test.gd` | PASS | 0 | NO | 2.900 | — |
| `world_junction_checkpoint_test.gd` | PASS | 0 | NO | 4.052 | — |
| `world_pedestrian_checkpoint_test.gd` | PASS | 0 | NO | 2.745 | — |
| `world_transaction_rollback_test.gd` | PASS | 0 | NO | 5.502 | — |
| `traffic_transaction_stress_test.gd` | PASS | 0 | NO | 5.159 | — |
| `market_cleanup_live_test.gd` | PASS | 0 | NO | 3.512 | — |
| `market_cleanup_checkpoint_test.gd` | PASS | 0 | NO | 3.928 | — |
| `market_cleanup_card_test.gd` | PASS | 0 | NO | 1.243 | — |
| `district_campaign_unlock_test.gd` | PASS | 0 | NO | 0.801 | — |
| `district_finale_ui_test.gd` | PASS | 0 | NO | 0.708 | — |
| `district_finale_checkpoint_test.gd` | PASS | 0 | NO | 1.262 | — |
| `free_roam_director_checkpoint_test.gd` | PASS | 0 | NO | 0.537 | — |
| `free_roam_live_events_test.gd` | PASS | 0 | NO | 2.688 | — |
| `free_roam_event_restart_test.gd` | PASS | 0 | NO | 1.663 | — |
| `free_roam_card_test.gd` | PASS | 0 | NO | 0.568 | — |
| `free_roam_expiry_test.gd` | PASS | 0 | NO | 13.562 | — |
| `free_roam_dynamic_locations_test.gd` | PASS | 0 | NO | 10.515 | — |
| `free_roam_npc_reactions_test.gd` | PASS | 0 | NO | 2.077 | — |
| `free_roam_legacy_migration_test.gd` | PASS | 0 | NO | 1.346 | — |
| `npc_utility_test.gd` | PASS | 0 | NO | 0.542 | — |
| `npc_personality_contract_test.gd` | PASS | 0 | NO | 1.047 | — |
| `vehicle_scene_contract_test.gd` | PASS | 0 | NO | 1.615 | — |
| `vehicle_feedback_optional_test.gd` | PASS | 0 | NO | 1.601 | — |
| `traffic_checkpoint_invariants_test.gd` | PASS | 0 | NO | 1.853 | — |
| `traffic_reconfigure_atomicity_test.gd` | PASS | 0 | NO | 1.825 | — |
| `checkpoint_record_shapes_test.gd` | PASS | 0 | NO | 3.370 | — |
| `checkpoint_load_queue_test.gd` | PASS | 0 | NO | 3.057 | — |
| `checkpoint_orphaned_records_test.gd` | PASS | 0 | NO | 3.304 | — |
| `player_checkpoint_atomicity_test.gd` | PASS | 0 | NO | 1.109 | — |
| `npc_decision_stability_test.gd` | PASS | 0 | NO | 1.244 | PASS |
| `touch_layout_test.gd` | PASS | 0 | NO | 0.436 | — |
| `performance_capture_test.gd` | PASS | 0 | NO | 1.653 | — |
| `city_road_alignment_test.gd` | PASS | 0 | NO | 1.572 | — |
| `outer_intersection_priority_test.gd` | PASS | 0 | NO | 1.095 | — |
| `analog_vehicle_rate_test.gd` | PASS | 0 | NO | 50.602 | — |
| `aud3_character_visual_upgrade_test.gd` | PASS | 0 | NO | 1.419 | — |
| `aud3_city_map_routes_test.gd` | PASS | 0 | NO | 1.689 | — |
| `aud3_city_map_test.gd` | PASS | 0 | NO | 0.997 | — |
| `aud3_cleanup_e_interaction_test.gd` | PASS | 0 | NO | 1.182 | — |
| `aud3_mobile_input_lifecycle_test.gd` | PASS | 0 | NO | 1.661 | — |
| `aud3_responsive_touch_recovery_test.gd` | PASS | 0 | NO | 0.868 | — |
| `aud3_road_marker_clearance_test.gd` | PASS | 0 | NO | 4.082 | — |
| `aud3_secondary_road_clearance_test.gd` | PASS | 0 | NO | 2.747 | — |
| `aud3_wrong_way_signal_recovery_test.gd` | PASS | 0 | NO | 1.478 | — |
| `aud3_wrong_way_tow_gridlock_recovery_test.gd` | PASS | 0 | NO | 17.454 | — |
| `calls_01_accept_gps_test.gd` | PASS | 0 | NO | 1.409 | — |
| `calls_01_live_feed_test.gd` | PASS | 0 | NO | 1.132 | — |
| `calls_02_response_vehicle_test.gd` | PASS | 0 | NO | 1.938 | — |
| `calls_02_service_ui_test.gd` | PASS | 0 | NO | 1.446 | — |
| `calls_02b_gridlock_recovery_test.gd` | PASS | 0 | NO | 5.408 | — |
| `calls_02b_roadside_stop_test.gd` | PASS | 0 | NO | 2.070 | — |
| `calls_02c_lifecycle_test.gd` | PASS | 0 | NO | 3.178 | — |
| `calls_02d_directed_route_test.gd` | PASS | 0 | NO | 1.783 | — |
| `calls_02d_traffic_lifecycle_test.gd` | PASS | 0 | NO | 1.996 | — |
| `calls_game_002_lane_progress_test.gd` | PASS | 0 | NO | 1.766 | — |
| `calls_game_002_lane_route_test.gd` | PASS | 0 | NO | 2.085 | — |
| `car_art_04a_jump_clearance_test.gd` | PASS | 0 | NO | 4.921 | — |
| `car_art_04a_side_contact_test.gd` | PASS | 0 | NO | 3.652 | — |
| `car_art_04bc_visual_test.gd` | PASS | 0 | NO | 0.831 | — |
| `car_art_04d_materials_test.gd` | PASS | 0 | NO | 0.978 | — |
| `car_art_04e_airborne_guard_test.gd` | PASS | 0 | NO | 1.643 | — |
| `car_art_05_driver_cabin_test.gd` | PASS | 0 | NO | 1.410 | — |
| `car_art_05b_cabin_polish_test.gd` | PASS | 0 | NO | 1.405 | — |
| `car_art_05c_exterior_test.gd` | PASS | 0 | NO | 0.861 | — |
| `car_art_05d_driver_variants_test.gd` | PASS | 0 | NO | 1.226 | — |
| `car_art_05e_mobile_lod_test.gd` | PASS | 0 | NO | 1.692 | — |
| `car_art_05f_motion_mirrors_test.gd` | FAIL | 1 | NO | 0.746 | — |
| `car_character_clearance_test.gd` | PASS | 0 | NO | 1.739 | — |
| `car_safe_04_checkpoint_test.gd` | PASS | 0 | NO | 1.532 | — |
| `car_safe_05_backpressure_test.gd` | PASS | 0 | NO | 2.208 | — |
| `city_access_walk_test.gd` | PASS | 0 | NO | 44.495 | — |
| `city_block_infill_test.gd` | PASS | 0 | NO | 2.448 | — |
| `city_market_chowk_frontage_test.gd` | PASS | 0 | NO | 19.279 | — |
| `city_market_chowk_kit_test.gd` | PASS | 0 | NO | 1.194 | — |
| `city_market_chowk_props_test.gd` | PASS | 0 | NO | 26.893 | — |
| `city_pilot_house_walk_test.gd` | PASS | 0 | NO | 54.665 | — |
| `city_practice_car_test.gd` | PASS | 0 | NO | 10.494 | — |
| `city_street_life_test.gd` | PASS | 0 | NO | 5.856 | — |
| `civic_mission_parked_bike_test.gd` | PASS | 0 | NO | 15.690 | — |
| `enterable_door_checkpoint_test.gd` | PASS | 0 | NO | 11.617 | — |
| `enterable_door_reuse_test.gd` | PASS | 0 | NO | 3.321 | — |
| `enterable_venue_kit_walk_test.gd` | PASS | 0 | NO | 54.735 | — |
| `free_roam_parked_bike_site_test.gd` | PASS | 0 | NO | 3.976 | — |
| `game025_dispatch_board_test.gd` | PASS | 0 | NO | 3.359 | — |
| `game025_exploration_progression_test.gd` | PASS | 0 | NO | 7.057 | — |
| `game025_living_city_routines_test.gd` | PASS | 0 | NO | 3.454 | — |
| `game025_neighborhood_exploration_test.gd` | PASS | 0 | NO | 3.180 | — |
| `game_qa_mission_guide_test.gd` | PASS | 0 | NO | 0.731 | — |
| `junction_fix_03_outbound_capacity_test.gd` | PASS | 0 | NO | 1.535 | — |
| `junction_fix_03b_central_release_test.gd` | PASS | 0 | NO | 1.603 | — |
| `map_challenge_01_bends_and_turns_test.gd` | PASS | 0 | NO | 5.302 | — |
| `map_challenge_02_roadworks_detour_test.gd` | PASS | 0 | NO | 2.709 | — |
| `map_ui_03_pan_zoom_navigation_test.gd` | PASS | 0 | NO | 5.936 | — |
| `market_traffic_variants_test.gd` | PASS | 0 | NO | 5.036 | — |
| `market_vehicle_bodies_test.gd` | PASS | 0 | NO | 5.281 | — |
| `master_hud_004_safe_area_test.gd` | PASS | 0 | NO | 2.354 | — |
| `master_int_003_traffic_binding_test.gd` | PASS | 0 | NO | 2.946 | — |
| `menu_ux_test.gd` | PASS | 0 | NO | 0.448 | — |
| `mobile_joystick_layout_test.gd` | PASS | 0 | NO | 0.338 | — |
| `mobile_joystick_test.gd` | PASS | 0 | NO | 0.331 | — |
| `neighborhood_improvements_test.gd` | PASS | 0 | NO | 0.513 | — |
| `neighborhood_service_test.gd` | PASS | 0 | NO | 0.411 | — |
| `neighborhood_unlocks_test.gd` | PASS | 0 | NO | 5.609 | — |
| `outer_intersection_movement_test.gd` | PASS | 0 | NO | 6.999 | — |
| `outer_intersection_restore_test.gd` | PASS | 0 | NO | 0.960 | — |
| `outer_signal_10_four_approach_test.gd` | PASS | 0 | NO | 1.057 | — |
| `p0_free_roam_transaction_test.gd` | PASS | 0 | NO | 61.083 | — |
| `p0_lifecycle_pause_checkpoint_test.gd` | PASS | 0 | NO | 20.778 | — |
| `p0_menu_continue_test.gd` | PASS | 0 | NO | 8.448 | — |
| `p0_stage_recovery_test.gd` | PASS | 0 | NO | 20.443 | — |
| `p1_property_checkpoint_test.gd` | PASS | 0 | NO | 31.651 | — |
| `p1_switch_house_route_continue_test.gd` | PASS | 0 | NO | 62.475 | — |
| `parked_bike_analog_test.gd` | PASS | 0 | NO | 21.732 | — |
| `parked_vehicle_checkpoint_test.gd` | PASS | 0 | NO | 9.153 | — |
| `parking_response_choice_test.gd` | PASS | 0 | NO | 6.102 | — |
| `practice_car_contact_test.gd` | PASS | 0 | NO | 15.573 | — |
| `riverfront_driving_test.gd` | PASS | 0 | NO | 31.184 | — |
| `riverfront_habits_scene_test.gd` | PASS | 0 | NO | 12.787 | — |
| `riverfront_habits_test.gd` | PASS | 0 | NO | 1.525 | — |
| `riverfront_right_of_way_test.gd` | PASS | 0 | NO | 59.587 | — |
| `road_diag_02_stop_diagnostics_test.gd` | PASS | 0 | NO | 3.574 | — |
| `road_fix_01_segmented_sidewalks_test.gd` | PASS | 0 | NO | 5.863 | — |
| `road_footpath_01_crossing_test.gd` | PASS | 0 | NO | 6.058 | — |
| `road_game_01_traffic_marshal_test.gd` | PASS | 0 | NO | 4.883 | — |
| `traffic_fix_06_axis_crossing_release_test.gd` | PASS | 0 | NO | 2.436 | — |
| `traffic_fix_06_pedestrian_entry_window_test.gd` | PASS | 0 | NO | 3.615 | — |
| `traffic_fix_07_cross_fleet_junction_test.gd` | PASS | 0 | NO | 3.662 | — |
| `traffic_fix_08_central_spillback_test.gd` | PASS | 0 | NO | 3.174 | — |
| `traffic_fix_08_incident_detour_test.gd` | PASS | 0 | NO | 3.817 | — |
| `traffic_fix_09_single_approach_rules_test.gd` | PASS | 0 | NO | 2.274 | — |
| `traffic_fix_09_visual_marshal_test.gd` | PASS | 0 | NO | 2.313 | — |
| `traffic_fix_11b_municipal_junction_priority_test.gd` | PASS | 0 | NO | 1.928 | — |
| `traffic_fix_11c_tow_priority_lifecycle_test.gd` | PASS | 0 | NO | 2.983 | — |
| `traffic_fix_11d_wrong_way_follower_release_test.gd` | PASS | 0 | NO | 3.131 | — |
| `traffic_fix_12_head_of_line_test.gd` | PASS | 0 | NO | 2.471 | — |
| `traffic_fix_12_marshal_removal_test.gd` | PASS | 0 | NO | 2.041 | — |
| `traffic_fix_13_actual_movement_label_test.gd` | PASS | 0 | NO | 0.840 | — |
| `traffic_fix_13_post_completion_traffic_test.gd` | PASS | 0 | NO | 7.386 | — |
| `traffic_game_02_manual_signal_test.gd` | PASS | 0 | NO | 2.710 | — |
| `traffic_perf_11a_tow_starvation_test.gd` | PASS | 0 | NO | 3.001 | — |
| `traffic_perf_11e_city_admission_test.gd` | PASS | 0 | NO | 5.668 | — |
| `traffic_trf_001_service_spillback_test.gd` | PASS | 0 | NO | 2.117 | — |
| `traffic_trf_002_permission_test.gd` | PASS | 0 | NO | 3.787 | — |
| `traffic_trf_003_telemetry_test.gd` | PASS | 0 | NO | 4.046 | — |
| `ui_001_calls_responsive_test.gd` | PASS | 0 | NO | 2.043 | — |
| `ui_002_calls_transition_test.gd` | PASS | 0 | NO | 1.303 | — |
| `ui_002_map_transition_test.gd` | PASS | 0 | NO | 2.151 | — |
| `ui_003_modal_reflow_test.gd` | PASS | 0 | NO | 2.249 | — |
| `ui_003_safe_geometry_test.gd` | PASS | 0 | NO | 0.862 | — |
| `ui_hud_01_compact_minimap_test.gd` | PASS | 0 | NO | 1.383 | — |
| `ui_responsive_civic_test.gd` | PASS | 0 | NO | 0.610 | — |
| `veh_art_08_exterior_design_test.gd` | PASS | 0 | NO | 1.562 | — |
| `veh_ride_08_npc_reverse_recovery_test.gd` | PASS | 0 | NO | 1.417 | — |
| `vehicle_actor_safety_test.gd` | PASS | 0 | NO | 4.391 | — |
| `vehicle_motion_feel_test.gd` | PASS | 0 | NO | 6.471 | — |
| `vehicle_pedestrian_recovery_test.gd` | PASS | 0 | NO | 2.445 | — |
| `vehicle_ride_01_bike_test.gd` | PASS | 0 | NO | 3.833 | — |
| `vehicle_ride_01_mobile_actions_test.gd` | PASS | 0 | NO | 0.624 | — |
| `vehicle_ride_02_wheel_roll_axis_test.gd` | PASS | 0 | NO | 0.973 | — |
| `vehicle_ride_03_design_and_safety_test.gd` | PASS | 0 | NO | 0.815 | — |
| `vehicle_ride_04_steering_lean_mount_test.gd` | PASS | 0 | NO | 1.727 | — |
| `vehicle_ride_05a_mount_and_car_clearance_test.gd` | PASS | 0 | NO | 1.915 | — |
| `vehicle_ride_05a_safe_dismount_test.gd` | PASS | 0 | NO | 1.571 | — |
| `vehicle_ride_05a_swept_turn_clearance_test.gd` | PASS | 0 | NO | 1.422 | — |
| `vehicle_ride_05b_rider_grip_binding_test.gd` | PASS | 0 | NO | 1.044 | — |
| `vehicle_ride_05c_front_design_test.gd` | PASS | 0 | NO | 1.465 | — |
| `vehicle_ride_05c_geometry_test.gd` | PASS | 0 | NO | 1.529 | — |
| `vehicle_ride_05c_ground_exit_test.gd` | PASS | 0 | NO | 1.192 | — |
| `vehicle_ride_05d_camera_suspension_test.gd` | PASS | 0 | NO | 2.284 | — |
| `vehicle_ride_05d_character_reverse_test.gd` | PASS | 0 | NO | 0.926 | — |
| `vehicle_ride_05d_crash_reverse_test.gd` | PASS | 0 | NO | 0.915 | — |
| `vehicle_ride_05d_pedestrian_crash_reverse_test.gd` | PASS | 0 | NO | 0.962 | — |
| `vehicle_ride_05d_remount_cycle_test.gd` | PASS | 0 | NO | 1.511 | — |
| `vehicle_ride_05d_reverse_travel_test.gd` | PASS | 0 | NO | 2.137 | — |
| `vehicle_ride_05d_unnamed_ground_remount_test.gd` | PASS | 0 | NO | 1.022 | — |
| `vehicle_ride_06_mount_walk_remount_continuity_test.gd` | PASS | 0 | NO | 6.366 | — |
| `vehicle_ride_07_impact_contact_stress_test.gd` | PASS | 0 | NO | 2.816 | — |
| `vehicle_ride_07_sustained_grip_stability_test.gd` | PASS | 0 | NO | 5.696 | — |
| `vehicle_visuals_test.gd` | PASS | 0 | NO | 3.986 | — |
| `volunteer_progression_test.gd` | PASS | 0 | NO | 8.298 | — |
| `world_001a_network_compatibility_test.gd` | PASS | 0 | NO | 11.907 | — |
| `world_001b_organic_pilot_test.gd` | PASS | 0 | NO | 8.867 | — |
| `world_001c_priority_junction_test.gd` | PASS | 0 | NO | 2.974 | — |
| `world_001c_responder_yield_test.gd` | PASS | 0 | NO | 1.170 | — |
| `world_001d_neighborhood_identity_test.gd` | PASS | 0 | NO | 2.177 | — |
| `world_001e_map_parity_test.gd` | PASS | 0 | NO | 1.411 | — |
| `world_001f_save_contract_test.gd` | PASS | 0 | NO | 2.098 | — |
| `world_002a_block_layout_test.gd` | PASS | 0 | NO | 2.643 | — |
| `world_002b_public_spaces_test.gd` | PASS | 0 | NO | 3.173 | — |
| `world_002c2_connected_streets_test.gd` | PASS | 0 | NO | 4.458 | — |
| `world_002c_organic_roads_test.gd` | PASS | 0 | NO | 4.520 | — |
| `world_002d_junction_integration_test.gd` | PASS | 0 | NO | 3.525 | — |
| `world_002d_road_surface_test.gd` | PASS | 0 | NO | 2.940 | — |
| `world_003a_facade_test.gd` | PASS | 0 | NO | 3.429 | — |
| `world_003b_north_yard_test.gd` | PASS | 0 | NO | 2.860 | — |
| `world_003c_car_shell_test.gd` | PASS | 0 | NO | 0.913 | — |
| `world_004_traffic_hierarchy_test.gd` | PASS | 0 | NO | 4.084 | — |
| `world_004b_northwest_spacing_test.gd` | PASS | 0 | NO | 4.763 | — |
| `world_005_south_riverfront_test.gd` | PASS | 0 | NO | 9.343 | — |
| `wrong_way_tow_service_priority_test.gd` | PASS | 0 | NO | 1.060 | — |

Post-import descriptors rewritten by cloud Godot4.8 only:
- `assets/city/market_chowk/frontage/shuttered_shopfront.glb.import`
- `assets/city/market_chowk/frontage/storefront_sign.glb.import`
- `assets/city/market_chowk/market/mango_crate.glb.import`
- `assets/city/market_chowk/market/produce_stall.glb.import`
- `assets/city/market_chowk/pavement/accessible_curb_ramp.glb.import`
- `assets/city/market_chowk/pavement/folding_market_signboard.glb.import`
- `assets/city/market_chowk/pavement/street_bench.glb.import`
- `assets/city/market_chowk/street/dual_stream_litter_station.glb.import`
- `assets/city/market_chowk/street/market_chowk_bus_shelter.glb.import`

## 3. Separate targeted retest before this full run (same exact 38f reference)

**19/19 PASS**, intentional negative PASS, zero failures/timeouts, 579 exact pre-import. Static preflight 421 sources / 1010 refs / 117 classes / 0 issues. Raw targeted JSON SHA256 `b58a40e095bda2018fc1339f555f62b8ebe31ab14d15790e4728a6bba79873ba`; pre-import manifest `a986f44a49e855409ca103fb6354d1d473ce4eb11244a0d86a5bf4677c89360b`. Actual selected 13 previous non-renderer failures and six R10/vehicle checkpoints/analog and Switch House fixtures.

| Selected actual fixture | Result | Process seconds | Strict marker |
|---|---:|---:|---|
| `game025_neighborhood_exploration_test.gd` | PASS | 2.730 | `CIVIC_CHAOS_GAME025_NEIGHBORHOOD_EXPLORATION_PASS` |
| `map_challenge_01_bends_and_turns_test.gd` | PASS | 2.674 | `CIVIC_CHAOS_MAP_CHALLENGE_01_BENDS_AND_TURNS_PASS` |
| `game025_exploration_progression_test.gd` | PASS | 6.164 | `CIVIC_CHAOS_GAME025_EXPLORATION_PROGRESSION_PASS` |
| `map_ui_03_pan_zoom_navigation_test.gd` | PASS | 2.279 | `CIVIC_CHAOS_MAP_UI_03_PAN_ZOOM_NAVIGATION_PASS` |
| `road_diag_02_stop_diagnostics_test.gd` | PASS | 2.625 | `CIVIC_CHAOS_ROAD_DIAG_02_STOP_DIAGNOSTICS_PASS` |
| `ui_hud_01_compact_minimap_test.gd` | PASS | 2.022 | `CIVIC_CHAOS_UI_HUD_01_COMPACT_MINIMAP_PASS` |
| `neighborhood_unlocks_test.gd` | PASS | 6.509 | `CIVIC_CHAOS_NEIGHBORHOOD_UNLOCKS_PASS` |
| `vehicle_ride_05d_unnamed_ground_remount_test.gd` | PASS | 2.233 | `CIVIC_CHAOS_VEHICLE_RIDE_05D_UNNAMED_GROUND_REMOUNT_PASS` |
| `world_001e_map_parity_test.gd` | PASS | 1.721 | `CIVIC_CHAOS_WORLD_001E_MAP_PARITY_PASS` |
| `world_001b_organic_pilot_test.gd` | PASS | 3.852 | `CIVIC_CHAOS_WORLD_001B_ORGANIC_PILOT_PASS` |
| `world_001f_save_contract_test.gd` | PASS | 1.263 | `CIVIC_CHAOS_WORLD_001F_SAVE_CONTRACT_PASS` |
| `world_002b_public_spaces_test.gd` | PASS | 1.967 | `CIVIC_CHAOS_WORLD_002B_PUBLIC_SPACES_PASS` |
| `world_003a_facade_test.gd` | PASS | 2.460 | `CIVIC_CHAOS_WORLD_003A_FACADE_PASS` |
| `enterable_door_checkpoint_test.gd` | PASS | 5.054 | `CIVIC_CHAOS_ENTERABLE_DOOR_CHECKPOINT_PASS` |
| `parked_vehicle_checkpoint_test.gd` | PASS | 5.906 | `CIVIC_CHAOS_PARKED_VEHICLE_CHECKPOINT_PASS` |
| `p1_property_checkpoint_test.gd` | PASS | 14.684 | `CIVIC_CHAOS_P1_PROPERTY_CHECKPOINT_PASS` |
| `p1_switch_house_route_continue_test.gd` | PASS | 57.922 | `CIVIC_CHAOS_P1_SWITCH_HOUSE_ROUTE_CONTINUE_PASS` |
| `p0_free_roam_transaction_test.gd` | PASS | 57.825 | `CIVIC_CHAOS_P0_FREE_ROAM_TRANSACTION_PASS` |
| `analog_vehicle_rate_test.gd` | PASS | 49.690 | `CIVIC_CHAOS_ANALOG_VEHICLE_RATE_PASS` |

Actual Switch House route passed31 checks using actual player input/actions, parked bike, live gate and indoor camera, stairs and car park, Save and newly instantiated menu Continue. It also passed within full38f rerun; rendered/real phone controls remain separate.

## 4. Later live grocer + V2 migration exact source 8fa86cd

Exact later revision `8fa86cd223f8f5d9ea4dc0aa2264fe4da060b968` (tree `96fc9d43688c1e2a0f3ed295f2407f1b5e2fcfed`). Independent targeted9/9 PASS, negative PASS, zero timeout/failure, exact 583/583 pre-import, actual expected inventory 272, no claim full272. Static preflight 424/1024/117/zero; import exit0. Raw targeted JSON SHA256 `5c46a43af854f922cb2263f3f4cf192192497766016e41900295e03da665a529`, manifest `a02a84e676de5511cdd4dab51b25828e069998b7678ed73020390a9f0d3660a3`.

| Selected actual fixture | Result | Process seconds |
|---|---:|---:|
| `enterable_city_lot_test.gd` | PASS | 26.940 |
| `p1_door_registry_migration_test.gd` | PASS | 8.088 |
| `p1_property_checkpoint_test.gd` | PASS | 18.834 |
| `p1_switch_house_route_continue_test.gd` | PASS | 67.087 |
| `enterable_door_checkpoint_test.gd` | PASS | 7.841 |
| `parked_vehicle_checkpoint_test.gd` | PASS | 3.351 |
| `world_003a_facade_test.gd` | PASS | 1.464 |
| `world_002b_public_spaces_test.gd` | PASS | 1.215 |
| `city_access_walk_test.gd` | PASS | 58.643 |

### CC-R11/R12 live grocer and bounded block capacity

- Latest coherent source ref 8fa86cd integrates the live southeast corner grocer with V2 property registry/migration, preserving 1,942 original geometry fingerprint rows and exact previous pilot/traffic/mission geometry. Independently tested worker actual scoped migration35/live31/Switch31/P1, plus prior14 focused fixtures. Actual rendered/native review remains open; no broad active block expansion or v3 registry authorized.
- Additional same-block capacity diagnostic on exact 8fa86cd assessed 90 permanent/protected/infill/discovery/mission rectangles in southeast x/z0..46 including live grocer, tested 9.5m kit +0.5m perimeter, 3.1m access strip and required sidewalk frontage/road clearance via continuous rectangle arrangement: 1,243 candidate cells (WEST126/EAST765/NORTH56/SOUTH296), 0 clear positive-area locations. This is not mathematical impossibility for future designs; no safe existing full-size axis-aligned candidate within current conservative authored constraints. Workshop and residence remain staged, not live; R12 PARTIAL, no fake empty lot, demolition, forced relocation/shrink or V3. More active expansion requires pinned rendered/device/profile gate and owner-approved different existing footprint or block. Local diagnostic only, no source edits.

Independent exact 8fa86cd targeted QA: 583/583 pre-import blobs, full inventory272, selected9, preflight 424 source files/1024 refs/117 classes/0 issues; actual Godot4.8 import and all 9 selected strict PASS plus intentional negative PASS, zero failures/timeouts. Raw targeted JSON SHA256 `5c46a43af854f922cb2263f3f4cf192192497766016e41900295e03da665a529`, manifest `a02a84e676de5511cdd4dab51b25828e069998b7678ed73020390a9f0d3660a3`. Selected: `enterable_city_lot_test.gd`, `p1_door_registry_migration_test.gd`, `p1_property_checkpoint_test.gd`, `p1_switch_house_route_continue_test.gd`, `enterable_door_checkpoint_test.gd`, `parked_vehicle_checkpoint_test.gd`, `world_003a_facade_test.gd`, `world_002b_public_spaces_test.gd`, `city_access_walk_test.gd`. No full 272 or rendered/pinned/device acceptance claimed.


### CC-R16 same-seed host diagnostic (profile, not optimization proof)

- Existing profile tool unchanged, exact blob 6fda2014e14c2005cf422b82ef82600cb66b4019. Compared exact original 15e255d game source/asset graph (290 blobs) vs be702c current (294 verified graph blobs), cloud Godot4.8 actual engine, same seed12345 and fixed 60, 300 warmup+1200 sampled frame window stride4 (300 observations per run), two interleaved original/current pairs, separate isolated XDG profiles. Actual four host runs PASS. Command: `godot --headless --path <isolated project> --fixed-fps 60 --script res://tools/profile_city_baseline.gd -- --frames=1200 --warmup=300 --stride=4`.
- Actor parity: 8 walkers, cars1–4 median2, spawned4/completed0 each. Median pedestrian µs original2363/619, current700/2578; traffic original3213/868, current1322/3469. Opposite order effects on shared host mean no reliable speedup/slowdown/FPS claim. Static memory median117,478,406→118,262,979 bytes. No code changes or performance optimization claim based on this noisy host comparison. Actual rendered desktop, physical Android, quiet/crowded same-seed 30-minute CPU/GPU/frame-time/memory/pacing and target 60/30FPS remain OPEN.
- Evidence SHA256: original1 `8db838dbe01b347799bf59b6f6dc9c01fe1f99e3ec68a8bfe3ba2cf26364c5dd`, original2 `fe88d5ffde5fa063dd046caf4bc9ad3f01b0bdd30d8f58c0939f6d86c87ec6bf`, current1 `539b8463b8b967c32d3e7b8bec7c17891c93b55f76a36ee66e49c8e72f2f8278`, current2 `8ddde75bbc1ec6b1d74d4408621c42e4be05f940220fbb9fadd7e3f13a0f4b77`. Exact tool SHA256 `7db4fc3a27968197755283b1b15d844307335ab9c68f27192b09c1de5649427a`. Existing tool's static source-version label is historical 4.7.2; actual engine_version field confirms 4.8. No native/device proof inferred.


## 5. Later riverfront vehicle guard exact source 682fa32

Exact later revision `682fa32b07d66ea9363d138a2de645e2cebcb15d` (tree `9d22c4b370ee86a719a813f4d27fd8a86b07a539`). Independent targeted **7/7 strict PASS**, intentional negative PASS, zero failure/timeout. Exact 584/584 relevant pre-import blobs, full inventory 273, selected7; official static preflight 426 files / 1027 refs / 117 classes / 0 issues, actual import exit0 with no engine errors. Raw targeted JSON SHA256 `66d422aeb18e4492c28ff376cc4da8a1d83b292343c94a2b7ec196539c5390fd`, manifest `1c712b09b89d2e1910f2b3d8d540d4b0cb1cc773164516a0b443bc835905b98f`. No claim full273 or pinned/rendered/physical acceptance. This is separate from the prior exact full38f reference.

| Selected actual fixture | Result | Process seconds |
|---|---:|---:|
| `riverfront_habits_test.gd` | PASS | 1.249 |
| `riverfront_habits_scene_test.gd` | PASS | 4.643 |
| `riverfront_habits_vehicle_guard_test.gd` | PASS | 6.085 |
| `riverfront_driving_test.gd` | PASS | 16.839 |
| `p1_door_registry_migration_test.gd` | PASS | 16.450 |
| `riverfront_right_of_way_test.gd` | PASS | 49.680 |
| `p1_switch_house_route_continue_test.gd` | PASS | 49.792 |

The new guard keeps walking habit interactions and their existing receipt authority separate from mounted bike/car state; new fixture and seven worker-focused regressions are separately documented. No new activity mode counted, no revised score grant or external dependency.
