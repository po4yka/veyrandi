"""Exercise the existing skill integrity CLI on copies of repository inputs."""
import pathlib
import shutil
import subprocess
import tempfile
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]


class SkillIntegrityTests(unittest.TestCase):
    def setUp(self):
        self.scratch = tempfile.TemporaryDirectory(prefix="cost-of-life-skills-")
        self.addCleanup(self.scratch.cleanup)
        self.root = pathlib.Path(self.scratch.name)
        shutil.copytree(ROOT / ".agents", self.root / ".agents")
        (self.root / ".claude").mkdir()
        (self.root / ".claude/skills").symlink_to("../.agents/skills")
        (self.root / "tools").mkdir()
        shutil.copy2(ROOT / "tools/verify-skills.py", self.root / "tools/verify-skills.py")
        for name in (
            "skills-lock.json", "package.json", "package-lock.json", "LICENSE",
            "DESIGN.md", "project.yml", "Package.swift",
            "docs/development-workflow.md", "docs/product-decisions.md",
            "docs/domain-model.md", "docs/data-model.md", "docs/testing.md",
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

    def test_generator_package_mismatch_fails(self):
        path = self.root / "package.json"
        path.write_text(path.read_text().replace('"1.14.0"', '"0.0.0"'))
        result = self.run_cli()
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("Generator dependency differs from provenance", result.stderr)


if __name__ == "__main__":
    unittest.main()
