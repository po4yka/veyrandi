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


class EligibleFundingTests(unittest.TestCase):
    def test_investment_credit_and_illiquid_deposit_do_not_fund_plans(self):
        d = browser(S5_PRELUDE + """
const before=run('pevEligible()');
mk({name:'Investment audit',type:'investment',balance:'1000'});
mk({name:'Credit audit',type:'credit',balance:'500'});
mk({name:'Deposit audit',type:'deposit',balance:'300'});
const excluded=run('pevEligible()');
open('Deposit audit'); menu('rec-acct-funding'); const included=run('pevEligible()');
console.log(JSON.stringify({before,excluded,included,budget:run('budCash()')}));
""")
        self.assertEqual(d['excluded'],d['before'])
        self.assertEqual(d['included'],d['before']+30000)
        self.assertEqual(d['budget'],d['included'])

    def test_signed_pool_is_separate_from_capital_display_inclusion(self):
        d = browser(S5_PRELUDE + """
const before=run('pevEligible()'); mk({name:'Deficit audit',balance:'-30'});
const deficit=run('pevEligible()');open('Deficit audit');menu('rec-acct-totals');const hiddenFromCapital=run('pevEligible()');
console.log(JSON.stringify({before,deficit,hiddenFromCapital}));
""")
        self.assertEqual(d['deficit'],d['before']-3000)
        self.assertEqual(d['hiddenFromCapital'],d['deficit'])

    def test_missing_rate_blocks_new_funding_and_preserves_draft(self):
        d = browser(S5_PRELUDE + """
mk({name:'Unknown rate audit',balance:'10',cur:'KWD'});
run("UI.sheet=null;UI.page=null;S.screen='planning';pevFundOpen('ps-1')");type('pev-fund-pool','10');
const before=run('JSON.stringify(FUND.alloc)');const text=dialog();click('pev-fund-save');
console.log(JSON.stringify({eligible:run('pevEligible()'),before,after:run('JSON.stringify(FUND.alloc)'),text,amount:q('#pev-fund-pool')?.value}));
""")
        self.assertIsNone(d['eligible'])
        self.assertEqual(d['before'],d['after'])
        self.assertEqual(d['amount'],'10')
        self.assertIn('Funding is incomplete',d['text'])

    def test_liquidity_toggle_failure_preserves_policy(self):
        d = browser(S5_PRELUDE + """
mk({name:'Deposit audit',type:'deposit',balance:'300'});const before=run('pevEligible()');
open('Deposit audit');run('REC.panel.fail=true');menu('rec-acct-funding');const failed=run('pevEligible()');
run('REC.panel.fail=false');click('rec-acct-retry');const after=run('pevEligible()');
mk({name:'Investment audit',type:'investment',balance:'1000'});open('Investment audit');click('rec-account-menu');
console.log(JSON.stringify({before,failed,after,investmentControl:!!q('[data-action="rec-acct-funding"]')}));
""")
        self.assertEqual(d['failed'],d['before'])
        self.assertEqual(d['after'],d['before']+30000)
        self.assertFalse(d['investmentControl'])
