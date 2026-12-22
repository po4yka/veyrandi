"""Run the merge gate script of the workflow with each kind of job result."""
import json
import os
import pathlib
import re
import subprocess
import textwrap
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
LINUX = ("swift-lint", "core-tests")
APPLE = ("source", "ios-build")


class MergeGateTests(unittest.TestCase):
    def gate(self, event, selected, scope="full", ios="yes", fork="false", **changed):
        workflow = (ROOT / ".github/workflows/ci.yml").read_text()
        body = re.search(r"Require each selected check to pass\n.*?        run: \|\n((?:          .*\n)+)", workflow, re.DOTALL)[1]
        results = {name: {"result": "success" if name in selected else "skipped"} for name in (*LINUX, *APPLE)}
        results |= {"route": {"result": "success", "outputs": {"scope": scope, "ios_build": ios}},
                    "portable": {"result": "success"}}
        for name, result in changed.items():
            results[name.replace("_", "-")]["result"] = result
        env = {**os.environ, "RESULTS": json.dumps(results), "FORK": fork, "GITHUB_EVENT_NAME": event}
        return subprocess.run(["bash", "-e", "-c", textwrap.dedent(body)], env=env, capture_output=True).returncode == 0

    def test_a_pull_request_needs_the_linux_checks_and_no_apple_job(self):
        self.assertTrue(self.gate("pull_request", LINUX))
        self.assertFalse(self.gate("pull_request", LINUX, fork="true"))
        for name in ("route", "portable", "swift_lint", "core_tests"):
            for result in ("failure", "cancelled", "skipped"):
                with self.subTest(job=name, result=result):
                    self.assertFalse(self.gate("pull_request", LINUX, **{name: result}))

    def test_a_push_to_main_also_needs_the_selected_apple_jobs(self):
        self.assertTrue(self.gate("push", LINUX + APPLE))
        self.assertTrue(self.gate("push", (*LINUX, "source"), ios="no"))
        self.assertFalse(self.gate("push", LINUX))
        for name in ("source", "ios_build", "core_tests"):
            with self.subTest(job=name):
                self.assertFalse(self.gate("push", LINUX + APPLE, **{name: "failure"}))

    def test_a_specification_change_needs_only_the_contracts(self):
        for event in ("pull_request", "push"):
            self.assertTrue(self.gate(event, (), scope="specs", ios="no"))
            self.assertFalse(self.gate(event, (), scope="specs", ios="no", portable="failure"))


if __name__ == "__main__":
    unittest.main()
