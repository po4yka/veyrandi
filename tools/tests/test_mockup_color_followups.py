"""Color follow-up decisions of 2026-10-14 (rebuild-color-system design.md D11, task 10.2) in the mockups: the charge-stream price change is an ink mark with an arrow symbol and the new price as text (D11.1), every standalone text action has the `.act-shape` capsule (D11.2), and the toolbar Add on the Ink lead uses the dark tint and on-tint (D11.3). Expected colors come from docs/design/color-tokens.json."""
import contextlib
import json
import pathlib
import re
import subprocess
import unittest

import test_root_mockup_signature
from test_root_mockup_p1 import SUB_HELPERS, browser
from test_root_mockup_signature import MOCKUP, chrome_cases
from test_upcoming_mockup_subscriptions import MOCKUP as CALENDAR, RUNTIME as CALENDAR_RUNTIME

ROOT = pathlib.Path(__file__).resolve().parents[2]
TOKENS = json.loads((ROOT / 'docs/design/color-tokens.json').read_text())
MOCKUPS = ROOT / 'docs/design/mockups'


def css_rules(source, needle):
    """Return the (selector, body) pairs of the CSS rules whose selector contains the needle."""
    source = re.sub(r'/\*.*?\*/', '', source, flags=re.S)
    # The lookbehind starts each try only after a rule boundary; without it the scan is quadratic.
    return [(s.strip(), b) for s, b in re.findall(r'((?<![^{}])[^{}]*' + re.escape(needle) + r'[^{}]*)\{([^{}]*)\}', source) if '`' not in s and '$' not in s]


def rgb(hex_color):
    h = hex_color.lstrip('#')
    return f'rgb({int(h[0:2], 16)}, {int(h[2:4], 16)}, {int(h[4:6], 16)})'


@contextlib.contextmanager
def chrome_page(path):
    """Let chrome_cases load another artifact than root-screens."""
    saved = test_root_mockup_signature.MOCKUP
    test_root_mockup_signature.MOCKUP = path
    try:
        yield
    finally:
        test_root_mockup_signature.MOCKUP = saved


def calendar(script):
    """Run a script against upcoming-calendar.html in the Node harness and return its last JSON line."""
    source = f"const {{loadMockup}} = require({json.dumps(str(ROOT / 'tools/tests/mockup_runtime.cjs'))}); const app = loadMockup({json.dumps(str(CALENDAR))}); {CALENDAR_RUNTIME} {script}"
    result = subprocess.run(['node', '-e', source], capture_output=True, text=True, timeout=60)
    if result.returncode:
        raise AssertionError(result.stderr + result.stdout)
    return json.loads(result.stdout.strip().splitlines()[-1])


INK_MEASURE = """const mark = document.querySelector('.sv-chg');
if (!mark) return null;
const ink = getComputedStyle(mark.closest('.app')).getPropertyValue('--ink').trim(), probe = document.createElement('i'); probe.style.color = ink; document.body.appendChild(probe);
return {color: getComputedStyle(mark).color, arrow: getComputedStyle(mark.querySelector('svg')).fill, ink: getComputedStyle(probe).color, text: mark.textContent};"""


class RootPriceChangeTests(unittest.TestCase):
    """D11.1 in root-screens: Planning > Subscriptions > Costs > Charge stream."""

    def test_the_price_change_css_uses_the_chart_ink_and_not_the_tint(self):
        rules = css_rules(MOCKUP.read_text(), '.sv-chg')
        self.assertTrue(rules, 'the page styles the price-change mark')
        for selector, body in rules:
            self.assertNotIn('--tint', body, selector)
        self.assertTrue(any('var(--ink)' in body for _, body in rules), rules)

    def test_the_price_change_has_an_arrow_symbol_and_the_new_price_as_text(self):
        data = browser(SUB_HELPERS + """
planning(); click('sub-costs');
const marks = qa('.sv-chg').map((x) => ({text: x.textContent, paths: [...x.querySelectorAll('svg.sf path')].map((p) => p.getAttribute('d')), tint: (x.innerHTML + (x.getAttribute('style') || '')).includes('--tint')}));
const up = run("SF['arrow.up'][5]"), down = run("SF['arrow.down'][5]");
const row = qa('.sv-row').map((x) => x.getAttribute('aria-label')).find((l) => l.startsWith('Video streaming'));
console.log(JSON.stringify({marks, up, down, row, key: q('.sv-stream')?.parentElement?.textContent || ''}));
""")
        self.assertEqual(len(data['marks']), 1, data['marks'])  # Video streaming, €12.99 to €15.99 from 22 Nov
        mark = data['marks'][0]
        self.assertEqual(mark['paths'], [data['up']], 'an increase has the arrow.up symbol')
        self.assertIn('€15.99', mark['text'], 'the new price is text')
        self.assertFalse(mark['tint'])
        self.assertIn('price changes to €15.99 on 22 Nov', data['row'])
        self.assertNotIn('an arrow is a price change', data['key'], 'the arrow and the price label the mark directly')

    def test_the_price_change_renders_in_the_ink_in_slate_and_graphite(self):
        measure = """S.screen = 'planning'; UI.page = null; render(); document.querySelector('[data-action="sub-costs"]').click();
""" + INK_MEASURE
        cases = [(f'screen=planning&mode={mode}&pal={pal}', '', measure) for pal in ('slate', 'graphite') for mode in ('light', 'dark')]
        for case, data in zip(cases, chrome_cases(cases)):
            with self.subTest(case=case[0]):
                self.assertIsNotNone(data)
                self.assertEqual(data['color'], data['ink'])
                self.assertEqual(data['arrow'], data['ink'])
                self.assertIn('15.99', data['text'])


class CalendarPriceChangeTests(unittest.TestCase):
    """D11.1 in upcoming-calendar: Planned > Cost views > Charge stream (Netflix, €12.99 to €13.99 from 22 Nov)."""

    def test_the_price_change_css_uses_the_chart_ink_and_not_the_tint(self):
        rules = css_rules(CALENDAR.read_text(), '.sv-chg')
        self.assertTrue(rules, 'the page styles the price-change mark')
        for selector, body in rules:
            self.assertNotIn('--tint', body, selector)
        self.assertTrue(any('var(--ink)' in body for _, body in rules), rules)

    def test_the_price_change_has_an_arrow_symbol_and_the_new_price_as_text(self):
        data = calendar("""
app.run("S.view='planned'; render();");
q('[data-rv-open="costs"]').click();
const marks = [...qa('.sv-chg')].map((x) => ({text: x.textContent, paths: [...x.querySelectorAll('svg.sf path')].map((p) => p.getAttribute('d')), tint: (x.innerHTML + (x.getAttribute('style') || '')).includes('--tint')}));
const row = [...qa('.sv-row')].map((x) => x.getAttribute('aria-label')).find((l) => l.startsWith('Netflix'));
console.log(JSON.stringify({marks, up: app.run("SF['arrow.up'][5]"), row, key: [...qa('.sv-key')].map((x) => x.textContent).join(' ')}));
""")
        self.assertEqual(len(data['marks']), 1, data['marks'])
        mark = data['marks'][0]
        self.assertEqual(mark['paths'], [data['up']], 'an increase has the arrow.up symbol')
        self.assertIn('€13.99', mark['text'], 'the new price is text')
        self.assertFalse(mark['tint'])
        self.assertIn('price changes to €13.99 on 22 Nov', data['row'])
        self.assertNotIn('an arrow is a price change', data['key'], 'the arrow and the price label the mark directly')

    def test_the_price_change_renders_in_the_ink_in_slate_and_graphite(self):
        setup = "S.view = 'planned'; render(); document.querySelector('[data-rv-open=\"costs\"]').click();"
        cases = [(f'mode={mode}&pal={pal}', '', setup + INK_MEASURE) for pal in ('slate', 'graphite') for mode in ('light', 'dark')]
        with chrome_page(CALENDAR):
            results = chrome_cases(cases)
        for case, data in zip(cases, results):
            with self.subTest(case=case[0]):
                self.assertIsNotNone(data)
                self.assertEqual(data['color'], data['ink'])
                self.assertEqual(data['arrow'], data['ink'])
                self.assertIn('13.99', data['text'])


class InkLeadToolbarAddTests(unittest.TestCase):
    """D11.3: on the Ink lead (light appearance) the toolbar Add uses the dark tint and on-tint, and the IC dark values under Increase Contrast."""
    MEASURE = """const add = document.querySelector('#stage .toolbar .tb.add');
if (!add) return null;
const v = (name) => getComputedStyle(add).getPropertyValue(name).trim().toUpperCase();
return {ink: document.querySelector('#stage .app').classList.contains('ink'), tint: v('--tint'), onTint: v('--on-tint'), bg: getComputedStyle(add).backgroundColor, color: getComputedStyle(add).color};"""

    def test_the_toolbar_add_uses_the_dark_tint_on_the_ink_lead(self):
        pals = list(TOKENS['palettes'])
        cases = [(f'screen=overview&mode=light&lead=ink&pal={p}', '', self.MEASURE) for p in pals] + [('screen=overview&mode=light&lead=paper&pal=slate', '', self.MEASURE)]
        results = chrome_cases(cases)
        for pid, data in zip(pals, results):
            with self.subTest(palette=pid):
                pal = TOKENS['palettes'][pid]
                self.assertEqual(data, {'ink': True, 'tint': pal['tint']['dark'], 'onTint': pal['onTint']['dark'], 'bg': rgb(pal['tint']['dark']), 'color': rgb(pal['onTint']['dark'])})
        paper = TOKENS['palettes']['slate']
        self.assertEqual(results[-1], {'ink': False, 'tint': paper['tint']['light'], 'onTint': paper['onTint']['light'], 'bg': rgb(paper['tint']['light']), 'color': rgb(paper['onTint']['light'])}, 'the Paper lead keeps the light tint')

    def test_the_generated_increase_contrast_rules_give_the_toolbar_add_the_ic_dark_tint(self):
        source = MOCKUP.read_text()
        ic = source[source.index('@media (prefers-contrast: more){', source.index('/* color-tokens:begin css')):source.index('/* color-tokens:end css */')]
        for pid, pal in TOKENS['palettes'].items():
            with self.subTest(palette=pid):
                body = next((b for sel, b in css_rules(ic, '.tb.add') if f'.app.ink:not(.dark)[data-pal={pid}] .tb.add' in sel.split(',')), None)
                self.assertIsNotNone(body, 'the ink-lead template lists the toolbar Add')
                self.assertIn(f"--tint:{pal['tint']['icd']}", body)
                self.assertIn(f"--on-tint:{pal['onTint']['icd']}", body)


# D11.2: the standalone text actions of each artifact, by the source text that opens their tag. Every occurrence must carry `act-shape`.
ROOT_TEXT_ACTIONS = {
    'notice action (Undo and others)': 'data-action="${esc(UI.notice.action)}"',
    'AI answer: Show records': 'data-action="ai-records"',
    'AI progress: Cancel': 'data-action="ait-stop"',
    'Thinking orb review: Cancel': "actionButton('Cancel', 'orb-cancel'",
    'Places: Not on the map': 'data-action="spm-off"',
    'Lock: Use passcode': 'data-action="st-pc-open"',
    'Lock: Use Face ID': 'data-action="st-pc-close"',
    'Search: Clear': 'data-action="clear-search"',
    'Capture review: Accept all': 'data-action="rec-accept-all"',
    'Capture review: Select none': 'data-action="rec-select-none"',
    'Import review: Select valid': 'data-action="rec-imp-select-valid"',
    'Import review: Select none': 'data-action="rec-imp-select-none"',
    'Import rules: Select all': 'data-action="impf-rule-all"',
    'Import rules: Select none': 'data-action="impf-rule-none"',
    'Draft card: Edit': 'data-action="rec-edit:${i}" aria-label',
    'Draft card: Remove': 'data-action="rec-remove:${i}"',
    'Removed draft: Undo': 'data-action="rec-undo:${a.undo}"',
    'Not understood: Add manually': 'data-action="rec-manual:${k}"',
    'Not understood: Ignore': 'data-action="rec-ignore:${k}"',
    'Possible duplicate: Keep both': 'data-action="rec-dup-keep:${i}"',
    'Import duplicate: Exclude': 'data-action="rec-imp-keep:${r.i}:0"',
    'Import row: Exclude or Include again': 'data-action="rec-imp-drop:${r.i}"',
    'Could not save: Retry': 'data-action="rec-inplace-retry"',
    'Could not apply: Retry': 'data-action="rec-batch-retry"',
    'Could not apply: Cancel': 'data-action="rec-batch-dismiss"',
    'Record selection: Select all': 'data-action="rec-sel-all"',
    'Record selection: Select none': 'data-action="rec-sel-none"',
    'Record selection: Cancel': 'data-action="rec-sel-cancel"',
    'Budget: Cover (overspend row)': 'data-action="cover:${e.c}"',
    'Budget editor: Cover or Move': "data-action=\"${r.mode==='cash'?'bud-move:'+e.id:'cover:'+e.cat}\"",
    'Planning: purchase check choices': 'pd-choice',
}
INDEX_TEXT_ACTIONS = {'Shape specimen: Show as list': '>Show as list</span>'}


def tags_containing(source, needle):
    """Return the source of every tag or helper call that contains the needle."""
    out, start = [], 0
    while (i := source.find(needle, start)) >= 0:
        if needle.startswith('actionButton('):
            out.append(source[i:source.index(')', i + len(needle)) + 1])
        elif needle.startswith('>'):
            out.append(source[source.rindex('<', 0, i):i + 1])
        else:
            tag = source[i if needle.startswith('<') else source.rindex('<', 0, i):source.index('>', i)]
            if re.match(r'<(button|a)\s', tag):  # skip selectors and handlers that name the same action
                out.append(tag)
        start = i + len(needle)
    return out


def act_shape_rules(source):
    """The `.act-shape` rules outside and inside the Increase Contrast media blocks of a page."""
    plain, ic = [], []
    for block in re.findall(r'@media \(prefers-contrast: more\)\{((?:[^{}]*\{[^{}]*\})*)\s*\}', source):
        ic += css_rules(block, '.act-shape')
    stripped = re.sub(r'@media \(prefers-contrast: more\)\{(?:[^{}]*\{[^{}]*\})*\s*\}', '', source)
    plain = css_rules(stripped, '.act-shape')
    return plain, ic


class StandaloneTextActionTests(unittest.TestCase):
    """D11.2: a standalone text action has a capsule with the neutral fill and a tint label; under Increase Contrast the capsule drops the fill and draws a 1 px tint outline."""

    def check_rules(self, source):
        plain, ic = act_shape_rules(source)
        body = ' '.join(b for s, b in plain if s.split(',')[0].strip().endswith('.act-shape'))
        for decl in ('border-radius:999px', 'background:var(--fill)', 'color:var(--tint)', 'padding:6px 14px', 'display:inline-flex'):
            self.assertIn(decl, body)
        ic_body = ' '.join(b for _, b in ic)
        self.assertIn('background:none', ic_body)
        self.assertIn('box-shadow:inset 0 0 0 1px var(--tint)', ic_body)

    def test_root_screens_has_the_shared_rule_and_the_increase_contrast_outline(self):
        self.check_rules(MOCKUP.read_text())

    def test_index_has_the_shared_rule_and_the_increase_contrast_outline(self):
        source = (ROOT / 'docs/design/index.html').read_text()
        self.check_rules(source)
        self.assertRegex(source, r'\.ic \.act-shape\{[^}]*background:none;box-shadow:inset 0 0 0 1px var\(--tint\)', 'the IC review class draws the same outline')

    def test_every_listed_root_text_action_has_the_capsule_class(self):
        source = MOCKUP.read_text()
        for name, needle in ROOT_TEXT_ACTIONS.items():
            with self.subTest(action=name):
                tags = tags_containing(source, needle)
                self.assertTrue(tags, needle)
                for tag in tags:
                    self.assertIn('act-shape', tag)

    def test_the_index_specimen_text_action_has_the_capsule_class(self):
        source = (ROOT / 'docs/design/index.html').read_text()
        for name, needle in INDEX_TEXT_ACTIONS.items():
            tags = tags_containing(source, needle)
            self.assertEqual(len(tags), 1, name)
            self.assertIn('act-shape', tags[0])

    # A detector for a rendered state: a visible control with a text label in the tint, with no fill (its own or a capsule child), no underline, no chevron, outside the exempt containers.
    DETECT = """const rgbOf = (c) => { const i = document.createElement('i'); i.style.color = c; document.body.appendChild(i); const v = getComputedStyle(i).color; i.remove(); return v; };
const clear = (b) => b === 'transparent' || /rgba\\(.*,\\s*0\\)$/.test(b);
const chev = new Set(Object.entries(SF).filter(([k]) => k.startsWith('chevron')).map(([, v]) => v[5]));
const app = document.querySelector('#stage .app') || document.querySelector('.app');
const found = [];
for (const el of app.querySelectorAll('button,a[href],[role=button]')) {
  const r = el.getBoundingClientRect(), cs = getComputedStyle(el), text = el.textContent.trim();
  if (!r.width || !r.height || cs.visibility === 'hidden' || !text) continue;
  if (cs.color !== rgbOf(cs.getPropertyValue('--tint').trim())) continue;
  const fill = !clear(cs.backgroundColor) || [...el.querySelectorAll('*')].some((c) => !clear(getComputedStyle(c).backgroundColor) && c.getBoundingClientRect().width > r.width / 2);
  const shaped = el.classList.contains('act-shape');
  if (!shaped && (fill || cs.textDecorationLine.includes('underline') || [...el.querySelectorAll('svg path')].some((p) => chev.has(p.getAttribute('d'))))) continue;
  if (el.closest('.toolbar,.nav,[role=menu],[role=alertdialog],.ask,.tabbar,.seg,.menu') || el.classList.contains('cell')) continue;
  found.push({action: el.dataset.action || '', text: text.slice(0, 40), shaped, bg: cs.backgroundColor, fill: rgbOf(cs.getPropertyValue('--fill').trim()), radius: parseFloat(cs.borderRadius), color: cs.color, tint: rgbOf(cs.getPropertyValue('--tint').trim())});
}
return found;"""
    ROOT_STATES = {
        'Budget Cover': "S.screen = 'planning'; UI.page = null; render();",
        'Search notice': "S.screen = 'overview'; render(); document.querySelector('[data-action=\"flow-other\"]')?.click(); document.querySelector('[data-action^=\"category:\"]')?.click();",
        'Places Not on the map': "S.screen = 'analytics'; render(); document.querySelector('[data-action=\"places-page\"]').click();",
    }

    def test_rendered_root_text_actions_are_neutral_capsules_with_a_tint_label(self):
        cases = [(f'mode={mode}&pal={pal}', setup, self.DETECT) for setup in self.ROOT_STATES.values() for pal in ('slate', 'graphite') for mode in ('light', 'dark')]
        results = chrome_cases(cases)
        seen = set()
        for case, found in zip(cases, results):
            with self.subTest(case=case[0], setup=case[1][:60]):
                self.assertTrue(found, 'the state shows a standalone text action')
                for f in found:
                    seen.add(f['action'].split(':')[0])
                    self.assertTrue(f['shaped'], f)
                    self.assertEqual((f['bg'], f['color']), (f['fill'], f['tint']), f)
                    self.assertGreaterEqual(f['radius'], 22, f)
        self.assertTrue({'cover', 'clear-search', 'spm-off'} <= seen, seen)

    def test_the_calendar_has_no_standalone_text_action(self):
        """The 2026-10-14 audit found none: links are underlined, Review all has a chevron, and the other tint text sits in a filled shape or a dialog."""
        states = ['view=planned', 'view=recorded', 'view=planned&add=pick', 'view=planned&add=found', 'view=planned&add=repeat', 'view=planned&add=saved', 'view=planned&add=failed']
        cases = [(f'{st}&mode=light&pal=slate', '', self.DETECT) for st in states]
        cases += [('view=planned&mode=dark&pal=graphite', "document.querySelector('[data-rv-open=" + k + "]').click();", self.DETECT) for k in ('costs', 'review')]
        with chrome_page(CALENDAR):
            results = chrome_cases(cases)
        for case, found in zip(cases, results):
            with self.subTest(case=case[0], setup=case[1]):
                self.assertEqual([f for f in found if not f['shaped']], [])


if __name__ == '__main__':
    unittest.main()
