"""Exercise the existing skill integrity CLI on copies of repository inputs."""
import pathlib
import json
import re
import shutil
import subprocess
import tempfile
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
LINK = re.compile(r"\[[^\]]*\]\(([^\s)]+)(?:\s+[^)]*)?\)")


def linked_documents():
    """Repository files outside .agents that a skill links to; the verifier needs them to resolve links."""
    found = set()
    for document in (ROOT / ".agents/skills").rglob("*.md"):
        for link in LINK.findall(document.read_text()):
            if re.match(r"[a-zA-Z][a-zA-Z0-9+.-]*:", link) or link.startswith("#"):
                continue
            target = (document.parent / link.split("#", 1)[0]).resolve()
            if target.is_file() and target.is_relative_to(ROOT) and not target.is_relative_to(ROOT / ".agents"):
                found.add(target.relative_to(ROOT).as_posix())
    return found


class SkillIntegrityTests(unittest.TestCase):
    def setUp(self):
        self.scratch = tempfile.TemporaryDirectory(prefix="veyrandi-skills-")
        self.addCleanup(self.scratch.cleanup)
        self.root = pathlib.Path(self.scratch.name)
        shutil.copytree(ROOT / ".agents", self.root / ".agents")
        (self.root / ".claude").mkdir()
        (self.root / ".claude/skills").symlink_to("../.agents/skills")
        shutil.copytree(ROOT / ".claude/commands/opsx", self.root / ".claude/commands/opsx")
        (self.root / "tools").mkdir()
        shutil.copy2(ROOT / "tools/verify-skills.py", self.root / "tools/verify-skills.py")
        for name in (
            "skills-lock.json", "package.json", "package-lock.json", "LICENSE",
            "README.md", "DESIGN.md", "project.yml", "Package.swift",
            "docs/development-workflow.md", "docs/product-decisions.md",
            "docs/domain-model.md", "docs/data-model.md", "docs/testing.md",
            *sorted(linked_documents()),
        ):
            destination = self.root / name
            destination.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(ROOT / name, destination)

    def run_cli(self):
        return subprocess.run(
            ["python3", str(self.root / "tools/verify-skills.py")],
            capture_output=True, text=True, check=False,
        )

    def test_locked_generated_skills_and_metadata_pass(self):
        result = self.run_cli()
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_changed_generator_marker_fails(self):
        (self.root / ".agents/skills/.openspec-target").write_text("changed\n")
        result = self.run_cli()
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("Skill metadata differs from lock", result.stderr)

    def test_changed_generated_skill_fails(self):
        path = self.root / ".agents/skills/openspec-apply-change/SKILL.md"
        path.write_text(path.read_text() + "\nChanged content\n")
        result = self.run_cli()
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("Skill content differs from lock", result.stderr)

    def test_changed_opsx_command_fails(self):
        path = self.root / ".claude/commands/opsx/apply.md"
        path.write_text(path.read_text() + "\nChanged content\n")
        result = self.run_cli()
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("Generated command differs from lock", result.stderr)

    def test_added_or_removed_opsx_command_fails(self):
        commands = self.root / ".claude/commands/opsx"
        for change in ("add", "remove"):
            with self.subTest(change=change):
                if change == "add":
                    (commands / "extra.md").write_text("---\nname: extra\n---\n")
                else:
                    (commands / "extra.md").unlink()
                    (commands / "sync.md").unlink()
                result = self.run_cli()
                self.assertNotEqual(result.returncode, 0)
                self.assertIn("Generated command inventory differs from lock", result.stderr)

    def test_generator_package_mismatch_fails(self):
        path = self.root / "package.json"
        path.write_text(path.read_text().replace('"1.14.0"', '"0.0.0"'))
        result = self.run_cli()
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("Generator dependency differs from provenance", result.stderr)

    def archive_source(self, license="NOASSERTION", **overrides):
        path = self.root / "skills-lock.json"
        lock = json.loads(path.read_text())
        entry = lock["skills"]["ios-build-test"]
        entry.pop("license", None)
        if license is not None:
            entry["license"] = license
        entry["source"] = {
            "type": "archive", "filename": "Example Skills - 1.0.30.zip",
            "version": "1.0.30", "sha256": "a" * 64, **overrides,
        }
        path.write_text(json.dumps(lock))

    def test_archive_source_passes_with_license_status_without_license_file(self):
        self.archive_source()
        self.assertFalse((self.root / ".agents/skills/ios-build-test/LICENSE").exists())
        result = self.run_cli()
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_archive_source_without_license_status_fails(self):
        for license in (None, "", "  ", 7):
            with self.subTest(license=license):
                self.archive_source(license=license)
                result = self.run_cli()
                self.assertNotEqual(result.returncode, 0)
                self.assertIn("Missing archive license", result.stderr)

    def test_malformed_archive_sources_fail(self):
        for override in (
            {"filename": "../escape.zip"}, {"filename": "a\\b.zip"},
            {"filename": "archive.png"}, {"filename": None},
            {"version": "latest"}, {"version": None},
            {"sha256": "abc"}, {"sha256": None},
        ):
            with self.subTest(override=override):
                self.archive_source(**override)
                result = self.run_cli()
                self.assertNotEqual(result.returncode, 0)
                self.assertIn("Invalid archive source", result.stderr)

    def test_archive_content_tamper_still_fails(self):
        self.archive_source()
        path = self.root / ".agents/skills/ios-build-test/SKILL.md"
        path.write_text(path.read_text() + "\nChanged content\n")
        result = self.run_cli()
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("Skill content differs from lock", result.stderr)


if __name__ == "__main__":
    unittest.main()
