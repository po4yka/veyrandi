import importlib.util
import json
import os
from pathlib import Path
import subprocess
import tempfile
import unittest
from unittest.mock import patch


SCRIPT = Path(__file__).resolve().parents[1] / "ci-source.py"
spec = importlib.util.spec_from_file_location("ci_source", SCRIPT)
ci = importlib.util.module_from_spec(spec)
spec.loader.exec_module(ci)


class SourceRangeTests(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        self.addCleanup(os.chdir, Path.cwd())
        os.chdir(self.root)
        self.git("init", "-qb", "main")
        self.git("config", "user.name", "Test")
        self.git("config", "user.email", "test@example.org")
        self.git("config", "commit.gpgsign", "false")
        self.git("config", "core.hooksPath", os.devnull)
        self.proposal = self.root / "openspec/changes/example/proposal.md"
        self.proposal.parent.mkdir(parents=True)
        self.proposal.write_text("proposal")
        (self.root / "source.swift").write_text("source")
        self.base = self.commit("initial")
        self.event = self.root / ".git/event.json"

    def git(self, *args):
        return subprocess.check_output(["git", *args], text=True).strip()

    def commit(self, message):
        self.git("add", "-A")
        self.git("commit", "-qm", message)
        return self.git("rev-parse", "HEAD")

    def scope(self, head, before=None, event="push", payload=None):
        self.event.write_text(json.dumps(payload if payload is not None else {"after": head, "before": before or self.base}))
        with patch.dict(os.environ, GITHUB_EVENT_NAME=event, GITHUB_EVENT_PATH=str(self.event), GITHUB_SHA=head):
            return ci.source_scope(ci.event_range())

    def test_changed_and_deleted_active_proposal_are_short(self):
        self.proposal.write_text("new")
        self.assertEqual(self.scope(self.commit("update")), "specs")
        self.proposal.unlink()
        self.assertEqual(self.scope(self.commit("remove")), "specs")

    def test_rename_from_code_and_a_mixed_push_use_full_checks(self):
        (self.root / "source.swift").rename(self.proposal.with_name("tasks.md"))
        self.assertEqual(self.scope(self.commit("rename")), "full")

    def test_symlinks_and_unknown_ranges_use_full_checks(self):
        self.proposal.unlink()
        self.proposal.symlink_to("elsewhere")
        head = self.commit("symlink")
        self.assertEqual(self.scope(head), "full")
        self.assertEqual(self.scope(head, "0" * 40), "full")
        self.assertEqual(self.scope(head, self.base, event="workflow_dispatch"), "full")

    def test_pins_the_pr_merge_parents(self):
        self.git("checkout", "-qb", "proposal")
        self.proposal.write_text("new")
        tip = self.commit("propose")
        self.git("checkout", "-q", "main")
        self.git("merge", "-q", "--no-ff", "--no-edit", "proposal")
        head = self.git("rev-parse", "HEAD")
        payload = {"pull_request": {"base": {"sha": self.base}, "head": {"sha": tip}}}
        self.assertEqual(self.scope(head, event="pull_request", payload=payload), "specs")
        payload["pull_request"]["head"]["sha"] = self.base
        self.assertEqual(self.scope(head, event="pull_request", payload=payload), "full")


    def test_secret_scan_covers_intermediate_commits_and_full_fallback(self):
        self.proposal.write_text("intermediate")
        intermediate = self.commit("temporary")
        self.proposal.write_text("final")
        head = self.commit("final")
        self.assertIn(intermediate, self.git("rev-list", self.base + ".." + head).splitlines())
        with patch.object(ci.subprocess, "call", return_value=1) as scan:
            self.assertEqual(ci.scan_secrets((self.base, head)), 1)
            self.assertIn(f"--log-opts=--full-history -m {self.base}..{head}", scan.call_args.args[0])
            ci.scan_secrets(None)
            self.assertIn("--log-opts=--all --full-history -m", scan.call_args.args[0])

    def test_incomplete_history_fails_before_scanning(self):
        with patch.object(ci, "git", return_value=b"true"), self.assertRaisesRegex(SystemExit, "complete history"):
            ci.scan_secrets(None)


    def test_package_key_changes_for_source_edits_and_removed_tests(self):
        target = Path("Sources/Example")
        tests = Path("Tests/ExampleTests")
        target.mkdir(parents=True)
        tests.mkdir(parents=True)
        source = target / "Example.swift"
        source.write_text("let value = 1")
        test = tests / "ExampleTests.swift"
        test.write_text("test")
        self.commit("package")
        graph = {"dependencies": [], "targets": [{"type": "library", "path": str(target)},
                                                 {"type": "test", "path": str(tests)}]}
        actual = subprocess.check_output

        def output(command, **opts):
            if command[0] == "git":
                return actual(command, **opts)
            return json.dumps(graph).encode() if command[0] == "swift" else b"pinned"

        with patch.object(subprocess, "check_output", side_effect=output):
            cold = ci.package_key()
            self.assertRegex(cold, "^swift-package-[0-9a-f]{64}$")
            self.assertEqual(ci.package_key(), cold)
            Path("temporary.log").write_text("outside the package")
            self.assertEqual(ci.package_key(), cold)
            source.write_text("let value = 2")
            self.assertEqual(ci.package_key(), "disabled")
            self.commit("change source")
            edited = ci.package_key()
            self.assertNotEqual(edited, cold)
            test.unlink()
            self.commit("remove test")
            self.assertNotEqual(ci.package_key(), edited)
            graph["dependencies"] = ["external"]
            self.assertEqual(ci.package_key(), "disabled")


class HostReuseTests(unittest.TestCase):
    def test_only_a_successful_push_host_job_at_this_main_revision_qualifies(self):
        sha = "c" * 40
        env = {"GITHUB_EVENT_NAME": "schedule", "GITHUB_SHA": sha, "GITHUB_REF": "refs/heads/main",
               "GITHUB_REPOSITORY": "po4yka/veyrandi"}
        run = {"id": 13, "run_attempt": 2, "path": ".github/workflows/ci.yml", "head_branch": "main",
               "head_repository": {"full_name": env["GITHUB_REPOSITORY"]}, "event": "push", "head_sha": sha,
               "status": "completed", "conclusion": "success"}
        job = {"name": "Check Apple source and package tests", "status": "completed", "conclusion": "success"}
        cases = [({}, [job], True), ({"head_sha": "f" * 40}, [job], False),
                 ({"head_repository": {"full_name": "example/fork"}}, [job], False),
                 ({}, [dict(job, conclusion="skipped")], False), ({}, [job, job], False)]
        with patch.dict(os.environ, env), patch.object(ci, "git", return_value=sha.encode()):
            for change, jobs, expected in cases:
                with self.subTest(change=change, jobs=jobs), patch.object(
                        ci, "github", side_effect=[{"workflow_runs": [dict(run, **change)]}, {"jobs": jobs}]):
                    self.assertEqual(ci.reuse_host(), expected)
            with patch.object(ci, "github", side_effect=subprocess.TimeoutExpired("gh", 15)):
                self.assertFalse(ci.reuse_host())
