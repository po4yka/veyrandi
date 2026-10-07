"""Capital history shows the exact dates and values of covered snapshots."""
import json
import os
import pathlib
import subprocess
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
MOCKUP = pathlib.Path(os.environ.get('MOCKUP_PATH', ROOT / 'docs/design/mockups/root-screens-v2.html'))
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
console.log(JSON.stringify({text:root.textContent, points:[...root.querySelectorAll('[data-snapshot-date]')].map(x => ({date:x.dataset.snapshotDate, kind:x.dataset.snapshotKind}))}));
""")
        self.assertNotIn('Net worth at month end', data['text'])
        for date in ('30 Jun', '31 Jul', '31 Aug', '24 Sep'):
            self.assertIn(date, data['text'])
        self.assertIn('Month-end snapshots', data['text'])
        self.assertIn('current snapshot as of 24 Sep 2026', data['text'])
        self.assertEqual(data['points'], [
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
        self.assertEqual(data['choices'], ['Jul–Sep', 'All'])
        self.assertEqual(data['dates'], ['2026-07-31', '2026-08-31', '2026-09-24'])
        self.assertEqual(data['selected'], 'true')
        self.assertEqual(data['restored'], 4)
        self.assertIn('30 Jun–24 Sep 2026', data['text'])

    def test_snapshots_list_exposes_exact_values_and_read_only_details(self):
        data = browser("""
page.document.querySelector('[data-action="capital-snapshots"]').click();
const list = page.document.querySelector('[role="dialog"]').textContent;
const routes = [...page.document.querySelectorAll('[data-action^="capital-snapshot:"]')].map(x => x.dataset.action);
page.document.querySelector('[data-action="capital-snapshot:2026-09-24"]').click();
console.log(JSON.stringify({list, routes, detail:page.document.querySelector('[role="dialog"]').textContent, count:page.run('D.ledger.length')}));
""")
        for value in ('30 Jun 2026', '€8,420.00', '31 Jul 2026', '€8,760.00', '31 Aug 2026', '€8,983.22', '24 Sep 2026', '€11,059.00'):
            self.assertIn(value, data['list'])
        self.assertEqual(data['routes'], ['capital-snapshot:2026-06-30', 'capital-snapshot:2026-07-31', 'capital-snapshot:2026-08-31', 'capital-snapshot:2026-09-24'])
        for text in ('24 Sep 2026', '€11,059.00', 'Current period', 'Synthetic', 'read-only'):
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


if __name__ == '__main__':
    unittest.main()
