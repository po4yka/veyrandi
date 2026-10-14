"""Each app color set equals its value in the color token source, for every palette and all four appearances.

docs/design/color-tokens.json stores the values; tools/color_tokens.py writes the shell tint color sets
(`--write --target colorsets`) and checks them (`--check --target colorsets`). The default palette uses
ShellTint and ShellTintInk; another palette adds its name (ShellSageTint, ShellSageTintInk). This test
closes the chain to Colors.xcassets, so a native color cannot drift from the design. A color set with no
token is an owner question.
"""
import json
import pathlib
import subprocess
import sys
import tempfile
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
ASSETS = ROOT / "Sources/VeyrandiUI/Resources/Colors.xcassets"
TOOL = ROOT / "tools/color_tokens.py"
TOKENS = json.loads((ROOT / "docs/design/color-tokens.json").read_text())
sys.path.insert(0, str(ROOT / "tools"))
import color_tokens  # noqa: E402


def check(directory):
    return subprocess.run([sys.executable, str(TOOL), "--check", "--target", "colorsets", "--colorsets-dir", str(directory)],
                          capture_output=True, text=True, check=False)


def appearances(path):
    """Map (dark, high contrast) to #RRGGBB for one color set."""
    out = {}
    for entry in json.loads(path.read_text())["colors"]:
        values = {a["value"] for a in entry.get("appearances", [])}
        components = entry["color"]["components"]
        out[("dark" in values, "high" in values)] = "#" + "".join(components[c][2:] for c in ("red", "green", "blue"))
    return out


class ColorAssetParityTests(unittest.TestCase):
    def test_every_color_set_equals_the_token_source(self):
        result = check(ASSETS)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)

    def test_every_palette_has_a_tint_and_an_ink_set_with_four_appearances(self):
        names = sorted(p.name.removesuffix(".colorset") for p in ASSETS.glob("*.colorset"))
        expected = {}
        for ident, palette in TOKENS["palettes"].items():
            for suffix, role in color_tokens.COLORSET_ROLES.items():
                expected[color_tokens.colorset_name(TOKENS, ident, suffix)] = palette[role]
        self.assertEqual(names, sorted(expected), "a color set without a palette, or a palette without its sets")
        self.assertIn("ShellTint", expected, "the default palette keeps the plain shell names")
        for name, want in expected.items():
            with self.subTest(colorset=name):
                found = appearances(ASSETS / f"{name}.colorset/Contents.json")
                self.assertEqual(found, {(False, False): want["light"], (True, False): want["dark"],
                                         (False, True): want["icl"], (True, True): want["icd"]})

    def test_drift_is_reported(self):
        with tempfile.TemporaryDirectory() as directory:
            folder = pathlib.Path(directory)
            subprocess.run([sys.executable, str(TOOL), "--write", "--target", "colorsets", "--colorsets-dir", str(folder)], check=True)
            path = folder / "ShellTint.colorset/Contents.json"
            data = json.loads(path.read_text())
            data["colors"][1]["color"]["components"]["red"] = "0x00"
            path.write_text(json.dumps(data))
            result = check(folder)
        self.assertEqual(result.returncode, 1)
        self.assertIn("ShellTint", result.stdout)


if __name__ == "__main__":
    unittest.main()
