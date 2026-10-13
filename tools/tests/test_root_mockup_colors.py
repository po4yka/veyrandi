"""Color system of the root mockup (rebuild-color-system task 8): the palettes come from the token source, an unknown palette selects the default, and the Ink lead uses the dark tint. Expected values come from docs/design/color-tokens.json."""
import json
import pathlib
import subprocess
import unittest

from test_root_mockup_signature import MOCKUP, RUNTIME, chrome_cases

ROOT = pathlib.Path(__file__).resolve().parents[2]
TOKENS = json.loads((ROOT / 'docs/design/color-tokens.json').read_text())
PALETTE_IDS = list(TOKENS['palettes'])


def runtime(script):
    """Run the mockup script up to the startup in the Node harness, then the test script."""
    source = f"const {{loadMockup}} = require({json.dumps(str(RUNTIME))}); const page = loadMockup({json.dumps(str(MOCKUP))}); {script}"
    result = subprocess.run(['node', '-e', source], capture_output=True, text=True, timeout=30)
    if result.returncode:
        raise AssertionError(result.stderr + result.stdout)
    return json.loads(result.stdout.strip().splitlines()[-1])


class PaletteStateTests(unittest.TestCase):
    def test_palette_list_and_default_come_from_the_token_source(self):
        data = runtime("console.log(JSON.stringify({pals: page.run('PALS'), pal: page.run('S.pal')}));")
        self.assertEqual([p[0] for p in data['pals']], PALETTE_IDS)
        self.assertEqual([p[1] for p in data['pals']], [TOKENS['palettes'][p]['name'] for p in PALETTE_IDS])
        self.assertEqual([p[2] for p in data['pals']], [TOKENS['palettes'][p]['tint']['light'] for p in PALETTE_IDS], 'the swatch is the light tint')
        self.assertEqual(data['pal'], TOKENS['defaultPalette'])

    def test_an_unknown_or_removed_palette_selects_the_default_and_rewrites_the_address(self):
        data = runtime("""
const out = {};
for (const pal of ['harbor', 'lagoon', 'copper', 'nope', 'graphite']) {
  page.run("S.pal = 'stone'");
  page.location.hash = '#screen=overview&pal=' + pal;
  page.run('readHash(); render()');
  out[pal] = {state: page.run('S.pal'), address: new URLSearchParams(page.location.hash.slice(1)).get('pal'), app: page.document.querySelector('#stage .app')?.getAttribute('data-pal')};
}
console.log(JSON.stringify(out));
""")
        default = TOKENS['defaultPalette']
        for removed in ('harbor', 'lagoon', 'copper', 'nope'):
            self.assertEqual(data[removed], {'state': default, 'address': default, 'app': default}, removed)
        self.assertEqual(data['graphite'], {'state': 'graphite', 'address': 'graphite', 'app': 'graphite'})

    def test_review_panel_offers_the_token_palettes(self):
        data = runtime("""
page.run('render()');
console.log(JSON.stringify([...page.document.querySelectorAll('#panel [data-act^="pal:"]')].map((b) => [b.dataset.act.slice(4), b.textContent])));
""")
        self.assertEqual([p[0] for p in data], PALETTE_IDS)
        self.assertEqual([p[1] for p in data], [TOKENS['palettes'][p]['name'] for p in PALETTE_IDS])


class SettingsPaletteTests(unittest.TestCase):
    def test_appearance_lists_slate_sage_stone_graphite_with_the_default_marked(self):
        data = runtime("""
page.run('render()');
const click = (a) => page.document.querySelector(`[data-action="${a}"]`).click();
click('st-open'); click('st-page:appearance');
const group = [...page.document.querySelectorAll('[role="dialog"] [role="radiogroup"]')].find((g) => g.querySelector('[data-action^="st-pal:"]'));
const rows = [...group.querySelectorAll('[role="radio"]')].map((r) => [r.dataset.action.split(':')[1], r.textContent, r.getAttribute('aria-checked')]);
page.document.querySelector('[data-action="st-pal:graphite"]')?.click();
console.log(JSON.stringify({rows, after: page.run('S.pal'), address: new URLSearchParams(page.location.hash.slice(1)).get('pal')}));
""")
        self.assertEqual([r[0] for r in data['rows']], PALETTE_IDS)
        self.assertEqual(PALETTE_IDS, ['slate', 'sage', 'stone', 'graphite'])
        for (pid, text, checked) in data['rows']:
            self.assertIn(TOKENS['palettes'][pid]['name'], text)
            self.assertEqual('Default' in text, pid == TOKENS['defaultPalette'], text)
            self.assertEqual(checked, 'true' if pid == TOKENS['defaultPalette'] else 'false', pid)
        self.assertEqual((data['after'], data['address']), ('graphite', 'graphite'))


class InkLeadTintTests(unittest.TestCase):
    MEASURE = """const app = document.querySelector('#stage .app'), lead = app.querySelector('.lead');
const v = (el, name) => getComputedStyle(el).getPropertyValue(name).trim().toUpperCase();
return {ink: app.classList.contains('ink'), page: v(app, '--tint'), lead: v(lead, '--tint'), onTint: v(lead, '--on-tint'), pos: v(lead, '--pos'), housing: v(lead, '--c-housing'), onIdentity: v(lead, '--on-identity')};"""

    def test_the_ink_lead_uses_the_dark_values_of_each_palette(self):
        cases = [(f'screen=overview&mode=light&lead=ink&pal={p}', '', self.MEASURE) for p in PALETTE_IDS]
        for pid, data in zip(PALETTE_IDS, chrome_cases(cases)):
            with self.subTest(palette=pid):
                pal = TOKENS['palettes'][pid]
                self.assertEqual(data, {'ink': True, 'page': pal['tint']['light'], 'lead': pal['tint']['dark'], 'onTint': pal['onTint']['dark'],
                                        'pos': TOKENS['status']['pos']['dark'], 'housing': TOKENS['categories']['housing']['dark'],
                                        'onIdentity': TOKENS['onIdentity']['dark']})


class NonColorCueTests(unittest.TestCase):
    """D9: a muted tint is a weak cue, so the current period keeps a heavier stroke and an end dot, and an inline link keeps an underline or a chevron."""

    def test_trend_line_current_period_has_a_heavier_stroke_and_an_end_dot(self):
        measure = """const line = document.querySelector('.tline');
if (!line) return null;
const w = (sel) => parseFloat(getComputedStyle(line.querySelector(sel)).strokeWidth);
const end = line.querySelector('.dot:not(.start)'), tint = getComputedStyle(document.querySelector('#stage .app')).getPropertyValue('--tint').trim();
const probe = document.createElement('i'); probe.style.color = tint; document.body.appendChild(probe);
return {early: w('.early'), now: w('.now'), nowStroke: getComputedStyle(line.querySelector('.now')).stroke, end: end ? getComputedStyle(end).backgroundColor : null, tint: getComputedStyle(probe).color};"""
        for pid, data in zip(('slate', 'graphite'), chrome_cases([(f'screen=overview&mode=light&pal={p}', '', measure) for p in ('slate', 'graphite')])):
            with self.subTest(palette=pid):
                self.assertIsNotNone(data, 'the Overview Liabilities tile draws the trend line')
                self.assertGreater(data['now'], data['early'], data)
                self.assertEqual(data['nowStroke'], data['tint'], data)
                self.assertEqual(data['end'], data['tint'], 'the end dot marks the current period')

    def test_net_worth_current_period_has_a_heavier_stroke_and_an_end_dot_in_the_tint(self):
        data = runtime("""
page.run("S.screen = 'capital'; render()");
const paths = [...page.document.querySelectorAll('svg.line path[data-series="net-worth"]')].map((p) => [p.getAttribute('stroke'), Number(p.getAttribute('stroke-width'))]);
const dot = page.document.querySelector('[data-snapshot-kind="current"]'), month = page.document.querySelector('[data-snapshot-kind="month-end"]');
console.log(JSON.stringify({paths, dot: [dot.getAttribute('fill'), Number(dot.getAttribute('r'))], month: Number(month.getAttribute('r'))}));
""")
        (early_stroke, early_w), (now_stroke, now_w) = data['paths']
        self.assertEqual(now_stroke, 'var(--tint)')
        self.assertNotEqual(early_stroke, now_stroke)
        self.assertGreater(now_w, early_w)
        self.assertEqual(data['dot'][0], 'var(--tint)')
        self.assertGreater(data['dot'][1], data['month'])

    def test_text_links_keep_an_underline_or_a_chevron(self):
        measure = """const out = {links: []};
ST.entry = 'form'; handleAction('add', document.body);
for (const a of document.querySelectorAll('[role="dialog"] button.rec-link')) { const cs = getComputedStyle(a); out.links.push([cs.textDecorationLine, cs.backgroundColor]); }
UI.sheet = null; S.screen = 'capital'; render();
out.chevron = [...document.querySelectorAll('.link')].map((a) => a.querySelector('svg.sf:last-child path')?.getAttribute('d') === SF['chevron.forward'][5]);
return out;"""
        data = chrome_cases([('screen=overview&mode=light&pal=slate', '', measure)])[0]
        self.assertTrue(data['links'], 'the entry sheet shows a text link')
        for decoration, background in data['links']:
            self.assertTrue(decoration == 'underline' or background != 'rgba(0, 0, 0, 0)', (decoration, background))
        self.assertTrue(data['chevron'] and all(data['chevron']), data)


if __name__ == '__main__':
    unittest.main()
