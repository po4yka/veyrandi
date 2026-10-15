"""Public capital/life mockup journeys; synthetic evidence is not native acceptance."""
import unittest

from test_root_mockup_p1 import browser
from test_space_record_journeys import SETUP

LIFE = SETUP + """
setupSpace('fresh');
const life=kind=>{run("UI.page=null;UI.sheet=null;UI.menu=null;S.screen='planning';render()");click('more');click('lf-hub');click('lf-list:'+kind);};
const create=kind=>{life(kind);click('lf-new:'+kind);};
const save=()=>{click('lf-review');click('lf-apply');};
const detail=(kind,id)=>{life(kind);click('lf-open:'+kind+'|'+id);};
"""

class GoalJourneyTests(unittest.TestCase):
    def test_goal_contribution_and_release_share_received_backing_without_spending(self):
        data=browser(SETUP+"""
setupSpace('fresh');gotoPlanning();click('more');const available=!!q('[data-action="lf-hub"]');
if(!available)console.log(JSON.stringify({available}));else{
click('lf-hub');click('lf-list:goal');click('lf-new:goal');type('lf-name','Bike reserve');type('lf-target','500.00');click('lf-review');click('lf-apply');
const id=run('LF.by[budKey()].goal[0].id');click('lf-action:contribute|'+id);type('lf-amount','100.00');click('lf-review');const preview=dialog();click('lf-apply');const funded=run('budFundingRead().unassigned');
click('lf-action:withdraw|'+id);type('lf-amount','30.00');click('lf-review');click('lf-apply');
console.log(JSON.stringify({available,preview,funded,pool:run('budFundingRead().unassigned'),balance:balance(),text:screenText(),ledger:run('REC.ledger.length')}));}
""")
        self.assertTrue(data['available'])
        self.assertIn('Account balances',data['preview'])
        self.assertEqual(data['funded'],90000)
        self.assertEqual(data['pool'],93000)
        self.assertEqual(data['balance'],100000)
        self.assertIn('€70.00',data['text'])
        self.assertEqual(data['ledger'],0)

    def test_linked_goal_transfer_failure_retry_and_reversal_keep_one_effect(self):
        data=browser(LIFE+"""
run("S.screen='capital';render()");click('add-account');type('rec-acct-name','Reserve');click('rec-acct-type:savings');type('rec-acct-balance','0.00');click('rec-acct-save');
create('goal');type('lf-name','Emergency reserve');type('lf-target','200.00');type('lf-linked',run("recAcctByName('Reserve').key"));save();const id=run('LF.by[budKey()].goal[0].id');
click('lf-action:contribute|'+id);type('lf-amount','100.00');click('lf-review');run('REC.panel.fail=true');click('lf-apply');const failed=balance();run('REC.panel.fail=false');click('lf-apply');
const moved={bank:balance(),reserve:run("recAcctBals(stSpace(),recAcctByName('Reserve'))[0].minor"),count:run('REC.ledger.length')};
const reverse=q('[data-action^="lf-goal-reverse:"]');if(reverse)reverse.click();type('lf-reason','Correct contribution');save();
console.log(JSON.stringify({failed,moved,bank:balance(),reserve:run("recAcctBals(stSpace(),recAcctByName('Reserve'))[0].minor"),pool:run('budFundingRead().unassigned')}));
""")
        self.assertEqual(data['failed'],100000)
        self.assertEqual(data['moved'],{'bank':90000,'reserve':10000,'count':2})
        self.assertEqual((data['bank'],data['reserve'],data['pool']),(100000,0,100000))

    def test_recurring_suggestion_is_not_cash_until_reviewed_once(self):
        data=browser(LIFE+"""
create('goal');type('lf-name','Trip');type('lf-target','100.00');type('lf-recurring','25.00');type('lf-first','2026-09-24');save();
const id=run('LF.by[budKey()].goal[0].id'),before=run('budFundingRead().unassigned');const due=q('[data-action^="lf-recurring:"]');if(due)due.click();save();
const text=screenText();console.log(JSON.stringify({before,pool:run('budFundingRead().unassigned'),balance:balance(),text,count:run('LF.by[budKey()].goal[0].history.length')}));
""")
        self.assertEqual(data['before'],100000)
        self.assertEqual(data['pool'],97500)
        self.assertEqual(data['balance'],100000)
        self.assertEqual(data['count'],1)
        self.assertIn('24 Oct',data['text'])

class DebtJourneyTests(unittest.TestCase):
    def test_principal_credit_reversal_and_fees_have_distinct_cash_effects(self):
        data=browser(LIFE+"""
life('debt');const available=!!q('[data-action="lf-new:debt"]');if(!available)console.log(JSON.stringify({available}));else{
click('lf-new:debt');type('lf-name','Family loan');type('lf-principal','100.00');save();const id=run('LF.by[budKey()].debt[0].id');
const pay=amount=>{click('lf-action:pay|'+id);type('lf-principalPay',amount);click('lf-review');if(q('[data-action="lf-protected"]'))click('lf-protected');click('lf-apply');};
pay('70.00');const first=screenText();pay('40.00');const credit=screenText(),after=balance(),spent=run('recActualSum(lfRecords(),-1)');
q('[data-action^="lf-debt-reverse:"]').click();type('lf-reason','Correct settlement');save();
console.log(JSON.stringify({available,first,credit,after,spent,reversed:balance(),text:screenText()}));}
""")
        self.assertTrue(data['available'])
        self.assertIn('€30.00',data['first'])
        self.assertIn('€10.00',data['credit'])
        self.assertEqual((data['after'],data['spent']),(89000,0))
        self.assertEqual(data['reversed'],93000)

    def test_effective_terms_and_payoff_scenario_do_not_post_actuals(self):
        data=browser(LIFE+"""
create('debt');const available=!!q('#lf-principal');if(!available)console.log(JSON.stringify({available}));else{
type('lf-name','Loan');type('lf-principal','100.00');type('lf-minimumPay','10.00');type('lf-opened','2026-09-01');type('lf-rate','36.5');save();const id=run('LF.by[budKey()].debt[0].id');
const initial=screenText();click('lf-action:terms|'+id);type('lf-effective','2026-09-11');type('lf-rate','73');save();const changed=screenText();
click('lf-action:payoff|'+id);type('lf-budget','5.00');const invalid=q('#rec-why').textContent;type('lf-budget','40.00');type('lf-strategy','snowball');click('lf-review');const preview=dialog();click('lf-apply');
console.log(JSON.stringify({available,initial,changed,invalid,preview,balance:balance(),count:run('REC.ledger.length')}));}
""")
        self.assertTrue(data['available'])
        self.assertIn('€2.30',data['initial'])
        self.assertIn('€3.60',data['changed'])
        self.assertIn('minimum',data['invalid'].lower())
        self.assertIn('Estimated interest',data['preview'])
        self.assertEqual((data['balance'],data['count']),(100000,0))

    def test_payoff_strategies_preserve_each_minimum_and_change_extra_priority(self):
        data=browser(LIFE+"""
const debt=(name,amount,rate,min)=>{create('debt');type('lf-name',name);type('lf-principal',amount);type('lf-rate',rate);type('lf-minimumPay',min);save();return run('LF.by[budKey()].debt.at(-1).id');};
const high=debt('High rate','1000.00','12','20.00'),small=debt('Small balance','100.00','0','10.00');
const scenario=strategy=>{detail('debt',small);click('lf-action:payoff|'+small);type('lf-budget','50.00');type('lf-strategy',strategy);save();return run('LF.by[budKey()].debt.at(-1).payoff.payments.filter(p=>p.period===0).map(p=>({id:p.debt,total:p.total}))');};
console.log(JSON.stringify({high,small,snow:scenario('snowball'),avalanche:scenario('avalanche'),balance:balance()}));
""")
        self.assertEqual({x['id']:x['total'] for x in data['snow']},{data['high']:2000,data['small']:3000})
        self.assertEqual({x['id']:x['total'] for x in data['avalanche']},{data['high']:4000,data['small']:1000})
        self.assertEqual(data['balance'],100000)

class InvestmentJourneyTests(unittest.TestCase):
    def test_buy_partial_sale_and_cash_fee_history_have_one_effect(self):
        data=browser(LIFE+"""
life('position');const available=!!q('[data-action="lf-new:position"]');if(!available)console.log(JSON.stringify({available}));else{
click('lf-new:position');type('lf-name','Index fund');save();const id=run('LF.by[budKey()].position[0].id');
click('lf-action:buy|'+id);type('lf-quantity','2');type('lf-price','50.00');type('lf-fee','1.00');save();const bought=balance();
click('lf-action:sell|'+id);type('lf-quantity','3');const invalid=q('#rec-why').textContent;type('lf-quantity','1');type('lf-price','60.00');type('lf-fee','1.00');save();
console.log(JSON.stringify({available,bought,invalid,balance:balance(),text:screenText(),spent:run('recActualSum(lfRecords(),-1)'),count:run('REC.ledger.length')}));}
""")
        self.assertTrue(data['available'])
        self.assertEqual(data['bought'],89900)
        self.assertIn('quantity',data['invalid'].lower())
        self.assertEqual((data['balance'],data['spent'],data['count']),(95800,200,4))
        self.assertIn('€50.50',data['text'])
        self.assertIn('€8.50',data['text'])

    def test_unknown_basis_and_stock_split_preserve_cash_and_lot_cost(self):
        data=browser(LIFE+"""
create('position');const available=!!q('#lf-openingQty');if(!available)console.log(JSON.stringify({available}));else{
type('lf-name','Old holding');type('lf-openingQty','2');save();const id=run('LF.by[budKey()].position[0].id');
click('lf-action:split|'+id);type('lf-numerator','2');type('lf-denominator','1');type('lf-reason','Stock split');save();const split=screenText();
click('lf-action:sell|'+id);type('lf-quantity','1');type('lf-price','50.00');save();
console.log(JSON.stringify({available,split,text:screenText(),balance:balance()}));}
""")
        self.assertTrue(data['available'])
        self.assertIn('4',data['split'])
        self.assertIn('Unknown cost basis',data['text'])
        self.assertEqual(data['balance'],105000)

    def test_cost_methods_and_exact_partial_basis_preserve_source_cash(self):
        from fractions import Fraction
        data=browser(LIFE+"""
create('position');type('lf-name','Fractional lot');type('lf-openingQty','3');type('lf-openingCost','100.00');save();const id=run('LF.by[budKey()].position[0].id');click('lf-action:sell|'+id);type('lf-quantity','1');type('lf-price','50.00');save();
console.log(JSON.stringify({basis:run('lfPositionRead(LF.by[budKey()].position[0]).basisExact'),text:screenText(),balance:balance()}));
""")
        self.assertEqual(Fraction(int(data['basis']['n']),int(data['basis']['d'])),Fraction(20000,3))
        self.assertEqual(data['balance'],105000)
        self.assertIn('€66.67',data['text'])

class ValuationJourneyTests(unittest.TestCase):
    def test_manual_quote_history_and_ownership_change_value_without_cash(self):
        data=browser(LIFE+"""
create('position');type('lf-name','Joint holding');type('lf-openingQty','2');type('lf-ownership','50');save();const id=run('LF.by[budKey()].position[0].id');const available=!!q('[data-action="lf-action:quote|'+id+'"]');
if(!available)console.log(JSON.stringify({available}));else{
click('lf-action:quote|'+id);type('lf-price','50');type('lf-source','Manual journal');save();const first=screenText();click('lf-action:quote|'+id);type('lf-price','70');type('lf-source','Corrected journal');save();
console.log(JSON.stringify({available,first,text:screenText(),balance:balance(),qty:run('lfPositionRead(LF.by[budKey()].position[0]).qty'),count:run('LF.by[budKey()].position[0].quotes.length'),ledger:run('REC.ledger.length')}));}
""")
        self.assertTrue(data['available'])
        self.assertIn('€50.00',data['first'])
        self.assertIn('€70.00',data['text'])
        self.assertEqual((data['balance'],data['count'],data['ledger']),(100000,2,0))
        self.assertEqual(data['qty'],'2000000')

    def test_noncash_asset_growth_snapshot_and_source_change_are_separate(self):
        data=browser(LIFE+"""
life('asset');const available=!!q('[data-action="lf-new:asset"]');if(!available)console.log(JSON.stringify({available}));else{
click('lf-new:asset');type('lf-name','Equipment');type('lf-value','100.00');type('lf-source','Own estimate');save();const id=run('LF.by[budKey()].asset[0].id');
click('lf-action:growth|'+id);type('lf-starting','100.00');type('lf-horizon','24');save();const estimate=screenText();click('lf-menu:asset|'+id);click('lf-edit:asset|'+id);type('lf-value','120.00');save();
console.log(JSON.stringify({available,estimate,text:screenText(),balance:balance(),count:run('REC.ledger.length')}));}
""")
        self.assertTrue(data['available'])
        self.assertIn('€100.00',data['estimate'])
        self.assertIn('Source changed',data['text'])
        self.assertEqual((data['balance'],data['count']),(100000,0))

class CapitalIntegrationTests(unittest.TestCase):
    def test_linked_identity_counts_once_and_conflict_is_incomplete(self):
        data=browser(LIFE+"""
run("S.screen='capital';render()");click('add-account');type('rec-acct-name','Loan account');click('rec-acct-type:credit');type('rec-acct-balance','-30.00');click('rec-acct-save');
create('debt');type('lf-name','Linked loan');type('lf-principal','30.00');type('lf-linked',run("recAcctByName('Loan account').key"));save();click('lf-capital');const first=screenText();
create('asset');type('lf-name','Duplicate loan');type('lf-direction','liability');type('lf-value','20.00');type('lf-source','Own note');type('lf-economic','account:'+run("recAcctByName('Loan account').key"));save();click('lf-capital');
console.log(JSON.stringify({first,text:screenText(),balance:balance()}));
""")
        self.assertIn('€970.00',data['first'])
        self.assertIn('Conflicting economic identity',data['text'])
        self.assertEqual(data['balance'],100000)

    def test_managed_trade_record_edit_returns_to_its_history(self):
        data=browser(LIFE+"""
create('position');type('lf-name','Fund');save();const id=run('LF.by[budKey()].position[0].id');click('lf-action:buy|'+id);type('lf-quantity','2');type('lf-price','50');save();
home();const rid=run('REC.ledger[0].id');click('record:'+rid);click('record-edit');
console.log(JSON.stringify({owner:!!q('[data-action="lf-trade-reverse:'+id+'|'+run('LF.by[budKey()].position[0].events[0].id')+'"]'),balance:balance(),count:run('REC.ledger.length')}));
""")
        self.assertTrue(data['owner'])
        self.assertEqual((data['balance'],data['count']),(90000,1))

class WorkJourneyTests(unittest.TestCase):
    def test_shift_pay_receipt_and_correction_have_separate_effects(self):
        data=browser(LIFE+"""
life('job');const available=!!q('[data-action="lf-new:job"]');if(!available)console.log(JSON.stringify({available}));else{
click('lf-new:job');type('lf-name','Workshop');type('lf-rateAmount','10.00');type('lf-deduction','10');save();const id=run('LF.by[budKey()].job[0].id');
click('lf-action:shift|'+id);type('lf-start','2026-09-24T09:00');type('lf-end','2026-09-24T17:00');type('lf-overtime','2');type('lf-multiplier','1.5');save();const estimated=screenText(),before=balance();
click('lf-action:receipt|'+id);type('lf-amount','81.00');save();const paid=balance();q('[data-action^="lf-shift-edit:"]').click();type('lf-end','2026-09-24T18:00');save();
console.log(JSON.stringify({available,estimated,before,paid,text:screenText(),count:run('REC.ledger.length')}));}
""")
        self.assertTrue(data['available'])
        self.assertIn('€90.00',data['estimated'])
        self.assertIn('€81.00',data['estimated'])
        self.assertEqual((data['before'],data['paid'],data['count']),(100000,108100,1))
        self.assertIn('€100.00',data['text'])
        self.assertIn('€90.00',data['text'])

    def test_break_overlap_zero_pay_and_purchase_hours_boundaries(self):
        data=browser(LIFE+"""
create('job');const available=!!q('#lf-rateAmount');if(!available)console.log(JSON.stringify({available}));else{
type('lf-name','Project');type('lf-rateAmount','10.00');save();const id=run('LF.by[budKey()].job[0].id');
click('lf-action:shift|'+id);type('lf-start','2026-09-24T09:00');type('lf-end','2026-09-24T17:00');type('lf-break','500');const invalid=q('#rec-why').textContent;type('lf-break','0');save();
click('lf-action:shift|'+id);type('lf-start','2026-09-24T16:00');type('lf-end','2026-09-24T18:00');const overlap=q('#rec-why').textContent;click('lf-cancel');click('p1-discard');
click('lf-action:hours|'+id);type('lf-price','100.00');save();console.log(JSON.stringify({available,invalid,overlap,text:screenText(),balance:balance()}));}
""")
        self.assertTrue(data['available'])
        self.assertIn('break',data['invalid'].lower())
        self.assertIn('overlap',data['overlap'].lower())
        self.assertIn('10',data['text'])
        self.assertEqual(data['balance'],100000)

class BusinessJourneyTests(unittest.TestCase):
    def test_clients_actuals_invoice_and_tax_summary_exclude_personal_records(self):
        data=browser(LIFE+"""
addExpense('Personal basket','30.00');create('business');const available=!!q('#lf-taxRate');if(!available)console.log(JSON.stringify({available}));else{
type('lf-name','Studio');type('lf-taxRate','10');save();const id=run('LF.by[budKey()].business[0].id');
click('lf-action:client|'+id);type('lf-clientName','Client A');save();const client=run('LF.by[budKey()].business[0].clients[0].id');
const actual=(kind,amount)=>{click('lf-action:actual|'+id);type('lf-kind',kind);type('lf-amount',amount);type('lf-client',client);type('lf-classification','taxable');save();};actual('income','100.00');actual('expense','20.00');
const text=screenText();click('lf-action:invoice|'+id);type('lf-title','Unpaid request');type('lf-amount','200.00');type('lf-client',client);save();const before=balance();click('lf-export:'+id);const csv=dialog();
console.log(JSON.stringify({available,text,before,after:balance(),csv,count:run('REC.ledger.length')}));}
""")
        self.assertTrue(data['available'])
        for amount in ('€100.00','€20.00','€80.00','€8.00'):
            self.assertIn(amount,data['text'])
        self.assertEqual((data['before'],data['after'],data['count']),(105000,105000,3))
        self.assertNotIn('Personal basket',data['csv'])
        self.assertIn('Client A',data['csv'])

    def test_explicit_allocation_caps_and_unknown_tax_are_visible(self):
        data=browser(LIFE+"""
const actual=addExpense('Shared cost','100.00');create('business');const available=!!q('#lf-taxRate');if(!available)console.log(JSON.stringify({available}));else{
type('lf-name','First');save();const first=run('LF.by[budKey()].business[0].id');click('lf-action:link|'+first);type('lf-actual',actual);type('lf-amount','70.00');type('lf-kind','expense');type('lf-classification','taxable');save();const one=screenText();
create('business');type('lf-name','Second');save();const second=run('LF.by[budKey()].business[1].id');click('lf-action:link|'+second);type('lf-actual',actual);type('lf-amount','40.00');type('lf-kind','expense');const bad=q('#rec-why').textContent;
console.log(JSON.stringify({available,one,bad,balance:balance(),count:run('REC.ledger.length')}));}
""")
        self.assertTrue(data['available'])
        self.assertIn('Tax inputs unresolved',data['one'])
        self.assertIn('coverage',data['bad'].lower())
        self.assertEqual((data['balance'],data['count']),(90000,1))

class ShoppingJourneyTests(unittest.TestCase):
    def test_basket_estimate_checkout_failure_retry_and_completion_post_once(self):
        data=browser(LIFE+"""
create('list');const available=!!q('#lf-name');if(!available)console.log(JSON.stringify({available}));else{
type('lf-name','Market basket');save();const id=run('LF.by[budKey()].list[0].id');click('lf-action:item|'+id);type('lf-itemName','Apples');type('lf-quantity','2');type('lf-price','10.00');type('lf-discount','2.00');type('lf-tax','10');type('lf-checked','yes');save();const basket=screenText(),before=balance();
click('lf-action:checkout|'+id);type('lf-amount','19.80');click('lf-review');run('REC.panel.fail=true');click('lf-apply');const failed=balance();run('REC.panel.fail=false');click('lf-apply');const after=balance();click('lf-action:checkout|'+id);const again=dialog();
console.log(JSON.stringify({available,basket,before,failed,after,again,count:run('REC.ledger.length')}));}
""")
        self.assertTrue(data['available'])
        self.assertIn('€19.80',data['basket'])
        self.assertEqual((data['before'],data['failed'],data['after'],data['count']),(100000,100000,98020,1))
        self.assertIn('already',data['again'].lower())

    def test_unknown_price_zero_price_checks_and_activity_fallback_preserve_list(self):
        data=browser(LIFE+"""
create('list');type('lf-name','Groceries');save();const id=run('LF.by[budKey()].list[0].id');click('lf-action:item|'+id);type('lf-itemName','Unknown item');type('lf-checked','yes');save();const unknown=screenText();
click('lf-action:item|'+id);type('lf-itemName','Free item');type('lf-price','0.00');type('lf-checked','yes');save();click('lf-activity:list|'+id);const denied=dialog();click('close');
console.log(JSON.stringify({unknown,denied,text:screenText(),balance:balance(),count:run('REC.ledger.length')}));
""")
        self.assertIn('Price unknown',data['unknown'])
        self.assertIn('Live Activity unavailable',data['denied'])
        self.assertIn('Free item',data['text'])
        self.assertEqual((data['balance'],data['count']),(100000,0))

class HabitJourneyTests(unittest.TestCase):
    def test_avoided_slots_correction_and_pause_do_not_create_received_money(self):
        data=browser(LIFE+"""
life('habit');const available=!!q('[data-action="lf-new:habit"]');if(!available)console.log(JSON.stringify({available}));else{
click('lf-new:habit');type('lf-name','Coffee pause');type('lf-baseline','5.00');type('lf-startDate','2026-09-22');save();const id=run('LF.by[budKey()].habit[0].id');
const event=(date,state)=>{click('lf-occurrence:'+id+'|'+date);type('lf-outcome',state);save();};event('2026-09-22','avoided');event('2026-09-23','avoided');event('2026-09-24','avoided');const avoided=screenText();event('2026-09-23','consumed');const corrected=screenText();click('lf-habit-pause:'+id);const paused=screenText();
console.log(JSON.stringify({available,avoided,corrected,paused,balance:balance(),count:run('REC.ledger.length')}));}
""")
        self.assertTrue(data['available'])
        self.assertIn('€15.00',data['avoided'])
        self.assertIn('€10.00',data['corrected'])
        self.assertIn('Paused',data['paused'])
        self.assertEqual((data['balance'],data['count']),(100000,0))

    def test_unknown_baseline_and_weekend_window_use_actuals_without_a_saving_claim(self):
        data=browser(LIFE+"""
create('habit');const available=!!q('#lf-baseline');if(!available)console.log(JSON.stringify({available}));else{
type('lf-name','Weekend');type('lf-windowBudget','30.00');type('lf-windowFrom','2026-09-24');type('lf-windowTo','2026-09-26');save();const id=run('LF.by[budKey()].habit[0].id');click('lf-occurrence:'+id+'|2026-09-24');type('lf-outcome','avoided');save();const unknown=screenText();
home();addExpense('Weekend food','12.00');detail('habit',id);click('lf-activity:habit|'+id);const activity=dialog();click('close');console.log(JSON.stringify({available,unknown,activity,text:screenText(),balance:balance()}));}
""")
        self.assertTrue(data['available'])
        self.assertIn('Baseline or estimate unknown',data['unknown'])
        self.assertIn('€18.00',data['text'])
        self.assertEqual(data['balance'],98800)

class WarrantyJourneyTests(unittest.TestCase):
    def test_purchase_proof_dates_and_expiry_do_not_create_another_expense(self):
        data=browser(LIFE+"""
const actual=addExpense('Device','60.00');create('item');const available=!!q('#lf-actual');if(!available)console.log(JSON.stringify({available}));else{
type('lf-name','Device');type('lf-actual',actual);type('lf-warrantyStart','2026-09-01');type('lf-warrantyEnd','2026-09-24');type('lf-terms','Manufacturer statement');type('lf-proof','receipt.pdf');save();const id=run('LF.by[budKey()].item[0].id'),last=screenText();
click('lf-proof:'+id);const proof=dialog();click('close');click('lf-menu:item|'+id);click('lf-edit:item|'+id);type('lf-warrantyEnd','2026-09-23');save();
console.log(JSON.stringify({available,last,proof,text:screenText(),balance:balance(),count:run('REC.ledger.length')}));}
""")
        self.assertTrue(data['available'])
        self.assertIn('0 days',data['last'])
        self.assertIn('receipt.pdf',data['proof'])
        self.assertIn('Expired',data['text'])
        self.assertEqual((data['balance'],data['count']),(94000,1))

    def test_wishlist_bought_requires_actual_and_missing_terms_remain_unknown(self):
        data=browser(LIFE+"""
life('item');const wish=!!q('[data-action="lf-wishlist"]');if(!wish)console.log(JSON.stringify({wish}));else{
click('lf-wishlist');click('pln-new');type('pln-name','Tablet');type('pln-price','100.00');click('pln-save');const plan=run('plnList().at(-1).id');
life('item');click('lf-wishlist');click('lf-wish-bought:'+plan);type('lf-name','Tablet');const missing=q('#rec-why').textContent;click('lf-cancel');if(q('[data-action="p1-discard"]'))click('p1-discard');home();const actual=addExpense('Tablet','90.00');
life('item');click('lf-wishlist');click('lf-wish-bought:'+plan);type('lf-name','Tablet');type('lf-actual',actual);save();const text=screenText();
console.log(JSON.stringify({wish,missing,text,balance:balance(),count:run('REC.ledger.length'),status:run('plnList().at(-1).wishlistStatus')}));}
""")
        self.assertTrue(data['wish'])
        self.assertIn('confirmed purchase',data['missing'].lower())
        self.assertIn('Warranty terms unknown',data['text'])
        self.assertEqual((data['balance'],data['count'],data['status']),(91000,1,'bought'))

class LifeRecoveryTests(unittest.TestCase):
    def test_shared_role_and_foreign_space_confirmation_preserve_cash_and_input(self):
        data=browser(LIFE.replace("setupSpace('fresh')","setupSpace('shared')")+"""
create('goal');type('lf-name','Private target');type('lf-target','500.00');save();const id=run('LF.by[budKey()].goal[0].id');click('lf-action:contribute|'+id);type('lf-amount','100.00');click('lf-review');
run("stSpace().members.find(m=>m.id==='you').role='Viewer'");click('lf-apply');const viewer={text:dialog(),input:run('LF.draft.form.amount'),pool:run('budFundingRead().unassigned')};
run("stSpace().members=stSpace().members.filter(m=>m.id!=='you');render()");const removed=dialog();
run("ST.space='personal';render()");run("ACTION_HANDLERS['lf-apply']()");console.log(JSON.stringify({viewer,removed,foreign:dialog(),count:run('LF.ops.length')}));
""")
        self.assertIn('Access changed',data['viewer']['text'])
        self.assertEqual((data['viewer']['input'],data['viewer']['pool']),("100.00",100000))
        self.assertNotIn('€100.00',data['removed'])
        self.assertNotIn('Private target',data['foreign'])
        self.assertEqual(data['count'],1)

    def test_stale_review_refresh_retry_and_escape_keep_input(self):
        data=browser(LIFE+"""
create('goal');type('lf-name','Reserve');type('lf-target','200.00');save();const id=run('LF.by[budKey()].goal[0].id');click('lf-action:contribute|'+id);type('lf-amount','50.00');click('lf-review');run('LF.by[budKey()].goal[0].rev++');click('lf-apply');const stale=dialog();click('lf-refresh');run('REC.panel.fail=true');click('lf-apply');const failed=run('budFundingRead().unassigned');run('REC.panel.fail=false');click('lf-apply');
click('lf-action:contribute|'+id);type('lf-amount','10.00');click('lf-cancel');q('.ask').dispatchEvent({type:'keydown',key:'Escape',preventDefault(){}});
console.log(JSON.stringify({stale,failed,pool:run('budFundingRead().unassigned'),input:run('LF.draft.form.amount'),count:run('LF.by[budKey()].goal[0].history.length'),alert:!!q('.ask')}));
""")
        self.assertIn('Review changed',data['stale'])
        self.assertEqual((data['failed'],data['pool']),(100000,95000))
        self.assertEqual((data['input'],data['count'],data['alert']),('10.00',1,False))

    def test_hidden_capital_and_russian_surfaces_preserve_typed_names(self):
        from test_root_mockup_p1 import no_english
        data=browser(LIFE+"""
create('position');type('lf-name','My fund');type('lf-openingQty','2');type('lf-openingCost','80.00');save();const id=run('LF.by[budKey()].position[0].id');click('lf-action:quote|'+id);type('lf-price','50');type('lf-source','My source');save();const visible=screenText();run("hiddenAmounts=true;S.profile='ipad11l';S.size='xxL';render()");const hidden=screenText();
click('lf-capital');const capital=screenText();console.log(JSON.stringify({visible,hidden,capital}));
""",lang='ru')
        self.assertEqual(no_english(data['visible'],('My','fund','source','FIFO')),[])
        for name in ('hidden','capital'):
            for amount in ('100,00','80,00','50 EUR'):
                self.assertNotIn(amount,data[name])
        self.assertIn('My fund',data['visible'])

class CompleteCommandTests(unittest.TestCase):
    def test_entered_priority_and_payment_pause_control_portfolio_without_cash(self):
        data=browser(LIFE+"""
const debt=(name,priority,paused)=>{create('debt');type('lf-name',name);type('lf-principal','100.00');type('lf-minimumPay','10.00');type('lf-priority',priority);if(paused){type('lf-pauseFrom','2026-09-24');type('lf-pauseThrough','2026-10-23');}save();return run('LF.by[budKey()].debt.at(-1).id');};
const first=debt('First','1',true),second=debt('Second','2',false);detail('debt',first);click('lf-action:payoff|'+first);type('lf-budget','50.00');type('lf-strategy','priority');save();
console.log(JSON.stringify({first,second,p:run('LF.by[budKey()].debt[0].payoff.payments'),balance:balance(),count:run('REC.ledger.length')}));
""")
        rows=lambda period:{p['debt']:p['total'] for p in data['p'] if p['period']==period}
        self.assertEqual(rows(0),{data['second']:5000})
        self.assertEqual(rows(1),{data['first']:4000,data['second']:1000})
        self.assertEqual((data['balance'],data['count']),(100000,0))

    def test_allocation_compares_targets_and_rejects_missing_or_zero_basis(self):
        data=browser(LIFE+"""
const holding=(name,price)=>{create('position');type('lf-name',name);type('lf-openingQty','1');type('lf-allocation','50');save();const id=run('LF.by[budKey()].position.at(-1).id');click('lf-action:quote|'+id);type('lf-price',price);type('lf-source','Manual');save();return id;};
const a=holding('A','60'),b=holding('B','40');click('lf-allocation');const valid=screenText(),weights=run('lfAllocationRead().lines');detail('position',b);click('lf-action:quote|'+b);type('lf-price','0');type('lf-source','Correction');save();detail('position',a);click('lf-action:quote|'+a);type('lf-price','0');type('lf-source','Correction');save();click('lf-allocation');const zero=screenText();
create('position');type('lf-name','Unpriced');type('lf-openingQty','1');save();click('lf-allocation');console.log(JSON.stringify({valid,weights,zero,missing:screenText(),balance:balance()}));
""")
        self.assertEqual([(x['weight'],x['adjustment']) for x in data['weights']],[(600000,-1000),(400000,1000)])
        self.assertIn('Current weight',data['valid'])
        self.assertIn('Zero portfolio total',data['zero'])
        self.assertIn('Price not set',data['missing'])
        self.assertEqual(data['balance'],100000)

    def test_job_list_follows_entered_order_after_edit(self):
        data=browser(LIFE+"""
for(const [name,order]of [['Second','2'],['First','1']]){create('job');type('lf-name',name);type('lf-order',order);save();}life('job');const before=screenText();const id=run('LF.by[budKey()].job[0].id');detail('job',id);click('lf-menu:job|'+id);click('lf-edit:job|'+id);type('lf-order','0');save();life('job');console.log(JSON.stringify({before,after:screenText()}));
""")
        self.assertLess(data['before'].index('First'),data['before'].index('Second'))
        self.assertLess(data['after'].index('Second'),data['after'].index('First'))

    def test_excluded_tax_retains_cash_flow_and_client_edit_keeps_links(self):
        data=browser(LIFE+"""
create('business');type('lf-name','Studio');type('lf-taxRate','10');save();const id=run('LF.by[budKey()].business[0].id');click('lf-action:client|'+id);type('lf-clientName','Original');save();const client=run('LF.by[budKey()].business[0].clients[0].id');
for(const [amount,classification]of [['100.00','taxable'],['50.00','excluded']]){click('lf-action:actual|'+id);type('lf-amount',amount);type('lf-client',client);type('lf-classification',classification);save();}const amounts=run('lfBusinessRead(LF.by[budKey()].business[0])');click('lf-client-edit:'+id+'|'+client);type('lf-clientName','Updated');save();
console.log(JSON.stringify({income:amounts.income,tax:amounts.tax,text:screenText(),balance:balance(),links:run('LF.by[budKey()].business[0].allocations.map(a=>a.client)'),client}));
""")
        self.assertEqual((data['income'],data['tax'],data['balance']),(15000,1000,115000))
        self.assertEqual(data['links'],[data['client'],data['client']])
        self.assertIn('Updated',data['text'])
        self.assertNotIn('Original',data['text'])

    def test_older_habit_occurrences_are_reachable_and_correctable(self):
        data=browser(LIFE+"""
create('habit');type('lf-name','Coffee');type('lf-startDate','2026-08-01');type('lf-baseline','5.00');save();const id=run('LF.by[budKey()].habit[0].id');click('lf-habit-older:'+id);click('lf-occurrence:'+id+'|2026-08-01');type('lf-outcome','avoided');save();
console.log(JSON.stringify({text:screenText(),estimate:run('lfHabitRead(LF.by[budKey()].habit[0]).estimate'),balance:balance()}));
""")
        self.assertEqual((data['estimate'],data['balance']),(500,100000))
        self.assertIn('Occurrence history',data['text'])

class ValuationFixtureSourceTests(unittest.TestCase):
    def test_fixture_price_gap_and_long_name_open_the_same_owned_position(self):
        data=browser("""
run("selectReviewScenario('incomplete');S.screen='capital';render()");click('lf-open:position|lf-index');const missing=screenText();
run("selectReviewScenario('long');S.screen='capital';render()");click('lf-open:position|lf-index');const long=screenText();
run("selectReviewScenario('normal');S.screen='capital';render()");click('lf-open:position|lf-index');console.log(JSON.stringify({missing,long,normal:screenText()}));
""")
        self.assertIn('Price not set',data['missing'])
        self.assertIn('Incomplete',data['missing'])
        self.assertIn('household retirement investment',data['long'])
        self.assertIn('€1,124.00',data['normal'])
