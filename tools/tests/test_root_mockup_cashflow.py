"""Over time draws the daily expense of the ledger and exposes exact values through public controls."""
import decimal
import json
import os
import pathlib
import subprocess
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
MOCKUP = pathlib.Path(os.environ.get('MOCKUP_PATH', ROOT / 'docs/design/mockups/root-screens.html'))
RUNTIME = ROOT / 'tools/tests/mockup_runtime.cjs'

# Shared by the scripts: move the native slider as a drag (input) or as a release or key press (change).
SCRUB = "const scrub = (day, type) => { const s = page.document.querySelector('.cash-scrub'); s.value = String(day); s.dispatchEvent({type, bubbles: true}); };"


def browser(script):
    source = f"const {{loadMockup}} = require({json.dumps(str(RUNTIME))}); const page = loadMockup({json.dumps(str(MOCKUP))}); page.run('render()'); {SCRUB} {script}"
    result = subprocess.run(['node', '-e', source], capture_output=True, text=True, timeout=20)
    if result.returncode:
        raise AssertionError(result.stderr + result.stdout)
    return json.loads(result.stdout)


def ledger_days(ledger):
    money = decimal.Decimal
    days = {}
    for r in ledger:
        v, day = money(r['amount']), int(r['date'][-2:])
        inc, exp = days.get(day, (money(0), money(0)))
        days[day] = (inc + v, exp) if v > 0 else (inc, exp - v)
    return days


class RootMockupCashflowTests(unittest.TestCase):
    def test_columns_are_the_daily_expense_on_one_zero_based_scale(self):
        data = browser("""
const svg = page.document.querySelector('.cash-svg');
const cols = svg.querySelectorAll('.cash-col').map(el => ({day:Number(el.dataset.day), y:Number(el.getAttribute('y')), h:Number(el.getAttribute('height'))}));
console.log(JSON.stringify({cols, dots:svg.querySelectorAll('.cash-inc').map(el => Number(el.dataset.day)), over:svg.querySelectorAll('.lbl.over').map(el => el.textContent), breaks:svg.querySelectorAll('.cash-break').length,
  g:page.run('(({base, top, hi}) => ({base, top, hi}))(cashModel().g)'), avg:page.run('cashAverageMinor()'), future:svg.querySelectorAll('.future').length,
  ledger:page.run('D.ledger'), readout:page.document.querySelector('.cash-readout').textContent, html:svg.innerHTML}));
""")
        days = ledger_days(data['ledger'])
        spend = {d: int(e * 100) for d, (_, e) in days.items() if e > 0}
        self.assertEqual(sorted(c['day'] for c in data['cols']), sorted(spend), 'one column for each day with recorded expense')
        self.assertEqual(data['dots'], sorted(d for d, (i, _) in days.items() if i > 0), 'income dots on 1 and 19 Sep')
        self.assertEqual(data['dots'], [1, 19])
        g = data['g']
        second = sorted(spend.values())[-2]
        self.assertEqual(second, 10750)
        self.assertGreaterEqual(g['hi'], second, 'the scale fits the next largest day')
        for c in data['cols']:
            value = spend[c['day']]
            if value > g['hi']:
                self.assertAlmostEqual(c['h'], g['base'] - g['top'], places=0, msg='a clipped column reaches the top')
            elif c['h'] > 3:
                self.assertAlmostEqual(c['h'], value / g['hi'] * (g['base'] - g['top']), delta=0.11)
        self.assertEqual(data['over'], ['€702'], 'the clipped rent column prints its amount')
        self.assertEqual(data['breaks'], 1)
        self.assertEqual(data['avg'], round(137822 / 24))
        self.assertEqual(data['future'], 6, 'the six days after today keep a stub')
        for label in ('Month to date · 1–24 Sep 2026 · EUR', 'Expense', '€1,378.22', 'Average per day', '€57.43', 'Income', '€3,410.00'):
            self.assertIn(label, data['readout'])
        self.assertNotIn('gradient', data['html'])

    def test_drag_release_clear_and_future_days_unavailable(self):
        data = browser("""
const rest = page.document.querySelector('.cash-readout').textContent;
scrub(17, 'input');
const s = page.document.querySelector('.cash-scrub');
const dragging = {readout:page.document.querySelector('.cash-readout').textContent, value:s.getAttribute('aria-valuetext'), card:!!page.document.querySelector('.cash-selected'), pick:page.document.querySelectorAll('.cash-pick').length};
scrub(17, 'change');
const released = {card:page.document.querySelector('.cash-selected').textContent, pick:page.document.querySelectorAll('.cash-pick').length, focus:page.document.activeElement.getAttribute('class'), cols:page.document.querySelectorAll('.cash-col').length};
page.document.querySelector('[data-action="cash-clear"]').click();
const cleared = {readout:page.document.querySelector('.cash-readout').textContent, card:!!page.document.querySelector('.cash-selected'), pick:page.document.querySelectorAll('.cash-pick').length, focus:page.document.activeElement.getAttribute('class')};
page.run("handleAction('cash-day:27', {})");
console.log(JSON.stringify({rest, dragging, released, cleared, max:page.document.querySelector('.cash-scrub').getAttribute('max'), after:page.run('UI.cashSelection'), hasPlannedPayment:page.run("D.upcoming.some(x => x.mo === 'Sep' && x.d >= 28)")}));
""")
        for label in ('Thu 17 Sep 2026 · EUR', '€107.50', '€0.00', 'Records1'):
            self.assertIn(label, data['dragging']['readout'])
        self.assertEqual(data['dragging']['value'], 'Thu 17 Sep: Expense €107.50, Income €0.00, records: 1')
        self.assertFalse(data['dragging']['card'], 'a drag moves the band in place; the card waits for the release')
        self.assertEqual(data['dragging']['pick'], 1)
        self.assertIn('Selected · Thu 17 Sep', data['released']['card'])
        self.assertIn('Source records: 1', data['released']['card'])
        self.assertEqual((data['released']['pick'], data['released']['cols']), (1, 18), 'the selection changes no column')
        self.assertEqual(data['released']['focus'], 'cash-scrub')
        self.assertEqual(data['cleared'], {'readout': data['rest'], 'card': False, 'pick': 0, 'focus': 'cash-scrub'})
        self.assertEqual(data['max'], '24', 'the slider stops at today')
        self.assertIsNone(data['after'], 'a future day cannot be selected')
        self.assertTrue(data['hasPlannedPayment'])

    def test_a_tap_or_enter_on_today_selects_it_from_rest(self):
        data = browser("""
const s = () => page.document.querySelector('.cash-scrub');
s().dispatchEvent({type: 'click', bubbles: true});
const tap = [page.run('UI.cashSelection'), !!page.document.querySelector('.cash-selected')];
page.document.querySelector('[data-action="cash-clear"]').click();
s().dispatchEvent({type: 'keydown', key: 'Enter', bubbles: true});
const enter = page.run('UI.cashSelection');
page.run("UI.cashSelection = 6; render()");
s().dispatchEvent({type: 'click', bubbles: true});
console.log(JSON.stringify({tap, enter, kept: page.run('UI.cashSelection')}));
""")
        self.assertEqual(data, {'tap': [24, True], 'enter': 24, 'kept': 6}, 'a click on a selected chart leaves the selection to the slider value')

    def test_the_scale_guards_its_edge_cases(self):
        data = browser("""
const g = (values) => page.run(`(({hi, ticks}) => ({hi, ticks}))(cashGeometry(400, 30, 24, [1], ${JSON.stringify(values)}, false))`);
console.log(JSON.stringify({lone: g([5000, 0, 0]), none: g([]), tie: g([900, 900, 10]), avg: g([100000, 2000, 2000, 2000, 2000, 2000, 2000, 2000, 2000, 2000, 2000])}));
""")
        self.assertGreaterEqual(data['lone']['hi'], 5000, 'a single expense day is not clipped against a zero day')
        self.assertEqual(data['none']['hi'], 100, 'an empty month keeps a scale of at least 1.00')
        self.assertEqual(data['tie']['hi'], 1000, 'a tie is not an outlier')
        self.assertGreaterEqual(data['avg']['hi'], round(120000 / 11), 'the average rule stays on the clipped scale')

    def test_selection_opens_the_exact_records_of_the_day(self):
        data = browser("""
scrub(24, 'change');
page.document.querySelector('[data-action="cash-operations"]').click();
const records = page.document.querySelector('[role="dialog"]').textContent;
const count = page.document.querySelectorAll('[role="dialog"] [data-action^="record:"]').length;
page.document.querySelector('[data-action="record:supermarket"]').click();
const detail = page.document.querySelector('[role="dialog"]').textContent;
page.run("UI.sheet = null; render()");
scrub(21, 'change');
console.log(JSON.stringify({records, count, detail, empty:page.document.querySelector('.cash-selected').textContent, emptyOps:!!page.document.querySelector('[data-action="cash-operations"]'), ledgerCount:page.run('D.ledger.length')}));
""")
        self.assertEqual(data['count'], 2)
        self.assertIn('Thu 24 Sep · Source records', data['records'])
        self.assertIn('€41.80', data['records'])
        self.assertNotIn('Salary', data['records'])
        self.assertIn('€38.20', data['detail'])
        self.assertIn('Source records: 0', data['empty'])
        self.assertFalse(data['emptyOps'], 'a day without records has no operations route')
        self.assertEqual(data['ledgerCount'], 23)

    def test_list_rows_and_the_slider_make_the_same_selection(self):
        data = browser("""
page.document.querySelector('[data-action="cash-list"]').click();
const list = page.document.querySelector('[role="dialog"]').textContent;
const rows = page.document.querySelectorAll('[role="dialog"] [data-action^="cash-day:"]').map(b => b.dataset.action);
page.document.querySelector('[role="dialog"] [data-action="cash-day:19"]').click();
const listSelection = page.document.querySelector('.cash-readout').textContent;
const listFocus = page.document.activeElement.getAttribute('class');
page.document.querySelector('[data-action="cash-clear"]').click();
scrub(19, 'change');
console.log(JSON.stringify({list, rows, listSelection, listFocus, slider:page.document.querySelector('.cash-readout').textContent, dialog:!!page.document.querySelector('[role="dialog"]')}));
""")
        self.assertEqual(len(data['rows']), 18, 'one row for each day with records')
        for text in ('Tue 1 Sep', 'Expense €702.00', 'Income €3,200.00', 'Sat 19 Sep', 'Income €210.00', 'The average expense per day is €57.43'):
            self.assertIn(text, data['list'])
        self.assertIn('25–30 Sep: unavailable', data['list'])
        self.assertIn('planned payments are outside this chart', data['list'])
        self.assertEqual(data['listSelection'], data['slider'])
        self.assertIn('Sat 19 Sep 2026', data['listSelection'])
        self.assertIn('€30.00', data['listSelection'])
        self.assertIn('€210.00', data['listSelection'])
        self.assertEqual(data['listFocus'], 'cash-scrub')
        self.assertFalse(data['dialog'])

    def test_hide_removes_columns_values_and_source_sheet(self):
        data = browser("""
scrub(6, 'change');
page.document.querySelector('[aria-label="Hide amounts"]').click();
const hidden = page.document.getElementById('scroll').innerHTML;
page.run("handleAction('cash-list', {})");
const list = page.document.querySelector('[role="dialog"]').innerHTML;
page.run("handleAction('cash-operations', {})");
const sources = page.document.querySelector('[role="dialog"]').innerHTML;
console.log(JSON.stringify({hidden, list, sources}));
""")
        self.assertIn('neutral chart tracks only', data['hidden'])
        self.assertEqual(data['hidden'].count('<line class="grid'), 3)
        self.assertEqual(data['hidden'].count('class="future"'), 6)
        for mark in ('cash-col', 'cash-avg', 'cash-inc', 'cash-scrub', 'class="lbl">€', 'lbl over'):
            self.assertNotIn(mark, data['hidden'])
        for route in data.values():
            self.assertNotRegex(route, r'€[\d]|\d+(?:[.,]\d+)?%|data-series=')
            self.assertIn('Amounts are hidden', route)

    def test_selection_preserves_scroll_and_large_text_scales_the_plot(self):
        data = browser("""
page.document.getElementById('scroll').scrollTop = 310;
page.run("handleAction('cash-day:1', {})");
const selectedScroll = page.document.getElementById('scroll').scrollTop;
page.document.querySelector('[data-act="size:xxL"]').click();
require('node:assert').ok(page.document.querySelector('.app').classList.contains('xl'), 'Larger text must be active');
console.log(JSON.stringify({selectedScroll, readout:page.document.querySelector('.cash-readout').textContent, box:page.document.querySelector('.cash-svg').getAttribute('viewBox'), source:page.source}));
""")
        self.assertEqual(data['selectedScroll'], 310)
        self.assertIn('Tue 1 Sep 2026 · EUR', data['readout'])
        self.assertIn('€3,200.00', data['readout'])
        self.assertEqual(data['box'], '0 0 400 196', 'larger text gets a taller plot for its labels')
        self.assertIn('.app.xl .cash-readout', data['source'])

    def test_hidden_tracks_respect_cashflow_mode_and_customize_visibility(self):
        data = browser("""
page.document.querySelector('[aria-label="Hide amounts"]').click();
const tracks = page.document.querySelectorAll('.cash-svg .future').length;
page.run("UI.hiddenBlocks=['cashflow']; render()");
const hiddenBlockTracks = page.document.querySelectorAll('.cash-svg').length;
page.run("UI.hiddenBlocks=[]; UI.flow='Flow'; render()");
console.log(JSON.stringify({tracks, hiddenBlockTracks, flowTracks:page.document.querySelectorAll('.cash-svg').length}));
""")
        self.assertEqual(data['tracks'], 6)
        self.assertEqual(data['hiddenBlockTracks'], 0)
        self.assertEqual(data['flowTracks'], 0)

    def test_flow_roundtrip_preserves_selection_and_month_ledger(self):
        data = browser("""
page.run("handleAction('cash-day:6', {})");
const before = page.document.querySelector('.cash-readout').textContent;
page.document.querySelector('[data-action="segment:Cash flow view:Flow"]').click();
const diagram = page.document.getElementById('scroll').textContent;
page.document.querySelector('[data-action="flow-list"]').click();
const flow = diagram + ' ' + page.document.querySelector('[role="dialog"]').textContent;
page.document.querySelector('[data-action="close"]')?.click();
page.document.querySelector('[data-action="segment:Cash flow view:Over time"]').click();
console.log(JSON.stringify({before, after:page.document.querySelector('.cash-readout').textContent, value:page.document.querySelector('.cash-scrub').getAttribute('value'), flow, count:page.run('D.ledger.length'), income:page.run('D.income'), expense:page.run('D.expense')}));
""")
        self.assertEqual(data['before'], data['after'])
        self.assertEqual(data['value'], '6')
        self.assertIn('€31.45', data['before'])
        self.assertIn('Pooled income', data['flow'])
        self.assertIn('Records do not link an income source', data['flow'])
        self.assertEqual(data['count'], 23)
        self.assertEqual(decimal.Decimal(str(data['income'])), decimal.Decimal('3410.00'))
        self.assertEqual(decimal.Decimal(str(data['expense'])), decimal.Decimal('1378.22'))

    def test_russian_copy_reads_the_same_values(self):
        data = browser("""
page.run("S.lang = 'ru'; render()");
const rest = page.document.querySelector('.cash-readout').textContent;
scrub(17, 'change');
console.log(JSON.stringify({rest, readout:page.document.querySelector('.cash-readout').textContent, label:page.document.querySelector('.cash-scrub').getAttribute('aria-label'), axis:page.document.querySelector('.cash-svg').innerHTML}));
""")
        norm = lambda t: t.replace(' ', ' ').replace(' ', ' ')
        self.assertIn('С начала месяца · 1–24 сент. 2026 · EUR', norm(data['rest']))
        self.assertIn('57,43 €', norm(data['rest']))
        self.assertIn('107,50 €', norm(data['readout']))
        self.assertEqual(data['label'], 'День')
        self.assertIn('сред.', data['axis'])


if __name__ == '__main__':
    unittest.main()
