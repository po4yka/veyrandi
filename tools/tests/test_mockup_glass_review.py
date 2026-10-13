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
