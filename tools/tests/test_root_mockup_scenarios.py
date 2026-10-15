"""Review-only difficult data uses cloned inputs and the ordinary derivation boundary."""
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


class RootMockupScenarioTests(unittest.TestCase):
    def test_controls_are_review_only_and_reset_restores_all_ordinary_data(self):
        data = browser("""
const before = page.run('JSON.stringify(D)');
const controls = page.document.querySelectorAll('#panel [data-act^="scenario:"]');
require('node:assert').equal(controls.length, 14, 'Review must offer each difficult-data fixture'); /* with Subscription lifecycle (taste audit 2026-10-12, MI-5) */
const appControls = page.document.querySelectorAll('.app [data-act^="scenario:"]').length;
const resets=[];
for (const name of ['empty','negative','missing-rate','incomplete','hidden','long','sub-issues','sub-lifecycle','capital-zero','capital-one','capital-two','capital-partial','capital-empty-range']) {
 page.document.querySelector(`[data-act="scenario:${name}"]`).click();
 page.document.querySelector('[data-act="scenario:normal"]').click();
 resets.push(before===page.run('JSON.stringify(D)'));
}
console.log(JSON.stringify({appControls,resets,hash:page.location.hash,immutable:page.run('Object.isFrozen(FIXTURE_INPUT) && Object.isFrozen(FIXTURE_INPUT.ledger) && Object.isFrozen(FIXTURE_INPUT.ledger[0])'),count:page.run('D.ledger.length')}));
""")
        self.assertEqual(data['appControls'], 0)
        self.assertTrue(all(data['resets']))
        self.assertTrue(data['immutable'])
        self.assertEqual(data['count'], 23)
        self.assertNotIn('scenario=', data['hash'])

    def test_negative_difference_matches_expense_only_ledger(self):
        data = browser("""
page.document.querySelector('[data-act="scenario:negative"]').click();
console.log(JSON.stringify({ledger:page.run('D.ledger'),diff:page.run('D.diff'),income:page.run('D.income'),expense:page.run('D.expense'),netWorth:page.run('D.netWorth'),text:page.document.getElementById('scroll').textContent}));
""")
        total = sum(decimal.Decimal(record['amount']) for record in data['ledger'])
        self.assertEqual(total, decimal.Decimal('-1378.22'))
        self.assertEqual(decimal.Decimal(str(data['diff'])), total)
        self.assertEqual(data['income'], 0)
        self.assertEqual(data['expense'], 1378.22)
        self.assertEqual(data['netWorth'], 7649)
        self.assertIn('−€1,378.22', data['text'])
        self.assertIn('Deficit', data['text'])
        self.assertIn('−€1,230.00', data['text'])

    def test_missing_current_rate_preserves_accepted_actual_expense(self):
        data = browser("""
page.document.querySelector('[data-act="scenario:missing-rate"]').click();
page.run("S.screen='capital'; render()");
const text=page.document.getElementById('scroll').textContent;
page.document.querySelector('[data-action="valuation-basis"]').click();
console.log(JSON.stringify({text,basis:page.document.querySelector('[role="dialog"]').textContent,
 summaries:page.document.querySelectorAll('.sec .sh').map(x=>x.textContent), assets:page.document.querySelector('.figs').textContent, totals:page.run('[D.accTotal,D.assets,D.netWorth,D.growth]'),expense:page.run('D.expense'),market:page.run("D.ledger.find(x=>x.id==='market')"),
 paths:page.document.querySelectorAll('.capital-history path[data-series="net-worth"]').map(x=>x.getAttribute('d')),currentMarks:page.document.querySelectorAll('[data-snapshot-kind="current"]').length}));
""")
        self.assertEqual(data['totals'], [None]*4)
        self.assertEqual(data['expense'], 1378.22)
        self.assertEqual(data['market']['amount'], '-52.75')
        self.assertEqual(data['market']['originalAmount'], '₾150.71')
        self.assertIn('Incomplete', data['text'])
        self.assertTrue(any('Accounts' in text and 'Incomplete' in text for text in data['summaries']))
        self.assertIn('AssetsIncomplete', data['assets'])
        self.assertFalse(any('Accounts' in text and 'Unavailable' in text for text in data['summaries']))
        self.assertIn('Current GEL exchange rate is unavailable', data['basis'])
        self.assertIn('₾2,350.00', data['basis'])
        self.assertIn('₾50.00', data['basis'])
        self.assertNotIn('€0.00', data['basis'])
        self.assertEqual(data['currentMarks'], 0)
        self.assertEqual(len(data['paths']), 1)
        self.assertNotRegex(' '.join(data['paths']), r'NaN|undefined')

    def test_incomplete_investment_breaks_only_missing_current_snapshot(self):
        data = browser("""
page.document.querySelector('[data-act="scenario:incomplete"]').click();
page.run("S.screen='capital'; render()");
const text=page.document.getElementById('scroll').textContent;
const summaries=page.document.querySelectorAll('.sec .sh').map(x=>x.textContent);
page.document.querySelector('[data-action="capital-snapshots"]').click();
const list=page.document.querySelector('[role="dialog"]').textContent;
page.document.querySelector('[data-action="capital-snapshot:2026-09-24"]').click();
console.log(JSON.stringify({text,summaries,list,detail:page.document.querySelector('[role="dialog"]').textContent,values:page.run('[D.accTotal,D.invTotal,D.assets,D.netWorth]')}));
""")
        self.assertEqual(data['values'], [11855, None, None, None])
        self.assertTrue(any('Investments' in text and 'Incomplete' in text for text in data['summaries']))
        for amount in ('€8,420.00', '€8,760.00', '€8,983.22'):
            self.assertIn(amount, data['list'])
        self.assertIn('Unavailable', data['list'])
        self.assertIn('Investment price is unavailable', data['detail'])
        self.assertNotIn('€0.00', data['detail'])

    def test_empty_actual_period_offers_add_and_keeps_planned_values_separate(self):
        data = browser("""
page.document.querySelector('[data-act="scenario:empty"]').click();
const roots={};
for (const screen of ['overview','transactions','analytics','planning','capital']) { page.run(`S.screen='${screen}'; render()`); roots[screen]=page.document.getElementById('scroll').textContent; }
page.run("S.screen='overview'; render()");
page.document.querySelector('[data-action="add"]').click();
console.log(JSON.stringify({roots,add:page.document.querySelector('[role="dialog"]').textContent,count:page.run('D.monthActual.length'),upcoming:page.run('D.upcoming.length'),budget:page.run('D.budget.spent')}));
""")
        self.assertEqual(data['count'], 0)
        self.assertEqual(data['upcoming'], 6)
        self.assertEqual(data['budget'], 0)
        for screen in ('overview','transactions','analytics'):
            self.assertIn('No actual records', data['roots'][screen])
            self.assertIn('Add a record', data['roots'][screen])
            self.assertNotRegex(data['roots'][screen], 'NaN|undefined')
        self.assertIn('Weekly groceries', data['roots']['planning'])
        self.assertIn('Add', data['add'])
        self.assertIn('Form', data['add'])  # the chooser offers the Form tile

    def test_zero_category_change_keeps_a_valid_zero_comparison(self):
        data = browser("""
page.run(`const equalInput=scenarioInput('normal'); equalInput.ledger=[
{id:'equal-a',date:'2026-09-07',category:'eating',title:'Meal A',account:'Everyday',amount:'-10.00'},
{id:'equal-b',date:'2026-09-14',category:'eating',title:'Meal B',account:'Everyday',amount:'-10.00'}];
D=deriveFixture(equalInput); S.screen='analytics'; render()`);
const root=page.document.getElementById('scroll').textContent;
page.document.querySelector('[data-action="analysis-comparison"]').click();
console.log(JSON.stringify({root,detail:page.document.querySelector('[role="dialog"]').textContent}));
""")
        self.assertIn('No category change between the two weeks', data['root'])
        self.assertIn('did not change', data['detail'])
        self.assertNotIn('unavailable', data['detail'])

    def test_income_only_period_does_not_invent_an_expense_category(self):
        data = browser("""
page.run(`const incomeInput=scenarioInput('normal'); incomeInput.ledger=[
{id:'income-a',date:'2026-09-07',category:'income',title:'Income A',account:'Everyday',amount:'10.00'},
{id:'income-b',date:'2026-09-22',category:'income',title:'Income B',account:'Everyday',amount:'10.00'}];
D=deriveFixture(incomeInput)`);
const roots={};
for(const screen of ['overview','analytics']){page.run(`S.screen='${screen}'; render()`);roots[screen]=page.document.getElementById('scroll').textContent;}
page.run("UI.range='Week'; render()");
const week=page.document.getElementById('scroll').textContent;
page.run("UI.page='ai'; UI.aiState='example'; render()");
console.log(JSON.stringify({roots,week,ai:page.document.getElementById('scroll').textContent,expense:page.run('D.expense')}));
""")
        self.assertEqual(data['expense'], 0)
        for text in [*data['roots'].values(), data['week'], data['ai']]:
            self.assertIn('No recorded expense in this scope', text)
            self.assertNotRegex(text, 'NaN|undefined')

    def test_hidden_and_long_names_remain_reversible_without_value_leaks(self):
        data = browser("""
page.document.querySelector('[data-act="scenario:long"]').click();
const long=page.document.getElementById('scroll').textContent;
const ids=page.run('D.ledger.map(x=>x.id)');
page.document.querySelector('[data-act="scenario:hidden"]').click();
const roots={};
for(const screen of ['overview','transactions','planning','capital','analytics']) {page.run(`S.screen='${screen}'; render()`); roots[screen]=page.document.getElementById('scroll').innerHTML;}
page.run("handleAction('valuation-basis',{})");
console.log(JSON.stringify({long,ids,roots,basis:page.document.querySelector('[role="dialog"]').innerHTML}));
""")
        self.assertIn('household emergency fund and travel reserve', data['long'])
        self.assertEqual(len(data['ids']), 23)
        for text in [*data['roots'].values(), data['basis']]:
            self.assertIn('Amounts are hidden', text)
            self.assertNotRegex(text, r'€[\d]|\d+(?:[.,]\d+)?%|data-snapshot|style="flex:')


if __name__ == '__main__':
    unittest.main()
