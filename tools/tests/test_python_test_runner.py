"""The parallel Python test command: results, failures, and import errors at the command boundary."""
import os
import pathlib
import sqlite3
import subprocess
import sys
import tempfile
import textwrap
import unittest
import time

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

    def test_absolute_script_entry_preserves_caller_package_imports(self):
        with tempfile.TemporaryDirectory() as folder:
            root = pathlib.Path(folder)
            support = root / "caller_support"
            support.mkdir()
            (support / "__init__.py").write_text("VALUE = 42\n")
            tests = root / "tests"
            tests.mkdir()
            (tests / "test_import.py").write_text(
                "import unittest\nfrom caller_support import VALUE\n"
                "class ImportTests(unittest.TestCase):\n"
                "    def test_value(self): self.assertEqual(VALUE, 42)\n")
            environment = dict(os.environ)
            environment.pop("PYTHONPATH", None)
            result = subprocess.run([sys.executable, str(RUNNER), str(tests)], cwd=root,
                                    env=environment, capture_output=True, text=True, timeout=120)
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertIn("Ran 1 tests", result.stdout)
            self.assertIn("0 import errors", result.stdout)

    def test_empty_discovery_fails_instead_of_claiming_success(self):
        result = self.run_suite({})
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("No Python tests were discovered", result.stderr)

    def test_high_core_host_never_exceeds_eight_actual_workers(self):
        self.assert_peak_workers(cpus=12, limit=8)

    def test_two_core_host_never_exceeds_two_actual_workers(self):
        self.assert_peak_workers(cpus=2, limit=2)

    def assert_peak_workers(self, cpus, limit):
        with tempfile.TemporaryDirectory() as folder:
            root = pathlib.Path(folder)
            database = root / "workers.sqlite"
            with sqlite3.connect(database) as connection:
                connection.execute("CREATE TABLE workers (active INTEGER, peak INTEGER)")
                connection.execute("INSERT INTO workers VALUES (0, 0)")
            (root / "sitecustomize.py").write_text(f"import os\nos.cpu_count = lambda: {cpus}\n")
            barrier = """
import os, pathlib, sqlite3, time

def start_worker(cls):
    with sqlite3.connect(os.environ['RUNNER_WORKER_DB'], timeout=10) as connection:
        connection.execute('UPDATE workers SET active=active+1, peak=max(peak,active+1)')
    release = pathlib.Path(os.environ['RUNNER_WORKER_RELEASE'])
    deadline = time.monotonic() + 30
    while not release.exists():
        if time.monotonic() > deadline: raise RuntimeError('Worker barrier timed out')
        time.sleep(0.01)

def stop_worker(cls):
    with sqlite3.connect(os.environ['RUNNER_WORKER_DB'], timeout=10) as connection:
        connection.execute('UPDATE workers SET active=active-1')

ManyTests.setUpClass = classmethod(start_worker)
ManyTests.tearDownClass = classmethod(stop_worker)
"""
            (root / "test_workers.py").write_text(self.many(160) + barrier)
            release = root / "release"
            environment = dict(os.environ, PYTHONPATH=str(root), RUNNER_WORKER_DB=str(database),
                               RUNNER_WORKER_RELEASE=str(release))
            process = subprocess.Popen([sys.executable, str(RUNNER), folder], env=environment,
                                       stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
            held = 0
            try:
                # Hold every worker at the barrier until the limit is reached, then wait a little for an extra one.
                deadline = time.monotonic() + 20
                while time.monotonic() < deadline and process.poll() is None and held < limit:
                    with sqlite3.connect(database) as connection:
                        held = connection.execute('SELECT peak FROM workers').fetchone()[0]
                    time.sleep(0.01)
                time.sleep(0.5)
                with sqlite3.connect(database) as connection:
                    held = connection.execute('SELECT peak FROM workers').fetchone()[0]
            finally:
                release.touch()
                stdout, stderr = process.communicate(timeout=40)
            with sqlite3.connect(database) as connection:
                active, peak = connection.execute('SELECT active,peak FROM workers').fetchone()
            self.assertEqual(process.returncode, 0, stderr)
            self.assertIn("Ran 160 tests", stdout)
            self.assertEqual(active, 0)
            self.assertEqual(held, limit, f"Simultaneous workers held at the barrier: {held}")
            self.assertLessEqual(peak, limit, f"Actual simultaneous test workers: {peak}")

    def test_a_worker_that_stops_without_a_result_fails(self):
        result = self.run_suite({"test_a.py": "import os\nimport unittest\n\nclass ExitTests(unittest.TestCase):\n    def test_exit(self):\n        os._exit(0)\n"})
        self.assertEqual(result.returncode, 1)
        self.assertIn("test_a.ExitTests.test_exit", result.stderr)


if __name__ == "__main__":
    unittest.main()
