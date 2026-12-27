import json
import pathlib
import tempfile
import unittest
from unittest.mock import patch

from tools import run_regression


class RegressionRunnerTests(unittest.TestCase):
    def test_workflow_discovers_tests(self):
        workflow = run_regression.WORKFLOW.read_text(encoding="utf-8")
        import re
        names = set(re.findall(r"res://tests/([\w-]+_test\.gd)", workflow))
        self.assertIn("determinism_test.gd", names)
        self.assertIn("traffic_budget_test.gd", names)
        self.assertGreaterEqual(len(names), 30)

    def test_source_commit_is_exact_sha(self):
        sha = "a" * 40
        good = run_regression.subprocess.CompletedProcess(
            args=["git"], returncode=0, stdout=sha + "\n", stderr=""
        )
        with patch.object(run_regression.subprocess, "run", return_value=good) as mocked:
            self.assertEqual(run_regression.source_commit(), sha)
        self.assertEqual(mocked.call_args.args[0], ["git", "rev-parse", "HEAD"])

        not_a_sha = run_regression.subprocess.CompletedProcess(
            args=["git"], returncode=0, stdout="main\n", stderr=""
        )
        with patch.object(run_regression.subprocess, "run", return_value=not_a_sha):
            self.assertEqual(run_regression.source_commit(), "")

    def test_missing_git_cannot_claim_a_verified_source_commit(self):
        for error in (FileNotFoundError("git"), run_regression.subprocess.TimeoutExpired(["git"], 10)):
            with patch.object(run_regression.subprocess, "run", side_effect=error):
                self.assertEqual(run_regression.source_commit(), "")
        failed = run_regression.subprocess.CompletedProcess(
            args=["git"], returncode=128, stdout="", stderr="not a work tree"
        )
        with patch.object(run_regression.subprocess, "run", return_value=failed):
            self.assertEqual(run_regression.source_commit(), "")

    def test_marker_must_belong_to_executed_test(self):
        wrong_marker = {"returncode": 0, "output": "CIVIC_CHAOS_FREE_ROAM_CARD_PASS\n"}
        self.assertFalse(run_regression.test_passed("free_roam_live_events_test.gd", wrong_marker))
        self.assertTrue(run_regression.test_passed("free_roam_card_test.gd", wrong_marker))

    def test_legacy_alias_is_specific_to_its_fixture(self):
        legacy = {"returncode": 0, "output": "CIVIC_CHAOS_AI_LOD_PASS\n"}
        self.assertTrue(run_regression.test_passed("ai_lod_scheduler_test.gd", legacy))
        self.assertFalse(run_regression.test_passed("vehicle_agent_test.gd", legacy))
        build_alias = {"returncode": 0, "output": "CIVIC_CHAOS_WORLD_001D_NEIGHBORHOOD_PASS\n"}
        self.assertTrue(run_regression.test_passed("world_001d_neighborhood_identity_test.gd", build_alias))
        self.assertFalse(run_regression.test_passed("neighborhood_test.gd", build_alias))

    def test_success_output_requires_an_exact_marker_line(self):
        name = "world_005_south_riverfront_test.gd"
        marker = run_regression.expected_pass_marker(name)
        for output in (
            f"checking for the {marker} marker\n", f"X{marker}\n", f"{marker}_OTHER\n",
            f"{marker} checks=10 failures=1\n", f"{marker} expected later\n",
        ):
            with self.subTest(output=output):
                self.assertFalse(run_regression.test_passed(name, {"returncode": 0, "output": output}))
        valid = {"returncode": 0, "output": f"{marker} checks=2016 failures=0 signals=3\r\n"}
        self.assertTrue(run_regression.test_passed(name, valid))
        self.assertFalse(run_regression.test_passed(name, {**valid, "timed_out": True}))
        self.assertTrue(run_regression.test_passed("smoke_test.gd", {
            "returncode": 0, "output": "CIVIC_CHAOS_SMOKE_PASS: 8 scenes\n",
        }))

    def test_legacy_check_summary_requires_its_own_zero_failure_line(self):
        summaries = {
            "city_block_infill_test.gd": "CIVIC_CITY_BLOCK_INFILL 179 checks, 0 failures; 59 new buildings, 7 styles",
            "city_street_life_test.gd": "CIVIC_CITY_STREET_LIFE 142 checks, 0 failures; 8 pedestrian areas and 24 added buildings",
            "riverfront_driving_test.gd": "RIVERFRONT_DRIVING 28 checks, 0 failures",
            "riverfront_habits_scene_test.gd": "RIVERFRONT_HABITS_SCENE 7 checks, 0 failures",
            "riverfront_habits_test.gd": "RIVERFRONT_HABITS 30 checks, 0 failures",
            "vehicle_motion_feel_test.gd": "CIVIC_VEHICLE_MOTION: 19 checks; 0 failures",
        }
        for name, output in summaries.items():
            with self.subTest(test=name):
                self.assertTrue(run_regression.test_passed(name, {"returncode": 0, "output": output}))
                self.assertFalse(run_regression.test_passed(name, {"returncode": 1, "output": output}))
                self.assertFalse(run_regression.test_passed(name, {
                    "returncode": 0, "output": output.replace("0 failures", "1 failures"),
                }))
                self.assertFalse(run_regression.test_passed(name, {
                    "returncode": 0, "output": "diagnostic quoted " + output,
                }))
                self.assertFalse(run_regression.test_passed("neighborhood_test.gd", {
                    "returncode": 0, "output": output,
                }))
        self.assertFalse(run_regression.test_passed("city_block_infill_test.gd", {
            "returncode": 0, "output": "CIVIC_CITY_BLOCK_INFILL 0 checks, 0 failures; 59 new buildings, 7 styles",
        }))

    def test_new_fixtures_require_their_exact_unique_success_evidence(self):
        outputs = {
            "city_practice_car_test.gd": "CIVIC_PRACTICE_CAR 12 checks, 0 failures",
            "city_pilot_house_walk_test.gd": "CIVIC_PILOT_HOUSE 13 checks, 0 failures",
            "traffic_fix_13_actual_movement_label_test.gd": "CIVIC_CHAOS_TRAFFIC_FIX_13_ACTUAL_LABEL_PASS",
            "world_001a_network_compatibility_test.gd": "CIVIC_CHAOS_WORLD_001A_NETWORK_PASS",
        }
        for name, line in outputs.items():
            with self.subTest(name=name):
                self.assertTrue(run_regression.test_passed(name, {"returncode": 0, "output": line}))
                for invalid in (line + "\n" + line, line + "\nCIVIC_CHAOS_UNRELATED_PASS",
                                "quoted " + line, line + "\nERROR: bad",
                                line.replace("0 failures", "1 failures") if "0 failures" in line else line + "_EXTRA"):
                    self.assertFalse(run_regression.test_passed(name, {"returncode": 0, "output": invalid}))
                self.assertFalse(run_regression.test_passed(name, {"returncode": 1, "output": line}))
                self.assertFalse(run_regression.test_passed(name, {"returncode": 0, "timed_out": True, "output": line}))
                for other in outputs:
                    if other != name:
                        self.assertFalse(run_regression.test_passed(other, {"returncode": 0, "output": line}))

    def test_enterable_summaries_require_fixture_specific_positive_count(self):
        summaries = {
            "enterable_door_reuse_test.gd": "CIVIC_CHAOS_ENTERABLE_DOOR_REUSE_PASS",
            "enterable_venue_kit_walk_test.gd": "CIVIC_CHAOS_ENTERABLE_VENUE_WALK_PASS",
            "smoke_test.gd": "CIVIC_CHAOS_SMOKE_PASS",
        }
        for name, marker in summaries.items():
            good = marker + (": 8 scenes" if name == "smoke_test.gd" else " 17 checks, 0 failures")
            with self.subTest(name=name):
                self.assertTrue(run_regression.test_passed(name, {"returncode": 0, "output": good}))
                for bad in (marker, marker + " checks=17 failures=0",
                            marker + " 0 checks, 0 failures", marker + " 17 checks, 1 failures",
                            "quoted " + good, good + "\\n" + good):
                    self.assertFalse(run_regression.test_passed(name, {"returncode": 0, "output": bad}))
                for other in summaries:
                    if other != name:
                        self.assertFalse(run_regression.test_passed(other, {"returncode": 0, "output": good}))

    def test_canonical_inventory_includes_workflow_and_disk(self):
        with tempfile.TemporaryDirectory() as folder:
            root = pathlib.Path(folder)
            (root / ".github/workflows").mkdir(parents=True)
            (root / ".github/workflows/godot-validation.yml").write_text(
                "res://tests/workflow_only_test.gd\n", encoding="utf-8")
            (root / "tests").mkdir()
            (root / "tests/disk_only_test.gd").write_text("extends SceneTree\n", encoding="utf-8")
            inventory = run_regression.regression_inventory(root)
            self.assertIn("workflow_only_test.gd", inventory)
            self.assertIn("disk_only_test.gd", inventory)
            self.assertIn("traffic_stop_line_test.gd", inventory)
            self.assertEqual(len(inventory), len(set(inventory)))
            self.assertIn("workflow_only_test.gd", run_regression.missing_test_files(inventory, root))
            self.assertNotIn("disk_only_test.gd", run_regression.missing_test_files(inventory, root))

    def test_main_reports_exact_inventory_and_rejects_source_drift(self):
        with tempfile.TemporaryDirectory() as folder:
            root = pathlib.Path(folder)
            (root / "tests").mkdir()
            names = ["city_practice_car_test.gd", "city_pilot_house_walk_test.gd"]
            results = [
                {"returncode": 0, "output": "import complete", "elapsed_seconds": 0},
                {"returncode": 0, "output": "CIVIC_PRACTICE_CAR 12 checks, 0 failures", "elapsed_seconds": 0},
                {"returncode": 0, "output": "CIVIC_PILOT_HOUSE 13 checks, 0 failures", "elapsed_seconds": 0},
                {"returncode": 1, "output": run_regression.NEGATIVE_PATH_LINE, "elapsed_seconds": 0},
            ]
            for name in names:
                (root / "tests" / name).write_text("extends SceneTree\n", encoding="utf-8")
            for ending_sha, expected_exit in (("a" * 40, 0), ("b" * 40, 1)):
                with self.subTest(ending_sha=ending_sha):
                    with patch.object(run_regression, "ROOT", root), \
                         patch.object(run_regression, "regression_inventory", return_value=names), \
                         patch.object(run_regression, "missing_test_files", return_value=[]), \
                         patch.object(run_regression, "source_commit", side_effect=["a" * 40, ending_sha]), \
                         patch.object(run_regression, "run", side_effect=results), \
                         patch.object(run_regression.sys, "argv", ["runner", "--godot", "synthetic"]):
                        self.assertEqual(run_regression.main(), expected_exit)
                    report = json.loads((root / "build/regression-report.json").read_text())
                    self.assertEqual(report["schema_version"], 2)
                    self.assertEqual(report["expected_tests"], names)
                    self.assertEqual([entry["test"] for entry in report["tests"]], names)
                    self.assertEqual(report["passed"], expected_exit == 0)

    def test_script_errors_or_nonzero_exit_never_pass(self):
        failed = {"returncode": 1, "output": "CIVIC_CHAOS_FREE_ROAM_CARD_PASS\n"}
        self.assertFalse(run_regression.test_passed("free_roam_card_test.gd", failed))
        failed = {"returncode": 0, "output": "CIVIC_CHAOS_FREE_ROAM_CARD_PASS\nSCRIPT ERROR: parse error"}
        self.assertFalse(run_regression.test_passed("free_roam_card_test.gd", failed))

    def test_missing_registered_file_is_fatal(self):
        with tempfile.TemporaryDirectory() as folder:
            root = pathlib.Path(folder)
            (root / "tests").mkdir()
            (root / "tests" / "exists_test.gd").write_text("extends SceneTree\n", encoding="utf-8")
            self.assertEqual(
                run_regression.missing_test_files(["exists_test.gd", "missing_test.gd"], root),
                ["missing_test.gd"]
            )

    def test_discover_runs_new_fixtures_without_losing_required_ones(self):
        with tempfile.TemporaryDirectory() as folder:
            root = pathlib.Path(folder)
            (root / "tests").mkdir()
            (root / "tests" / "new_collision_test.gd").write_text("extends SceneTree\n", encoding="utf-8")
            inventory = run_regression.discover_test_files(
                ["required_test.gd", "required_test.gd"], root
            )
            self.assertEqual(inventory, ["required_test.gd", "new_collision_test.gd"])
            self.assertEqual(
                run_regression.missing_test_files(inventory, root), ["required_test.gd"]
            )

    def test_godot_error_lines_fail_even_after_expected_marker(self):
        marker = run_regression.expected_pass_marker("free_roam_card_test.gd")
        for message in ("ERROR: Invalid shape", "  SCRIPT ERROR: Parse failed"):
            result = {"returncode": 0, "output": marker + "\n" + message + "\n"}
            self.assertFalse(run_regression.test_passed("free_roam_card_test.gd", result))

    def test_negative_path_rejects_timeout_and_generic_crashes(self):
        marker = "ERROR: CIVIC_CHAOS_INTENTIONAL_FAILURE"
        for code, timed_out in [(-1, True), (-1, False), (2, False), (0, False)]:
            result = {"returncode": code, "timed_out": timed_out, "output": marker}
            self.assertFalse(run_regression.negative_path_passed(result))
        self.assertFalse(run_regression.negative_path_passed(
            {"returncode": 1, "timed_out": False, "output": "unrelated failure"}
        ))
        self.assertFalse(run_regression.negative_path_passed(
            {"returncode": 1, "timed_out": False, "output": "unrelated output: " + marker}
        ))
        self.assertTrue(run_regression.negative_path_passed(
            {"returncode": 1, "timed_out": False, "output": marker}
        ))

    def test_godot_log_decoder_is_utf8_with_replacement(self):
        result = run_regression.subprocess.CompletedProcess(
            args=["godot"], returncode=0, stdout="READY", stderr=""
        )
        with patch.object(run_regression.subprocess, "run", return_value=result) as call:
            output = run_regression.run("godot", ["--editor", "--quit"], 5)
        self.assertEqual(output["returncode"], 0)
        self.assertFalse(output["timed_out"])
        self.assertEqual(call.call_args.kwargs["encoding"], "utf-8")
        self.assertEqual(call.call_args.kwargs["errors"], "replace")

    def test_replay_state_extraction_ignores_unrelated_output(self):
        output = (
            "Godot Engine\n"
            "CIVIC_CHAOS_REPLAY_STATE clock=[1,2,3]\n"
            "CIVIC_CHAOS_DETERMINISM_PASS\n"
            "CIVIC_CHAOS_REPLAY_STATE rng=[0.25,0.75]\n"
        )
        self.assertEqual(
            run_regression.extract_replay_evidence(output),
            [
                "CIVIC_CHAOS_REPLAY_STATE clock=[1,2,3]",
                "CIVIC_CHAOS_REPLAY_STATE rng=[0.25,0.75]",
            ],
        )
        self.assertEqual(run_regression.extract_replay_evidence(
            "CIVIC_CHAOS_DETERMINISM_PASS\n"), [])

    def test_replay_state_must_match_even_with_identical_pass_markers(self):
        name = "determinism_test.gd"
        marker = run_regression.expected_pass_marker(name)
        first = {"returncode": 0, "output":
                 "CIVIC_CHAOS_REPLAY_STATE clock=[1,2]\n" + marker + "\n"}
        matching = {"returncode": 0, "output": first["output"]}
        divergent = {"returncode": 0, "output":
                     "CIVIC_CHAOS_REPLAY_STATE clock=[1,3]\n" + marker + "\n"}
        no_state = {"returncode": 0, "output": marker + "\n"}
        with_error = {"returncode": 0, "output":
                      first["output"] + "SCRIPT ERROR: failed\n"}
        self.assertTrue(run_regression.deterministic_replay_passed(name, first, matching))
        self.assertFalse(run_regression.deterministic_replay_passed(name, first, divergent))
        self.assertFalse(run_regression.deterministic_replay_passed(name, first, no_state))
        self.assertFalse(run_regression.deterministic_replay_passed(name, no_state, no_state))
        self.assertFalse(run_regression.deterministic_replay_passed(name, first, with_error))

    def test_command_timeout_is_failure(self):
        with patch.object(run_regression.subprocess, "run", side_effect=run_regression.subprocess.TimeoutExpired("godot", 1)):
            result = run_regression.run("godot", ["--script", "x"], 1)
        self.assertEqual(result["returncode"], -1)
        self.assertTrue(result["timed_out"])

    def test_missing_binary_is_failure(self):
        with patch.object(run_regression.subprocess, "run", side_effect=FileNotFoundError("godot")):
            result = run_regression.run("godot", ["--editor", "--quit"], 1)
        self.assertEqual(result["returncode"], -1)
        self.assertFalse(result["timed_out"])


if __name__ == "__main__":
    unittest.main()
