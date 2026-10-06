"""Color diagnostics are advisory; invalid report input remains an error."""
import pathlib
import subprocess
import sys
import tempfile
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
COMMAND = ROOT / ".agents/skills/ios-html-mockup/scripts/token-matrix.py"

MOCKUP = """<!doctype html><html><head><style>
.veyrandiapp {
  --bg-card: #ffffff; --bg-card-2: #ffffff; --bg-grouped: #ffffff;
  --label: #999999; --label-2: #bbbbbb; --text-2: #999999;
  --text-currency: #999999; --fill-3: #eeeeee;
  --cat-food: #bb3333; --cat-travel: #bb3333; --cat-mix: 20%;
  --pos: #bb3333; --warn: #bb3333; --neg: #bb3333;
  --neutral: #bbbbbb; --chart-ink: #bbbbbb; --chart-track: #eeeeee;
}
.veyrandiapp[data-palette="lagoon"] { --tint: #999999; }
</style></head><body><div class="veyrandiapp" data-palette="lagoon"
style="color:var(--label);background:var(--bg-card)">Example amount</div></body></html>
"""


class TokenMatrixTests(unittest.TestCase):
    def test_color_metrics_are_warnings_without_acceptance_verdict(self):
        with tempfile.TemporaryDirectory() as directory:
            path = pathlib.Path(directory) / "mockup.html"
            path.write_text(MOCKUP)
            result = subprocess.run(
                [sys.executable, str(COMMAND), str(path), "--fail-only"],
                capture_output=True, text=True, check=False,
            )
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertIn("WARN --label on --bg-card", result.stdout)
        self.assertIn("WARN hue --cat-food vs --pos", result.stdout)
        self.assertIn("WARN no Increase Contrast override", result.stdout)
        self.assertIn("no acceptance verdict", result.stdout)
        self.assertNotIn("FAIL ", result.stdout)

    def test_missing_input_is_an_error(self):
        with tempfile.TemporaryDirectory() as directory:
            result = subprocess.run(
                [sys.executable, str(COMMAND), str(pathlib.Path(directory) / "missing.html")],
                capture_output=True, text=True, check=False,
            )
        self.assertEqual(result.returncode, 2)
        self.assertIn("not found", result.stderr)

    def test_unsupported_token_input_is_an_error(self):
        for markup, message in [
            ("<!doctype html><html><body>No tokens</body></html>", "no <style> block"),
            ("<style>.other { color: #111111; }</style>", "no .veyrandiapp custom properties"),
            ("<style>.veyrandiapp { --label: #111111; }</style>", "no supported .veyrandiapp token palette"),
        ]:
            with self.subTest(message=message), tempfile.TemporaryDirectory() as directory:
                path = pathlib.Path(directory) / "unsupported.html"
                path.write_text(markup)
                result = subprocess.run(
                    [sys.executable, str(COMMAND), str(path)],
                    capture_output=True, text=True, check=False,
                )
                self.assertEqual(result.returncode, 2, result.stderr)
                self.assertIn(message, result.stderr)


if __name__ == "__main__":
    unittest.main()
