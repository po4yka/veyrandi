"""Paired cash-flow columns expose exact ledger values through public controls."""
import decimal
import json
import os
import pathlib
import subprocess
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
MOCKUP = pathlib.Path(os.environ.get('MOCKUP_PATH', ROOT / 'docs/design/mockups/root-screens.html'))
RUNTIME = ROOT / 'tools/tests/mockup_runtime.cjs'


def browser(script):
    source = f"const {{loadMockup}} = require({json.dumps(str(RUNTIME))}); const page = loadMockup({json.dumps(str(MOCKUP))}); page.run('render()'); {script}"
    result = subprocess.run(['node', '-e', source], capture_output=True, text=True, timeout=20)
    if result.returncode:
        raise AssertionError(result.stderr + result.stdout)
    return json.loads(result.stdout)


class RootMockupCashflowTests(unittest.TestCase):
    def test_columns_use_both_series_on_one_zero_based_scale(self):
        data = browser("""
const marks = [...page.document.querySelectorAll('.cash-columns .tr i')].map(el => ({series:el.dataset.series, week:el.dataset.week, style:el.getAttribute('style')}));
console.log(JSON.stringify({marks, ledger:page.run('D.ledger'), html:page.document.getElementById('scroll').innerHTML}));
""")
        self.assertTrue(data['marks'], 'Income and Expense need scaled column marks')
        money = decimal.Decimal
        weeks = [(1, 6), (7, 13), (14, 20), (21, 24)]
        expected = []
        for start, end in weeks:
            amounts = [money(r['amount']) for r in data['ledger'] if start <= int(r['date'][-2:]) <= end]
            expected.append((sum((v for v in amounts if v > 0), money(0)), -sum((v for v in amounts if v < 0), money(0))))
        self.assertEqual(expected[0][0], money('3200.00'))
        self.assertEqual(expected[2][0], money('210.00'))
        self.assertEqual(expected[3][1], money('137.97'))
        maximum = max(v for pair in expected for v in pair)
        heights = {(int(m['week']), m['series']): float(m['style'].split(':')[1].rstrip('%')) for m in data['marks']}
        for i, pair in enumerate(expected):
            for series, value in zip(('income', 'expense'), pair):
                if value:
                    self.assertAlmostEqual(heights[i, series], float(value / maximum * 100), places=5)
        self.assertGreater(heights[0, 'income'], heights[2, 'income'])
        self.assertNotIn('class="ev"', data['html'])

    def test_select_clear_and_future_unavailable(self):
        data = browser("""
const assert = require('node:assert');
const before = page.document.querySelector('.cash-readout'); assert.ok(before, 'Readout must reserve a slot above the plot');
const caption = before.textContent;
page.document.querySelector('[data-action="cash-week:3"]').click();
const readout = page.document.querySelector('.cash-readout').textContent;
const selected = page.document.querySelector('[data-action="cash-week:3"]').getAttribute('aria-pressed');
const future = page.document.querySelector('[data-action="cash-week:4"]');
const unavailable = {disabled:future.disabled, label:future.getAttribute('aria-label'), hasPlannedPayment:page.run("D.upcoming.some(x => x.mo === 'Sep' && x.d >= 28)")};
future.click(); const unchanged = readout === page.document.querySelector('.cash-readout').textContent;
page.document.querySelector('[data-action="cash-clear"]').click();
console.log(JSON.stringify({caption, readout, selected, unavailable, unchanged, cleared:page.document.querySelector('.cash-readout').textContent}));
""")
        self.assertIn('Select a week', data['caption'])
        for label in ('21–24 Sep', 'Income', '€0.00', 'Expense', '€137.97', 'Difference', '−€137.97'):
            self.assertIn(label, data['readout'])
        self.assertEqual(data['selected'], 'true')
        self.assertTrue(data['unavailable']['disabled'])
        self.assertIn('unavailable', data['unavailable']['label'])
        self.assertNotIn('€0', data['unavailable']['label'])
        self.assertTrue(data['unavailable']['hasPlannedPayment'])
        self.assertIn('planned payments are outside this chart', data['unavailable']['label'])
        self.assertNotIn('no recorded or planned values', data['unavailable']['label'])
        self.assertTrue(data['unchanged'])
        self.assertEqual(data['caption'], data['cleared'])

    def test_selection_opens_exact_source_records(self):
        data = browser("""
page.document.querySelector('[data-action="cash-week:3"]').click();
page.document.querySelector('[data-action="cash-operations"]').click();
const records = page.document.querySelector('[role="dialog"]').textContent;
const count = page.document.querySelectorAll('[role="dialog"] [data-action^="record:"]').length;
page.document.querySelector('[data-action="record:supermarket"]').click();
console.log(JSON.stringify({records, count, detail:page.document.querySelector('[role="dialog"]').textContent, ledgerCount:page.run('D.ledger.length')}));
""")
        self.assertEqual(data['count'], 6)
        self.assertIn('€137.97', data['records'])
        self.assertIn('Supermarket', data['records'])
        self.assertNotIn('Salary', data['records'])
        self.assertIn('€38.20', data['detail'])
        self.assertEqual(data['ledgerCount'], 23)

    def test_list_and_chips_make_same_selection_with_exact_week_values(self):
        data = browser("""
page.document.querySelector('[data-action="cash-list"]').click();
const list = page.document.querySelector('[role="dialog"]').textContent;
page.document.querySelector('[role="dialog"] [data-action="cash-week:2"]').click();
const listSelection = page.document.querySelector('.cash-readout').textContent;
const listFocus = page.document.activeElement.dataset.action;
page.document.querySelector('[data-action="cash-clear"]').click();
const clearFocus = page.document.activeElement.dataset.action;
page.document.querySelector('.cash-chips [data-action="cash-week:2"]').click();
console.log(JSON.stringify({list, listSelection, listFocus, clearFocus, chipSelection:page.document.querySelector('.cash-readout').textContent}));
""")
        for amount in ('€3,200.00', '€826.65', '€210.00', '€227.98', '€137.97'):
            self.assertIn(amount, data['list'])
        self.assertIn('28–30 Sep', data['list'])
        self.assertIn('unavailable', data['list'])
        self.assertEqual(data['listSelection'], data['chipSelection'])
        self.assertEqual(data['listFocus'], 'cash-week:2')
        self.assertEqual(data['clearFocus'], 'cash-week:2')
        self.assertIn('14–20 Sep', data['listSelection'])
        self.assertIn('−€17.98', data['listSelection'])

    def test_hide_removes_marks_values_and_source_sheet(self):
        data = browser("""
page.document.querySelector('[data-action="cash-week:0"]').click();
page.document.querySelector('[aria-label="Hide amounts"]').click();
const hidden = page.document.getElementById('scroll').innerHTML;
page.run("handleAction('cash-list', {})");
const list = page.document.querySelector('[role="dialog"]').innerHTML;
page.run("handleAction('cash-operations', {})");
const sources = page.document.querySelector('[role="dialog"]').innerHTML;
console.log(JSON.stringify({hidden, list, sources}));
""")
        self.assertIn('neutral chart tracks only', data['hidden'])
        self.assertEqual(data['hidden'].count('class="tr"'), 10)
        for route in data.values():
            self.assertNotRegex(route, r'€[\d]|\d+(?:[.,]\d+)?%|data-series=')
            self.assertIn('Amounts are hidden', route)

    def test_selection_preserves_scroll_and_large_text_has_reserved_readout(self):
        data = browser("""
page.document.getElementById('scroll').scrollTop = 310;
page.document.querySelector('[data-action="cash-week:0"]').click();
const selectedScroll = page.document.getElementById('scroll').scrollTop;
page.document.querySelector('[data-act="size:xxL"]').click();
require('node:assert').ok(page.document.querySelector('.app').classList.contains('xl'), 'Larger text must be active');
const readout = page.document.querySelector('.cash-readout').textContent;
console.log(JSON.stringify({selectedScroll, readout, source:page.source}));
""")
        self.assertEqual(data['selectedScroll'], 310)
        self.assertIn('€3,200.00', data['readout'])
        self.assertIn('.app.xl .cash-readout', data['source'])
        self.assertNotIn("['income-marker'", data['source'])

    def test_hidden_tracks_respect_cashflow_mode_and_customize_visibility(self):
        data = browser("""
page.document.querySelector('[aria-label="Hide amounts"]').click();
const tracks = page.document.querySelectorAll('.cash-columns .tr').length;
page.run("UI.hiddenBlocks=['cashflow']; render()");
const hiddenBlockTracks = page.document.querySelectorAll('.cash-columns .tr').length;
page.run("UI.hiddenBlocks=[]; UI.flow='Flow'; render()");
console.log(JSON.stringify({tracks, hiddenBlockTracks, flowTracks:page.document.querySelectorAll('.cash-columns .tr').length}));
""")
        self.assertEqual(data['tracks'], 10)
        self.assertEqual(data['hiddenBlockTracks'], 0)
        self.assertEqual(data['flowTracks'], 0)

    def test_flow_roundtrip_preserves_selection_and_month_ledger(self):
        data = browser("""
page.document.querySelector('[data-action="cash-week:0"]').click();
const before = page.document.querySelector('.cash-readout').textContent;
page.document.querySelector('[data-action="segment:Cash flow view:Flow"]').click();
const diagram = page.document.getElementById('scroll').textContent;
page.document.querySelector('[data-action="flow-list"]').click();
const flow = diagram + ' ' + page.document.querySelector('[role="dialog"]').textContent;
page.document.querySelector('[data-action="close"]')?.click();
page.document.querySelector('[data-action="segment:Cash flow view:Over time"]').click();
const future = page.document.querySelector('.cash-columns [data-action="cash-week:4"]').innerHTML;
console.log(JSON.stringify({before, after:page.document.querySelector('.cash-readout').textContent, flow, future, count:page.run('D.ledger.length'), income:page.run('D.income'), expense:page.run('D.expense')}));
""")
        self.assertEqual(data['before'], data['after'])
        self.assertIn('€2,373.35', data['before'])
        self.assertIn('Pooled income', data['flow'])
        self.assertIn('Records do not link an income source', data['flow'])
        self.assertEqual(data['future'].count('class="tr"'), 2)
        self.assertNotIn('<i', data['future'])
        self.assertEqual(data['count'], 23)
        self.assertEqual(decimal.Decimal(str(data['income'])), decimal.Decimal('3410.00'))
        self.assertEqual(decimal.Decimal(str(data['expense'])), decimal.Decimal('1378.22'))


if __name__ == '__main__':
    unittest.main()
