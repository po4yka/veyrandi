"""Purchase-decision journeys through real mockup controls; no native acceptance claim."""
import unittest
from test_root_mockup_p1 import browser
from test_space_record_journeys import SETUP

PD_SETUP = SETUP + """
setupSpace('fresh');
const purchase=()=>{home();click('add');const route=q('[data-action="pd-check"]');if(!route)return false;route.click();return true;};
const check=(name='Headphones',price='90.00',cat='groceries')=>{purchase();type('pd-name',name);type('pd-price',price);type('pd-cat',cat);click('pd-show');};
const pdSave=()=>{click('pd-review');click('pd-apply');};
"""

class PurchaseCheckTests(unittest.TestCase):
    def test_check_has_equal_outcomes_missing_basis_recovery_and_dismisses_without_writes(self):
        data=browser(PD_SETUP+"""
const route=purchase();if(!route)console.log(JSON.stringify({route}));else{
type('pd-name','Headphones');type('pd-price','90.00');type('pd-cat','groceries');click('pd-show');const text=dialog();
const actions=qa('[data-action="pd-outcome:buy"], [data-action="pd-outcome:wait"], [data-action="pd-outcome:skip"]').map(x=>({a:x.dataset.action,cls:x.getAttribute('class')}));
click('pd-cancel');console.log(JSON.stringify({route,text,actions,balance:balance(),actuals:run('REC.ledger.length'),plans:run('plnList().length')}));}
""")
        self.assertTrue(data['route'])
        self.assertIn('Not available',data['text'])
        self.assertIn('Set a budget',data['text'])
        self.assertIn('Set a pay basis',data['text'])
        self.assertEqual([x['a'] for x in data['actions']],['pd-outcome:buy','pd-outcome:wait','pd-outcome:skip'])
        self.assertEqual(len({x['cls'] for x in data['actions']}),1)
        self.assertNotIn('primary',data['actions'][0]['cls'])
        self.assertEqual((data['balance'],data['actuals'],data['plans']),(100000,0,0))

class PurchaseWaitTests(unittest.TestCase):
    def test_wait_reflection_failed_save_and_dst_fixed_end_then_skip(self):
        data=browser(PD_SETUP+"""
run("PD.now='2026-10-22T19:30'");check('Travel camera','240.00');const available=!!q('[data-action="pd-outcome:wait"]');
if(!available)console.log(JSON.stringify({available}));else{click('pd-outcome:wait');click('pd-rating:4');type('pd-reasons','Replacement');click('pd-review');run('REC.panel.fail=true');click('pd-apply');const failed=dialog();run('REC.panel.fail=false');click('pd-apply');const id=run('plnList().at(-1).id'),wait=run('pdGet('+JSON.stringify(id)+').wait');
click('pd-decide:'+id);click('pd-rating:2');type('pd-outcome','skip');pdSave();console.log(JSON.stringify({available,failed,wait,text:screenText(),balance:balance(),count:run('REC.ledger.length')}));}
""")
        self.assertTrue(data['available'])
        self.assertIn('Could not save',data['failed'])
        self.assertEqual(data['wait']['end'],'2026-10-29T19:30')
        self.assertEqual(data['wait']['tier'],7)
        self.assertIn('Not spent',data['text'])
        self.assertIn('Decided before the wait ended',data['text'])
        self.assertEqual((data['balance'],data['count']),(100000,0))

class PurchaseFinanceTests(unittest.TestCase):
    def test_stated_financing_requires_interest_and_splits_minor_unit_remainder(self):
        data=browser(PD_SETUP+"""
purchase();type('pd-name','Printer');type('pd-price','100.00');type('pd-cat','groceries');type('pd-parts','yes');
const fields=!!q('#pd-interest');if(!fields)console.log(JSON.stringify({fields}));else{
type('pd-count','3');type('pd-first','2026-11-05');type('pd-fees','0.00');click('pd-show');const missing=dialog();
click('pd-edit-check');type('pd-interest','0.00');click('pd-show');const result=dialog();click('pd-installments');pdSave();
console.log(JSON.stringify({fields,missing,result,text:screenText(),balance:balance(),actuals:run('REC.ledger.length'),stages:run('pdPlans().at(-1).stages.map(s=>s.minor)')}));}
""")
        self.assertTrue(data['fields'])
        self.assertIn('Enter interest or 0',data['missing'])
        self.assertIn('€33.33',data['result'])
        self.assertIn('€33.34',data['result'])
        self.assertEqual(data['stages'],[3333,3333,3334])
        self.assertEqual((data['balance'],data['actuals']),(100000,0))

class PurchaseReviewTests(unittest.TestCase):
    def test_review_return_validation_refund_route_and_delete_remove_pattern_answer(self):
        data=browser(PD_SETUP+"""
const id=addExpense('Museum pass','50.00');click('record:'+id);const route=!!q('[data-action="pd-record-review:'+id+'"]');if(!route)console.log(JSON.stringify({route}));else{
click('pd-record-review:'+id);type('pd-answer','not-worth');type('pd-reasons','Not used');pdSave();click('pd-record-return:'+id);type('pd-returnBy','2026-09-20');const invalid=q('#rec-why').textContent;
type('pd-returnBy','2026-10-08');pdSave();const reminder=screenText();click('pd-record-review:'+id);click('pd-refund:'+id);const refund=dialog();run('closeSheet(true)');
run('TRASHED.add('+JSON.stringify(id)+');UI.sheet=null;UI.page="pd-patterns";render()');console.log(JSON.stringify({route,invalid,reminder,refund,text:screenText(),balance:balance()}));}
""")
        self.assertTrue(data['route'])
        self.assertIn('before the purchase date',data['invalid'])
        self.assertIn('2026-10-06',data['reminder'])
        self.assertIn('Refund',data['refund'])
        self.assertIn('0 of 5 answers',data['text'])
        self.assertEqual(data['balance'],100000)

class PurchaseRuleTests(unittest.TestCase):
    def test_commitment_loosen_delay_cancel_and_stricter_change(self):
        data=browser(PD_SETUP+"""
run("UI.page='pd-hub';render()");click('pd-rules');const route=!!q('[data-action="pd-new-rule"]');if(!route)console.log(JSON.stringify({route}));else{
click('pd-new-rule');type('pd-kind','cap');type('pd-cat','groceries');type('pd-amount','100.00');pdSave();const id=run('pdStore().rules[0].id');
click('pd-rule:'+id);type('pd-amount','150.00');pdSave();const pending=screenText();click('pd-cancel-rule:'+id);pdSave();const cancelled=screenText();click('pd-rule:'+id);type('pd-amount','80.00');pdSave();const strict=screenText();
console.log(JSON.stringify({route,pending,cancelled,strict,balance:balance(),actuals:run('REC.ledger.length')}));}
""")
        self.assertTrue(data['route'])
        self.assertIn('48 hours',data['pending'])
        self.assertIn('€100.00',data['pending'])
        self.assertNotIn('Cancel change',data['cancelled'])
        self.assertIn('€80.00',data['strict'])
        self.assertEqual((data['balance'],data['actuals']),(100000,0))

    def test_challenge_actual_unknown_and_deletion_precedence(self):
        data=browser(PD_SETUP+"""
run("UI.page='pd-hub';render()");click('pd-challenges');const route=!!q('[data-action="pd-new-challenge"]');if(!route)console.log(JSON.stringify({route}));else{
click('pd-new-challenge');type('pd-name','Groceries week');type('pd-from','2026-09-20');type('pd-through','2026-09-30');type('pd-scope','category');type('pd-value','groceries');type('pd-allowance','0.00');pdSave();const clean=screenText();
home();const id=addExpense('Market','12.50');run("UI.page='pd-challenges';render()");const over=screenText();run('TRASHED.add('+JSON.stringify(id)+');render()');const restored=screenText();
console.log(JSON.stringify({route,clean,over,restored,balance:balance()}));}
""")
        self.assertTrue(data['route'])
        self.assertIn('On track',data['clean'])
        self.assertIn('Over',data['over'])
        self.assertIn('Market',data['over'])
        self.assertIn('On track',data['restored'])
        self.assertEqual(data['balance'],100000)

class PurchaseSystemTests(unittest.TestCase):
    def test_snippet_cancel_and_wallet_repeat_decline_timeout_have_no_actual_effect(self):
        data=browser(PD_SETUP+"""
run("UI.page='pd-hub';render()");click('pd-system');const route=!!q('[data-action="pd-intent"]');if(!route)console.log(JSON.stringify({route}));else{
click('pd-intent');type('pd-name','Headphones');type('pd-price','90.00');type('pd-cat','groceries');click('pd-show');click('pd-outcome:wait');const confirmation=dialog();click('pd-cancel');
const wallet=(event,state)=>{run("UI.page='pd-system';UI.sheet=null;render()");click('pd-wallet');type('pd-event',event);type('pd-status',state);type('pd-price','42.80');type('pd-name','Cafe Lumen');type('pd-cat','groceries');pdSave();};
wallet('tap-1','declined');const first=screenText();wallet('tap-1','declined');const count=run('pdStore().drafts.length');wallet('tap-2','timeout');const afterTimeout=run('pdStore().drafts.length');click('pd-wallet-review:'+run('pdStore().drafts[0].id'));type('pd-resolution','reject');pdSave();
console.log(JSON.stringify({route,confirmation,first,count,afterTimeout,balance:balance(),plans:run('plnList().length'),actuals:run('REC.ledger.length'),pending:run('pdStore().drafts.filter(d=>d.state==="pending").length')}));}
""")
        self.assertTrue(data['route'])
        self.assertIn('Confirm',data['confirmation'])
        self.assertIn('Not confirmed',data['first'])
        self.assertEqual((data['count'],data['afterTimeout']),(1,1))
        self.assertEqual((data['balance'],data['plans'],data['actuals'],data['pending']),(100000,0,0,0))

class PurchaseOutcomeTests(unittest.TestCase):
    def test_buy_candidates_do_not_post_and_confirm_variance_once(self):
        data=browser(PD_SETUP+"""
const add=(amount,date)=>{home();click('add');click('entry:Expense');type('entry-payee','Travel camera');type('entry-amount',amount);type('entry-date',date);click('entry-cat:groceries');click('entry-save');const id=run('REC.ledger.at(-1).id');click('rec-done');return id;};
const eligible=add('228.00','2026-10-30'),outside=add('270.00','2026-10-30'),early=add('228.00','2026-10-21');run("PD.now='2026-10-22T19:30'");check('Travel camera','240.00');click('pd-outcome:wait');pdSave();const id=run('pdPlans().at(-1).id');
run("PD.now='2026-10-30T19:30';render()");click('pd-buy-plan:'+id);const offered=qa('[data-action^="pd-match:"]').map(e=>e.dataset.action);const before=run('REC.ledger.length');click('pd-match:'+eligible);run('REC.panel.fail=true');click('pd-apply');const failed=run('pdGet('+JSON.stringify(id)+').decision');run('REC.panel.fail=false');click('pd-apply');const text=screenText();
console.log(JSON.stringify({offered,eligible,outside,early,before,after:run('REC.ledger.length'),failed,text,links:run('OCC.links.filter(l=>l.rec==='+JSON.stringify(eligible)+').length')}));
""")
        self.assertEqual(data['offered'],['pd-match:'+data['eligible']])
        self.assertIsNone(data['failed'])
        self.assertEqual((data['before'],data['after'],data['links']),(3,3,1))
        self.assertIn('−€12.00',data['text'])
        self.assertIn('Bought',data['text'])

    def test_add_new_expense_requires_separate_match_confirmation_and_skip_below_first_tier(self):
        data=browser(PD_SETUP+"""
check('Book','20.00');const wait=!!q('[data-action="pd-outcome:wait"]');click('pd-outcome:buy');click('pd-add-new');click('entry-save');const id=run('REC.ledger.at(-1).id');click('rec-done');click('record:'+id);const route=!!q('[data-action="pd-new-match"]');if(route){click('pd-new-match');click('pd-apply');}
console.log(JSON.stringify({wait,route,count:run('REC.ledger.length'),plans:run('pdPlans().length'),text:screenText(),balance:balance()}));
""")
        self.assertFalse(data['wait'])
        self.assertTrue(data['route'])
        self.assertEqual((data['count'],data['plans'],data['balance']),(1,1,98000))
        self.assertIn('Bought',data['text'])

    def test_skip_funding_failure_and_confirmation_keep_estimate_and_cash_separate(self):
        data=browser(PD_SETUP+"""
run("UI.page='lf-list:goal';render()");click('lf-new:goal');type('lf-name','Bike');type('lf-target','2000.00');type('lf-opening','100.00');click('lf-review');click('lf-apply');const goal=run('lfRows("goal")[0].id');
check('Camera','240.00');click('pd-outcome:skip');pdSave();const id=run('pdPlans().at(-1).id');click('pd-goal:'+id);click('pd-goal-pick:'+id+'|'+goal);type('lf-amount','200.00');click('lf-review');run('REC.panel.fail=true');click('lf-apply');const failed=run('lfRows("goal")[0].balance');run('REC.panel.fail=false');click('lf-apply');
console.log(JSON.stringify({failed,goal:run('lfRows("goal")[0].balance'),text:screenText(),balance:balance(),actuals:run('REC.ledger.length')}));
""")
        self.assertEqual(data['failed'],10000)
        self.assertEqual(data['goal'],30000)
        self.assertIn('Not spent',data['text'])  # R3B-08: no repeated word estimate
        self.assertIn('€240.00',data['text'])
        self.assertIn('€200.00',data['text'])
        self.assertEqual((data['balance'],data['actuals']),(100000,0))

class PurchaseBoundaryTests(unittest.TestCase):
    def test_budget_work_hours_and_annual_cost_use_exact_entered_basis(self):
        data=browser(PD_SETUP.replace("type('st-balance','1000.00')","type('st-balance','620.00')")+"""
openEditor();click('bud-add');click('bud-pick:groceries');type('bud-limit','50.00');click('bud-env-done');click('bud-save');
run("UI.page='pd-rules';UI.sheet=null;render()");click('pd-basis');type('pd-hourly','18.00');type('pd-source','Net payslip');type('pd-date','2026-09-01');pdSave();
check();const text=dialog();click('pd-edit-check');type('pd-price','9.99');type('pd-repeat','month');click('pd-show');const annual=dialog();console.log(JSON.stringify({text,annual,balance:balance(),actuals:run('REC.ledger.length')}));
""")
        self.assertIn('Over by',data['text'])
        self.assertIn('€40.00',data['text'])
        self.assertIn('5 hours',data['text'])
        self.assertIn('€119.88',data['annual'])
        self.assertEqual((data['balance'],data['actuals']),(62000,0))

    def test_read_only_and_hidden_sources_do_not_write_or_disclose(self):
        data=browser(PD_SETUP+"""
check('Private camera','90.00');run('hiddenAmounts=true;render()');const privateText=dialog();run("hiddenAmounts=false;stSetSpaces('persisted');ST.space='home';stSpace().members.find(m=>m.id==='you').role='Viewer';PD.draft=null;UI.sheet=null;UI.page='pd-rules';render()");const writable=!!q('[data-action="pd-new-rule"]');run("ACTION_HANDLERS['pd-new-rule']()");
console.log(JSON.stringify({privateText,writable,opened:run('PD.draft!=null'),actuals:run('REC.ledger.length')}));
""")
        self.assertNotIn('90.00',data['privateText'])
        self.assertFalse(data['writable'])
        self.assertFalse(data['opened'])
        self.assertEqual(data['actuals'],0)

    def test_stale_check_review_preserves_input_until_refreshed(self):
        data=browser(PD_SETUP+"""
check('Camera','240.00');click('pd-outcome:skip');click('pd-review');run("pdStore().basis.source='Changed source'");click('pd-apply');const stale=dialog(),before=run('plnList().length');click('pd-refresh');click('pd-apply');console.log(JSON.stringify({stale,before,plans:run('plnList().length'),balance:balance()}));
""")
        self.assertIn('Review changed',data['stale'])
        self.assertEqual((data['before'],data['plans'],data['balance']),(0,1,100000))

    def test_patterns_minimum_five_and_record_filter_recompute_after_deletion(self):
        data=browser(PD_SETUP+"""
const ids=[];for(let i=0;i<5;i++){home();const id=addExpense('Evening market '+i,'50.00');ids.push(id);click('record:'+id);click('pd-record-review:'+id);type('pd-answer',i<4?'not-worth':'worth');pdSave();}
run("UI.page='pd-patterns';render()");const complete=screenText();q('[data-action^="pd-pattern-records:"]').click();const records=screenText();run('TRASHED.add('+JSON.stringify(ids[0])+');UI.page="pd-patterns";render()');console.log(JSON.stringify({complete,records,partial:screenText(),count:run('REC.ledger.length')}));
""")
        self.assertIn('80%',data['complete'])
        self.assertIn('Evening market',data['records'])
        self.assertIn('4 of 5 answers',data['partial'])
        self.assertNotIn('80%',data['partial'])
        self.assertEqual(data['count'],5)

    def test_wallet_pending_makes_challenge_unknown_and_confirmation_has_one_cash_effect(self):
        data=browser(PD_SETUP+"""
run("UI.page='pd-hub';render()");click('pd-challenges');click('pd-new-challenge');type('pd-name','Groceries week');type('pd-from','2026-09-20');type('pd-through','2026-09-30');type('pd-scope','category');type('pd-value','groceries');type('pd-allowance','50.00');pdSave();
run("UI.page='pd-system';render()");click('pd-wallet');type('pd-event','tap');type('pd-status','received');type('pd-price','32.00');type('pd-name','Market');type('pd-cat','groceries');pdSave();run("UI.page='pd-challenges';render()");const unknown=screenText();
run("UI.page='pd-system';render()");click('pd-wallet-review:'+run('pdStore().drafts[0].id'));pdSave();click('entry-save');click('rec-done');run("UI.page='pd-challenges';render()");console.log(JSON.stringify({unknown,confirmed:screenText(),balance:balance(),actuals:run('REC.ledger.length')}));
""")
        self.assertIn('Unknown',data['unknown'])
        self.assertIn('1 drafts to review',data['unknown'])
        self.assertIn('On track',data['confirmed'])
        self.assertIn('€18.00',data['confirmed'])
        self.assertEqual((data['balance'],data['actuals']),(96800,1))

class InstallmentSettlementTests(unittest.TestCase):
    def test_installment_payment_posts_principal_once_without_another_expense(self):
        data=browser(PD_SETUP+"""
purchase();type('pd-name','Printer');type('pd-price','100.00');type('pd-cat','groceries');type('pd-parts','yes');type('pd-count','3');type('pd-fees','0.00');type('pd-interest','0.00');click('pd-show');click('pd-installments');pdSave();const id=run('pdPlans().at(-1).id');
click('pln-pay:'+id);const settlement=!!q('#pd-account');if(settlement){pdSave();}console.log(JSON.stringify({settlement,balance:balance(),actuals:run('REC.ledger.length'),spending:run('recActualSum(lfRecords(),-1)'),paid:run('plnPaid(pdGet('+JSON.stringify(id)+'))')}));
""")
        self.assertTrue(data['settlement'])
        self.assertEqual((data['balance'],data['actuals'],data['spending'],data['paid']),(96667,1,0,3333))

class PurchaseEntryCoverageTests(unittest.TestCase):
    def test_analytics_entry_is_visible_and_installment_schedule_is_editable(self):
        data=browser(PD_SETUP+"""
run("S.screen='analytics';UI.page=null;render()");const analytics=!!q('[data-action="pd-reviews"]');purchase();type('pd-name','Desk');type('pd-price','600.00');type('pd-cat','groceries');type('pd-parts','yes');
const schedule=!!q('#pd-frequency');if(schedule){type('pd-frequency','custom');type('pd-dates','2026-11-05,2026-12-05,2027-01-05,2027-02-05');type('pd-fees','24.00');type('pd-interest','0.00');click('pd-show');}console.log(JSON.stringify({analytics,schedule,text:dialog(),actuals:run('REC.ledger.length')}));
""")
        self.assertTrue(data['analytics'])
        self.assertTrue(data['schedule'])
        self.assertIn('€624.00',data['text'])
        self.assertIn('€156.00',data['text'])
        self.assertIn('2027-02-05',data['text'])
        self.assertEqual(data['actuals'],0)
