"""Regressions for the R2S findings (visual system) of the 2026-10-15 mockup design audit, and R2F-24."""
import json
import pathlib
import re
import unittest

from test_mockup_design_audit_p1 import chrome_page
from test_root_mockup_p1 import browser
from test_root_mockup_signature import MOCKUP, chrome_cases

ROOT = pathlib.Path(__file__).resolve().parents[2]
MOCKUPS = ROOT / 'docs/design/mockups'
TOKENS = json.loads((ROOT / 'docs/design/color-tokens.json').read_text())


class SpaceButtonHitRegionTests(unittest.TestCase):
    """R2S-06 and R2F-24: the space button is 44 pt tall by itself, so no extra hit region may reach the search field."""

    def test_space_button_has_no_hit_region_beyond_its_box_and_the_search_field_starts_below_it(self):
        data = chrome_cases([('screen=transactions&frame=1', '', """
const b = document.querySelector('.spacebtn'), f = document.querySelector('.record-search');
const after = getComputedStyle(b, '::after');
const r = b.getBoundingClientRect(), s = f.getBoundingClientRect();
return {after: after.content, height: r.height, gap: s.top - r.bottom};""")])[0]
        self.assertEqual(data['after'], 'none')
        self.assertGreaterEqual(data['height'], 44)
        self.assertGreaterEqual(data['gap'], 0)


class SelectedSegmentTokenTests(unittest.TestCase):
    """R2S-03: the selected segment takes its thumb and label from the color system, so Increase Contrast dark gets black on white."""

    def test_pressed_segment_rules_use_the_tokens_and_no_literal_pair(self):
        lines = [line for line in MOCKUP.read_text().splitlines() if '.seg button[aria-pressed=true]' in line and len(line) < 600 and '{' in line]
        self.assertGreaterEqual(len(lines), 2)
        joined = ' '.join(lines)
        self.assertIn('background:var(--seg-thumb)', joined)
        self.assertIn('color:var(--seg-on)', joined)
        self.assertNotRegex(joined, r'background:(?:#FFF\b|rgba\(255,255,255)')

    def test_generated_tokens_carry_the_source_values_in_every_mode(self):
        css = MOCKUP.read_text()
        system = TOKENS['system']
        self.assertIn('--seg-on:' + system['segOn']['icd'], css)
        self.assertEqual(system['segOn']['icd'], '#000000')
        self.assertEqual(system['segThumb']['icd'], ['#FFFFFF', 1])


class AccessibilitySizeStateTests(unittest.TestCase):
    """R2S-11: the size key accepts ax3 and ax5; one .app.a11y class carries the Dynamic Type table of visual-system.md."""

    def test_size_key_selects_an_accessibility_size_and_the_address_keeps_it(self):
        data = browser("""
const out = {};
for (const size of ['ax3', 'ax5', 'xxL', 'L', 'bogus']) {
  page.location.hash = '#size=' + size; run('readHash(); render()');
  out[size] = {a11y: q('.app').classList.contains('a11y'), ax3: q('.app').classList.contains('ax3'), ax5: q('.app').classList.contains('ax5'),
    xl: q('.app').classList.contains('xl'), hash: page.location.hash};
}
console.log(JSON.stringify(out));""")
        self.assertEqual((data['ax3']['a11y'], data['ax3']['ax3'], data['ax3']['ax5'], data['ax3']['xl']), (True, True, False, True))
        self.assertEqual((data['ax5']['a11y'], data['ax5']['ax3'], data['ax5']['ax5'], data['ax5']['xl']), (True, False, True, True))
        self.assertEqual((data['xxL']['a11y'], data['xxL']['xl']), (False, True))
        self.assertEqual((data['L']['a11y'], data['L']['xl']), (False, False))
        self.assertEqual((data['bogus']['a11y'], data['bogus']['xl']), (False, False), 'an unknown size keeps the previous size')
        self.assertIn('size=ax3', data['ax3']['hash'])
        self.assertIn('size=ax5', data['ax5']['hash'])

    def test_review_panel_offers_both_accessibility_sizes(self):
        data = browser("""
const acts = qa('#panel [data-act^="size:"]').map((x) => x.dataset.act);
panel('size:ax5');
console.log(JSON.stringify({acts, ax5: q('.app').classList.contains('ax5'), pressed: qa('#panel [data-act^="size:"][aria-pressed="true"]').map((x) => x.dataset.act)}));""")
        self.assertEqual(data['acts'], ['size:L', 'size:xxL', 'size:ax3', 'size:ax5'])
        self.assertTrue(data['ax5'])
        self.assertEqual(data['pressed'], ['size:ax5'])

    def test_scale_tokens_follow_the_dynamic_type_table(self):
        data = chrome_cases([(f'screen=overview&size={size}&frame=1', '', """
const app = document.querySelector('.app'), cs = getComputedStyle(app);
const h1 = document.querySelector('.lead .trow h1'), body = document.querySelector('.row .t');
return {body: cs.getPropertyValue('--ax-body').trim(), title: cs.getPropertyValue('--ax-title').trim(),
  h1: h1 && parseFloat(getComputedStyle(h1).fontSize), rowTitle: body && parseFloat(getComputedStyle(body).fontSize)};""") for size in ('xxL', 'ax3', 'ax5')])
        xxl, ax3, ax5 = data
        self.assertEqual((ax3['body'], ax3['title']), ('40', '52'))
        self.assertEqual((ax5['body'], ax5['title']), ('53', '60'))
        self.assertEqual(xxl['body'], '')
        self.assertAlmostEqual(ax3['rowTitle'] / xxl['rowTitle'], 40 / 21, delta=0.02)
        self.assertAlmostEqual(ax5['rowTitle'] / xxl['rowTitle'], 53 / 21, delta=0.02)
        self.assertAlmostEqual(ax3['h1'] / xxl['h1'], 52 / 40, delta=0.02)
        self.assertAlmostEqual(ax5['h1'] / xxl['h1'], 60 / 40, delta=0.02)


class SelectedTabCueTests(unittest.TestCase):
    """R2S-10: the selected tab has a cue that does not depend on color, so Graphite (no hue) still marks it: the filled symbol, a heavier symbol where no filled variant exists, and a 600 label."""

    def test_selected_tab_draws_the_filled_symbol_and_the_others_the_outline(self):
        data = browser("""
const sym = run("Object.fromEntries(Object.entries(SCREENS).map(([id, s]) => [id, {outline: SF[s[1]][5], fill: SF[s[2]][5], hasFill: s[1] !== s[2]}]))");
const read = () => Object.fromEntries(qa('.tabbar .tab-item').map((a) => [a.dataset.go, {current: a.getAttribute('aria-current') === 'page', path: a.querySelector('svg path').getAttribute('d'), heavy: a.querySelector('svg').classList.contains('sf-heavy')}]));
const out = {sym, first: read()};
run("S.screen = 'planning'; render()"); out.planning = read();
run("S.screen = 'transactions'; render()"); out.transactions = read();
console.log(JSON.stringify(out));""")
        sym = data['sym']
        for state in ('first', 'planning', 'transactions'):
            for screen, item in data[state].items():
                with self.subTest(state=state, tab=screen):
                    self.assertEqual(item['path'], sym[screen]['fill'] if item['current'] else sym[screen]['outline'])
                    self.assertEqual(item['heavy'], item['current'] and not sym[screen]['hasFill'])
        self.assertTrue(data['planning']['planning']['heavy'], 'a selected symbol with no filled variant is drawn heavier')
        self.assertFalse(data['sym']['overview']['outline'] == data['sym']['overview']['fill'])

    def test_selected_tab_label_is_heavier_in_a_palette_without_a_hue(self):
        cases = [(f'screen=overview&pal=graphite&mode={mode}&frame=1', '', """
const [cur, other] = [document.querySelector('.tabbar .tab-item[aria-current="page"]'), document.querySelector('.tabbar .tab-item:not([aria-current])')];
const heavy = cur.querySelector('.sf-heavy');
return {cur: getComputedStyle(cur.querySelector('span')).fontWeight, other: getComputedStyle(other.querySelector('span')).fontWeight,
  curPath: cur.querySelector('svg path').getAttribute('d').length, otherPath: other.querySelector('svg path').getAttribute('d').length};""") for mode in ('light', 'dark')]
        for data in chrome_cases(cases):
            self.assertEqual((data['cur'], data['other']), ('600', '500'))


UNNAMED_MASKS = """
const phrase = document.documentElement.lang === 'ru' ? 'Суммы скрыты' : 'Amounts are hidden';
const out = [];
const walker = document.createTreeWalker(document.querySelector('.app'), NodeFilter.SHOW_TEXT);
for (let t = walker.nextNode(); t; t = walker.nextNode()) {
  if (!/••/.test(t.textContent)) continue;
  const el = t.parentElement;
  if (el.closest('[aria-hidden="true"]')) continue;
  const named = el.closest('[aria-label]');
  if (!named || !named.getAttribute('aria-label').includes(phrase) || /••/.test(named.getAttribute('aria-label'))) out.push(t.textContent.trim().slice(0, 40) + ' | ' + el.className);
}
return out;"""


class CalendarHiddenModeTests(unittest.TestCase):
    """R2S-04 and R2S-05: in hidden mode every masked amount is spoken as 'Amounts are hidden', and the largest day, a rank derived from amounts, is not named."""

    def test_day_cells_and_masked_amounts_say_that_amounts_are_hidden(self):
        for lang in ('en', 'ru'):
            for view in ('planned', 'recorded'):
                with self.subTest(lang=lang, view=view):
                    data = chrome_page('upcoming-calendar.html', f'view={view}&hidden=1&lang={lang}', """
const phrase = '%s';
const cells = [...document.querySelectorAll('button.c[data-day]')].map((c) => c.getAttribute('aria-label')).filter((l) => /\\d/.test(l));
const busy = cells.filter((l) => !/(nothing|ничего|past day|прошедш|операций нет)/i.test(l));
const rows = [...document.querySelectorAll('.row[aria-label]')].map((r) => r.getAttribute('aria-label'));
return {busy, leaks: busy.filter((l) => /•/.test(l)).concat(rows.filter((l) => /•/.test(l))), phrased: busy.every((l) => l.includes(phrase)), count: busy.length};""" % ('Amounts are hidden' if lang == 'en' else 'Суммы скрыты'))
                    self.assertGreater(data['count'], 3)
                    self.assertEqual(data['leaks'], [])
                    self.assertTrue(data['phrased'], data['busy'][:2])
                    unnamed = chrome_page('upcoming-calendar.html', f'view={view}&hidden=1&lang={lang}', 'document.documentElement.lang = "%s";' % lang + UNNAMED_MASKS)
                    self.assertEqual(unnamed, [], 'a masked amount needs the name "Amounts are hidden"')

    def test_recorded_hidden_drops_the_largest_day_and_keeps_the_day_count(self):
        for lang, largest, days in (('en', 'Largest day', 'Days with records'), ('ru', 'Самый крупный день', 'Дни с операциями')):
            with self.subTest(lang=lang):
                data = chrome_page('upcoming-calendar.html', f'view=recorded&hidden=1&lang={lang}', """
return {figs: [...document.querySelectorAll('.lead .figs .f')].map((f) => f.textContent.replace(/\\s+/g, ' ').trim()), lead: document.querySelector('.lead').textContent};""")
                self.assertNotIn(largest, data['lead'])
                self.assertEqual(len(data['figs']), 1)
                self.assertIn(days.split()[0], data['figs'][0])
        shown = chrome_page('upcoming-calendar.html', 'view=recorded&lang=en', "return document.querySelector('.lead .figs').textContent;")
        self.assertIn('Largest day', shown, 'shown amounts keep the fact')


WORDS = """
const words = (root) => {
  const broken = [];
  const walker = document.createTreeWalker(root, NodeFilter.SHOW_TEXT);
  for (let t = walker.nextNode(); t; t = walker.nextNode()) {
    for (const m of t.textContent.matchAll(/\\S+/g)) {
      const r = document.createRange(); r.setStart(t, m.index); r.setEnd(t, m.index + m[0].length);
      if (r.getClientRects().length > 1) broken.push(m[0]);
    }
  }
  return broken;
};"""


class AccessibilityLayoutTests(unittest.TestCase):
    """R2S-02, R2S-07, R2S-08: at xxL and at the accessibility sizes a word never breaks, and the hero stays on one line."""

    def test_add_sheet_tiles_are_rows_at_large_text_and_never_break_a_word(self):
        cases = [(f'screen=overview&size={size}&lang={lang}&profile={profile}&motion=reduced&frame=1', "document.querySelector('[data-action=\"add\"]').click();", WORDS + """
const grid = document.querySelector('.rec-tiles');
const tiles = [...document.querySelectorAll('.rec-tile')];
return {columns: getComputedStyle(grid).gridTemplateColumns.split(' ').length, wrap: getComputedStyle(tiles[0].querySelector('span')).overflowWrap,
  broken: words(grid), overflow: tiles.filter((t) => t.scrollWidth > t.clientWidth + 1).length, count: tiles.length};""")
                 for size in ('xxL', 'ax3', 'ax5') for lang, profile in (('en', 'large'), ('ru', 'compact'))]
        for (size, (lang, profile)), data in zip([(s, lp) for s in ('xxL', 'ax3', 'ax5') for lp in (('en', 'large'), ('ru', 'compact'))], chrome_cases(cases)):
            with self.subTest(size=size, lang=lang, profile=profile):
                self.assertGreaterEqual(data['count'], 3)
                self.assertEqual(data['columns'], 1)
                self.assertNotEqual(data['wrap'], 'anywhere')
                self.assertEqual(data['broken'], [])
                self.assertEqual(data['overflow'], 0)

    def test_add_sheet_tiles_keep_three_across_at_l_without_a_broken_word(self):
        cases = [(f'screen=overview&size=L&lang={lang}&profile={profile}&motion=reduced&frame=1', "document.querySelector('[data-action=\"add\"]').click();", WORDS + """
const grid = document.querySelector('.rec-tiles');
return {columns: getComputedStyle(grid).gridTemplateColumns.split(' ').length, broken: words(grid)};""") for lang, profile in (('en', 'large'), ('ru', 'compact'))]
        for data in chrome_cases(cases):
            self.assertGreaterEqual(data['columns'], 3)
            self.assertEqual(data['broken'], [])

    def test_hero_fits_one_line_at_accessibility_sizes(self):
        cases = [(f'screen={screen}&size=ax5&lang={lang}&profile={profile}&frame=1', '', """
const sc = document.getElementById('scroll'), hero = document.querySelector('.lead .hero:not(.hero-state)');
const box = sc.getBoundingClientRect();
const kids = [...hero.children].map((c) => c.getBoundingClientRect());
const digits = [...hero.children].filter((c) => !c.classList.contains('cur') && !c.classList.contains('sign') && !c.classList.contains('approx')).pop();
return {pageScroll: sc.scrollWidth - sc.clientWidth, right: Math.max(...kids.map((r) => r.right)) - box.right, left: Math.min(...kids.map((r) => r.left)) - box.left,
  zoom: parseFloat(getComputedStyle(hero).zoom), own: hero.classList.contains('hero-own'), digitsLines: digits.getClientRects().length, digitsH: digits.getBoundingClientRect().height,
  size: parseFloat(getComputedStyle(digits).fontSize) * parseFloat(getComputedStyle(hero).zoom)};""")
            for screen, lang, profile in (('overview', 'en', 'large'), ('overview', 'ru', 'compact'), ('capital', 'en', 'large'), ('capital', 'ru', 'large'), ('analytics', 'en', 'large'))]
        names = [('overview', 'en', 'large'), ('overview', 'ru', 'compact'), ('capital', 'en', 'large'), ('capital', 'ru', 'large'), ('analytics', 'en', 'large')]
        for name, data in zip(names, chrome_cases(cases)):
            with self.subTest(case=name):
                self.assertLessEqual(data['right'], 1)
                self.assertGreaterEqual(data['left'], -1)
                self.assertEqual(data['digitsLines'], 1)
                self.assertGreaterEqual(data['zoom'], 0.3)

    def test_large_titles_wrap_between_words_and_never_inside_a_word(self):
        cases = [(f'screen={screen}&size=ax5&lang={lang}&profile={profile}&frame=1', '', WORDS + """
const h1 = document.querySelector('.lead .trow h1'), cs = getComputedStyle(h1);
const single = !/\\s/.test(h1.textContent.trim());
const ellipsis = cs.textOverflow === 'ellipsis' && cs.whiteSpace === 'nowrap' && cs.overflow === 'hidden';
return {text: h1.textContent.trim(), wrap: cs.overflowWrap, brk: cs.wordBreak, broken: ellipsis ? [] : words(h1), fits: h1.scrollWidth <= h1.clientWidth + 1, ellipsis, single};""")
            for screen, lang, profile in (('transactions', 'en', 'compact'), ('planning', 'ru', 'large'), ('capital', 'ru', 'compact'), ('analytics', 'en', 'compact'))]
        for data in chrome_cases(cases):
            with self.subTest(title=data['text']):
                self.assertEqual(data['wrap'], 'normal')
                self.assertEqual(data['brk'], 'normal')
                self.assertEqual(data['broken'], [])
                self.assertTrue(data['fits'] or data['ellipsis'], 'a title that does not fit ends in an ellipsis on one line')


if __name__ == '__main__':
    unittest.main()
