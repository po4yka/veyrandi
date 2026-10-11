"""Color diagnostics are advisory; invalid report input remains an error."""
import pathlib
import subprocess
import sys
import tempfile
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
COMMAND = ROOT / ".agents/skills/ios-html-mockup/scripts/token-matrix.py"

MOCKUP = """<!doctype html><html><head><style>
.app {
  --bg: #ffffff; --label: #999999; --label2: #bbbbbb; --cap: #999999;
  --fill: #eeeeee; --track: #eeeeee; --ink: #bbbbbb;
  --pos: #bb3333; --warn: #bb3333; --neg: #bb3333; --neutral: #bbbbbb;
  --c-food: #bb3333; --c-travel: #bb3333;
  --lead: #f2f2f7; --lead-ink: #000000; --lead-mix: 14%; --lead-track: #dddddd;
}
.app.dark { --bg: #000000; --label: #ffffff; --lead: #1c1c1e; --lead-ink: #ffffff; }
.app.ink:not(.dark) { --lead: #131315; --lead-ink: #ffffff; --c-food: #222222; }
.app.ink:not(.dark) .lead { --c-food: #ffd600; }
.app[data-pal=lagoon] { --tint: #999999; --on-tint: #ffffff; }
.app.dark[data-pal=lagoon] { --tint: #637ffe; }
</style></head><body><div class="app" data-pal="lagoon"
style="color:var(--label);background:var(--bg)">Example amount</div></body></html>
"""


def run(path, *flags):
    return subprocess.run(
        [sys.executable, str(COMMAND), str(path), *flags],
        capture_output=True, text=True, check=False,
    )


class TokenMatrixTests(unittest.TestCase):
    def test_color_metrics_are_warnings_without_acceptance_verdict(self):
        with tempfile.TemporaryDirectory() as directory:
            path = pathlib.Path(directory) / "mockup.html"
            path.write_text(MOCKUP)
            result = run(path, "--fail-only")
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertIn("WARN --label on --bg [all palettes] L ", result.stdout)
        self.assertIn("WARN --on-tint on --tint (primary action) [all palettes] D ", result.stdout)
        self.assertIn("WARN hue --c-food vs --pos", result.stdout)
        self.assertIn("no acceptance verdict", result.stdout)
        self.assertNotIn("FAIL ", result.stdout)

    def test_lead_checks_read_lead_overrides_and_page_checks_skip_ink(self):
        with tempfile.TemporaryDirectory() as directory:
            path = pathlib.Path(directory) / "mockup.html"
            path.write_text(MOCKUP)
            result = run(path)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        # The nested .lead rule replaces the dark Ink value #222222 with #FFD600 on the lead sheet.
        self.assertNotIn("--c-food on its lead tile [all palettes] L/ink", result.stdout)
        self.assertRegex(result.stdout, r"--label on --bg +all +[\d.]+!? +[\d.]+!? +-\n")

    def test_missing_input_is_an_error(self):
        with tempfile.TemporaryDirectory() as directory:
            result = run(pathlib.Path(directory) / "missing.html")
        self.assertEqual(result.returncode, 2)
        self.assertIn("not found", result.stderr)

    def test_unsupported_token_input_is_an_error(self):
        for markup, message in [
            ("<!doctype html><html><body>No tokens</body></html>", "no <style> block"),
            ("<style>.other { color: #111111; }</style>", "no .app custom properties"),
            ("<style>.app { --label: #111111; }</style>", "no .app[data-pal] palette"),
        ]:
            with self.subTest(message=message), tempfile.TemporaryDirectory() as directory:
                path = pathlib.Path(directory) / "unsupported.html"
                path.write_text(markup)
                result = run(path)
                self.assertEqual(result.returncode, 2, result.stderr)
                self.assertIn(message, result.stderr)


if __name__ == "__main__":
    unittest.main()
