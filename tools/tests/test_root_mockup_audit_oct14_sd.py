"""Design audit of 2026-10-14, follow-ups AS-17 (Cancel and close on form sheets) and AS-19 (caption separators): template checks of the fixes."""
import json
import os
import pathlib
import subprocess
import unittest

from test_root_mockup_p1 import browser
from test_root_mockup_signature import CAPTION_LINE_MEASURE, CHROME, chrome_cases

ROOT = pathlib.Path(__file__).resolve().parents[2]
MOCKUP = pathlib.Path(os.environ.get("MOCKUP_PATH", ROOT / "docs/design/mockups/root-screens.html"))

NAV = """
const nav = () => q('[role="dialog"] .nav');
const actions = () => [...nav().querySelectorAll('[data-action]')].map((x) => x.dataset.action);
const keyEscape = () => q('[role="dialog"]').dispatchEvent({type: 'keydown', key: 'Escape'});
"""


class SheetDismissTests(unittest.TestCase):
    # AS-17
    def test_the_shell_leaves_out_the_close_button_when_the_navigation_has_a_leading_cancel(self):
        data = browser(NAV + """
const open = (title, nav) => { run('showSheet(' + JSON.stringify(title) + ', () => "<p>Body</p>", true, null, ' + JSON.stringify({nav}) + ')'); return actions(); };
console.log(JSON.stringify({
  form: open('Form', {left: {label: 'Cancel', action: 'sd-cancel'}}),
  confirm: open('Form', {left: {label: 'Cancel', action: 'sd-cancel'}, right: {label: 'Done', action: 'sd-done', primary: true}}),
  step: open('Step', {left: {label: 'Back', action: 'sd-back'}}),
  info: open('Information', undefined),
  done: open('Information', {right: {label: 'Done', action: 'close', primary: true}}),
}));
""")
        self.assertEqual(data['form'], ['sd-cancel'], 'a form sheet has Cancel and no second close button')
        self.assertEqual(data['confirm'], ['sd-cancel', 'sd-done'], 'Cancel and the confirm action, no close button')
        self.assertEqual(data['step'], ['sd-back', 'close'], 'a step of a flow has Back and keeps the close button')
        self.assertEqual(data['info'], ['close'], 'an information sheet keeps the close button')
        self.assertEqual(data['done'], ['close'])

    def test_real_form_sheets_show_cancel_and_no_close_button_and_escape_asks_for_a_discard(self):
        data = browser(NAV + """
const out = [];
const check = (name, open, dirty) => {
  open(); const had = actions();
  let escape = '';
  if (dirty) { dirty(); keyEscape(); escape = q('[role="alertdialog"]') ? 'asks' : (q('[role="dialog"]') ? 'stays' : 'closed'); }
  else { keyEscape(); escape = q('[role="dialog"]') ? 'stays' : 'closed'; }
  out.push({name, had, escape});
  run('UI.sheet = null; UI.entry = null; UI.entryDismissal = null; BUD.draft = null; SUB.draft = null; PEV.draft = null; PS.draft = null; render()');
};
const more = (action) => () => { gotoPlanning(); click('more'); click(action); };
check('budget', more('bud-open'), () => { click('bud-env:env-groceries'); type('bud-limit', '999'); click('sheet-back'); });
check('subscription form', () => { gotoPlanning(); click('more'); click('sub-add'); click('sub-custom'); }, () => type('sub-name', 'Changed'));
check('subscription picker', more('sub-add'));
check('plan', more('pln-new'));
check('expense or event', more('pev-new'), () => type('pev-name', 'x'));
console.log(JSON.stringify(out));
""")
        for item in data:
            self.assertEqual(len([a for a in item['had'] if a == 'close']), 0, item)
            self.assertEqual(len([a for a in item['had'] if a.endswith('cancel')]), 1, item)
        self.assertEqual({item['name']: item['escape'] for item in data},
                         {'budget': 'asks', 'subscription form': 'asks', 'subscription picker': 'closed', 'plan': 'closed', 'expense or event': 'asks'},
                         'Escape dismisses a clean sheet and asks before it drops a changed draft')

    def test_hidden_amounts_show_the_information_sheet_with_the_close_button(self):
        data = browser(NAV + """
run('hiddenAmounts = true; render()'); gotoPlanning();
run("showSheet('Budget', () => '<p>Body</p>', false, null, {nav: {left: {label: 'Cancel', action: 'bud-cancel'}}})");
console.log(JSON.stringify({title: q('[role="dialog"] h2').textContent, actions: actions()}));
""")
        self.assertEqual(data['title'], 'Details')
        self.assertEqual(data['actions'], ['close'], 'the hidden-amount sheet is read-only and keeps its close button')

    def test_the_connection_health_sheet_is_an_information_sheet_with_one_close_button(self):
        source = MOCKUP.read_text(encoding="utf-8")
        self.assertNotIn("cn-health-close", source)
        self.assertNotIn("noClose", source)


class CaptionSeparatorTests(unittest.TestCase):
    # AS-19
    @unittest.skipUnless(CHROME.exists(), 'needs Chrome for line layout')
    def test_no_caption_line_starts_or_ends_with_a_separator_on_the_capline_pages_in_english_and_russian_at_the_default_size_and_xxl(self):
        cases = [('screen=analytics', "UI.page='insight:laptop';render()"), ('screen=capital', ''), ('screen=capital', "UI.page='account:Everyday';render()"),
                 ('screen=planning', "UI.page='plan:ps-1';render()"), ('screen=planning', "UI.page='sub-costs';render()"), ('screen=planning', "UI.page='sub-review';render()"),
                 ('screen=planning', "UI.page='subscription:Internet';render()"), ('screen=planning', "UI.page='trip';render()")]
        variants = ('', '&size=xxL', '&lang=ru', '&lang=ru&size=xxL', '&lang=ru&size=xxL&profile=compact')
        probes = [(fragment + variant, setup) for fragment, setup in cases for variant in variants]
        seen = 0
        for (fragment, setup), lines in zip(probes, chrome_cases([(fragment, setup, CAPTION_LINE_MEASURE) for fragment, setup in probes]), strict=True):
            for line in lines:
                seen += 1
                self.assertNotIn('\u00b7', line['firsts'], f'{fragment} {setup} {line}: a line starts with a separator')
                self.assertNotIn('\u00b7', line['lasts'], f'{fragment} {setup} {line}: a line ends with a separator')
                self.assertFalse(line['over'], f'{fragment} {setup} {line}')
        self.assertGreater(seen, len(probes), 'the probes found captions to measure')

    @unittest.skipUnless(CHROME.exists(), 'needs Chrome for line layout')
    def test_a_long_russian_caption_at_xxl_breaks_between_its_parts_with_no_separator_at_either_end(self):
        # the Laptop dotted line wrapped as "месячный доход после налогов ·" before the fix (lap-ru-xxl-before.png)
        probe = """
const cap = document.querySelector('.lead .cap');
const ci = [...cap.querySelectorAll(':scope > .ci')];
const tops = ci.map((x) => Math.round(x.getBoundingClientRect().top));
return {parts: ci.length, lines: new Set(tops).size, text: cap.textContent.replace(/\\u00a0/g, ' ')};"""
        (data,) = chrome_cases([('screen=analytics&lang=ru&size=xxL', "UI.page='insight:laptop';render()", probe)])
        self.assertEqual(data['parts'], 3, data)
        self.assertGreaterEqual(data['lines'], 2, 'the caption wraps at this size')
        self.assertEqual(data['text'], 'месячный доход после налогов · 160 оплаченных часов · сентябрь')


if __name__ == "__main__":
    unittest.main()
