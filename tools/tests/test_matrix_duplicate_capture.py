"""Dispatched transfer duplicate decisions; session evidence is not native acceptance."""
import unittest
from test_root_mockup_p1 import browser
from test_space_record_journeys import SETUP

TRANSFER = SETUP + """
setupSpace('fresh');
run("S.screen='capital';render()");click('add-account');type('rec-acct-name','Reserve');type('rec-acct-balance','0.00');click('rec-acct-save');
const transfer=(amount='10.00',fee='')=>{home();click('add');click('entry:Expense');click('entry-type:Transfer');click('entry-xfer-account:to');click('entry-xfer-set:to:Reserve');type('entry-amount',amount);if(fee){click('entry-fee-toggle');type('entry-fee',fee);}};
const groups=()=>run('Object.keys(REC.groups).length');
"""

class TransferDuplicateTests(unittest.TestCase):
    def test_equal_pair_warns_before_a_second_effect_and_keep_both_is_explicit(self):
        d=browser(TRANSFER+"""
transfer();click('entry-save');click('rec-done');transfer();const hint=q("#rec-dup")?.textContent||"";click('entry-save');const warning=ask(),before=groups();let original='';if(warning){click('entry-dup-back');click('entry-dup-view');original=dialog();click('sheet-back');click('entry-dup-keep');click('entry-save');}console.log(JSON.stringify({hint,warning,before,original,after:groups(),balance:balance()}));
""")
        self.assertIn('Possible duplicate',d['hint'])
        self.assertIn('Save a second transfer?',d['warning'])
        self.assertEqual(d['before'],1)
        self.assertIn('Reserve',d['original'])
        self.assertIn('10.00',d['original'])
        self.assertEqual((d['after'],d['balance']),(2,98000))

    def test_changed_fee_and_dismissed_pair_recheck_without_automatic_merging(self):
        d=browser(TRANSFER+"""
transfer('10.00','1.00');click('entry-save');click('rec-done');transfer('10.00','1.00');click('entry-dup-keep');type('entry-amount','11.00');type('entry-amount','10.00');const again=q('#rec-dup').textContent;type('entry-fee','2.00');const different=q('#rec-dup').textContent;click('entry-save');console.log(JSON.stringify({again,different,ask:ask(),groups:groups(),balance:balance()}));
""")
        self.assertIn('Possible duplicate',d['again'])
        self.assertEqual((d['different'],d['ask']),("",""))
        self.assertEqual((d['groups'],d['balance']),(2,97700))

    def test_approved_second_pair_storage_failure_and_repeat_retry_keep_one_effect(self):
        d=browser(TRANSFER+"""
transfer();click('entry-save');click('rec-done');transfer();click('entry-save');run('REC.panel.fail=true');click('entry-dup-save');const failed=ask(),kept=q('#entry-amount').value,count=groups();const retry=q('[data-action="entry-retry"]');run('REC.panel.fail=false');click('entry-retry');retry.click();console.log(JSON.stringify({failed,kept,count,groups:groups(),balance:balance()}));
""")
        self.assertIn('Could not save',d['failed'])
        self.assertEqual((d['kept'],d['count'],d['groups'],d['balance']),('10.00',1,2,98000))

    def test_hidden_russian_pair_review_masks_money_and_preserves_names(self):
        d=browser(TRANSFER+"""
transfer('10.00','1.00');click('entry-save');click('rec-done');transfer('10.00','1.00');run('hiddenAmounts=true;render()');const hint=q('#rec-dup').textContent;click('entry-dup-view');console.log(JSON.stringify({hint,detail:dialog(),groups:groups(),balance:balance()}));
""",lang='ru')
        self.assertIn('Возможный дубликат перевода',d['hint'])
        self.assertIn('Reserve',d['detail'])
        self.assertNotIn('10.00',d['detail'])
        self.assertNotIn('1.00',d['detail'])
        self.assertEqual((d['groups'],d['balance']),(1,98900))

    def test_cross_currency_pair_matches_both_original_amounts(self):
        d=browser("""
const transfer=()=>{click('add');click('entry:Expense');click('entry-type:Transfer');click('entry-xfer-account:to');click('entry-xfer-set:to:Lari account');type('entry-amount','100');};transfer();click('entry-save');click('rec-done');transfer();const matched=q('#rec-dup').textContent;type('entry-amount-to','286.00');const different=q('#rec-dup').textContent;click('entry-save');console.log(JSON.stringify({matched,different,ask:ask(),groups:run('Object.keys(REC.groups).length')}));
""")
        self.assertIn('Possible duplicate',d['matched'])
        self.assertEqual((d['different'],d['ask'],d['groups']),('', '', 2))

    def test_shared_pair_is_scoped_and_stale_role_cannot_confirm_second(self):
        d=browser(TRANSFER.replace("setupSpace('fresh')","setupSpace('shared')")+"""
transfer();click('entry-save');click('rec-done');transfer();click('entry-save');run("stSpace().members.find(m=>m.id==='you').role='Viewer'");click('entry-dup-save');console.log(JSON.stringify({groups:groups(),balance:balance(),amount:q('#entry-amount').value,text:ask()}));
""")
        self.assertEqual((d['groups'],d['balance'],d['amount']),(1,99000,'10.00'))
        self.assertIn('Could not save',d['text'])

    def test_connected_overlap_waits_for_explicit_complete_pair_link_and_replays_once(self):
        d=browser(TRANSFER+"""
transfer('30.00');click('entry-save');const leg=run('Object.values(REC.groups)[0].ids[0]');click('rec-done');home();click('st-open');click('st-page:connections');click('cn-discover');click('cn-source:north');click('cn-authorize:north');click('cn-auth-continue');click('cn-auth-return');type('cn-account',run("recAcctByName('Pocket').key"));click('cn-review');click('cn-apply');const id=run('cnStore().connections[0].id');run("CN.panel.feed='transfer'");click('cn-sync:'+id);const choice=run('CN.draft.form.items[0].choice');type('cn-to-0',run("recAcctByName('Reserve').key"));type('cn-choice-0','link');const candidates=q('#cn-link-0').textContent;type('cn-link-0',leg);click('cn-review');const why=q('#rec-why')?.textContent||'';if(!why){click('cn-apply');click('cn-sync:'+id);click('cn-review');click('cn-apply');}console.log(JSON.stringify({choice,candidates,why,groups:groups(),balance:balance(),accepted:run('cnStore().connections[0].accepted.length')}));
""")
        self.assertEqual(d['choice'],'defer')
        self.assertIn('Pocket',d['candidates'])
        self.assertEqual(d['why'],'')
        self.assertEqual((d['groups'],d['balance'],d['accepted']),(1,97000,1))

    def test_pending_overlap_and_corrected_source_revision_keep_one_group_identity(self):
        d=browser(TRANSFER+"""
transfer('30.00');click('entry-save');const gid=run('Object.keys(REC.groups)[0]'),leg=run('REC.groups['+JSON.stringify(gid)+'].ids[0]');click('rec-done');home();click('st-open');click('st-page:connections');click('cn-discover');click('cn-source:north');click('cn-authorize:north');click('cn-auth-continue');click('cn-auth-return');type('cn-account',run("recAcctByName('Pocket').key"));click('cn-review');click('cn-apply');const id=run('cnStore().connections[0].id');run("CN.panel.feed='transfer-pending'");click('cn-sync:'+id);const pending=dialog();click('cn-review');click('cn-apply');const acceptedPending=run('cnStore().connections[0].accepted.length');run("CN.panel.feed='transfer-settled'");click('cn-sync:'+id);type('cn-to-0',run("recAcctByName('Reserve').key"));type('cn-choice-0','link');type('cn-link-0',leg);click('cn-review');click('cn-apply');run("CN.panel.feed='transfer-correction'");click('cn-sync:'+id);type('cn-choice-0','accept');click('cn-review');const why=q('#rec-why')?.textContent||'';if(!why)click('cn-apply');console.log(JSON.stringify({pending,acceptedPending,why,groups:groups(),gid:run('Object.keys(REC.groups)[0]'),leg:run('Object.values(REC.groups)[0].ids[0]'),balance:balance(),accepted:run('cnStore().connections[0].accepted')}));
""")
        self.assertIn('Not confirmed',d['pending'])
        self.assertEqual(d['acceptedPending'],0)
        self.assertEqual(d['why'],'')
        self.assertEqual((d['groups'],d['balance']),(1,96500))
        self.assertEqual(len(d['accepted']),1)
        self.assertEqual(d['accepted'][0]['record'],d['leg'])
        self.assertEqual(d['accepted'][0]['rev'],3)

    def test_positive_source_transfer_cannot_become_an_outgoing_debit(self):
        d=browser(TRANSFER+"""
home();click('st-open');click('st-page:connections');click('cn-discover');click('cn-source:north');click('cn-authorize:north');click('cn-auth-continue');click('cn-auth-return');type('cn-account',run("recAcctByName('Pocket').key"));click('cn-review');click('cn-apply');const id=run('cnStore().connections[0].id');run("CN.panel.feed='transfer-incoming'");click('cn-sync:'+id);type('cn-to-0',run("recAcctByName('Reserve').key"));type('cn-choice-0','accept');click('cn-review');const why=q('#rec-why')?.textContent||'';if(!why)click('cn-apply');const manual=!!q('[data-action="cn-transfer-manual:0"]');if(manual)click('cn-transfer-manual:0');console.log(JSON.stringify({why,groups:groups(),balance:balance(),accepted:run('cnStore().connections[0].accepted.length'),manual,kind:run('UI.entry?.kind||null')}));
""")
        self.assertIn('Incoming transfer needs a reviewed source account',d['why'])
        self.assertEqual((d['groups'],d['balance'],d['accepted']),(0,100000,0))
        self.assertTrue(d['manual'])
        self.assertEqual(d['kind'],'Transfer')

    def test_source_removal_trashes_the_complete_linked_pair_and_trash_restores_both(self):
        d=browser(TRANSFER+"""
transfer('30.00');click('entry-save');const gid=run('Object.keys(REC.groups)[0]'),leg=run('REC.groups['+JSON.stringify(gid)+'].ids[0]');click('rec-done');home();click('st-open');click('st-page:connections');click('cn-discover');click('cn-source:north');click('cn-authorize:north');click('cn-auth-continue');click('cn-auth-return');type('cn-account',run("recAcctByName('Pocket').key"));click('cn-review');click('cn-apply');const id=run('cnStore().connections[0].id');run("CN.panel.feed='transfer'");click('cn-sync:'+id);type('cn-to-0',run("recAcctByName('Reserve').key"));type('cn-choice-0','link');type('cn-link-0',leg);click('cn-review');click('cn-apply');run("CN.panel.feed='transfer-removed'");click('cn-sync:'+id);type('cn-choice-0','remove');click('cn-review');click('cn-apply');const removed={balance:balance(),reserve:run("recAcctBals(stSpace(),recAcctByName('Reserve'))[0].minor"),flags:run('REC.groups['+JSON.stringify(gid)+'].ids.map(id=>TRASHED.has(id))')};home();click('st-open');click('st-trash');const restore=q('[data-action="untrash:'+leg+'"]');if(restore)restore.click();console.log(JSON.stringify({removed,restore:!!restore,balance:balance(),reserve:run("recAcctBals(stSpace(),recAcctByName('Reserve'))[0].minor"),flags:run('REC.groups['+JSON.stringify(gid)+'].ids.map(id=>TRASHED.has(id))')}));
""")
        self.assertEqual(d['removed'],{'balance':100000,'reserve':0,'flags':[True,True]})
        self.assertTrue(d['restore'])
        self.assertEqual((d['balance'],d['reserve'],d['flags']),(97000,3000,[False,False]))
