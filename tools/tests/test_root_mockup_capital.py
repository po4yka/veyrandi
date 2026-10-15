"""Capital history shows the exact dates and values of covered snapshots."""
import json
import os
import pathlib
import subprocess
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
MOCKUP = pathlib.Path(os.environ.get('MOCKUP_PATH', ROOT / 'docs/design/mockups/root-screens.html'))
RUNTIME = ROOT / 'tools/tests/mockup_runtime.cjs'


def browser(script):
    source = f"const {{loadMockup}} = require({json.dumps(str(RUNTIME))}); const page = loadMockup({json.dumps(str(MOCKUP))}); page.run(\"S.screen = 'capital'; render()\"); {script}"
    result = subprocess.run(['node', '-e', source], capture_output=True, text=True, timeout=20)
    if result.returncode:
        raise AssertionError(result.stderr + result.stdout)
    return json.loads(result.stdout)


class RootMockupCapitalTests(unittest.TestCase):
    def test_history_names_exact_dates_and_distinguishes_current_snapshot(self):
        data = browser("""
const root = page.document.getElementById('scroll');
console.log(JSON.stringify({text:root.textContent, marks:[...root.querySelectorAll('svg.line [role="button"]')].map(x => x.getAttribute('aria-label')), points:[...root.querySelectorAll('[data-snapshot-date]')].map(x => ({date:x.dataset.snapshotDate, kind:x.dataset.snapshotKind}))}));
""")
        self.assertNotIn('Net worth at month end', data['text'])
        for date in ('31 Mar', '24 Sep'):
            self.assertIn(date, data['text'])
        self.assertEqual(data['marks'], [
            '31 Mar 2026 · €6,950.00 · Completed month end', '30 Apr 2026 · €7,480.00 · Completed month end', '31 May 2026 · €7,990.00 · Completed month end',
            '30 Jun 2026 · €8,420.00 · Completed month end', '31 Jul 2026 · €8,760.00 · Completed month end', '31 Aug 2026 · €8,983.22 · Completed month end',
            '24 Sep 2026 · €11,059.00 · Current period · estimate'])
        self.assertIn('Month-end snapshots', data['text'])
        self.assertIn('current snapshot as of 24 Sep 2026', data['text'])
        self.assertEqual(data['points'], [
            {'date': '2026-03-31', 'kind': 'month-end'},
            {'date': '2026-04-30', 'kind': 'month-end'},
            {'date': '2026-05-31', 'kind': 'month-end'},
            {'date': '2026-06-30', 'kind': 'month-end'},
            {'date': '2026-07-31', 'kind': 'month-end'},
            {'date': '2026-08-31', 'kind': 'month-end'},
            {'date': '2026-09-24', 'kind': 'current'},
        ])

    def test_ranges_offer_covered_snapshots_only_and_update_plot(self):
        data = browser("""
const buttons = [...page.document.querySelectorAll('[data-action^="capital-range:"]')];
const choices = buttons.map(x => x.textContent);
page.document.querySelector('[data-action="capital-range:recent"]').click();
const dates = [...page.document.querySelectorAll('[data-snapshot-date]')].map(x => x.dataset.snapshotDate);
const selected = page.document.querySelector('[data-action="capital-range:recent"]').getAttribute('aria-pressed');
page.document.querySelector('[data-action="capital-range:all"]').click();
console.log(JSON.stringify({choices, dates, selected, restored:page.document.querySelectorAll('[data-snapshot-date]').length, text:page.document.querySelector('.capital-history').textContent}));
""")
        self.assertEqual(data['choices'], ['3M', 'All'])
        self.assertEqual(data['dates'], ['2026-06-30', '2026-07-31', '2026-08-31', '2026-09-24'])
        self.assertEqual(data['selected'], 'true')
        self.assertEqual(data['restored'], 7)
        self.assertIn('31 Mar–24 Sep 2026', data['text'])

    def test_snapshots_list_exposes_exact_values_and_read_only_details(self):
        data = browser("""
page.document.querySelector('[data-action="capital-snapshots"]').click();
const list = page.document.querySelector('[role="dialog"]').textContent;
const routes = [...page.document.querySelectorAll('[data-action^="capital-snapshot:"]')].map(x => x.dataset.action);
page.document.querySelector('[data-action="capital-snapshot:2026-09-24"]').click();
console.log(JSON.stringify({list, routes, detail:page.document.querySelector('[role="dialog"]').textContent, count:page.run('D.ledger.length')}));
""")
        for value in ('31 Mar 2026', '€6,950.00', '30 Apr 2026', '€7,480.00', '31 May 2026', '€7,990.00', '30 Jun 2026', '€8,420.00', '31 Jul 2026', '€8,760.00', '31 Aug 2026', '€8,983.22', '24 Sep 2026', '€11,059.00'):
            self.assertIn(value, data['list'])
        self.assertEqual(data['routes'], ['capital-snapshot:2026-03-31', 'capital-snapshot:2026-04-30', 'capital-snapshot:2026-05-31', 'capital-snapshot:2026-06-30', 'capital-snapshot:2026-07-31', 'capital-snapshot:2026-08-31', 'capital-snapshot:2026-09-24'])
        for text in ('24 Sep 2026', '€11,059.00', 'Current period', 'Assets', '€12,979.00', 'Liabilities', '€1,920.00'):
            self.assertIn(text, data['detail'])
        self.assertEqual(data['count'], 23)

    def test_privacy_does_not_expose_snapshot_values_or_derived_trend(self):
        data = browser("""
page.run('hiddenAmounts = true; render()');
const root = page.document.getElementById('scroll');
page.run("handleAction('capital-snapshots', {dataset:{}})");
console.log(JSON.stringify({root:root.innerHTML, detail:page.document.querySelector('[role="dialog"]').textContent}));
""")
        self.assertNotIn('data-snapshot-date', data['root'])
        for value in ('8,420', '8,760', '8,983', '11,059', 'grew by', 'capital-range:'):
            self.assertNotIn(value, data['root'])
            self.assertNotIn(value, data['detail'])
        self.assertIn('Amounts are hidden', data['detail'])

    def test_chart_fits_the_data_on_a_date_scale_with_value_labels(self):
        data = browser("""
const html = page.document.getElementById('scroll').innerHTML;
const labels = (html.match(/<text[^>]*class="lbl(?: cur)?">([^<]*)<\\/text>/g) || []).map(x => x.replace(/<[^>]+>/g, ''));
const marks = [...page.document.querySelectorAll('[data-snapshot-date]')].map(x => ({date:x.dataset.snapshotDate, x:Number(x.getAttribute('cx')), y:Number(x.getAttribute('cy'))}));
const paths = [...page.document.querySelectorAll('.capital-history path[data-series="net-worth"]')].map(x => x.getAttribute('stroke'));
const layers = [...page.document.querySelectorAll('.capital-history path')].map(x => x.dataset.series);
const deltas = (html.match(/<text[^>]*class="lbl delta(?: neg)?">([^<]*)<\\/text>/g) || []).map(x => x.replace(/<[^>]+>/g, ''));
console.log(JSON.stringify({labels, marks, paths, layers, deltas, title:page.document.querySelector('.capital-history .ctitle').textContent, range:page.document.querySelector('.capital-history .rline').textContent}));
""")
        self.assertEqual(data['labels'][:5], ['€6k', '€8k', '€10k', '€12k', '€14k'])
        self.assertEqual(data['labels'][5:], ['Assets', '31 Mar', '31 May', '31 Jul', '24 Sep'])  # the band is named by the legend only (critic, Capital chart)
        self.assertEqual(data['layers'], ['liabilities', 'assets', 'net-worth', 'net-worth'])
        self.assertEqual(data['deltas'], ['+€530', '+€510', '+€430', '+€340', '+€223', '+€2,076 so far'])  # the open month says so
        self.assertEqual(data['title'], 'Net worth history')
        self.assertEqual(data['range'], '31 Mar–24 Sep 2026 · +€4,109.00')
        xs = [m['x'] for m in data['marks']]
        self.assertEqual(xs, sorted(xs))
        # 24 Sep sits inside September, not a full month after 31 Aug
        self.assertLess(xs[6] - xs[5], xs[5] - xs[4])
        # a data-fit domain: the lowest point sits in the lower part of the plot, the highest near the top
        self.assertGreater(data['marks'][0]['y'], 90)
        self.assertLess(data['marks'][6]['y'], 60)
        self.assertEqual(data['paths'], ['var(--lead-ink2)', 'var(--tint)'])

    def test_selecting_a_mark_opens_its_snapshot_and_keeps_a_rule(self):
        data = browser("""
const mark = page.document.querySelector('[data-action="capital-pick:2026-08-31"]');
mark.click();
const detail = page.document.querySelector('[role="dialog"]').textContent;
page.run('closeSheet()');
const pressed = page.document.querySelector('[data-action="capital-pick:2026-08-31"]').getAttribute('aria-pressed');
const readout = page.document.querySelector('.capital-history .rline').textContent;
const lines = page.document.querySelectorAll('.capital-history line').length;
page.document.querySelector('[data-action="capital-range:recent"]').click();
console.log(JSON.stringify({role:mark.getAttribute('role'), label:mark.getAttribute('aria-label'), detail, pressed, readout, lines, cleared:page.run('UI.capitalPick')}));
""")
        self.assertEqual(data['role'], 'button')
        self.assertEqual(data['label'], '31 Aug 2026 · €8,983.22 · Completed month end')
        for text in ('31 Aug 2026', '€8,983.22', 'Assets', '€10,903.22', 'Liabilities', '€1,920.00'):
            self.assertIn(text, data['detail'])
        self.assertEqual(data['pressed'], 'true')
        self.assertEqual(data['readout'], '31 Aug 2026 · €8,983.22 · +€223.22 since 31 Jul')
        self.assertEqual(data['lines'], 6)
        self.assertIsNone(data['cleared'])

    def test_hidden_mode_keeps_tracks_dates_and_sections_without_values(self):
        data = browser("""
page.run('hiddenAmounts = true; render()');
const root = page.document.getElementById('scroll');
console.log(JSON.stringify({html:root.innerHTML, text:root.textContent, sections:page.document.querySelectorAll('.sec .sh').map(x => x.textContent)}));
""")
        self.assertIn('class="line quiet"', data['html'])
        self.assertNotIn('class="line"', data['html'])
        self.assertNotIn('<path', data['html'].split('class="line quiet"')[1].split('</svg>')[0])
        for text in ('As of 24 Sep', 'Amounts are hidden, so the net worth as of 24 Sep is not shown.', '31 Mar', '24 Sep'):
            self.assertIn(text, data['text'])
        self.assertEqual(data['sections'], ['Accounts', 'Investments', 'Debts'])
        self.assertNotIn('6 left', data['text'])
        self.assertNotIn('Net worth history', data['text'])

    def test_rows_keep_native_units_and_the_sentence_names_its_state(self):
        data = browser("""
const cash = page.document.querySelector('[data-title="Cash"]');
const sent = () => page.document.querySelector('.sent').textContent.replace(/\s+/g, ' ');
const normal = sent();
const total = page.document.querySelector('.sec .sh').textContent;
page.document.querySelector('[data-act="scenario:negative"]').click();
const negative = sent();
page.document.querySelector('[data-act="scenario:missing-rate"]').click();
const missing = page.document.querySelector('.sent');
console.log(JSON.stringify({amount:cash.dataset.value, route:cash.dataset.action, total, normal, negative, missing:missing.textContent, missingAction:missing.dataset.action, resolve:page.document.querySelector('.lead .actbtn').textContent}));
""")
        self.assertEqual(data['amount'], '€140.00 + ₾50.00 · ≈\u00a0€157.50')
        self.assertEqual(data['route'], 'account-page:Cash')
        self.assertEqual(data['total'], 'Accounts≈\u00a0€11,855.00')
        self.assertEqual(data['normal'], 'Your net worth grew by ≈ €2,075.78 since 31 Aug: ≈ +€2,031.78 from cash flow and +€44.00 from valuation. Everyday grew the most.')
        self.assertEqual(data['negative'], 'Your net worth fell by ≈ €1,334.22 since 31 Aug: ≈ −€1,378.22 from cash flow and +€44.00 from valuation. Global equity index fund grew the most.')
        self.assertEqual(data['missing'], 'Your net worth is incomplete: a current GEL rate is unavailable.')
        self.assertEqual(data['missingAction'], 'valuation-basis')
        self.assertEqual(data['resolve'], 'Add rate')


if __name__ == '__main__':
    unittest.main()
