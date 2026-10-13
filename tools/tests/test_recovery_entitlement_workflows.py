"""Recovery and purchase mockup controls; in-session synthetic evidence only."""
import unittest
from test_root_mockup_p1 import browser, no_english
from test_space_record_journeys import SETUP

SR_SETUP=SETUP+"""
setupSpace('fresh');
const recovery=()=>{run("UI.sheet=null;UI.page=null");click('st-open');click('st-page:sync');click('sr-hub');};
const currentJob=()=>run('srStore().jobs.at(-1).id');
"""

class RecoverySyncTests(unittest.TestCase):
 def test_cloud_full_unknown_upload_and_duplicate_device_ack_keep_one_local_effect(self):
  d=browser(SR_SETUP+"""
run("ST.sync='offline';REC.panel.net='offline'");const record=addExpense('Corner','8.00');recovery();const job=currentJob();run("REC.panel.net='online';SR.panel.cloud='full'");click('sr-send:'+job);const full=screenText();run("SR.panel.cloud='available';SR.panel.delivery='unknown'");click('sr-send:'+job);const unknown=screenText();click('sr-send:'+job);const attempts=run('srJob("'+job+'").attempts');click('sr-check:'+job);const upload=run('srJob("'+job+'").state');click('sr-receive:'+job);click('sr-receive:'+job);console.log(JSON.stringify({full,unknown,attempts,upload,balance:balance(),count:run('REC.ledger.length'),receipts:run('Object.keys(srStore().received).length'),state:run('srJob("'+job+'").state')}));
""")
  self.assertIn('Cloud storage is full',d['full'])
  self.assertIn('Outcome unknown',d['unknown'])
  self.assertEqual((d['balance'],d['count'],d['attempts'],d['upload'],d['receipts'],d['state']),(99200,1,1,'uploaded',1,'received'))
 def test_deferred_protected_and_revoked_access_retain_pending_work(self):
  d=browser(SR_SETUP+"""
addExpense('Corner','8.00');recovery();const job=currentJob();run("SR.panel.execution='deferred'");click('sr-send:'+job);const deferred=screenText();run("SR.panel.execution='available';SR.panel.protected='locked'");click('sr-send:'+job);const locked=screenText();run("SR.panel.protected='available';srStore().generation++;render()");click('sr-send:'+job);console.log(JSON.stringify({deferred,locked,balance:balance(),count:run('REC.ledger.length'),state:run('srJob("'+job+'").state'),receipts:run('Object.keys(SR.cloudReceipts).length')}));
""")
  self.assertIn('Background delivery deferred',d['deferred'])
  self.assertNotIn('Corner',d['locked'])
  self.assertEqual((d['balance'],d['count'],d['state'],d['receipts']),(99200,1,'access-changed',0))

class RecoveryConflictTests(unittest.TestCase):
 def test_conflict_keeps_both_values_then_current_review_accepts_one_revision(self):
  d=browser(SR_SETUP+"""
const id=addExpense('Corner','10.00');recovery();const job=currentJob();click('sr-conflict:'+job);type('sr-remote','11.00');type('sr-local','12.00');type('sr-choice','local');click('sr-review');const preview=dialog();run('render();render()');const before=balance();click('sr-apply');console.log(JSON.stringify({preview,before,balance:balance(),count:run('REC.ledger.length'),conflict:run('srStore().conflicts.at(-1)'),id}));
""")
  self.assertIn('€11.00',d['preview'])
  self.assertIn('€12.00',d['preview'])
  self.assertEqual((d['before'],d['balance'],d['count']),(99000,98800,1))
  self.assertEqual(d['conflict']['resolution'],'local')
 def test_local_storage_full_preserves_entry_and_retry_saves_once(self):
  d=browser(SR_SETUP+"""
run("SR.panel.local='full'");click('add');click('entry:Expense');type('entry-payee','Corner');type('entry-amount','8.00');click('entry-save');const failed=ask(),before=balance(),amount=q('#entry-amount')?.value;run("SR.panel.local='available'");click('entry-retry');click('rec-done');console.log(JSON.stringify({failed,before,amount,balance:balance(),count:run('REC.ledger.length')}));
""")
  self.assertIn('Storage is full',d['failed'])
  self.assertEqual((d['before'],d['amount'],d['balance'],d['count']),(100000,'8.00',99200,1))

BACKUP_SETUP=SR_SETUP+"""
const backup=()=>{recovery();click('sr-backups');click('sr-backup-new');type('sr-name','Recovery copy');click('sr-review');click('sr-apply');return run('SR.backups.at(-1).id');};
const restore=id=>{click('sr-backup:'+id);click('sr-restore:'+id);type('sr-source','personal');type('sr-name','Recovered');click('sr-review');click('sr-apply');};
"""
class RecoveryArchiveTests(unittest.TestCase):
 def test_full_backup_covers_families_and_positive_restore_applies_snapshot_once(self):
  d=browser(BACKUP_SETUP+"""
const record=addExpense('Corner','8.00'),id=backup();const archive=run('JSON.parse(JSON.stringify(SR.backups.at(-1)))');home();addExpense('Later','3.00');const source=balance();recovery();click('sr-backups');restore(id);const restored=balance(),count=run('srRecords().length');const target=run('ST.space');click('sr-restore-result');run("ACTION_HANDLERS['sr-apply']()");run("ST.space='personal';UI.page=null;render()");console.log(JSON.stringify({archive,source,restored,count,target,sourceAfter:balance(),restores:run('SR.restores.length'),text:dialog()||screenText()}));
""")
  self.assertEqual(set(d['archive']['families']),{'ledger','planning','capital','life','access','settings','analysis','attachments','sourceEvidence','audit'})
  self.assertEqual((d['source'],d['restored'],d['count'],d['sourceAfter'],d['restores']),(98900,99200,1,98900,1))
  self.assertNotEqual(d['target'],'personal')
  self.assertIn('providerProfiles',d['archive']['excluded'])
 def test_wrong_key_incomplete_family_and_interruption_change_no_records(self):
  d=browser(BACKUP_SETUP+"""
addExpense('Corner','8.00');const id=backup();click('sr-backups');click('sr-backup:'+id);run("SR.panel.key='invalid'");click('sr-restore:'+id);const wrong=dialog();run("SR.panel.key='valid'");click('sr-cancel');click('sr-restore:'+id);type('sr-source','personal');type('sr-name','Recovered');click('sr-review');run("SR.panel.restore='interrupted'");click('sr-apply');const interrupted=dialog();console.log(JSON.stringify({wrong,interrupted,balance:balance(),spaces:run('ST.spaces.length'),records:run('REC.ledger.length'),restores:run('SR.restores.length')}));
""")
  self.assertIn('key',d['wrong'].lower())
  self.assertIn('Interrupted',d['interrupted'])
  self.assertEqual((d['balance'],d['spaces'],d['records'],d['restores']),(99200,1,1,0))
 def test_replace_retains_newer_source_in_a_separate_recovery_book(self):
  d=browser(BACKUP_SETUP+"""
addExpense('Corner','8.00');const id=backup();home();addExpense('Later','3.00');recovery();click('sr-backups');click('sr-backup:'+id);click('sr-restore:'+id);type('sr-mode','replace');type('sr-source','personal');type('sr-name','Current data before restore');click('sr-review');const preview=dialog();click('sr-apply');const source=balance(),sid=run('SR.restores.at(-1).safety');run('ST.space="'+sid+'";UI.page=null;render()');console.log(JSON.stringify({preview,source,safety:balance(),count:run('srRecords().length')}));
""")
  self.assertIn('separate recovery copy',d['preview'])
  self.assertEqual((d['source'],d['safety'],d['count']),(99200,98900,2))

class RecoveryDeletionAndFileTests(unittest.TestCase):
 def test_owner_book_deletion_retains_unrelated_book_and_unknown_cloud_receipt(self):
  d=browser(SETUP+"""
setupSpace('shared');const record=addExpense('Shared charge','8.00');run("UI.sheet=null;UI.page=null");click('st-open');click('st-page:sync');click('sr-hub');click('sr-delete-current');type('sr-scope','book');type('sr-confirmation','DELETE');click('sr-review');const preview=dialog();click('sr-apply');const id=run('SR.deletions.at(-1).id');run("SR.panel.deletion='unknown'");click('sr-delete-send:'+id);const unknown=screenText();click('sr-delete-send:'+id);click('sr-delete-check:'+id);console.log(JSON.stringify({preview,unknown,job:run('SR.deletions.at(-1)'),spaces:run('ST.spaces.map(x=>x.id)'),records:run('REC.ledger.length')}));
""")
  self.assertIn('Shared charge',d['preview'])
  self.assertIn('Outcome unknown',d['unknown'])
  self.assertEqual(d['job']['cloud'],'confirmed')
  self.assertEqual(d['job']['attempts'],1)
  self.assertIn('personal',d['spaces'])
  self.assertNotIn('home',d['spaces'])
  self.assertEqual(d['records'],0)
 def test_cloud_only_and_provider_unsupported_do_not_erase_local_finances(self):
  d=browser(SR_SETUP+"""
addExpense('Corner','8.00');recovery();click('sr-delete-current');type('sr-scope','cloud-copy');type('sr-confirmation','DELETE');click('sr-review');click('sr-apply');const id=run('SR.deletions.at(-1).id');run("SR.panel.deletion='failed'");click('sr-delete-send:'+id);run("SR.panel.provider='unsupported'");click('sr-provider-delete:'+id);console.log(JSON.stringify({balance:balance(),count:run('REC.ledger.length'),job:run('SR.deletions.at(-1)'),text:screenText()}));
""")
  self.assertEqual((d['balance'],d['count']),(99200,1))
  self.assertEqual((d['job']['cloud'],d['job']['provider']),('failed','unsupported'))
  self.assertIn('Independent backups and exported copies remain',d['text'])
 def test_file_setup_device_receipt_access_loss_and_reconnect_keep_one_local_record(self):
  d=browser(SR_SETUP+"""
addExpense('Corner','8.00');recovery();click('sr-file');click('sr-file-connect');type('sr-account','Personal Files');type('sr-path','Finance / Pocket');click('sr-review');const preview=dialog();click('sr-apply');click('sr-file-authorize');type('sr-device','ipad');click('sr-review');click('sr-apply');click('sr-file-upload');click('sr-file-receive');click('sr-file-receive');const count=run('Object.keys(srStore().file.received).length');run("SR.panel.file='revoked'");click('sr-file-upload');const revoked=screenText();click('sr-file-disconnect');click('sr-review');click('sr-apply');console.log(JSON.stringify({preview,revoked,count,balance:balance(),records:run('REC.ledger.length'),connected:run('srStore().file.connected')}));
""")
  self.assertIn('Key recovery',d['preview'])
  self.assertIn('Storage access revoked',d['revoked'])
  self.assertEqual((d['count'],d['balance'],d['records'],d['connected']),(1,99200,1,False))
 def test_backup_unknown_delivery_resolves_same_copy_before_retry(self):
  d=browser(BACKUP_SETUP+"""
addExpense('Corner','8.00');const id=backup();run("SR.panel.delivery='unknown'");click('sr-backup-deliver:'+id);const unknown=screenText();click('sr-backup-deliver:'+id);click('sr-backup-check:'+id);console.log(JSON.stringify({unknown,state:run('SR.backups.at(-1).delivery'),attempts:run('SR.backups.at(-1).attempts'),copies:run('Object.keys(SR.backupReceipts).length'),balance:balance()}));
""")
  self.assertIn('unknown',d['unknown'].lower())
  self.assertEqual((d['state'],d['attempts'],d['copies'],d['balance']),('confirmed',1,1,99200))

class RecoveryEntitlementTests(unittest.TestCase):
 def test_pending_purchase_unknown_verification_and_restore_change_rights_only(self):
  d=browser(SR_SETUP+"""
addExpense('Corner','8.00');recovery();click('sr-purchases');click('sr-offer:monthly');const offer=screenText();click('sr-purchase:monthly');click('sr-review');run("SR.panel.purchase='pending'");click('sr-apply');const pending=run('SR.ent.state'),request=run('SR.ent.requests.at(-1).id');run("SR.panel.verification='verified'");click('sr-purchase-check:'+request);const granted=run('SR.ent.state');run("SR.ent.state='expired'");click('sr-purchase-restore');click('sr-review');run("SR.panel.purchase='unknown'");click('sr-apply');const restore=run('SR.ent.requests.at(-1).id'),unknown=run('SR.ent.state');click('sr-purchase-check:'+restore);console.log(JSON.stringify({offer,pending,granted,unknown,final:run('SR.ent.state'),balance:balance(),count:run('REC.ledger.length'),requests:run('SR.ent.requests.length')}));
""")
  self.assertIn('Example price',d['offer'])
  self.assertIn('Auto-renews monthly',d['offer'])
  self.assertEqual((d['pending'],d['granted'],d['unknown'],d['final']),('free','active','expired','active'))
  self.assertEqual((d['balance'],d['count'],d['requests']),(99200,1,2))
 def test_invalid_restore_cannot_grant_membership_or_family_finance_access(self):
  d=browser(SR_SETUP+"""
recovery();click('sr-purchases');click('sr-purchase-restore');click('sr-review');run("SR.panel.verification='unverified'");click('sr-apply');const unverified=run('SR.ent.state');run("SR.panel.verification='verified';SR.ent.owner='family';SR.ent.state='active';SR.ent.product='monthly'");click('sr-family');console.log(JSON.stringify({unverified,spaces:run('ST.spaces.map(s=>s.id)'),family:screenText(),balance:balance()}));
""")
  self.assertEqual(d['unverified'],'free')
  self.assertEqual(d['spaces'],['personal'])
  self.assertIn('No financial books are shared by purchase access',d['family'])
  self.assertEqual(d['balance'],100000)
 def test_expiry_pauses_only_named_paid_action_and_retains_queue_read_export(self):
  d=browser(SR_SETUP+"""
addExpense('Corner','8.00');recovery();const job=currentJob();click('sr-purchases');click('sr-offer:monthly');click('sr-purchase:monthly');click('sr-review');click('sr-apply');click('sr-hub');run("srStore().paid=true;SR.ent.state='expired'");click('sr-send:'+job);const paused=screenText();click('sr-purchases');const access=screenText();run("SR.ent.state='grace';SR.ent.product='monthly';SR.ent.until='2026-10-01'");click('sr-hub');click('sr-send:'+job);console.log(JSON.stringify({paused,access,state:run('srJob("'+job+'").state'),balance:balance(),records:run('REC.ledger.length')}));
""")
  self.assertIn('Paid action paused',d['paused'])
  self.assertIn('Local read, entry and export remain available',d['access'])
  self.assertEqual((d['state'],d['balance'],d['records']),('uploaded',99200,1))

class RecoveryGroupedDeliveryTests(unittest.TestCase):
 def test_transfer_without_fee_queues_and_delivers_one_complete_group(self):
  d=browser(SR_SETUP+"""
run("S.screen='capital';render()");click('add-account');type('rec-acct-name','Reserve');type('rec-acct-balance','0.00');click('rec-acct-save');home();click('add');click('entry:Expense');click('entry-type:Transfer');click('entry-xfer-account:to');click('entry-xfer-set:to:Reserve');type('entry-amount','100.00');click('entry-save');click('rec-done');recovery();const job=currentJob();click('sr-send:'+job);click('sr-receive:'+job);console.log(JSON.stringify({jobs:run('srStore().jobs.length'),ids:run('srJob("'+job+'").ids.length'),event:run('srJob("'+job+'").event'),source:balance(),target:run("recAcctBals(stSpace(),recAcctByName('Reserve'))[0].minor"),receipts:run('Object.keys(SR.deviceReceipts).length')}));
""")
  self.assertEqual((d['jobs'],d['ids'],d['source'],d['target'],d['receipts']),(1,2,90000,10000,1))
  self.assertEqual(d['event']['kind'],'transfer')
 def test_unknown_revision_review_cannot_bypass_original_receipt_resolution(self):
  d=browser(SR_SETUP+"""
addExpense('Corner','8.00');recovery();const job=currentJob();run("SR.panel.delivery='unknown'");click('sr-send:'+job);click('sr-job-review:'+job);click('sr-review');const before=run('srJob("'+job+'").operation');console.log(JSON.stringify({before,state:run('srJob("'+job+'").state'),text:dialog(),receipts:run('Object.keys(SR.cloudReceipts).length')}));
""")
  self.assertEqual((d['state'],d['receipts']),('unknown',1))
  self.assertIn('original',d['text'].lower())

class RecoveryBoundaryTests(unittest.TestCase):
 def test_corrupt_shape_and_commit_interruption_preserve_source_and_all_spaces(self):
  d=browser(BACKUP_SETUP+"""
addExpense('Corner','8.00');const id=backup();click('sr-restore:'+id);type('sr-source','personal');type('sr-name','Recovered');click('sr-review');run("SR.panel.restore='commit-failure'");click('sr-apply');const failed=dialog(),count=run('ST.spaces.length');run("SR.panel.restore='complete';SR.backups.at(-1).payload.books[0].families.ledger.groups=null;SR.backups.at(-1).checksum=srDigest(SR.backups.at(-1).payload)");click('sr-cancel');click('sr-restore:'+id);const invalid=dialog();console.log(JSON.stringify({failed,invalid,count,balance:balance(),spaces:run('ST.spaces.length'),restores:run('SR.restores.length')}));
""")
  self.assertIn('Original data was kept',d['failed'])
  self.assertIn('shape',d['invalid'])
  self.assertEqual((d['count'],d['balance'],d['spaces'],d['restores']),(1,99200,1,0))
 def test_russian_backup_review_and_purchase_terms_are_localized_and_masked(self):
  d=browser(BACKUP_SETUP+"""
addExpense('Corner','8.00');recovery();click('sr-backups');click('sr-backup-new');type('sr-name','Copy');click('sr-review');const archive=dialog();click('sr-cancel');click('sr-hub');click('sr-purchases');click('sr-offer:monthly');const offer=screenText();run('hiddenAmounts=true;render()');console.log(JSON.stringify({archive,offer,hidden:screenText()}));
""",lang='ru')
  self.assertEqual(no_english(d['archive'],allow_extra={'Copy','StoreKit'}),[])
  self.assertIn('Продлевается автоматически',d['offer'])
  self.assertNotIn('9,99',d['hidden'])
 def test_cancelled_refunded_and_expired_purchase_do_not_grant_renewed_rights(self):
  d=browser(SR_SETUP+"""
recovery();click('sr-purchases');click('sr-offer:monthly');click('sr-purchase:monthly');click('sr-review');run("SR.panel.purchase='cancelled'");click('sr-apply');click('sr-purchase-check:'+run('SR.ent.requests.at(-1).id'));const cancelled=run('SR.ent.state');click('sr-offer:monthly');click('sr-purchase:monthly');click('sr-review');run("SR.panel.purchase='verified'");click('sr-apply');panel('p1:sr-ent-refunded');click('sr-purchase-restore');click('sr-review');click('sr-apply');const refunded=run('SR.ent.state');console.log(JSON.stringify({cancelled,refunded,restore:run('SR.ent.requests.at(-1).state'),balance:balance()}));
""")
  self.assertEqual((d['cancelled'],d['refunded'],d['restore'],d['balance']),('free','refunded','empty',100000))

class RecoveryIndependentAuthorityTests(unittest.TestCase):
 def test_viewer_can_restore_own_purchase_without_gaining_shared_write_rights(self):
  d=browser(SR_SETUP+"""
recovery();click('sr-purchases');click('sr-offer:monthly');click('sr-purchase:monthly');click('sr-review');click('sr-apply');run("stSetSpaces('persisted');ST.space='home';stSpace().members.find(m=>m.id==='you').role='Viewer';UI.sheet=null;UI.page='sr-purchases';render();SR.ent.state='expired'");click('sr-purchase-restore');click('sr-review');click('sr-apply');console.log(JSON.stringify({state:run('SR.ent.state'),role:run('stRole()'),writable:run('!isReadOnly()'),records:run('REC.ledger.length')}));
""")
  self.assertEqual((d['state'],d['role'],d['writable'],d['records']),('active','Viewer',False,0))
 def test_selected_provider_file_deletion_has_its_own_confirmation(self):
  d=browser(SR_SETUP+"""
addExpense('Corner','8.00');recovery();click('sr-file');click('sr-file-connect');type('sr-account','Personal Files');type('sr-path','Finance / Pocket');click('sr-review');click('sr-apply');click('sr-file-upload');click('sr-hub');click('sr-delete-current');type('sr-scope','provider-copy');type('sr-confirmation','DELETE');click('sr-review');click('sr-apply');const id=run('SR.deletions.at(-1).id');click('sr-provider-delete:'+id);const preview=dialog(),before=run('Object.keys(SR.providerReceipts).length');type('sr-confirmation','DELETE');click('sr-review');click('sr-apply');console.log(JSON.stringify({preview,before,state:run('SR.deletions.at(-1).provider'),receipts:run('Object.keys(SR.providerReceipts).length'),balance:balance()}));
""")
  self.assertIn('Personal Files',d['preview'])
  self.assertIn('Finance / Pocket',d['preview'])
  self.assertEqual((d['before'],d['state'],d['receipts'],d['balance']),(0,'confirmed',1,99200))
 def test_post_commit_unknown_restore_resolves_one_operation_without_duplicate_book(self):
  d=browser(BACKUP_SETUP+"""
addExpense('Corner','8.00');const id=backup();click('sr-restore:'+id);type('sr-source','personal');type('sr-name','Recovered');click('sr-review');run("SR.panel.restore='unknown-after-commit'");click('sr-apply');const rid=run('SR.restores.at(-1).id'),unknown=screenText(),before=run('ST.spaces.length');click('sr-restore-check:'+rid);click('sr-restore-check:'+rid);console.log(JSON.stringify({unknown,before,after:run('ST.spaces.length'),state:run('SR.restores.at(-1).state'),balance:balance()}));
""")
  self.assertIn('Outcome unknown',d['unknown'])
  self.assertEqual((d['before'],d['after'],d['state'],d['balance']),(2,2,'local-complete',99200))

class RecoveryReadOnlyReviewTests(unittest.TestCase):
 def test_financial_edit_preview_does_not_queue_a_speculative_revision(self):
  d=browser(SR_SETUP+"""
const id=addExpense('Corner','8.00');const before=run('srStore().jobs.length');click('record:'+id);click('record-edit');type('entry-amount','9.00');click('entry-save');const proposed=run('srStore().jobs.length'),cash=balance();click('rec-edit-save');console.log(JSON.stringify({before,proposed,cash,after:run('srStore().jobs.length'),balance:balance()}));
""")
  self.assertEqual(d,{'before':1,'proposed':1,'cash':99200,'after':2,'balance':99100})
 def test_offer_russian_copy_contains_no_untranslated_renewal_label(self):
  d=browser(SR_SETUP+"""
recovery();click('sr-purchases');click('sr-offer:monthly');console.log(JSON.stringify({text:screenText()}));
""",lang='ru')
  self.assertEqual(no_english(d['text'],allow_extra={'StoreKit'}),[])

class RecoveryReplayIsolationTests(unittest.TestCase):
 def test_new_space_restore_does_not_overwrite_the_original_command_receipt(self):
  d=browser(BACKUP_SETUP+"""
const record=addExpense('Corner','8.00'),token=run('Object.keys(REC.tokens).find(k=>REC.tokens[k].record?.id==="'+record+'")'),id=backup();click('sr-backups');restore(id);const restored=run('ST.space');console.log(JSON.stringify({record,receipt:run('REC.tokens["'+token+'"].record.id'),receiptBook:run('REC.tokens["'+token+'"].record.space'),restored,balance:balance(),audit:run('Object.keys(REC.tokens).filter(k=>k.startsWith("sr-restored-")).length')}));
""")
  self.assertEqual((d['receipt'],d['receiptBook'],d['balance']),(d['record'],'personal',99200))
  self.assertNotEqual(d['restored'],'personal')
  self.assertEqual(d['audit'],1)
