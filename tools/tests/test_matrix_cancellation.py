"""Dirty cancellation, import continuation and original delivery identity by public events."""
import unittest
from test_root_mockup_p1 import browser
from test_connection_workflows import CN_SETUP

class CancellationTests(unittest.TestCase):
    def test_connector_cancel_keeps_input_until_explicit_discard(self):
        d=browser(CN_SETUP+"""
connections();click('cn-api');click('cn-new-grant');type('cn-name','Keep my grant');click('cn-cancel');const warning=ask();let kept='',count=-1;if(warning){click('cn-cancel-keep');kept=q('#cn-name').value;click('cn-cancel');click('cn-cancel-discard');count=run('cnStore().grants.length');}console.log(JSON.stringify({warning,kept,count,draft:run('CN.draft'),sheet:!!q('[role="dialog"]'),balance:balance()}));
""")
        self.assertIn('Discard changes?',d['warning'])
        self.assertEqual((d['kept'],d['count'],d['draft'],d['sheet'],d['balance']),('Keep my grant',0,None,True,100000))  # the discarded draft leaves the hosted Personal data API page in Settings (AS-21)

    def test_discarded_binding_invalidates_late_authorization_return(self):
        d=browser(CN_SETUP+"""
connect();type('cn-account','new');type('cn-name','Private source');click('cn-cancel');const warning=ask();if(warning)click('cn-cancel-discard');run("ACTION_HANDLERS['cn-auth-return']()");console.log(JSON.stringify({warning,auth:run('CN.auth'),draft:run('CN.draft'),connections:run('cnStore().connections.length'),balance:balance()}));
""")
        self.assertIn('Discard changes?',d['warning'])
        self.assertEqual((d['auth'],d['draft'],d['connections'],d['balance']),(None,None,0,100000))

    def test_import_close_keeps_mapping_until_explicit_discard(self):
        d=browser(CN_SETUP+"""
home();click('more');click('rec-import-open');click('rec-imp-file:bank');click('rec-imp-next');click('close');const warning=ask();let phase='',file='';if(warning){click('rec-imp-cancel-keep');phase=run('REC.imp.phase');file=run('REC.imp.file.id');click('close');click('rec-imp-cancel-discard');}console.log(JSON.stringify({warning,phase,file,imp:run('REC.imp'),sheet:!!q('[role="dialog"]'),ledger:run('REC.ledger.length'),balance:balance()}));
""")
        self.assertIn('Discard import review?',d['warning'])
        self.assertEqual((d['phase'],d['file'],d['imp'],d['sheet'],d['ledger'],d['balance']),('review','bank',None,False,0,100000))

    def test_partial_import_pause_resumes_original_batch_without_second_acceptance(self):
        d=browser(CN_SETUP+"""
home();click('more');click('rec-import-open');click('rec-imp-file:ofx');click('rec-imp-next');run("REC.panel.importFail='on'");click('rec-imp-commit');const original=run('REC.imp.commit.bid'),accepted=run('REC.ledger.length');click('close');const warning=ask();let paused='',resumed='',after=-1;if(warning){click('rec-imp-cancel-pause');paused=screenText();click('rec-imp-resume');resumed=run('REC.imp.commit.bid');click('rec-imp-retry');after=run('REC.ledger.length');}console.log(JSON.stringify({warning,original,accepted,paused,resumed,after,unique:run('new Set(REC.ledger.map(r=>r.id)).size')}));
""")
        self.assertIn('Pause import?',d['warning'])
        self.assertEqual(d['accepted'],10)
        self.assertIn('Import paused',d['paused'])
        self.assertEqual(d['resumed'],d['original'])
        self.assertEqual((d['after'],d['unique']),(24,24))

    def test_cancel_is_dirty_review_and_clean_auth_close_clears_scope(self):
        d=browser(CN_SETUP+"""
connections();click('cn-api');click('cn-new-grant');type('cn-name','Keep via Cancel');click('cn-cancel');const warning=ask();click('cn-cancel-keep');const kept=q('#cn-name').value;click('cn-cancel');click('cn-cancel-discard');connections();click('cn-discover');click('cn-source:north');click('cn-authorize:north');click('cn-auth-continue');click('close');run("ACTION_HANDLERS['cn-auth-return']()");console.log(JSON.stringify({warning,kept,auth:run('CN.auth'),draft:run('CN.draft'),connections:run('cnStore().connections.length'),balance:balance()}));
""")
        self.assertIn('Discard changes?',d['warning'])
        self.assertEqual((d['kept'],d['auth'],d['draft'],d['connections'],d['balance']),('Keep via Cancel',None,None,0,100000))

    def test_cancelled_new_export_keeps_original_unknown_delivery_and_no_retry(self):
        d=browser(CN_SETUP+"""
connections();click('cn-spreadsheets');click('cn-sheet-connect');cnSave();click('cn-export');type('cn-name','Original report');type('cn-destination','monthly');run("CN.panel.delivery='unknown'");cnSave();const original=run('cnStore().deliveries[0].id');click('cn-export');type('cn-name','Cancelled replacement');click('cn-cancel');const warning=ask();click('cn-cancel-discard');console.log(JSON.stringify({warning,id:run('cnStore().deliveries[0].id'),state:run('cnStore().deliveries[0].state'),count:run('cnStore().deliveries.length'),retry:!!q('[data-action="cn-delivery-retry:'+original+'"]'),resolve:!!q('[data-action="cn-delivery-check:'+original+'"]'),balance:balance()}));
""")
        self.assertIn('Discard changes?',d['warning'])
        self.assertEqual((d['state'],d['count'],d['retry'],d['resolve'],d['balance']),('unknown',1,False,True,100000))

    def test_partial_import_explicit_discard_keeps_accepted_rows_and_no_hidden_resume(self):
        d=browser(CN_SETUP+"""
home();click('more');click('rec-import-open');click('rec-imp-file:ofx');click('rec-imp-next');run("REC.panel.importFail='on'");click('rec-imp-commit');const original=run('REC.imp.commit.bid');click('close');click('rec-imp-cancel-discard');const notice=screenText(),accepted=run('REC.ledger.length');click('more');click('rec-import-open');console.log(JSON.stringify({notice,accepted,phase:run('REC.imp.phase'),batches:run('Object.keys(REC.impBatches)'),resume:!!q('[data-action="rec-imp-resume"]')}));
""")
        self.assertIn('Import stopped',d['notice'])
        self.assertEqual((d['accepted'],d['phase'],d['resume']),(10,'file',False))
        self.assertEqual(len(d['batches']),1)

    def test_import_back_preserves_review_then_discard_returns_to_settings_parent(self):
        d=browser(CN_SETUP+"""
home();click('st-open');click('st-page:data');click('st-na:Import a bank file');click('rec-imp-file:bank');click('rec-imp-next');click('rec-imp-back');click('rec-imp-back');click('sheet-back');const warning=ask();click('rec-imp-cancel-keep');const file=run('REC.imp.file.id');click('sheet-back');click('rec-imp-cancel-discard');console.log(JSON.stringify({warning,file,parent:dialog(),imp:run('REC.imp'),ledger:run('REC.ledger.length')}));
""")
        self.assertIn('Discard import review?',d['warning'])
        self.assertEqual(d['file'],'bank')
        self.assertIn('Import and export',d['parent'])
        self.assertIsNone(d['imp'])
        self.assertEqual(d['ledger'],0)

    def test_russian_import_cancellation_has_no_success_or_exposed_amount(self):
        d=browser(CN_SETUP+"""
home();click('more');click('rec-import-open');click('rec-imp-file:bank');click('rec-imp-next');run('hiddenAmounts=true;render()');click('close');console.log(JSON.stringify({text:ask(),count:run('REC.ledger.length'),balance:balance()}));
""",lang='ru')
        self.assertIn('Отменить проверку импорта?',d['text'])
        self.assertNotIn('Discard',d['text'])
        self.assertNotIn('1000',d['text'])
        self.assertEqual((d['count'],d['balance']),(0,100000))

    def test_paused_import_stays_in_original_book_and_resumes_after_switch(self):
        d=browser(CN_SETUP+"""
home();click('more');click('rec-import-open');click('rec-imp-file:ofx');click('rec-imp-next');run("REC.panel.importFail='on'");click('rec-imp-commit');const original=run('REC.imp.commit.bid');click('close');click('rec-imp-cancel-pause');run("stSetSpaces('persisted');render()");click('space');click('st-new');type('st-space-name','Other book');click('st-new-create');click('st-open');click('st-page:data');click('st-na:Import a bank file');const other=dialog(),otherPhase=run('REC.imp.phase');click('close');click('space');click('st-switch:personal');click('more');click('rec-import-open');const resumed=run('REC.imp.commit.bid');click('rec-imp-retry');console.log(JSON.stringify({other,otherPhase,original,resumed,count:run('REC.ledger.length'),books:run('new Set(REC.ledger.map(r=>r.space)).size')}));
""")
        self.assertNotIn('Pocket',d['other'])
        self.assertEqual(d['otherPhase'],'file')
        self.assertEqual(d['resumed'],d['original'])
        self.assertEqual((d['count'],d['books']),(24,1))

    def test_scoped_connector_discard_preserves_other_owners_pending_work(self):
        d=browser(CN_SETUP+"""
home();click('more');click('rec-import-open');click('rec-imp-file:ofx');click('rec-imp-next');run("REC.panel.importFail='on'");click('rec-imp-commit');const original=run('REC.imp.commit.bid');click('close');click('rec-imp-cancel-pause');run("S.screen='analytics';render()");click('insight-page:laptop');click('wb-setup');type('wb-date','2026-09-20');const comparison=run('JSON.stringify(WB.draft)');connections();click('cn-api');click('cn-new-grant');type('cn-name','Discard this only');click('cn-cancel');click('cn-cancel-discard');console.log(JSON.stringify({sameComparison:run('JSON.stringify(WB.draft)')===comparison,batch:run('REC.impPaused[budKey()].commit.bid'),original,grants:run('cnStore().grants.length'),accepted:run('REC.ledger.length')}));
""")
        self.assertTrue(d['sameComparison'])
        self.assertEqual(d['batch'],d['original'])
        self.assertEqual((d['grants'],d['accepted']),(0,10))

    def test_locked_read_only_and_hidden_resume_retain_original_import(self):
        d=browser(CN_SETUP+"""
home();click('more');click('rec-import-open');click('rec-imp-file:ofx');click('rec-imp-next');run("REC.panel.importFail='on'");click('rec-imp-commit');const original=run('REC.imp.commit.bid');click('close');click('rec-imp-cancel-pause');run("ST.lock.locked=true;render();ACTION_HANDLERS['rec-imp-resume']()");const locked=run('REC.imp'),keptLocked=run('REC.impPaused[budKey()].commit.bid');run("ST.lock.locked=false;S.detail='ro';render();ACTION_HANDLERS['rec-imp-resume']()");const readOnly=run('REC.imp');run("S.detail='net';hiddenAmounts=true;render()");click('rec-imp-resume');const resumed=run('REC.imp.commit.bid');click('rec-imp-retry');const warning=ask(),before=run('REC.ledger.length');click('rec-imp-hidden-go');console.log(JSON.stringify({original,locked,keptLocked,readOnly,resumed,warning,before,count:run('REC.ledger.length'),batches:run('Object.keys(REC.impBatches).length')}));
""")
        self.assertIsNone(d['locked'])
        self.assertIsNone(d['readOnly'])
        self.assertEqual(d['keptLocked'],d['original'])
        self.assertEqual(d['resumed'],d['original'])
        self.assertIn('Import rows with hidden amounts?',d['warning'])
        self.assertEqual((d['before'],d['count'],d['batches']),(10,24,1))

    def test_source_evidence_snapshot_restores_pending_rows_and_accepted_receipt_once(self):
        d=browser(CN_SETUP+"""
home();click('more');click('rec-import-open');click('rec-imp-file:ofx');click('rec-imp-next');run("REC.panel.importFail='on'");click('rec-imp-commit');const original=run('REC.imp.commit.bid');click('close');const pause=q('[data-action="rec-imp-cancel-pause"]');if(pause)pause.click();run("UI.sheet=null;UI.page=null");click('st-open');click('st-page:sync');click('sr-hub');click('sr-backups');click('sr-backup-new');type('sr-name','Pending review snapshot');click('sr-review');click('sr-apply');const id=run('SR.backups.at(-1).id'),imports=run('SR.backups.at(-1).payload.books[0].families.sourceEvidence.imports||null');if(!imports?.length){console.log(JSON.stringify({imports}));}else{click('sr-restore:'+id);type('sr-source','personal');type('sr-name','Recovered imports');click('sr-review');click('sr-apply');const target=run('ST.space');home();click('st-open');click('st-page:data');click('st-na:Import a bank file');const restored=run('REC.imp.commit.bid');click('rec-imp-retry');console.log(JSON.stringify({imports,original,restored,target,count:run('srRecords().length'),sourceCount:run('REC.ledger.filter(r=>r.space==="personal").length'),ledger:run('REC.ledger.length'),batches:run('Object.keys(REC.impBatches).length')}));}
""")
        self.assertIsNotNone(d['imports'])
        self.assertEqual(len(d['imports']),1)
        pending=d['imports'][0]
        self.assertEqual((pending['review']['commit']['done'],pending['review']['commit']['total'],len(pending['batch']['ids']),len(pending['seen'])),(10,24,10,10))
        self.assertNotIn('sheet',pending['review'])
        self.assertNotEqual(d['restored'],d['original'])
        self.assertNotEqual(d['target'],'personal')
        self.assertEqual((d['count'],d['sourceCount'],d['ledger'],d['batches']),(24,10,34,2))

    def test_invalid_import_archive_and_commit_interruption_preserve_all_source_stores(self):
        d=browser(CN_SETUP+"""
home();click('more');click('rec-import-open');click('rec-imp-file:ofx');click('rec-imp-next');run("REC.panel.importFail='on'");click('rec-imp-commit');click('close');click('rec-imp-cancel-pause');const before=run('JSON.stringify({paused:REC.impPaused,batches:REC.impBatches,seen:REC.impSeen})'),spaces=run('ST.spaces.length');run("UI.page=null");click('st-open');click('st-page:sync');click('sr-hub');click('sr-backups');click('sr-backup-new');type('sr-name','Pending snapshot');click('sr-review');click('sr-apply');const id=run('SR.backups.at(-1).id');run('SR.backups.at(-1).payload.books[0].families.sourceEvidence.imports[0].review.book="foreign";SR.backups.at(-1).checksum=srDigest(SR.backups.at(-1).payload)');click('sr-restore:'+id);type('sr-source','personal');type('sr-name','Bad restore');click('sr-review');const invalid=dialog();run('SR.backups.at(-1).payload.books[0].families.sourceEvidence.imports[0].review.book="personal:fresh";SR.backups.at(-1).checksum=srDigest(SR.backups.at(-1).payload)');click('sr-review');run("SR.panel.restore='commit-failure'");click('sr-apply');console.log(JSON.stringify({invalid,failure:dialog(),spaces,afterSpaces:run('ST.spaces.length'),same:run('JSON.stringify({paused:REC.impPaused,batches:REC.impBatches,seen:REC.impSeen})')===before,count:run('REC.ledger.length')}));
""")
        self.assertIn('An import review has an unresolved book or account',d['invalid'])
        self.assertIn('Restore could not be committed',d['failure'])
        self.assertEqual(d['afterSpaces'],d['spaces'])
        self.assertTrue(d['same'])
        self.assertEqual(d['count'],10)

    def test_cancelled_external_authorization_keeps_source_access_uncertain(self):
        d=browser(CN_SETUP+"""
connections();click('cn-discover');click('cn-source:north');click('cn-authorize:north');click('cn-auth-continue');click('cn-auth-cancel');const source=screenText(),review=!!q('[data-action="cn-auth-source-check"]');if(review)click('cn-auth-source-check');console.log(JSON.stringify({source,review,detail:dialog(),auth:run('CN.auth'),connections:run('cnStore().connections.length'),balance:balance()}));
""")
        self.assertIn('Source access may remain',d['source'])
        self.assertTrue(d['review'])
        self.assertIn('Review access in the source account',d['detail'])
        self.assertEqual((d['auth'],d['connections'],d['balance']),(None,0,100000))

    def test_archived_bound_account_has_positive_restore_and_keeps_original_remainder(self):
        d=browser(CN_SETUP+"""
home();click('more');click('rec-import-open');click('rec-imp-file:ofx');click('rec-imp-next');run("REC.panel.importFail='on'");click('rec-imp-commit');const original=run('REC.imp.commit.bid');click('close');click('rec-imp-cancel-pause');run("S.screen='capital';render()");click('account-page:Pocket');click('rec-account-menu');click('rec-acct-archive');click('rec-acct-archive-go');home();click('more');click('rec-import-open');const reason=dialog(),count=run('REC.ledger.length');click('account-page:Pocket');click('rec-account-menu');click('rec-acct-restore');home();click('more');click('rec-import-open');const resumed=run('REC.imp.commit.bid');click('rec-imp-retry');console.log(JSON.stringify({reason,count,original,resumed,after:run('REC.ledger.length')}));
""")
        self.assertIn('Import account changed',d['reason'])
        self.assertEqual(d['count'],10)
        self.assertEqual(d['resumed'],d['original'])
        self.assertEqual(d['after'],24)

    def test_stale_retry_after_lock_does_not_accept_remaining_rows(self):
        d=browser(CN_SETUP+"""
home();click('more');click('rec-import-open');click('rec-imp-file:ofx');click('rec-imp-next');run("REC.panel.importFail='on'");click('rec-imp-commit');const retry=q('[data-action="rec-imp-retry"]');run('ST.lock.locked=true;render()');retry.click();const count=run('REC.ledger.length');run('ST.lock.locked=false;render()');click('rec-imp-retry');console.log(JSON.stringify({count,after:run('REC.ledger.length'),batches:run('Object.keys(REC.impBatches).length')}));
""")
        self.assertEqual((d['count'],d['after'],d['batches']),(10,24,1))

    def test_hidden_binding_placeholder_closes_its_own_auth_request(self):
        d=browser(CN_SETUP+"""
connections();click('cn-discover');click('cn-source:north');run('hiddenAmounts=true;render()');click('cn-authorize:north');click('cn-auth-continue');click('cn-auth-return');const masked=dialog();click('close');run("ACTION_HANDLERS['cn-auth-return']()");console.log(JSON.stringify({masked,auth:run('CN.auth'),draft:run('CN.draft'),sheet:!!q('[role="dialog"]'),count:run('cnStore().connections.length')}));
""")
        self.assertIn('Amounts are hidden',d['masked'])
        self.assertEqual((d['auth'],d['draft'],d['sheet'],d['count']),(None,None,True,0))  # the hosted connection page stays in Settings (AS-21)

    def test_failed_replace_restore_keeps_current_comparison_choice(self):
        d=browser(CN_SETUP+"""
run("S.screen='planning';render()");click('more');click('lf-hub');click('lf-list:job');click('lf-new:job');type('lf-name','Hourly job');type('lf-rateAmount','20.00');type('lf-basisHours','8');click('lf-review');click('lf-apply');const job=run('lfRows("job")[0].id');home();run("S.screen='analytics';render()");click('insight-page:laptop');click('wb-setup');type('wb-mode','jobs');click('wb-job:'+job);click('wb-review');click('wb-apply');home();click('st-open');click('st-page:sync');click('sr-hub');click('sr-backups');click('sr-backup-new');type('sr-name','Selected job snapshot');click('sr-review');click('sr-apply');const id=run('SR.backups.at(-1).id');home();run("S.screen='analytics';render()");click('insight-page:laptop');click('wb-setup');type('wb-mode','none');click('wb-review');click('wb-apply');home();click('st-open');click('st-page:sync');click('sr-hub');click('sr-backups');click('sr-backup:'+id);click('sr-restore:'+id);type('sr-source','personal');type('sr-mode','replace');type('sr-name','Recovery current');click('sr-review');run("SR.panel.restore='commit-failure'");click('sr-apply');console.log(JSON.stringify({failure:dialog(),mode:run('wbStore().mode'),jobs:run('lfRows("job").map(x=>x.id)'),book:run('ST.space'),balance:balance()}));
""")
        self.assertIn('Restore could not be committed',d['failure'])
        self.assertEqual((d['mode'],d['book'],d['balance']),('none','personal',100000))
        self.assertEqual(len(d['jobs']),1)

    def test_malformed_comparison_snapshot_is_rejected_before_mutation(self):
        variants={
            'jobs': 'b.families.analysis.comparison.jobs={}',
            'foreign_job':'b.families.analysis.comparison.jobs=["foreign-job"]',
            'overrides':'b.families.analysis.comparison.overrides={"foreign-job":"8"}',
            'cost':'b.families.analysis.comparison.cost="foreign-record"',
            'date':'b.families.analysis.comparison.date="not-a-date"',
            'mode':'b.families.analysis.comparison.mode="unrecognized"',
        }
        for name,mutation in variants.items():
            with self.subTest(field=name):
                d=browser(CN_SETUP+f"""
run("S.screen='analytics';render()");click('insight-page:laptop');click('wb-setup');type('wb-mode','none');click('wb-review');click('wb-apply');home();click('st-open');click('st-page:sync');click('sr-hub');click('sr-backups');click('sr-backup-new');type('sr-name','Comparison snapshot');click('sr-review');click('sr-apply');const id=run('SR.backups.at(-1).id'),spaces=run('ST.spaces.length');run('(()=>{{const b=SR.backups.at(-1).payload.books[0];{mutation};SR.backups.at(-1).checksum=srDigest(SR.backups.at(-1).payload);}})()');click('sr-restore:'+id);type('sr-source','personal');type('sr-name','Invalid comparison');click('sr-review');const reason=dialog();if(q('[data-action="sr-apply"]'))click('sr-apply');console.log(JSON.stringify({{reason,spaces,after:run('ST.spaces.length'),book:run('ST.space'),mode:run('WB.by["personal:fresh"].mode'),balance:balance()}}));
""")
                self.assertIn('An archived comparison input is invalid or belongs to another book',d['reason'])
                self.assertEqual((d['after'],d['book'],d['mode'],d['balance']),(d['spaces'],'personal','none',100000))

    def test_actual_lock_retains_active_review_and_partial_batch_without_explicit_pause(self):
        for phase in ('review','partial'):
            with self.subTest(phase=phase):
                command="run(\"REC.panel.importFail='on'\");click('rec-imp-commit');" if phase=='partial' else ''
                d=browser(CN_SETUP+f"""
home();click('more');click('rec-import-open');click('rec-imp-file:ofx');click('rec-imp-next');{command}const original=run('REC.imp.commit?.bid||null');panel('st:lock');click('st-unlock');click('more');click('rec-import-open');console.log(JSON.stringify({{file:run('REC.imp.file?.id||null'),phase:run('REC.imp.phase'),original,batch:run('REC.imp.commit?.bid||null'),count:run('REC.ledger.length')}}));
""")
                self.assertEqual(d['file'],'ofx')
                self.assertEqual(d['phase'],'done' if phase=='partial' else 'review')
                self.assertEqual(d['batch'],d['original'])
                self.assertEqual(d['count'],10 if phase=='partial' else 0)

    def test_book_deletion_clears_its_pending_import_and_comparison_without_other_book_or_backup_loss(self):
        d=browser(CN_SETUP+"""
const optional=()=>{home();run("S.screen='analytics';render()");run("ACTION_HANDLERS['insight-page']('laptop')");click('wb-setup');type('wb-mode','none');click('wb-review');click('wb-apply');};
const partial=()=>{home();click('st-open');click('st-page:data');click('st-na:Import a bank file');click('rec-imp-file:ofx');click('rec-imp-next');run("REC.panel.importFail='on'");click('rec-imp-commit');click('close');click('rec-imp-cancel-pause');};optional();partial();const personal=run('REC.impPaused["personal:fresh"].commit.bid');home();click('st-open');click('st-page:sync');click('sr-hub');click('sr-backups');click('sr-backup-new');type('sr-name','Retained personal copy');click('sr-review');click('sr-apply');const backup=run('SR.backups.at(-1).id');setupSpace('shared');optional();partial();const homeBatch=run('REC.impPaused.home.commit.bid');home();click('st-open');click('st-page:sync');click('sr-hub');click('sr-delete-current');type('sr-scope','book');type('sr-confirmation','DELETE');click('sr-review');click('sr-apply');console.log(JSON.stringify({homeImport:run('!!REC.impPaused.home'),homeChoice:run('!!WB.by.home'),homeBatch:run('!!REC.impBatches['+JSON.stringify(homeBatch)+']'),homeSeen:run('Object.keys(REC.impSeen).some(k=>k.startsWith("home|"))'),personal:run('REC.impPaused["personal:fresh"].commit.bid'),personalOriginal:personal,personalChoice:run('WB.by["personal:fresh"].mode'),backupKept:run('SR.backups.some(b=>b.id==='+JSON.stringify(backup)+')'),records:run('REC.ledger.length')}));
""")
        self.assertEqual((d['homeImport'],d['homeChoice'],d['homeBatch'],d['homeSeen']),(False,False,False,False))
        self.assertEqual(d['personal'],d['personalOriginal'])
        self.assertEqual((d['personalChoice'],d['backupKept'],d['records']),('none',True,10))

    def test_precommit_archive_account_name_is_owned_even_with_a_valid_binding(self):
        d=browser(CN_SETUP+"""
home();click('more');click('rec-import-open');click('rec-imp-file:bank');click('rec-imp-next');panel('st:lock');click('st-unlock');click('st-open');click('st-page:sync');click('sr-hub');click('sr-backups');click('sr-backup-new');type('sr-name','Uncommitted review');click('sr-review');click('sr-apply');const id=run('SR.backups.at(-1).id'),spaces=run('ST.spaces.length');run('SR.backups.at(-1).payload.books[0].families.sourceEvidence.imports[0].review.acct="Foreign account";SR.backups.at(-1).checksum=srDigest(SR.backups.at(-1).payload)');click('sr-restore:'+id);type('sr-source','personal');type('sr-name','Invalid precommit');click('sr-review');const reason=dialog();if(q('[data-action="sr-apply"]'))click('sr-apply');console.log(JSON.stringify({reason,spaces,after:run('ST.spaces.length'),account:run('REC.impPaused["personal:fresh"].acct'),count:run('REC.ledger.length')}));
""")
        self.assertIn('An import review has an unresolved book or account',d['reason'])
        self.assertEqual((d['after'],d['account'],d['count']),(d['spaces'],'Pocket',0))
