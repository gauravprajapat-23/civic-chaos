#!/usr/bin/env python3
"""Strict Godot regression runner: validates exit status, PASS markers, replay and failures."""
import argparse
import json
import os
import pathlib
import re
import subprocess
import sys
import time

ROOT = pathlib.Path(__file__).resolve().parents[1]
WORKFLOW = ROOT / ".github/workflows/godot-validation.yml"
REPLAY = ("determinism_test.gd", "wrong_way_mission_test.gd", "traffic_budget_test.gd", "npc_decision_stability_test.gd")
REPLAY_STATE_PREFIX = "CIVIC_CHAOS_REPLAY_STATE "
# Legacy fixture names are preserved; aliases are accepted ONLY for their
# specific test, never as proof that a different test completed.
PASS_MARKER_OVERRIDES = {
    "ai_lod_scheduler_test.gd": "CIVIC_CHAOS_AI_LOD_PASS",
    "aud3_wrong_way_tow_gridlock_recovery_test.gd": "CIVIC_CHAOS_AUD3_TOW_GRIDLOCK_RECOVERY_PASS",
    "car_following_test.gd": "CIVIC_CHAOS_FOLLOWING_PASS",
    "civic_hud_test.gd": "CIVIC_CHAOS_HUD_PASS",
    "deadlock_detector_test.gd": "CIVIC_CHAOS_DEADLOCK_PASS",
    "incident_lifecycle_test.gd": "CIVIC_CHAOS_INCIDENT_PASS",
    "intersection_reservations_test.gd": "CIVIC_CHAOS_RESERVATIONS_PASS",
    "lane_routing_test.gd": "CIVIC_CHAOS_ROUTING_PASS",
    "master_hud_004_safe_area_test.gd": "CIVIC_CHAOS_MASTER_HUD_004_PASS",
    "mission_framework_test.gd": "CIVIC_CHAOS_MISSIONS_PASS",
    "parking_capacity_test.gd": "CIVIC_CHAOS_PARKING_PASS",
    "pedestrian_navigation_test.gd": "CIVIC_CHAOS_PEDESTRIAN_PASS",
    "player_civic_interactions_test.gd": "CIVIC_CHAOS_PLAYER_INTERACTIONS_PASS",
    "player_controller_test.gd": "CIVIC_CHAOS_PLAYER_PASS",
    "signal_phases_test.gd": "CIVIC_CHAOS_SIGNAL_PASS",
    "surface_player_test.gd": "CIVIC_CHAOS_SURFACE_AND_PLAYER_PASS",
    "traffic_fix_11b_municipal_junction_priority_test.gd": "CIVIC_CHAOS_TRAFFIC_FIX_11B_MUNICIPAL_PRIORITY_PASS",
    "traffic_fix_11d_wrong_way_follower_release_test.gd": "CIVIC_CHAOS_TRAFFIC_FIX_11D_FOLLOWER_RELEASE_PASS",
    "traffic_fix_13_actual_movement_label_test.gd": "CIVIC_CHAOS_TRAFFIC_FIX_13_ACTUAL_LABEL_PASS",
    "traffic_fix_13_post_completion_traffic_test.gd": "CIVIC_CHAOS_TRAFFIC_FIX_13_POST_COMPLETION_PASS",
    "traffic_spawner_test.gd": "CIVIC_CHAOS_SPAWNER_PASS",
    "traffic_trf_001_service_spillback_test.gd": "CIVIC_CHAOS_TRF_001_SERVICE_SPILLBACK_PASS",
    "veh_art_08_exterior_design_test.gd": "CIVIC_CHAOS_VEH_ART_08_EXTERIOR_PASS",
    "veh_ride_08_npc_reverse_recovery_test.gd": "CIVIC_CHAOS_VEH_RIDE_08_NPC_RECOVERY_PASS",
    "vehicle_agent_test.gd": "CIVIC_CHAOS_VEHICLE_PASS",
    "vehicle_ride_05a_mount_and_car_clearance_test.gd": "CIVIC_CHAOS_VEHICLE_RIDE_05A_MOUNT_CAR_CLEARANCE_PASS",
    "vehicle_ride_05b_rider_grip_binding_test.gd": "CIVIC_CHAOS_VEHICLE_RIDE_05B_RIDER_RIG_PASS",
    "vehicle_ride_06_mount_walk_remount_continuity_test.gd": "CIVIC_CHAOS_VEH_002_MOUNT_WALK_REMOUNT_PASS",
    "vehicle_ride_07_impact_contact_stress_test.gd": "CIVIC_CHAOS_VEHICLE_RIDE_07_IMPACT_STRESS_PASS",
    "vehicle_ride_07_sustained_grip_stability_test.gd": "CIVIC_CHAOS_VEHICLE_RIDE_07_GRIP_STABILITY_PASS",
    "world_001a_network_compatibility_test.gd": "CIVIC_CHAOS_WORLD_001A_NETWORK_PASS",
    "world_001c_priority_junction_test.gd": "CIVIC_CHAOS_WORLD_001C_PRIORITY_PASS",
    "world_001c_responder_yield_test.gd": "CIVIC_CHAOS_WORLD_001C_RESPONDER_PASS",
    "world_001d_neighborhood_identity_test.gd": "CIVIC_CHAOS_WORLD_001D_NEIGHBORHOOD_PASS",
    "wrong_way_scenario_test.gd": "CIVIC_CHAOS_WRONG_WAY_PASS",
}
CHECK_SUMMARY = r" [1-9][0-9]* checks, 0 failures"
# A few fixtures emit a full check summary instead of a standalone marker.
# Accept the complete, zero-failure line only for the named fixture.
PASS_SUMMARIES = {
    "enterable_door_reuse_test.gd": ("CIVIC_CHAOS_ENTERABLE_DOOR_REUSE_PASS", CHECK_SUMMARY),
    "enterable_venue_kit_walk_test.gd": ("CIVIC_CHAOS_ENTERABLE_VENUE_WALK_PASS", CHECK_SUMMARY),
    "city_practice_car_test.gd": ("CIVIC_PRACTICE_CAR", CHECK_SUMMARY),
    "city_pilot_house_walk_test.gd": ("CIVIC_PILOT_HOUSE", CHECK_SUMMARY),
    "city_access_walk_test.gd": ("CIVIC_CITY_ACCESS_WALK", CHECK_SUMMARY),
    "city_block_infill_test.gd": (
        "CIVIC_CITY_BLOCK_INFILL", CHECK_SUMMARY + r"; [1-9][0-9]* new buildings, [1-9][0-9]* styles"),
    "city_street_life_test.gd": (
        "CIVIC_CITY_STREET_LIFE", CHECK_SUMMARY + r"; [1-9][0-9]* pedestrian areas and [1-9][0-9]* added buildings"),
    "riverfront_driving_test.gd": ("RIVERFRONT_DRIVING", CHECK_SUMMARY),
    "riverfront_right_of_way_test.gd": ("RIVERFRONT_RIGHT_OF_WAY", CHECK_SUMMARY),
    "riverfront_habits_scene_test.gd": ("RIVERFRONT_HABITS_SCENE", CHECK_SUMMARY),
    "riverfront_habits_test.gd": ("RIVERFRONT_HABITS", CHECK_SUMMARY),
    "smoke_test.gd": ("CIVIC_CHAOS_SMOKE_PASS", r": [1-9][0-9]* scenes"),
    "vehicle_motion_feel_test.gd": ("CIVIC_VEHICLE_MOTION", r": [1-9][0-9]* checks; 0 failures"),
}
PASS_SUMMARY_PATTERNS = {
    marker: re.compile(re.escape(marker) + details)
    for marker, details in PASS_SUMMARIES.values()
}
PASS_LINE = re.compile(
    r"(CIVIC_CHAOS_[A-Z0-9_]+_PASS)"
    r"(?: checks=[1-9][0-9]* failures=0(?: [a-z0-9_]+=[-0-9.]+)*)?"
)
NEGATIVE_PATH_LINE = "ERROR: CIVIC_CHAOS_INTENTIONAL_FAILURE"


def source_commit(root=ROOT):
    """Identify the actual checkout, never infer a SHA from a stale report."""
    try:
        result = subprocess.run(
            ["git", "rev-parse", "HEAD"], cwd=root, capture_output=True,
            text=True, encoding="utf-8", errors="replace", timeout=10,
        )
    except (OSError, subprocess.TimeoutExpired):
        return ""
    revision = result.stdout.strip().lower()
    return revision if result.returncode == 0 and re.fullmatch(r"[0-9a-f]{40}", revision) else ""


def expected_pass_marker(name):
    if name in PASS_SUMMARIES:
        return PASS_SUMMARIES[name][0]
    return PASS_MARKER_OVERRIDES.get(
        name, "CIVIC_CHAOS_" + name.removesuffix("_test.gd").upper() + "_PASS"
    )


def extract_pass_markers(output):
    markers = []
    for line in output.splitlines():
        match = PASS_LINE.fullmatch(line)
        if match:
            # Summary fixtures require their full, positive check-count line,
            # not a bare marker or an alternative checks= format.
            if match[1] not in PASS_SUMMARY_PATTERNS:
                markers.append(match[1])
            continue
        marker = line.partition(" ")[0].removesuffix(":")
        pattern = PASS_SUMMARY_PATTERNS.get(marker)
        if pattern is not None and pattern.fullmatch(line):
            markers.append(marker)
    return markers


def extract_replay_evidence(output):
    """Stable gameplay-state traces; PASS markers alone prove no determinism."""
    return [
        line.strip() for line in output.splitlines()
        if line.startswith(REPLAY_STATE_PREFIX)
    ]


def test_passed(name, result):
    return (result["returncode"] == 0 and
            not result.get("timed_out", False) and
            extract_pass_markers(result["output"]) == [expected_pass_marker(name)] and
            not has_engine_error(result["output"]))


def deterministic_replay_passed(name, first, second):
    """Two PASS markers are insufficient: require nonempty identical state."""
    return (
        test_passed(name, first)
        and test_passed(name, second)
        and extract_pass_markers(first["output"]) == extract_pass_markers(second["output"])
        and bool(extract_replay_evidence(first["output"]))
        and extract_replay_evidence(first["output"]) == extract_replay_evidence(second["output"])
    )


def missing_test_files(tests, root=ROOT):
    return [name for name in tests if not (root / "tests" / name).is_file()]


def discover_test_files(registered, root=ROOT):
    """Preserve mandatory fixtures and also run every newly authored fixture.

    Do not silently skip registered tests removed from disk: the caller
    checks the returned inventory with missing_test_files before import.
    """
    present = sorted(path.name for path in (root / "tests").glob("*_test.gd"))
    return list(dict.fromkeys([*registered, *present]))


def regression_inventory(root=ROOT):
    """Canonical current regression inventory, shared with handoff checker."""
    workflow = (root / ".github/workflows/godot-validation.yml").read_text(encoding="utf-8")
    tests = list(dict.fromkeys(re.findall(r"res://tests/([\w-]+_test\.gd)", workflow)))
    tests.extend(("traffic_stop_line_test.gd", "traffic_braking_test.gd", "world_collision_test.gd", "pedestrian_collision_test.gd", "vehicle_obstacle_test.gd", "city_traffic_test.gd", "surface_player_test.gd", "player_pedestrian_contact_test.gd", "player_vehicle_contact_test.gd", "player_safe_restore_test.gd", "pedestrian_crowd_avoidance_test.gd", "pedestrian_spawn_separation_test.gd", "building_distance_lod_test.gd", "city_signal_stop_line_test.gd", "vehicle_world_obstacle_test.gd", "vehicle_spawn_occupancy_test.gd", "gameplay_session_test.gd", "two_way_lane_separation_test.gd", "pedestrian_crossing_recovery_test.gd", "gameplay_persistence_test.gd", "gameplay_incident_card_test.gd", "wrong_way_live_mission_test.gd", "wrong_way_report_post_test.gd", "authorized_tow_route_test.gd", "authorized_tow_obstacle_test.gd", "wrong_way_checkpoint_test.gd", "mission_guide_test.gd", "mission_guidance_flow_test.gd", "illegal_parking_live_test.gd", "illegal_parking_obstacle_test.gd", "parking_owner_card_test.gd", "parking_checkpoint_test.gd", "multi_incident_checkpoint_test.gd", "save_resilience_test.gd", "checkpoint_transaction_test.gd", "save_generation_consistency_test.gd", "world_traffic_checkpoint_test.gd", "world_junction_checkpoint_test.gd", "world_pedestrian_checkpoint_test.gd", "world_transaction_rollback_test.gd", "traffic_transaction_stress_test.gd", "market_cleanup_live_test.gd", "market_cleanup_checkpoint_test.gd", "market_cleanup_card_test.gd", "district_campaign_unlock_test.gd", "district_finale_ui_test.gd", "district_finale_checkpoint_test.gd", "free_roam_director_checkpoint_test.gd", "free_roam_live_events_test.gd", "free_roam_event_restart_test.gd", "free_roam_card_test.gd", "free_roam_expiry_test.gd", "free_roam_dynamic_locations_test.gd", "free_roam_npc_reactions_test.gd", "free_roam_legacy_migration_test.gd", "npc_utility_test.gd", "npc_personality_contract_test.gd", "vehicle_scene_contract_test.gd", "vehicle_feedback_optional_test.gd", "traffic_checkpoint_invariants_test.gd", "traffic_reconfigure_atomicity_test.gd", "checkpoint_record_shapes_test.gd", "checkpoint_load_queue_test.gd", "checkpoint_orphaned_records_test.gd", "player_checkpoint_atomicity_test.gd", "npc_decision_stability_test.gd", "touch_layout_test.gd", "performance_capture_test.gd", "city_road_alignment_test.gd", "outer_intersection_priority_test.gd"))
    return discover_test_files(tests, root)


def negative_path_passed(result):
    """Only the intentional, *completed* Godot failure is a valid negative test.

    A timeout or missing executable also returns nonzero, but must never be
    treated as proof that the deliberate failure detector works.
    """
    return (
        result["returncode"] == 1
        and not result.get("timed_out", False)
        and NEGATIVE_PATH_LINE in result["output"].splitlines()
    )


def has_engine_error(output):
    """Godot errors fail a test even if it printed PASS or exited with zero."""
    return any(
        line.lstrip().startswith(("SCRIPT ERROR:", "ERROR:"))
        for line in output.splitlines()
    )


def run(godot, args, timeout):
    started = time.monotonic()
    try:
        process = subprocess.run([godot, "--headless", "--path", str(ROOT), *args],
                                 cwd=ROOT, capture_output=True, text=True,
                                 encoding="utf-8", errors="replace", timeout=timeout)
        return {"returncode": process.returncode, "output": process.stdout + process.stderr,
                "timed_out": False,
                "elapsed_seconds": round(time.monotonic() - started, 3)}
    except subprocess.TimeoutExpired as error:
        captured = error.stdout or b""
        if isinstance(captured, bytes):
            captured = captured.decode("utf-8", errors="replace")
        stderr = error.stderr or b""
        if isinstance(stderr, bytes):
            stderr = stderr.decode("utf-8", errors="replace")
        return {"returncode": -1, "output": str(error) + "\\n" + captured + "\\n" + stderr,
                "timed_out": True,
                "elapsed_seconds": round(time.monotonic() - started, 3)}
    except OSError as error:
        return {"returncode": -1, "output": str(error), "timed_out": False,
                "elapsed_seconds": round(time.monotonic() - started, 3)}


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--godot", default=os.environ.get("GODOT_BIN", "godot"))
    parser.add_argument("--report", default="build/regression-report.json")
    parser.add_argument("--timeout", type=int, default=30)
    args = parser.parse_args()
    tests = regression_inventory()
    # Never silently turn missing regression files into a green run.
    missing = missing_test_files(tests)
    report = {"schema_version": 2, "godot": args.godot,
              "source_commit": source_commit(), "tests": [],
              "expected_test_count": len(tests), "expected_tests": tests, "missing_tests": missing,
              "passed": False}
    destination = ROOT / args.report
    logs = ROOT / "build" / "regression-logs"
    logs.mkdir(parents=True, exist_ok=True)
    if not tests or missing or not report["source_commit"]:
        print("FAIL regression inventory: %s missing test(s): %s; source_commit=%s" %
              (len(missing), ", ".join(missing), report["source_commit"] or "<unavailable>"),
              file=sys.stderr)
        destination.parent.mkdir(parents=True, exist_ok=True)
        destination.write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
        return 1
    import_result = run(args.godot, ["--editor", "--import", "--quit"], args.timeout)
    report["import"] = {k: v for k, v in import_result.items() if k != "output"}
    report["import"]["output_tail"] = import_result["output"][-4000:]
    failed = import_result["returncode"] != 0 or has_engine_error(import_result["output"])
    if failed:
        print("FAIL Godot import (exit code %s)" % import_result["returncode"], file=sys.stderr)
        print(import_result["output"][-4000:], file=sys.stderr)
    if not failed:
        for name in tests:
            command = ["--script", "res://tests/" + name]
            first = run(args.godot, command, args.timeout)
            log_path = logs / (name + ".log")
            log_path.write_text(first["output"] + "\n", encoding="utf-8")
            marker = expected_pass_marker(name)
            markers = extract_pass_markers(first["output"])
            engine_error = has_engine_error(first["output"])
            ok = test_passed(name, first)
            entry = {"test": name, "passed": ok, "exit_code": first["returncode"],
                     "timed_out": first.get("timed_out", False),
                     "engine_error_detected": engine_error,
                     "expected_marker": marker, "markers": markers,
                     "duration_seconds": first["elapsed_seconds"],
                     "log": str(log_path.relative_to(ROOT)).replace(os.sep, "/")}
            if not ok:
                entry["output_tail"] = first["output"][-4000:]
                entry["failure_reasons"] = [
                    reason for condition, reason in (
                        (first.get("timed_out", False), "timeout"),
                        (first["returncode"] != 0 and not first.get("timed_out", False),
                         "nonzero_exit"),
                        (marker not in markers, "expected_pass_marker_missing"),
                        (marker in markers and markers != [marker], "unexpected_or_duplicate_pass_marker"),
                        (engine_error, "godot_engine_error"),
                    ) if condition
                ]
            if name in REPLAY and ok:
                first_evidence = extract_replay_evidence(first["output"])
                entry["replay_state"] = first_evidence
                second = run(args.godot, command, args.timeout)
                with log_path.open("a", encoding="utf-8") as logfile:
                    logfile.write("\n=== DETERMINISTIC REPLAY ===\n" + second["output"] + "\n")
                second_evidence = extract_replay_evidence(second["output"])
                entry["replay_passed"] = deterministic_replay_passed(name, first, second)
                ok = ok and entry["replay_passed"]
                entry["passed"] = ok
                if not ok:
                    entry["replay_output_tail"] = second["output"][-4000:]
                    entry["replay_state_second"] = second_evidence
                    entry.setdefault("failure_reasons", []).append(
                        "deterministic_state_missing_or_mismatch"
                    )
            report["tests"].append(entry)
            report["passed"] = False
            # Write incrementally: a later crash leaves evidence of completed
            # tests instead of an empty or stale acceptance report.
            destination.parent.mkdir(parents=True, exist_ok=True)
            destination.write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
            print(("PASS" if ok else "FAIL") + " " + name, flush=True)
            if not ok:
                print(first["output"][-3000:], file=sys.stderr)
                failed = True
        negative = run(args.godot, ["--script", "res://tests/smoke_test.gd", "--", "--force-fail"], args.timeout)
        (logs / "intentional-negative-path.log").write_text(negative["output"] + "\n", encoding="utf-8")
        report["negative_path_passed"] = negative_path_passed(negative)
        report["negative_path_exit_code"] = negative["returncode"]
        report["negative_path_timed_out"] = negative.get("timed_out", False)
        failed = failed or not report["negative_path_passed"]
    report["passed"] = not failed
    # The inventory count must not shrink during the run. A subset is not a
    # completed local suite even if every remaining test prints PASS.
    if ([entry["test"] for entry in report["tests"]] != tests
            or regression_inventory() != tests or missing_test_files(tests)
            or source_commit() != report["source_commit"]):
        failed = True
        report["passed"] = False
    destination.parent.mkdir(parents=True, exist_ok=True)
    destination.write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
    print("Report:", destination)
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
