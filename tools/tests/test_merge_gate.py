"""Run the merge gate of a push to main with each kind of job result, and check the job of a pull request."""
import json
import os
import pathlib
import re
import subprocess
import textwrap
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
APPLE = ("source", "ios-build")


class MergeGateTests(unittest.TestCase):
    def gate(self, selected, scope="full", ios="yes", **changed):
        workflow = (ROOT / ".github/workflows/ci.yml").read_text()
        body = re.search(r"Require each selected check to pass\n[\s\S]*?        run: \|\n((?:          .*\n)+)", workflow)[1]
        results = {name: {"result": "success" if name in selected else "skipped"} for name in APPLE}
        results |= {"route": {"result": "success", "outputs": {"scope": scope, "ios_build": ios}},
                    "portable": {"result": "success"}}
        for name, result in changed.items():
            results[name.replace("_", "-")]["result"] = result
        env = {**os.environ, "RESULTS": json.dumps(results)}
        return subprocess.run(["bash", "-e", "-c", textwrap.dedent(body)], env=env, capture_output=True).returncode == 0

    def test_a_push_to_main_needs_the_selected_apple_jobs(self):
        self.assertTrue(self.gate(APPLE))
        self.assertTrue(self.gate(("source",), ios="no"))
        self.assertTrue(self.gate((), scope="specs", ios="no"))
        for name in ("route", "portable", "source", "ios_build"):
            for result in ("failure", "cancelled", "skipped"):
                with self.subTest(job=name, result=result):
                    self.assertFalse(self.gate(APPLE, **{name: result}))

    def test_a_pull_request_runs_each_linux_check(self):
        workflow = (ROOT / ".github/workflows/pull-request.yml").read_text()
        self.assertIn("full) mode=gate ;;", workflow)
        self.assertNotIn("continue-on-error", workflow)
        check = (ROOT / "tools/check.sh").read_text()
        selected = re.search(r'elif \[ "\$mode" = gate \]; then\n((?:  .*\n)+)', check)[1]
        for command in ("run-python-tests.py --portable", "./tools/lint.sh", "deslop-please", "./tools/test-core-linux.sh"):
            self.assertIn(command, selected)


if __name__ == "__main__":
    unittest.main()
