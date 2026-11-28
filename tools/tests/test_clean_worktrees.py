"""The worktree cleaner: a dry run by default, and --apply removes only clean merged session worktrees."""
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SCRIPT = ROOT / "tools/clean-worktrees.py"
ENVIRONMENT = dict(os.environ, GIT_CONFIG_GLOBAL=os.devnull, GIT_CONFIG_NOSYSTEM="1")


def git(cwd, *arguments):
    return subprocess.run(["git", *arguments], cwd=cwd, env=ENVIRONMENT, capture_output=True, text=True,
                          check=True).stdout.strip()


class CleanWorktreesTests(unittest.TestCase):
    def setUp(self):
        temporary = tempfile.TemporaryDirectory(prefix="clean-worktrees-")
        self.addCleanup(temporary.cleanup)
        self.root = Path(temporary.name).resolve() / "repository"
        self.root.mkdir()
        self.sessions = self.root / ".claude" / "worktrees"
        git(self.root, "init", "-q", "-b", "main")
        for key, value in (("user.email", "clean@example.invalid"), ("user.name", "Clean Test"),
                           ("commit.gpgsign", "false")):
            git(self.root, "config", key, value)
        (self.root / ".gitignore").write_text("/.claude/worktrees/\n/.local-output/\n")
        git(self.root, "add", ".gitignore")
        git(self.root, "commit", "-q", "-m", "start")
        self.add("fresh", branch="claude/fresh")
        self.add("merged", branch="claude/merged", commit=True)
        self.add("dirty", branch="claude/dirty", commit=True)
        self.add("detached", commit=True, detach=True)
        self.add("open", branch="claude/open", commit=True, merge=False)
        self.add("outside", branch="claude/outside", commit=True, parent=self.root.parent / "elsewhere")
        (self.sessions / "dirty" / "work.txt").write_text("changed\n")
        (self.sessions / "merged" / ".local-output").mkdir()
        (self.sessions / "merged" / ".local-output" / "build.log").write_text("ignored output\n")

    def add(self, name, branch=None, commit=False, detach=False, merge=True, parent=None):
        path = (parent or self.sessions) / name
        git(self.root, "worktree", "add", "-q", *(["-b", branch] if branch else ["--detach"]), str(path))
        if commit:
            (path / f"{name}.txt").write_text(name)
            git(path, "add", f"{name}.txt")
            git(path, "commit", "-q", "-m", name)
            if merge:
                git(self.root, "merge", "-q", "--no-ff", "-m", f"merge {name}", git(path, "rev-parse", "HEAD"))
        return path

    def run_script(self, *arguments, cwd=None):
        return subprocess.run([sys.executable, str(SCRIPT), *arguments], cwd=cwd or self.root, env=ENVIRONMENT,
                              capture_output=True, text=True, check=False)

    def listed(self, output):
        return [line.split()[2] for line in output.splitlines() if line.startswith("  ")]

    def test_dry_run_lists_merged_session_worktrees_and_changes_nothing(self):
        before = git(self.root, "worktree", "list", "--porcelain")
        result = self.run_script()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(sorted(self.listed(result.stdout)), ["detached", "dirty", "merged"])
        self.assertIn("(uncommitted changes: kept)", result.stdout)
        self.assertIn("session of each worktree ended", result.stdout)
        self.assertIn("Dry run", result.stdout)
        self.assertEqual(git(self.root, "worktree", "list", "--porcelain"), before)

    def test_apply_removes_clean_merged_worktrees_and_their_branches_only(self):
        result = self.run_script("--apply", cwd=self.sessions / "open")
        self.assertEqual(result.returncode, 1, result.stderr)
        self.assertIn("Kept dirty: it has uncommitted changes.", result.stderr)
        self.assertFalse((self.sessions / "merged").exists())
        self.assertFalse((self.sessions / "detached").exists())
        for kept in ("fresh", "dirty", "open"):
            self.assertTrue((self.sessions / kept).is_dir(), kept)
        self.assertTrue((self.root.parent / "elsewhere" / "outside").is_dir())
        branches = git(self.root, "branch", "--format=%(refname:short)").split()
        self.assertNotIn("claude/merged", branches)
        for kept in ("main", "claude/fresh", "claude/dirty", "claude/open", "claude/outside"):
            self.assertIn(kept, branches)

    def test_the_worktree_that_runs_the_script_is_never_removed(self):
        result = self.run_script("--apply", cwd=self.sessions / "merged")
        self.assertNotIn("merged", self.listed(result.stdout))
        self.assertTrue((self.sessions / "merged").is_dir())
        self.assertIn("claude/merged", git(self.root, "branch", "--format=%(refname:short)").split())


if __name__ == "__main__":
    unittest.main()
