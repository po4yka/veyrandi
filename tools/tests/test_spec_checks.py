import importlib.util
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools/git-hooks"))
from spec_impact import notes, spec_paths  # noqa: E402

LOADER = importlib.util.spec_from_file_location("check_specs", ROOT / "tools/check-specs.py")
check_specs = importlib.util.module_from_spec(LOADER)
LOADER.loader.exec_module(check_specs)

GOOD = """---
paths:
  - Sources/Card
---
# card Specification

## Purpose
Show one card.

## Requirements

### Requirement: Card value

The card SHALL show the value.

#### Scenario: Value

- **WHEN** the value is 1
- **THEN** the card shows "1"
"""
OWNERS = {"docs/specs/card.md": ["Sources/Card"]}


class SpecFormatTests(unittest.TestCase):
    def check(self, text):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            (root / "Sources/Card").mkdir(parents=True)
            return check_specs.problems("card.md", text, root)

    def test_valid_spec_passes(self):
        self.assertEqual(self.check(GOOD), [])

    def test_each_broken_rule_is_reported(self):
        cases = {
            "front matter": GOOD.split("---\n", 2)[2],
            "does not exist: Sources/Gone": GOOD.replace("Sources/Card", "Sources/Gone"),
            "SHALL or MUST": GOOD.replace("SHALL show", "shows"),
            "at least one scenario": GOOD.split("#### Scenario")[0],
            "**WHEN** line": GOOD.replace("- **WHEN** the value is 1\n", ""),
            "duplicate requirement": GOOD + GOOD.split("## Requirements\n")[1],
            "'## Purpose'": GOOD.replace("## Purpose\nShow one card.\n", ""),
            "**THEN** line": GOOD.replace('- **THEN** the card shows "1"\n', ""),
            "'## Requirements' section": GOOD.replace("## Requirements\n", ""),
            "at least one '### Requirement:'": GOOD.split("### Requirement")[0],
            "under '## Requirements'": GOOD.replace("## Requirements\n", "## Requirements\n\n## Notes\n"),
            "leading or trailing '/'": GOOD.replace("  - Sources/Card\n", "  - Sources/Card/\n"),
            "without '.', '..'": GOOD.replace("  - Sources/Card\n", "  - ./Sources/Card\n"),
        }
        for expected, text in cases.items():
            with self.subTest(expected):
                self.assertTrue(any(expected in problem for problem in self.check(text)), self.check(text))

    def test_living_specs_pass(self):
        self.assertEqual(check_specs.main(), 0)


class SpecImpactTests(unittest.TestCase):
    def test_paths_come_from_front_matter(self):
        self.assertEqual(spec_paths(GOOD), ["Sources/Card"])
        self.assertIsNone(spec_paths("# No front matter\n"))

    def test_code_without_spec_warns_unless_the_trailer_says_none(self):
        found = notes("fix: card", ["Sources/Card/View.swift"], OWNERS)
        self.assertEqual(len(found), 1)
        self.assertIn("docs/specs/card.md covers Sources/Card/View.swift", found[0])
        self.assertEqual(notes("fix: card\n\nSpec-Impact: none\n", ["Sources/Card/View.swift"], OWNERS), [])

    def test_trailer_must_be_its_own_line(self):
        self.assertEqual(len(notes("fix: card\n\nSpec-Impact:\n\nnone\n", ["Sources/Card/View.swift"], OWNERS)), 1)
        self.assertEqual(notes("fix: card\n\nspec-impact: NONE\n", ["Sources/Card/View.swift"], OWNERS), [])

    def test_test_files_are_not_covered_code(self):
        owners = {"docs/specs/tool.md": ["tools"]}
        self.assertEqual(notes("test: tool", ["tools/tests/test_tool.py"], owners), [])
        found = notes("fix: tool", ["tools/tool.py", "tools/tests/test_tool.py", "docs/specs/tool.md"], owners)
        self.assertIn("Review the spec diff first", found[0])

    def test_prefix_matches_whole_path_parts_only(self):
        self.assertEqual(notes("fix: card", ["Sources/CardStack/View.swift", "docs/guide.md"], OWNERS), [])

    def test_code_tests_and_spec_together_get_a_review_note(self):
        files = ["Sources/Card/View.swift", "Tests/CardTests/ViewTests.swift", "docs/specs/card.md"]
        found = notes("feat: card", files, OWNERS)
        self.assertEqual(len(found), 1)
        self.assertIn("Review the spec diff first", found[0])
        self.assertEqual(notes("feat: card", ["Sources/Card/View.swift", "docs/specs/card.md"], OWNERS), [])


if __name__ == "__main__":
    unittest.main()
