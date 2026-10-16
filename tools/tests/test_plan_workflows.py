"""Executable plan journeys; synthetic HTML evidence does not prove native acceptance."""
import unittest

from test_root_mockup_p1 import browser
from test_space_record_journeys import SETUP

PLAN = SETUP + """
setupSpace('fresh');
const plans=()=>{run("UI.page=null;UI.sheet=null;UI.menu=null;S.screen='planning';render()");click('more');click('pln-open');};
const newPlan=(name,amount='100.00',due='2026-10-01',cat='groceries')=>{plans();click('pln-menu');click('pln-new');type('pln-name',name);type('pln-price',amount);click('pln-target:date');type('pln-date',due);click('pln-cat');click('pln-cat-set:'+cat);click('pln-save');return run('plnList().at(-1).id');};
const detail=id=>{plans();click('plan:'+id);};
const pxSave=()=>{click('px-review');click('px-apply');};
const names=()=>qa('[data-action^="plan:"]').map(e=>e.querySelector('.t')?.textContent||'');
"""

class PlanDiscoveryTests(unittest.TestCase):
    def test_search_combined_filters_and_clear_keep_current_book_and_cash(self):
        data=browser(PLAN+"""
const a=newPlan('Camera bag','100.00','2026-10-01','groceries'),b=newPlan('Rail pass','40.00','2026-11-01','transport');plans();
const available=!!q('#px-search');if(!available)console.log(JSON.stringify({available}));else{
type('px-search','CAMERA');const search=names();click('px-filters');type('px-status','active');type('px-category','groceries');type('px-from','2026-10-01');type('px-through','2026-10-31');click('px-filter-apply');const filtered=names();
type('px-search','Rail');const empty=screenText();click('px-clear');const all=names();
console.log(JSON.stringify({available,search,filtered,empty,all,balance:balance(),count:run('REC.ledger.length'),book:run('PX.filters[plnKey()].book')}));}
""")
        self.assertTrue(data['available'])
        self.assertEqual(data['search'],['Camera bag'])
        self.assertEqual(data['filtered'],['Camera bag'])
        self.assertIn('No matching plans',data['empty'])
        self.assertIn('Clear filters',data['empty'])
        self.assertEqual(data['all'],['Camera bag','Rail pass'])
        self.assertEqual((data['balance'],data['count']),(100000,0))
        self.assertEqual(data['book'],'personal:fresh')

    def test_filter_invalid_date_range_keeps_results_and_names_in_russian(self):
        data=browser(PLAN+"""
newPlan('Камера');plans();const available=!!q('#px-search');if(!available)console.log(JSON.stringify({available}));else{
click('px-filters');type('px-from','2026-11-01');type('px-through','2026-10-01');const off=q('#px-filter-apply').getAttribute('aria-disabled');click('px-filter-cancel');
console.log(JSON.stringify({available,off,names:names(),text:screenText(),balance:balance()}));}
""",lang='ru')
        self.assertTrue(data['available'])
        self.assertEqual(data['off'],'true')
        self.assertEqual(data['names'],['Камера'])
        self.assertNotIn('Filters',data['text'])
        self.assertEqual(data['balance'],100000)

class PlanLifecycleWorkflowTests(unittest.TestCase):
    def test_hold_reopen_archive_and_history_do_not_post_or_recreate_payments(self):
        data=browser(PLAN+"""
const id=newPlan('Camera');const available=!!q('[data-action="px-open:status|'+id+'"]');if(!available)console.log(JSON.stringify({available}));else{
click('px-open:status|'+id);type('px-status','hold');type('px-reason','Wait for quote');pxSave();const held=screenText();click('px-open:status|'+id);type('px-status','active');type('px-reason','Quote received');pxSave();
click('px-open:archive|'+id);pxSave();plans();const hidden=names();click('px-filters');type('px-archive','include');click('px-filter-apply');const visible=names();detail(id);const history=screenText();
console.log(JSON.stringify({available,held,hidden,visible,history,balance:balance(),count:run('REC.ledger.length')}));}
""")
        self.assertTrue(data['available'])
        self.assertIn('On hold',data['held'])
        self.assertEqual(data['hidden'],[])
        self.assertEqual(data['visible'],['Camera'])
        self.assertIn('Wait for quote',data['history'])
        self.assertIn('Quote received',data['history'])
        self.assertEqual((data['balance'],data['count']),(100000,0))

    def test_delivery_unpaid_stage_and_required_milestone_block_completion_until_reasoned_waiver(self):
        data=browser(PLAN+"""
const id=newPlan('Printer','100.00','2026-09-24');const available=!!q('[data-action="px-open:fulfil|'+id+'"]');if(!available)console.log(JSON.stringify({available}));else{
click('px-open:fulfil|'+id);type('px-state','delivered');type('px-evidence','Collected at shop');pxSave();
click('px-open:milestone|'+id);type('px-name','Keep receipt');type('px-required','yes');type('px-reminder','request');pxSave();const milestone=run('pxGet('+JSON.stringify(id)+').milestones[0].id');
click('px-open:status|'+id);type('px-status','completed');const blocked=q('#rec-why').textContent;click('px-cancel');click('p1-discard');
click('px-open:waive|'+id);type('px-reason','Seller waived payment');pxSave();
click('px-milestone:'+id+'|'+milestone);type('px-state','done');type('px-evidence','Receipt saved');pxSave();click('px-open:status|'+id);type('px-status','completed');pxSave();
console.log(JSON.stringify({available,blocked,text:screenText(),balance:balance(),count:run('REC.ledger.length')}));}
""")
        self.assertTrue(data['available'])
        self.assertIn('Required payment remains unsettled',data['blocked'])
        self.assertIn('Required milestone remains pending',data['blocked'])
        self.assertIn('Completed',data['text'])
        self.assertIn('Notification unavailable',data['text'])
        self.assertEqual((data['balance'],data['count']),(100000,0))

    def test_booked_fact_does_not_settle_and_failed_fact_retry_is_one_history_entry(self):
        data=browser(PLAN+"""
const id=newPlan('Tickets','40.00','2026-09-24');const available=!!q('[data-action="px-open:booking|'+id+'"]');if(!available)console.log(JSON.stringify({available}));else{
click('px-open:booking|'+id);type('px-evidence','Reservation A');click('px-review');run('REC.panel.fail=true');click('px-apply');const failed=screenText();run('REC.panel.fail=false');click('px-apply');
console.log(JSON.stringify({available,text:screenText(),count:run('pxGet('+JSON.stringify(id)+').history.filter(h=>h.kind==="booking").length'),paid:run('plnPaid(pxGet('+JSON.stringify(id)+'))'),balance:balance(),actuals:run('REC.ledger.length')}));}
""")
        self.assertTrue(data['available'])
        self.assertIn('Reservation A',data['text'])
        self.assertEqual((data['count'],data['paid'],data['balance'],data['actuals']),(1,0,100000,0))

class PlanAffordabilityTests(unittest.TestCase):
    def test_early_later_receipt_scenarios_are_retained_without_applying_deadline_or_cash(self):
        data=browser(PLAN.replace("type('st-balance','1000.00')","type('st-balance','100.00')")+"""
newPlan('Bill','30.00','2026-09-25');const id=newPlan('Camera','90.00','2026-09-26');const available=!!q('[data-action="px-open:scenario|'+id+'"]');if(!available)console.log(JSON.stringify({available}));else{
const scenario=(date,name)=>{click('px-open:scenario|'+id);type('px-name',name);type('px-paymentDate',date);type('px-income','50.00');type('px-incomeDate','2026-10-01');pxSave();return run('pxGet('+JSON.stringify(id)+').scenarios.at(-1).result');};
const early=scenario('2026-09-26','Early'),later=scenario('2026-10-02','Later');const p=run('pxGet('+JSON.stringify(id)+')');
console.log(JSON.stringify({available,early,later,date:p.target.date,balance:balance(),count:run('REC.ledger.length'),text:screenText()}));}
""")
        self.assertTrue(data['available'])
        self.assertEqual(data['early']['minimum'],-2000)
        self.assertEqual(data['later']['minimum'],3000)
        self.assertEqual(data['later']['end'],3000)
        self.assertEqual((data['date'],data['balance'],data['count']),('2026-09-26',10000,0))
        self.assertIn('Early',data['text'])
        self.assertIn('Later',data['text'])

    def test_undated_receipt_missing_price_and_stale_source_do_not_claim_affordability_or_apply(self):
        data=browser(PLAN+"""
const id=newPlan('Camera','90.00','2026-09-26');const available=!!q('[data-action="px-open:scenario|'+id+'"]');if(!available)console.log(JSON.stringify({available}));else{
click('px-open:scenario|'+id);type('px-name','Uncertain receipt');type('px-income','50.00');pxSave();const uncertain=run('pxGet('+JSON.stringify(id)+').scenarios[0]');
const snap=uncertain.id;click('px-scenario:'+id+'|'+snap);click('px-use-scenario:'+id+'|'+snap);click('px-review');
run("REC.sync=false;REC.panel.fail=true");click('px-apply');const failed=run('pxGet('+JSON.stringify(id)+').target.date');run('REC.panel.fail=false');run('pxGet('+JSON.stringify(id)+').priority="high"');click('px-apply');const conflict=dialog();
console.log(JSON.stringify({available,gaps:uncertain.result.gaps,complete:uncertain.result.complete,failed,conflict,balance:balance(),count:run('REC.ledger.length')}));}
""")
        self.assertTrue(data['available'])
        self.assertFalse(data['complete'])
        self.assertTrue(any('date' in x.lower() for x in data['gaps']))
        self.assertIn('Review changed',data['conflict'])
        self.assertEqual((data['failed'],data['balance'],data['count']),('2026-09-26',100000,0))

    def test_selected_scenario_date_is_applied_only_after_current_review(self):
        data=browser(PLAN+"""
const id=newPlan('Camera','90.00','2026-09-26');const available=!!q('[data-action="px-open:scenario|'+id+'"]');if(!available)console.log(JSON.stringify({available}));else{
click('px-open:scenario|'+id);type('px-name','Later');type('px-paymentDate','2026-10-02');type('px-priority','high');pxSave();const snap=run('pxGet('+JSON.stringify(id)+').scenarios[0].id');click('px-scenario:'+id+'|'+snap);click('px-use-scenario:'+id+'|'+snap);const before=run('pxGet('+JSON.stringify(id)+').target.date');pxSave();const p=run('pxGet('+JSON.stringify(id)+')');
console.log(JSON.stringify({available,before,date:p.target.date,priority:p.priority,balance:balance(),count:run('REC.ledger.length')}));}
""")
        self.assertTrue(data['available'])
        self.assertEqual((data['before'],data['date'],data['priority']),('2026-09-26','2026-10-02','high'))
        self.assertEqual((data['balance'],data['count']),(100000,0))

OPTIONS = """
const option=(id,name,initial,running,horizon='12',resale='0.00')=>{detail(id);click('px-open:option|'+id);type('px-name',name);type('px-horizon',horizon);type('px-resale',resale);pxSave();const op=run('pxGet('+JSON.stringify(id)+').options.at(-1).id');
click('px-add-cost:'+id+'|'+op);type('px-name','Initial cost');type('px-unit',initial);pxSave();if(running!==null){click('px-add-cost:'+id+'|'+op);type('px-name','Monthly running');type('px-unit',running);type('px-frequency','month');type('px-kind','running');pxSave();}return op;};
"""

class PlanComparisonTests(unittest.TestCase):
    def test_aligned_repair_replace_totals_work_hours_and_reviewed_selection_create_no_expense(self):
        data=browser(PLAN+OPTIONS+"""
const id=newPlan('Laptop');const available=!!q('[data-action="px-open:option|'+id+'"]');if(!available)console.log(JSON.stringify({available}));else{
const left=option(id,'Repair','100.00','10.00'),right=option(id,'Replace','200.00','2.00');detail(id);click('px-open:compare|'+id);type('px-left',left);type('px-right',right);type('px-basis','hourly');type('px-rate','10.00');pxSave();const result=run('pxGet('+JSON.stringify(id)+').comparisons[0]');
click('px-comparison:'+id+'|'+result.id);const text=screenText();click('px-choose:'+id+'|'+left);const before=run('pxGet('+JSON.stringify(id)+').selectedOption||null');pxSave();const p=run('pxGet('+JSON.stringify(id)+')');
console.log(JSON.stringify({available,result:result.result,text,before,chosen:p.selectedOption,left,balance:balance(),count:run('REC.ledger.length')}));}
""")
        self.assertTrue(data['available'])
        self.assertEqual((data['result']['left']['total'],data['result']['right']['total']),(22000,22400))
        self.assertEqual((data['result']['left']['hours'],data['result']['right']['hours']),(22,22.4))
        self.assertIsNone(data['before'])
        self.assertEqual(data['chosen'],data['left'])
        self.assertEqual((data['balance'],data['count']),(100000,0))

    def test_unknown_resale_and_earnings_stay_unavailable_and_different_horizons_require_alignment(self):
        data=browser(PLAN+OPTIONS+"""
const id=newPlan('Laptop');const available=!!q('[data-action="px-open:option|'+id+'"]');if(!available)console.log(JSON.stringify({available}));else{
const left=option(id,'Repair','100.00','10.00','12',''),right=option(id,'Replace','200.00','2.00','24','0.00');detail(id);click('px-open:compare|'+id);type('px-left',left);type('px-right',right);const mismatch=q('#rec-why').textContent;type('px-align','yes');type('px-horizon','12');pxSave();const c=run('pxGet('+JSON.stringify(id)+').comparisons[0].result');
console.log(JSON.stringify({available,mismatch,c,balance:balance(),count:run('REC.ledger.length')}));}
""")
        self.assertTrue(data['available'])
        self.assertIn('Align option horizons',data['mismatch'])
        self.assertFalse(data['c']['left']['complete'])
        self.assertIsNone(data['c']['left']['hours'])
        self.assertTrue(any('resale' in s.lower() for s in data['c']['left']['gaps']))
        self.assertEqual((data['balance'],data['count']),(100000,0))

    def test_included_optional_cost_scope_unknown_price_and_stale_comparison_are_explicit(self):
        data=browser(PLAN+OPTIONS+"""
const id=newPlan('Laptop');const available=!!q('[data-action="px-open:option|'+id+'"]');if(!available)console.log(JSON.stringify({available}));else{
const left=option(id,'Repair','100.00',null),right=option(id,'Replace','200.00',null);click('px-add-cost:'+id+'|'+right);type('px-name','Included delivery');type('px-unit','30.00');type('px-kind','delivery');type('px-included','yes');type('px-parent',run('pxGet('+JSON.stringify(id)+').options.at(-1).costs[0].id'));pxSave();
click('px-add-cost:'+id+'|'+right);type('px-name','Optional case');type('px-required','no');pxSave();detail(id);click('px-open:compare|'+id);type('px-left',left);type('px-right',right);pxSave();const c=run('pxGet('+JSON.stringify(id)+').comparisons[0]');const cost=run('pxGet('+JSON.stringify(id)+').options.at(-1).costs[0].id');
click('px-option:'+id+'|'+right);click('px-cost:'+id+'|'+right+'|'+cost);type('px-unit','250.00');pxSave();click('px-return:'+id);click('px-comparison:'+id+'|'+c.id);console.log(JSON.stringify({available,total:c.result.right.total,text:screenText(),balance:balance()}));}
""")
        self.assertTrue(data['available'])
        self.assertEqual(data['total'],20000)
        self.assertIn('Source changed',data['text'])
        self.assertEqual(data['balance'],100000)

class PlanSourceIntegrityTests(unittest.TestCase):
    def test_paid_stage_remains_paid_after_reviewed_deadline_change(self):
        data=browser(PLAN+"""
const id=newPlan('Camera','100.00','2026-09-24');click('pln-pay:'+id);type('entry-amount','40.00');click('entry-save');click('rec-done');const before=run('plnPaid(pxGet('+JSON.stringify(id)+'))');
click('px-open:scenario|'+id);type('px-name','Later payment');type('px-paymentDate','2026-10-02');pxSave();const s=run('pxGet('+JSON.stringify(id)+').scenarios[0]');click('px-scenario:'+id+'|'+s.id);click('px-use-scenario:'+id+'|'+s.id);pxSave();
console.log(JSON.stringify({before,paid:run('plnPaid(pxGet('+JSON.stringify(id)+'))'),end:s.result.end,balance:balance(),count:run('REC.ledger.length')}));
""")
        self.assertEqual((data['before'],data['paid']),(4000,4000))
        self.assertEqual((data['end'],data['balance'],data['count']),(90000,96000,1))

    def test_cancel_releases_only_unused_purpose_and_keeps_actual_payment(self):
        data=browser(PLAN+"""
const id=newPlan('Camera','100.00','2026-09-24');click('pev-fund:'+id);type('pev-fund-pool','100.00');click('pev-fund-save');click('pln-pay:'+id);type('entry-amount','40.00');click('entry-save');click('rec-done');
click('px-open:status|'+id);type('px-status','cancelled');type('px-reason','Keep current camera');type('px-funding','release');pxSave();
console.log(JSON.stringify({status:run('pxGet('+JSON.stringify(id)+').status'),alloc:run('FUND.alloc.filter(a=>a.plan==='+JSON.stringify(id)+').map(a=>a.minor)'),paid:run('plnPaid(pxGet('+JSON.stringify(id)+'))'),balance:balance(),count:run('REC.ledger.length')}));
""")
        self.assertEqual(data['status'],'cancelled')
        self.assertEqual(data['alloc'],[4000])
        self.assertEqual((data['paid'],data['balance'],data['count']),(4000,96000,1))

class PlanMenuLifecycleTests(unittest.TestCase):
    def test_menu_cancel_uses_the_same_reviewed_reason_and_reopen_command(self):
        data=browser(PLAN+"""
const id=newPlan('Camera');click('pln-menu:'+id);click('pln-cancel:'+id);const available=!!q('#px-reason');if(!available)console.log(JSON.stringify({available}));else{
const blocked=q('#px-review').getAttribute('aria-disabled');type('px-reason','Keep current camera');pxSave();click('pln-menu:'+id);click('pln-reactivate:'+id);type('px-reason','New quote');pxSave();console.log(JSON.stringify({available,blocked,status:run('pxGet('+JSON.stringify(id)+').status'),text:screenText(),balance:balance(),count:run('REC.ledger.length')}));}
""")
        self.assertTrue(data['available'])
        self.assertEqual(data['blocked'],'true')
        self.assertEqual(data['status'],'active')
        self.assertIn('Keep current camera',data['text'])
        self.assertIn('New quote',data['text'])
        self.assertEqual((data['balance'],data['count']),(100000,0))

class PlanRecoveryAndPrivacyTests(unittest.TestCase):
    def test_removed_member_and_foreign_confirmation_keep_draft_and_do_not_save(self):
        data=browser(PLAN.replace("setupSpace('fresh')","setupSpace('shared')")+"""
const id=newPlan('Camera');click('px-open:booking|'+id);type('px-evidence','Reservation A');click('px-review');run("stSpace().members.find(m=>m.id==='you').role='Viewer'");click('px-apply');const viewer=dialog();
run("stSpace().members=stSpace().members.filter(m=>m.id!=='you');render()");const removed=dialog();run("ST.space='personal';render()");run("ACTION_HANDLERS['px-apply']()");
console.log(JSON.stringify({viewer,removed,foreign:dialog(),input:run('PX.draft.form.evidence'),booked:run('plnFind('+JSON.stringify(id)+').stages[0].booked'),ops:run('PX.ops.length')}));
""")
        self.assertIn('Access changed',data['viewer'])
        self.assertNotIn('€100.00',data['removed'])
        self.assertNotIn('€100.00',data['foreign'])
        self.assertEqual((data['input'],data['booked'],data['ops']),('Reservation A',None,0))

    def test_stale_source_refresh_retry_and_dirty_escape_preserve_one_fact(self):
        data=browser(PLAN+"""
const id=newPlan('Camera');click('px-open:booking|'+id);type('px-evidence','Reservation A');click('px-review');run('pxGet('+JSON.stringify(id)+').priority="high"');click('px-apply');const stale=dialog();click('px-refresh');run('REC.panel.fail=true');click('px-apply');const failed=dialog();run('REC.panel.fail=false');click('px-apply');
click('px-open:fulfil|'+id);type('px-evidence','Receipt B');click('px-cancel');const alert=ask();run('recAskClose("")');console.log(JSON.stringify({stale,failed,alert,input:q('#px-evidence').value,count:run('pxGet('+JSON.stringify(id)+').history.filter(h=>h.kind==="booking").length'),balance:balance()}));
""")
        self.assertIn('Review changed',data['stale'])
        self.assertIn('Could not save',data['failed'])
        self.assertIn('Discard',data['alert'])
        self.assertEqual((data['input'],data['count'],data['balance']),('Receipt B',1,100000))

    def test_russian_retained_comparison_and_hidden_values_keep_typed_option_names(self):
        from test_root_mockup_p1 import no_english, MONEY_RE
        data=browser(PLAN+OPTIONS+"""
const id=newPlan('Camera'),left=option(id,'Repair','100.00',null),right=option(id,'Replace','200.00',null);detail(id);click('px-open:compare|'+id);type('px-left',left);type('px-right',right);pxSave();const snap=run('pxGet('+JSON.stringify(id)+').comparisons[0].id');
run("S.lang='ru';S.profile='ipad11l';S.size='xxL';render()");click('px-comparison:'+id+'|'+snap);const visible=screenText();run('hiddenAmounts=true;render()');const hidden=screenText();click('px-return:'+id);click('px-open:status|'+id);const status=dialog();
console.log(JSON.stringify({visible,hidden,status}));
""")
        self.assertEqual(no_english(data['visible'],('Camera','Repair','Replace','Initial','cost','RepairRepair')),[])  # R3B-04: the direction sentence ends in a typed name, and the next group heading starts with one
        self.assertIn('Repair',data['visible'])
        self.assertNotRegex(data['hidden'],MONEY_RE)
        self.assertNotRegex(data['status'],MONEY_RE)

    def test_goal_backing_is_not_an_extra_forecast_receipt(self):
        data=browser(PLAN+"""
const id=newPlan('Camera','100.00','2026-10-01');run("UI.page='lf-list:goal';render()");click('lf-new:goal');type('lf-name','Reserve');type('lf-target','200.00');type('lf-opening','100.00');click('lf-review');click('lf-apply');const goal=run('lfRows("goal")[0].id');detail(id);click('pev-fund:'+id);type('pev-fund-'+goal,'100.00');click('pev-fund-save');
click('px-open:scenario|'+id);type('px-name','Funded');pxSave();const result=run('pxGet('+JSON.stringify(id)+').scenarios[0].result');console.log(JSON.stringify({result,balance:balance(),count:run('REC.ledger.length')}));
""")
        self.assertEqual((data['result']['start'],data['result']['end']),(100000,90000))
        self.assertEqual(data['result']['contribution'],0)
        self.assertEqual((data['balance'],data['count']),(100000,0))

    def test_input_changed_after_review_cannot_apply_the_old_review(self):
        data=browser(PLAN+OPTIONS+"""
const id=newPlan('Camera'),op=option(id,'Repair','100.00',null);detail(id);click('px-option:'+id+'|'+op);click('px-add-cost:'+id+'|'+op);type('px-name','Delivery');type('px-unit','10.00');click('px-review');
run("REC_FIELD['px-unit']({value:'20.00'},'input')");click('px-apply');console.log(JSON.stringify({text:dialog(),count:run('pxGet('+JSON.stringify(id)+').options[0].costs.length'),balance:balance()}));
""")
        self.assertIn('Review changed',data['text'])
        self.assertEqual((data['count'],data['balance']),(1,100000))

class PlanScenarioVariantTests(unittest.TestCase):
    def test_reviewed_scenario_applies_its_candidate_costs_and_schedule_without_buying(self):
        data=browser(PLAN+OPTIONS+"""
const id=newPlan('Laptop','50.00'),op=option(id,'Repair','100.00','10.00');detail(id);click('px-open:scenario|'+id);type('px-name','Repair schedule');type('px-option',op);pxSave();const snap=run('pxGet('+JSON.stringify(id)+').scenarios[0].id');click('px-scenario:'+id+'|'+snap);click('px-use-scenario:'+id+'|'+snap);const before=run('plnEstimate(pxGet('+JSON.stringify(id)+')).target');pxSave();const p=run('pxGet('+JSON.stringify(id)+')');console.log(JSON.stringify({before,option:p.selectedOption||null,op,total:run('plnEstimate(pxGet('+JSON.stringify(id)+')).target'),stages:p.stages.length,balance:balance(),count:run('REC.ledger.length')}));
""")
        self.assertEqual(data['before'],5000)
        self.assertEqual(data['option'],data['op'])
        self.assertEqual((data['total'],data['stages']),(22000,13))
        self.assertEqual((data['balance'],data['count']),(100000,0))

class PlanMilestoneLocaleTests(unittest.TestCase):
    def test_pending_required_milestone_is_localized_and_stays_readable_without_notifications(self):
        from test_root_mockup_p1 import no_english
        data=browser(PLAN+"""
const id=newPlan('Камера');click('px-open:milestone|'+id);type('px-name','Чек');type('px-required','yes');type('px-due','2026-10-01');type('px-reminder','request');pxSave();console.log(JSON.stringify({text:screenText(),balance:balance(),count:run('REC.ledger.length')}));
""",lang='ru')
        self.assertEqual(no_english(data['text']),[])
        self.assertIn('Уведомление недоступно',data['text'])
        self.assertEqual((data['balance'],data['count']),(100000,0))
