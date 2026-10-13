"""Liquid Glass review states and fidelity effects in the HTML mockups (add-mockup-glass-review)."""
import json
import pathlib
import subprocess
import unittest

from test_mockup_device_chrome import render, rule, source

ROOT = pathlib.Path(__file__).resolve().parents[2]
GLASS_FILES = ('root-screens.html', 'upcoming-calendar.html', 'card-use-cases.html', 'difference-card.html')
STATES = ('regular', 'clear', 'tinted', 'reduced', 'contrast')


def alpha(color):
    return float(color.rstrip(')').split(',')[-1])

STATES_JS = """
const states = ['regular', 'clear', 'tinted', 'reduced', 'contrast', 'bogus'], out = {};
for (const dark of [false, true]) for (const st of states) {
  location.hash = '#frame=1&mode=' + (dark ? 'dark' : 'light') + '&glass=' + st;
  window.dispatchEvent(new HashChangeEvent('hashchange'));
  writeHash();
  const app = document.querySelector('.app'), cs = getComputedStyle(app), glass = document.querySelector('.app .glass, .app .menu');
  out[(dark ? 'dark:' : 'light:') + st] = {state: document.documentElement.dataset.glass, fill: cs.getPropertyValue('--glass-fill').trim(),
    blur: cs.getPropertyValue('--glass-blur').trim(), edge: cs.getPropertyValue('--glass-edge').trim(), rim: cs.getPropertyValue('--glass-rim').trim(),
    filter: glass ? getComputedStyle(glass).backdropFilter : null, hash: location.hash};
}
out.panel = [...document.querySelectorAll('[data-act^="glass:"], [data-action^="glass:"]')].map((b) => b.dataset.act || b.dataset.action);
return out;
"""


class GlassStateTests(unittest.TestCase):
    """The shared `glass` key selects the iOS 27 glass setting or one accessibility setting."""

    def test_every_glass_mockup_applies_each_state_to_its_glass_tokens(self):
        for name in GLASS_FILES:
            with self.subTest(name=name):
                got = render(name, 'frame=1', STATES_JS)
                for mode in ('light', 'dark'):
                    fills = {got[f'{mode}:{st}']['fill'] for st in ('regular', 'clear', 'tinted', 'reduced')}
                    self.assertEqual(len(fills), 4, (mode, fills))
                    for st in STATES:
                        self.assertEqual(got[f'{mode}:{st}']['state'], st)
                    self.assertEqual(got[f'{mode}:bogus']['state'], 'regular')
                    self.assertEqual(got[f'{mode}:bogus']['fill'], got[f'{mode}:regular']['fill'])
                    self.assertEqual(got[f'{mode}:reduced']['blur'], '0px')
                    self.assertIn('blur(0px)', got[f'{mode}:reduced']['filter'])
                # iOS 27 Increase Contrast (native probe): light keeps the fill and darkens the edge;
                # dark darkens the fill and dims the rim.
                self.assertEqual(got['light:contrast']['fill'], got['light:regular']['fill'])
                self.assertEqual(got['light:contrast']['edge'], got['light:regular']['edge'], 'the light tab bar does not change')
                self.assertLess(alpha(got['dark:contrast']['fill']), alpha(got['dark:regular']['fill']))
                self.assertLess(alpha(got['dark:contrast']['rim']), alpha(got['dark:regular']['rim']))
                self.assertEqual((got['light:reduced']['fill'], got['dark:reduced']['fill']), ('#FFFFFF', '#1C1C1E'))
                self.assertIn('glass=tinted', got['light:tinted']['hash'])
                self.assertNotIn('glass=', got['light:regular']['hash'])
                self.assertEqual(got['panel'], [f'glass:{st}' for st in STATES])

    def test_light_increase_contrast_darkens_only_the_menu_edge(self):
        for name in GLASS_FILES:
            with self.subTest(name=name):
                self.assertIn('--glass-edge:rgba(0,0,0,.26)', rule(source(name), 'html[data-glass=contrast] .app:not(.dark) .menu'))

    def test_ink_lead_toolbar_follows_every_state(self):
        js = """const out = {};
for (const st of ['regular', 'clear', 'tinted', 'reduced']) { location.hash = '#frame=1&lead=ink&glass=' + st; window.dispatchEvent(new HashChangeEvent('hashchange'));
  out[st] = getComputedStyle(document.querySelector('.app .toolbar .glass')).getPropertyValue('--glass-fill').trim(); }
return out;"""
        for name in ('root-screens.html', 'upcoming-calendar.html'):
            with self.subTest(name=name):
                got = render(name, 'frame=1&lead=ink', js)
                self.assertEqual(len(set(got.values())), 4, got)

    def test_glass_blur_reads_the_state_token(self):
        for name, selector in (('root-screens.html', '.glass'), ('upcoming-calendar.html', '.glass'),
                               ('root-screens.html', '.menu'), ('card-use-cases.html', '.menu'), ('difference-card.html', '.menu')):
            with self.subTest(name=name, selector=selector):
                self.assertIn('var(--glass-blur)', rule(source(name), selector))


class PressFeedbackTests(unittest.TestCase):
    """A pressed glass control scales to 0.96 and brightens; with Reduce Motion it only brightens."""

    def test_glass_controls_scale_and_brighten_when_pressed(self):
        for name in ('root-screens.html', 'upcoming-calendar.html'):
            with self.subTest(name=name):
                text = source(name)
                press = rule(text, '.app .glass:not(.tabbar):active')
                self.assertIn('transform:scale(.96)', press)
                self.assertIn('filter:brightness(1.06)', press)
                self.assertIn('transform var(--mo-dur-short) var(--mo-ease)', rule(text, '.app .glass:not(.tabbar)'))
                self.assertIn('@media (prefers-reduced-motion:reduce){.app .glass:not(.tabbar):active{transform:none}}', text)
        self.assertIn('transform:none', rule(source('root-screens.html'), '.app[data-motion=reduced] .glass:not(.tabbar):active'))


LENS_JS = """
const app = document.querySelector('.device .app'), bar = app.querySelector('.tabbar');
const read = () => { const f = (bar.style.backdropFilter.match(/url\\("?#([^")]+)/) || [])[1], el = f && document.getElementById(f);
  const img = el && el.querySelector('feImage');
  return {filter: bar.style.backdropFilter, map: img ? [+img.getAttribute('width'), +img.getAttribute('height'), img.getAttribute('href').slice(0, 22)] : null,
    displace: el ? !!el.querySelector('feDisplacementMap') : false, size: [bar.offsetWidth, bar.offsetHeight],
    toolbar: [...app.querySelectorAll('.toolbar .glass')].every((g) => /url\\(/.test(g.style.backdropFilter))}; };
const on = read();
Object.defineProperty(Navigator.prototype, 'userAgentData', { get: () => undefined, configurable: true });
render();
const fallback = { filter: document.querySelector('.device .app .tabbar').style.backdropFilter,
  computed: getComputedStyle(document.querySelector('.device .app .tabbar')).backdropFilter };
return {on, fallback};
"""
LIGHT_JS = """
const device = document.querySelector('.device'), d = device.getBoundingClientRect();
const light = () => { const cs = getComputedStyle(document.querySelector('.device .app .toolbar .glass')); return [cs.getPropertyValue('--glass-lx').trim(), cs.getPropertyValue('--glass-ly').trim()]; };
const before = light();
device.dispatchEvent(new PointerEvent('pointermove', { bubbles: true, clientX: d.left + 10, clientY: d.top + d.height / 2 }));
glassLightFrame();
return {before, after: light(), appLight: getComputedStyle(document.querySelector('.device .app')).getPropertyValue('--glass-lx').trim(), shadow: getComputedStyle(document.querySelector('.device .app .toolbar .glass')).boxShadow};
"""
MORPH_JS = """
document.querySelector('[data-action="more"]').click();
const menu = document.querySelector('.menu'), open = menu.getAnimations().map((a) => a.effect.getKeyframes()[0]);
const fades = [...menu.children].filter((c) => c.getAnimations().some((a) => a.effect.getKeyframes()[0].opacity === '0')).length;
document.querySelector('[data-action="menu-close"]').click();
const ghost = document.querySelector('.mo-out .menu') || document.querySelector('.mo-out'), close = ghost ? ghost.getAnimations({subtree: true}).map((a) => a.effect.getKeyframes().at(-1)) : [];
return {fades, children: menu.children.length, open: open.map((k) => ({clip: k.clipPath || null, transform: k.transform || null})), close: close.map((k) => ({clip: k.clipPath || null}))};
"""


class GlassEffectsTests(unittest.TestCase):
    """Root key glassfx=on: lensing (Chromium only), a pointer highlight, and a menu that morphs from its button."""

    def test_lensing_refracts_the_tab_bar_and_toolbar_and_falls_back_to_blur(self):
        got = render('root-screens.html', 'frame=1&glassfx=on', LENS_JS)
        on = got['on']
        self.assertIn('url(', on['filter'])
        self.assertIn('blur(', on['filter'])
        self.assertTrue(on['displace'])
        self.assertEqual(on['map'][:2], on['size'])
        self.assertEqual(on['map'][2], 'data:image/png;base64,')
        self.assertTrue(on['toolbar'])
        self.assertEqual(got['fallback']['filter'], '')
        self.assertIn('blur(', got['fallback']['computed'])

    def test_effects_are_off_by_default(self):
        got = render('root-screens.html', 'frame=1', LENS_JS)
        self.assertEqual(got['on']['filter'], '')

    def test_rim_highlight_follows_the_pointer_unless_motion_is_reduced(self):
        full = render('root-screens.html', 'frame=1&glassfx=on', LIGHT_JS)
        self.assertEqual(full['before'], ['0', '1'])
        self.assertNotEqual(full['after'], full['before'])
        self.assertIn('inset', full['shadow'])
        self.assertEqual(full['appLight'], '0', 'the light is written on the glass elements, not on the whole app')
        reduced = render('root-screens.html', 'frame=1&glassfx=on&motion=reduced', LIGHT_JS)
        self.assertEqual(reduced['after'], ['0', '1'])

    def test_button_menu_morphs_from_its_button(self):
        got = render('root-screens.html', 'frame=1&glassfx=on', MORPH_JS)
        self.assertTrue(any(k['clip'] and 'round' in k['clip'] for k in got['open']), got)
        self.assertTrue(any(k['clip'] for k in got['close']), got)
        self.assertEqual(got['fades'], got['children'], 'the menu content fades in after the shape opens')
        plain = render('root-screens.html', 'frame=1', MORPH_JS)
        self.assertTrue(any(k['transform'] and 'scale(0.92)' in k['transform'] for k in plain['open']), plain)

    def test_root_panel_and_index_offer_the_effects(self):
        got = render('root-screens.html', 'frame=1&glassfx=on', "return {panel: [...document.querySelectorAll('[data-act^=\"glassfx:\"]')].map((b) => b.dataset.act), hash: (writeHash(), location.hash)};")
        self.assertEqual(got['panel'], ['glassfx:off', 'glassfx:on'])
        self.assertIn('glassfx=on', got['hash'])
        index = (ROOT / 'docs/design/index.html').read_text()
        self.assertIn("['glassfx', 'Glass effects', [['off', 'Off'], ['on', 'On']]]", index)


class IndexGlassKeyTests(unittest.TestCase):
    """The index owns the shared `glass` key and passes it to every mockup that draws glass."""

    def test_index_registers_the_glass_key_for_the_glass_mockups(self):
        script = """
const {loadMockup} = require('./tools/tests/mockup_runtime.cjs');
const index = loadMockup(process.argv[1]);
const out = { glass: JSON.parse(index.run("JSON.stringify(REVIEW.glass.map((o) => o[0]))")), label: index.run('REVIEW_LABELS.glass'), def: index.run('S.glass'), hashes: {} };
index.run("S.glass = 'tinted';");
for (const id of ['root', 'calendar', 'difference', 'cards', 'widgets']) out.hashes[id] = index.run(`mockupHash('${id}')`);
console.log(JSON.stringify(out));
"""
        out = subprocess.run(['node', '-e', script, str(ROOT / 'docs/design/index.html')], cwd=ROOT, capture_output=True, text=True, check=True)
        data = json.loads(out.stdout)
        self.assertEqual(data['glass'], list(STATES))
        self.assertEqual((data['label'], data['def']), ('Glass', 'regular'))
        for artifact, address in data['hashes'].items():
            self.assertEqual('glass=tinted' in address, artifact != 'widgets', (artifact, address))

    def test_readme_documents_the_glass_key(self):
        readme = (ROOT / 'docs/design/README.md').read_text()
        self.assertIn('| `glass` | `regular`, `clear`, `tinted`, `reduced`, `contrast` | root screens, calendar, card catalogs |', readme)


if __name__ == '__main__':
    unittest.main()
