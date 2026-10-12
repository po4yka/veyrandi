"""Financial mockup contract regressions; real artifact script and UI events."""
import unittest
from test_root_mockup_records import browser, S5_PRELUDE


class OpeningDayTests(unittest.TestCase):
    def test_opening_day_records_and_unknown_prior_balance(self):
        d = browser(S5_PRELUDE + """
mk({name:'Audit bank', balance:'1000', date:'2026-09-24'});
expForm(); type('entry-amount','25'); click('entry-account'); click('entry-account-set:Audit bank'); click('entry-save');
const balance = bal('Audit bank');
const prior = run("recBalanceAt(stSpace(),recAcctByName('Audit bank'),'EUR','2026-09-23')");
console.log(JSON.stringify({balance, prior, unknown:run('recFmt(null)')}));
""")
        self.assertEqual(d['balance'], 97500)
        self.assertIsNone(d['prior'])
        self.assertEqual(d['unknown'], 'Unknown balance')

    def test_opening_preview_failure_and_same_day_replacement(self):
        d = browser(S5_PRELUDE + """
mk({name:'Audit bank', balance:'1000', date:'2026-09-24'});
expForm(); type('entry-amount','25'); click('entry-account'); click('entry-account-set:Audit bank'); click('entry-save');
open('Audit bank'); menu('rec-acct-opening'); type('rec-open-amt','2000');
const preview = prev(); run('REC.panel.fail = true'); click('rec-open-save'); const failed = bal('Audit bank');
run('REC.panel.fail = false'); click('rec-acct-retry');
console.log(JSON.stringify({preview,failed,saved:bal('Audit bank')}));
""")
        self.assertIn('1,975', d['preview'])
        self.assertEqual(d['failed'],97500)
        self.assertEqual(d['saved'],197500)

    def test_future_opening_is_unknown_until_anchor(self):
        d = browser(S5_PRELUDE + """
mk({name:'Audit bank', balance:'1000', date:'2026-09-24'});
run("const auditAcct=recAcctByName('Audit bank'); REC.openMod[auditAcct.key+'|EUR']={amount:100000,date:'2026-09-25'}; rederive()");
open('Audit bank');
console.log(JSON.stringify({today:bal('Audit bank'),text:page_(),total:run('recTypedSum()')}));
""")
        self.assertIsNone(d['today'])
        self.assertIsNone(d['total'])
        self.assertIn('Unknown balance',d['text'])
