"""The token report warns by default; its gate mode fails on contrast floors and category separation."""
import json
import pathlib
import subprocess
import sys
import tempfile
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
COMMAND = ROOT / ".agents/skills/ios-html-mockup/scripts/token-matrix.py"

FLOORS = {"text": [4.5, 7.0], "graphic": [3.0, 3.0], "boldLabel": 3.0, "categoryCvd": 0.035,
          "statusSeparation": 0.07, "tintSeparation": 0.04, "categoryHueGap": 25, "achromaticChroma": 0.02}

LOW = """<!doctype html><html><head><style>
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

CLEAN_CSS = """
.app{--bg:#FFFFFF;--label:#000000;--fill:rgba(120,120,128,.16);--c-a:#86323E;--c-b:#07858A;--pos:#057836;--tile-mix:14%}
.app.dark{--bg:#000000;--label:#FFFFFF;--fill:rgba(120,120,128,.32);--c-a:#D57981;--c-b:#72DEE4;--pos:#64CF80;--tile-mix:22%}
.app[data-pal=slate]{--tint:#3D5E7A;--on-tint:#FFFFFF}
.app.dark[data-pal=slate]{--tint:#92B6D5;--on-tint:#0A1723}
@media (prefers-contrast: more){
.app{--c-a:#73202E;--c-b:#076B6F;--pos:#035D28}
.app.dark{--c-a:#F19299;--c-b:#80ECF1;--pos:#7CE695}
.app[data-pal=slate]{--tint:#254560;--on-tint:#FFFFFF}
.app.dark[data-pal=slate]{--tint:#C2E2FF;--on-tint:#030E19}
}
"""
USES = '<div class="app" data-pal="slate" style="color:var(--label);background:var(--bg);border-color:var(--fill);outline-color:var(--tint);caret-color:var(--on-tint);fill:var(--pos);--x:var(--tile-mix)"><i style="color:var(--c-${id})"></i></div>'


def page(css, body=USES):
    return f"<!doctype html><html><head><style>{css}</style></head><body>{body}</body></html>"


class Workspace:
    def __init__(self, markup, floors=None):
        self._dir = tempfile.TemporaryDirectory()
        self.path = pathlib.Path(self._dir.name)
        self.mockup = self.path / "mockup.html"
        self.mockup.write_text(markup)
        self.tokens = self.path / "color-tokens.json"
        self.tokens.write_text(json.dumps({"floors": floors or FLOORS}))

    def run(self, *flags):
        return subprocess.run([sys.executable, str(COMMAND), str(self.mockup), "--tokens", str(self.tokens), *flags],
                              capture_output=True, text=True, check=False)

    def close(self):
        self._dir.cleanup()


class TokenMatrixTests(unittest.TestCase):
    def workspace(self, markup, floors=None):
        ws = Workspace(markup, floors)
        self.addCleanup(ws.close)
        return ws

    def test_advisory_mode_warns_and_exits_zero(self):
        result = self.workspace(LOW).run("--fail-only")
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertIn("WARN --label on --bg [all palettes] L ", result.stdout)
        self.assertIn("WARN --on-tint on --tint (primary action) [all palettes] D ", result.stdout)
        self.assertIn("WARN separation --c-food vs --pos", result.stdout)
        self.assertIn("no acceptance verdict", result.stdout)
        self.assertNotIn("FAIL ", result.stdout)

    def test_lead_checks_read_lead_overrides_and_page_checks_skip_ink(self):
        result = self.workspace(LOW).run()
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        # The nested .lead rule replaces the dark Ink value #222222 with #FFD600 on the lead sheet.
        self.assertNotIn("--c-food on its lead tile [all palettes] L/ink", result.stdout)
        self.assertRegex(result.stdout, r"--label on --bg +all +[\d.]+!? +[\d.]+!? +- ")

    def test_gate_fails_and_names_the_pair(self):
        result = self.workspace(LOW).run("--gate")
        self.assertEqual(result.returncode, 1, result.stdout + result.stderr)
        self.assertRegex(result.stdout, r"FAIL --label on --bg \[all palettes\] L [\d.]+:1 < 4\.5")

    def test_gate_passes_clean_tokens(self):
        result = self.workspace(page(CLEAN_CSS)).run("--gate")
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertNotIn("FAIL ", result.stdout)

    def test_increase_contrast_media_block_is_an_ic_column(self):
        css = CLEAN_CSS.replace(".app[data-pal=slate]{--tint:#254560", ".app[data-pal=slate]{--tint:#3D5E7A")
        result = self.workspace(page(css)).run("--gate")
        self.assertEqual(result.returncode, 1, result.stdout)
        self.assertRegex(result.stdout, r"FAIL --tint on --bg \[all palettes\] L\+IC [\d.]+:1 < 7")

    def test_increase_contrast_value_lower_than_normal_fails(self):
        css = CLEAN_CSS.replace(".app{--c-a:#73202E", ".app{--c-a:#A84A55")
        result = self.workspace(page(css)).run("--gate")
        self.assertEqual(result.returncode, 1, result.stdout)
        self.assertIn("lower than its normal value", result.stdout)
        self.assertIn("--c-a", result.stdout)

    def test_index_specimen_selectors_and_ic_class(self):
        css = CLEAN_CSS.replace(".app", ".spec,.stage").replace(".spec,.stage.dark", ".spec.dark,.stage.dark")
        css = css.replace(".spec,.stage[data-pal=slate]", ".spec[data-pal=slate],.stage[data-pal=slate]")
        css = css.replace(".spec,.stage.dark[data-pal=slate]", ".spec.dark[data-pal=slate],.stage.dark[data-pal=slate]")
        css += ".spec.ic[data-pal=slate],.stage.ic[data-pal=slate]{--tint:#777777}\n"
        result = self.workspace(page(css, USES.replace('class="app"', 'class="spec"'))).run("--gate")
        self.assertEqual(result.returncode, 1, result.stdout + result.stderr)
        self.assertRegex(result.stdout, r"FAIL --tint on --bg \[all palettes\] L\+IC [\d.]+:1 < 7")

    def test_floors_come_from_the_token_source(self):
        # 4.48:1 on --bg and 3.71:1 on --fill in light; Increase Contrast keeps black, so the normal text floor decides.
        css = CLEAN_CSS.replace("--label:#000000", "--label:#777777", 1).replace(
            "@media (prefers-contrast: more){\n", "@media (prefers-contrast: more){\n.app{--label:#000000}\n")
        self.assertEqual(self.workspace(page(css)).run("--gate").returncode, 1)
        loose = dict(FLOORS, text=[3.5, 7.0])
        self.assertEqual(self.workspace(page(css), loose).run("--gate").returncode, 0)

    def test_category_hue_gap_and_color_blindness(self):
        css = CLEAN_CSS.replace("--c-b:#07858A", "--c-b:#86323E")
        result = self.workspace(page(css)).run("--gate")
        self.assertEqual(result.returncode, 1, result.stdout)
        self.assertIn("FAIL hue gap --c-a vs --c-b", result.stdout)
        self.assertIn("FAIL color-blindness --c-a vs --c-b", result.stdout)

    def test_category_too_near_a_status_color(self):
        css = CLEAN_CSS.replace("--c-b:#07858A", "--c-b:#057836")
        result = self.workspace(page(css)).run("--gate")
        self.assertEqual(result.returncode, 1, result.stdout)
        self.assertIn("FAIL separation --c-b vs --pos", result.stdout)

    def test_achromatic_tint_has_no_separation_rule(self):
        css = CLEAN_CSS.replace("--c-b:#07858A", "--c-b:#5C5C5C").replace(".app[data-pal=slate]{--tint:#3D5E7A", ".app[data-pal=slate]{--tint:#5B5B5B")
        result = self.workspace(page(css)).run("--gate")
        self.assertNotIn("vs slate tint", result.stdout)
        self.assertNotIn("hue gap --c-a vs --c-b", result.stdout)

    def test_increase_contrast_text_on_fills_is_computed_and_gated(self):
        # R2S-09: every text token has IC values on --fill and --fill2. A darker IC fill drops tint text below 7:1.
        css = CLEAN_CSS.replace("@media (prefers-contrast: more){\n", "@media (prefers-contrast: more){\n.app{--fill:rgba(120,120,128,.50)}\n")
        result = self.workspace(page(css)).run("--gate")
        self.assertEqual(result.returncode, 1, result.stdout)
        self.assertRegex(result.stdout, r"FAIL --tint on --fill \(button, chip\) \[all palettes\] L\+IC [\d.]+:1 < 7")
        self.assertRegex(result.stdout, r"--tint on --fill \(button, chip\) +all +[\d.]+ +[\d.]+ +- +[\d.]+! ")

    def test_increase_contrast_secondary_text_on_fill2_is_computed(self):
        css = CLEAN_CSS.replace(".app{--bg:#FFFFFF", ".app{--label2:rgba(60,60,67,.60);--fill2:rgba(118,118,128,.12);--bg:#FFFFFF", 1)
        css = css.replace("@media (prefers-contrast: more){\n", "@media (prefers-contrast: more){\n.app{--label2:rgba(60,60,67,.60);--fill2:rgba(118,118,128,.30)}\n")
        result = self.workspace(page(css)).run("--gate")
        self.assertRegex(result.stdout, r"FAIL --label2 on --fill2 \[all palettes\] L\+IC [\d.]+:1 < 7")

    def test_increase_contrast_text_on_a_fill_over_the_lead_sheet_is_gated(self):
        # R2S-01: the lead sheet is #F2F2F7, darker than --bg, so the same IC fill and tint give less contrast there.
        css = CLEAN_CSS.replace(".app{--bg:#FFFFFF", ".app{--lead:#F2F2F7;--lead-fill:var(--fill);--bg:#FFFFFF", 1)
        css = css.replace("@media (prefers-contrast: more){\n", "@media (prefers-contrast: more){\n.app{--fill:rgba(120,120,128,.24)}\n")
        result = self.workspace(page(css)).run("--gate")
        self.assertEqual(result.returncode, 1, result.stdout)
        self.assertRegex(result.stdout, r"FAIL --tint on --fill over the lead sheet \[all palettes\] L\+IC [\d.]+:1 < 7")
        self.assertNotRegex(result.stdout, r"FAIL --tint on --fill \(button, chip\)")

    SEGMENT = (".app{--fill2:rgba(118,118,128,.12);--seg-thumb:#FFFFFF;--seg-on:#000000}\n"
               ".app.dark{--fill2:rgba(118,118,128,.22);--seg-thumb:rgba(255,255,255,.30);--seg-on:#FFFFFF}\n")

    def test_selected_segment_label_is_checked_on_its_thumb(self):
        # R2S-03: the dark thumb is white at .26 to .30, which gives white text 4.8:1, so IC dark needs its own pair.
        css = CLEAN_CSS + self.SEGMENT + "@media (prefers-contrast: more){.app.dark{--seg-thumb:rgba(255,255,255,.30);--seg-on:#FFFFFF}}\n"
        result = self.workspace(page(css)).run("--gate")
        self.assertEqual(result.returncode, 1, result.stdout)
        self.assertRegex(result.stdout, r"FAIL --seg-on on --seg-thumb \(selected segment\) \[all palettes\] D\+IC [\d.]+:1 < 7")
        fixed = CLEAN_CSS + self.SEGMENT + "@media (prefers-contrast: more){.app.dark{--seg-thumb:#FFFFFF;--seg-on:#000000}}\n"
        result = self.workspace(page(fixed)).run("--gate")
        self.assertEqual(result.returncode, 0, result.stdout)
        self.assertNotIn("FAIL --seg-on", result.stdout)

    def test_unused_tokens_stay_warnings_in_gate_mode(self):
        css = CLEAN_CSS.replace(".app{--bg:#FFFFFF", ".app{--unused:#123456;--bg:#FFFFFF")
        result = self.workspace(page(css)).run("--gate")
        self.assertEqual(result.returncode, 0, result.stdout)
        self.assertIn("WARN unused tokens: --unused", result.stdout)

    def test_missing_input_is_an_error(self):
        with tempfile.TemporaryDirectory() as directory:
            result = subprocess.run([sys.executable, str(COMMAND), str(pathlib.Path(directory) / "missing.html")],
                                    capture_output=True, text=True, check=False)
        self.assertEqual(result.returncode, 2)
        self.assertIn("not found", result.stderr)

    def test_missing_token_source_is_an_error(self):
        ws = self.workspace(page(CLEAN_CSS))
        ws.tokens.unlink()
        result = ws.run("--gate")
        self.assertEqual(result.returncode, 2)
        self.assertIn("color-tokens.json", result.stderr)

    def test_unsupported_token_input_is_an_error(self):
        for markup, message in [
            ("<!doctype html><html><body>No tokens</body></html>", "no <style> block"),
            ("<style>.other { color: #111111; }</style>", "no .app, .spec, or .stage custom properties"),
            ("<style>.app { --label: #111111; }</style>", "no [data-pal] palette"),
        ]:
            with self.subTest(message=message):
                result = self.workspace(markup).run()
                self.assertEqual(result.returncode, 2, result.stderr)
                self.assertIn(message, result.stderr)


if __name__ == "__main__":
    unittest.main()
