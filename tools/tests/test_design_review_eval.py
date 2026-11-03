"""Known-answer cases for the design reviewer: the cases match real revisions, and scoring is exact."""
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools"))
import design_review_eval as evals  # noqa: E402
import screen_text_lint as lint  # noqa: E402


def has_revision(revision):
    return subprocess.run(["git", "cat-file", "-e", f"{revision}^{{commit}}"], cwd=ROOT, check=False).returncode == 0


class CaseTests(unittest.TestCase):
    def test_each_case_names_text_that_its_defect_revision_shows_and_its_clean_revision_does_not(self):
        cases = evals.load_cases()
        self.assertEqual(len({c["id"] for c in cases}), len(cases))
        for case in cases:
            if not (has_revision(case["defect_revision"]) and has_revision(case["clean_revision"])):
                self.skipTest("a shallow checkout lacks the case revisions")
            defect = evals.source_at(case["defect_revision"], case["artifact"])
            clean = evals.source_at(case["clean_revision"], case["artifact"])
            for item in case["expected"]:
                with self.subTest(case=case["id"], text=item["text"]):
                    self.assertIn(item["text"], defect)
                    self.assertNotIn(item["text"], clean)
                    self.assertIn(item["rubric"], range(1, 9))

    def test_the_lint_finds_the_layout_captions_of_the_defect_revisions_and_none_after_the_fix(self):
        found = {}
        for case in evals.load_cases():
            if not has_revision(case["defect_revision"]):
                self.skipTest("a shallow checkout lacks the case revisions")
            for kind in ("defect", "clean"):
                source = evals.source_at(case[f"{kind}_revision"], case["artifact"])
                texts = [f.text for f in lint.lint_source(case["artifact"] + ".html", source, allow=set())]
                found[(case["id"], kind)] = [item["text"] for item in case["expected"]
                                             if any(item["text"] in text for text in texts)]
        self.assertIn("A dot is a charge", found[("subscription-costs-keys", "defect")])
        self.assertIn("Solid: recorded. Dashed: planned.", found[("subscription-cost-sheet-keys", "defect")])
        self.assertEqual(len(found[("empty-cards", "defect")]), 2)
        self.assertTrue(all(not texts for (case, kind), texts in found.items() if kind == "clean"), found)


class ScoreTests(unittest.TestCase):
    CASE = {"id": "c", "expected": [{"rubric": 1, "text": "A dot is a charge; a large dot"},
                                    {"rubric": 2, "text": "Possible matches are unlinked expenses"}]}

    def test_recall_counts_quoted_problems_and_clean_citations_are_false_positives(self):
        defect = [{"problem": "Key sentence 'A dot is a charge; a large dot is…' explains the marks", "rubric": 1},
                  {"problem": "Spacing is tight", "rubric": 6}]
        clean = [{"problem": "Still shows: A dot is a charge; a large dot.", "rubric": 1},
                 {"problem": "Possible matches differ from the base", "rubric": 3}]
        result = evals.score(self.CASE, defect, clean)
        self.assertEqual((result["recall"], result["missed"]), (0.5, ["Possible matches are unlinked expenses"]))
        self.assertEqual(len(result["false_positives"]), 1)

    def test_score_command_reads_the_key_and_fails_below_the_threshold(self):
        with tempfile.TemporaryDirectory() as folder:
            path = Path(folder)
            (path / "key.json").write_text('{"case": "subscription-costs-keys", "a": "clean", "b": "defect"}')
            (path / "a.json").write_text("[]")
            (path / "b.json").write_text('[{"problem": "\\"A dot is a charge; a large dot is…\\" is a key", "rubric": 1}]')
            result = subprocess.run([sys.executable, str(ROOT / "tools/design_review_eval.py"), "score", folder],
                                    capture_output=True, text=True, check=False)
        self.assertEqual(result.returncode, 1, result.stdout)
        self.assertIn('"recall": 0.25', result.stdout)


if __name__ == "__main__":
    unittest.main()
