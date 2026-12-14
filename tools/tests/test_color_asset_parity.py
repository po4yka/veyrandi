"""Each app color set equals its value in the color token source, for every palette and all four appearances.

docs/design/color-tokens.json stores the values; tools/color_tokens.py writes the shell tint color sets
(`--write --target colorsets`) and checks them (`--check --target colorsets`). The default palette uses
ShellTint and ShellTintInk; another palette adds its name (ShellSageTint, ShellSageTintInk). This test
closes the chain to Colors.xcassets, so a native color cannot drift from the design. A color set with no
token is an owner question. ShellSecondaryLabel uses the existing system label base and label2 alpha per appearance.
"""
import json
import pathlib
import subprocess
import sys
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
ASSETS = ROOT / "Sources/VeyrandiPresentation/Resources/Colors.xcassets"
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
    def test_overview_chart_colors_are_generated_from_the_source(self):
        expected = {'ChartInk': 'ink', 'ChartNeutral': 'neutral'}
        for suffix, role in expected.items():
            self.assertEqual(color_tokens.COLORSET_ROLES.get(suffix), role)
        for role in TOKENS['categories']:
            self.assertIn('OverviewCategory' + role.title(), color_tokens.OVERVIEW_COLORSET_SOURCES)
        self.assertIn('OverviewPositive', color_tokens.OVERVIEW_COLORSET_SOURCES)

    def test_overview_covers_keep_the_palette_source_in_all_appearances(self):
        for ident, palette in TOKENS['palettes'].items():
            for suffix in ('Deep', 'Pale'):
                name = color_tokens.colorset_name(TOKENS, ident, 'Cover' + suffix)
                path = ASSETS / (name + '.colorset/Contents.json')
                self.assertTrue(path.exists(), name)
                self.assertEqual(appearances(path),
                                 {mode: palette['cover'][suffix.lower()] for mode in
                                  ((False, False), (True, False), (False, True), (True, True))})

    def test_every_color_set_equals_the_token_source(self):
        result = check(ASSETS)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)

    def test_every_palette_has_a_tint_and_an_ink_set_with_four_appearances(self):
        names = sorted(p.name.removesuffix(".colorset") for p in ASSETS.glob("*.colorset"))
        expected = {}
        for ident, palette in TOKENS["palettes"].items():
            for suffix, role in color_tokens.COLORSET_ROLES.items():
                expected[color_tokens.colorset_name(TOKENS, ident, suffix)] = palette[role]
            for suffix in color_tokens.COVER_COLORSET_ROLES:
                expected[color_tokens.colorset_name(TOKENS, ident, 'Cover' + suffix)] = {
                    mode: palette['cover'][suffix.lower()] for mode in ('light', 'dark', 'icl', 'icd')}
        expected["ShellSecondaryLabel"] = {
            mode: TOKENS["system"]["labelBase"]["light" if mode in ("light", "icl") else "dark"]
            for mode in ("light", "dark", "icl", "icd")
        }
        for name, (section, role) in color_tokens.OVERVIEW_COLORSET_SOURCES.items():
            expected[name] = TOKENS[section][role]
        expected['OverviewOnIdentity'] = TOKENS['onIdentity']
        expected['LumenVeil'] = TOKENS['lumen']['card']
        self.assertEqual(names, sorted(expected), "a color set without a source role, or a missing source color set")
        self.assertIn("ShellTint", expected, "the default palette keeps the plain shell names")
        for name, want in expected.items():
            with self.subTest(colorset=name):
                found = appearances(ASSETS / f"{name}.colorset/Contents.json")
                self.assertEqual(found, {(False, False): want["light"], (True, False): want["dark"],
                                         (False, True): want["icl"], (True, True): want["icd"]})

    def test_secondary_label_keeps_source_alpha_for_every_appearance(self):
        actual = {}
        asset = ASSETS / "ShellSecondaryLabel.colorset/Contents.json"
        for entry in json.loads(asset.read_text())["colors"]:
            values = {a["value"] for a in entry.get("appearances", [])}
            actual[("dark" in values, "high" in values)] = float(entry["color"]["components"]["alpha"])
        source = TOKENS["system"]["label2Alpha"]
        self.assertEqual(actual, {(False, False): source["light"], (True, False): source["dark"],
                                 (False, True): source["icl"], (True, True): source["icd"]})

    def test_veil_keeps_source_alpha_and_is_opaque_with_increase_contrast(self):
        asset = ASSETS / "LumenVeil.colorset/Contents.json"
        actual = {}
        for entry in json.loads(asset.read_text())["colors"]:
            values = {a["value"] for a in entry.get("appearances", [])}
            actual[("dark" in values, "high" in values)] = float(entry["color"]["components"]["alpha"])
        source = TOKENS["veilAlpha"]
        self.assertEqual(actual, {(False, False): source["light"], (True, False): source["dark"],
                                 (False, True): 1.0, (True, True): 1.0})


if __name__ == "__main__":
    unittest.main()
