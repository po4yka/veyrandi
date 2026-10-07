"""Records and analysis expose different tasks and supported comparison sources."""
import json
import os
import pathlib
import subprocess
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
MOCKUP = pathlib.Path(os.environ.get('MOCKUP_PATH', ROOT / 'docs/design/mockups/root-screens-v2.html'))


def run(script):
    code = f"const {{loadMockup}}=require({json.dumps(str(ROOT / 'tools/tests/mockup_runtime.cjs'))}); const page=loadMockup({json.dumps(str(MOCKUP))}); page.run('render()');" + script
    result = subprocess.run(['node', '-e', code], capture_output=True, text=True, timeout=20)
    if result.returncode:
        raise AssertionError(result.stderr)
    return json.loads(result.stdout)


class CompositionTests(unittest.TestCase):
    def test_transactions_search_precedes_compact_matching_summary(self):
        data = run("""
page.document.querySelector('[data-go="transactions"]').click();
const before=page.document.querySelector('.lead').innerHTML;
page.document.querySelector('.record-search [data-action="search"]').click();
page.document.getElementById('search-query').value='Pharmacy';
page.document.querySelector('[data-action="apply-search"]').click();
console.log(JSON.stringify({before, after:page.document.querySelector('.lead').textContent}));
""")
        self.assertNotIn('class="hero"', data['before'])
        self.assertLess(data['before'].index('record-search'), data['before'].index('record-summary'))
        self.assertIn('Search records', data['before'])
        for value in ('Income', 'Expense', 'Difference', '€18.03', '−€18.03', '1 matching record'):
            self.assertIn(value, data['after'])

    def test_analytics_comparison_has_equal_covered_weeks_and_sources(self):
        data = run("""
page.document.querySelector('[data-go="analytics"]').click();
const root=page.document.getElementById('scroll').textContent;
page.document.querySelector('[data-action="analysis-comparison"]').click();
console.log(JSON.stringify({root, detail:page.document.querySelector('[role="dialog"]').textContent,
 ids:[...page.document.querySelectorAll('[role="dialog"] [data-action^="record:"]')].map(el=>el.dataset.action)}));
""")
        self.assertNotIn('Up from 9% in August', data['root'])
        for value in ('7–13 Sep', '14–20 Sep', '€185.62', '€227.98', '+€42.36'):
            self.assertIn(value, data['detail'])
        self.assertIn('record:freelance', data['ids'])
        self.assertNotIn('record:salary', data['ids'])
        self.assertIn('equal seven-day periods', data['detail'].lower())

    def test_category_contribution_keeps_both_compared_week_scopes(self):
        data = run("""
page.run("S.screen='analytics'; render()");
page.document.querySelector('[data-action="analysis-comparison"]').click();
page.document.querySelector('[data-action="comparison-category:eating"]').click();
console.log(JSON.stringify({text:page.document.querySelector('[role="dialog"]').textContent,
 ids:[...page.document.querySelectorAll('[role="dialog"] [data-action^="record:"]')].map(el=>el.dataset.action)}));
""")
        self.assertEqual(data['ids'], ['record:dinner-17'])
        self.assertIn('€0.00 → 14–20 Sep €107.50', data['text'])
        self.assertNotIn('€168.40', data['text'])
        self.assertIn('No actual expense in this category', data['text'])

    def test_analytics_reports_keep_selected_week_scope(self):
        data = run("""
page.run("S.screen='analytics'; UI.range='Week'; UI.period.analytics=-1; render()");
const root=page.document.getElementById('scroll').textContent;
page.document.querySelector('[data-action="analytics-flow"]').click();
const flow=page.document.querySelector('[role="dialog"]').textContent;
page.document.querySelector('[data-action="close"]').click();
page.document.querySelector('[data-action="analytics-categories"]').click();
console.log(JSON.stringify({root, flow, categories:page.document.querySelector('[role="dialog"]').textContent}));
""")
        for text in (data['root'], data['flow']):
            self.assertIn('−€17.98', text)
            self.assertNotIn('+€2,031.78', text)
        self.assertIn('Eating out leads with €107.50', data['root'])
        self.assertNotIn('€752.50', data['categories'])
        self.assertIn('14–20 Sep', data['categories'])

    def test_section_header_is_the_single_full_list_route(self):
        data = run("""
const upcoming=page.document.querySelectorAll('[data-action="section:Upcoming"]').length;
page.document.querySelector('[data-go="planning"]').click();
console.log(JSON.stringify({upcoming, subs:page.document.querySelectorAll('[data-action="section:Subscriptions"]').length}));
""")
        self.assertEqual(data, {'upcoming': 1, 'subs': 1})

    def test_comparison_is_removed_in_private_mode(self):
        data = run("page.run(\"S.screen='analytics'; hiddenAmounts=true; render()\"); console.log(JSON.stringify(page.document.getElementById('scroll').innerHTML));")
        self.assertNotIn('analysis-comparison', data)
        self.assertNotIn('42.36', data)
        self.assertNotIn('data-change', data)


if __name__ == '__main__':
    unittest.main()
