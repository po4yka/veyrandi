"""Exercise normal-result verification through its public CLI, without native test credit."""
import copy
import json
import pathlib
import subprocess
import tempfile
import unittest

from tools.tests.test_test_lanes import IPAD_CASES, ipad_tree, normal_summary

ROOT = pathlib.Path(__file__).resolve().parents[2]


class NormalResultTests(unittest.TestCase):
    def run_verifier(self, summary, lane="all", tree=None):
        with tempfile.TemporaryDirectory() as temporary:
            root = pathlib.Path(temporary)
            path = root / "summary.json"
            path.write_text(json.dumps(summary), encoding="utf-8")
            arguments = ["python3", str(ROOT / "tools/verify-test-results.py"), lane, str(path)]
            if tree is not None:
                tests = root / "tests.json"
                tests.write_text(json.dumps(tree), encoding="utf-8")
                arguments.append(str(tests))
            return subprocess.run(arguments, capture_output=True, text=True, check=False)

    def test_all_normal_lanes_accept_nonempty_passed_results(self):
        for lane in ("all", "unit", "ui", "e2e", "snapshot"):
            with self.subTest(lane=lane):
                result = self.run_verifier(normal_summary(totalTestCount=1, passedTests=1), lane=lane)
                self.assertEqual(result.returncode, 0, result.stderr)

    def test_counts_must_be_present_nonnegative_integers(self):
        for key in ("totalTestCount", "passedTests", "failedTests", "skippedTests", "expectedFailures"):
            for value in (None, True, -1, 1.5, "0"):
                with self.subTest(key=key, value=value):
                    self.assertNotEqual(self.run_verifier(normal_summary(**{key: value})).returncode, 0)

    def test_zero_partial_or_failure_results_never_pass(self):
        for updates in (
            {"totalTestCount": 0, "passedTests": 0}, {"passedTests": 9},
            {"result": "Failed"}, {"result": "unknown"}, {"failedTests": 1},
            {"skippedTests": 1}, {"expectedFailures": 1}, {"testFailures": [{"testName": "unexpected"}]},
        ):
            with self.subTest(updates=updates):
                self.assertNotEqual(self.run_verifier(normal_summary(**updates)).returncode, 0)

    def test_rejection_prints_actual_failure_metadata_without_changing_failure(self):
        failure = {"testIdentifierString": "Root/testTitle()", "failureText": "visible geometry failed",
                   "fileName": "Root.swift", "lineNumber": 42}
        result = self.run_verifier(normal_summary(result="Failed", failedTests=1, testFailures=[failure]))
        self.assertNotEqual(result.returncode, 0)
        self.assertIn(json.dumps([failure], ensure_ascii=True), result.stderr)

    def test_console_failure_metadata_is_bounded(self):
        result = self.run_verifier(normal_summary(testFailures=[{"failureText": "x" * 100000}]))
        self.assertNotEqual(result.returncode, 0)
        self.assertLess(len(result.stderr), 17000)
        self.assertIn("truncated", result.stderr)

    def test_ipad_requires_its_complete_distinct_known_passed_inventory(self):
        result = self.run_verifier(normal_summary(), lane="ipad", tree=ipad_tree())
        self.assertEqual(result.returncode, 0, result.stderr)
        for identifiers in (IPAD_CASES[:-1], IPAD_CASES + ["Other/testOther()"],
                            IPAD_CASES[:-1] + [IPAD_CASES[0]], IPAD_CASES[:-1] + ["Other/testOther()"]):
            self.assertNotEqual(self.run_verifier(normal_summary(), lane="ipad", tree=ipad_tree(identifiers)).returncode, 0)

    def test_ipad_rejects_missing_tree_wrong_bundle_and_nonpassed_case(self):
        self.assertNotEqual(self.run_verifier(normal_summary(), lane="ipad").returncode, 0)
        wrong_bundle = ipad_tree()
        wrong_bundle["testNodes"][0]["name"] = "OtherTests"
        self.assertNotEqual(self.run_verifier(normal_summary(), lane="ipad", tree=wrong_bundle).returncode, 0)
        for state in ("Failed", "Skipped", "Expected Failure", "unknown", None):
            tree = ipad_tree()
            tree["testNodes"][0]["children"][0]["result"] = state
            self.assertNotEqual(self.run_verifier(normal_summary(), lane="ipad", tree=tree).returncode, 0)

    def test_successful_case_cannot_hide_an_unsuccessful_repetition(self):
        for state in ("Failed", "Skipped", "Expected Failure"):
            tree = copy.deepcopy(ipad_tree())
            tree["testNodes"][0]["children"][0]["children"] = [
                {"nodeType": "Test Case Run", "name": "run", "result": state}]
            self.assertNotEqual(self.run_verifier(normal_summary(), lane="ipad", tree=tree).returncode, 0)


if __name__ == "__main__":
    unittest.main()
