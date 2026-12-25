"""The color token tool writes each token copy, finds drift, and gates contrast and category separation."""
import json
import pathlib
import subprocess
import sys
import tempfile
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
COMMAND = ROOT / "tools/color_tokens.py"
SOURCE = ROOT / "docs/design/color-tokens.json"

def run(*args):
    return subprocess.run([sys.executable, str(COMMAND), *map(str, args)], capture_output=True, text=True, check=False)


def tokens():
    return json.loads(SOURCE.read_text())


class Workspace:
    """A temporary token source and color set directory."""

    def __init__(self, data=None):
        self._dir = tempfile.TemporaryDirectory()
        self.path = pathlib.Path(self._dir.name)
        self.source = self.path / "color-tokens.json"
        self.source.write_text(json.dumps(data or tokens()))
        self.colorsets = self.path / "Colors.xcassets"

    def run(self, *args):
        return run("--source", self.source, "--colorsets-dir", self.colorsets, *args)

    def close(self):
        self._dir.cleanup()


class WriteAndCheckTests(unittest.TestCase):
    def setUp(self):
        self.ws = Workspace()
        self.addCleanup(self.ws.close)

    def test_write_colorsets_has_light_dark_and_high_contrast_appearances(self):
        result = self.ws.run("--write", "--target", "colorsets")
        self.assertEqual(result.returncode, 0, result.stderr)
        tint = json.loads((self.ws.colorsets / "ShellTint.colorset/Contents.json").read_text())
        found = {}
        for entry in tint["colors"]:
            values = sorted(a["value"] for a in entry.get("appearances", []))
            c = entry["color"]["components"]
            found[tuple(values)] = "#" + "".join(c[k][2:] for k in ("red", "green", "blue"))
        self.assertEqual(found, {(): "#1C1C1E", ("dark",): "#F2F2F7", ("high",): "#000000", ("dark", "high"): "#FFFFFF"})
        ink = json.loads((self.ws.colorsets / "ShellTintInk.colorset/Contents.json").read_text())
        self.assertEqual(len(ink["colors"]), 4)

    def test_colorsets_cover_every_palette_and_remove_stale_palette_sets(self):
        stale = self.ws.colorsets / "ShellLagoonTint.colorset"
        stale.mkdir(parents=True)
        (stale / "Contents.json").write_text("{}")
        (self.ws.colorsets / "AccentOther.colorset").mkdir(parents=True)
        self.assertEqual(self.ws.run("--check", "--target", "colorsets").returncode, 1)
        result = self.ws.run("--write", "--target", "colorsets")
        self.assertEqual(result.returncode, 0, result.stderr)
        names = sorted(p.name for p in self.ws.colorsets.glob("*.colorset"))
        wanted = ['ShellSecondaryLabel.colorset']
        for ident, palette in tokens()['palettes'].items():
            prefix = 'Shell' + ('' if ident == tokens()['defaultPalette'] else palette['name'])
            wanted += [prefix + suffix + '.colorset' for suffix in ('Tint', 'TintInk', 'Mark', 'Solid', 'ChartInk', 'ChartNeutral', 'CoverDeep', 'CoverMid', 'CoverPale')]
        wanted += ['OverviewCategory' + role.title() + '.colorset' for role in tokens()['categories']]
        wanted += ['Overview' + role + '.colorset' for role in ('Positive', 'Negative', 'Warning', 'OnIdentity')]
        wanted += ['Lumen' + role[0].upper() + role[1:] + '.colorset' for role in tokens()['lumen']]
        wanted += ['Scene' + role.title() + '.colorset' for role in tokens()['scene']]
        wanted += ['LumenVeil.colorset']
        self.assertEqual(names, sorted(["AccentOther.colorset", *wanted]),
                         "every palette keeps tint/ink; canonical secondary exists; stale tints are removed; unrelated assets stay")
        sage = json.loads((self.ws.colorsets / "ShellSageTint.colorset/Contents.json").read_text())
        self.assertEqual(sage["colors"][0]["color"]["components"]["red"], "0x" + tokens()["palettes"]["sage"]["tint"]["light"][1:3])
        self.assertEqual(self.ws.run("--check", "--target", "colorsets").returncode, 0)

    def test_check_names_drifted_colorsets(self):
        self.ws.run("--write", "--target", "colorsets")
        path = self.ws.colorsets / "ShellTint.colorset/Contents.json"
        path.write_text(path.read_text().replace('"0x1C"', '"0x1D"', 1))
        result = self.ws.run("--check", "--target", "colorsets")
        self.assertEqual(result.returncode, 1)
        self.assertIn("ShellTint", result.stdout)


    def test_secondary_label_keeps_four_original_base_colors_and_alphas(self):
        result = self.ws.run("--write", "--target", "colorsets")
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        asset = self.ws.colorsets / "ShellSecondaryLabel.colorset/Contents.json"
        self.assertTrue(asset.is_file(), "The native canonical secondary-label asset must be generated.")
        actual = {}
        for entry in json.loads(asset.read_text())["colors"]:
            appearance = tuple(sorted(item["value"] for item in entry.get("appearances", [])))
            components = entry["color"]["components"]
            actual[appearance] = ("#" + "".join(components[k][2:] for k in ("red", "green", "blue")),
                                  float(components["alpha"]))
        system = tokens()["system"]
        self.assertEqual(actual, {
            (): (system["labelBase"]["light"], system["label2Alpha"]["light"]),
            ("dark",): (system["labelBase"]["dark"], system["label2Alpha"]["dark"]),
            ("high",): (system["labelBase"]["light"], system["label2Alpha"]["icl"]),
            ("dark", "high"): (system["labelBase"]["dark"], system["label2Alpha"]["icd"]),
        })

    def test_check_without_a_target_checks_the_color_sets(self):
        self.assertEqual(self.ws.run("--write", "--target", "colorsets").returncode, 0)
        self.assertEqual(self.ws.run("--check").returncode, 0)
        (self.ws.colorsets / "ShellTint.colorset/Contents.json").unlink()
        result = self.ws.run("--check")
        self.assertEqual(result.returncode, 1)
        self.assertIn("ShellTint", result.stdout)

    def test_check_rejects_missing_secondary_label_and_each_appearance_alpha_drift(self):
        self.assertEqual(self.ws.run("--write", "--target", "colorsets").returncode, 0)
        asset = self.ws.colorsets / "ShellSecondaryLabel.colorset/Contents.json"
        asset.unlink(missing_ok=True)
        missing = self.ws.run("--check", "--target", "colorsets")
        self.assertEqual(missing.returncode, 1)
        self.assertIn("ShellSecondaryLabel", missing.stdout)
        for index in range(4):
            for component, altered in (("alpha", "0.100"), ("red", "0x00")):
                with self.subTest(appearance=index, component=component):
                    self.assertEqual(self.ws.run("--write", "--target", "colorsets").returncode, 0)
                    contents = json.loads(asset.read_text())
                    contents["colors"][index]["color"]["components"][component] = altered
                    asset.write_text(json.dumps(contents))
                    drift = self.ws.run("--check", "--target", "colorsets")
                    self.assertEqual(drift.returncode, 1)
                    self.assertIn("ShellSecondaryLabel", drift.stdout)


class GateTests(unittest.TestCase):
    def gate(self, mutate):
        data = tokens()
        mutate(data)
        ws = Workspace(data)
        self.addCleanup(ws.close)
        return ws.run("--gate")

    def assert_fails(self, mutate, *needles):
        result = self.gate(mutate)
        self.assertEqual(result.returncode, 1, result.stdout + result.stderr)
        for needle in needles:
            self.assertIn(needle, result.stdout)

    def test_stored_values_pass(self):
        result = run("--source", SOURCE, "--gate")
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)

    def test_increase_contrast_fill_gates_every_text_token(self):
        # R2S-09: under Increase Contrast the system fill is darker, so label, secondary, caption, and tint text are gated on it.
        data = tokens()
        data["system"]["fill"]["icd"] = ["#787880", 0.40]
        ws = Workspace(data)
        self.addCleanup(ws.close)
        self.assertEqual(ws.run("--gate").returncode, 0)
        data["system"]["fill"]["icd"] = ["#787880", 0.95]
        dark = Workspace(data)
        self.addCleanup(dark.close)
        result = dark.run("--gate")
        self.assertEqual(result.returncode, 1, result.stdout)
        self.assertIn("--label [icd]", result.stdout)
        self.assertIn("--tint [icd]", result.stdout)
        self.assertIn("--label2 [icd]", result.stdout)

    def test_increase_contrast_tint_on_a_fill_below_seven(self):
        # R2S-01: Slate IC light #254560 gave 6.84:1 on the fill over the lead sheet #F2F2F7.
        def mutate(d): d["palettes"]["slate"]["tint"]["icl"] = "#254560"
        self.assert_fails(mutate, "slate --tint [icl]", "7")

    def test_increase_contrast_secondary_label_on_a_fill_below_seven(self):
        def mutate(d): d["system"]["label2Alpha"]["icl"] = 0.95
        self.assert_fails(mutate, "--label2 [icl]")

    def test_selected_segment_label_is_gated_on_its_thumb(self):
        # R2S-03: white text on a white .26 thumb gave 4.78:1 under Increase Contrast dark.
        def mutate(d):
            d["system"]["segThumb"]["icd"] = ["#FFFFFF", 0.3]
            d["system"]["segOn"]["icd"] = "#FFFFFF"
        self.assert_fails(mutate, "--seg-on on --seg-thumb over fill [icd]")

    def test_increase_contrast_surfaces_are_gated(self):
        data = tokens()
        data["surfaces"]["icd"] = data["surfaces"]["dark"] + ["#8A8A8E"]
        ws = Workspace(data)
        self.addCleanup(ws.close)
        result = ws.run("--gate")
        self.assertEqual(result.returncode, 1, result.stdout)
        self.assertIn("on #8A8A8E", result.stdout)

    def test_secondary_text_below_floor_on_a_fill(self):
        def mutate(d): d["system"]["label2Alpha"]["light"] = 0.70
        self.assert_fails(mutate, "--label2", "[light]")

    def test_scene_color_near_a_status_color(self):
        def mutate(d): d["scene"]["leaf"]["light"] = "#257856"
        self.assert_fails(mutate, "scene leaf [light]", "--pos")

    def test_mark_below_the_text_floor(self):
        def mutate(d): d["palettes"]["slate"]["mark"]["dark"] = "#1D4A8F"
        self.assert_fails(mutate, "slate --mark", "[dark]")

    def test_system_white_on_a_light_solid(self):
        def mutate(d): d["palettes"]["slate"]["solid"]["dark"] = "#A9C6EE"
        self.assert_fails(mutate, "slate system white on --solid", "[dark]")

    def test_graphic_below_floor(self):
        def mutate(d): d["palettes"]["slate"]["neutral"]["light"] = "#B0B0B0"
        self.assert_fails(mutate, "slate --neutral", "[light]")

    def test_increase_contrast_value_lower_than_normal(self):
        def mutate(d): d["categories"]["travel"]["icl"] = "#3F6FC0"
        self.assert_fails(mutate, "--c-travel", "[icl]", "lower than its normal value")

    def test_uncategorized_on_a_track(self):
        def mutate(d): d["categories"]["uncat"]["dark"] = "#8E8E93"
        self.assert_fails(mutate, "--c-uncat", "track")

    def test_category_hues_too_close(self):
        def mutate(d):
            d["floors"]["categoryHueGap"] = 25
            d["categories"]["transport"] = dict(d["categories"]["travel"])
        self.assert_fails(mutate, "hue gap", "transport", "travel")

    def test_category_color_blindness_distance(self):
        def mutate(d): d["categories"]["health"] = dict(d["categories"]["subs"])
        self.assert_fails(mutate, "color-blindness", "health", "subs")

    def test_category_too_near_a_status_color(self):
        def mutate(d): d["categories"]["housing"] = dict(d["status"]["neg"])
        self.assert_fails(mutate, "housing", "--neg")

    def test_flat_chip_too_strong_for_the_name(self):
        def mutate(d): d["chipLight"]["flat"]["dark"] = 0.6
        self.assert_fails(mutate, "--label on the flat chip of --c-groceries", "[dark]", "on #")

    def test_chip_light_needs_a_lighter_dark_value(self):
        def mutate(d): d["categories"]["housing"]["dark"] = "#5A1F28"
        self.assert_fails(mutate, "--c-housing dark value", "not lighter")


class InputTests(unittest.TestCase):
    def test_missing_source(self):
        result = run("--source", "/nonexistent/color-tokens.json", "--gate")
        self.assertEqual(result.returncode, 2)
        self.assertIn("color-tokens.json", result.stderr)

    def test_malformed_source(self):
        with tempfile.TemporaryDirectory() as directory:
            path = pathlib.Path(directory) / "color-tokens.json"
            path.write_text("{not json")
            result = run("--source", path, "--gate")
        self.assertEqual(result.returncode, 2)

    def test_source_without_a_required_key(self):
        data = tokens()
        del data["floors"]
        ws = Workspace(data)
        self.addCleanup(ws.close)
        result = ws.run("--gate")
        self.assertEqual(result.returncode, 2)
        self.assertIn("floors", result.stderr)

    def test_a_page_target_is_rejected(self):
        ws = Workspace()
        self.addCleanup(ws.close)
        result = ws.run("--check", "--target", "page.html")
        self.assertEqual(result.returncode, 2)
        self.assertIn("the only target is colorsets", result.stderr)
        self.assertEqual(ws.run("--write", "--target", "page.html").returncode, 2)


if __name__ == "__main__":
    unittest.main()
