"""Provider confirmation and recovery through offline HTML; no live execution evidence."""
import unittest
from test_root_mockup_p1 import browser
from test_space_record_journeys import SETUP

PAX_SETUP=SETUP+"""
setupSpace('fresh');
const provider=()=>{home();click('st-open');click('st-page:connections');const route=q('[data-action="pax-hub"]');if(!route)return false;route.click();return true;};
const paxSave=()=>{click('pax-review');click('pax-apply');};
const authorize=rights=>{click('pax-authority');type('pax-rights',rights);paxSave();};
"""

class ProviderConfirmationTests(unittest.TestCase):
    def test_read_connection_is_not_execution_authority_and_payment_requires_confirmation(self):
        data=browser(PAX_SETUP+"""
const route=provider();if(!route)console.log(JSON.stringify({route}));else{
click('pax-new:payment');type('pax-recipient','Utility account');type('pax-amount','100.00');const denied=q('#rec-why').textContent;click('pax-cancel');authorize('payment');click('pax-new:payment');type('pax-recipient','Utility account');type('pax-amount','100.00');click('pax-review');const confirmation=dialog(),before=balance();click('pax-apply');const result=screenText();console.log(JSON.stringify({route,denied,confirmation,before,result,balance:balance(),actuals:run('REC.ledger.length')}));}
""")
        self.assertTrue(data['route'])
        self.assertIn('Separate execution authorization',data['denied'])
        self.assertIn('Utility account',data['confirmation'])
        self.assertIn('€100.00',data['confirmation'])
        self.assertIn('Confirmed',data['result'])
        self.assertEqual((data['before'],data['balance'],data['actuals']),(100000,100000,0))

    def test_unknown_result_resolves_original_identity_before_retry_and_ledger_acceptance(self):
        data=browser(PAX_SETUP+"""
const route=provider();if(!route)console.log(JSON.stringify({route}));else{
authorize('payment');click('pax-new:payment');type('pax-recipient','Utility account');type('pax-amount','100.00');run("PAX.panel.outcome='unknown-confirmed'");paxSave();const id=run('paxStore().requests[0].id'),unknown=screenText(),retry=!!q('[data-action="pax-retry:'+id+'"]');click('pax-check:'+id);const resolved=screenText();click('pax-ledger:'+id);paxSave();const after=balance();run("ACTION_HANDLERS['pax-check']("+JSON.stringify(id)+")");console.log(JSON.stringify({route,unknown,retry,resolved,after,balance:balance(),count:run('REC.ledger.length'),requests:run('paxStore().requests.length')}));}
""")
        self.assertTrue(data['route'])
        self.assertIn('Unknown',data['unknown'])
        self.assertFalse(data['retry'])
        self.assertIn('Confirmed',data['resolved'])
        self.assertEqual((data['after'],data['balance'],data['count'],data['requests']),(90000,90000,1,1))

class ProviderLifecycleTests(unittest.TestCase):
    def test_mandate_changes_confirmed_state_only_after_receipt_and_reminder_is_separate(self):
        data=browser(PAX_SETUP+"""
provider();authorize('mandate,payment');click('pax-new:mandate');type('pax-name','Rent');type('pax-recipient','Landlord');type('pax-amount','100.00');paxSave();const id=run('paxStore().mandates[0].id');click('pax-entity:mandate:'+id);click('pax-reminder:'+id);const reminder=run('paxStore().mandates[0].reminder');run("PAX.panel.outcome='unknown-confirmed'");click('pax-mutate:mandate:'+id+':pause');paxSave();const before=run('paxStore().mandates[0].state'),req=run('paxStore().requests.at(-1).id');click('pax-check:'+req);console.log(JSON.stringify({reminder,before,after:run('paxStore().mandates[0].state'),actuals:run('REC.ledger.length')}));
""")
        self.assertEqual(data,{'reminder':False,'before':'active','after':'paused','actuals':0})

    def test_card_virtual_restrictions_and_unknown_freeze(self):
        data=browser(PAX_SETUP+"""
provider();authorize('card');click('pax-new:card');type('pax-name','Travel card');type('pax-cardKind','single');type('pax-purpose','recurring');const restriction=q('#rec-why').textContent;type('pax-purpose','one-off');paxSave();const id=run('paxStore().cards[0].id');click('pax-entity:card:'+id);run("PAX.panel.outcome='unknown-confirmed'");click('pax-mutate:card:'+id+':freeze');paxSave();const before=run('paxStore().cards[0].state'),req=run('paxStore().requests.at(-1).id');click('pax-check:'+req);console.log(JSON.stringify({restriction,before,after:run('paxStore().cards[0].state'),secrets:run('JSON.stringify(paxStore())').includes('CVC')}));
""")
        self.assertIn('Single-use',data['restriction'])
        self.assertEqual((data['before'],data['after'],data['secrets']),('active','frozen',False))

    def test_dispute_requires_actual_and_reviewed_evidence_then_partial_refund_once(self):
        data=browser(PAX_SETUP+"""
const purchase=addExpense('Unexpected charge','100.00');provider();authorize('dispute,refund');click('pax-dispute:'+purchase);type('pax-reason','Duplicate charge');const absent=q('#rec-why').textContent;type('pax-evidence','transaction');paxSave();const id=run('paxStore().disputes[0].id');click('pax-entity:dispute:'+id);click('pax-refund:'+id);type('pax-amount','25.00');paxSave();const req=run('paxStore().requests.at(-1).id');click('pax-ledger:'+req);paxSave();run("ACTION_HANDLERS['pax-check']("+JSON.stringify(req)+")");console.log(JSON.stringify({absent,balance:balance(),refunds:run("REC.ledger.filter(r=>r.kind==='refund').length"),remaining:run('recRefundTotals(recOrigOf('+JSON.stringify(purchase)+')).refunded')}));
""")
        self.assertIn('Select the evidence',data['absent'])
        self.assertEqual((data['balance'],data['refunds'],data['remaining']),(92500,1,2500))

    def test_failed_retry_reuses_identity_and_stale_confirmation_sends_nothing(self):
        data=browser(PAX_SETUP+"""
provider();authorize('payment');click('pax-new:payment');type('pax-recipient','Bill');type('pax-amount','10.00');run("PAX.panel.outcome='failed'");paxSave();const id=run('paxStore().requests[0].id');click('pax-retry:'+id);click('pax-review');run('paxStore().grants[0].revoked=true');click('pax-apply');const stale=dialog();click('pax-cancel');run("paxStore().grants[0].revoked=false;PAX.panel.outcome='confirmed'");click('pax-retry:'+id);paxSave();console.log(JSON.stringify({stale,count:run('paxStore().requests.length'),id,after:run('paxStore().requests[0].id'),state:run('paxStore().requests[0].state')}));
""")
        self.assertIn('Review changed',data['stale'])
        self.assertEqual((data['count'],data['id'],data['state']),(1,data['after'],'confirmed'))

    def test_existing_actual_match_does_not_duplicate_expense(self):
        data=browser(PAX_SETUP+"""
const actual=addExpense('Utility account','100.00');provider();authorize('payment');click('pax-new:payment');type('pax-recipient','Utility account');type('pax-amount','100.00');paxSave();const id=run('paxStore().requests[0].id');click('pax-ledger:'+id);type('pax-match',actual);paxSave();console.log(JSON.stringify({count:run('REC.ledger.length'),balance:balance(),linked:run('paxStore().requests[0].ledger')}));
""")
        self.assertEqual((data['count'],data['balance']),(1,90000))
        self.assertEqual(len(data['linked']),1)

class ProviderBoundaryTests(unittest.TestCase):
    def test_storage_failure_and_receipt_identity_mismatch_have_no_effect(self):
        data=browser(PAX_SETUP+"""
provider();authorize('payment');click('pax-new:payment');type('pax-recipient','Bill');type('pax-amount','10.00');click('pax-review');run('REC.panel.fail=true');click('pax-apply');const failed=dialog(),count=run('paxStore().requests.length');run('REC.panel.fail=false');click('pax-apply');const id=run('paxStore().requests[0].id');run("PAX.receipts["+JSON.stringify(id)+"].request='another-request'");run("ACTION_HANDLERS['pax-check']("+JSON.stringify(id)+")");console.log(JSON.stringify({failed,count,state:run('paxStore().requests[0].state'),balance:balance(),actuals:run('REC.ledger.length')}));
""")
        self.assertIn('Could not save',data['failed'])
        self.assertEqual((data['count'],data['state'],data['balance'],data['actuals']),(0,'unknown',100000,0))

    def test_mandate_insufficient_funds_retry_retains_one_occurrence(self):
        data=browser(PAX_SETUP+"""
provider();authorize('mandate,payment');click('pax-new:mandate');type('pax-name','Rent');type('pax-recipient','Landlord');type('pax-amount','100.00');paxSave();const id=run('paxStore().mandates[0].id');click('pax-entity:mandate:'+id);run("PAX.panel.outcome='insufficient-funds'");click('pax-execute:'+id);paxSave();const request=run('paxStore().requests.at(-1).id'),before=balance();run("PAX.panel.outcome='confirmed'");click('pax-retry:'+request);paxSave();click('pax-ledger:'+request);paxSave();run("UI.page='pax-entity:mandate:"+id+"';render()");click('pax-execute:'+id);console.log(JSON.stringify({before,after:balance(),requests:run('paxStore().requests.length'),actuals:run('REC.ledger.length')}));
""")
        self.assertEqual(data,{'before':100000,'after':90000,'requests':2,'actuals':1})

    def test_shared_reader_and_book_change_cannot_submit_a_review(self):
        data=browser(SETUP+"""
setupSpace('shared');provider=()=>{home();click('st-open');click('st-page:connections');click('pax-hub');};provider();click('pax-authority');type('pax-rights','payment');click('pax-review');click('pax-apply');click('pax-new:payment');type('pax-recipient','Bill');type('pax-amount','10.00');click('pax-review');run("stSpace().members.find(m=>m.id==='you').role='Reader'");run("ACTION_HANDLERS['pax-apply']()");const denied=dialog();run("ST.space='personal';ACTION_HANDLERS['pax-apply']()");console.log(JSON.stringify({denied,personal:run('paxStore().requests.length'),all:run('Object.values(PAX.by).flatMap(x=>x.requests).length')}));
""")
        self.assertIn('Access changed',data['denied'])
        self.assertEqual((data['personal'],data['all']),(0,0))

class ProviderTermsReviewTests(unittest.TestCase):
    def test_card_review_names_selected_virtual_type_and_use(self):
        data=browser(PAX_SETUP+"""
provider();authorize('card');click('pax-new:card');type('pax-name','Travel card');type('pax-cardKind','single');type('pax-purpose','one-off');click('pax-review');console.log(JSON.stringify({text:dialog()}));
""")
        self.assertIn('Single-use virtual card',data['text'])
        self.assertIn('One-off purchase',data['text'])

class ProviderFeedReconciliationTests(unittest.TestCase):
    def test_proved_source_reference_links_existing_payment_without_second_cash_effect(self):
        data=browser(PAX_SETUP+"""
provider();authorize('payment');click('pax-new:payment');type('pax-recipient','Source merchant');type('pax-amount','42.80');paxSave();const req=run('paxStore().requests[0].id');click('pax-ledger:'+req);paxSave();const before=balance();home();click('st-open');click('st-page:connections');click('cn-discover');click('cn-source:north');click('cn-authorize:north');click('cn-auth-continue');click('cn-auth-return');type('cn-account',run('recAccounts()[0].key'));type('cn-start','2026-09-24');click('cn-review');click('cn-apply');const c=run('cnStore().connections[0].id');click('cn-sync:'+c);run("CN.draft.feed.items[0].providerReference=paxStore().requests[0].reference");click('cn-review');const review=dialog();click('cn-apply');console.log(JSON.stringify({before,after:balance(),records:run('REC.ledger.length'),accepted:run('cnStore().connections[0].accepted.length'),review}));
""")
        self.assertIn('Link existing actual',data['review'])
        self.assertEqual((data['before'],data['after'],data['records'],data['accepted']),(95720,95720,1,1))
