"""Exercise the standalone mockup through its rendered controls and events."""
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


class RootMockupActionsTests(unittest.TestCase):
    def test_add_opens_entry_chooser_and_saves_the_record(self):
        result = browser("""
page.document.querySelector('.tb.add').click();
require('node:assert').ok(page.document.querySelector('[role="dialog"]'), 'Add must open its entry chooser');
const chooser = page.document.querySelector('[role="dialog"]').textContent;
page.document.querySelector('[data-action="entry:Expense"]').click();
page.document.getElementById('entry-payee').value = 'Museum';
page.document.getElementById('entry-amount').value = '12.50';
page.document.querySelector('[data-action="entry-save"]').click();
const review = page.document.querySelector('[role="dialog"]').textContent;
console.log(JSON.stringify({chooser, review}));
""")
        self.assertIn('Add', result['chooser'])
        self.assertIn('Form', result['chooser'])
        self.assertIn('Museum', result['review'])
        self.assertIn('€12.50', result['review'])
        self.assertIn('Saved', result['review'])  # the review step is replaced by Save and the Saved state

    def test_hide_amounts_masks_all_destinations_and_spoken_values(self):
        result = browser("""
page.document.querySelector('[aria-label="Hide amounts"]').click();
require('node:assert').ok(page.document.getElementById('scroll').textContent.includes('Amounts are hidden'), 'Hide must remove amounts immediately');
const screens = [];
for (const name of ['overview','transactions','planning','capital','analytics']) {
  page.document.querySelector('[data-go="' + name + '"]').click();
  screens.push(page.document.getElementById('scroll').innerHTML);
}
page.document.querySelector('[data-action="more"]').click();
page.document.querySelector('[data-action="privacy"]').click();
console.log(JSON.stringify({screens, shown: page.document.getElementById('scroll').textContent}));
""")
        for screen in result['screens']:
            self.assertIn('Amounts are hidden', screen)
            self.assertNotRegex(screen, r'(€[\d]|₾[\d]|\d+(?:[.,]\d+)?%|Ahead|Over</|grew|largest share)')
            self.assertNotIn('class="pace"', screen)
            self.assertNotIn('class="cols"', screen)
            self.assertNotIn('class="line"', screen)
        self.assertIn('€1,378.22', result['shown'])

    def test_search_and_filter_use_actual_records_and_handle_no_match(self):
        result = browser("""
page.document.querySelector('[data-go="transactions"]').click();
page.document.querySelector('[aria-label="Search"]').click();
require('node:assert').ok(page.document.getElementById('search-query'), 'Search must offer a query field');
page.document.getElementById('search-query').value = 'Pharmacy';
page.document.querySelector('[data-action="apply-search"]').click();
const match = page.document.getElementById('scroll').textContent;
page.document.querySelector('[data-action="clear-search"]').click();
page.document.querySelector('[data-action="filters"]').click();
page.document.querySelector('[role="dialog"] [data-action="filter:Account"]').click();
page.document.querySelector('[data-action="set-filter:Account:Cash"]').click();
const filtered = page.document.getElementById('scroll').textContent;
page.document.querySelector('[aria-label="Search"]').click();
page.document.getElementById('search-query').value = 'no-such-record';
page.document.querySelector('[data-action="apply-search"]').click();
console.log(JSON.stringify({match, filtered, empty:page.document.getElementById('scroll').textContent}));
""")
        self.assertIn('Pharmacy', result['match'])
        self.assertNotIn('Vela', result['match'])  # the fixture payees (taste audit 2026-10-12, MI-4)
        self.assertIn('Little Nook', result['filtered'])
        self.assertNotIn('Pharmacy', result['filtered'])
        self.assertIn('No matching records', result['empty'])

    def test_flow_period_and_detail_routes_produce_contextual_results(self):
        result = browser("""
const flow = page.document.querySelector('[data-action="segment:Cash flow view:Flow"]');
require('node:assert').ok(flow, 'Flow must have an action route'); flow.click();
const flowText = page.document.getElementById('scroll').textContent;
page.document.querySelector('[data-action="section:Accounts"]').click();
const accounts = page.document.getElementById('scroll').textContent;  /* the header pushes the list page (owner decision 2026-10-12) */
page.document.querySelector('[data-action="page-close"]').click();
page.document.querySelector('[aria-label="Previous period"]').click();
const previous = page.document.getElementById('scroll').textContent;
page.document.querySelector('[aria-label="Next period"]').click();
console.log(JSON.stringify({flowText, accounts, previous, restored:page.document.getElementById('scroll').textContent}));
""")
        self.assertIn('Income', result['flowText'])
        self.assertIn('Expense', result['flowText'])
        self.assertIn('Difference', result['flowText'])
        self.assertIn('Everyday', result['accounts'])
        self.assertIn('Savings', result['accounts'])
        self.assertIn('No demo data for Aug 2026', result['previous'])
        self.assertNotIn('€1,378.22', result['previous'])
        self.assertIn('€1,378.22', result['restored'])

    def test_cover_previews_reallocation_and_preserves_ledger(self):
        result = browser("""
page.document.querySelector('[data-go="planning"]').click();
const original = page.document.getElementById('scroll').textContent;
const cover = page.document.querySelector('[data-action="cover:eating"]');
require('node:assert').ok(cover, 'Cover must have an action route'); cover.click();
page.document.getElementById('cover-source').value = 'groceries';
page.document.getElementById('cover-amount').value = '5.00';
page.document.querySelector('[data-action="review-cover"]').click();
const review = page.document.querySelector('[role="dialog"]').textContent;
page.document.querySelector('[data-action="close"]').click();
console.log(JSON.stringify({review, same:original === page.document.getElementById('scroll').textContent}));
""")
        self.assertIn('Move €5.00 from Groceries to Eating out', result['review'])
        self.assertIn('€250.00 → €245.00', result['review'])
        self.assertIn('€120.00 → €125.00', result['review'])
        self.assertIn('Nothing was saved', result['review'])
        self.assertTrue(result['same'])

    def test_customize_changes_first_block_and_cancel_keeps_order(self):
        result = browser("""
const row = (id) => page.document.querySelector('[data-action="dash-row:' + id + '"]').click(); /* a move or Hide is an item of the row menu (audit OT-02) */
page.document.querySelector('.btnf').click();
row('week');
require('node:assert').ok(page.document.querySelector('[data-action="dashboard:up:week"]'), 'Customize must offer reorder');
page.document.querySelector('[data-action="dashboard:up:week"]').click();
row('upcoming'); page.document.querySelector('[data-action="dashboard:hide:upcoming"]').click();
page.document.querySelector('[data-action="dashboard:add:subscriptions"]').click();
page.document.querySelector('[data-action="dashboard-done"]').click();
const lead = page.document.querySelector('.lead').textContent;
const screen = page.document.getElementById('scroll').textContent;
page.document.querySelector('[data-action="customize"]').click();
row('cashflow'); page.document.querySelector('[data-action="dashboard:down:cashflow"]').click();
page.document.querySelector('[data-action="close"]').click();
console.log(JSON.stringify({lead, screen, canceled:page.document.querySelector('.lead').textContent}));
""")
        self.assertIn('Spent this week', result['lead'])
        self.assertNotIn('Difference', result['lead'])
        self.assertNotIn('All 6 upcoming', result['screen'])
        self.assertIn('Subscriptions', result['screen'])
        self.assertEqual(result['lead'], result['canceled'])

    def test_analytics_ranges_use_fixture_and_ai_states_are_explicit(self):
        result = browser("""
page.document.querySelector('[data-go="analytics"]').click();
page.document.querySelector('[data-action="segment:Period:Week"]').click();
const week = page.document.getElementById('scroll').textContent;
require('node:assert').ok(week.includes('€137.97'), 'Week must calculate current week spending');
page.document.querySelector('[aria-label="Ask AI"]').click();
const ai = page.document.getElementById('scroll').textContent;
page.document.querySelector('[data-act="aistate:example"]').click();
const answer = page.document.getElementById('scroll').textContent;
page.run("ST.ai.route = 'device'; AIR.sync = true; render()");
page.document.getElementById('ai-query').value = 'Invent a prediction';
page.document.querySelector('[data-action="ai-submit"]').click();
const unavailable = page.document.getElementById('scroll').textContent;
page.document.querySelector('[data-action="ai-back"]').click();
console.log(JSON.stringify({week, ai, answer, unavailable, back:page.document.getElementById('scroll').textContent}));
""")
        self.assertIn('21–24 Sep', result['week'])
        self.assertIn('No AI provider is connected', result['ai'])
        self.assertIn('Fixture response', result['answer'])
        self.assertIn('€1,378.22', result['answer'])
        self.assertIn('Fixture response', result['unavailable'])  # a device question runs and shows the labelled fixture answer (P1 B6)
        self.assertIn('21–24 Sep', result['back'])

    def test_invalid_entry_and_cover_do_not_produce_success(self):
        result = browser("""
page.document.querySelector('.tb.add').click();
page.document.querySelector('[data-action="entry:Expense"]').click();
page.document.querySelector('[data-action="entry-save"]').click();
const invalidEntry = page.document.getElementById('rec-why').textContent + '|' + page.document.querySelector('[role="dialog"]').textContent.includes('Saved');
page.document.querySelector('[data-action="close"]').click();
page.document.querySelector('[data-go="planning"]').click();
page.document.querySelector('[data-action="cover:eating"]').click();
page.document.getElementById('cover-source').value = 'transport';
page.document.getElementById('cover-amount').value = '1000';
page.document.querySelector('[data-action="review-cover"]').click();
const invalidCover = page.document.querySelector('[role="alert"]').textContent;
console.log(JSON.stringify({invalidEntry,invalidCover}));
""")
        self.assertEqual(result['invalidEntry'], 'Enter an amount above zero.|false')  # the reason line replaces the alert, and nothing is saved
        self.assertIn('within the source envelope', result['invalidCover'])

    def test_rendered_controls_have_routes_and_no_nested_interactive_elements(self):
        result = browser("""
const missing = [], nested = [];
for (const name of ['overview','transactions','planning','capital','analytics']) {
  page.document.querySelector('[data-go="' + name + '"]').click();
  for (const button of page.document.querySelectorAll('.app button')) {
    if (!button.disabled && !button.dataset.action) missing.push(name + ': ' + button.textContent);
    if (button.querySelector('button,a,input,select')) nested.push(name + ': ' + button.textContent);
  }
}
console.log(JSON.stringify({missing,nested}));
""")
        self.assertEqual(result, {'missing': [], 'nested': []})

    def test_dialog_keyboard_escape_returns_focus_and_private_ai_has_no_values(self):
        result = browser("""
page.document.querySelector('.tb.add').click();
const dialog = page.document.querySelector('[role="dialog"]');
dialog.dispatchEvent({type:'keydown', key:'Escape'});
const focused = page.document.activeElement.dataset.action;
page.document.querySelector('[data-action="privacy"]').click();
page.document.querySelector('[data-go="analytics"]').click();
page.document.querySelector('[aria-label="Ask AI"]').click();
page.document.querySelector('[data-act="aistate:example"]').click();
console.log(JSON.stringify({focused, html:page.document.getElementById('scroll').innerHTML}));
""")
        self.assertEqual(result['focused'], 'add')
        self.assertIn('Amounts are hidden', result['html'])
        self.assertNotRegex(result['html'], r'€[\d]|largest total|Income|Expense')

    def test_flow_pools_income_into_categories_and_difference(self):
        result = browser("""
page.document.querySelector('[data-action="segment:Cash flow view:Flow"]').click();
const content = page.document.getElementById('scroll').textContent;
console.log(JSON.stringify({content, routes:page.document.querySelectorAll('[data-action="category:housing"]').length}));
""")
        self.assertIn('Pooled income', result['content'])
        self.assertIn('€3,410.00', result['content'])
        self.assertIn('Housing', result['content'])
        self.assertIn('Other', result['content'])
        self.assertIn('€118.00', result['content'])
        self.assertIn('€2,031.78', result['content'])
        self.assertGreater(result['routes'], 0)
        self.assertNotIn('Weekly income', result['content'])

    def test_cover_requires_explicit_source_and_preserves_invalid_input(self):
        result = browser("""
page.document.querySelector('[data-go="planning"]').click();
page.document.querySelector('[data-action="cover:eating"]').click();
const source = page.document.getElementById('cover-source').value;
page.document.querySelector('[data-action="review-cover"]').click();
const missing = page.document.querySelector('[role="alert"]')?.textContent || '';
require('node:assert').ok(missing, 'Cover must require a selected source');
page.document.getElementById('cover-source').value = 'groceries';
page.document.getElementById('cover-amount').value = '10,00';
page.document.querySelector('[data-action="review-cover"]').click();
console.log(JSON.stringify({source, missing, amount:page.document.getElementById('cover-amount').value, sourceOptions:page.document.getElementById('cover-source').innerHTML}));
""")
        self.assertEqual(result['source'], '')
        self.assertIn('Select a source', result['missing'])
        self.assertEqual(result['amount'], '10,00')
        self.assertIn('value="groceries" selected', result['sourceOptions'])

    def test_transaction_summary_counts_and_totals_matching_records(self):
        result = browser("""
page.document.querySelector('[data-go="transactions"]').click();
page.document.querySelector('[aria-label="Search"]').click();
page.document.getElementById('search-query').value = 'Pharmacy';
page.document.querySelector('[data-action="apply-search"]').click();
const matching = page.document.querySelector('.lead').textContent;
page.document.querySelector('[data-action="clear-search"]').click();
console.log(JSON.stringify({matching, all:page.document.querySelector('.lead').textContent}));
""")
        self.assertIn('€18.03', result['matching'])
        self.assertIn('1 matching record', result['matching'])
        self.assertNotIn('€1,378.22', result['matching'])
        self.assertIn('23 transactions', result['all'])
        self.assertIn('€1,378.22', result['all'])


    def test_entry_edit_and_validation_preserve_the_selected_date(self):
        result = browser("""
page.document.querySelector('.tb.add').click();
page.document.querySelector('[data-action="entry:Expense"]').click();
page.document.getElementById('entry-payee').value = 'Museum';
page.document.getElementById('entry-amount').value = '0';
page.document.getElementById('entry-date').value = '2026-09-30';
page.document.querySelector('[data-action="entry-save"]').click();
const invalidDate = page.document.getElementById('entry-date').value;
page.document.getElementById('entry-amount').value = '12,50';
page.document.querySelector('[data-action="entry-save"]').click();
const review = page.document.querySelector('[role="dialog"]').textContent;
page.document.querySelector('[data-action="rec-add-another"]').click();
console.log(JSON.stringify({invalidDate, review, editedDate:page.document.getElementById('entry-date').value}));
""")
        self.assertEqual(result['invalidDate'], '2026-09-30')
        self.assertIn('Wed 30 Sep', result['review'])
        self.assertIn('€12.50', result['review'])
        self.assertEqual(result['editedDate'], '2026-09-30')


if __name__ == '__main__':
    unittest.main()
