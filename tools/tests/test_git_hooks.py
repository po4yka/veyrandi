"""Test the tracked Git hooks in temporary repositories: a message file or push lines in, exit status and stderr out."""

import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path


ROOT = Path(__file__).resolve().parents[2]
HOOKS = ROOT / "tools/git-hooks"
# Git can start a hook without the mise environment, so the hooks must run on the macOS system Python.
PYTHON = "/usr/bin/python3" if Path("/usr/bin/python3").exists() else sys.executable
ZERO = "0" * 40
# Fixtures build the forbidden word from parts, so this file stays clean for scanners of the word.
WORD = "co" + "dex"
FAKE_LINT = '#!/bin/sh\necho ran >> "$HOOK_TEST_LOG/lint"\nexit "${FAKE_LINT_EXIT:-0}"\n'
FAKE_PROJECT = (
    "import os, sys\n"
    "open(os.path.join(os.environ['HOOK_TEST_LOG'], 'project'), 'a').write('ran\\n')\n"
    "sys.exit(int(os.environ.get('FAKE_PROJECT_EXIT', '0')))\n"
)


class Repository:
    """A temporary Git repository with fake check scripts and a remote-tracking ref instead of a remote."""

    def __init__(self, test: unittest.TestCase):
        directory = tempfile.TemporaryDirectory(prefix="git-hooks-")
        test.addCleanup(directory.cleanup)
        self.root = Path(directory.name).resolve() / "work"
        self.log = Path(directory.name).resolve() / "log"
        self.root.mkdir()
        self.log.mkdir()
        self.env = {key: value for key, value in os.environ.items() if not key.startswith("GIT_")}
        self.env.update(
            GIT_CONFIG_GLOBAL=os.devnull,
            GIT_CONFIG_NOSYSTEM="1",
            GIT_AUTHOR_NAME="Hook Test",
            GIT_AUTHOR_EMAIL="hooks@example.invalid",
            GIT_COMMITTER_NAME="Hook Test",
            GIT_COMMITTER_EMAIL="hooks@example.invalid",
            HOOK_TEST_LOG=str(self.log),
        )
        self.git("init", "-q", "-b", "main")
        self.write("tools/lint.sh", FAKE_LINT, executable=True)
        self.write("tools/verify-project.py", FAKE_PROJECT)
        self.commit("chore: start the repository")
        self.git("update-ref", "refs/remotes/origin/main", "HEAD")

    def git(self, *args: str) -> str:
        return subprocess.run(
            ["git", *args], cwd=self.root, env=self.env, check=True, capture_output=True, text=True
        ).stdout.strip()

    def write(self, relative: str, text: str, executable: bool = False) -> None:
        path = self.root / relative
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text)
        if executable:
            path.chmod(0o755)

    def commit(self, message: str, path: str = "notes.md") -> str:
        target = self.root / path
        target.parent.mkdir(parents=True, exist_ok=True)
        with target.open("a") as handle:
            handle.write(f"{message}\n")
        self.git("add", "-A")
        self.git("commit", "-q", "-m", message)
        return self.git("rev-parse", "HEAD")

    def commit_msg(self, text: str, **env: str) -> subprocess.CompletedProcess:
        message = self.root / ".git/COMMIT_EDITMSG"
        message.write_text(text)
        return self.run_hook("commit-msg", [str(message)], "", env)

    def pre_push(self, lines: str, **env: str) -> subprocess.CompletedProcess:
        return self.run_hook("pre-push", ["origin", "/nowhere/origin.git"], lines, env)

    def push_main(self, **env: str) -> subprocess.CompletedProcess:
        remote = self.git("rev-parse", "refs/remotes/origin/main")
        return self.pre_push(f"refs/heads/main {self.git('rev-parse', 'HEAD')} refs/heads/main {remote}\n", **env)

    def run_hook(self, name: str, args: list, stdin: str, env: dict = None) -> subprocess.CompletedProcess:
        return subprocess.run(
            [PYTHON, str(HOOKS / name), *args],
            cwd=self.root,
            env={**self.env, **(env or {})},
            input=stdin,
            capture_output=True,
            text=True,
            timeout=60,
        )

    def ran(self, check: str) -> int:
        path = self.log / check
        return len(path.read_text().splitlines()) if path.exists() else 0


class CommitMessageHookTests(unittest.TestCase):
    def setUp(self):
        self.repository = Repository(self)

    def test_hooks_are_executable(self):
        for name in ("commit-msg", "pre-push", "post-checkout", "post-commit", "post-merge"):
            self.assertTrue(os.access(HOOKS / name, os.X_OK), name)

    def test_accepts_conventional_subjects(self):
        for message in (
            "feat(ledger): add the transfer row\n",
            "fix: keep the draft\n\nThe body explains the change.\n",
            "refactor(ui/records)!: split the list\n",
            "revert: remove the planning shortcut\n",
            "test(ui): merge the faster planning tests\n",
            "fixup! docs(agents): give merge commits a purpose\n",
            "squash! fixup! build(lint): ratchet rules\n",
        ):
            with self.subTest(message=message):
                result = self.repository.commit_msg(message)
                self.assertEqual(result.returncode, 0, result.stderr)
                self.assertEqual(result.stderr, "")

    def test_rejects_each_broken_rule_with_one_line(self):
        cases = {
            "Add the transfer row\n": "type(scope): subject",
            "feature(ledger): add the row\n": "type(scope): subject",
            "feat:add the row\n": "type(scope): subject",
            "Merge branch 'claude/git-hooks' into main\n": "git merge --no-ff -m",
            'Revert "feat: add the row"\n': "revert: <subject>",
            "fixup! Add the row\n": "type(scope): subject",
            f"feat: add the row\n\nPorted from {WORD.upper()} notes.\n": 'line 3 contains the forbidden word',
            "feat: add the row\n\nCo-Authored-By: Someone <someone@example.invalid>\n": "line 3 is a Co-Authored-By",
            "docs: fix a typo [skip ci]\n": "line 1 skips CI",
            "docs: fix a typo\n\nskip-checks: true\n": "line 3 skips CI",
        }
        for message, reason in cases.items():
            with self.subTest(message=message):
                result = self.repository.commit_msg(message)
                self.assertEqual(result.returncode, 1)
                self.assertEqual(len(result.stderr.splitlines()), 1, result.stderr)
                self.assertTrue(result.stderr.startswith("commit-msg: "), result.stderr)
                self.assertIn(reason, result.stderr)

    def test_ignores_comments_and_the_verbose_diff(self):
        message = (
            "feat: add the row\n\n"
            f"# Please enter the commit message. {WORD}\n"
            "# ------------------------ >8 ------------------------\n"
            f"+let {WORD} = 1\n"
        )
        result = self.repository.commit_msg(message)
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_checks_comment_lines_that_git_keeps(self):
        message = f"feat: add the row\n\n# {WORD} notes\n"
        self.assertEqual(self.repository.commit_msg(message, GIT_EDITOR=":").returncode, 1)
        self.repository.git("config", "commit.cleanup", "verbatim")
        self.assertEqual(self.repository.commit_msg(message).returncode, 1)
        self.repository.git("config", "commit.cleanup", "scissors")
        cut = message + f"# ------------------------ >8 ------------------------\n+let {WORD}_free = 1\n"
        self.assertEqual(self.repository.commit_msg(cut).returncode, 1)
        clean = f"feat: add the row\n\n# ------------------------ >8 ------------------------\n+let {WORD} = 1\n"
        self.assertEqual(self.repository.commit_msg(clean).returncode, 0)

    def test_git_commit_and_merge_run_the_hook(self):
        repository = self.repository
        repository.git("config", "core.hooksPath", str(HOOKS))
        with self.assertRaises(subprocess.CalledProcessError):
            repository.commit("Add the row")
        with self.assertRaises(subprocess.CalledProcessError):
            repository.commit(f"feat: add the row\n\n# {WORD} notes")
        repository.git("switch", "-q", "-c", "topic")
        repository.commit("feat: add the row")
        repository.git("switch", "-q", "main")
        with self.assertRaises(subprocess.CalledProcessError):
            repository.git("merge", "--no-ff", "--no-edit", "topic")
        repository.git("merge", "--abort")
        repository.git("merge", "--no-ff", "-m", "feat: merge the row", "topic")
        self.assertEqual(repository.git("log", "-1", "--format=%s"), "feat: merge the row")

    def test_covered_code_without_its_spec_warns_and_passes(self):
        repository = self.repository
        repository.write("docs/specs/card.md", "---\npaths:\n  - Sources/Card\n---\n# card Specification\n")
        repository.commit("docs: add the card spec", "docs/specs/card.md")
        repository.write("Sources/Card/View.swift", "struct View {}\n")
        repository.git("add", "-A")
        result = repository.commit_msg("feat: show the card\n")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("warning: docs/specs/card.md covers Sources/Card/View.swift", result.stderr)
        quiet = repository.commit_msg("refactor: rename the card view\n\nSpec-Impact: none\n")
        self.assertEqual((quiet.returncode, quiet.stderr), (0, ""))

    def test_unreadable_specs_never_block_the_commit(self):
        repository = self.repository
        (repository.root / "docs/specs/folder.md").mkdir(parents=True)
        (repository.root / "docs/specs/bytes.md").write_bytes(b"---\npaths:\n  - Sources/\xff\n---\n")
        repository.write("Sources/Card/View.swift", "struct View {}\n")
        repository.git("add", "-A")
        result = repository.commit_msg("feat: show the card\n")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertNotIn("Traceback", result.stderr)


class PrePushHookTests(unittest.TestCase):
    def setUp(self):
        self.repository = Repository(self)

    def test_clean_documentation_push_runs_no_check(self):
        self.repository.commit("docs: explain the hooks")
        result = self.repository.push_main()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual((self.repository.ran("lint"), self.repository.ran("project")), (0, 0))

    def test_rejects_each_new_commit_that_breaks_a_rule(self):
        bad = self.repository.commit("Add the row")
        self.repository.commit(f"fix: keep the draft\n\nSee {WORD}.")
        fixup = self.repository.commit("fixup! fix: keep the draft")
        self.repository.commit("feat: add the transfer row.swift", path="Sources/Row.swift")
        result = self.repository.push_main()
        self.assertEqual(result.returncode, 1)
        lines = result.stderr.splitlines()
        self.assertEqual(len(lines), 3, result.stderr)
        self.assertTrue(all(line.startswith("pre-push: ") for line in lines), result.stderr)
        self.assertTrue(any(bad[:10] in line and "type(scope): subject" in line for line in lines))
        self.assertTrue(any("forbidden word" in line for line in lines))
        self.assertTrue(any(fixup[:10] in line and "squash" in line for line in lines))
        self.assertEqual(self.repository.ran("lint"), 0)

    def test_skips_commits_that_a_remote_already_has(self):
        self.repository.commit("Old subject from before the hooks")
        self.repository.git("update-ref", "refs/remotes/origin/main", "HEAD")
        self.repository.commit("docs: add a note")
        result = self.repository.push_main()
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_new_branch_checks_only_its_own_commits(self):
        self.repository.git("switch", "-q", "-c", "topic")
        bad = self.repository.commit("Topic work")
        result = self.repository.pre_push(f"refs/heads/topic {bad} refs/heads/topic {ZERO}\n")
        self.assertEqual(result.returncode, 1)
        self.assertEqual(len(result.stderr.splitlines()), 1, result.stderr)
        self.assertIn(bad[:10], result.stderr)

    def test_git_lfs_uploads_first_in_an_lfs_repository(self):
        repository = self.repository
        repository.write(".gitattributes", "*.png filter=lfs diff=lfs merge=lfs -text\n")
        repository.commit("docs: track images with Git LFS", path="docs/notes.md")
        lfs_log = repository.log / "lfs"
        repository.write(
            "bin/git-lfs",
            f'#!/bin/sh\necho "$*" >> "{lfs_log}"\ncat >> "{lfs_log}"\nexit "${{FAKE_LFS_EXIT:-0}}"\n',
            executable=True,
        )
        path = f"{repository.root / 'bin'}{os.pathsep}{os.environ['PATH']}"
        result = repository.push_main(PATH=path)
        self.assertEqual(result.returncode, 0, result.stderr)
        logged = lfs_log.read_text()
        self.assertIn("pre-push origin /nowhere/origin.git", logged)
        self.assertIn(f"refs/heads/main {repository.git('rev-parse', 'HEAD')}", logged)
        failed = repository.push_main(PATH=path, FAKE_LFS_EXIT="1")
        self.assertEqual(failed.returncode, 1)
        self.assertIn("git lfs pre-push failed", failed.stderr)

    def test_rejects_a_forbidden_branch_name(self):
        head = self.repository.commit("docs: add a note")
        result = self.repository.pre_push(f"refs/heads/main {head} refs/heads/{WORD}-notes {ZERO}\n")
        self.assertEqual(result.returncode, 1)
        self.assertIn("branch or tag name", result.stderr)

    def test_deletion_passes_also_for_a_forbidden_name(self):
        head = self.repository.git("rev-parse", "HEAD")
        result = self.repository.pre_push(f"(delete) {ZERO} refs/heads/{WORD}-old {head}\n")
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_signature_display_and_odd_bytes_do_not_break_the_parse(self):
        self.repository.git("config", "log.showSignature", "true")
        self.repository.git("config", "core.quotePath", "true")
        self.repository.write("message.txt", "")
        (self.repository.root / "message.txt").write_bytes(b"docs: add a caf\xe9 note\n")
        self.repository.git("add", "-A")
        self.repository.git("commit", "-q", "-F", "message.txt")
        result = self.repository.push_main()
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_unusual_swift_file_name_runs_lint(self):
        self.repository.commit("feat: add the row", path="Sources/Caf\u00e9.swift")
        result = self.repository.push_main()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(self.repository.ran("lint"), 1)

    def test_git_error_prints_one_line(self):
        missing = "1" * 40
        result = self.repository.pre_push(f"refs/heads/main {missing} refs/heads/main {ZERO}\n")
        self.assertEqual(result.returncode, 1)
        self.assertEqual(len(result.stderr.strip().splitlines()), 1, result.stderr)
        self.assertTrue(result.stderr.startswith("pre-push: git "), result.stderr)

    def test_swift_change_runs_lint_once_and_reports_its_failure(self):
        self.repository.commit("feat: add the row", path="Sources/Row.swift")
        self.repository.commit("feat: add the cell", path="Sources/Cell.swift")
        passed = self.repository.push_main()
        self.assertEqual(passed.returncode, 0, passed.stderr)
        self.assertEqual(self.repository.ran("lint"), 1)
        failed = self.repository.push_main(FAKE_LINT_EXIT="2")
        self.assertEqual(failed.returncode, 1)
        self.assertEqual(failed.stderr.strip(), "pre-push: ./tools/lint.sh failed with exit 2")
        self.assertEqual(self.repository.ran("project"), 0)

    def test_lint_configuration_change_runs_lint(self):
        self.repository.commit("build(lint): tighten a rule", path="Tests/.swiftlint.yml")
        result = self.repository.push_main()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(self.repository.ran("lint"), 1)

    def test_project_change_runs_the_project_check(self):
        self.repository.commit("build(project): add a target", path="project.yml")
        self.repository.commit("build(project): generate", path="Veyrandi.xcodeproj/project.pbxproj")
        result = self.repository.push_main(FAKE_PROJECT_EXIT="1")
        self.assertEqual(result.returncode, 1)
        self.assertEqual(result.stderr.strip(), "pre-push: python3 tools/verify-project.py failed with exit 1")
        self.assertEqual((self.repository.ran("lint"), self.repository.ran("project")), (0, 1))

    def test_merge_of_a_pushed_branch_checks_the_merged_files(self):
        repository = self.repository
        repository.git("switch", "-q", "-c", "topic")
        repository.commit("feat: add the row", path="Sources/Row.swift")
        repository.git("update-ref", "refs/remotes/origin/topic", "HEAD")
        repository.git("switch", "-q", "main")
        repository.git("merge", "-q", "--no-ff", "-m", "feat: merge the row", "topic")
        result = repository.push_main()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(repository.ran("lint"), 1)

    def test_rejects_a_default_merge_message(self):
        repository = self.repository
        repository.git("switch", "-q", "-c", "topic")
        repository.commit("docs: add a note")
        repository.git("switch", "-q", "main")
        repository.git("merge", "-q", "--no-ff", "--no-edit", "topic")
        result = repository.push_main()
        self.assertEqual(result.returncode, 1)
        self.assertEqual(len(result.stderr.splitlines()), 1, result.stderr)
        self.assertIn("Conventional message", result.stderr)


if __name__ == "__main__":
    unittest.main()
