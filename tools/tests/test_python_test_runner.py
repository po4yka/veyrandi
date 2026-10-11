"""The parallel Python test command: results, failures, and import errors at the command boundary."""
import pathlib
import subprocess
import sys
import tempfile
import textwrap
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
RUNNER = ROOT / "tools/run-python-tests.py"


class PythonTestRunnerTests(unittest.TestCase):
    def run_suite(self, files):
        with tempfile.TemporaryDirectory() as folder:
            for name, text in files.items():
                (pathlib.Path(folder) / name).write_text(textwrap.dedent(text))
            return subprocess.run([sys.executable, str(RUNNER), folder], capture_output=True, text=True, check=False, timeout=120)

    def many(self, count, failing=None):
        body = "".join(f"    def test_{index}(self):\n        self.assertNotEqual({index}, {failing!r})\n" for index in range(count))
        return "import unittest\n\nclass ManyTests(unittest.TestCase):\n" + body

    def test_all_tests_pass_and_the_count_is_reported(self):
        result = self.run_suite({"test_a.py": self.many(40), "test_b.py": self.many(3)})
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("Ran 43 tests", result.stdout)

    def test_one_failure_among_many_fails_and_is_named(self):
        result = self.run_suite({"test_a.py": self.many(40, failing=27), "test_b.py": self.many(3)})
        self.assertEqual(result.returncode, 1)
        self.assertIn("FAIL: test_27 (test_a.ManyTests.test_27)", result.stderr)

    def test_a_module_that_does_not_import_fails_and_is_named(self):
        result = self.run_suite({"test_a.py": self.many(2), "test_broken.py": "raise RuntimeError('broken on import')\n"})
        self.assertEqual(result.returncode, 1)
        self.assertIn("test_broken", result.stderr)
        self.assertIn("broken on import", result.stderr)

    def test_a_worker_that_stops_without_a_result_fails(self):
        result = self.run_suite({"test_a.py": "import os\nimport unittest\n\nclass ExitTests(unittest.TestCase):\n    def test_exit(self):\n        os._exit(0)\n"})
        self.assertEqual(result.returncode, 1)
        self.assertIn("test_a.ExitTests.test_exit", result.stderr)


if __name__ == "__main__":
    unittest.main()
