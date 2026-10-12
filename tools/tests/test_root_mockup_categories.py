"""Category strips expose the complete exact ledger breakdown and scoped sources."""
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


class RootMockupCategoryTests(unittest.TestCase):
    def test_overview_strip_and_rows_share_one_grouping_and_amounts_stay_exact(self):
        data = browser("""
const chart = page.document.querySelector('#category-chart-overview');
const list = page.document.querySelector('#category-values-overview');
const other = list ? [...list.querySelectorAll('[data-action="flow-other"]')].map(x => x.textContent) : [];
console.log(JSON.stringify({ledger:page.run('D.ledger'), chart:chart?.getAttribute('aria-describedby'), list:list?.textContent,
  rows:list ? list.querySelectorAll('[data-action^="category-page:"]').map(x => ({action:x.dataset.action,text:x.textContent})) : [], other,
  segments:chart?.querySelectorAll('.strip i').length}));
""")
        self.assertEqual(data['chart'], 'category-values-overview')
        money = decimal.Decimal
        amounts = {}
        for record in data['ledger']:
            value = money(record['amount'])
            if value < 0:
                amounts[record['category']] = amounts.get(record['category'], money(0)) - value
        total = sum(amounts.values())
        self.assertEqual(total, money('1378.22'))
        ranked = sorted(amounts, key=lambda c: -amounts[c])
        # the four largest categories and one Other group; the strip groups the same way
        self.assertEqual(data['segments'], 5)
        self.assertEqual([row['action'].rsplit(':', 1)[1] for row in data['rows']], ranked[:4])
        for row in data['rows']:
            category = row['action'].rsplit(':', 1)[1]
            self.assertIn(f"€{amounts[category]:,.2f}", row['text'])
            self.assertIn(f"{amounts[category] / total * 100:.2f}%", row['text'])
            self.assertNotIn('of recorded expense', row['text'])
        rest = sum(amounts[c] for c in ranked[4:])
        self.assertEqual(len(data['other']), 1)
        self.assertIn('Other', data['other'][0])
        self.assertIn('3 smaller categories', data['other'][0])
        self.assertIn(f"€{rest:,.2f}", data['other'][0])
        self.assertIn(f"{rest / total * 100:.2f}%", data['other'][0])
        self.assertIn('1–24 Sep 2026', data['list'])
        self.assertIn('All accounts', data['list'])
        self.assertIn('€1,378.22', data['list'])
        self.assertIn('rounded to two decimals', data['list'])

    def test_analytics_week_list_and_source_records_use_selected_range(self):
        data = browser("""
page.run("S.screen='analytics'; UI.range='Week'; render()");
const list = page.document.querySelector('#category-values-analytics');
const before = list?.textContent;
const rows = list ? list.querySelectorAll('[data-action^="category-page:"]').map(x => x.dataset.action) : [];
require('node:assert').ok(list, 'Analytics needs a full category equivalent');
page.document.querySelector('[data-action="category-page:groceries"]').click();
console.log(JSON.stringify({before,rows,opened:page.run('UI.page'),dialog:page.document.getElementById('scroll').textContent,
  records:page.document.getElementById('scroll').querySelectorAll('[data-action^="record:"]').map(x => x.dataset.action)}));
""")
        self.assertEqual(len(data['rows']), 4)
        self.assertIn('21–24 Sep', data['before'])
        self.assertIn('€137.97', data['before'])
        self.assertEqual(data['opened'], 'category:groceries')
        self.assertEqual(data['records'], ['record:supermarket', 'record:market'])
        self.assertIn('Groceries', data['dialog'])
        self.assertIn('€90.95', data['dialog'])
        self.assertNotIn('€243.10', data['dialog'])
        self.assertNotIn('Rent', data['dialog'])

    def test_previous_analytics_week_has_independent_amounts_and_sources(self):
        data = browser("""
page.run("S.screen='analytics'; UI.range='Week'; UI.period.analytics=-1; render()");
const list = page.document.querySelector('#category-values-analytics');
require('node:assert').ok(list, 'Covered previous week needs a category equivalent');
const text = list.textContent;
page.document.querySelector('[data-action="category-page:eating"]').click();
console.log(JSON.stringify({text,opened:page.run('UI.page'),records:page.document.getElementById('scroll').querySelectorAll('[data-action^="record:"]').map(x=>x.dataset.action),dialog:page.document.getElementById('scroll').textContent}));
""")
        self.assertIn('14–20 Sep 2026', data['text'])
        self.assertIn('€227.98', data['text'])
        self.assertIn('47.15%', data['text'])
        self.assertEqual(data['opened'], 'category:eating')
        self.assertEqual(data['records'], ['record:dinner-17'])
        self.assertIn('Eating out', data['dialog'])
        self.assertIn('€107.50', data['dialog'])

    def test_categories_header_opens_same_complete_breakdown(self):
        data = browser("""
page.document.querySelector('[data-action="section:Categories"]').click();
console.log(JSON.stringify({dialog:page.document.getElementById('scroll').textContent,  /* the header pushes the list page (owner decision 2026-10-12) */
 rows:page.document.getElementById('scroll').querySelectorAll('[data-action^="category-page:"]').length}));
""")
        self.assertEqual(data['rows'], 7)
        self.assertIn('3.48%', data['dialog'])
        self.assertIn('€26.50', data['dialog'])

    def test_privacy_hides_category_equivalents_and_source_values(self):
        data = browser("""
page.document.querySelector('[aria-label="Hide amounts"]').click();
const hidden = page.document.getElementById('scroll').innerHTML;
page.run("handleAction('category-records:overview:housing', {})");
const overviewSource = page.document.querySelector('[role="dialog"]').innerHTML;
page.run("S.screen='analytics'; UI.sheet=null; render()");
const analytics = page.document.getElementById('scroll').innerHTML;
page.run("handleAction('category-records:analytics:groceries', {})");
console.log(JSON.stringify({hidden,overviewSource,analytics,analyticsSource:page.document.querySelector('[role="dialog"]').innerHTML}));
""")
        for route in data.values():
            self.assertNotRegex(route, r'€[\d]|\d+(?:[.,]\d+)?%|category-values|style="flex:')
            self.assertIn('Amounts are hidden', route)


if __name__ == '__main__':
    unittest.main()
