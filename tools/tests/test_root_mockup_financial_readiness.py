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


class CumulativeRefundTests(unittest.TestCase):
    def test_second_refund_shows_excess_and_preserves_full_cash(self):
        d=browser("""
run("recOpenRefund('video'); UI.entry.amount='12.99'; recSave(UI.entry); recOpenRefund('video'); UI.entry.amount='12.99'");
const warning=run('recRefundState(UI.entry)'); const saved=run('recSave(UI.entry)');
console.log(JSON.stringify({warning,amount:saved.record.amount,detail:run("recRecordExtras(recordView('video'))")}));
""")
        self.assertIn('Total refunds exceed',d['warning'])
        self.assertIn('€12.99',d['warning'])
        self.assertEqual(d['amount'],'12.99')
        self.assertIn('Total refunds exceed',d['detail'])

    def test_edit_excludes_its_old_amount_and_trashed_links(self):
        d=browser("""
run("recOpenRefund('video'); UI.entry.amount='10'; recSave(UI.entry); recOpenRefund('video'); UI.entry.amount='5'; recSave(UI.entry); recEditOpen('rec-2'); UI.entry.amount='2.99'");
const corrected=run('recRefundState(UI.entry)');run('recSaveEdit(UI.entry)');
run("recTrashGroup('rec-1'); recOpenRefund('video'); UI.entry.amount='10'");const trashed=run('recRefundState(UI.entry)');
run("recRestoreGroup('rec-1')");const restored=run('recRefundState(UI.entry)');
console.log(JSON.stringify({corrected,trashed,restored}));
""")
        self.assertEqual(d['corrected'],'')
        self.assertEqual(d['trashed'],'')
        self.assertIn('Total refunds exceed',d['restored'])

    def test_failed_refund_and_hidden_state_leave_accepted_totals(self):
        d=browser("""
run("recOpenRefund('video'); UI.entry.amount='12.99'; recSave(UI.entry); recOpenRefund('video'); UI.entry.amount='12.99'; REC.panel.fail=true");const before=run('JSON.stringify(REC.ledger)');const result=run('recSave(UI.entry)');
run('hiddenAmounts=true');
console.log(JSON.stringify({before,after:run('JSON.stringify(REC.ledger)'),ok:result.ok,hidden:run('recRefundState(UI.entry)'),amount:run('UI.entry.amount')}));
""")
        self.assertEqual(d['before'],d['after'])
        self.assertFalse(d['ok'])
        self.assertEqual(d['hidden'],'')
        self.assertEqual(d['amount'],'12.99')

    def test_cross_currency_coverage_uses_accepted_purchase_basis(self):
        d=browser("""
run("recOpenEntry({kind:'Expense',account:'Everyday',payee:'Foreign purchase',cur:'GEL',curChosen:true,amount:'100',cat:'groceries',fresh:true})");
run("recSave(UI.entry)");
run("recOpenRefund('rec-1')");
run("UI.entry.cur='EUR'");
run("UI.entry.amount='20'");
run("recSave(UI.entry)");
run("recOpenRefund('rec-1')");
run("UI.entry.cur='EUR'");
run("UI.entry.amount='20'");
const warning=run('recRefundState(UI.entry)');const savedBasis=run("REC.ledger.find(x=>x.id==='rec-2').refundCoverage");
run("REC_FX.GEL.rate=0.7");
console.log(JSON.stringify({warning,savedBasis,afterRate:run('recRefundState(UI.entry)')}));
""")
        self.assertIn('Total refunds exceed',d['warning'])
        self.assertEqual(d['savedBasis']['cur'],'GEL')
        self.assertEqual(d['savedBasis']['minor'],5714)
        self.assertEqual(d['afterRate'],d['warning'])


class DepositLifecycleTests(unittest.TestCase):
    def test_cash_exposure_return_and_retention_have_distinct_report_effects(self):
        from test_root_mockup_p1 import pe
        d = pe("""
mkEvent('Wedding');const expense=run('D.expense'),income=run('D.income'),cash=run('pevEligible()');
click('pln-pay:ps-3');type('entry-amount','300');click('entry-save');click('rec-done');
const paid={f:figs('ps-3'),e:run('D.expense'),cash:run('pevEligible()'),kind:run('REC.ledger[0].kind')};
click('dep-open:rec-1');const before=dialog();click('dep-return:rec-1');type('entry-amount','200');click('entry-save');click('rec-done');
run("depOpen('rec-1')");click('dep-retain:rec-1');type('entry-amount','100');click('entry-save');const saved=dialog();click('rec-done');
console.log(JSON.stringify({expense,income,cash,paid,before,saved,after:{f:figs('ps-3'),e:run('D.expense'),i:run('D.income'),cash:run('pevEligible()')},ai:run('REC.ledger.map(r=>aieSpend({...r,amountMinor:actualMinor(r.amount)}))')}));
""")
        self.assertEqual(d['paid']['kind'], 'deposit-exposure')
        self.assertEqual(d['paid']['e'], d['expense'])
        self.assertEqual(d['paid']['cash'], d['cash'] - 30000)
        self.assertEqual(d['paid']['f']['exposure'], 30000)
        self.assertIn('Return deposit', d['before'])
        self.assertEqual(d['after']['f']['exposure'], 0)
        self.assertEqual(d['after']['f']['consumed'], 10000)
        self.assertEqual(d['after']['e'], d['expense'] + 100)
        self.assertEqual(d['after']['i'], d['income'])
        self.assertEqual(d['after']['cash'], d['cash'] - 10000)
        self.assertEqual(d['ai'], [0, 0, 10000])
        self.assertIn('No money moves', d['saved'])

    def test_settlement_bounds_edit_failure_and_trash_restore(self):
        from test_root_mockup_p1 import pe
        d = pe("""
mkEvent('Wedding');click('pln-pay:ps-3');type('entry-amount','300');click('entry-save');click('rec-done');
run("depStart('rec-1','Deposit return');UI.entry.amount='200';recSave(UI.entry);depStart('rec-1','Retained deposit');UI.entry.amount='101'");const over=run('recSave(UI.entry)');
run("UI.entry.amount='100';REC.panel.fail=true");const failed=run('recSave(UI.entry)');const count=run('REC.ledger.length');run('REC.panel.fail=false');run('recSave(UI.entry)');
run("recEditOpen('rec-2');UI.entry.amount='201'");const editOver=run('recSaveEdit(UI.entry)');
run("UI.entry.amount='150'");const edited=run('recSaveEdit(UI.entry)');const editedF=figs('ps-3');
run("recTrashGroup('rec-3')");const trashedF=figs('ps-3');run("recRestoreGroup('rec-3')");const restoredF=figs('ps-3');
run("recTrashGroup('rec-1')");const ids=run('Array.from(TRASHED)');run("recRestoreGroup('rec-1')");
console.log(JSON.stringify({over,failed,count,editOver,edited,editedF,trashedF,restoredF,ids,final:figs('ps-3')}));
""")
        self.assertFalse(d['over']['ok'])
        self.assertFalse(d['editOver']['ok'])
        self.assertFalse(d['failed']['ok'])
        self.assertEqual(d['count'], 2)
        self.assertTrue(d['edited']['ok'])
        self.assertEqual(d['editedF']['exposure'], 5000)
        self.assertEqual(d['trashedF']['exposure'], 15000)
        self.assertEqual(d['restoredF']['exposure'], 5000)
        self.assertTrue({'rec-1','rec-2','rec-3'}.issubset(d['ids']))
        self.assertEqual(d['final']['exposure'], 5000)

    def test_retry_restore_conflict_and_previously_trashed_settlement(self):
        from test_root_mockup_p1 import pe
        d = pe("""
mkEvent('Wedding');click('pln-pay:ps-3');type('entry-amount','300');click('entry-save');click('rec-done');
run("depStart('rec-1','Deposit return');UI.entry.amount='300'");const first=run('recSave(UI.entry)'),retry=run('recSave(UI.entry)');
run("recTrashGroup('rec-2');depStart('rec-1','Retained deposit');UI.entry.amount='300';recSave(UI.entry);UI.sheet=null;UI.entry=null");const blocked=run("recRestoreGroup('rec-2')");
run("recTrashGroup('rec-1');recRestoreGroup('rec-1')");
console.log(JSON.stringify({first:first.ids,retry:retry.ids,blocked,trashed:run('Array.from(TRASHED)'),count:run('REC.ledger.length'),f:figs('ps-3')}));
""")
        self.assertEqual(d['first'], d['retry'])
        self.assertFalse(d['blocked'])
        self.assertIn('rec-2', d['trashed'])
        self.assertNotIn('rec-3', d['trashed'])
        self.assertEqual(d['count'], 3)
        self.assertEqual(d['f']['exposure'], 0)
        self.assertEqual(d['f']['consumed'], 30000)

    def test_hidden_russian_and_deposit_actions_preserve_purpose(self):
        from test_root_mockup_p1 import pe
        d = pe("""
mkEvent('Wedding');click('pln-pay:ps-3');type('entry-amount','300');click('entry-save');click('rec-done');
run("hiddenAmounts=true;depOpen('rec-1')");const hidden=dialog();run("hiddenAmounts=false;S.lang='ru';depOpen('rec-1')");const russian=dialog();
run("S.lang='en';depStart('rec-1','Retained deposit')");const kind=run('UI.entry.kind');run("ACTION_HANDLERS['entry-type']('Expense')");const after=run('UI.entry.kind');
run("UI.entry.date='2026-09-23'");const early=run('recValidate(UI.entry)');run("UI.entry.date='2026-09-24';UI.entry.cur='USD'");const currency=run('recValidate(UI.entry)');
console.log(JSON.stringify({hidden,russian,kind,after,early,currency,offered:run("REC_MORE.filter(x=>x.show(recordView('rec-1'))).map(x=>x.action)")}));
""")
        self.assertNotIn('300',d['hidden'])
        self.assertIn('Вернуть залог',d['russian'])
        self.assertIn('Удержать залог',d['russian'])
        self.assertEqual(d['kind'],d['after'])
        self.assertIn('precede',d['early']['text'])
        self.assertIn('original deposit account and currency',d['currency']['text'])
        self.assertFalse(set(d['offered']) & {'rec-refund','rec-split','rec-tpl-from-record','occ-linkrec'})

    def test_foreign_deposit_settlement_keeps_accepted_reporting_basis_without_live_rate(self):
        from test_root_mockup_p1 import pe
        d = pe("""
mkEvent('Wedding');run("plnFind('ps-3').est.cur='GEL';rederive()");
const expense=run('D.expense'),cash=run('pevEligible()');
click('pln-pay:ps-3');type('entry-amount','300');click('entry-save');click('rec-done');
run("REC_FX.GEL.rate=0.7;D.rateGEL=null;depStart('rec-1','Deposit return');UI.entry.amount='200'");const returned=run('recSave(UI.entry)');
run("depStart('rec-1','Retained deposit');UI.entry.amount='100'");const retained=run('recSave(UI.entry)');
console.log(JSON.stringify({expense,cash,returned:returned.record.amount,retained:retained.record.amount,retainedEffect:run("recEffectOf(REC.ledger[2],recAcctByName('Everyday')).minor"),after:run('D.expense'),f:figs('ps-3')}));
""")
        self.assertEqual(d['returned'],'70.00')
        self.assertEqual(d['retained'],'-35.00')
        self.assertEqual(d['retainedEffect'],0)
        self.assertEqual(d['after'],d['expense']+35)
        self.assertEqual(d['f']['exposure'],0)
        self.assertEqual(d['f']['consumed'],3500)

    def test_final_partial_return_closes_rounding_in_cash_and_exposure(self):
        from test_root_mockup_p1 import pe
        d = pe("""
mkEvent('Wedding');run("plnFind('ps-3').est.cur='GEL';rederive()");const before=run("recBalanceAt(stSpace(),recAcctByName('Everyday'),'EUR')");
click('pln-pay:ps-3');type('entry-amount','0.03');click('entry-save');click('rec-done');
for(let i=0;i<3;i++) run("depStart('rec-1','Deposit return');UI.entry.amount='0.01';recSave(UI.entry)");
console.log(JSON.stringify({before,after:run("recBalanceAt(stSpace(),recAcctByName('Everyday'),'EUR')"),totals:run("depTotals(REC.ledger[0])"),count:run('REC.ledger.length')}));
""")
        self.assertEqual(d['before'],d['after'])
        self.assertEqual(d['totals']['outstanding'],0)
        self.assertEqual(d['totals']['eurOutstanding'],0)
        self.assertEqual(d['count'],4)

    def test_original_edit_cannot_undercut_accepted_cash_or_reporting_settlements(self):
        from test_root_mockup_p1 import pe
        d = pe("""
mkEvent('Wedding');run("plnFind('ps-3').est.cur='GEL';rederive()");
click('pln-pay:ps-3');type('entry-amount','300');click('entry-save');click('rec-done');
run("depStart('rec-1','Deposit return');UI.entry.amount='200';recSave(UI.entry);recEditOpen('rec-1');UI.entry.amount='250';UI.entry.rate={from:'GEL',to:'EUR',value:0.1,date:REC_TODAY}");
const before=run('JSON.stringify(REC.ledger)'),invalid=run('recValidate(UI.entry)'),blocked=run('recSaveEdit(UI.entry)'),after=run('JSON.stringify(REC.ledger)');
run("UI.entry.rate.value=0.35");const corrected=run('recSaveEdit(UI.entry)');
run("depStart('rec-1','Deposit return');UI.entry.amount='50'");const returned=run('recSave(UI.entry)');
console.log(JSON.stringify({before,after,invalid,blocked,corrected,amount:returned.record.amount,unit:returned.record.unitMinor,t:run('depTotals(REC.ledger[0])')}));
""")
        self.assertIsNotNone(d['invalid'])
        self.assertFalse(d['blocked']['ok'])
        self.assertEqual(d['before'],d['after'])
        self.assertTrue(d['corrected']['ok'])
        self.assertEqual(d['amount'],'17.50')
        self.assertEqual(d['unit'],1750)
        self.assertEqual(d['t']['eurOutstanding'],0)

    def test_restore_revalidates_currency_date_and_accepted_coverage(self):
        from test_root_mockup_p1 import pe
        d = pe("""
mkEvent('Wedding');click('pln-pay:ps-3');type('entry-amount','300');click('entry-save');click('rec-done');
run("depStart('rec-1','Deposit return');UI.entry.amount='200';recSave(UI.entry);recTrashGroup('rec-2');recEditOpen('rec-1');UI.entry.cur='GEL';UI.entry.amount='300';recSaveEdit(UI.entry)");
const currency=run("recRestoreGroup('rec-2')"),afterCurrency=run("TRASHED.has('rec-2')");
run("recEditOpen('rec-1');UI.entry.cur='EUR';UI.entry.amount='300';UI.entry.date='2026-09-25';recSaveEdit(UI.entry)");
const date=run("recRestoreGroup('rec-2')"),afterDate=run("TRASHED.has('rec-2')");
run("recEditOpen('rec-1');UI.entry.date='2026-09-24';recSaveEdit(UI.entry);recRestoreGroup('rec-2')");
console.log(JSON.stringify({currency,afterCurrency,date,afterDate,final:run("TRASHED.has('rec-2')"),t:run('depTotals(REC.ledger[0])')}));
""")
        self.assertFalse(d['currency'])
        self.assertTrue(d['afterCurrency'])
        self.assertFalse(d['date'])
        self.assertTrue(d['afterDate'])
        self.assertFalse(d['final'])
        self.assertEqual(d['t']['eurOutstanding'],10000)

    def test_reporting_basis_and_restore_are_checked_when_account_currency_still_covers(self):
        from test_root_mockup_p1 import pe
        d = pe("""
mkEvent('Wedding');run("plnFind('ps-3').est.cur='GEL';rederive()");click('pln-pay:ps-3');
run("UI.entry.account=recAccounts().find(a=>a.units.includes('GEL')&&!a.units.includes('EUR')).name");type('entry-amount','300');click('entry-save');click('rec-done');
run("depStart('rec-1','Deposit return');UI.entry.amount='200';recSave(UI.entry);REC_FX.GEL.rate=0.1;recEditOpen('rec-1');UI.entry.amount='250'");
const quote=run('recQuote(UI.entry)'),blocked=run('recSaveEdit(UI.entry)');
run("recTrashGroup('rec-2')");const edited=run('recSaveEdit(UI.entry)');const restored=run("recRestoreGroup('rec-2')"),trashed=run("TRASHED.has('rec-2')");
console.log(JSON.stringify({quote,blocked,edited,restored,trashed,t:run('depTotals(REC.ledger[0])')}));
""")
        self.assertEqual(d['quote']['unitMinor'],25000)
        self.assertEqual(d['quote']['eurMinor'],2500)
        self.assertFalse(d['blocked']['ok'])
        self.assertTrue(d['edited']['ok'])
        self.assertFalse(d['restored'])
        self.assertTrue(d['trashed'])
        self.assertEqual(d['t']['eurOutstanding'],2500)
