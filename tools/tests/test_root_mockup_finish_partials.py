"""Design audit of 2026-10-14, round 2: the findings that round 1 left partly fixed (change finish-design-audit-partials)."""
import json
import os
import pathlib
import subprocess
import unittest

from test_mockup_device_chrome import render
from test_root_mockup_signature import CAPTION_LINE_MEASURE, CHROME, chrome_cases

from test_purchase_decision_workflows import PD_SETUP
from test_root_mockup_p1 import browser

ROOT = pathlib.Path(__file__).resolve().parents[2]
MOCKUP = pathlib.Path(os.environ.get("MOCKUP_PATH", ROOT / "docs/design/mockups/root-screens.html"))
RUNTIME = ROOT / "tools/tests/mockup_runtime.cjs"
PRELUDE = """
const q = (s) => page.document.querySelector(s), qa = (s) => page.document.querySelectorAll(s);
const run = (s) => page.run(s);
const click = (a) => { const el = q('[data-action="' + a + '"]'); assert.ok(el, 'no control for ' + a); el.click(); };
const text = (s) => { const el = q(s); assert.ok(el, 'no element for ' + s); return el.textContent; };
const flat = (s) => text(s).replace(/\\u00a0/g, ' ');
const dialog = () => flat('[role="dialog"]');
"""


def run_script(script, boot="page.run('render()'); "):
    return subprocess.run(
        ["node", "-e", "const assert = require('node:assert/strict'); "
         f"const {{loadMockup}} = require({json.dumps(str(RUNTIME))}); "
         f"const page = loadMockup({json.dumps(str(MOCKUP))}); " + boot + PRELUDE + script],
        cwd=ROOT, capture_output=True, text=True, check=False, timeout=90,
    )


class FinishPartialsTests(unittest.TestCase):
    def assert_script(self, script, boot="page.run('render()'); "):
        result = run_script(script, boot)
        self.assertEqual(result.returncode, 0, result.stderr + result.stdout)
        return result.stdout

    # PC-26
    def test_planning_add_has_a_budget_route_named_by_state(self):
        self.assert_script("""
            run("S.screen='planning'; render()"); click('add');
            let d = dialog();
            assert.ok(d.indexOf('Plan ahead') >= 0 && d.indexOf('Edit budget') > d.indexOf('Plan ahead') && d.indexOf('Edit budget') < d.indexOf('Drafts'), 'a budget exists: Edit budget sits in Plan ahead: ' + d.slice(0, 500));
            assert.ok(!/Set a budget/.test(d), 'only one budget entry: ' + d.slice(0, 500));
            click('bud-open');
            d = dialog();
            assert.ok(/Edit budget/.test(d) && /Groceries/.test(d), 'it opens the budget edit sheet: ' + d.slice(0, 300));
            run("closeSheet(true)");
            run("BUD.by.personal = null; render()"); click('add');
            d = dialog();
            assert.ok(d.indexOf('Set a budget') > d.indexOf('Plan ahead') && d.indexOf('Set a budget') < d.indexOf('Drafts') && !/Edit budget/.test(d), 'no budget: Set a budget sits in Plan ahead: ' + d.slice(0, 500));
            click('bud-open');
            d = dialog();
            assert.ok(/Set a budget/.test(d) && /Add an envelope/.test(d), 'it opens the budget create sheet: ' + d.slice(0, 300));
            run("closeSheet(true)");
            run("S.lang='ru'; render()"); click('add');
            d = dialog();
            assert.ok(/Задать бюджет/.test(d) && !/Set a budget/.test(d), 'RU: ' + d.slice(0, 400));
        """)

    def test_other_screens_offer_no_budget_route(self):
        self.assert_script("""
            run("S.screen='overview'; render()"); click('add');
            assert.ok(!/budget/i.test(dialog()), 'Overview Add has no budget entry: ' + dialog().slice(0, 400));
        """)

    # PC-21 (rest)
    SEED_STATES = [
        "S.screen='overview'; render()", "S.screen='transactions'; render()", "S.screen='planning'; render()",
        "S.screen='capital'; render()", "S.screen='analytics'; render()",
        "S.screen='overview'; render(); handleAction('ov-assets', null)", "S.screen='overview'; render(); handleAction('ov-liabilities', null)",
        "S.screen='capital'; render(); handleAction('account-page:Everyday', null)", "S.screen='capital'; render(); handleAction('account-page:Savings', null)",
        "S.screen='capital'; render(); handleAction('account-page:Cash', null)", "S.screen='capital'; render(); handleAction('account-page:Lari account', null)",
        "S.screen='capital'; render(); handleAction('account-page:Credit card', null)", "S.screen='capital'; render(); handleAction('capital-change', null)",
        "S.screen='transactions'; render(); handleAction('record:coffee', null)", "S.screen='transactions'; render(); handleAction('record:market', null)",
        "S.screen='transactions'; render(); handleAction('rec-draft:dr-souvenirs', null)", "S.screen='overview'; render(); handleAction('add', null)",
        "S.screen='overview'; render(); recOpenEntry({fresh: true, kind: 'Expense'}, null)",
        "S.screen='overview'; render(); handleAction('add', null); handleAction('entry:Expense', null); handleAction('entry-type:Transfer', null)",
        "S.screen='overview'; render(); handleAction('add', null); handleAction('entry:Expense', null); handleAction('entry-type:Transfer', null); handleAction('entry-xfer-account:to', null)",
        "S.screen='overview'; render(); handleAction('add', null); handleAction('rec-recent:0', null); handleAction('entry-save', null)",
        "S.screen='overview'; render(); handleAction('add', null); handleAction('rec-recent:1', null); handleAction('entry-save', null)",
        "S.screen='capital'; render(); handleAction('account-page:Everyday', null); handleAction('rec-account-menu', null); handleAction('rec-pdf-account', null)",
        "S.screen='overview'; render(); handleAction('add', null); handleAction('rec-plan:sub-music-streaming:2026-09-28', null); handleAction('sub-edit:music-streaming', null); handleAction('sub-acct', null)",
        "S.screen='transactions'; render(); handleAction('search', null); handleAction('filters', null); handleAction('filter:Account', null)",
        "S.screen='transactions'; render(); handleAction('search', null); handleAction('filters', null); handleAction('filter:Account', null); handleAction('set-filter:Account:Everyday', null)",
        "S.screen='analytics'; render(); handleAction('analytics-categories', null); handleAction('an-filter-set:account:Everyday', null)",
        "hiddenAmounts=true; S.screen='capital'; render()", "hiddenAmounts=true; S.screen='overview'; render()", "hiddenAmounts=true; S.screen='capital'; render(); handleAction('account-page:Everyday', null)",
        "S.screen='overview'; render(); handleAction('st-open', null)", "S.screen='overview'; render(); handleAction('st-open', null); handleAction('st-page:account', null)",
        "S.screen='analytics'; render(); handleAction('analytics-categories', null)", "S.screen='planning'; render(); handleAction('sub-costs', null)",
        "S.screen='planning'; render(); UI.page='subscription:Video streaming'; render()",
    ]

    def test_seeded_account_names_follow_the_app_language_everywhere(self):
        found = self.assert_script("""
            const names = /Everyday|Lari account|Credit card|Savings|Family loan|Global equity|\\bCash\\b/;
            const all = () => ['#scroll', '[role="dialog"]', '.toolbar'].map((s) => { const e = q(s); return e ? e.textContent : ''; }).join(' ') + ' ' + [...qa('[aria-label],[title],[data-title],[data-description],[placeholder]')].map((e) => ['aria-label', 'title', 'data-title', 'data-description', 'placeholder'].map((a) => e.getAttribute(a) || '').join(' ')).join(' ');
            const bad = [];
            for (const s of %s) {
              run("resetTransient(); hiddenAmounts=false; S.lang='ru'; UI.page=null; UI.sheet=null; render()"); run(s);
              const t = all().replace(/\\u00a0/g, ' '), m = t.match(new RegExp('.{0,30}(' + names.source + ').{0,20}'));
              if (m) bad.push(s + ' => ' + m[0]);
            }
            assert.deepEqual(bad, [], 'an English seeded name shows in Russian: ' + bad.join(' | '));
            run("resetTransient(); S.lang='ru'; UI.page=null; UI.sheet=null; S.screen='capital'; render()");
            const t = flat('#scroll');
            for (const ru of ['Основной', 'Сбережения', 'Наличные', 'Счёт в лари', 'Кредитная карта', 'Семейный заём', 'Глобальный индексный фонд акций']) assert.ok(t.includes(ru), 'Capital lists ' + ru + ': ' + t.slice(0, 900));
            console.log('ok');
        """ % json.dumps(self.SEED_STATES))
        self.assertIn("ok", found)

    def test_english_names_and_typed_names_stay_as_they_are(self):
        self.assert_script("""
            run("S.lang='en'; S.screen='capital'; render()");
            let t = flat('#scroll');
            for (const en of ['Everyday', 'Savings', 'Cash', 'Lari account', 'Credit card', 'Family loan', 'Global equity index fund']) assert.ok(t.includes(en), 'EN keeps ' + en);
            run("recAcctRun(() => recRenameAccount(recAcctByKey('Everyday'), 'Visa'), null)");
            run("S.lang='ru'; S.screen='capital'; render()");
            t = flat('#scroll');
            assert.ok(t.includes('Visa') && !t.includes('Основной') && !/Everyday/.test(t), 'a name a person typed shows as typed in RU: ' + t.slice(0, 600));
            run("S.screen='transactions'; render()");
            t = flat('#scroll');
            assert.ok(/Visa/.test(t) && !/Everyday|Основной/.test(t), 'the records of the renamed account too: ' + t.slice(0, 600));
        """)

    # PC-12 (rest)
    SWEEP = """
const clash = [];
const sweep = (label) => {
  for (const sec of qa('section.sec')) {
    const h2 = sec.querySelector('h2'); if (!h2) continue; const head = h2.textContent.trim();
    const rows = [...sec.querySelectorAll('.cell .k, .row .t, .row-main .t')].map((e) => e.textContent.replace(/\\s+/g, ' ').trim());
    if (rows.some((r) => r === head)) clash.push(label + ': ' + head + ' / ' + rows.join(' | '));
  }
  const h1 = q('#scroll h1');
  if (h1) for (const cell of qa('#scroll .cell .k')) if (cell.textContent.replace(/\\s+/g, ' ').trim() === h1.textContent.trim()) clash.push(label + ': title ' + h1.textContent + ' over a row of the same name');
};
"""

    def test_no_planning_or_waiting_heading_sits_over_a_row_with_its_own_name(self):
        out = self.assert_script(self.SWEEP + """
for (const lang of ['en', 'ru']) for (const hid of [false, true]) {
  run("S.lang='" + lang + "'; hiddenAmounts=" + hid + "; S.screen='planning'; UI.page=null; UI.sheet=null; render()");
  sweep(lang + (hid ? ' hidden' : '') + ' Planning');
  click('pd-waiting'); sweep(lang + (hid ? ' hidden' : '') + ' Waiting, nothing waiting');
}
console.log(JSON.stringify(clash));
""")
        self.maxDiff = None
        self.assertEqual(json.loads(out.strip().splitlines()[-1]), [])

    def test_the_waiting_page_with_a_waiting_plan_has_no_repeated_heading(self):
        data = browser(PD_SETUP + self.SWEEP + """
run("PD.now='2026-10-22T19:30'");
check('Travel camera', '240.00'); click('pd-outcome:wait'); click('pd-rating:4'); type('pd-reasons', 'Replacement'); click('pd-review'); click('pd-apply');
run("S.screen='planning'; UI.page=null; UI.sheet=null; render()"); sweep('Planning with a waiting plan');
click('pd-hub'); sweep('Purchase decisions page'); click('pd-waiting'); sweep('Waiting page with a plan');
const rows = qa('#scroll .cell .k').map((e) => e.textContent.replace(/\\s+/g, ' ').trim());
console.log(JSON.stringify({clash, rows}));
""")
        self.assertEqual(data['clash'], [])
        self.assertTrue(any('Travel camera' in r for r in data['rows']), data['rows'])

    # OT-02 (drag handle)
    DRAG_OPEN = "document.querySelector('[data-action=\"st-open\"]').click(); document.querySelector('[data-action=\"st-customize\"]').click();"
    DRAG_MEASURE = """
const rows = () => [...document.querySelectorAll('[role="dialog"] .dash-row[data-block]')];
const order = () => rows().map((r) => r.dataset.block);
const fire = (type, el, y) => el.dispatchEvent(new PointerEvent(type, {bubbles: true, cancelable: true, pointerId: 7, clientX: 30, clientY: y, button: 0, isPrimary: true}));
const grip = (i) => rows()[i].querySelector('.grip');
const mid = (el) => { document.getAnimations().forEach((x) => x.finish()); const r = el.getBoundingClientRect(); return r.top + r.height / 2; };
const out = {start: order(), h: rows()[0].getBoundingClientRect().height};
const drag = (from, to, steps) => { document.getAnimations().forEach((x) => x.finish()); const g = grip(from), y0 = mid(g), y1 = mid(rows()[to]); fire('pointerdown', g, y0); (steps || [y1]).forEach((y) => fire('pointermove', g, y)); const during = rows().map((r) => r.style.transform); fire('pointerup', g, steps ? steps.at(-1) : y1); return during; };
out.during = drag(0, 2, [mid(rows()[1]) + 4, mid(rows()[2])]);
out.afterDown = order();
out.upTo = (drag(3, 0), order());
out.small = (drag(1, 1, [mid(rows()[1]) + 6]), order());
out.draft = UI.draftDashboard.order.filter((x) => !UI.draftDashboard.hidden.includes(x));
out.noTransform = rows().every((r) => !r.style.transform);
const first = order()[0]; document.querySelector('[role="dialog"] [data-action="dash-row:' + first + '"]').click(); document.querySelector('[data-action="dashboard:down:' + first + '"]').click();
out.menu = order();
return out;"""

    @unittest.skipUnless(CHROME.exists(), 'needs Chrome for layout')
    def test_the_customize_handle_drags_a_row_and_the_menu_moves_stay(self):
        for variant in ('&motion=reduced', '&motion=reduced&lang=ru', ''):
            (data,) = chrome_cases([('screen=overview' + variant, self.DRAG_OPEN, self.DRAG_MEASURE)])
            start = data['start']
            self.assertGreater(len(start), 4, data)
            moved = [start[1], start[2], start[0]] + start[3:]
            self.assertEqual(data['afterDown'], moved, 'dragging the first row below the third puts it third: ' + str(data))
            self.assertTrue(data['during'][0].startswith('translateY'), 'the dragged row follows the pointer: ' + str(data['during']))
            self.assertEqual(data['during'][1:4], ['translateY(-%spx)' % data['h'], 'translateY(-%spx)' % data['h'], ''], 'the rows that it passes move aside by one row: ' + str(data['during']))
            self.assertEqual(data['upTo'], [moved[3], moved[0], moved[1], moved[2]] + moved[4:], 'dragging the fourth row to the top puts it first')
            self.assertEqual(data['small'], data['upTo'], 'a drag of less than half a row changes nothing')
            self.assertEqual(data['draft'], data['upTo'], 'the draft holds the dragged order')
            self.assertTrue(data['noTransform'], 'no transform stays after the drop (motion=reduced settles at once)')
            self.assertEqual(data['menu'][:2], [data['upTo'][1], data['upTo'][0]], 'Move down from the row menu still works')

    # AS-19 (rest)
    CAP_STATES = [
        "S.screen='overview'; render()", "S.screen='overview'; hiddenAmounts=true; render()", "S.screen='overview'; UI.period.overview=1; render()",
        "S.screen='transactions'; hiddenAmounts=true; render()", "S.screen='capital'; render(); handleAction('valuation-basis', null); handleAction('capital-pick:2026-03-31', null)",
        "S.screen='capital'; render(); handleAction('valuation-basis', null); handleAction('capital-pick:2026-09-24', null)",
        "S.screen='capital'; render(); handleAction('capital-change', null)", "S.screen='overview'; render(); handleAction('ov-assets', null)",
        "S.screen='overview'; render(); handleAction('ov-liabilities', null)", "S.screen='overview'; render(); handleAction('overview-summary', null)",
        "S.screen='overview'; render(); handleAction('cash-list', null)", "S.screen='transactions'; render(); handleAction('record:coffee', null)",
        "S.screen='transactions'; S.detail='ro'; render(); handleAction('record:coffee', null)", "S.screen='planning'; render(); handleAction('agenda-expand', null)",
        "S.screen='analytics'; render()", "S.screen='analytics'; render(); handleAction('segment:Period:Week', null)", "S.screen='analytics'; render(); handleAction('analysis-comparison', null)",
        "S.screen='analytics'; render(); handleAction('places-page', null)",
    ]

    def test_every_dotted_caption_uses_the_wrap_safe_parts(self):
        out = self.assert_script("""
            const bad = [];
            for (const lang of ['en', 'ru']) for (const s of %s) {
              run("resetTransient(); hiddenAmounts=false; S.detail='rw'; S.lang='" + lang + "'; UI.page=null; UI.sheet=null; render()"); run(s);
              for (const root of ['#scroll', '[role="dialog"]']) { const r = q(root); if (!r) continue;
                for (const el of r.querySelectorAll('.cap')) if (/\u00b7/.test(el.textContent) && !/class="ci"/.test(el.innerHTML)) bad.push(lang + ' ' + s + ' => ' + el.textContent.replace(/\s+/g, ' ').slice(0, 60)); }
            }
            console.log(JSON.stringify(bad));
        """ % json.dumps(self.CAP_STATES))
        self.assertEqual(json.loads(out.strip().splitlines()[-1]), [])

    @unittest.skipUnless(CHROME.exists(), 'needs Chrome for line layout')
    def test_no_hand_written_caption_line_starts_or_ends_with_a_separator(self):
        measure = CAPTION_LINE_MEASURE.replace("document.getElementById('scroll').querySelectorAll('div.cap, .figs')", "document.querySelectorAll('#scroll div.cap, [role=\"dialog\"] div.cap, #scroll .figs')")
        cases = [('screen=overview', ''), ('screen=overview', "hiddenAmounts=true;render()"), ('screen=overview', "UI.period.overview=1;render()"), ('screen=transactions', "hiddenAmounts=true;render()"),
                 ('screen=capital', "handleAction('capital-pick:2026-03-31', null)"), ('screen=capital', "handleAction('capital-change', null)"), ('screen=overview', "handleAction('ov-assets', null)"),
                 ('screen=overview', "handleAction('overview-summary', null)"), ('screen=overview', "handleAction('cash-list', null)"), ('screen=transactions', "handleAction('record:coffee', null)"),
                 ('screen=planning', "handleAction('agenda-expand', null)"), ('screen=analytics', ''), ('screen=analytics', "handleAction('analysis-comparison', null)")]
        variants = ('&motion=reduced', '&motion=reduced&size=xxL&profile=compact', '&motion=reduced&lang=ru&size=xxL&profile=compact')
        probes = [(fragment + variant, setup) for fragment, setup in cases for variant in variants]
        seen = 0
        for (fragment, setup), lines in zip(probes, chrome_cases([(fragment, setup, measure) for fragment, setup in probes]), strict=True):
            for line in lines:
                seen += 1
                self.assertNotIn('\u00b7', line['firsts'], f'{fragment} {setup} {line}: a line starts with a separator')
                self.assertNotIn('\u00b7', line['lasts'], f'{fragment} {setup} {line}: a line ends with a separator')
        self.assertGreater(seen, len(probes), 'the probes found captions to measure')

    @unittest.skipUnless(CHROME.exists(), 'needs Chrome for line layout')
    def test_widget_captions_never_start_or_end_a_line_with_a_separator(self):
        measure = """
const out = [];
document.querySelectorAll('.wc, .sy-cap, .tn, .s').forEach((el) => {
  const box = el.getBoundingClientRect(), chars = [], walker = document.createTreeWalker(el, NodeFilter.SHOW_TEXT);
  for (let n = walker.nextNode(); n; n = walker.nextNode()) {
    const p = n.parentElement; if (p.closest('.vh') || getComputedStyle(p).visibility === 'hidden') continue;
    for (let i = 0; i < n.textContent.length; i++) {
      const ch = n.textContent[i]; if (/\\s/.test(ch) && ch !== '\\u00A0') continue;
      const r = document.createRange(); r.setStart(n, i); r.setEnd(n, i + 1); const b = r.getBoundingClientRect();
      const clipped = p.classList.contains('cs') && b.left < box.left + 0.8 * parseFloat(getComputedStyle(el).fontSize) - 0.5;
      if (b.width && !clipped) chars.push({ch, top: Math.round(b.top), left: b.left});
    }
  }
  const lines = {};
  chars.forEach((c) => { const k = Object.keys(lines).find((t) => Math.abs(t - c.top) < 6); (lines[k ?? c.top] ||= []).push(c); });
  const L = Object.values(lines).map((l) => l.sort((a, b) => a.left - b.left));
  const firsts = L.map((l) => l[0].ch).join(''), lasts = L.map((l) => l.at(-1).ch).join('');
  if (/\\u00b7/.test(firsts + lasts)) out.push({text: el.textContent.slice(0, 60), firsts, lasts});
});
return {count: document.querySelectorAll('.w').length, bad: out};"""
        for fragment in ('frame=1&stale=1', 'frame=1&stale=1&size=xxL', 'frame=1&stale=1&lang=ru', 'frame=1&stale=1&lang=ru&size=xxL', 'frame=1&stale=0&lang=ru&size=xxL&hidden=1', 'frame=1&stale=1&size=xxL&hidden=1'):
            data = render('widgets.html', fragment, measure)
            self.assertGreater(data['count'], 10, fragment)
            self.assertEqual(data['bad'], [], fragment)

    # currency control of the amount block
    @unittest.skipUnless(CHROME.exists(), 'needs Chrome for layout')
    def test_the_currency_control_of_the_amount_block_has_a_44_pt_target_with_the_same_visual_size(self):
        measure = """
const btn = document.querySelector('.amt-entry .field .cur'), box = btn.getBoundingClientRect(), after = getComputedStyle(btn, '::after');
return {w: box.width, h: box.height, position: after.position, aw: parseFloat(after.width), ah: parseFloat(after.height), bg: getComputedStyle(btn).backgroundColor, overflow: getComputedStyle(btn.parentElement).overflow};"""
        for fragment in ('view=calendar&add=filled&frame=1', 'view=calendar&add=empty&frame=1&lang=ru&size=xxL', 'view=calendar&add=form&frame=1&mode=dark'):
            data = render('upcoming-calendar.html', fragment, measure)
            self.assertEqual(data['position'], 'absolute', fragment)
            self.assertGreaterEqual(data['aw'], 44, f'{fragment}: the hit region is at least 44 pt wide: {data}')
            self.assertGreaterEqual(data['ah'], 44, f'{fragment}: and 44 pt high: {data}')
            self.assertLess(data['h'], 44, f'{fragment}: the control itself keeps its visual size: {data}')
            self.assertEqual(data['bg'], 'rgba(0, 0, 0, 0)', fragment)


if __name__ == "__main__":
    unittest.main()
