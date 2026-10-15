"""Regressions for the iPhone 18 Pro Max device chrome audit of 2026-10-13 (iOS 27)."""
import html
import json
import pathlib
import re
import tempfile
import unittest

from chrome_process import run_chrome

from test_root_mockup_signature import CHROME

ROOT = pathlib.Path(__file__).resolve().parents[2]
MOCKUPS = ROOT / 'docs/design/mockups'
FRAMES = ('root-screens.html', 'upcoming-calendar.html', 'widgets.html')


def source(name):
    return (MOCKUPS / name).read_text()


def rule(text, selector):
    """Return the declarations of the first rule whose selector is exactly `selector` (at a line start or after `}`)."""
    found = re.search(r'(?:^|\})' + re.escape(selector) + r'\{([^}]*)\}', text, re.MULTILINE)
    assert found, selector
    return found.group(1)


def glass_shadow_selectors(text):
    """Keep the original selector scan without restarting across brace-free HTML tails."""
    users = []
    for block in text.split('}'):
        use = block.rfind('var(--glass-shadow)')
        if use < 0:
            continue
        start = 0
        while (opening := block.find('{', start, use)) >= 0:
            if opening > start:
                users.append(block[start:opening])
                break
            start = opening + 1
    return users


def render(name, fragment, measure):
    """Run the artifact in headless Chrome with a temporary profile and return what `measure` returns."""
    probe = ("<script>addEventListener('load',()=>setTimeout(()=>{let o;try{o=JSON.stringify((function(){" + measure
             + "})())}catch(e){o=JSON.stringify('ERR '+e)}const pre=document.createElement('pre');pre.id='__out';"
             "pre.textContent=o;document.body.appendChild(pre)},400));</script></body>")
    with tempfile.TemporaryDirectory() as folder:
        page = pathlib.Path(folder) / name
        page.write_text(source(name).replace('</body>', probe, 1))
        result = run_chrome([str(CHROME), '--headless=new', '--disable-gpu',
                             '--window-size=1600,1100', '--virtual-time-budget=4000', '--dump-dom',
                             f'{page.as_uri()}#{fragment}'], profile=pathlib.Path(folder) / 'profile', timeout=120)
    found = re.search(r'<pre id="__out">(.*?)</pre>', result.stdout, re.S)
    assert found, result.stderr[-400:]
    return json.loads(html.unescape(found.group(1)))


def px(declarations, prop):
    found = re.search(r'(?:^|;)' + re.escape(prop) + r':([\d.]+)px', declarations)
    assert found, (prop, declarations)
    return float(found.group(1))


class IslandTests(unittest.TestCase):
    def frame_island(self):
        sizes = {(px(rule(source(n), '.island'), 'width'), px(rule(source(n), '.island'), 'height')) for n in FRAMES}
        self.assertEqual(len(sizes), 1, sizes)
        return sizes.pop()

    def test_live_activity_sensor_gap_matches_the_frame_island(self):
        width, height = self.frame_island()
        for name, selector in (('widgets.html', '.sy-isl-s'), ('card-use-cases.html', '.ucy-isl-s')):
            with self.subTest(name=name):
                gap = rule(source(name), selector)
                self.assertEqual((px(gap, 'width'), px(gap, 'height')), (width, height))

    def test_notes_name_the_island_size_as_an_estimate(self):
        for name in ('widgets.html', 'card-use-cases.html'):
            with self.subTest(name=name):
                text = source(name)
                self.assertEqual(text.count('126 pt'), 0, 'old 126 pt island text')
                self.assertGreater(text.count('94.67 pt sensor gap (estimate)'), 0, 'estimate note')
        reference = (ROOT / '.agents/skills/ios-html-mockup/references/visual-system.md').read_text()
        self.assertRegex(reference, r'\| Dynamic Island \| 94\.67 x 36\.67 at \(172\.67, 14\), radius 18\.33 \(estimate\)')


class HardwareControlTests(unittest.TestCase):
    BUTTONS = (('l', 186, 41.7), ('l', 258.6, 67.6), ('l', 344.3, 67.6), ('r', 281.8, 106.9), ('r cc', 623.4, 103.2))

    def test_every_iphone_frame_draws_the_five_hardware_controls(self):
        for name in FRAMES:
            with self.subTest(name=name):
                text = source(name)
                drawn = re.findall(r'<span class="btn (l|r|r cc)" style="top:([\d.]+)px;height:([\d.]+)px"', text)
                self.assertEqual(sorted((s, float(t), float(h)) for s, t, h in drawn), sorted(self.BUTTONS))
                self.assertIn('right:', rule(text, '.device .btn.cc'))
        self.assertIn('Camera Control', (ROOT / '.agents/skills/ios-html-mockup/references/visual-system.md').read_text())


GLYPHS_JS = """
const screen = document.querySelector('.device .screen'), o = screen.getBoundingClientRect();
const box = (el) => { const b = el.getBoundingClientRect(); return [b.left - o.left, b.top - o.top, b.width, b.height]; };
const out = {};
for (const k of ['sig', 'wifi', 'bat']) { const el = screen.querySelector('svg.' + k); out[k] = el ? box(el) : null; }
const time = screen.querySelector('.status .time');
if (time) {
  const mark = document.createElement('span'); mark.style.cssText = 'display:inline-block;width:0;height:0;vertical-align:baseline';
  time.appendChild(mark); const t = box(time);
  out.time = {center: t[0] + t[2] / 2, baseline: mark.getBoundingClientRect().bottom - o.top, size: getComputedStyle(time).fontSize};
}
return out;
"""


class StatusBarTests(unittest.TestCase):
    """iOS 27.0 Simulator, iPhone 18 Pro Max, light Settings: measured glyph boxes in points."""
    GLYPHS = {'sig': (302, 25.33, 22.33, 15), 'wifi': (332.33, 25, 20.67, 15.33), 'bat': (361.67, 24.67, 32.33, 15)}

    def check_glyphs(self, got):
        for key, expected in self.GLYPHS.items():
            self.assertIsNotNone(got[key], key)
            for value, want in zip(got[key], expected):
                self.assertAlmostEqual(value, want, delta=0.6, msg=(key, got[key]))

    def test_app_status_bar_matches_ios_27(self):
        for name in ('root-screens.html', 'upcoming-calendar.html'):
            with self.subTest(name=name):
                got = render(name, 'frame=1', GLYPHS_JS)
                self.check_glyphs(got)
                self.assertEqual(got['time']['size'], '19px')
                self.assertAlmostEqual(got['time']['center'], 90.5, delta=0.75)
                self.assertAlmostEqual(got['time']['baseline'], 39.33, delta=0.75)

    def test_lock_screen_status_bar_matches_ios_27(self):
        self.check_glyphs(render('widgets.html', 'frame=1', GLYPHS_JS))


EDGE_JS = """
const app = document.querySelector('.device .app'), edge = app.querySelector(':scope > .edge');
const read = (dark) => { app.classList.toggle('dark', dark); app.classList.add('scrolled');
  const e = getComputedStyle(edge), b = getComputedStyle(edge, '::before'), a = getComputedStyle(edge, '::after');
  return {height: e.height, shadow: e.boxShadow, maskBefore: b.maskImage || b.webkitMaskImage, maskAfter: a.maskImage || a.webkitMaskImage}; };
return {light: read(false), dark: read(true)};
"""


class ScrollEdgeTests(unittest.TestCase):
    """iOS 27.0 native probe: an opaque band to the toolbar bottom (y = 116), a 0.33 pt hairline at 10 percent, no fade."""

    def test_scroll_edge_is_a_hard_band_with_a_hairline(self):
        for name in ('root-screens.html', 'upcoming-calendar.html'):
            with self.subTest(name=name):
                got = render(name, 'frame=1', EDGE_JS)
                for mode, ink in (('light', 'rgba(0, 0, 0, 0.1)'), ('dark', 'rgba(255, 255, 255, 0.1)')):
                    edge = got[mode]
                    self.assertEqual(edge['height'], '116px', mode)
                    self.assertEqual((edge['maskBefore'], edge['maskAfter']), ('none', 'none'), mode)
                    self.assertEqual(edge['shadow'], f'{ink} 0px 0.33px 0px 0px', mode)

    def test_ipad_edge_ends_at_its_toolbar_row(self):
        # IP-03 (2026-10-14): the toolbar row ends at y = 116 (buttons to 111), at xxL at y = 119; the earlier 86 ended under the buttons, so rows showed through behind them
        self.assertEqual(px(rule(source('root-screens.html'), '.app.ipd .edge'), 'height'), 116)


GLASS_FILES = ('root-screens.html', 'upcoming-calendar.html', 'widgets.html', 'card-use-cases.html', 'difference-card.html')
TAB_JS = """
const app = document.querySelector('.device .app'), tab = app.querySelector('.tabbar .tab-item[aria-current=page]');
const read = (dark) => { app.classList.toggle('dark', dark); return getComputedStyle(tab, '::before').backgroundColor; };
return {light: read(false), dark: read(true)};
"""


class GlassTests(unittest.TestCase):
    """iOS 27.0 native probe: a defined light rim, a faint shadow, and a dark selected-tab lens darker than the bar."""

    def test_light_glass_has_a_defined_rim_and_a_small_shadow(self):
        for name in GLASS_FILES:
            with self.subTest(name=name):
                light = rule(source(name), '.app')
                self.assertIn('--glass-edge:rgba(0,0,0,.10)', light)  # the outer ring; the sides add --glass-side (tab bar audit)
                self.assertIn('--glass-shadow:rgba(0,0,0,.05)', light)
        for name in ('root-screens.html', 'upcoming-calendar.html'):
            with self.subTest(name=name):
                self.assertIn('0 4px 14px var(--glass-shadow)', rule(source(name), '.glass'))

    def test_dark_selected_tab_lens_is_darker_than_the_bar(self):
        got = render('root-screens.html', 'frame=1', TAB_JS)
        self.assertEqual(got['light'], 'rgba(0, 0, 0, 0.08)')
        self.assertEqual(got['dark'], 'rgba(0, 0, 0, 0.68)')


MENU_JS = """
document.querySelector('[data-action="more"]').click(); const o = document.querySelector('[data-action="more"]').getBoundingClientRect();
const menu = document.querySelector('.menu'); menu.getAnimations({subtree: true}).forEach((a) => a.finish());
const m = menu.getBoundingClientRect(), cs = getComputedStyle(menu);
const rows = [...menu.querySelectorAll('[role^="menuitem"]')].map((b) => { const r = b.getBoundingClientRect(), g = b.querySelector('svg');
  const label = [...b.childNodes].find((n) => n.nodeType === 3 || n.classList?.contains('ml')); const range = document.createRange(); range.selectNodeContents(label);
  return {height: r.height, separator: getComputedStyle(b).boxShadow, glyphLeft: g.getBoundingClientRect().left - m.left, labelLeft: range.getBoundingClientRect().left - m.left}; });
return {topDelta: m.top - o.top, radius: cs.borderTopLeftRadius, paddingTop: cs.paddingTop, paddingBottom: cs.paddingBottom, rows};
"""


class MenuAndSheetTests(unittest.TestCase):
    """iOS 27.0 native probe: the menu covers its button with leading symbols and no separators, and its rows are 42 pt (owner decision 10 of 2026-10-15, audit OT-21: the row menu is the native Menu, iOS sets the row height, and the mockup draws the measured 42 pt; this replaces the 44 pt row of the brief of 2026-10-14);
    the medium sheet is inset 8 pt with 38/54 pt corners over a 20 percent backdrop."""

    def test_more_menu_matches_the_native_menu(self):
        got = render('root-screens.html', 'frame=1', MENU_JS)
        self.assertAlmostEqual(got['topDelta'], 0, delta=1)
        self.assertEqual((got['radius'], got['paddingTop'], got['paddingBottom']), ('31px', '10px', '10px'))
        for row in got['rows']:
            self.assertAlmostEqual(row['height'], 42, delta=0.5)  # OT-21 (2026-10-15): the iOS 27.0 probe measured 42 pt rows; the render audit small-target report on them is accepted as native
            self.assertEqual(row['separator'], 'none')
            self.assertAlmostEqual(row['glyphLeft'], 28, delta=4)
            self.assertAlmostEqual(row['labelLeft'], 66, delta=1.5)

    def test_menu_group_separator_keeps_its_own_token(self):
        self.assertIn('var(--menu-sep)', rule(source('root-screens.html'), '.menu .msep'))

    def test_medium_sheet_matches_the_native_sheet(self):
        text = source('root-screens.html')
        backdrop = rule(text, '.preview-backdrop')
        self.assertIn('background:rgba(0,0,0,.20)', backdrop)
        self.assertIn('padding:0 8px 8px', backdrop)
        sheet = re.search(r'\.preview-sheet\{background:var\(--sheet\)[^}]*\}', text).group(0)
        self.assertIn('border-radius:38px 38px 54px 54px', sheet)

    def test_catalog_menus_match_the_native_menu(self):
        for name in ('card-use-cases.html', 'difference-card.html'):
            with self.subTest(name=name):
                text = source(name)
                self.assertIn('border-radius:31px', rule(text, '.menu'))
                row = rule(text, '.menu div')
                self.assertIn('min-height:42px', row)
                self.assertNotIn('border-bottom', row)
                self.assertIn('flex-direction:row-reverse', row)


ROW_MENU_JS = """
const action = document.querySelector('[data-action^="rec-row:"]').dataset.action; document.querySelector(`[data-action="${action}"]`).click();
const menu = document.querySelector('.menu'); menu.getAnimations({subtree: true}).forEach((a) => a.finish());
const o = document.querySelector(`[data-action="${action}"]`).getBoundingClientRect(), m = menu.getBoundingClientRect(), s = document.querySelector('.device .screen').getBoundingClientRect();
return {overlap: Math.min(o.bottom, m.bottom) - Math.max(o.top, m.top), menuTop: m.top - s.top};
"""
CATALOG_MENU_JS = """
return [...document.querySelectorAll('.menu')].flatMap((menu) => { const m = menu.getBoundingClientRect();
  return [...menu.querySelectorAll('[role="menuitem"]')].map((row) => { const text = [...row.childNodes].find((n) => n.nodeType === 3);
    const range = document.createRange(); range.selectNodeContents(text); return range.getBoundingClientRect().left - m.left; }); });
"""
SPLIT_JS = """
const screen = document.querySelector('.device .screen'), app = screen.querySelector('.app');
return {time: getComputedStyle(screen.querySelector('.status .time')).fontSize, sig: [screen.querySelector('svg.sig').getBoundingClientRect().width, screen.querySelector('svg.sig').getBoundingClientRect().height],
  edge: getComputedStyle(app.querySelector(':scope > .edge')).height,
  toolbarBottom: app.querySelector(':scope > .toolbar').getBoundingClientRect().bottom - screen.getBoundingClientRect().top};
"""


class ReviewFollowUpTests(unittest.TestCase):
    """Findings of the independent review of the device chrome commits (2026-10-13)."""

    def test_row_context_menu_does_not_cover_its_row(self):
        got = render('root-screens.html', 'frame=1&screen=transactions', ROW_MENU_JS)
        self.assertLessEqual(got['overlap'], 0, got)
        self.assertGreaterEqual(got['menuTop'], 62, got)

    def test_places_edge_ends_at_the_toolbar_bottom(self):
        self.assertNotIn('height:118px', rule(source('root-screens.html'), '.app.page-places .edge'))

    def test_catalog_menu_labels_share_one_column(self):
        for name in ('difference-card.html', 'card-use-cases.html'):
            with self.subTest(name=name):
                lefts = render(name, 'frame=1', CATALOG_MENU_JS)
                self.assertTrue(lefts)
                for left in lefts:
                    self.assertAlmostEqual(left, 66, delta=1.5, msg=lefts)

    def test_ipad_split_view_keeps_the_earlier_status_bar_and_its_edge_ends_at_its_toolbar(self):
        got = render('root-screens.html', 'frame=1&profile=ipadsplit', SPLIT_JS)
        self.assertEqual(got['time'], '17px')
        self.assertEqual([round(v) for v in got['sig']], [19, 12])
        self.assertEqual(float(got['edge'][:-2]), got['toolbarBottom'], 'the edge ends at the drawn toolbar')

    def test_only_glass_uses_the_glass_shadow(self):
        for name in ('root-screens.html', 'upcoming-calendar.html'):
            with self.subTest(name=name):
                users = glass_shadow_selectors(source(name))
                self.assertTrue(users)
                for group in users:
                    for selector in group.split('*/')[-1].split(','):
                        self.assertRegex(selector.strip().split()[-1], r'^\.glass(\.|:|\[|$)', selector.strip())


if __name__ == '__main__':
    unittest.main()
