"""The full CI run selects all files or the files changed since the last passed iOS analysis."""
import importlib.util
import os
import pathlib
import sys
import tempfile
import unittest
from unittest.mock import patch

ROOT = pathlib.Path(__file__).resolve().parents[2]
WEEKDAY = "37 1 * * 1-6"
SUNDAY = "37 1 * * 0"


def load():
    sys.path.insert(0, str(ROOT / "tools"))
    try:
        spec = importlib.util.spec_from_file_location("ci_analysis_plan", ROOT / "tools/ci-analysis-plan.py")
        module = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(module)
        return module
    finally:
        sys.path.remove(str(ROOT / "tools"))


def run(identifier, sha, event="schedule"):
    return {"id": identifier, "head_sha": sha, "event": event}


def job(name, conclusion="success"):
    return {"name": name, "conclusion": conclusion}


class ScopeTests(unittest.TestCase):
    def setUp(self):
        self.module = load()

    def test_sunday_and_manual_runs_take_all_files_and_other_nights_take_changes(self):
        self.assertTrue(self.module.full_scope("workflow_dispatch", ""))
        self.assertTrue(self.module.full_scope("schedule", SUNDAY))
        self.assertFalse(self.module.full_scope("schedule", WEEKDAY))

    def test_parts_follow_the_measured_files_of_one_part(self):
        for files, parts in ((0, [1]), (825, [1]), (826, [1, 2]), (2475, [1, 2, 3]), (9000, [1, 2, 3, 4])):
            with self.subTest(files=files):
                self.assertEqual(self.module.part_numbers(files), parts)

    def test_the_newest_earlier_run_with_every_ios_analysis_passed_is_the_base(self):
        jobs = {
            9: [job("Analyze iOS compiler inputs 1 of 4")],
            8: [job("Native unit-snapshot")],
            7: [job("Analyze iOS compiler inputs 1 of 2"), job("Analyze iOS compiler inputs 2 of 2", "cancelled")],
            5: [job("Analyze iOS compiler inputs 1 of 1")],
            4: [job("Analyze iOS compiler inputs 1 of 1")],
            3: [job("Analyze iOS compiler inputs 1 of 1")],
        }
        runs = [run(9, "current"), run(8, "native-only"), run(7, "part-cancelled"),
                run(10, "pushed", event="push"), run(5, "rewritten"), run(4, "passed"), run(3, "older")]
        seen = []

        def jobs_of(identifier):
            seen.append(identifier)
            return jobs.get(identifier, [])

        base = self.module.last_pass(runs, jobs_of, lambda sha: sha != "rewritten", current_run=9)
        self.assertEqual(base, "passed")
        self.assertEqual(seen, [8, 7, 5, 4])
        self.assertIsNone(self.module.last_pass(runs[:3], jobs_of, lambda _sha: True, current_run=9))

    def test_a_newer_failed_ios_analysis_selects_all_files(self):
        jobs = {7: [job("Analyze iOS compiler inputs 1 of 2"), job("Analyze iOS compiler inputs 2 of 2", "failure")],
                4: [job("Analyze iOS compiler inputs 1 of 1")]}
        runs = [run(7, "part-failed"), run(4, "passed")]
        self.assertIsNone(self.module.last_pass(runs, lambda identifier: jobs[identifier], lambda _sha: True,
                                                current_run=9))


class PlanTests(unittest.TestCase):
    def setUp(self):
        self.module = load()
        self.directory = tempfile.TemporaryDirectory()
        self.addCleanup(self.directory.cleanup)
        self.root = pathlib.Path(self.directory.name).resolve()

    def plan(self, schedule, found, selection=None):
        with patch.object(self.module, "select", return_value=selection) as select:
            result = self.module.plan(self.root, "schedule", schedule, lambda: found)
        return result, select

    def test_a_full_run_does_not_look_for_a_base(self):
        (revision, parts, reason), select = self.plan(SUNDAY, "unused")
        self.assertEqual((revision, parts), ("", [1, 2, 3, 4]))
        self.assertIn("Sunday or manual", reason)
        select.assert_not_called()

    def test_no_earlier_pass_and_a_changed_analysis_input_take_all_files(self):
        (revision, parts, reason), _ = self.plan(WEEKDAY, None)
        self.assertEqual((revision, parts), ("", [1, 2, 3, 4]))
        self.assertIn("no earlier passed", reason)
        inputs = (set(), "analysis inputs changed since abc: project.yml")
        (revision, parts, reason), _ = self.plan(WEEKDAY, "abc", inputs)
        self.assertEqual((revision, parts), ("", [1, 2, 3, 4]))
        self.assertIn("project.yml", reason)

    def test_changed_files_select_the_base_and_count_only_ios_files(self):
        files = {self.root / "Sources/VeyrandiUI/A.swift", self.root / "Tests/VeyrandiCoreTests/B.swift",
                 self.root / "Mac/C.swift", self.root / "Sources/VeyrandiUI/D.swift"}
        for path in files:
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text("import Foundation\n")
        (self.root / "Sources/VeyrandiUI/D.swift").write_text("#if os(macOS)\nimport AppKit\n#endif\n")
        (revision, parts, reason), select = self.plan(WEEKDAY, "abc", (files, "changed since abc"))
        self.assertEqual((revision, parts), ("abc", [1]))
        self.assertEqual(reason, "2 iOS files changed since abc")
        select.assert_called_once_with(self.root, "abc")

    def test_an_unreadable_history_analyzes_all_files_and_writes_the_outputs(self):
        output = self.root / "output"
        environment = {"GITHUB_REPOSITORY": "po4yka/veyrandi", "GITHUB_RUN_ID": "9", "GITHUB_EVENT_NAME": "schedule",
                       "SCHEDULE": WEEKDAY, "GITHUB_OUTPUT": str(output), "GH_TOKEN": "token"}
        with patch.dict(os.environ, environment), \
             patch.object(self.module, "hosted_pass", side_effect=OSError("offline")):
            self.assertEqual(self.module.main(), 0)
        self.assertEqual(output.read_text(), "revision=\nparts=[1, 2, 3, 4]\ntotal=4\n")


if __name__ == "__main__":
    unittest.main()
