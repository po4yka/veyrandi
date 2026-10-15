"""Follow-ups of the round 2 design audit lanes (2026-10-15): accessibility size overflow, sheet titles, life form builder, and screen names."""
import json
import pathlib
import subprocess
import unittest

from test_root_mockup_signature import chrome_cases

ROOT = pathlib.Path(__file__).resolve().parents[2]
MOCKUP = ROOT / "docs/design/mockups/root-screens.html"
RUNTIME = ROOT / "tools/tests/mockup_runtime.cjs"
PRELUDE = """
const q = (s) => page.document.querySelector(s), qa = (s) => page.document.querySelectorAll(s);
const run = (s) => page.run(s);
const flat = (s) => { const el = q(s); assert.ok(el, 'no element for ' + s); return el.textContent.replace(/\\u00a0/g, ' '); };
"""


def run_script(script):
    return subprocess.run(
        ["node", "-e", "const assert = require('node:assert/strict'); "
         f"const {{loadMockup}} = require({json.dumps(str(RUNTIME))}); "
         f"const page = loadMockup({json.dumps(str(MOCKUP))}); page.run('render()'); " + PRELUDE + script],
        cwd=ROOT, capture_output=True, text=True, check=False, timeout=90,
    )

SCREENS = ('overview', 'transactions', 'planning', 'capital', 'analytics')

# Text and controls that reach past the right edge of the scroll area make the page scroll sideways. A text node is measured by its range, because a long word overflows its own box.
OVERFLOW = """
const sc = document.getElementById('scroll'), box = sc.getBoundingClientRect();
const bad = [];
const chain = (el) => { const a = []; let p = el; while (p && p !== sc && a.length < 4) { a.push(p.tagName + '.' + (p.className.baseVal ?? p.className)); p = p.parentElement; } return a.join(' < '); };
const walker = document.createTreeWalker(sc, NodeFilter.SHOW_TEXT);
let node;
while ((node = walker.nextNode())) {
  if (!node.textContent.trim() || node.parentElement.closest('.vh')) continue;
  const range = document.createRange(); range.selectNodeContents(node);
  const r = range.getBoundingClientRect();
  if (r.width && r.right > box.right + 1) bad.push(Math.round(r.right - box.right) + ' ' + node.textContent.trim().slice(0, 30) + ' @ ' + chain(node.parentElement));
}
sc.querySelectorAll('svg, img, input, button, canvas').forEach((el) => { const r = el.getBoundingClientRect(); if (r.width && r.right > box.right + 1 && !el.closest('.vh')) bad.push(Math.round(r.right - box.right) + ' ' + el.tagName + ' @ ' + chain(el)); });
const chevrons = [...document.querySelectorAll('.stepper button')].map((b) => b.getBoundingClientRect());
return {over: sc.scrollWidth - sc.clientWidth, bad, chevrons: chevrons.map((r) => [Math.round(r.width * 10) / 10, Math.round(r.height * 10) / 10])};
"""


class AccessibilitySizeOverflowTests(unittest.TestCase):
    """R2S follow-up: no screen scrolls sideways at AX3 and AX5, and the period chevrons keep a 44 pt target."""

    def test_root_screens_do_not_scroll_sideways_at_accessibility_sizes(self):
        combos = [(screen, size, lang, profile) for screen in SCREENS for size in ('ax3', 'ax5') for lang in ('en', 'ru') for profile in ('large', 'compact')]
        results = chrome_cases([(f'screen={screen}&size={size}&lang={lang}&profile={profile}&frame=1', '', OVERFLOW) for screen, size, lang, profile in combos])
        for combo, data in zip(combos, results):
            with self.subTest(case=combo):
                self.assertEqual(data['bad'], [])
                self.assertLessEqual(data['over'], 1, 'the scroll area scrolls sideways')
                for width, height in data['chevrons']:
                    self.assertGreaterEqual(width, 44)
                    self.assertGreaterEqual(height, 44)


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


class SheetTitleTests(unittest.TestCase):
    """DESIGN.md section 11: a sheet title wraps between words and never inside a word; one word that does not fit shrinks to 0.7."""

    def test_sheet_title_never_breaks_a_word_and_fits_its_line(self):
        combos = [(size, lang, profile) for size in ('xxL', 'ax3', 'ax5') for lang in ('en', 'ru') for profile in ('large', 'compact')]
        results = chrome_cases([(f'screen=overview&size={size}&lang={lang}&profile={profile}&motion=reduced&frame=1', "document.querySelector('[data-action=\"add\"]').click();", WORDS + """
const h2 = document.querySelector('[role="dialog"] .nav h2'), cs = getComputedStyle(h2);
return {text: h2.textContent.trim(), hyphens: cs.hyphens, wrap: cs.overflowWrap, broken: words(h2), fits: h2.scrollWidth <= h2.clientWidth + 1,
  ratio: parseFloat(cs.fontSize) / parseFloat(h2.dataset.size || cs.fontSize)};""") for size, lang, profile in combos])
        for combo, data in zip(combos, results):
            with self.subTest(case=combo):
                self.assertIn(data['hyphens'], ('none', 'manual'))
                self.assertEqual(data['wrap'], 'normal')
                self.assertEqual(data['broken'], [])
                self.assertTrue(data['fits'], 'a title wider than its line shrinks to fit')
                self.assertGreaterEqual(data['ratio'], 0.69)


class LifeFormBuilderTests(unittest.TestCase):
    """Every form of the life and capital area uses the grouped form builder of the purchase and job forms: the label on the left, a native menu or date picker on the right, optional fields under More options."""

    def assert_script(self, script):
        result = run_script(script)
        self.assertEqual(result.returncode, 0, result.stderr + result.stdout)

    def test_every_life_and_capital_form_is_a_grouped_form(self):
        self.assert_script("""
            const forms = [['goal'], ['debt'], ['position'], ['asset'], ['job'], ['business'], ['list'], ['habit'], ['item']];
            for (const [kind] of forms) {
              run("S.screen='planning'; UI.page=null; render()"); run("closeSheet(true)");
              run("lfOpen('" + kind + "')");
              const dlg = q('[role="dialog"]');
              assert.ok(dlg, 'no form for ' + kind);
              const fields = run("LF.defs['" + kind + "'].fields.length");
              assert.equal(dlg.querySelectorAll('.fcell').length, fields, kind + ' shows one grouped row per field');
              assert.equal(dlg.querySelectorAll('label[for^="lf-"] input, label[for^="lf-"] select, .rec-field').length, 0, kind + ' has no label-over-field markup');
              assert.equal(dlg.querySelectorAll('select').length, dlg.querySelectorAll('.fv select').length, kind + ': a native menu sits in the value column');
              assert.equal(dlg.querySelectorAll('input[type=date]').length, dlg.querySelectorAll('.fv input[type=date]').length, kind + ': a native date picker sits in the value column');
              assert.ok(!dlg.querySelector('input[step]'), kind + ' shows no seconds');
            }
            run("closeSheet(true)");
        """)

    def test_goal_form_keeps_required_fields_first_and_optional_fields_under_more_options(self):
        self.assert_script("""
            run("lfOpen('goal')");
            const text = flat('[role="dialog"]'), [main, more] = text.split('More options');
            assert.ok(/Name/.test(main) && /Target amount/.test(main) && /Currency/.test(main), main);
            assert.ok(/Target date/.test(more) && /Linked savings account/.test(more) && /Image filename/.test(more) && /Minimum reserve/.test(more), more);
            assert.ok(!/Target date|Image filename/.test(main), 'optional fields are not in the first group');
            assert.equal(q('#lf-name').getAttribute('placeholder'), 'Required');
            assert.ok(!q('#lf-image').getAttribute('placeholder'), 'an optional field never says Required');
        """)

    def test_work_time_comparison_inputs_use_the_same_builder(self):
        self.assert_script("""
            run("S.screen='analytics'; render()"); run("wbOpen()");
            const dlg = q('[role="dialog"]');
            assert.ok(dlg && dlg.querySelectorAll('.fcell').length >= 4, 'grouped rows: ' + (dlg && dlg.textContent));
            assert.equal(dlg.querySelectorAll('.rec-field, .rec-form, label[for^="wb-"] select, label[for^="wb-"] input').length, 0, 'no label-over-field markup');
            run("WB.draft.form.mode = 'jobs'; WB.draft.form.jobs = [lfRows('job')[0].id]; render()");
            assert.ok(q('[role="dialog"] .fcell #wb-hour-' + run("lfRows('job')[0].id")), 'the reference hours of a chosen job is a grouped row');
        """)

    def test_action_forms_use_the_same_builder(self):
        self.assert_script("""
            run("lfOpen('goal')"); q('#lf-name').value = 'Bike'; run("REC_FIELD['lf-name'](document.getElementById('lf-name'))");
            q('#lf-target').value = '100.00'; run("REC_FIELD['lf-target'](document.getElementById('lf-target'))");
            run("lfReview(); lfApply()");
            const id = run("LF.by[budKey()].goal[0].id");
            run("lfOpen('goal','" + id + "','contribute')");
            assert.ok(q('[role="dialog"] .fcell #lf-amount'), 'the action amount is a grouped row');
            assert.ok(q('[role="dialog"] .fcell label.k[for="lf-amount"]'), 'its label is on the left');
        """)


class ScreenNameTests(unittest.TestCase):
    """The three purchase decision screens of round 2 keep their new names everywhere: "Shortcuts and Wallet", "Wait by price", and "Pay and saving"."""

    OLD = ('System handoffs', 'Wait tiers', 'Check basis')

    def test_handoff_rows_and_mockup_use_the_new_names(self):
        handoff = (ROOT / 'docs/design/mockups/root-screens.handoff.md').read_text()
        rows = {line.split('|')[1].strip(): line for line in handoff.splitlines() if line.startswith('| F-26')}
        self.assertIn('Shortcuts and Wallet', rows['F-267'])
        self.assertIn('Shortcuts and Wallet', rows['F-268'])
        self.assertIn('Wait by price', rows['F-265'])
        html = MOCKUP.read_text()
        for old in self.OLD:
            self.assertNotIn(old, html)
            self.assertNotIn(old, ''.join(rows.values()))

    def test_purchase_decision_documents_do_not_use_the_old_screen_names(self):
        screen = (ROOT / 'docs/purchase-decisions/screen.md').read_text()
        self.assertIn('Wait by price', screen)
        for path in list((ROOT / 'docs/purchase-decisions').glob('*.md')) + list((ROOT / 'docs/features').rglob('*.md')):
            text = path.read_text()
            for old in ('System handoffs', 'Wait tiers editor', 'Check basis'):
                self.assertNotIn(old, text, str(path))


if __name__ == '__main__':
    unittest.main()
