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
    def commit_file(self, name):
        file = Path(name)
        file.parent.mkdir(parents=True, exist_ok=True)
        file.write_text("input")
        return self.commit("input " + name)

    def test_synthetic_scene_selects_both_apps(self):
        before = self.commit_file("guide.md")
        after = self.commit_file("App/NativeSyncSyntheticScene.swift")
        for inputs in (ci.MAC_BUILD_INPUTS, ci.IOS_BUILD_INPUTS):
            self.assertTrue(ci.inputs_changed((before, after), inputs))

    def test_mac_build_tracks_shared_files_and_both_sides_of_a_move(self):
        changed = lambda revisions: ci.inputs_changed(revisions, ci.MAC_BUILD_INPUTS)
        self.assertTrue(changed(None))
        first = self.commit_file("guide.md")
        docs = self.commit_file("docs/guide.md")
        self.assertFalse(changed((first, docs)))
        shared = self.commit_file("Sources/VeyrandiApplication/entry.swift")
        self.assertTrue(changed((docs, shared)))
        Path("docs/entry.swift").write_bytes(Path("Sources/VeyrandiApplication/entry.swift").read_bytes())
        Path("Sources/VeyrandiApplication/entry.swift").unlink()
        moved = self.commit("move")
        self.assertTrue(changed((shared, moved)))
        agent = self.commit_file("Sources/VeyrandiMCP/NativeAgentServer.swift")
        self.assertTrue(changed((moved, agent)))
        unit = self.commit_file("Tests/VeyrandiMacTests/EntryTests.swift")
        self.assertTrue(changed((agent, unit)))
        probe = self.commit_file("tools/test-mac.py")
        self.assertTrue(changed((unit, probe)))
        for name in ("App/SystemSurfaces/Intents/RecordEntryIntents.swift", "App/SystemSurfaces/AppIntents.xcstrings",
                     "App/SystemSurfaces/AppShortcuts.xcstrings", "Widgets/BudgetWidget.swift", "Sources/VeyrandiPresentation/Ledger/NativeLedgerSession.swift",
                     "Sources/VeyrandiUI/Capture/NativeCaptureSession+Save.swift",
                     "App/NativeMacLifeTimeComposition.swift", "Sources/VeyrandiUI/Longevity/NativeLongevitySession.swift",
                     "Sources/VeyrandiUI/Data/NativeDataExportSession.swift",
                     "Sources/VeyrandiUI/Data/NativeDataExportRetention.swift",
                     "Sources/VeyrandiUI/Data/NativeDataRestoreSession.swift",
                     "Sources/VeyrandiUI/DesignSystem/ShellTint.swift",
                     "Sources/VeyrandiUI/Finance/NativeRefundPurchaseInput.swift",
                     "Sources/VeyrandiUI/Preferences/NativeAppearanceSession.swift",
                     "Sources/VeyrandiUI/Preferences/NativeInterfaceSession.swift",
                     "Sources/VeyrandiUI/Preferences/NativeNotificationEditor.swift",
                     "Sources/VeyrandiUI/Preferences/NativeNotificationSession.swift",
                     "App/NativeNotificationComposition.swift",
                     "App/SystemSurfaces/SystemSurfacePreferenceStore.swift",
                     "Sources/VeyrandiUI/Purchases/NativePurchaseSession.swift",
                     "Sources/VeyrandiUI/OverviewTiles/NativeBlockFlow.swift",
                     "Sources/VeyrandiUI/OverviewTiles/NativeOverviewBlockLayout.swift",
                     "Sources/VeyrandiUI/OverviewTiles/NativeOverviewTileLayout.swift",
                     "Sources/VeyrandiUI/Analysis/NativeAnalysisSession.swift",
                     "Tests/VeyrandiApplicationTests/NativeEntryFixture.swift"):
            with self.subTest(path=name):
                current = self.commit_file(name)
                self.assertTrue(changed((probe, current)))
                probe = current

    def test_presentation_source_and_resources_select_both_apps(self):
        previous = self.commit_file("docs/guide.md")
        for name in ("Sources/VeyrandiPresentation/VeyrandiTypography.swift",
                     "Sources/VeyrandiPresentation/Resources/Fonts/Allo-Regular.otf"):
            with self.subTest(path=name):
                current = self.commit_file(name)
                for inputs in (ci.MAC_BUILD_INPUTS, ci.IOS_BUILD_INPUTS):
                    self.assertTrue(ci.inputs_changed((previous, current), inputs))
                previous = current

    def test_ios_build_tracks_app_targets_modules_and_the_project_graph(self):
        changed = lambda revisions: ci.inputs_changed(revisions, ci.IOS_BUILD_INPUTS)
        self.assertTrue(changed(None))
        previous = self.commit_file("docs/guide.md")
        for name in ("App/Previews/EntryPreview.swift", "Widgets/Entry.swift", "Share/Entry.swift",
                     "Sources/VeyrandiUI/Entry.swift", "project.yml", "Package.swift", "tools/build.sh"):
            with self.subTest(path=name):
                current = self.commit_file(name)
                self.assertTrue(changed((previous, current)))
                previous = current
        for name in ("Mac/Entry.swift", "Tests/VeyrandiCoreTests/EntryTests.swift", "UITests/EntryTests.swift",
                     "docs/specs/example.md"):
            with self.subTest(path=name):
                current = self.commit_file(name)
                self.assertFalse(changed((previous, current)))
                previous = current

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
        self.proposal = self.root / "docs/specs/example.md"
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
        self.event.write_text(json.dumps(payload if payload is not None else {"after": head}))
        with patch.dict(os.environ, GITHUB_EVENT_NAME=event, GITHUB_EVENT_PATH=str(self.event), GITHUB_SHA=head,
                        VEYRANDI_GREEN_BASE=self.base if before is None else before):
            return ci.source_scope(ci.event_range())

    def test_changed_and_deleted_spec_and_backlog_are_short(self):
        self.proposal.write_text("new")
        self.assertEqual(self.scope(self.commit("update")), "specs")
        self.proposal.unlink()
        self.assertEqual(self.scope(self.commit("remove")), "specs")
        (self.root / "docs/backlog.md").write_text("backlog")
        self.assertEqual(self.scope(self.commit("backlog")), "specs")
        (self.root / "docs/guide.md").write_text("guide")
        self.assertEqual(self.scope(self.commit("guide")), "full")

    def test_rename_from_code_and_a_mixed_push_use_full_checks(self):
        (self.root / "source.swift").rename(self.proposal.with_name("other.md"))
        self.assertEqual(self.scope(self.commit("rename")), "full")

    def test_symlinks_and_unknown_ranges_use_full_checks(self):
        self.proposal.unlink()
        self.proposal.symlink_to("elsewhere")
        head = self.commit("symlink")
        self.assertEqual(self.scope(head), "full")
        self.assertEqual(self.scope(head, "0" * 40), "full")
        self.assertEqual(self.scope(head, ""), "full")
        self.assertEqual(self.scope(head, self.base, event="workflow_dispatch"), "full")

    def test_a_batched_push_covers_each_merge_since_the_last_green_one(self):
        (self.root / "source.swift").write_text("red")
        red = self.commit("red source")
        self.proposal.write_text("new")
        head = self.commit("specification after it")
        self.assertEqual(self.scope(head, red), "specs")
        self.assertEqual(self.scope(head), "full")

    def test_the_green_base_is_the_newest_successful_ancestor(self):
        self.proposal.write_text("new")
        head = self.commit("next")
        self.git("checkout", "-qb", "other", self.base)
        (self.root / "other").write_text("other")
        other = self.commit("not an ancestor")
        run = {"event": "push", "head_branch": "main", "conclusion": "success",
               "head_repository": {"full_name": "po4yka/veyrandi"}, "head_sha": self.base}
        with patch.dict(os.environ, GITHUB_REPOSITORY="po4yka/veyrandi", GITHUB_SHA=head):
            for runs, expected in (([{**run, "head_sha": other}, run], self.base), ([{**run, "head_sha": head}], ""),
                                   ([{**run, "conclusion": "failure"}], ""), ([{**run, "event": "schedule"}], ""), ([], "")):
                with self.subTest(runs=runs), patch.object(ci, "github", return_value={"workflow_runs": runs}):
                    self.assertEqual(ci.green_base(), expected)
            with patch.object(ci, "github", side_effect=subprocess.TimeoutExpired("gh", 15)):
                self.assertEqual(ci.green_base(), "")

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
            self.assertRegex(cold, "^swift-package-[0-9a-f]{64}-[0-9a-f]{64}$")
            self.assertEqual(ci.package_key(), cold)
            Path("temporary.log").write_text("outside the package")
            self.assertEqual(ci.package_key(), cold)
            source.write_text("let value = 2")
            self.assertEqual(ci.package_key(), "disabled")
            self.commit("change source")
            edited = ci.package_key()
            self.assertNotEqual(edited, cold)
            # A source edit keeps the toolchain prefix, so the older build is restored and updated.
            self.assertEqual(edited.rsplit("-", 1)[0], cold.rsplit("-", 1)[0])
            graph["targets"][0]["sources"] = ["Added.swift", "Example.swift"]
            (target / "Added.swift").write_text("let added = 1")
            self.commit("add source")
            added = ci.package_key()
            self.assertNotEqual(added, edited)
            self.assertEqual(added.rsplit("-", 1)[0], cold.rsplit("-", 1)[0])
            # A restored build does not copy an added resource, so this change starts a new build.
            resource = target / "Added.json"
            graph["targets"][0]["resources"] = [{"path": str(resource), "rule": {"process": {}}}]
            resource.write_text("{}")
            self.commit("add resource")
            edited = ci.package_key()
            self.assertNotEqual(edited.rsplit("-", 1)[0], cold.rsplit("-", 1)[0])
            test.unlink()
            self.commit("remove test")
            self.assertNotEqual(ci.package_key(), edited)
            graph["dependencies"] = ["external"]
            self.assertEqual(ci.package_key(), "disabled")

    def test_shared_pins_refuse_missing_duplicate_or_different_dependencies(self):
        lock = json.loads((SCRIPT.parents[1] / "Package.resolved").read_bytes())
        Path("Package.resolved").write_text(json.dumps(lock))
        workspace = ci.WORKSPACE_LOCK
        workspace.parent.mkdir(parents=True)
        workspace.write_bytes((SCRIPT.parents[1] / workspace).read_bytes())
        self.assertEqual(set(ci.shared_package_pins()), {p["identity"] for p in lock["pins"]})
        pin, *others = lock["pins"]
        state = pin["state"]
        for case, pins in {
            "missing": others,
            "duplicate": [*others, pin, pin],
            "url": [*others, dict(pin, location="https://example.org/example.git")],
            "identity": [*others, dict(pin, identity="another")],
            "revision": [*others, dict(pin, state=dict(state, revision="1" * 40))],
            "version": [*others, dict(pin, state=dict(state, version="0.0.1"))],
        }.items():
            with self.subTest(case=case):
                workspace.write_text(json.dumps(dict(lock, pins=pins)))
                with self.assertRaises(ValueError):
                    ci.shared_package_pins()

    def test_cache_prefix_binds_transitive_revisions_and_requires_exact_dependencies(self):
        url = "https://example.org/sdk.git"
        dep = {"type": "sourceControl", "identity": "sdk", "url": url, "requirement": {"exact": ["1.0.0"]}}
        graph = {"dependencies": [dep], "targets": [{"type": "library", "path": "Sources/Example"}]}
        self.commit_file("Sources/Example/File.swift")
        direct = {"identity": "sdk", "location": url, "kind": "remoteSourceControl",
                  "state": {"version": "1.0.0", "revision": "a" * 40}}
        transit = dict(direct, identity="helper", location="https://example.org/helper.git")
        ci.WORKSPACE_LOCK.parent.mkdir(parents=True)
        actual = subprocess.check_output

        def output(command, **opts):
            if command[0] == "git":
                return actual(command, **opts)
            return json.dumps(graph).encode() if command[0] == "swift" else b"pinned"

        with patch.object(subprocess, "check_output", side_effect=output):
            self.assertEqual(ci.package_key(), "disabled")
            for revision in ("b", "c"):
                transit["state"] = dict(direct["state"], revision=revision * 40)
                lock = json.dumps({"version": 3, "pins": [direct, transit]})
                Path("Package.resolved").write_text(lock)
                self.commit("host lock")
                self.assertEqual(ci.package_key(), "disabled")
                ci.WORKSPACE_LOCK.write_text(lock)
                self.commit("same workspace lock")
                key = ci.package_key()
                self.assertRegex(key, "^swift-package-[0-9a-f]{64}-[0-9a-f]{64}$")
                if revision == "b":
                    previous = key
                else:
                    self.assertNotEqual(previous.rsplit("-", 1)[0], key.rsplit("-", 1)[0])
            dep["requirement"] = {"exact": ["2.0.0"]}
            self.assertEqual(ci.package_key(), "disabled")
            dep["requirement"] = {"range": ["1.0.0", "2.0.0"]}
            self.assertEqual(ci.package_key(), "disabled")
            graph["dependencies"] = [{"type": "fileSystem", "path": "../other"}]
            self.assertEqual(ci.package_key(), "disabled")

    def test_source_times_follow_content(self):
        first = Path("First.swift")
        second = Path("Second.swift")
        first.write_text("let value = 1")
        second.write_text("let value = 1")
        self.commit("sources")
        ci.align_source_times()
        same = first.stat().st_mtime
        self.assertEqual(second.stat().st_mtime, same)
        self.assertLess(same, 1e9 + 3e8)
        first.write_text("let value = 1")
        ci.align_source_times()
        self.assertEqual(first.stat().st_mtime, same)
        second.write_text("let value = 2")
        self.commit("edit")
        ci.align_source_times()
        self.assertEqual(first.stat().st_mtime, same)
        self.assertNotEqual(second.stat().st_mtime, same)


class HostReuseTests(unittest.TestCase):
    def test_only_a_successful_push_host_job_at_this_main_revision_qualifies(self):
        sha = "c" * 40
        env = {"GITHUB_EVENT_NAME": "schedule", "GITHUB_SHA": sha, "GITHUB_REF": "refs/heads/main",
               "GITHUB_REPOSITORY": "po4yka/veyrandi"}
        run = {"id": 13, "run_attempt": 2, "path": ".github/workflows/ci.yml", "head_branch": "main",
               "head_repository": {"full_name": env["GITHUB_REPOSITORY"]}, "event": "push", "head_sha": sha,
               "status": "completed", "conclusion": "success"}
        key = "a" * 64
        proof = {"name": "host-check-2-" + key, "expired": False}
        checks = [{"name": name, "conclusion": "success"} for name in
                  ("Check source, specifications, and tests", "Publish verified host identity")]
        job = {"name": "Check Apple source and package tests", "status": "completed", "conclusion": "success",
               "steps": checks}
        cases = [({}, [job], [proof], True), ({"head_sha": "f" * 40}, [job], [proof], False),
                 ({"head_repository": {"full_name": "example/fork"}}, [job], [proof], False),
                 ({}, [dict(job, conclusion="skipped")], [proof], False), ({}, [job, job], [proof], False),
                 ({}, [dict(job, steps=checks[:1])], [proof], False),
                 ({}, [job], [dict(proof, expired=True)], False), ({}, [job], [], False),
                 ({}, [job], [dict(proof, name="host-check-2-" + "b" * 64)], False),
                 ({}, [job], [dict(proof, name="host-check-1-" + key)], False)]
        with patch.dict(os.environ, env), patch.object(ci, "git", return_value=sha.encode()):
            for change, jobs, proofs, expected in cases:
                with self.subTest(change=change, jobs=jobs, proofs=proofs), patch.object(ci, "github", side_effect=[
                        {"workflow_runs": [dict(run, **change)]}, {"jobs": jobs}, {"artifacts": proofs}]):
                    self.assertEqual(ci.reuse_host(key), expected)
            with patch.object(ci, "github", side_effect=subprocess.TimeoutExpired("gh", 15)):
                self.assertFalse(ci.reuse_host(key))
            self.assertFalse(ci.reuse_host("disabled"))

    def test_image_and_installed_tool_versions_bind_the_host_identity(self):
        env = {"ImageOS": "macos", "ImageVersion": "20261201", "DEVELOPER_DIR": "/test/Xcode"}
        with patch.dict(os.environ, env, clear=True), patch.object(ci.subprocess, "check_output", return_value=b"pinned"):
            prior = ci.host_key()
            self.assertRegex(prior, "^[0-9a-f]{64}$")
            self.assertEqual(ci.host_key(), prior)
            with patch.dict(os.environ, ImageVersion="20261202"):
                self.assertNotEqual(ci.host_key(), prior)
            with patch.object(ci.subprocess, "check_output", side_effect=lambda cmd, **_: b"new" if cmd[0] == "node" else b"pinned"):
                self.assertNotEqual(ci.host_key(), prior)
            with patch.dict(os.environ, ImageOS=""):
                self.assertEqual(ci.host_key(), "disabled")
