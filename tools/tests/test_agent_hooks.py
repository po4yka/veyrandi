"""Test the shared Claude Code and Codex hooks at their command boundary: hook JSON in, hook JSON out."""

import concurrent.futures
import json
import os
import shutil
import subprocess
import sys
import tempfile
import textwrap
import unittest
from pathlib import Path


ROOT = Path(__file__).resolve().parents[2]
SCRIPT = ROOT / "tools/agent-hooks.py"
# A hook can start without the mise environment, so the script must run on the macOS system Python.
PYTHON = "/usr/bin/python3" if Path("/usr/bin/python3").exists() else sys.executable
# Fixtures build the owner marker from parts, so marker scanners do not report this file.
MARKER = "TO" + "DO"


class HookCheckout:
    """A temporary Git checkout with the repository lint settings."""

    def __init__(self):
        self.directory = tempfile.TemporaryDirectory(prefix="claude-hooks-")
        self.root = Path(self.directory.name).resolve()
        for name in (".swiftlint.yml", ".swift-format"):
            shutil.copy2(ROOT / name, self.root / name)
        subprocess.run(["git", "init", "-q"], cwd=self.root, check=True)
        subprocess.run(["git", "config", "user.email", "hooks@example.invalid"], cwd=self.root, check=True)
        subprocess.run(["git", "config", "user.name", "Hook Test"], cwd=self.root, check=True)
        subprocess.run(["git", "config", "commit.gpgsign", "false"], cwd=self.root, check=True)

    def close(self):
        self.directory.cleanup()

    def write(self, relative, text):
        path = self.root / relative
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text)
        return path

    def commit(self):
        subprocess.run(["git", "add", "."], cwd=self.root, check=True)
        subprocess.run(["git", "commit", "-q", "-m", "Initial"], cwd=self.root, check=True)

    def fake_tool(self, relative, body):
        path = self.write(relative, body)
        path.chmod(0o755)

    def run(self, event, payload, environment=None, project_variable=True, cwd=None):
        hidden = {"VEYRANDI_SIMULATOR_ID", "CLAUDE_PROJECT_DIR"}
        env = {key: value for key, value in os.environ.items() if key not in hidden}
        if project_variable:
            env["CLAUDE_PROJECT_DIR"] = str(self.root)
        env.update(environment or {})
        return subprocess.run(
            [PYTHON, str(SCRIPT), event], input=json.dumps(payload), capture_output=True, text=True,
            cwd=cwd or self.root, env=env, timeout=180, check=False,
        )

    def patch(self, text, session="s1", cwd=None, environment=None):
        """Send a Codex apply_patch edit; the test writes the resulting files first."""
        payload = {"session_id": session, "hook_event_name": "PostToolUse", "tool_name": "apply_patch",
                   "tool_input": {"command": text}, "cwd": str(cwd or self.root)}
        return self.run("post-edit", payload, environment=environment, project_variable=False, cwd=cwd)

    def edit(self, relative, text, session="s1"):
        path = self.write(relative, text)
        payload = {
            "session_id": session, "hook_event_name": "PostToolUse", "tool_name": "Write",
            "tool_input": {"file_path": str(path), "content": text},
        }
        return self.run("post-edit", payload)

    def stop(self, session="s1", active=False):
        return self.run("stop", {"session_id": session, "hook_event_name": "Stop", "stop_hook_active": active})


class HookTestCase(unittest.TestCase):
    def setUp(self):
        self.checkout = HookCheckout()
        self.addCleanup(self.checkout.close)

    def output(self, result):
        self.assertEqual(result.returncode, 0, result.stderr)
        return json.loads(result.stdout) if result.stdout.strip() else None

    def context(self, result):
        output = self.output(result)
        if output is None:
            self.fail("The hook returned no context")
        self.assertNotIn("decision", output)
        return output["hookSpecificOutput"]["additionalContext"]

    def reason(self, result):
        output = self.output(result)
        if output is None:
            self.fail("The hook returned no feedback")
        self.assertEqual(output["decision"], "block")
        return output["reason"]


class SessionStartTests(HookTestCase):
    def test_names_worktrees_whose_branch_is_merged(self):
        self.checkout.write("docs/notes.md", "Notes\n")
        self.checkout.commit()
        for name in ("merged-work", "open-work", "new-session"):
            subprocess.run(["git", "worktree", "add", "-q", "-b", name, str(self.checkout.root / ".claude/worktrees" / name)],
                           cwd=self.checkout.root, check=True)
        for name in ("merged-work", "open-work"):
            tree = self.checkout.root / ".claude/worktrees" / name
            (tree / "docs/notes.md").write_text(f"Notes of {name}\n")
            subprocess.run(["git", "commit", "-q", "-am", name], cwd=tree, check=True)
        subprocess.run(["git", "merge", "-q", "--no-ff", "-m", "Merge", "merged-work"], cwd=self.checkout.root, check=True)
        subprocess.run(["git", "worktree", "add", "-q", "--detach", str(self.checkout.root / ".claude/worktrees/detached"),
                        "merged-work"], cwd=self.checkout.root, check=True)
        with tempfile.TemporaryDirectory() as outside:
            subprocess.run(["git", "worktree", "add", "-q", "--detach", str(Path(outside) / "elsewhere")],
                           cwd=self.checkout.root, check=True)
            text = self.context(self.checkout.run("session-start", {"session_id": "s1"}))
        merged = text.split("Worktrees whose branch is merged: ")[1].split(".")[0].split(", ")
        self.assertEqual(sorted(merged), ["detached", "merged-work"])

    def test_simulator_from_mise_local_settings(self):
        self.checkout.fake_tool("bin/mise", "#!/bin/sh\necho '{\"VEYRANDI_SIMULATOR_ID\": \"mise-device\"}'\n")
        path = str(self.checkout.root / "bin") + os.pathsep + os.environ["PATH"]
        text = self.context(self.checkout.run("session-start", {"session_id": "s1"}, {"PATH": path}))
        self.assertIn("VEYRANDI_SIMULATOR_ID comes from .mise.local.toml", text)

    def test_names_changes_with_every_task_done(self):
        self.checkout.write("openspec/changes/alpha/tasks.md", "- [x] 1.1 One\n- [ ] 1.2 Two\n")
        self.checkout.write("openspec/changes/beta/tasks.md", "- [x] 1.1 One\n  - [x] 1.2 Two\n")
        self.checkout.write("openspec/changes/gamma/proposal.md", "No tasks yet\n")
        text = self.context(self.checkout.run("session-start", {"session_id": "s1"}))
        self.assertIn("Every task is done in beta.", text)
        self.assertNotIn("alpha.", text)

    def test_reports_active_change_count_and_progress_command(self):
        self.checkout.write("openspec/changes/alpha/tasks.md", "- [x] 1.1 One\n- [ ] 1.2 Two\n- [x] 1.3 Three\n")
        self.checkout.write("openspec/changes/archive/2026-01-01-old/tasks.md", "- [x] 1.1 Done\n")
        result = self.checkout.run("session-start", {"session_id": "s1", "source": "startup"})
        context = self.context(result)
        self.assertEqual(json.loads(result.stdout)["hookSpecificOutput"]["hookEventName"], "SessionStart")
        self.assertIn("Active OpenSpec changes: 1.", context)
        self.assertIn("./tools/openspec.sh list --json", context)
        self.assertNotIn("alpha", context)
        self.assertNotIn("old", context)
        self.assertIn("VEYRANDI_SIMULATOR_ID is not set", context)

    def test_reports_dedicated_simulator(self):
        result = self.checkout.run("session-start", {"session_id": "s1"}, {"VEYRANDI_SIMULATOR_ID": "ABC"})
        context = self.context(result)
        self.assertIn("VEYRANDI_SIMULATOR_ID is set", context)
        self.assertIn("Active OpenSpec changes: 0.", context)

    def test_large_inventory_keeps_context_bounded_and_environment_warnings(self):
        for index in range(250):
            (self.checkout.root / "openspec/changes" / f"change-{index}").mkdir(parents=True)
        self.checkout.write("openspec/changes/archive/old/tasks.md", "- [x] Done\n")
        self.checkout.write("project.yml", "name: Veyrandi\n")
        context = self.context(self.checkout.run("session-start", {"session_id": "s1"}))
        self.assertIn("Active OpenSpec changes: 250.", context)
        self.assertIn("./tools/openspec.sh list --json", context)
        self.assertNotIn("change-", context)
        self.assertIn("VEYRANDI_SIMULATOR_ID is not set", context)
        self.assertIn("Swift LSP index is not prepared", context)
        self.assertLess(len(context), 1000)


class SwiftEditTests(HookTestCase):
    def test_edit_keeps_source_for_batch_validation(self):
        text = "struct Sample {\nlet value: Any = 1\nvar number: Int { value as! Int }\n}\n"
        result = self.checkout.edit("Sources/Core/Sample.swift", text)
        self.assertIsNone(self.output(result))
        self.assertEqual((self.checkout.root / "Sources/Core/Sample.swift").read_text(), text)

    def test_clean_file_returns_no_feedback(self):
        result = self.checkout.edit("Sources/Core/Clean.swift", "struct Clean {\n    let value = 1\n}\n")
        self.assertIsNone(self.output(result))

    def test_migration_api_adds_policy_reminder_without_block(self):
        text = textwrap.dedent("""\
            import SwiftData

            enum StorePlan: SchemaMigrationPlan {
                static var schemas: [any VersionedSchema.Type] { [] }
                static var stages: [MigrationStage] { [] }
            }
            """)
        context = self.context(self.checkout.edit("Sources/Store/StorePlan.swift", text))
        self.assertIn("pre-release data policy", context)

    def catalog(self, value):
        return json.dumps({"sourceLanguage": "en", "strings": {value: {}}}) + "\n"

    def test_catalog_edit_that_adds_a_layout_caption_gets_screen_text_feedback(self):
        text = self.catalog("The rows below show each cost.")
        context = self.context(self.checkout.edit("Sources/App/Localizable.xcstrings", text))
        self.assertIn("Simplicity standard", context)
        self.assertIn("layout-pointer", context)

    def test_catalog_edit_that_adds_a_greeting_gets_the_copy_rule_not_a_layout_fix(self):
        text = self.catalog("Good morning, Anna")
        context = self.context(self.checkout.edit("Sources/App/Localizable.xcstrings", text))
        self.assertIn("greeting", context)
        self.assertIn("breaks a screen text rule", context)
        self.assertNotIn("explains the layout (", context)

    def test_catalog_edit_with_content_text_has_no_feedback(self):
        text = self.catalog("Amounts are hidden")
        self.assertIsNone(self.output(self.checkout.edit("Sources/App/Localizable.xcstrings", text)))

    def test_edit_that_keeps_existing_migration_api_has_no_reminder(self):
        old = "enum StorePlan {\n    static var schemas: [any VersionedSchema.Type] { [] }\n}\n"
        new = "enum StorePlan {\n    static var schemas: [any VersionedSchema.Type] { [] }\n    static let name = \"plan\"\n}\n"
        path = self.checkout.write("Sources/Store/StorePlan.swift", new)
        payload = {"session_id": "s1", "tool_name": "Edit",
                   "tool_input": {"file_path": str(path), "old_string": old, "new_string": new}}
        self.assertIsNone(self.output(self.checkout.run("post-edit", payload)))

    def test_added_comments_get_the_adr_note(self):
        text = "/// A sample.\nstruct Sample {\n    // Explain the value.\n    let link = \"https://example.com\"\n}\n"
        context = self.context(self.checkout.edit("Sources/Core/Sample.swift", text))
        self.assertIn("docs/adr/0001-no-code-comments.md", context)
        self.assertIn("/// A sample.", context)
        self.assertIn("// Explain the value.", context)
        self.assertNotIn("example.com", context)

    def test_codex_patch_that_adds_a_mark_line_gets_the_adr_note(self):
        self.checkout.write("Sources/Core/Sample.swift", "struct Sample {}\n\n// MARK: - Actions\n")
        self.checkout.commit()
        self.checkout.write("Sources/Core/Sample.swift", "struct Sample {}\n\n// MARK: - Actions\n// MARK: - Rows\n")
        patch = ("*** Begin Patch\n*** Update File: Sources/Core/Sample.swift\n@@\n// MARK: - Actions\n"
                 "+// MARK: - Rows\n*** End Patch\n")
        context = self.context(self.checkout.patch(patch))
        self.assertIn("// MARK: - Rows", context)
        self.assertNotIn("// MARK: - Actions", context)

    def test_string_slashes_and_tool_directives_have_no_comment_note(self):
        text = "// swiftlint:disable:next force_unwrapping\nlet link = URL(string: \"https://example.com\")!\n"
        self.assertIsNone(self.output(self.checkout.edit("Sources/Core/Link.swift", text)))

    def test_edit_that_keeps_an_existing_comment_has_no_comment_note(self):
        old = "struct Sample {\n    // Keep this.\n}\n"
        new = "struct Sample {\n    // Keep this.\n    let value = 1\n}\n"
        path = self.checkout.write("Sources/Core/Sample.swift", new)
        payload = {"session_id": "s1", "tool_name": "Edit",
                   "tool_input": {"file_path": str(path), "old_string": old, "new_string": new}}
        self.assertIsNone(self.output(self.checkout.run("post-edit", payload)))

    def test_rewrite_that_keeps_a_committed_comment_has_no_comment_note(self):
        self.checkout.write("Sources/Core/Sample.swift", "struct Sample {\n    // Keep this.\n}\n")
        self.checkout.commit()
        text = "struct Sample {\n    // Keep this.\n    let value = 1\n}\n"
        self.assertIsNone(self.output(self.checkout.edit("Sources/Core/Sample.swift", text)))

    def test_swift_outside_lint_roots_is_ignored(self):
        text = "struct Loose {\nlet value: Any = 1\n}\n"
        self.assertIsNone(self.output(self.checkout.edit("docs/Loose.swift", text)))
        self.assertEqual((self.checkout.root / "docs/Loose.swift").read_text(), text)


class ScreenNoteTests(HookTestCase):
    def test_first_screen_edit_of_each_session_gets_one_design_note(self):
        context = self.context(self.checkout.edit("App/Screen.swift", "struct Screen {}\n"))
        self.assertIn("App/Screen.swift is the first screen file", context)
        self.assertIn("DESIGN.md", context)
        self.assertIn("design-review", context)
        self.assertIn("ios-accessibility", context)
        self.assertIsNone(self.output(self.checkout.edit("Mac/Other.swift", "struct Other {}\n")))
        self.assertIn("design-review", self.context(self.checkout.edit("Mac/Other.swift", "struct Other {}\n", "s2")))

    def test_screen_text_in_the_interface_module_gets_the_design_note(self):
        text = json.dumps({"sourceLanguage": "en", "strings": {"Amounts are hidden": {}}}) + "\n"
        context = self.context(self.checkout.edit("Sources/VeyrandiUI/Localizable.xcstrings", text))
        self.assertIn("design-review", context)

    def test_core_source_and_screen_resource_get_no_design_note(self):
        self.assertIsNone(self.output(self.checkout.edit("Sources/Core/Model.swift", "struct Model {}\n")))
        self.assertIsNone(self.output(self.checkout.edit("App/Info.plist", "<plist/>\n")))


class ProjectAndContractEditTests(HookTestCase):
    def test_edit_batch_tracks_paths_without_starting_validators(self):
        self.checkout.commit()
        sentinel = (f"#!{sys.executable}\nfrom pathlib import Path\n"
                    "with Path('validators-called').open('a') as output: output.write(__file__ + '\\n')\n"
                    "raise SystemExit(1)\n")
        for tool in ("xcrun", "swiftlint", "xcodegen", "actionlint", "zizmor", "plutil"):
            self.checkout.fake_tool("bin/" + tool, sentinel)
        for tool in ("verify-project.py", "openspec.sh", "verify-skills.py"):
            self.checkout.fake_tool("tools/" + tool, sentinel)
        files = {
            "Sources/Core/Loose.swift": "struct Loose {\nlet value = 1\n}  \n",
            "project.yml": "name: Veyrandi  \n",
            "openspec/changes/alpha/proposal.md": "# Proposal  \n",
            "openspec/changes/alpha/design.md": "# Design  \n",
            ".agents/skills/example/SKILL.md": "# Skill  \n",
            "skills-lock.json": "{}  \n",
            ".github/workflows/ci.yml": "name: CI  \n",
            "App/Bad.plist": "not a plist  \n",
        }
        for path, text in files.items():
            self.checkout.write(path, text)
        patch = "*** Begin Patch\n" + "".join(
            f"*** Add File: {path}\n" + "".join(f"+{line}\n" for line in text.splitlines())
            for path, text in files.items()) + "*** End Patch\n"
        result = self.checkout.patch(patch, environment={
            "PATH": str(self.checkout.root / "bin") + os.pathsep + os.environ["PATH"],
        })
        calls = self.checkout.root / "validators-called"
        self.assertFalse(calls.exists(), calls.read_text() if calls.exists() else "")
        self.assertIsNone(self.output(result))
        self.assertEqual((self.checkout.root / "Sources/Core/Loose.swift").read_text(), files["Sources/Core/Loose.swift"])
        reason = self.reason(self.checkout.stop())
        for path in files:
            self.assertIn(path, reason)

    def test_missing_tool_skips_check_without_traceback(self):
        empty = self.checkout.root / "empty-bin"
        empty.mkdir()
        path = self.checkout.write("App/Bad.plist", "not a plist")
        payload = {"session_id": "s1", "tool_name": "Write", "tool_input": {"file_path": str(path)}}
        result = self.checkout.run("post-edit", payload, {"PATH": str(empty)})
        self.assertIsNone(self.output(result))
        self.assertEqual(result.stderr, "")

    def test_invalid_hook_input_returns_nothing(self):
        for text in ("[]", "not json"):
            result = subprocess.run([PYTHON, str(SCRIPT), "post-edit"], input=text, capture_output=True, text=True,
                                    env={**os.environ, "CLAUDE_PROJECT_DIR": str(self.checkout.root)},
                                    timeout=10, check=False)
            self.assertEqual((result.returncode, result.stdout, result.stderr), (0, "", ""))

    def test_path_outside_checkout_is_ignored(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "Outside.plist"
            path.write_text("not a plist")
            payload = {"session_id": "s1", "tool_name": "Write", "tool_input": {"file_path": str(path)}}
            self.assertIsNone(self.output(self.checkout.run("post-edit", payload)))


class StopTests(HookTestCase):
    def setUp(self):
        super().setUp()
        self.checkout.write("SnapshotTests/CardTests.swift", "struct CardTests {\n    let name = \"card\"\n}\n")
        self.checkout.write("docs/notes.md", "Notes\n")
        self.checkout.commit()

    def test_reports_findings_one_time(self):
        self.checkout.edit("SnapshotTests/CardTests.swift", textwrap.dedent(f"""\
            struct CardTests {{
                let name = "card"
                let mode = Mode(record: .all)
                // {MARKER} fix the frame
                // {MARKER}(po4yka): keep this owned note
            }}
            """))
        reason = self.reason(self.checkout.stop())
        self.assertIn("record: .all", reason)
        self.assertIn(f"{MARKER} fix the frame", reason)
        self.assertNotIn(f"not in Swift code: // {MARKER}(po4yka)", reason)
        self.assertIn(f"Swift comment (docs/adr/0001-no-code-comments.md): // {MARKER}(po4yka)", reason)
        self.assertIsNone(self.output(self.checkout.stop()))

    def test_new_swift_comment_blocks_the_stop_and_a_committed_one_does_not(self):
        self.checkout.write("Sources/Core/Total.swift", "// kept note\nlet total = 1\n")
        self.checkout.commit()
        self.checkout.edit("Sources/Core/Total.swift", "// kept note\n/// Adds one.\nlet total = 1 // inline note\n")
        reason = self.reason(self.checkout.stop())
        self.assertIn("Swift comment (docs/adr/0001-no-code-comments.md): /// Adds one.", reason)
        self.assertIn("// inline note", reason)
        self.assertNotIn("kept note", reason)

    def test_comment_of_another_session_does_not_block_this_session(self):
        self.checkout.write("Sources/Core/Total.swift", "let total = 1\n")
        self.checkout.commit()
        self.checkout.edit("Sources/Core/Total.swift", "// other note\nlet total = 1\n", session="s2")
        path = self.checkout.write("Sources/Core/Total.swift", "// other note\nlet total = 2\n")
        self.checkout.run("post-edit", {
            "session_id": "s1", "hook_event_name": "PostToolUse", "tool_name": "Edit",
            "tool_input": {"file_path": str(path), "old_string": "let total = 1", "new_string": "let total = 2"},
        })
        self.assertIsNone(self.output(self.checkout.stop(session="s1")))
        self.assertIn("// other note", self.reason(self.checkout.stop(session="s2")))

    def test_swift_without_comments_passes_the_stop(self):
        self.checkout.write("Sources/Core/Total.swift", "let total = 1\n")
        self.checkout.commit()
        self.checkout.edit("Sources/Core/Total.swift", 'let url = "https://example.com"\n')
        self.assertIsNone(self.output(self.checkout.stop()))

    def test_xcode_mcp_update_reaches_the_stop_review(self):
        self.checkout.write("SnapshotTests/CardTests.swift", "struct CardTests {\n    let mode = Mode(record: .all)\n}\n")
        payload = {"session_id": "s1", "hook_event_name": "PostToolUse", "tool_name": "mcp__xcode__XcodeUpdate",
                   "cwd": str(self.checkout.root),
                   "tool_input": {"filePath": "Veyrandi/SnapshotTests/CardTests.swift",
                                  "oldString": "let name = \"card\"", "newString": "let mode = Mode(record: .all)"}}
        self.output(self.checkout.run("post-edit", payload))
        self.assertIn("record: .all", self.reason(self.checkout.stop()))

    def test_new_finding_is_reported_without_the_earlier_ones(self):
        self.checkout.edit("SnapshotTests/CardTests.swift", "struct CardTests {\n    let mode = Mode(record: .all)\n}\n")
        self.assertIn("record: .all", self.reason(self.checkout.stop()))
        self.checkout.edit("docs/notes.md", "Notes  \n")
        reason = self.reason(self.checkout.stop())
        self.assertIn("trailing whitespace", reason)
        self.assertNotIn("record: .all", reason)

    def test_new_untracked_file_with_disabled_test_is_reported(self):
        self.checkout.edit("Tests/NewTests.swift", "@Test(.disabled(\"flaky\")) func sample() {}\n")
        self.assertIn(".disabled(", self.reason(self.checkout.stop()))

    def test_whitespace_error_is_reported(self):
        self.checkout.edit("docs/notes.md", "Notes  \n")
        self.assertIn("trailing whitespace", self.reason(self.checkout.stop()))

    def test_active_stop_hook_returns_no_feedback(self):
        self.checkout.edit("docs/notes.md", "Notes  \n")
        self.assertIsNone(self.output(self.checkout.stop(active=True)))

    def test_clean_edit_returns_no_feedback(self):
        self.checkout.edit("docs/notes.md", "Notes and more notes\n")
        self.assertIsNone(self.output(self.checkout.stop()))

    def test_other_session_edits_are_not_reported(self):
        self.checkout.edit("docs/notes.md", "Notes  \n", session="other")
        self.assertIsNone(self.output(self.checkout.stop()))


class StopScopeTests(HookTestCase):
    def setUp(self):
        super().setUp()
        self.checkout.write("App/FormView.swift", "struct FormView {\n    let valid = true\n}\n")
        self.checkout.write("SnapshotTests/LongTests.swift", "struct LongTests {\n}\n")
        self.checkout.write("docs/notes.md", "Notes\n")
        self.checkout.commit()

    def test_swiftui_disabled_modifier_is_not_reported(self):
        self.checkout.edit("App/FormView.swift", "struct FormView {\n    let valid = true\n"
                           "    var body: some View { Button(\"Save\") {}.disabled(!valid) }\n}\n")
        self.assertIsNone(self.output(self.checkout.stop()))

    def test_disabled_test_trait_is_reported(self):
        self.checkout.edit("SnapshotTests/LongTests.swift",
                           "struct LongTests {\n    @Test(.disabled(\"flaky\")) func sample() {}\n}\n")
        self.assertIn("skipped test", self.reason(self.checkout.stop()))

    def test_todo_in_documentation_is_not_reported(self):
        self.checkout.edit("docs/notes.md", f"Notes\nA bare {MARKER} marker is not allowed in code. Avoid XCTSkip.\n")
        self.checkout.edit("openspec/changes/alpha/evidence.md", f"Checked {MARKER}, record: .all, and .disabled( rules.\n")
        self.assertIsNone(self.output(self.checkout.stop()))

    def test_late_finding_in_long_diff_is_reported(self):
        lines = "".join(f"    let value{index} = {index}\n" for index in range(300))
        self.checkout.edit("SnapshotTests/LongTests.swift", f"struct LongTests {{\n{lines}    // {MARKER} fix it\n}}\n")
        self.assertIn(f"{MARKER} fix it", self.reason(self.checkout.stop()))

    def test_whitespace_in_new_file_is_reported(self):
        self.checkout.edit("docs/new.md", "bad  \n")
        self.assertIn("docs/new.md", self.reason(self.checkout.stop()))

    def test_documentation_stop_checks_whitespace_with_bounded_git_commands(self):
        self.checkout.edit("docs/notes.md", "bad  \n")
        self.checkout.edit("docs/new.md", "bad  \n")
        real_git = shutil.which("git")
        self.checkout.fake_tool("bin/git", textwrap.dedent(f"""\
            #!{sys.executable}
            import json, os, sys
            with open("git-calls.jsonl", "a") as output:
                output.write(json.dumps(sys.argv[1:]) + "\\n")
            os.execv({real_git!r}, [{real_git!r}, *sys.argv[1:]])
            """))
        result = self.checkout.run("stop", {"session_id": "s1"}, {
            "PATH": str(self.checkout.root / "bin") + os.pathsep + os.environ["PATH"],
        })
        reason = self.reason(result)
        self.assertIn("docs/notes.md", reason)
        self.assertIn("docs/new.md", reason)
        calls = [json.loads(line) for line in (self.checkout.root / "git-calls.jsonl").read_text().splitlines()]
        # One root check, one HEAD check, one classification per path, and both whitespace checks.
        self.assertLessEqual(len(calls), 6, calls)

    def test_parallel_edits_keep_every_path(self):
        names = [f"docs/parallel-{index}.md" for index in range(16)]
        with concurrent.futures.ThreadPoolExecutor(max_workers=16) as pool:
            list(pool.map(lambda name: self.checkout.edit(name, "bad  \n"), names))
        reason = self.reason(self.checkout.stop())
        for name in names:
            self.assertIn(name, reason)


class UncommittedRepositoryTests(HookTestCase):
    def test_repository_without_commits_returns_no_feedback(self):
        self.checkout.edit("docs/notes.md", "Notes\n")
        self.assertIsNone(self.output(self.checkout.stop()))


class CodexPatchTests(HookTestCase):
    def test_patch_records_each_file_for_stop_review(self):
        self.checkout.commit()
        self.checkout.write("docs/first.md", "first  \n")
        self.checkout.write("docs/second.md", "second  \n")
        result = self.checkout.patch(textwrap.dedent("""\
            *** Begin Patch
            *** Add File: docs/first.md
            +first
            *** Update File: docs/second.md
            @@
            -old
            +second
            *** End Patch
            """))
        self.assertIsNone(self.output(result))
        reason = self.reason(self.checkout.stop())
        self.assertIn("docs/first.md", reason)
        self.assertIn("docs/second.md", reason)

    def test_patch_tracks_moved_path_and_skips_deleted_file(self):
        self.checkout.commit()
        self.checkout.write("App/New.plist", "not a plist  \n")
        result = self.checkout.patch(textwrap.dedent("""\
            *** Begin Patch
            *** Update File: App/Old.plist
            *** Move to: App/New.plist
            @@
            -<plist/>
            +not a plist
            *** Delete File: App/Gone.plist
            *** End Patch
            """))
        self.assertIsNone(self.output(result))
        reason = self.reason(self.checkout.stop())
        self.assertIn("App/New.plist", reason)
        self.assertNotIn("Gone", reason)

    def test_patch_with_migration_api_adds_policy_reminder(self):
        text = "enum StorePlan: SchemaMigrationPlan {\n    static let name = \"plan\"\n}\n"
        self.checkout.write("Sources/Store/StorePlan.swift", text)
        patch = "*** Begin Patch\n*** Add File: Sources/Store/StorePlan.swift\n" + "".join(
            f"+{line}\n" for line in text.splitlines()) + "*** End Patch\n"
        self.assertIn("pre-release data policy", self.context(self.checkout.patch(patch)))

    def test_patched_paths_reach_the_stop_review(self):
        self.checkout.write("docs/notes.md", "Notes\n")
        self.checkout.commit()
        self.checkout.write("docs/notes.md", "Notes  \n")
        self.checkout.patch("*** Begin Patch\n*** Update File: docs/notes.md\n@@\n-Notes\n+Notes  \n*** End Patch\n")
        result = self.checkout.run("stop", {"session_id": "s1", "stop_hook_active": False}, project_variable=False)
        self.assertIn("docs/notes.md", self.reason(result))


class CodexPatchEdgeTests(HookTestCase):
    def test_patch_paths_resolve_from_session_directory(self):
        self.checkout.commit()
        self.checkout.write("Sources/A/Bad.plist", "not a plist  \n")
        result = self.checkout.patch(
            "*** Begin Patch\n*** Update File: A/Bad.plist\n@@\n-<plist/>\n+not a plist\n*** End Patch\n",
            cwd=self.checkout.root / "Sources")
        self.assertIsNone(self.output(result))
        self.assertIn("Sources/A/Bad.plist", self.reason(self.checkout.stop()))

    def test_repeated_path_is_recorded_once(self):
        self.checkout.commit()
        self.checkout.write("Sources/Core/Bad.swift", f'let note = "{MARKER} fix the frame"\n')
        section = "*** Update File: Sources/Core/Bad.swift\n@@\n-// old\n+// new\n"
        result = self.checkout.patch(f"*** Begin Patch\n{section}{section}*** End Patch\n")
        self.assertIsNone(self.output(result))
        self.assertEqual(self.reason(self.checkout.stop()).count("Sources/Core/Bad.swift"), 1)

    def test_indented_patch_header_is_recognized(self):
        self.checkout.commit()
        self.checkout.write("App/Bad.plist", "not a plist  \n")
        patch = "*** Begin Patch\n  *** Update File: App/Bad.plist\n@@\n-<plist/>\n+not a plist\n*** End Patch\n"
        result = self.checkout.patch(patch)
        self.assertIsNone(self.output(result))
        self.assertIn("App/Bad.plist", self.reason(self.checkout.stop()))


class RegisteredCommandTests(unittest.TestCase):
    """The registered hook commands must stay silent where the shared script is absent."""

    def commands(self, relative):
        config = json.loads((ROOT / relative).read_text())["hooks"]
        return [hook["command"] for groups in config.values() for group in groups for hook in group["hooks"]]

    def test_claude_commands_exit_quietly_without_the_script(self):
        with tempfile.TemporaryDirectory() as directory:
            for command in self.commands(".claude/plugins/veyrandi-automation/hooks/hooks.json"):
                result = subprocess.run(["/bin/zsh", "-c", command], input="{}", capture_output=True, text=True,
                                        env={**os.environ, "CLAUDE_PROJECT_DIR": directory}, timeout=10, check=False)
                self.assertEqual((result.returncode, result.stdout), (0, ""), command)

    def test_codex_commands_exit_quietly_outside_a_checkout(self):
        with tempfile.TemporaryDirectory() as directory:
            for command in self.commands(".codex/hooks.json"):
                result = subprocess.run(["/bin/zsh", "-lc", command], input="{}", capture_output=True, text=True,
                                        cwd=directory, timeout=10, check=False)
                self.assertEqual((result.returncode, result.stdout), (0, ""), command)


class RootDetectionTests(HookTestCase):
    def test_project_variable_for_another_checkout_is_ignored(self):
        self.checkout.write("openspec/changes/alpha/tasks.md", "- [ ] 1.1 One\n")
        with tempfile.TemporaryDirectory() as other:
            result = self.checkout.run("session-start", {"session_id": "s1", "cwd": str(self.checkout.root)},
                                       {"CLAUDE_PROJECT_DIR": other})
        self.assertIn("Active OpenSpec changes: 1.", self.context(result))

    def test_root_comes_from_git_without_project_variable(self):
        self.checkout.write("openspec/changes/alpha/tasks.md", "- [ ] 1.1 One\n")
        subdirectory = self.checkout.root / "App"
        subdirectory.mkdir()
        result = self.checkout.run("session-start", {"session_id": "s1", "cwd": str(subdirectory)},
                                   project_variable=False, cwd=subdirectory)
        self.assertIn("Active OpenSpec changes: 1.", self.context(result))

    def test_nested_session_worktree_is_its_own_root(self):
        self.checkout.write("openspec/changes/alpha/tasks.md", "- [ ] 1.1 One\n")
        worktree = self.checkout.root / ".claude/worktrees/feature"
        (worktree / "openspec/changes/beta").mkdir(parents=True)
        (worktree / "openspec/changes/gamma").mkdir()
        subprocess.run(["git", "init", "-q"], cwd=worktree, check=True)
        result = self.checkout.run("session-start", {"session_id": "s1", "cwd": str(worktree)}, cwd=worktree)
        self.assertIn("Active OpenSpec changes: 2.", self.context(result))


class MacScopeTests(HookTestCase):
    def test_mac_source_gets_the_owner_check(self):
        self.checkout.write("Mac/MacLedger.swift", "struct MacLedger {\n}\n")
        self.checkout.commit()
        self.checkout.edit("Mac/MacLedger.swift", f"struct MacLedger {{\n    // {MARKER} sort rows\n}}\n")
        self.assertIn("track the work in an issue", self.reason(self.checkout.stop()))


class UsageTests(unittest.TestCase):
    def test_unknown_event_fails_without_hook_output(self):
        result = subprocess.run([PYTHON, str(SCRIPT), "pre-anything"], input="{}", capture_output=True,
                                text=True, timeout=10, check=False)
        self.assertEqual(result.returncode, 2)
        self.assertEqual(result.stdout, "")
        self.assertIn("Usage:", result.stderr)


if __name__ == "__main__":
    unittest.main()
