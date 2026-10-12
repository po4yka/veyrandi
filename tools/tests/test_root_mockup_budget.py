"""Budget actuals share the source ledger and state their inclusion rule."""
import decimal
import json
import os
import pathlib
import subprocess
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
MOCKUP = pathlib.Path(os.environ.get('MOCKUP_PATH', ROOT / 'docs/design/mockups/root-screens.html'))
RUNTIME = ROOT / 'tools/tests/mockup_runtime.cjs'


def run(script):
    source = f"const {{loadMockup}}=require({json.dumps(str(RUNTIME))}); const page=loadMockup({json.dumps(str(MOCKUP))}); page.run('render()'); {script}"
    result = subprocess.run(['node', '-e', source], capture_output=True, text=True, timeout=20)
    if result.returncode:
        raise AssertionError(result.stderr + result.stdout)
    return json.loads(result.stdout)


class RootMockupBudgetTests(unittest.TestCase):
    def test_included_actuals_use_exact_cents_once_and_match_scope_totals(self):
        result = run("console.log(JSON.stringify(page.run('({ledger:D.monthActual,records:D.budgetRecords,envelopes:D.envelopes,budget:D.budget,excluded:D.budgetExcluded})')));")
        included = [x for x in result['ledger'] if x['category'] in ('groceries', 'eating', 'transport') and decimal.Decimal(x['amount']) < 0]
        self.assertIsNotNone(result.get('records'), 'Budget needs explicit included source records')
        self.assertEqual(result['records'], included)
        self.assertEqual(len({x['id'] for x in result['records']}), len(included))
        self.assertIn('bus-pass', {x['id'] for x in included})
        expected = {'groceries': '243.10', 'eating': '168.40', 'transport': '96.22'}
        for envelope in result['envelopes']:
            self.assertEqual(decimal.Decimal(str(envelope['spent'])), decimal.Decimal(expected[envelope['c']]))
        for field, amount in {'spent': '507.72', 'limit': '400.00', 'remaining': '-107.72', 'ahead': '187.72', 'paceAmount': '320.00'}.items():
            self.assertEqual(decimal.Decimal(str(result['budget'][field])), decimal.Decimal(amount))
        excluded = [x for x in result['ledger'] if x['category'] not in expected and decimal.Decimal(x['amount']) < 0]
        self.assertEqual(result['excluded'], excluded)
        self.assertEqual(-sum((decimal.Decimal(x['amount']) for x in excluded), decimal.Decimal(0)), decimal.Decimal('870.50'))

    def test_daily_steps_derive_only_from_selected_source_records(self):
        result = run("console.log(JSON.stringify(page.run('({records:D.budgetRecords,cum:D.budgetCum,hasIndependentDays:Object.hasOwn(D, \"budgetDays\")})')));")
        self.assertFalse(result['hasIndependentDays'], 'No independent money fixture may feed the budget')
        days = sorted({int(x['date'][-2:]) for x in result['records']})
        cumulative = [[day, float(-sum((decimal.Decimal(x['amount']) for x in result['records'] if int(x['date'][-2:]) <= day), decimal.Decimal(0)))] for day in days]
        self.assertEqual(result['cum'], cumulative)
        self.assertEqual(result['cum'][-1], [24, 507.72])

    def test_screen_scope_and_detail_explain_inclusions_exclusions_and_source_routes(self):
        result = run("""
page.document.querySelector('[data-go="planning"]').click();
const screen=page.document.getElementById('scroll').textContent;
require('node:assert').ok(page.document.querySelector('[data-action="budget-scope"]'), 'Budget needs a visible scope detail route');
page.document.querySelector('[data-action="budget-scope"]').click();
const detail=page.document.querySelector('[role="dialog"]').textContent, html=page.document.querySelector('[role="dialog"]').innerHTML;
page.document.querySelector('[data-action="record:bus-pass"]').click();
console.log(JSON.stringify({screen, detail, html, source:page.document.querySelector('[role="dialog"]').textContent}));
""")
        for text in ('Expense limit', 'Groceries', 'Eating out', 'Transport', '−€107.72', '€507.72', 'Over'):
            self.assertIn(text, result['screen'])
        for text in ('All accounts', '1–24 Sep', 'EUR'):
            self.assertNotIn(text, result['screen'])  # scope shows once per screen; the facts live in the detail
        for text in ('No rollover', 'Income', 'Drafts', 'planned', 'excluded', '€870.50', 'Housing', '€752.50', '€243.10', '€168.40', '€96.22', 'Bus pass', 'Lari account', 'All accounts', 'EUR', '24 Sep'):
            self.assertIn(text, result['detail'])
        self.assertIn('data-action="record:bus-pass"', result['html'])
        self.assertNotIn('data-action="record:salary"', result['html'])
        self.assertNotIn('Weekly groceries', result['html'])
        self.assertIn('Bus pass', result['source'])
        self.assertIn('−€30.00', result['source'])
        self.assertIn('Amount, account, and date', result['source'])
        self.assertIn('Open in Transactions', result['source'])

    def test_over_envelopes_have_no_pace_tick_and_pace_plot_contains_spending(self):
        result = run("""
page.document.querySelector('[data-go="planning"]').click();
const ticks={}; for (const button of page.document.querySelectorAll('.row-main')) { if (button.querySelector('.mini')) ticks[button.dataset.title]=button.querySelector('.mini').querySelectorAll('b').length; }
console.log(JSON.stringify({ticks, svg:page.document.querySelector('.pace').innerHTML}));
""")
        self.assertEqual(result['ticks'], {'Groceries': 1, 'Eating out': 0, 'Transport': 0})
        import re
        path = re.search(r'<path d="(M0 [^"]+)" fill="none" stroke="var\(--lead-ink\)" stroke-width="2"', result['svg']).group(1)
        vertical = [float(x) for x in re.findall(r'V([\d.-]+)', path)]
        self.assertTrue(all(12 <= y <= 120 for y in vertical), path)  # plot band of the 140 px chart
        self.assertIn('H306.7', path)  # 24 Sep actual posts at day start.
        self.assertIn('H320.0', path)  # Holds flat through today's marker.

    def test_income_future_and_planned_inputs_do_not_enter_budget(self):
        result = run("console.log(JSON.stringify(page.run('({ids:D.budgetRecords?.map(x=>x.id), upcoming:D.upcoming, ledger:D.monthActual})')));")
        self.assertIsNotNone(result.get('ids'))
        self.assertNotIn('salary', result['ids'])
        self.assertNotIn('freelance', result['ids'])
        self.assertTrue(all(x['date'] <= '2026-09-24' for x in result['ledger'] if x['id'] in result['ids']))
        self.assertFalse(any(x['n'] in result['ids'] for x in result['upcoming']))

    def test_hidden_screen_and_scope_route_disclose_no_financial_values(self):
        result = run("""
page.document.querySelector('[data-go="planning"]').click(); page.document.querySelector('[aria-label="Hide amounts"]').click();
const screen=page.document.getElementById('scroll').innerHTML;
page.run('handleAction("budget-scope", {})');
console.log(JSON.stringify({screen, detail:page.document.querySelector('[role="dialog"]').innerHTML}));
""")
        for html in result.values():
            self.assertIn('Amounts are hidden', html)
            self.assertNotRegex(html, r'€[\d]|Over</|Ahead|class="pace"|budgetRecords|bus-pass')

    def test_cover_source_and_exact_preview_use_actual_available_limit(self):
        result = run("""
page.document.querySelector('[data-go="planning"]').click(); page.document.querySelector('[data-action="cover:eating"]').click();
const options=page.document.getElementById('cover-source').innerHTML;
page.document.getElementById('cover-source').value='groceries'; page.document.getElementById('cover-amount').value='5.00';
page.document.querySelector('[data-action="review-cover"]').click();
console.log(JSON.stringify({options, review:page.document.querySelector('[role="dialog"]').textContent, remaining:page.run('D.budget.remaining')}));
""")
        self.assertIn('€6.90 available', result['options'])
        self.assertNotIn('value="transport"', result['options'])
        self.assertIn('€250.00 → €245.00', result['review'])
        self.assertIn('€120.00 → €125.00', result['review'])
        self.assertIn('Nothing was saved', result['review'])
        self.assertEqual(result['remaining'], -107.72)


if __name__ == '__main__':
    unittest.main()
