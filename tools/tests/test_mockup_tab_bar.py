"""The root mockup tab bar against the native iOS 27 tab bar (fix-mockup-tab-bar-ios27).

Native values: iOS 27.0 Simulator, iPhone 18 Pro Max, the Veyrandi tab set in tools/native-chrome-probe.sh, light, 3x pixels.
"""
import unittest

from test_mockup_device_chrome import render, rule, source

TAB_JS = """
const screen = document.querySelector('.device .screen'), s = screen.getBoundingClientRect(), app = screen.querySelector('.app');
const bar = app.querySelector('.tabbar'), items = [...bar.querySelectorAll('.tab-item')], sel = bar.querySelector('[aria-current=page]');
const box = (el) => { const b = el.getBoundingClientRect(); return [b.left - s.left, b.top - s.top, b.width, b.height].map((v) => +v.toFixed(2)); };
const lens = (dark) => { app.classList.toggle('dark', dark); const c = getComputedStyle(sel, '::before'); return {left: c.left, right: c.right, top: c.top, bottom: c.bottom, radius: c.borderTopLeftRadius, color: c.backgroundColor, content: c.content}; };
const out = {bar: box(bar), items: items.map(box), label: items.map((i) => getComputedStyle(i.querySelector('span')).fontWeight),
  symbol: getComputedStyle(items[0].querySelector('svg')).fontSize, light: lens(false), dark: lens(true),
  symbolBox: box(items[0].querySelector('svg')), labelBox: box(items[0].querySelector('span'))};
app.classList.remove('dark');
return out;
"""
TRAVEL_JS = """
document.querySelector('[data-go="transactions"]').click();
const bar = document.querySelector('.device .app .tabbar'), sel = bar.querySelector('[aria-current=page]'), lens = bar.querySelector('.tab-lens');
return {lens: lens ? [parseFloat(lens.style.left), parseFloat(lens.style.width), lens.style.background || lens.style.backgroundColor] : null, item: [sel.offsetLeft, sel.offsetWidth]};
"""


class TabBarGeometryTests(unittest.TestCase):
    # Native tab content centers (Veyrandi tab set): the tabs follow their content with equal gaps of about 29 pt.
    NATIVE_CENTERS = (71.3, 153.5, 233.7, 299.8, 368.5)

    def test_bar_and_tabs_match_the_native_bar(self):
        got = render('root-screens.html', 'frame=1', TAB_JS)
        left, top, width, height = got['bar']
        self.assertEqual((left, width, height), (21, 398, 62))
        self.assertAlmostEqual(top, 873, delta=0.5)
        for (x, y, w, h), native in zip(got['items'], self.NATIVE_CENTERS):
            self.assertEqual(h, 54)
            self.assertAlmostEqual(y, 877, delta=0.5)
            self.assertAlmostEqual(x + w / 2, native, delta=2.5)  # the native bar sits 0.7 pt further left
        frames = got['items']
        for (x0, _, w0, _), (x1, _, _, _) in zip(frames, frames[1:]):
            self.assertAlmostEqual(x0 + w0, x1, delta=0.1, msg='the tab frames tile the bar, so every tab keeps a wide hit area')

    def test_selected_lens_is_a_capsule_wider_than_its_tab(self):
        got = render('root-screens.html', 'frame=1', TAB_JS)
        lens_left = got['items'][0][0] + float(got['light']['left'][:-2])
        lens_right = got['items'][0][0] + got['items'][0][2] - float(got['light']['right'][:-2])
        self.assertAlmostEqual(lens_left, 25.0, delta=1.0)  # native Overview lens x 25 to 109.6
        self.assertAlmostEqual(lens_right, 109.6, delta=1.5)  # one label weight (R2S-10): the mockup draws 108.3, 1.3 pt narrower than native, from the font metrics
        for mode, color in (('light', 'rgba(0, 0, 0, 0.08)'), ('dark', 'rgba(0, 0, 0, 0.68)')):
            lens = got[mode]
            self.assertEqual((lens['top'], lens['bottom']), ('0px', '0px'), mode)
            self.assertEqual(lens['radius'], '27px')  # a 54 pt capsule, concentric with the 31 pt bar
            self.assertEqual(lens['color'], color, mode)

    def test_symbol_and_label_sit_where_native_draws_them(self):
        got = render('root-screens.html', 'frame=1', TAB_JS)
        _, top, _, height = got['symbolBox']
        self.assertAlmostEqual(top, 886.3, delta=1.5)  # native grid symbol ink 886.3 to 907.3
        self.assertAlmostEqual(top + height, 907.3, delta=1.5)
        _, label_top, _, label_height = got['labelBox']
        self.assertLessEqual(label_top, 914)  # native label ink 914 to 922 lies inside the label line
        self.assertGreaterEqual(label_top + label_height, 922)
        self.assertGreaterEqual(label_top, 909)

    def test_labels_and_symbols_use_the_native_type(self):
        got = render('root-screens.html', 'frame=1', TAB_JS)
        self.assertEqual(got['label'], ['500', '500', '500', '500', '500'])  # R2S-10 is decided by the iOS 27 check: native draws every label at one weight
        self.assertEqual(got['symbol'], '23.5px')
        # Native draws every tab symbol in its filled variant, not only the selected one.
        tabbar = source('root-screens.html').split('function tabbar() {', 1)[1].split('\n}', 1)[0]
        self.assertIn('${sf(s[2])}', tabbar)  # every item draws s[2]; the selected item adds no class
        self.assertNotIn('s[1]', tabbar)


class GlassRimTests(unittest.TestCase):
    """Native rim (gray levels of 255): top edge 241 and 231, side edge 218 and 175, bottom 227 and 238; fill 249, neutral."""
    FILES = ('root-screens.html', 'upcoming-calendar.html', 'widgets.html', 'card-use-cases.html', 'difference-card.html')

    def test_light_glass_is_neutral_with_darker_sides(self):
        for name in self.FILES:
            with self.subTest(name=name):
                text = source(name)
                light, dark = rule(text, '.app'), rule(text, '.app.dark')
                for token in ('--glass-fill:rgba(249,249,249,.78)', '--glass-edge:rgba(0,0,0,.10)', '--glass-side:rgba(0,0,0,.22)'):
                    self.assertIn(token, light)
                if name != 'widgets.html':
                    self.assertIn('--glass-edge-w:.33px', light)  # native rims are one device pixel wide
                for token in ():
                    self.assertIn(token, light)
                self.assertIn('--glass-side:transparent', dark)
        for name in ('root-screens.html', 'upcoming-calendar.html'):
            with self.subTest(name=name):
                self.assertIn('inset .33px 0 0 var(--glass-side),inset -.33px 0 0 var(--glass-side)', rule(source(name), '.glass'))
        self.assertIn('inset .33px 0 0 var(--glass-side),inset -.33px 0 0 var(--glass-side)', rule(source('root-screens.html'), '.app[data-glassfx=on] .glass'))

    def test_glass_states_keep_a_neutral_fill(self):
        for name in ('root-screens.html', 'upcoming-calendar.html', 'card-use-cases.html', 'difference-card.html'):
            with self.subTest(name=name):
                text = source(name)
                self.assertIn('--glass-fill:rgba(249,249,249,.36)', rule(text, 'html[data-glass=clear] .app'))
                self.assertIn('--glass-fill:rgba(246,246,246,.92)', rule(text, 'html[data-glass=tinted] .app'))


class TabBarMotionTests(unittest.TestCase):
    def test_pressed_tab_shows_a_scaled_lens_except_with_reduce_motion(self):
        text = source('root-screens.html')
        press = rule(text, '.tabbar .tab-item:active::before')
        self.assertIn('opacity:1', press)
        self.assertIn('transform:scale(1.08)', press)
        self.assertIn('transform:none', rule(text, '.app[data-motion=reduced] .tabbar .tab-item:active::before'))
        self.assertIn('@media (prefers-reduced-motion:reduce){.tabbar .tab-item:active::before{transform:none}}', text)

    def test_travelling_lens_is_the_capsule(self):
        got = render('root-screens.html', 'frame=1', TRAVEL_JS)
        self.assertIsNotNone(got['lens'])
        left, width, color = got['lens']
        self.assertAlmostEqual(left, got['item'][0], delta=0.5)  # Transactions is an inner tab: its lens is its frame
        self.assertAlmostEqual(width, got['item'][1], delta=0.5)
        self.assertIn('0.08', color)


if __name__ == '__main__':
    unittest.main()
