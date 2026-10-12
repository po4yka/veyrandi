"""Check the design hub palette board, token board, and neutral spacing scale; this does not render a browser."""
import json
import pathlib
import re
import subprocess
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
INDEX = ROOT / "docs/design/index.html"
DESIGN_MD = ROOT / "DESIGN.md"
PALETTE_IDS = ["lagoon", "harbor", "verdant", "twilight", "copper"]
CATEGORY_IDS = ["housing", "groceries", "eating", "transport", "travel", "subs", "health", "fees", "uncat"]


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


def declarations(block):
    return dict(re.findall(r"(--[\w-]+):([^;}]+)", block))


def css_block(selector):
    match = re.search(re.escape(selector) + r"\{([^}]*)\}", stylesheet())
    assert match, selector
    return declarations(match.group(1))


def normal(value):
    """The hub lists a token as hex, with a percent when the CSS value is translucent."""
    value = value.strip()
    rgba = re.fullmatch(r"rgba\((\d+),(\d+),(\d+),([\d.]+)\)", value)
    if rgba:
        r, g, b = (int(x) for x in rgba.groups()[:3])
        return f"#{r:02X}{g:02X}{b:02X} {round(float(rgba.group(4)) * 100)}%"
    short = re.fullmatch(r"#([0-9A-Fa-f])([0-9A-Fa-f])([0-9A-Fa-f])", value)
    if short:
        return "#" + "".join(c * 2 for c in short.groups()).upper()
    return value.upper()


class PaletteBoardTests(unittest.TestCase):
    def data(self):
        out = assert_node(
            self,
            "const index = loadMockup(process.argv[1]);"
            "console.log(JSON.stringify({palettes: index.run('PALETTES'), tokens: index.run('TOKEN_HEX'), cats: index.run('CAT_HEX')}));",
            str(INDEX),
        )
        return json.loads(out)

    def test_palette_table_is_replaced_by_the_board(self):
        source = INDEX.read_text()
        self.assertNotIn('<table id="palettes">', source)
        self.assertNotIn('aria-label="Palettes">\n      <table', source)
        self.assertIn('data-stage="palettes"', source)
        self.assertIn('data-spec="palettes"', source)
        self.assertIn('id="palettes-h"', source)
        self.assertRegex(stylesheet(), r"\.stage\[data-stage=palettes\]\{position:static\}", "the board stage does not stick")
        self.assertNotRegex(stylesheet(), r"(linear|radial|conic)-gradient")

    def test_palette_values_match_design_md_and_the_stylesheet(self):
        palettes = {p["id"]: p for p in self.data()["palettes"]}
        self.assertEqual(list(palettes), PALETTE_IDS)
        rows = {}
        for line in DESIGN_MD.read_text().splitlines():
            cells = [c.strip().strip("`") for c in line.strip("|").split("|")]
            name = cells[0].split(",")[0].lower()
            if name in PALETTE_IDS and len(cells) >= 4 and cells[1].startswith("#"):
                rows[name] = cells
        self.assertEqual(set(rows), set(PALETTE_IDS))
        for ident in PALETTE_IDS:
            with self.subTest(palette=ident):
                self.assertEqual(palettes[ident]["deep"], rows[ident][1], "deep color of DESIGN.md")
                if ident != "harbor":
                    self.assertEqual(palettes[ident]["middle"], rows[ident][2])
                    self.assertEqual(palettes[ident]["pale"], rows[ident][3])
                    self.assertFalse(palettes[ident]["proposal"])
                light = css_block(f".spec[data-pal={ident}],.stage[data-pal={ident}]")
                self.assertEqual(light["--tint"], palettes[ident]["deep"])
                dark = css_block(f".spec.dark[data-pal={ident}],.stage.dark[data-pal={ident}]")
                self.assertEqual(dark["--tint"], palettes[ident]["dark"])
                self.assertEqual(normal(dark.get("--on-tint", light["--on-tint"])), palettes[ident]["darkInk"], "ink on the dark tint")
        harbor = palettes["harbor"]
        self.assertFalse(harbor["proposal"])
        self.assertEqual(harbor["status"], "Accepted default")
        self.assertEqual(harbor["date"], "2026-10-08")
        self.assertEqual((harbor["middle"], harbor["pale"]), (None, None), "DESIGN.md §9: Harbor adds no middle or pale colors")
        mockup = (ROOT / "docs/design/mockups/root-screens.html").read_text()
        self.assertIn(".app[data-pal=harbor]{--cv-mid:var(--deep);--cv-pale:#FFF;--cv-ink:#FFF}", mockup)

    def test_each_tile_shows_bands_with_hex_and_the_real_roles(self):
        script = """
            const index = loadMockup(process.argv[1]);
            const palettes = index.run('PALETTES');
            for (const mode of ['light', 'dark']) {
              index.run(`S.mode = '${mode}'; S.pal = 'harbor';`);
              const html = index.run('SPECIMENS.palettes()');
              assert.ok(!/undefined|NaN|\\[object/.test(html), 'no gap');
              index.document.innerHTML = '<div id="host"></div>';
              index.nodes.host.innerHTML = html;
              const tiles = index.document.querySelectorAll('.ptile');
              assert.equal(JSON.stringify(tiles.map((t) => t.getAttribute('data-palette'))), JSON.stringify(palettes.map((p) => p.id)));
              for (const tile of tiles) {
                const p = palettes.find((x) => x.id === tile.getAttribute('data-palette'));
                const bands = tile.querySelectorAll('.bandbar i').map((i) => i.getAttribute('style'));
                assert.equal(JSON.stringify(bands), JSON.stringify([p.deep, p.middle, p.pale].filter(Boolean).map((c) => `background:${c}`)), 'one solid band per defined color');
                const text = tile.querySelector('.bandtxt').textContent;
                for (const hex of [p.deep, p.middle, p.pale]) assert.ok(text.includes(hex || '—'), `${p.id} ${hex}`);
                assert.ok(tile.textContent.includes(p.dark), 'dark tint hex');
                const tint = mode === 'dark' ? p.dark : p.deep;
                assert.ok(tile.getAttribute('style').includes(`--tint:${tint}`), `${p.id} ${mode} tint`);
                assert.ok(tile.getAttribute('style').includes(`--on-tint:${mode === 'dark' ? p.darkInk : '#FFFFFF'}`));
                assert.equal(tile.querySelectorAll('.btn-prom').length, 1, 'Add capsule');
                assert.ok(tile.querySelector('.btn-prom').textContent.includes('Add'));
                assert.ok(tile.querySelector('.seg .on').textContent.includes('Over time'), 'selected segment');
                assert.equal(tile.querySelectorAll('.lnk').length, 1, 'link');
                const svg = tile.querySelector('svg.chart');
                assert.ok(svg.getAttribute('aria-label').includes('trend line'), 'text equivalent for the chart');
                const paths = svg.querySelectorAll('path').map((x) => x.getAttribute('stroke'));
                assert.equal(JSON.stringify(paths), JSON.stringify(['var(--label2)', 'var(--tint)']), 'earlier period neutral, current period tint');
                const dot = svg.querySelector('circle');
                assert.equal(dot.getAttribute('r'), '4.5', 'a 9 pt dot');
                assert.equal(dot.getAttribute('fill'), 'var(--tint)');
                const cover = tile.querySelector('.pcover');
                assert.ok(cover.getAttribute('style').includes(`background:${p.middle || p.deep}`), 'cover in the solid middle color, or the deep tint for Harbor');
                assert.ok(cover.getAttribute('style').includes(`color:${p.pale || '#FFFFFF'}`), 'artwork in the pale color, or white for Harbor');
                assert.ok(cover.innerHTML.includes('<svg'), 'Lucide luggage');
                assert.ok(tile.querySelectorAll('.prole .k').length === 5, 'every role has its name');
              }
              const harbor = tiles.find((t) => t.getAttribute('data-palette') === 'harbor');
              assert.equal(harbor.querySelectorAll('.bandtxt small').length, 0, 'Harbor has no middle or pale proposal (DESIGN.md §9)');
              assert.equal(harbor.querySelectorAll('.bandbar i').length, 1, 'Harbor shows its deep band only');
              assert.ok(harbor.querySelector('.ph').textContent.includes('Accepted default'));
              assert.ok(harbor.querySelector('.ph').textContent.includes('2026-10-08'));
              for (const tile of tiles.filter((t) => t !== harbor)) {
                assert.equal(tile.querySelectorAll('.bandtxt small').length, 0, 'no proposal mark on the DESIGN.md palettes');
                assert.ok(tile.querySelector('.ph').textContent.includes('Alternative'));
              }
            }
        """
        assert_node(self, script, str(INDEX))

    def test_the_selected_palette_highlights_its_tile(self):
        script = """
            const index = loadMockup(process.argv[1]);
            index.document.innerHTML = '<div class="stage" data-stage="palettes"><div class="spec" data-spec="palettes"></div><p class="stage-state"></p></div>';
            for (const pal of ['lagoon', 'harbor', 'verdant', 'twilight', 'copper']) {
              index.run(`S.pal = '${pal}'; renderSpecimens();`);
              const current = index.document.querySelectorAll('.ptile').filter((t) => t.getAttribute('aria-current') === 'true');
              assert.equal(JSON.stringify(current.map((t) => t.getAttribute('data-palette'))), JSON.stringify([pal]));
              assert.ok(current[0].textContent.includes('Selected'), 'the word, not only the ring');
              assert.equal(index.document.querySelectorAll('.ptile em').length, 1);
            }
            // The stage line under the board keeps naming the review state, not the board note.
            assert.ok(index.document.querySelector('.stage-state').textContent.includes('Live specimen'));
        """
        assert_node(self, script, str(INDEX))
        self.assertRegex(stylesheet(), r"\.ptile\[aria-current=true\]\{outline:2px solid var\(--label\)")

    def test_tile_surfaces_are_neutral_and_concentric(self):
        sheet = stylesheet()
        self.assertRegex(sheet, r"\.ptile\{[^}]*background:var\(--bg\)[^}]*border-radius:var\(--r1\)[^}]*padding:var\(--inset\)")
        self.assertRegex(sheet, r"\.bandbar\{[^}]*border-radius:var\(--r2\)[^}]*overflow:hidden")
        self.assertRegex(sheet, r"\.pcover\{[^}]*border-radius:var\(--r3\)")
        self.assertRegex(sheet, r"\.spec\[data-spec=palettes\]\{background:none")
        self.assertNotRegex(sheet, r"\.ptile\{[^}]*var\(--tint\)", "the tile is neutral; only the roles carry the tint")


class TokenBoardTests(unittest.TestCase):
    def test_token_values_mirror_the_stylesheet(self):
        out = assert_node(
            self,
            "const index = loadMockup(process.argv[1]);"
            "console.log(JSON.stringify({tokens: index.run('TOKEN_HEX'), cats: index.run('CAT_HEX')}));",
            str(INDEX),
        )
        data = json.loads(out)
        light = css_block(".spec,.stage")
        dark = css_block(".spec.dark,.stage.dark")
        for key, pair in data["tokens"].items():
            with self.subTest(token=key):
                self.assertEqual(pair[0], normal(light[f"--{key}"]))
                self.assertEqual(pair[1], normal(dark[f"--{key}"]))
        self.assertEqual(list(data["cats"]), CATEGORY_IDS)
        for ident, pair in data["cats"].items():
            with self.subTest(category=ident):
                self.assertEqual(pair[0], normal(light[f"--c-{ident}"]))
                self.assertEqual(pair[1], normal(dark[f"--c-{ident}"]))
        self.assertEqual(light["--mix"].strip(), "14%")
        self.assertEqual(dark["--mix"].strip(), "22%")

    def test_board_lists_every_token_with_its_tint_answer(self):
        script = """
            const index = loadMockup(process.argv[1]);
            for (const [mode, pal, hex, step] of [['light', 'verdant', '#356B53', '14'], ['dark', 'twilight', '#8779E9', '22']]) {
              index.run(`S.mode = '${mode}'; S.pal = '${pal}';`);
              const html = index.run('SPECIMENS.tokens()');
              assert.ok(!/undefined|NaN|\\[object/.test(html), 'no gap');
              index.document.innerHTML = '<div id="host"></div>';
              index.nodes.host.innerHTML = html;
              const toks = index.document.querySelectorAll('.tok').filter((t) => !t.classList.contains('cat'));
              assert.equal(toks.length, 12, 'the twelve semantic tokens');
              const yes = toks.filter((t) => t.textContent.includes('May carry tint: yes'));
              assert.equal(yes.length, 1, 'only the tint may carry the tint');
              assert.ok(yes[0].textContent.includes('Tint') && yes[0].textContent.includes(hex), 'the tint shows the palette hex of the mode');
              assert.equal(toks.filter((t) => t.textContent.includes('May carry tint: no')).length, 11);
              for (const t of toks) assert.match(t.querySelector('code').textContent, /^#[0-9A-F]{6}( \\d+%)?$/, 'hex of each token');
              assert.ok(html.includes('May carry the tint: yes') && html.includes('May carry the tint: no'));
              const cats = index.document.querySelectorAll('.tok.cat');
              assert.equal(cats.length, 9, 'all nine category colors');
              assert.ok(cats.at(-1).textContent.includes('Uncategorized'), 'Uncategorized is included');
              assert.ok(cats.at(-1).innerHTML.includes('<svg'), 'its glyph');
              for (const c of cats) {
                assert.equal(c.querySelectorAll('.g').length, 1, 'glyph on the tile step');
                assert.equal(c.querySelectorAll('i').length, 1, 'the bare color');
                assert.ok(c.textContent.includes(`Tile step ${step} %`), 'the step of the mode');
              }
            }
            const ids = [...index.run('CATS').map((c) => c[0]), 'uncat'];
            assert.equal(JSON.stringify(ids), JSON.stringify(['housing', 'groceries', 'eating', 'transport', 'travel', 'subs', 'health', 'fees', 'uncat']));
        """
        assert_node(self, script, str(INDEX))

    def test_token_swatches_are_64_pt_with_the_role_and_hex_sizes(self):
        sheet = stylesheet()
        self.assertRegex(sheet, r"\.spec \.tok i\{width:64px;height:64px;border-radius:var\(--r3\)")
        self.assertRegex(sheet, r"\.spec \.tok\{[^}]*font-size:1\.07em")
        self.assertRegex(sheet, r"\.spec \.tok code\{[^}]*font-size:\.79em")
        self.assertIn(".spec[data-spec=tokens]{padding:var(--inset)}", sheet)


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
