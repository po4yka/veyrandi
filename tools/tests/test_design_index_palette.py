"""Check the design hub palette board, token board, and neutral spacing scale; this does not render a browser."""
import json
import pathlib
import re
import subprocess
import sys
import unittest

from tools.visual_tell_gate import lint_paths

ROOT = pathlib.Path(__file__).resolve().parents[2]
INDEX = ROOT / "docs/design/index.html"
TOKENS = json.loads((ROOT / "docs/design/color-tokens.json").read_text())
PALETTE_IDS = list(TOKENS["palettes"])
CATEGORY_IDS = ["housing", "groceries", "eating", "transport", "travel", "subs", "health", "fees", "uncat"]
MODES = ["light", "dark", "icl", "icd"]


def run_node(script, *args):
    result = subprocess.run(
        ["node", "-e", "const assert = require('node:assert/strict'); "
         "const {loadMockup} = require('./tools/tests/mockup_runtime.cjs'); " + script, *args],
        cwd=ROOT, capture_output=True, text=True, check=False, timeout=60,
    )
    return result


def assert_node(case, script, *args):
    result = run_node(script, *args)
    case.assertEqual(result.returncode, 0, result.stderr)
    return result.stdout


def stylesheet():
    source = INDEX.read_text()
    return source[source.index("<style>"):source.index("</style>")]


class TokenSourceTests(unittest.TestCase):
    def test_generated_regions_match_the_token_source(self):
        result = subprocess.run([sys.executable, str(ROOT / "tools/color_tokens.py"), "--check", "--target", str(INDEX)],
                                capture_output=True, text=True, check=False)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertIn('/* color-tokens:begin css scope=".spec,.stage,.pv" ic-class */', INDEX.read_text())

    def test_palettes_and_mirrors_derive_from_the_token_data(self):
        out = assert_node(
            self,
            "const index = loadMockup(process.argv[1]);"
            "console.log(JSON.stringify({palettes: index.run('PALETTES'), cats: index.run('CAT_HEX'), pal: index.run('S.pal'),"
            " review: index.run('REVIEW.pal')}));",
            str(INDEX),
        )
        data = json.loads(out)
        self.assertEqual([p["id"] for p in data["palettes"]], PALETTE_IDS)
        self.assertEqual(data["pal"], TOKENS["defaultPalette"])
        self.assertEqual([r[0] for r in data["review"]], PALETTE_IDS)
        for p in data["palettes"]:
            with self.subTest(palette=p["id"]):
                source = TOKENS["palettes"][p["id"]]
                self.assertEqual(p["name"], source["name"])
                self.assertEqual((p["deep"], p["dark"], p["darkInk"]), (source["tint"]["light"], source["tint"]["dark"], source["onTint"]["dark"]))
                self.assertEqual(p["cover"], source["cover"])
        default = next(p for p in data["palettes"] if p["id"] == TOKENS["defaultPalette"])
        self.assertEqual((default["status"], default["date"]), ("Accepted default", "2026-10-13"))
        self.assertTrue(all(p["status"] == "Alternative" for p in data["palettes"] if p is not default))
        self.assertEqual(list(data["cats"]), list(TOKENS["categories"]))
        for ident, pair in data["cats"].items():
            self.assertEqual(pair, [TOKENS["categories"][ident]["light"], TOKENS["categories"][ident]["dark"]])

    def test_no_removed_tokens_or_gradients(self):
        source = INDEX.read_text()
        self.assertEqual([f for f in lint_paths([INDEX]) if f.tell == "T1"], [])
        for removed in ("--tint-text", "--tint-lead", "--cv-ink", "--deep:", "TOKEN_HEX", "data-pal=harbor"):
            self.assertNotIn(removed, source, removed)


class PaletteBoardTests(unittest.TestCase):
    def test_each_palette_shows_every_contrast_mode_and_the_tint_roles(self):
        script = """
            const index = loadMockup(process.argv[1]);
            const T = index.run('COLOR_TOKENS');
            index.run(`S.pal = '${T.defaultPalette}';`);
            const html = index.run('SPECIMENS.palettes()');
            assert.ok(!/undefined|NaN|\\[object/.test(html), 'no gap');
            index.document.innerHTML = '<div id="host"></div>';
            index.nodes.host.innerHTML = html;
            const rows = index.document.querySelectorAll('.prow');
            assert.equal(JSON.stringify(rows.map((r) => r.getAttribute('data-palette'))), JSON.stringify(Object.keys(T.palettes)));
            for (const row of rows) {
              const id = row.getAttribute('data-palette'), p = T.palettes[id];
              const panels = row.querySelectorAll('.pv');
              assert.equal(JSON.stringify(panels.map((v) => v.getAttribute('class'))), JSON.stringify(['pv', 'pv dark', 'pv ic', 'pv ic dark']), 'four contrast modes');
              panels.forEach((v, i) => {
                const mode = ['light', 'dark', 'icl', 'icd'][i];
                assert.equal(v.getAttribute('data-pal'), id);
                assert.ok(v.querySelector('.pvh code').textContent === p.tint[mode], `${id} ${mode} tint hex`);
                assert.ok(v.querySelector('.act').textContent.includes('Add'), 'prominent action');
                const link = v.querySelector('.lnk2');
                assert.ok(link && link.innerHTML.includes('<svg'), 'link with its chevron (non-color cue)');
                assert.ok(v.querySelector('.chk').innerHTML.includes('<svg'), 'selected row with its check');
                assert.equal(v.querySelector('.seg .on').textContent, 'Over time', 'selected segment of the cash flow control');
                const trend = v.querySelectorAll('svg.chart2')[0];
                assert.ok(trend.getAttribute('aria-label').includes('heavier stroke'), 'text equivalent for the trend line');
                const paths = trend.querySelectorAll('path');
                assert.equal(JSON.stringify(paths.map((x) => x.getAttribute('stroke'))), JSON.stringify(['var(--neutral)', 'var(--tint)']), 'earlier periods neutral, current period tint');
                assert.ok(Number(paths[1].getAttribute('stroke-width')) > Number(paths[0].getAttribute('stroke-width')), 'heavier current stroke');
                assert.equal(trend.querySelector('circle').getAttribute('fill'), 'var(--tint)', 'end dot');
                const cover = v.querySelector('.cvr');
                assert.ok(cover.textContent.includes('Lisbon trip'), 'cover text');
              });
            }
        """
        assert_node(self, script, str(INDEX))

    def test_the_selected_palette_is_marked_with_a_word(self):
        script = """
            const index = loadMockup(process.argv[1]);
            index.document.innerHTML = '<div class="stage" data-stage="palettes"><div class="spec" data-spec="palettes"></div><p class="stage-state"></p></div>';
            for (const pal of Object.keys(index.run('COLOR_TOKENS').palettes)) {
              index.run(`S.pal = '${pal}'; renderSpecimens();`);
              const current = index.document.querySelectorAll('.prow').filter((r) => r.getAttribute('aria-current') === 'true');
              assert.equal(JSON.stringify(current.map((r) => r.getAttribute('data-palette'))), JSON.stringify([pal]));
              assert.ok(current[0].querySelector('.phead').textContent.includes('Selected'), 'the word, not only the ring');
            }
            assert.ok(index.document.querySelector('.stage-state').textContent.includes('Live specimen'));
        """
        assert_node(self, script, str(INDEX))
        self.assertRegex(stylesheet(), r"\.prow\[aria-current=true\]\{outline:2px solid var\(--label\)")

    def test_board_surfaces_are_neutral(self):
        sheet = stylesheet()
        self.assertRegex(sheet, r"\.pv\{[^}]*background:var\(--bg\)")
        self.assertNotRegex(sheet, r"\.(prow|pv)\{[^}]*var\(--tint\)", "panels are neutral; only the roles carry the tint")
        self.assertRegex(sheet, r"\.pv \.cvr\{[^}]*background:var\(--cv-deep\);color:#FFF", "cover text is white on the deep cover color")


class TokenBoardTests(unittest.TestCase):
    def test_board_shows_text_status_and_categories_in_four_modes(self):
        script = """
            const index = loadMockup(process.argv[1]);
            const T = index.run('COLOR_TOKENS');
            index.run(`S.pal = 'sage';`);
            const html = index.run('SPECIMENS.tokens()');
            assert.ok(!/undefined|NaN|\\[object/.test(html), 'no gap');
            index.document.innerHTML = '<div id="host"></div>';
            index.nodes.host.innerHTML = html;
            const panels = index.document.querySelectorAll('.pvs')[0].querySelectorAll('.pv');
            assert.equal(panels.length, 4, 'light, dark, and both Increase Contrast modes');
            panels.forEach((v, i) => {
              const mode = ['light', 'dark', 'icl', 'icd'][i];
              assert.equal(v.getAttribute('data-pal'), 'sage');
              for (const word of ['Income', 'Ahead of even pace', 'Over by']) assert.ok(v.textContent.includes(word), `${word}: status keeps its word`);
              assert.equal(v.querySelectorAll('.st svg').length, 3, 'each status keeps its symbol');
              const rows = v.querySelectorAll('.crow');
              assert.equal(rows.length, 9, 'all nine categories');
              rows.forEach((r, j) => assert.equal(r.querySelector('code').textContent, T.categories[Object.keys(T.categories).find((k) => r.getAttribute('style').includes(`--c-${k})`))][mode]));
              assert.ok(rows.at(-1).textContent.includes('Uncategorized'));
            });
            assert.equal(index.document.querySelectorAll('.cvd .r').length, 8, 'normal vision and three deficiencies, light and dark');
            assert.equal(index.document.querySelectorAll('.nb2').length, 4, 'the accepted neighbors');
            assert.ok(html.includes('May carry the tint: yes') && html.includes('May carry the tint: no'));
            const ids = [...index.run('CATS').map((c) => c[0]), 'uncat'];
            assert.equal(JSON.stringify(ids), JSON.stringify(['housing', 'groceries', 'eating', 'transport', 'travel', 'subs', 'health', 'fees', 'uncat']));
        """
        assert_node(self, script, str(INDEX))

    def test_color_vision_simulation_matches_the_reference_matrix(self):
        # Machado 2009 deuteranopia of the stored Health light value, computed independently of the page.
        def lin(c): return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
        def enc(c): c = min(1, max(0, c)); return 12.92 * c if c <= 0.0031308 else 1.055 * c ** (1 / 2.4) - 0.055
        hexv = TOKENS["categories"]["health"]["light"]
        v = [lin(int(hexv[i:i + 2], 16) / 255) for i in (1, 3, 5)]
        m = [[0.367322, 0.860646, -0.227968], [0.280085, 0.672501, 0.047413], [-0.011820, 0.042940, 0.968881]]
        want = "#" + "".join(f"{round(enc(sum(a * b for a, b in zip(row, v))) * 255):02X}" for row in m)
        out = assert_node(self, f"const index = loadMockup(process.argv[1]); console.log(index.run(\"cvdHex('{hexv}', 'deuteranopia')\"));", str(INDEX))
        self.assertEqual(out.strip(), want)


class SpacingScaleTests(unittest.TestCase):
    def test_spacing_squares_are_neutral_with_an_ink_outline(self):
        sheet = stylesheet()
        rule = re.search(r"\.scale i\{([^}]*)\}", sheet).group(1)
        self.assertIn("background:var(--fill)", rule)
        self.assertIn("border:1px solid var(--ink)", rule)
        self.assertNotIn("--tint", rule, "a spacing legend is not a control, a trend period, or a cover")
        self.assertIn("box-sizing:border-box", rule, "the outline keeps the true size")
        script = """
            const index = loadMockup(process.argv[1]);
            const html = index.run('SPECIMENS.shape()');
            for (const n of [4, 8, 12, 16, 24, 32]) assert.ok(html.includes(`<i style="width:${n}px;height:${n}px"></i><span>${n}</span>`), String(n));
            assert.ok(!/class="scale"[^]*var\\(--tint\\)[^]*<div class="ctl"/.test(html), 'no tint in the scale');
        """
        assert_node(self, script, str(INDEX))

    def test_selected_segment_label_carries_the_tint(self):
        rule = re.search(r"\.seg span\.on\{([^}]*)\}", stylesheet()).group(1)
        self.assertIn("color:var(--tint)", rule)


class HubRecordsTests(unittest.TestCase):
    def test_decision_and_evidence_record_the_board(self):
        script = """
            const index = loadMockup(process.argv[1]);
            const d = index.run("DECISIONS.filter((x) => x.area === 'Design hub')");
            const board = d.find((x) => x.item.includes('IX-2'));
            assert.ok(board, 'a decision for finding IX-2');
            assert.equal(board.state, 'applied');
            assert.ok(board.item.includes('2026-10-08'));
            assert.ok(board.item.includes('IX-3'), 'the spacing fix is part of the record');
            assert.equal(board.source, 'index.html');
        """
        assert_node(self, script, str(INDEX))
        source = INDEX.read_text()
        self.assertIn("tools/tests/test_design_index_palette.py", source, "the evidence table names this test")


if __name__ == "__main__":
    unittest.main()
