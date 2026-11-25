"""Swift comment scanner: strings stay, comments go, tool directives stay (docs/adr/0001-no-code-comments.md)."""
import json
import sys
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools"))
import swift_comments as comments  # noqa: E402

SOURCE = '''// header

import Foundation

/// Doc
/// more
struct A {
    // inside

    let url = "http://x.com/*not*/" // trailing
    let raw = #"raw // "quoted" \\#(1 + 2) // x"#
    let multi = """
    text // not a comment \\(f("a // b")) /* no */
    """ /* block */ + "x"
    // swiftlint:disable:next force_unwrapping
    let z = 1 /* a /* nested */ b */ + 2
    func f() { do {} catch { /* ignored */ } }

    // end
}
'''

STRIPPED = '''import Foundation

struct A {
    let url = "http://x.com/*not*/"
    let raw = #"raw // "quoted" \\#(1 + 2) // x"#
    let multi = """
    text // not a comment \\(f("a // b")) /* no */
    """ + "x"
    // swiftlint:disable:next force_unwrapping
    let z = 1 + 2
    func f() { do {} catch {} }
}
'''


class ScanTests(unittest.TestCase):
    def test_finds_comments_outside_strings(self):
        found = [c.text for c in comments.scan(SOURCE) if not c.directive]
        self.assertEqual(found, ["// header", "/// Doc", "/// more", "// inside", "// trailing",
                                 "/* block */", "/* a /* nested */ b */", "/* ignored */", "// end"])

    def test_keeps_tool_directives(self):
        directives = [c.text for c in comments.scan(SOURCE) if c.directive]
        self.assertEqual(directives, ["// swiftlint:disable:next force_unwrapping"])

    def test_strip_removes_comment_lines_and_extra_blank_lines(self):
        self.assertEqual(comments.strip(SOURCE), STRIPPED)

    def test_strip_keeps_a_file_without_comments(self):
        self.assertEqual(comments.strip(STRIPPED), STRIPPED)


class StripEdgeTests(unittest.TestCase):
    CASES = {
        "struct S {\n    /* a\n       b */\n    let x = 1\n    // c\n    let y = 2\n}\n":
            "struct S {\n    let x = 1\n    let y = 2\n}\n",
        "/* a\n b\n c */\n// c\nlet s = \"\"\"\n\n    x\n    \"\"\"\n": "let s = \"\"\"\n\n    x\n    \"\"\"\n",
        "let/* c */x = 1\n": "let x = 1\n",
        "foo(a /* x */)\n": "foo(a)\n",
        "f { x /* c */ }\n": "f { x }\n",
        "let r = #/a//b/*c/#\n// d\nlet z = 1\n": "let r = #/a//b/*c/#\nlet z = 1\n",
        "let r = ##\"a // \"# b\"## // c\n": "let r = ##\"a // \"# b\"##\n",
    }

    def test_edge_cases(self):
        for source, expected in self.CASES.items():
            with self.subTest(source=source):
                self.assertEqual(comments.strip(source), expected)


class RecordTests(unittest.TestCase):
    def test_rerun_adds_no_duplicates(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            tsv = root / "a.tsv"
            tsv.write_text("Sources/VeyrandiCore/Domain/Money/A.swift#0\tD\trounding — Round half to even.\n"
                           "App/B.swift#0\tE\tMagic value — Replace the constant.\n"
                           "App/B.swift#1\tT\t\n")
            adr, issues = root / "adr", root / "issues.md"
            adr.mkdir()
            (adr / "0001-no-code-comments.md").write_text("# 0001\n")
            with patch.object(comments, "ADR", adr), patch.object(comments, "ISSUES", issues):
                args = type("Args", (), {"tsv": [str(tsv)]})()
                comments.command_record(args)
                comments.command_record(args)
            money = (adr / "0002-money.md").read_text()
            self.assertEqual(money.count("Round half to even."), 1)
            self.assertIn("### VeyrandiCore: Rounding", money)
            self.assertEqual(issues.read_text().count("Magic value"), 1)


class RatchetTests(unittest.TestCase):
    def run_check(self, baseline, actual):
        with tempfile.TemporaryDirectory() as folder:
            path = Path(folder) / "baseline.json"
            path.write_text(json.dumps(baseline))
            with patch.object(comments, "BASELINE", path), patch.object(comments, "counts", return_value=actual):
                return comments.command_check(None)

    def test_a_new_comment_fails(self):
        self.assertEqual(self.run_check({}, {"Sources/A.swift": 1}), 1)

    def test_a_count_at_the_baseline_passes(self):
        self.assertEqual(self.run_check({"Sources/A.swift": 2}, {"Sources/A.swift": 2}), 0)

    def test_update_refuses_a_missing_baseline_without_init(self):
        with tempfile.TemporaryDirectory() as folder, patch.object(comments, "BASELINE", Path(folder) / "none.json"):
            self.assertEqual(comments.command_update(type("Args", (), {"init": False})()), 1)

    def test_update_refuses_growth(self):
        with tempfile.TemporaryDirectory() as folder:
            path = Path(folder) / "baseline.json"
            path.write_text("{}")
            with patch.object(comments, "BASELINE", path), patch.object(comments, "counts", return_value={"A.swift": 1}):
                self.assertEqual(comments.command_update(type("Args", (), {"init": False})()), 1)
            self.assertEqual(path.read_text(), "{}")

    def test_a_removed_comment_requires_a_tighter_baseline(self):
        self.assertEqual(self.run_check({"Sources/A.swift": 2}, {"Sources/A.swift": 1}), 1)


if __name__ == "__main__":
    unittest.main()
