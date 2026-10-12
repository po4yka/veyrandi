"""Budget mockup public journeys. Synthetic event evidence is not native acceptance."""
import unittest

from test_root_mockup_p1 import browser
from test_space_record_journeys import SETUP


CYCLE = """
const configure = (kind,start,end='',repeat=true) => {
  openEditor(); click('bud-cycle'); click('bud-cycle-kind:'+kind); type('bud-start',start);
  if(kind==='custom') type('bud-end',end);
  if(!repeat) click('bud-repeat'); click('bud-cycle-done'); click('bud-save'); gotoPlanning();
};
"""

FRESH = SETUP + """
setupSpace('fresh');
const expenseAt=(amount,date,name='Market visit')=>{
 home();click('add');click('entry:Expense');type('entry-payee',name);type('entry-amount',amount);type('entry-date',date);
 click('entry-cat:groceries');click('entry-save');const id=run('REC.ledger.at(-1).id');click('rec-done');return id;
};
const freshBudget=(policy='none',cap='')=>{
 openEditor();click('bud-add');click('bud-pick:groceries');type('bud-limit','100.00');click('bud-env-done');
 click('bud-cycle');click('bud-cycle-kind:custom');type('bud-start','2026-09-01');type('bud-end','2026-09-10');click('bud-cycle-done');
 click('bud-rollover');click('bud-rollover-pick:'+policy);if(cap)type('bud-cap',cap);click('bud-rollover-done');click('bud-save');gotoPlanning();
};
const view=(index)=>{click('bud-periods');click('bud-view:'+index);};
"""


class CycleTests(unittest.TestCase):
    def test_month_end_cycle_is_editable_and_reports_keep_calendar_months(self):
        data = browser("""
openEditor(); const available=!!q('[data-action="bud-cycle"]');
if(!available) console.log(JSON.stringify({available})); else {
 click('bud-cycle'); click('bud-cycle-kind:month'); type('bud-start','2026-01-31'); click('bud-cycle-done'); click('bud-save');
 gotoPlanning(); click('bud-periods'); const history=dialog(); click('bud-view:1'); click('budget-scope'); const scope=dialog();
 console.log(JSON.stringify({available,history,scope,month:run('D.monthActual.every(r=>r.date.startsWith("2026-09-"))'),subscriptions:run('subCalendarActuals().map(r=>r.id).join()===D.monthActual.map(r=>r.id).join()'),period:run('D.budget.period')}));
}
""")
        self.assertTrue(data['available'])
        self.assertIn('28 Feb', data['history'])
        self.assertIn('31 Mar', data['history'])
        self.assertEqual(data['period'], {'start': '2026-02-28', 'end': '2026-03-30'})
        self.assertTrue(data['month'])
        self.assertTrue(data['subscriptions'])
        self.assertIn('Month-end', data['scope'])

    def test_daily_weekly_biweekly_yearly_and_custom_boundaries(self):
        cases = (
            ('day', '2026-09-24', '', '2026-09-25', '2026-09-25'),
            ('week', '2026-09-20', '', '2026-09-27', '2026-10-03'),
            ('biweek', '2026-09-20', '', '2026-10-04', '2026-10-17'),
            ('year', '2024-02-29', '', '2027-02-28', '2028-02-28'),
            ('custom', '2026-09-01', '2026-09-10', '2026-10-01', '2026-10-10'),
        )
        for kind, start, end, next_start, next_end in cases:
            with self.subTest(kind=kind):
                data = browser(CYCLE + f"configure('{kind}','{start}','{end}');" + """
click('bud-next'); console.log(JSON.stringify({period:run('D.budget.period'),text:screenText()}));
""")
                self.assertEqual(data['period'], {'start': next_start, 'end': next_end})

    def test_one_cycle_invalid_range_and_cancel_keep_accepted_configuration(self):
        data = browser(CYCLE + """
configure('custom','2026-09-20','2026-09-25',false); const next=q('[data-action="bud-next"]');
openEditor(); click('bud-cycle'); type('bud-end','2026-09-19'); const invalid=q('#rec-why').textContent; click('bud-cycle-done');
const blocked=!!q('#bud-end'); click('sheet-back'); click('bud-cancel'); click('p1-discard');
console.log(JSON.stringify({next:next?.getAttribute('aria-disabled'),invalid,blocked,period:run('budGet().period'),reports:run('D.expense')}));
""")
        self.assertEqual(data['next'], 'true')
        self.assertIn('End date must not precede', data['invalid'])
        self.assertTrue(data['blocked'])
        self.assertEqual(data['period']['end'], '2026-09-25')
        self.assertFalse(data['period']['repeat'])


class RolloverTests(unittest.TestCase):
    def test_signed_rollover_and_closed_basis_recalculate_after_correction(self):
        data = browser(FRESH + """
const id=expenseAt('120.00','2026-09-05');openEditor();const available=!!q('[data-action="bud-rollover"]');click('bud-cancel');
if(!available)console.log(JSON.stringify({available}));else {
 freshBudget('signed');view(1);const next=run('budRead()');view(0);click('budget-scope');click('bud-close');
 home();click('record:'+id);click('record-edit');type('entry-amount','110.00');click('entry-save');click('rec-edit-save');click('page-back');
 gotoPlanning();view(0);click('budget-scope');const history=dialog();click('close');view(1);
 console.log(JSON.stringify({available,next,history,corrected:run('budRead()'),balance:balance()}));
}
""")
        self.assertTrue(data['available'])
        self.assertEqual(data['next']['capacity'], 8000)
        self.assertEqual(data['next']['env'][0]['carry'], -2000)
        self.assertEqual(data['corrected']['capacity'], 9000)
        self.assertIn('Closed spending', data['history'])
        self.assertIn('120.00', data['history'])
        self.assertIn('110.00', data['history'])
        self.assertIn('−€10.00', data['history'])
        self.assertEqual(data['balance'], 100000)  # Historical records precede the accepted opening anchor.

    def test_positive_cap_none_and_provisional_carry(self):
        for policy, amount, cap, capacity in (
            ('none', '60.00', '', 10000),
            ('positive', '120.00', '', 10000),
            ('positive', '60.00', '25.00', 12500),
            ('signed', '120.00', '', 8000),
        ):
            with self.subTest(policy=policy, cap=cap):
                data = browser(FRESH + f"expenseAt('{amount}','2026-09-05');freshBudget('{policy}','{cap}');" + """
view(1);const next=run('budRead()');view(3);click('budget-scope');console.log(JSON.stringify({next,future:run('budRead()'),scope:dialog()}));
""")
                self.assertEqual(data['next']['capacity'], capacity)
                self.assertFalse(data['next']['provisional'])
                self.assertEqual(data['future']['provisional'], policy != 'none')
                if policy != 'none':
                    self.assertIn('Provisional', data['scope'])



CASH = SETUP.replace('1000.00', '500.00') + """
setupSpace('fresh');
const cashBudget=()=>{openEditor();click('bud-mode');click('bud-mode-pick:cash');click('bud-mode-done');click('bud-add');click('bud-pick:groceries');type('bud-limit','500.00');click('bud-env-done');click('bud-save');gotoPlanning();};
const fund=(amount)=>{click('bud-fund:env-1');click('bud-fund-source:pool');type('bud-fund-amount',amount);click('bud-fund-review');};
"""

class CashFundingTests(unittest.TestCase):
    def test_cash_mode_funds_current_and_future_from_one_pool_without_moving_cash(self):
        data = browser(CASH + """
openEditor();const available=!!q('[data-action="bud-mode"]');click('bud-cancel');
if(!available)console.log(JSON.stringify({available}));else {
 cashBudget();const mode=run('budRead().mode');fund('300.00');const preview=dialog();run('REC.panel.fail=true');click('bud-fund-apply');
 const failed={pool:run('budFundingRead().unassigned'),count:run('BUD.alloc.length'),draft:run('BUD.fund.amount')};
 run('REC.panel.fail=false');click('bud-fund-retry');const current=run('budFundingRead()');click('bud-next');fund('200.00');click('bud-fund-apply');const future=run('budFundingRead()');
 fund('1.00');const refused=dialog();console.log(JSON.stringify({available,mode,preview,failed,current,future,refused,balance:balance(),count:run('BUD.alloc.length')}));
}
""")
        self.assertTrue(data['available'])
        self.assertEqual(data['mode'], 'cash')
        self.assertIn('Unassigned', data['preview'])
        self.assertEqual(data['failed'], {'pool': 50000, 'count': 0, 'draft': '300.00'})
        self.assertEqual(data['current']['unassigned'], 20000)
        self.assertEqual(data['future']['unassigned'], 0)
        self.assertEqual(data['future']['assigned'], 50000)
        self.assertIn('Not enough unassigned cash', data['refused'])
        self.assertEqual(data['balance'], 50000)
        self.assertEqual(data['count'], 2)

class TargetTests(unittest.TestCase):
    def test_topup_and_fixed_use_held_cash_and_proposal_is_read_only(self):
        for policy, wanted in (('topup', 6000), ('fixed', 10000)):
            with self.subTest(policy=policy):
                data = browser(CASH + """
cashBudget();fund('40.00');click('bud-fund-apply');openEditor();click('bud-env:env-1');type('bud-limit','100.00');
const available=!!q('[data-action="bud-target"]');
if(!available)console.log(JSON.stringify({available}));else {
 click('bud-target');click('bud-target-kind:POLICY');click('bud-target-done');click('bud-env-done');click('bud-save');
 click('bud-next');click('bud-propose');const preview=dialog(),before=run('budFundingRead().unassigned');
 const proposed=run('BUD.proposal.items[0].minor');click('bud-proposal-apply');
 console.log(JSON.stringify({available,preview,before,proposed,after:run('budFundingRead().unassigned'),balance:balance(),count:run('BUD.alloc.length')}));
}
""".replace('POLICY', policy))
                self.assertTrue(data['available'])
                self.assertEqual(data['before'], 46000)
                self.assertEqual(data['proposed'], wanted)
                self.assertEqual(data['after'], 46000 - wanted)
                self.assertEqual(data['balance'], 50000)
                self.assertEqual(data['count'], 2)
                self.assertIn('Review', data['preview'])

    def test_by_date_residual_contributions_priority_and_partial_shortfall(self):
        data = browser(CASH + """
cashBudget();openEditor();click('bud-env:env-1');type('bud-limit','100.00');click('bud-target');click('bud-target-kind:bydate');type('bud-target-due','2026-11-30');click('bud-target-done');click('bud-env-done');click('bud-save');
const amounts=[];for(let n=0;n<3;n++){click('bud-propose');amounts.push(run('BUD.proposal.items[0].minor'));click('bud-proposal-apply');if(n<2)click('bud-next');}
console.log(JSON.stringify({amounts,pool:run('budFundingRead().unassigned'),balance:balance()}));
""")
        self.assertEqual(data['amounts'], [3334, 3333, 3333])
        self.assertEqual(data['pool'], 40000)
        self.assertEqual(data['balance'], 50000)

class ProposalBoundaryTests(unittest.TestCase):
    def test_priority_partial_selection_and_recurring_slot_are_not_duplicated(self):
        data=browser(CASH.replace('500.00','70.00')+"""
cashBudget();openEditor();click('bud-env:env-1');type('bud-limit','100.00');click('bud-target');type('bud-target-minimum','50.00');click('bud-target-done');click('bud-env-done');
click('bud-add');click('bud-pick:eating');type('bud-limit','100.00');click('bud-target');type('bud-target-priority','100');click('bud-target-done');click('bud-env-done');click('bud-save');
click('bud-propose');const first=run('BUD.proposal.items.map(i=>({id:i.target,minor:i.minor,shortage:i.shortage}))');click('bud-proposal-partial');const none=run('BUD.proposal.items.map(i=>i.minor)');
click('bud-proposal-partial');click('bud-proposal-toggle:env-2');const selected=run('BUD.proposal.items.map(i=>({id:i.target,minor:i.minor}))');click('bud-proposal-apply');
console.log(JSON.stringify({first,none,selected,pool:run('budFundingRead().unassigned'),balance:balance()}));
""")
        self.assertEqual(data['first'],[{'id':'env-2','minor':7000,'shortage':3000},{'id':'env-1','minor':0,'shortage':10000}])
        self.assertEqual(data['none'],[0,0])
        self.assertEqual(data['selected'],[{'id':'env-2','minor':0},{'id':'env-1','minor':7000}])
        self.assertEqual(data['pool'],0)
        self.assertEqual(data['balance'],7000)

    def test_recurring_and_by_date_pay_each_resolved_slot_once(self):
        for policy in ('recurring','bydate'):
            with self.subTest(policy=policy):
                data=browser(CASH+"""
cashBudget();openEditor();click('bud-env:env-1');type('bud-limit','100.00');click('bud-target');click('bud-target-kind:POLICY');
""".replace('POLICY',policy)+("type('bud-target-contribution','10.00');type('bud-target-every','2');" if policy=='recurring' else "type('bud-target-due','2026-11-30');")+"""
click('bud-target-done');click('bud-env-done');click('bud-save');click('bud-propose');const amount=run('BUD.proposal.items[0].minor');click('bud-proposal-apply');click('bud-propose');
console.log(JSON.stringify({amount,repeat:run('BUD.proposal.items[0].minor'),count:run('BUD.alloc.length'),balance:balance()}));
""")
                self.assertEqual(data['amount'],1000 if policy=='recurring' else 3334)
                self.assertEqual(data['repeat'],0)
                self.assertEqual(data['count'],1)
                self.assertEqual(data['balance'],50000)

MOVE = CASH + """
const twoCategories=()=>{cashBudget();openEditor();click('bud-env:env-1');type('bud-limit','100.00');click('bud-env-done');click('bud-add');click('bud-pick:eating');type('bud-limit','100.00');click('bud-env-done');click('bud-save');gotoPlanning();};
const spend=(cat,amount,name)=>{home();click('add');click('entry:Expense');type('entry-payee',name);type('entry-amount',amount);click('entry-cat:'+cat);click('entry-save');click('rec-done');gotoPlanning();};
"""

class ReallocationTests(unittest.TestCase):
    def test_reallocation_preserves_cash_and_spending_and_retries_atomically(self):
        data=browser(MOVE+"""
twoCategories();fund('80.00');click('bud-fund-apply');spend('groceries','30.00','Market visit');spend('eating','30.00','Cafe lunch');
const available=!!q('[data-action="bud-move:env-2"]');
if(!available)console.log(JSON.stringify({available}));else {
 click('bud-move:env-2');click('bud-move-source:0:env-1');type('bud-move-amount','30.00');click('bud-move-review');const preview=dialog();
 run('REC.panel.fail=true');click('bud-move-apply');const failed=run('budRead().env.map(e=>e.remaining)');run('REC.panel.fail=false');click('bud-move-retry');
 console.log(JSON.stringify({available,preview,failed,after:run('budRead().env.map(e=>e.remaining)'),balance:balance(),spent:run('budRead().spent'),operations:run('BUD.operations.filter(o=>o.kind==="move").length')}));
}
""")
        self.assertTrue(data['available'])
        self.assertIn('50.00',data['preview'])
        self.assertIn('20.00',data['preview'])
        self.assertEqual(data['failed'],[5000,0])
        self.assertEqual(data['after'],[2000,0])
        self.assertEqual(data['balance'],44000)
        self.assertEqual(data['spent'],6000)
        self.assertEqual(data['operations'],1)

    def test_future_source_shortfall_and_protected_release_need_review(self):
        data=browser(MOVE+"""
twoCategories();openEditor();click('bud-env:env-1');type('bud-limit','200.00');click('bud-target');click('bud-target-protected');type('bud-target-minimum','50.00');click('bud-target-done');click('bud-env-done');click('bud-save');
click('bud-next');fund('200.00');click('bud-fund-apply');click('bud-prev');click('bud-fund:env-2');click('bud-move:env-2');click('bud-move-source:1:env-1');type('bud-move-amount','30.00');click('bud-move-review');const protectedAsk=ask();click('bud-move-protected');const preview=dialog();click('bud-move-apply');
click('bud-next');click('bud-fund:env-1');click('bud-release:env-1');type('bud-move-amount','150.00');click('bud-move-review');const blocked=q('#rec-why').textContent;
console.log(JSON.stringify({protectedAsk,preview,blocked,remaining:run('budRead().env[0].remaining'),balance:balance()}));
""")
        self.assertIn('Release protected money?',data['protectedAsk'])
        self.assertIn('Future target shortfall',data['preview'])
        self.assertIn('30.00',data['preview'])
        self.assertIn('Minimum reserve',data['blocked'])
        self.assertEqual(data['remaining'],17000)
        self.assertEqual(data['balance'],50000)

ACCOUNT = """
const capital=()=>run("UI.page=null;UI.sheet=null;UI.menu=null;S.screen='capital';render()");
const opening=(amount)=>{capital();click('account-page:Pocket');click('rec-account-menu');click('rec-acct-opening');type('rec-open-amt',amount);click('rec-open-save');capital();gotoPlanning();};
const account=(name,amount,kind='bank',cur='EUR')=>{capital();click('add-account');type('rec-acct-name',name);click('rec-acct-type:'+kind);if(cur!=='EUR'){click('rec-acct-cur');click('rec-acct-cur-set:'+cur);}type('rec-acct-balance',amount);click('rec-acct-save');capital();gotoPlanning();};
"""

class FundingSourceTests(unittest.TestCase):
    def test_signed_cash_credit_expected_income_and_missing_rate_do_not_create_backing(self):
        data=browser(CASH.replace('500.00','100.00')+ACCOUNT+"""
account('Overdrawn','-30.00');account('Card credit','1000.00','credit');home();click('add');click('entry:Expense');click('entry-type:Income');type('entry-payee','Expected pay');type('entry-amount','2000.00');type('entry-date','2026-10-01');click('entry-save');click('rec-done');gotoPlanning();
const before=run('budFundingRead()');account('Missing rate','10.00','bank','KWD');const missing=run('budFundingRead()');cashBudget();fund('1.00');const blocked=dialog();
console.log(JSON.stringify({before,missing,blocked,count:run('BUD.alloc.length')}));
""")
        self.assertEqual(data['before']['available'],7000)
        self.assertEqual(data['before']['expected'],200000)
        self.assertIsNone(data['missing']['unassigned'])
        self.assertIn('Incomplete backing',data['blocked'])
        self.assertEqual(data['count'],0)
        self.assertFalse(next(s for s in data['before']['sources'] if s['name']=='Card credit')['eligible'])

    def test_backing_loss_keeps_period_assignments_and_release_can_reduce_shortage(self):
        data=browser(CASH+ACCOUNT+"""
cashBudget();fund('300.00');click('bud-fund-apply');click('bud-next');fund('200.00');click('bud-fund-apply');opening('400.00');const lost=run('budFundingRead()');
click('bud-fund:env-1');click('bud-release:env-1');type('bud-move-amount','50.00');click('bud-move-review');click('bud-move-apply');
console.log(JSON.stringify({lost,after:run('budFundingRead()'),balance:balance(),count:run('BUD.alloc.length')}));
""")
        self.assertEqual(data['lost']['shortage'],10000)
        self.assertEqual(data['lost']['assigned'],50000)
        self.assertEqual(data['after']['shortage'],5000)
        self.assertEqual(data['after']['assigned'],45000)
        self.assertEqual(data['balance'],40000)
        self.assertEqual(data['count'],2)

    def test_card_purchase_keeps_repayment_backing_until_the_debt_is_paid(self):
        data=browser(CASH+ACCOUNT+"""
account('Card','0.00','credit');cashBudget();fund('100.00');click('bud-fund-apply');home();click('add');click('entry:Expense');type('entry-payee','Market visit');type('entry-amount','30.00');click('entry-cat:groceries');click('entry-account');click('entry-account-set:Card');click('entry-save');click('rec-done');gotoPlanning();
console.log(JSON.stringify({read:run('budFundingRead()'),budget:run('budRead()'),balance:balance()}));
""")
        self.assertEqual(data['read']['cardReserve'],3000)
        self.assertEqual(data['read']['assigned'],10000)
        self.assertEqual(data['read']['unassigned'],40000)
        self.assertEqual(data['budget']['remaining'],7000)
        self.assertEqual(data['balance'],50000)

class RecoveryTests(unittest.TestCase):
    def test_budget_changes_reject_held_money_or_stale_configuration_without_losing_input(self):
        data=browser(CASH+"""
cashBudget();fund('100.00');click('bud-fund-apply');openEditor();click('bud-cycle');click('bud-cycle-kind:week');click('bud-cycle-done');click('bud-save');
const held=q('#rec-why').textContent,kept=run('budGet().period.kind');click('bud-cancel');click('p1-discard');
openEditor();click('bud-env:env-1');type('bud-limit','600.00');click('bud-env-done');run('budGet().rev++');click('bud-save');
console.log(JSON.stringify({held,kept,stale:dialog(),draft:run('BUD.draft.envelopes[0].text'),saved:run('budGet().envelopes[0].minor'),balance:balance()}));
""")
        self.assertIn('Release assigned money before changing',data['held'])
        self.assertEqual(data['kept'],'month')
        self.assertIn('Review changed',data['stale'])
        self.assertEqual(data['draft'],'600.00')
        self.assertEqual(data['saved'],50000)
        self.assertEqual(data['balance'],50000)

    def test_role_loss_and_foreign_confirmation_keep_allocations_and_drafts(self):
        data=browser(SETUP+"setupSpace('shared');"+CASH.split("setupSpace('fresh');",1)[1]+"""
cashBudget();fund('100.00');const button=q('[data-action="bud-fund-apply"]');run("stSpace().members.find(m=>m.id==='you').role='Viewer'");button.click();
const role={count:run('BUD.alloc.length'),draft:run('BUD.fund.amount'),text:dialog()};run("stSpace().members.find(m=>m.id==='you').role='Owner'");click('bud-fund-retry');
fund('100.00');const foreign=q('[data-action="bud-fund-apply"]');run("ST.space='personal'");foreign.click();
console.log(JSON.stringify({role,count:run('BUD.alloc.length'),text:dialog(),draft:run('BUD.fund.amount')}));
""")
        self.assertEqual(data['role']['count'],0)
        self.assertEqual(data['role']['draft'],'100.00')
        self.assertIn('Access changed',data['role']['text'])
        self.assertEqual(data['count'],1)
        self.assertIn('Return to its space',data['text'])
        self.assertNotIn('Household',data['text'])
        self.assertEqual(data['draft'],'100.00')

class RemovalHistoryTests(unittest.TestCase):
    def test_remove_releases_only_this_budget_and_undo_checks_current_backing(self):
        data=browser(CASH+ACCOUNT+"""
cashBudget();fund('100.00');click('bud-fund-apply');openEditor();click('bud-remove');click('bud-remove-go');const removed=run('budFundingRead().unassigned');
click('bud-undo');const restored=run('budFundingRead().unassigned');openEditor();click('bud-remove');click('bud-remove-go');opening('50.00');run('handleAction("bud-undo",null)');
console.log(JSON.stringify({removed,restored,after:run('budGet()'),pool:run('budFundingRead().unassigned'),text:screenText(),balance:balance()}));
""")
        self.assertEqual(data['removed'],50000)
        self.assertEqual(data['restored'],40000)
        self.assertIsNone(data['after'])
        self.assertEqual(data['pool'],5000)
        self.assertIn('Not enough',data['text'])
        self.assertEqual(data['balance'],5000)

    def test_reanchoring_keeps_closed_cycle_evidence_in_configuration_history(self):
        data=browser(FRESH+"""
expenseAt('120.00','2026-09-05');freshBudget('signed');view(0);click('budget-scope');click('bud-close');click('close');
openEditor();click('bud-cycle');click('bud-cycle-kind:week');type('bud-start','2026-09-01');click('bud-cycle-done');click('bud-save');
click('bud-periods');const available=!!q('[data-action^="bud-history-version:"]');if(available)q('[data-action^="bud-history-version:"]').click();
console.log(JSON.stringify({available,text:dialog(),mode:run('budGet().period.kind')}));
""")
        self.assertTrue(data['available'])
        self.assertIn('120.00',data['text'])
        self.assertEqual(data['mode'],'week')

class LimitMoveTests(unittest.TestCase):
    def test_limit_cover_is_confirmed_and_period_specific_without_reserving_cash(self):
        data=browser("""
openEditor();setLimit('env-groceries','300.00');click('bud-save');gotoPlanning();click('cover:eating');
q('#cover-source').value='groceries';type('cover-amount','30.00');click('review-cover');const confirm=!!q('[data-action="bud-limit-apply"]');if(!confirm)console.log(JSON.stringify({confirm}));else {
 const preview=dialog();run('REC.panel.fail=true');click('bud-limit-apply');
 const failed=run('D.envelopes.map(e=>e.limit)');run('REC.panel.fail=false');click('bud-limit-retry');
 console.log(JSON.stringify({confirm,preview,failed,after:run('D.envelopes.map(e=>e.limit)'),cash:run('recEligibleCash()'),spent:run('D.budget.spent')}));
}
""")
        self.assertTrue(data['confirm'])
        self.assertEqual(data['failed'],[300,120,30])
        self.assertEqual(data['after'],[270,150,30])
        self.assertEqual(data['cash'],1185500)
        self.assertEqual(data['spent'],507.72)

    def test_rollover_retains_confirmed_limit_move_after_the_only_record_is_trashed(self):
        data=browser(FRESH+"""
freshBudget('signed');view(0);openEditor();click('bud-add');click('bud-pick:eating');type('bud-limit','100.00');click('bud-env-done');click('bud-save');
home();click('add');click('entry:Expense');type('entry-payee','Dinner');type('entry-amount','220.00');type('entry-date','2026-09-11');click('entry-cat:eating');click('entry-save');const id=run('REC.ledger.at(-1).id');click('rec-done');
gotoPlanning();view(1);click('cover:eating');q('#cover-source').value='groceries';type('cover-amount','30.00');click('review-cover');click('bud-limit-apply');
home();click('record:'+id);click('record-menu');click('record-trash');click('trash-confirm');home();gotoPlanning();view(4);
console.log(JSON.stringify({values:run('budRead().env.map(e=>({cat:e.cat,capacity:e.capacity,spent:e.spent}))')}));
""")
        self.assertEqual(data['values'],[{'cat':'groceries','capacity':47000,'spent':0},{'cat':'eating','capacity':53000,'spent':0}])

class LocalePrivacyTests(unittest.TestCase):
    def test_new_budget_surfaces_are_russian_and_hidden_values_do_not_disclose_status(self):
        from test_root_mockup_p1 import no_english
        data=browser(CASH+"""
cashBudget();openEditor();click('bud-env:env-1');type('bud-limit','100.00');click('bud-target');click('bud-target-kind:fixed');type('bud-target-contribution','30.00');const target=dialog();click('bud-target-done');click('bud-env-done');click('bud-save');
click('bud-propose');const proposal=dialog();click('close');fund('30.00');const review=dialog();click('bud-fund-apply');click('bud-pool');const pool=dialog();click('close');
run("hiddenAmounts=true;S.profile='ipad11l';S.size='xxL';render()");const hidden=screenText();click('bud-pool');const privatePool=dialog();
console.log(JSON.stringify({target,proposal,review,pool,hidden,privatePool,app:q('.app').getAttribute('data-wc')}));
""",lang='ru')
        for name in ('target','proposal','review','pool'):
            self.assertEqual(no_english(data[name],('Pocket',)),[],name+': '+data[name])
        self.assertEqual(data['app'],'regular')
        for name in ('hidden','privatePool'):
            self.assertNotIn('30,00',data[name])
            self.assertNotIn('470,00',data[name])
            self.assertNotIn('500,00',data[name])

    def test_stale_budget_funding_and_proposal_refresh_do_not_duplicate_money(self):
        data=browser(CASH+"""
cashBudget();fund('100.00');run('budGet().rev++');click('bud-fund-apply');const stale=dialog(),before=run('BUD.alloc.length');click('bud-fund-refresh');click('bud-fund-apply');
click('bud-propose');run('budGet().rev++');click('bud-proposal-apply');const proposal=dialog();click('bud-proposal-refresh');click('bud-proposal-apply');
console.log(JSON.stringify({stale,before,proposal,count:run('BUD.alloc.length'),pool:run('budFundingRead().unassigned'),balance:balance()}));
""")
        self.assertIn('Review changed',data['stale'])
        self.assertEqual(data['before'],0)
        self.assertIn('Review changed',data['proposal'])
        self.assertEqual(data['count'],2)
        self.assertEqual(data['pool'],0)
        self.assertEqual(data['balance'],50000)


class KeyboardRecoveryTests(unittest.TestCase):
    def test_escape_cancels_discard_alert_and_keeps_budget_input(self):
        data=browser("""
openEditor();setLimit('env-groceries','200.00');click('bud-cancel');
const alert=q('.ask'),buttons=[...alert.querySelectorAll('button')];
const key=k=>alert.dispatchEvent({type:'keydown',key:k,preventDefault(){},shiftKey:false});
const first=focused();key('Tab');const second=focused();key('Tab');const wrapped=focused();key('Escape');
console.log(JSON.stringify({first,second,wrapped,ask:!!q('[role="alertdialog"]'),draft:run('BUD.draft?.envelopes[0].text'),accepted:run('budGet().envelopes[0].minor')}));
""")
        self.assertEqual((data['first'],data['second'],data['wrapped']),('p1-keep','p1-discard','p1-keep'))
        self.assertFalse(data['ask'])
        self.assertEqual(data.get('draft'),'200.00')
        self.assertEqual(data['accepted'],25000)


class RefundFundingTests(unittest.TestCase):
    def test_linked_refund_clears_returned_unfunded_cost_and_restored_card_claim(self):
        for card,refund,unfunded in ((False,'120.00',0),(True,'60.00',6000),(True,'120.00',0)):
            with self.subTest(card=card,refund=refund):
                data=browser(CASH+ACCOUNT+("account('Card','0.00','credit');" if card else '')+"""
cashBudget();fund('50.00');click('bud-fund-apply');home();click('add');click('entry:Expense');type('entry-payee','Market visit');type('entry-amount','120.00');click('entry-cat:groceries');
"""+("click('entry-account');click('entry-account-set:Card');" if card else '')+"""
click('entry-save');const id=run('REC.ledger.at(-1).id');click('rec-done');home();click('record:'+id);click('record-menu');click('rec-refund');
"""+f"type('entry-amount','{refund}');"+"""
click('entry-save');click('rec-done');home();gotoPlanning();
console.log(JSON.stringify({funding:run('budFundingRead()'),coverage:run('budCoverage()[0]'),remaining:run('budRead().remaining')}));
""")
                self.assertEqual(data['remaining'],5000)
                self.assertEqual(data['coverage']['unfundedCard' if card else 'unfundedCash'],unfunded)
                self.assertEqual(data['funding']['cardReserve'],0)
                self.assertEqual(data['funding']['unassigned'],45000)


class FundingPreviewTests(unittest.TestCase):
    def test_funding_a_prior_cash_payment_previews_the_accepted_pool(self):
        data=browser(CASH+"""
cashBudget();home();click('add');click('entry:Expense');type('entry-payee','Market visit');type('entry-amount','30.00');click('entry-cat:groceries');click('entry-save');click('rec-done');gotoPlanning();
fund('30.00');const preview=dialog();click('bud-fund-apply');
console.log(JSON.stringify({preview,pool:run('budFundingRead().unassigned'),remaining:run('budRead().remaining'),capacity:run('budRead().capacity'),balance:balance()}));
""")
        self.assertEqual(data['preview'].count('€470.00'),2)
        self.assertEqual((data['pool'],data['remaining'],data['capacity'],data['balance']),(47000,0,3000,47000))

    def test_proposal_preview_counts_coverage_consumed_by_prior_cash_spending(self):
        data=browser(CASH+"""
cashBudget();home();click('add');click('entry:Expense');type('entry-payee','Market visit');type('entry-amount','30.00');click('entry-cat:groceries');click('entry-save');click('rec-done');gotoPlanning();click('bud-propose');
const preview=dialog();click('bud-proposal-apply');console.log(JSON.stringify({preview,pool:run('budFundingRead().unassigned'),remaining:run('budRead().remaining'),balance:balance()}));
""")
        self.assertIn('Unassigned after€30.00',data['preview'])
        self.assertEqual((data['pool'],data['remaining'],data['balance']),(3000,44000,47000))
