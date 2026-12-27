#!/usr/bin/env python3
"""Read-only, fail-closed handoff gate before post-AUD-001 gameplay work.

Checks the exact current Git revision against local Godot and Python evidence.
Never runs GitHub Actions, modifies game code, or manufactures a passing report.
"""
import argparse
import json
import pathlib
import re
import subprocess
import sys

try:
    from .run_regression import regression_inventory, missing_test_files, expected_pass_marker
except ImportError:  # Direct script entry point.
    from run_regression import regression_inventory, missing_test_files, expected_pass_marker

REPLAYS = ("determinism_test.gd", "wrong_way_mission_test.gd", "traffic_budget_test.gd", "npc_decision_stability_test.gd")
STATE_PREFIX = "CIVIC_CHAOS_REPLAY_STATE "
MIN_GODOT = 104
MIN_FOCUSED = 24
MIN_PYTHON = 30


def validate(gate, regression, branch, commit, expected_tests):
    """Return all unmet acceptance conditions, never a guessed readiness."""
    issues = []
    if not re.fullmatch(r"[0-9a-f]{40}", commit):
        issues.append("current_git_commit_unavailable")
    if gate.get("status") != "passed":
        issues.append("verification_gate_not_passed")
    if gate.get("branch") != branch or gate.get("expected_branch") != branch:
        issues.append("verification_branch_mismatch")
    if gate.get("commit") != commit or regression.get("source_commit") != commit:
        issues.append("verification_commit_mismatch")
    if not re.match(r"^4\.7\.2(?:[.\-]|$)", str(gate.get("godot_version", ""))):
        issues.append("godot_version_not_4_7_2")
    for key in (
        "import_passed", "python_runner_checks_passed", "source_preflight_passed",
        "full_regression_passed", "source_unchanged",
    ):
        if gate.get(key) is not True:
            issues.append("gate_missing_" + key)
    if gate.get("python_runner_test_count", 0) < MIN_PYTHON:
        issues.append("python_checks_incomplete")
    focused = gate.get("focused_tests", [])
    if not isinstance(focused, list) or len(focused) < MIN_FOCUSED:
        issues.append("focused_inventory_incomplete")
    elif (len({t.get("name") for t in focused if isinstance(t, dict)}) != len(focused)
          or any(not isinstance(t, dict) or t.get("passed") is not True for t in focused)):
        issues.append("focused_test_missing_or_failed")
    if regression.get("schema_version") != 2 or regression.get("expected_tests") != expected_tests:
        issues.append("regression_inventory_version_or_names_mismatch")
    tests = regression.get("tests", [])
    count = regression.get("expected_test_count")
    if (not isinstance(tests, list) or len(tests) < MIN_GODOT
            or count != len(tests) or gate.get("regression_tests_run") != len(tests)
            or gate.get("regression_expected_tests") != len(tests)):
        issues.append("full_regression_inventory_incomplete")
    elif (len({t.get("test") for t in tests if isinstance(t, dict)}) != len(tests)
          or any(not isinstance(t, dict) or t.get("passed") is not True for t in tests)):
        issues.append("regression_test_missing_or_failed")
    if not isinstance(expected_tests, list) or not isinstance(tests, list) or [
            t.get("test") for t in tests if isinstance(t, dict)] != expected_tests:
        issues.append("regression_current_inventory_mismatch")
    if isinstance(tests, list):
        for entry in tests:
            if not isinstance(entry, dict) or not isinstance(entry.get("test"), str):
                issues.append("regression_result_evidence_invalid")
                break
            marker = expected_pass_marker(entry["test"])
            if (entry.get("exit_code") != 0 or entry.get("timed_out") is not False
                    or entry.get("engine_error_detected") is not False
                    or entry.get("expected_marker") != marker or entry.get("markers") != [marker]):
                issues.append("regression_result_evidence_invalid")
                break
    if regression.get("passed") is not True or regression.get("negative_path_passed") is not True:
        issues.append("regression_or_negative_path_failed")
    if regression.get("missing_tests") != [] or regression.get("import", {}).get("returncode") != 0:
        issues.append("regression_missing_fixtures_or_import_failed")
    by_name = {t.get("test"): t for t in tests if isinstance(t, dict)} if isinstance(tests, list) else {}
    for name in REPLAYS:
        entry = by_name.get(name, {})
        evidence = entry.get("replay_state", [])
        if (entry.get("replay_passed") is not True or not isinstance(evidence, list)
                or not evidence or any(not isinstance(x, str) or not x.startswith(STATE_PREFIX)
                                       for x in evidence)):
            issues.append("replay_evidence_missing_" + name)
    return issues


def current_git(root):
    """Query Git independently and fail closed with actionable diagnostics.

    One failed subprocess must not erase already-proven branch/SHA values.
    Both the worktree status and the revision are independently required.
    """
    errors = []

    def run_git(operation, argv):
        try:
            result = subprocess.run(
                ["git", *argv], cwd=root, capture_output=True, text=True,
                encoding="utf-8", errors="replace", timeout=10,
            )
        except (OSError, subprocess.SubprocessError) as exc:
            errors.append("git_" + operation + "_exception:" + type(exc).__name__
                          + ":" + str(exc)[:250])
            return ""
        if result.returncode != 0:
            detail = (result.stderr or result.stdout).strip().replace("\\n", " ")
            errors.append("git_" + operation + "_failed:exit="
                          + str(result.returncode) + ":" + detail[:250])
            return ""
        return result.stdout.strip()

    branch = run_git("branch", ["branch", "--show-current"])
    commit = run_git("commit", ["rev-parse", "HEAD"])
    # Empty stdout means a clean tree. A failed status is never treated as
    # clean, and its diagnostic remains available in the readiness report.
    changes = run_git("status", [
        "status", "--porcelain", "--untracked-files=all", "--",
        ".", ":(exclude)build",
    ])
    return branch, commit, changes, errors

def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=pathlib.Path, default=pathlib.Path(__file__).resolve().parents[1])
    parser.add_argument("--gate", default="build/game-024-verification.json")
    parser.add_argument("--regression", default="build/game-024-regression.json")
    args = parser.parse_args(argv)
    root = args.root.resolve()
    branch, commit, changes, git_errors = current_git(root)
    issues = []
    reports = []
    for name in (args.gate, args.regression):
        try:
            p = pathlib.Path(name)
            if not p.is_absolute():
                p = root / p
            data = json.loads(p.read_text(encoding="utf-8-sig"))
            if not isinstance(data, dict):
                raise ValueError("report must be a JSON object")
            reports.append(data)
        except (OSError, ValueError, UnicodeError) as exc:
            issues.append("missing_or_invalid_report:" + name + ":" + type(exc).__name__)
    if git_errors:
        issues.extend(git_errors)
    if changes:
        issues.append("worktree_not_clean")
    if not branch:
        issues.append("git_branch_unavailable")
    try:
        inventory = regression_inventory(root)
        if missing_test_files(inventory, root):
            issues.append("current_regression_fixture_missing")
    except (OSError, UnicodeError) as exc:
        inventory = []
        issues.append("current_regression_inventory_unavailable:" + type(exc).__name__)
    if len(reports) == 2:
        issues.extend(validate(reports[0], reports[1], branch, commit, inventory))
    result = {"ready": not issues, "branch": branch, "commit": commit, "issues": issues}
    print(json.dumps(result, indent=2))
    return 0 if not issues else 1


if __name__ == "__main__":
    sys.exit(main())
