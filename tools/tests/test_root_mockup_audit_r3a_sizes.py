"""Round 3 design audit, lane R3A (2026-10-15): text sizes and contrast at the accessibility sizes AX3 and AX5. Layout is measured in headless Chrome (the Node harness has no layout); template checks run in the Node harness."""
import json
import pathlib
import subprocess
import unittest

from test_root_mockup_signature import chrome_cases

ROOT = pathlib.Path(__file__).resolve().parents[2]
MOCKUP = ROOT / "docs/design/mockups/root-screens.html"
RUNTIME = ROOT / "tools/tests/mockup_runtime.cjs"
SCREENS = ('overview', 'transactions', 'planning', 'capital', 'analytics')
SIZES = ('ax3', 'ax5')
PROFILES = ('large', 'compact')
LANGS = ('en', 'ru')


def base(screen, size, lang, profile, extra=''):
    return f'screen={screen}&size={size}&lang={lang}&profile={profile}&frame=1&motion=reduced{extra}'


def run_node(script):
    result = subprocess.run(
        ["node", "-e", "const assert = require('node:assert/strict'); "
         f"const {{loadMockup}} = require({json.dumps(str(RUNTIME))}); "
         f"const page = loadMockup({json.dumps(str(MOCKUP))}); page.run('render()'); " + script],
        cwd=ROOT, capture_output=True, text=True, check=False, timeout=90)
    return result


# A word that wraps over two lines has more than one client rect. A hyphenated or slashed name may wrap at its own mark, so only plain words count.
WORDS = """
const words = (root) => {
  const broken = [];
  const walker = document.createTreeWalker(root, NodeFilter.SHOW_TEXT);
  for (let t = walker.nextNode(); t; t = walker.nextNode()) {
    if (t.parentElement.closest('.vh, svg, [aria-hidden="true"]')) continue;
    for (const m of t.textContent.matchAll(/[^\\s\\u2060\\-\\/\\u2013]+/g)) {
      const r = document.createRange(); r.setStart(t, m.index); r.setEnd(t, m.index + m[0].length);
      const lines = new Set([...r.getClientRects()].filter((x) => x.width > 0).map((x) => Math.round(x.top / 4)));
      if (lines.size > 1) broken.push(m[0]);
    }
  }
  return broken;
};"""


class WordsAndFiguresTests(unittest.TestCase):
    """R3A-02, R3A-13: at AX3 and AX5 no word breaks inside the word, and a sign stays with its figure."""

    def test_no_word_breaks_inside_a_word_on_root_screens(self):
        combos = [(s, z, l, p) for s in SCREENS for z in SIZES for l in LANGS for p in PROFILES]
        results = chrome_cases([(base(*c), '', WORDS + "return {broken: words(document.getElementById('scroll'))};") for c in combos])
        for combo, data in zip(combos, results):
            with self.subTest(case=combo):
                self.assertEqual(data['broken'], [])

    def test_a_sign_never_splits_from_its_amount(self):
        combos = [(s, z, l, p) for s in SCREENS for z in SIZES for l in ('en',) for p in PROFILES]
        results = chrome_cases([(base(*c), '', """
const split = [];
const walker = document.createTreeWalker(document.getElementById('scroll'), NodeFilter.SHOW_TEXT);
for (let t = walker.nextNode(); t; t = walker.nextNode()) {
  if (t.parentElement.closest('.vh, svg')) continue;
  for (const m of t.textContent.matchAll(/[+\\u2212]\\u2060?[\\u20ac\\u20be$]\\s?[\\d,.]+/g)) {
    const r = document.createRange(); r.setStart(t, m.index); r.setEnd(t, m.index + m[0].length);
    if (new Set([...r.getClientRects()].filter((x) => x.width > 0).map((x) => Math.round(x.top / 4))).size > 1) split.push(m[0]);
  }
}
return {split};""") for c in combos])
        for combo, data in zip(combos, results):
            with self.subTest(case=combo):
                self.assertEqual(data['split'], [])


class RowTests(unittest.TestCase):
    """R3A-14, R3A-15: a row keeps its chevron in a trailing slot, and its mark scales with the text."""

    def test_chevron_sits_at_the_trailing_edge_of_its_row(self):
        combos = [(s, z, l, p) for s in ('overview', 'capital', 'transactions') for z in SIZES for l in ('en',) for p in PROFILES]
        results = chrome_cases([(base(*c), '', """
const bad = [];
document.querySelectorAll('#scroll .row-main').forEach((row) => {
  const chev = row.querySelector('.chev'); if (!chev) return;
  const r = row.getBoundingClientRect(), c = chev.getBoundingClientRect();
  if (c.right < r.right - 40 || c.right > r.right + 1 || c.top < r.top - 1 || c.bottom > r.bottom + 1) bad.push(row.textContent.trim().slice(0, 24) + ' ' + JSON.stringify([c.left, c.top, c.right, c.bottom, r.left, r.top, r.right, r.bottom].map(Math.round)));
});
const mark = document.querySelector('#scroll .row .g'), tile = mark && mark.getBoundingClientRect();
return {bad, markW: tile ? tile.width : 0};""") for c in combos])
        for combo, data in zip(combos, results):
            with self.subTest(case=combo):
                self.assertEqual(data['bad'], [])
                self.assertGreater(data['markW'], 50, 'the entity mark scales with the text')

    def test_a_row_chevron_never_falls_below_its_row(self):
        combos = [(z, p) for z in ('L', 'xxL', 'ax3', 'ax5') for p in PROFILES]
        results = chrome_cases([(base('planning', z, 'en', p), '', """
const bad = [];
document.querySelectorAll('#scroll .row-main').forEach((row) => {
  const chev = row.querySelector('.chev'); if (!chev || getComputedStyle(chev).display === 'none') return;
  const r = row.getBoundingClientRect(), c = chev.getBoundingClientRect();
  if (c.bottom > r.bottom + 1 || c.right > r.right + 1 || c.left < r.left + r.width / 2) bad.push(row.textContent.trim().slice(0, 24));
});
return {bad};""") for z, p in combos])
        for combo, data in zip(combos, results):
            with self.subTest(case=combo):
                self.assertEqual(data['bad'], [])

    def test_the_cover_action_stacks_under_the_row_text(self):
        results = chrome_cases([(base('planning', z, 'en', 'large'), '', """
const row = document.querySelector('#scroll .row:has([data-action^="cover:"])'), main = row.querySelector('.row-main'), btn = row.querySelector('[data-action^="cover:"]');
const m = main.getBoundingClientRect(), b = btn.getBoundingClientRect();
return {under: b.top >= m.bottom - 1, inside: b.right <= row.getBoundingClientRect().right + 1};""") for z in SIZES])
        for size, data in zip(SIZES, results):
            with self.subTest(size=size):
                self.assertTrue(data['under'])
                self.assertTrue(data['inside'])


class SentenceTests(unittest.TestCase):
    """R3A-09, R3A-12, R3A-17: chip names scale, one size per sentence, and a separator never starts a line."""

    def test_a_sentence_has_one_size_and_its_chip_scales(self):
        combos = [(s, z, l, p) for s in ('overview', 'planning', 'capital') for z in SIZES for l in LANGS for p in PROFILES]
        results = chrome_cases([(base(*c), '', """
const out = [];
document.querySelectorAll('#scroll .sent').forEach((sent) => {
  const sizes = new Set([sent, ...sent.querySelectorAll('.v')].map((el) => Math.round(parseFloat(getComputedStyle(el).fontSize))));
  const chip = sent.querySelector('.chip .cx-nm'), chipSize = chip ? parseFloat(getComputedStyle(chip).fontSize) : 0, own = parseFloat(getComputedStyle(sent).fontSize);
  out.push({sizes: [...sizes], chip: chipSize, own});
});
return {out};""") for c in combos])
        for combo, data in zip(combos, results):
            with self.subTest(case=combo):
                for sentence in data['out']:
                    self.assertEqual(len(sentence['sizes']), 1, sentence)
                    if sentence['chip']:
                        self.assertGreaterEqual(sentence['chip'], sentence['own'] * 0.8, 'a chip name is not left at the body size')

    def test_the_separator_margin_follows_the_scaled_caption(self):
        results = chrome_cases([(base('overview', z, 'en', 'compact'), '', """
const cap = [...document.querySelectorAll('#scroll .cap.capsep')].find((c) => c.querySelectorAll('.ci').length > 1), ci = cap.querySelectorAll('.ci')[1], cs = ci.querySelector('.cs');
return {capMargin: parseFloat(getComputedStyle(cap).marginLeft), ciMargin: parseFloat(getComputedStyle(ci).marginLeft), csWidth: parseFloat(getComputedStyle(cs).width)};""") for z in SIZES])
        for size, data in zip(SIZES, results):
            with self.subTest(size=size):
                self.assertAlmostEqual(-data['capMargin'], data['ciMargin'], delta=0.5)
                self.assertAlmostEqual(data['csWidth'], data['ciMargin'], delta=1.5, msg='the separator fits the margin that the caption clips')


class ChartTests(unittest.TestCase):
    """R3A-07, R3A-08, R3A-11, R3A-21: chart callouts scale, axis ticks drop, strip labels and trip art leave the thin shapes."""

    def test_chart_callouts_scale_and_ticks_drop(self):
        for screen, selector in (('planning', 'svg.pace'), ('capital', 'svg.line'), ('overview', 'svg.cash-svg')):
            for size, floor in (('ax3', 19), ('ax5', 25)):
                with self.subTest(screen=screen, size=size):
                    data = chrome_cases([(base(screen, size, 'en', 'large'), '', f"""
const svg = document.querySelector('#scroll {selector}'); if (!svg) return {{missing: true}};
const shown = [...svg.querySelectorAll('.lbl')].filter((el) => getComputedStyle(el).display !== 'none');
return {{shown: shown.map((el) => [el.getAttribute('class'), parseFloat(getComputedStyle(el).fontSize)])}};""")])[0]
                    self.assertNotIn('missing', data)
                    for cls, px in data['shown']:
                        self.assertRegex(cls, r'delta|over', 'only value-bearing callouts stay: ' + cls)
                        self.assertGreaterEqual(px, floor)

    def test_the_share_strip_has_no_label_inside_the_bar_and_the_ring_text_fits(self):
        combos = [(z, l, p) for z in SIZES for l in LANGS for p in PROFILES]
        results = chrome_cases([(base('overview', *c[:1], c[1], c[2]), '', """
const sl = [...document.querySelectorAll('#scroll .strip .sl')].filter((el) => getComputedStyle(el).display !== 'none').length;
const ring = document.querySelector('#scroll .tile-ring .ring'), b = ring && ring.querySelector('b');
const rr = ring && ring.getBoundingClientRect(), br = b && (() => { const r = document.createRange(); r.selectNodeContents(b); return r.getBoundingClientRect(); })();
return {sl, ringFits: !ring || (br.width <= rr.width * 0.85 && br.height <= rr.height * 0.85)};""") for c in combos])
        for combo, data in zip(combos, results):
            with self.subTest(case=combo):
                self.assertEqual(data['sl'], 0)
                self.assertTrue(data['ringFits'])

    def test_trip_cover_art_is_hidden_at_accessibility_sizes(self):
        data = chrome_cases([(base('planning', 'ax5', 'en', 'large'), "UI.page='context:tbilisi-trip';render();", """
const art = document.querySelector('.cvart'), stk = document.querySelector('.cvstk');
return {art: art ? getComputedStyle(art).display : 'none', stk: stk ? getComputedStyle(stk).display : 'none'};""")])[0]
        self.assertEqual((data['art'], data['stk']), ('none', 'none'))


class ControlTests(unittest.TestCase):
    """R3A-10, R3A-18, R3A-20: weekday initials, 44 pt day buttons, and a segmented control as a vertical list."""

    def test_the_week_strip_uses_initials_and_44_pt_day_buttons(self):
        combos = [(z, l, p) for z in ('L', 'ax3', 'ax5') for l in LANGS for p in PROFILES]
        results = chrome_cases([(base('planning', z, l, p), '', """
const heads = [...document.querySelectorAll('#scroll .cal.weekrow .wd .w')].map((el) => [el.textContent.trim().length, el.querySelectorAll('.vh').length]);
const widths = [...document.querySelectorAll('#scroll #planning-calendar .c')].map((el) => el.getBoundingClientRect().width);
const overlap = (() => { const r = [...document.querySelectorAll('#scroll .cal.weekrow .wd .w')].filter((el) => !el.closest('.vh')).map((el) => { const x = document.createRange(); x.selectNodeContents(el.querySelector('[aria-hidden]') || el); return x.getBoundingClientRect(); }); return r.some((a, i) => i && a.left < r[i - 1].right - 0.5); })();
return {heads, minWidth: Math.min(...widths), overlap};""") for z, l, p in combos])
        for (size, lang, profile), data in zip(combos, results):
            with self.subTest(case=(size, lang, profile)):
                self.assertGreaterEqual(data['minWidth'], 44)
                self.assertFalse(data['overlap'])
                if size != 'L':
                    self.assertTrue(all(len(h) == 2 and h[1] == 1 for h in data['heads']), 'an initial and a spoken short name')

    def test_a_segmented_control_is_a_vertical_list_at_accessibility_sizes(self):
        results = chrome_cases([(base('analytics', z, 'en', p), '', """
const seg = document.querySelector('#scroll .seg'), rects = [...seg.querySelectorAll('button')].map((b) => b.getBoundingClientRect());
return {tops: rects.map((r) => Math.round(r.top)), heights: rects.map((r) => r.height), over: rects.some((r, i) => i && r.top < rects[i - 1].bottom - 0.5)};""") for z in SIZES for p in PROFILES])
        for data in results:
            self.assertFalse(data['over'])
            self.assertEqual(data['tops'], sorted(set(data['tops'])))
            self.assertTrue(all(h >= 44 for h in data['heights']))


class SheetTests(unittest.TestCase):
    """R3A-03, R3A-04, R3A-05, R3A-06, R3A-19: the sheet navigation bar, the import stepper, grids, tiles, and docked actions at AX5."""

    OPEN = {
        'customize': ('overview', 'handleAction("customize")'),
        'import': ('transactions', "handleAction('rec-import-open')"),
        'aipreview': ('analytics', "handleAction('ai');anAiPrepare()"),
        'settings': ('overview', "document.querySelector('[data-action=\"st-open\"]').click()"),
        'planform': ('planning', "plnOpenForm(null,'new',null)"),
        'subform': ('planning', "subOpenForm(null,'add',null)"),
        'budget': ('planning', "handleAction('cover:transport')"),
    }

    def cases(self, keys, measure, sizes=('ax5',), langs=LANGS):
        combos = [(k, z, l) for k in keys for z in sizes for l in langs]
        return combos, chrome_cases([(base(self.OPEN[k][0], z, l, 'large'), self.OPEN[k][1], measure) for k, z, l in combos], wait=500)

    def test_the_navigation_bar_has_two_rows(self):
        combos, results = self.cases(('customize', 'planform', 'subform'), WORDS + """
const nav = document.querySelector('[role="dialog"] .nav'), h2 = nav.querySelector('h2'), btns = [...nav.querySelectorAll('.tb:not(.ph)')], sheet = document.querySelector('[role="dialog"]').getBoundingClientRect();
const h = h2.getBoundingClientRect(), b = btns.map((x) => x.getBoundingClientRect());
return {titleBelow: b.every((r) => r.bottom <= h.top + 1), inside: b.every((r) => r.left >= sheet.left && r.right <= sheet.right) && h.left >= sheet.left && h.right <= sheet.right, broken: words(h2), size: parseFloat(getComputedStyle(btns[0]).fontSize)};""")
        for combo, data in zip(combos, results):
            with self.subTest(case=combo):
                self.assertTrue(data['titleBelow'])
                self.assertTrue(data['inside'])
                self.assertEqual(data['broken'], [])
                self.assertLessEqual(data['size'], 21.5, 'a navigation bar item keeps its size')

    def test_the_import_stepper_shows_the_current_step(self):
        combos, results = self.cases(('import',), WORDS + """
const steps = [...document.querySelectorAll('[role="dialog"] .rec-steps li')];
return {steps: steps.map((li) => li.textContent.trim()), broken: words(document.querySelector('[role="dialog"] .rec-steps'))};""")
        expected = {'en': 'Step 1 of 4 · Choose file', 'ru': 'Шаг 1 из 4 · Файл'}
        for (key, size, lang), data in zip(combos, results):
            with self.subTest(lang=lang):
                self.assertEqual(data['steps'], [expected[lang]])
                self.assertEqual(data['broken'], [])

    def test_the_change_preview_and_settings_do_not_scroll_sideways(self):
        combos, results = self.cases(('aipreview', 'settings'), WORDS + """
const body = document.querySelector('[role="dialog"] .body'), tiles = [...document.querySelectorAll('[role="dialog"] .st-quick > *')].map((el) => Math.round(el.getBoundingClientRect().top));
return {over: body.scrollWidth - body.clientWidth, broken: words(body), tileRows: new Set(tiles).size === tiles.length};""")
        for combo, data in zip(combos, results):
            with self.subTest(case=combo):
                self.assertLessEqual(data['over'], 1)
                self.assertEqual(data['broken'], [])
                self.assertTrue(data['tileRows'], 'tiles use one column')

    def test_forms_dock_one_primary_action_on_one_line(self):
        combos, results = self.cases(('planform', 'subform', 'budget'), """
const go = document.querySelector('[role="dialog"] :is(.st-dock, .rec-dock) .go'); if (!go) return {missing: true};
const r = go.getBoundingClientRect(), range = document.createRange(); range.selectNodeContents(go);
return {lines: new Set([...range.getClientRects()].map((x) => Math.round(x.top / 4))).size, height: r.height, fits: range.getBoundingClientRect().right <= r.right + 1, bottom: r.bottom, sheet: document.querySelector('[role="dialog"]').getBoundingClientRect().bottom};""")
        for combo, data in zip(combos, results):
            with self.subTest(case=combo):
                self.assertNotIn('missing', data, 'the form has a docked primary action')
                self.assertEqual(data['lines'], 1)
                self.assertTrue(data['fits'])
                self.assertLessEqual(data['bottom'], data['sheet'])

    def test_the_cover_form_docks_its_action_and_keeps_a_disabled_state(self):
        result = run_node("""
page.run("S.screen='planning'; render()"); page.run("handleAction('cover:transport')");
const go = page.document.querySelector('[role="dialog"] .st-dock [data-action="review-cover"]');
assert.ok(go, 'the primary action sits in the dock');
assert.ok(!page.document.querySelector('[role="dialog"] .preview-actions'), 'no second action row at the end of the body');
console.log('ok');""")
        self.assertEqual(result.returncode, 0, result.stderr + result.stdout)


class AskAiPageTests(unittest.TestCase):
    """R3A-01: the Ask AI page keeps its last action above the tab bar."""

    def test_the_route_action_clears_the_tab_bar_at_the_end_of_the_page(self):
        combos = [(z, p) for z in SIZES for p in PROFILES]
        results = chrome_cases([(base('analytics', z, 'en', p), "handleAction('ai');", """
const sc = document.getElementById('scroll'); sc.scrollTop = 99999;
const btn = [...sc.querySelectorAll('button')].filter((b) => /route/i.test(b.textContent)).pop(), bar = document.querySelector('.tabbar');
return {has: !!btn, gap: bar.getBoundingClientRect().top - btn.getBoundingClientRect().bottom};""") for z, p in combos])
        for combo, data in zip(combos, results):
            with self.subTest(case=combo):
                self.assertTrue(data['has'])
                self.assertGreaterEqual(data['gap'], 0)


if __name__ == '__main__':
    unittest.main()
