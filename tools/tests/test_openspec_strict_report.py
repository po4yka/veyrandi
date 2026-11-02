"""The strict OpenSpec report filter: only the requirement-length advice passes."""
import importlib.util
import pathlib
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
SPEC = importlib.util.spec_from_file_location("openspec_strict_report", ROOT / "tools/openspec-strict-report.py")
REPORT = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(REPORT)


def report(*issues):
    return {"items": [{"id": "change-a", "issues": [
        {"level": level, "path": "app-shell/spec.md", "message": message} for level, message in issues
    ]}]}


class OpenSpecStrictReportTests(unittest.TestCase):
    def test_length_advice_and_info_pass(self):
        self.assertEqual(REPORT.blocking(report(
            ("WARNING", 'ADDED "X": Requirement text is very long (>500 characters).'),
            ("INFO", "skip_specs is set"),
        )), [])

    def test_errors_and_other_warnings_fail(self):
        failures = REPORT.blocking(report(
            ("ERROR", "Requirement must contain SHALL or MUST"),
            ("WARNING", "Scenario has no WHEN"),
        ))
        self.assertEqual(len(failures), 2)
        self.assertTrue(all(failure.startswith("change-a: [") for failure in failures))


if __name__ == "__main__":
    unittest.main()
