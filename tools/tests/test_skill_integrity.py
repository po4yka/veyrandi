"""Exercise the existing skill integrity CLI on copies of repository inputs."""
import importlib.util
import json
import pathlib
import re
import shutil
import subprocess
import tempfile
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
LINK = re.compile(r"\[[^\]]*\]\(([^\s)]+)(?:\s+[^)]*)?\)")
SPEC = importlib.util.spec_from_file_location("verify_skills", ROOT / "tools/verify-skills.py")
verify_skills = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(verify_skills)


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
            "docs/domain-model.md", "docs/data-model.md", "docs/testing.md", "docs/skills.md",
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
        path.write_text(path.read_text().replace('"1.16.0"', '"0.0.0"'))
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

    def edit(self, relative, old, new, relock=True):
        """Replace text in a copied file; relock its skill so only the rule under test can fail."""
        path = self.root / relative
        text = path.read_text()
        self.assertIn(old, text)
        path.write_text(text.replace(old, new, 1))
        if relock and relative.startswith(".agents/skills/"):
            self.relock(relative.split("/")[2])

    def relock(self, name):
        path = self.root / "skills-lock.json"
        lock = json.loads(path.read_text())
        files, tree = verify_skills.tree_hashes(self.root / ".agents/skills" / name)
        lock["skills"][name].update(files_sha256=files, tree_sha256=tree)
        path.write_text(json.dumps(lock))

    def set_exceptions(self, exceptions):
        path = self.root / "skills-lock.json"
        lock = json.loads(path.read_text())
        lock["shape_exceptions"] = exceptions
        path.write_text(json.dumps(lock))

    def assert_fails(self, message):
        result = self.run_cli()
        self.assertNotEqual(result.returncode, 0)
        self.assertIn(message, result.stderr)

    def assert_passes(self):
        result = self.run_cli()
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_all_failures_report_in_one_run(self):
        self.edit(".agents/skills/ios-build-test/SKILL.md", "Use for", "Helps with")
        path = self.root / ".agents/skills/openspec-apply-change/SKILL.md"
        path.write_text(path.read_text() + "\nChanged content\n")
        result = self.run_cli()
        self.assertIn("Missing trigger clause: ios-build-test", result.stderr)
        self.assertIn("Skill content differs from lock: openspec-apply-change", result.stderr)

    def test_long_body_needs_a_shape_exception_and_a_stale_exception_fails(self):
        self.edit(".agents/skills/ios-build-test/SKILL.md", "# ", "\n" * 500 + "# ")
        self.assert_fails("Skill shape: ios-build-test: body")
        self.set_exceptions({"foundation-models": "vendored", "ios-build-test": "long checklist"})
        self.assert_passes()
        self.set_exceptions({"foundation-models": "vendored", "ios-build-test": "long checklist", "ios-privacy": "x"})
        self.assert_fails("Stale shape exception: ios-privacy")
        self.set_exceptions({"ios-build-test": "long checklist"})
        self.assert_fails("Skill shape: foundation-models: body")
        self.set_exceptions({"foundation-models": "vendored", "ios-build-test": " ", "missing-skill": "x"})
        self.assert_fails("Invalid shape exception: ios-build-test")
        self.assert_fails("Invalid shape exception: missing-skill")

    def test_description_length_is_measured_after_yaml_folding(self):
        path = ".agents/skills/ios-build-test/SKILL.md"
        line = next(item for item in (self.root / path).read_text().splitlines() if item.startswith("description: "))
        folded = "description: >\n  Use for checks.\n" + "  word word word word word word word word\n" * 30
        self.edit(path, line + "\n", folded)
        self.assert_fails("Skill shape: ios-build-test: description")
        self.edit(path, folded, "description: >\n  Use for checks\n  in two lines.\n")
        self.assert_passes()
        self.edit(path, "description: >\n  Use for checks\n  in two lines.\n", "description: >\n\n")
        self.assert_fails("Missing description: ios-build-test")

    def test_local_skill_needs_a_trigger_clause_and_vendored_skills_do_not(self):
        path = ".agents/skills/ios-build-test/SKILL.md"
        self.edit(path, "Use for", "Helps with")
        self.assert_fails("Missing trigger clause: ios-build-test")
        self.edit(path, "Helps with", "Use on")
        self.assert_passes()
        swift = (self.root / ".agents/skills/swift-concurrency/SKILL.md").read_text().split("---")[1]
        self.assertNotRegex(swift, r"\bUse (when|for)\b")

    def test_orphan_reference_in_a_local_skill_fails(self):
        folder = self.root / ".agents/skills/ios-build-test"
        (folder / "references/extra-notes.md").write_text("# Extra\n")
        self.relock("ios-build-test")
        self.assert_fails("Orphan reference: ios-build-test/references/extra-notes.md")
        self.edit(".agents/skills/ios-build-test/SKILL.md", "# ", "Load extra-notes.md for notes.\n\n# ")
        self.assert_passes()
        self.assertTrue((self.root / ".agents/skills/swift-concurrency/references/_index.md").exists())

    def test_missing_neighbor_clause_fails(self):
        path = ".agents/skills/ios-motion-design/SKILL.md"
        self.edit(path, "use ios-motion-review", "see the review skill")
        self.assert_fails("Missing neighbor clause: ios-motion-design")
        self.edit(path, "see the review skill", "use ios-motion-review")
        self.assert_passes()

    def test_unrouted_skill_fails(self):
        row = next(line for line in (self.root / "docs/skills.md").read_text().splitlines()
                   if line.startswith("| `ios-build-test` |"))
        self.edit("docs/skills.md", row + "\n", "")
        self.assert_fails("Unrouted skill: ios-build-test")

    def test_html_and_openspec_skills_are_routed_outside_the_inventory(self):
        inventory = verify_skills.section((self.root / "docs/skills.md").read_text(), "Inventory")
        self.assertNotIn("`html`", inventory)
        self.assertNotIn("`openspec-propose`", inventory)
        self.assert_passes()

    def test_stale_route_and_skill_link_fail(self):
        self.edit("docs/skills.md", "| `design-review` |", "| `ios-missing` | Gone | Local |\n| `design-review` |")
        self.assert_fails("Stale route in docs/skills.md: `ios-missing`")
        self.edit("docs/skills.md", "| `ios-missing` | Gone | Local |\n", "")
        self.edit("docs/skills.md", "](../.agents/skills/ios-charts/SKILL.md)", "](../.agents/skills/ios-chart/SKILL.md)")
        self.assert_fails("Invalid skill link in docs/skills.md: ../.agents/skills/ios-chart/SKILL.md")

    def test_vague_asks_table_is_required_and_capped(self):
        text = (self.root / "docs/skills.md").read_text()
        header = "| Ask | Owner |\n| --- | --- |\n"
        self.assertIn(header, text)
        self.edit("docs/skills.md", header, header + "| \"x\" | y |\n" * 8)
        self.assert_fails("Vague asks: docs/skills.md needs a Vague asks table")
        (self.root / "docs/skills.md").write_text(text.replace("## Vague asks", "## Requests"))
        self.assert_fails("Vague asks: docs/skills.md needs a Vague asks table")

    def test_frontmatter_parses_plain_quoted_folded_and_literal_scalars(self):
        fields, body = verify_skills.frontmatter(
            "---\nname: a\ndescription: >\n  one\n  two\n\n  three\nq: 'it''s'\nd: \"x\"\n"
            "l: |\n  a\n  b\nmetadata:\n  k: v\n---\nBody\n")
        self.assertEqual(fields["description"], "one two\nthree")
        self.assertEqual((fields["q"], fields["d"], fields["l"], fields["name"]), ("it's", "x", "a\nb", "a"))
        self.assertEqual(body, "Body\n")
        self.assertEqual(verify_skills.frontmatter("no frontmatter"), (None, "no frontmatter"))


if __name__ == "__main__":
    unittest.main()
