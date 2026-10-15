"""Offline AI session/control routes; no native model, provider or scheduler acceptance."""
import unittest
from test_root_mockup_p1 import browser, EV_PRE

# AS-3: Model choice, Profile detail, Usage and limits, and Periodic reviews are the Settings AI page, not the Ask AI page
AXS = """
const axs = (a) => { if (!q('[data-action="' + a + '"]')) { run("UI.sheet = null; handleAction('st-open', null); handleAction('st-page:ai', null)"); } click(a); };
"""

class AIHistoryTests(unittest.TestCase):
    def test_completed_run_has_history_and_same_scope_followup_thread(self):
        data=browser(EV_PRE+AXS+"""
answer();const first=run('AX.runs[0].id'),thread=run('AX.runs[0].thread');click('ax-history');const history=dialog();click('ax-run:'+first);const detail=dialog();click('ax-follow:'+first);aiAsk('Why this category?');const count=run('AX.runs.length'),threads=run('AX.runs.map(r=>r.thread)');console.log(JSON.stringify({history,detail,count,thread,threads,ledger:run('REC.ledger.length')}));
""")
        self.assertIn('Completed',data['history'])
        self.assertIn('Input cutoff',data['detail'])
        self.assertEqual(data['count'],2)
        self.assertEqual(data['threads'],[data['thread']]*2)
        self.assertEqual(data['ledger'],0)

    def test_saved_result_is_immutable_stale_hidden_and_delete_is_local_trash(self):
        data=browser(EV_PRE+AXS+"""
answer();const id=run('AX.runs[0].id'),total=run('AX.runs[0].result.claims[0].value');click('ax-history');click('ax-run:'+id);click('ax-save:'+id);run("editRecord('video',{amount:'-112.99'});render()");const stale=dialog();click('ax-export:'+id);const exportReview=dialog();click('ax-export-confirm:'+id);const exported=run('AX.exports.length');run('UI.sheet=null;hiddenAmounts=true;render()');click('ax-history');click('ax-run:'+id);const hidden=dialog();click('ax-delete:'+id);click('ax-delete-confirm:'+id);console.log(JSON.stringify({total,after:run('AX.runs[0].result.claims[0].value'),stale,exportReview,exported,hidden,deleted:run('AX.runs[0].trashed'),trash:run('AX.runs[0].trashUntil')}));
""")
        self.assertEqual(data['total'],data['after'])
        self.assertIn('Stale',data['stale'])
        self.assertIn('Export disclosure',data['exportReview'])
        self.assertEqual(data['exported'],1)
        self.assertIn('Amounts are hidden',data['hidden'])
        self.assertTrue(data['deleted'])
        self.assertTrue(data['trash'])

class AIProfileTests(unittest.TestCase):
    def test_model_catalog_permission_and_unknown_capability_block_without_fallback(self):
        data=browser(EV_PRE+AXS+"""
aiGo('openai');axs('ax-models');click('ax-model:unknown');const unknown=dialog();axs('ax-models');click('ax-model:no-access');const permission=dialog();axs('ax-models');click('ax-model:grounded');click('ax-model-use');run('UI.sheet=null;render()');aiAsk(SPEND);const review=dialog();console.log(JSON.stringify({unknown,permission,review,route:run('ST.ai.route'),sends:sentCount()}));
""")
        self.assertIn('Unknown required capability',data['unknown'])
        self.assertIn('Account permission missing',data['permission'])
        self.assertIn('Standard model',data['review'])
        self.assertEqual((data['route'],data['sends']),('openai',0))

    def test_profile_detail_rotation_rejection_and_local_removal(self):
        data=browser(EV_PRE+AXS+"""
aiGo('anthropic');axs('ax-profile');const before=dialog();click('ax-profile-edit');type('ax-name','Work analysis');type('ax-workspace','Team workspace');type('ax-handle','synthetic-key-2');run("AX.panel.validation='rejected'");click('ax-review');const denied=dialog();run("AX.panel.validation='valid'");click('ax-review');click('ax-apply');const detail=dialog();click('ax-profile-remove');click('ax-profile-remove-confirm');console.log(JSON.stringify({before,denied,detail,removed:run('axProfile().removed'),secret:run('JSON.stringify(AX)').includes('synthetic-key-2')}));
""")
        self.assertIn('Recipient',data['before'])
        self.assertIn('Credential validation rejected',data['denied'])
        self.assertIn('Team workspace',data['detail'])
        self.assertTrue(data['removed'])
        self.assertFalse(data['secret'])

class AIUsageTests(unittest.TestCase):
    def test_timeout_retains_unknown_charge_and_original_receipt_resolves_once(self):
        data=browser(EV_PRE+AXS+"""
aiGo('openai');approve();run("AIR.outcome='timeout'");aiAsk(SPEND);const id=run('AX.runs[0].id');click('ax-history');click('ax-run:'+id);const unknown=dialog();click('ax-cost-check:'+id);const still=run('AX.runs[0].charge.state');run("AX.panel.receipt='reported'");click('ax-cost-check:'+id);click('ax-cost-check:'+id);console.log(JSON.stringify({unknown,still,charge:run('AX.runs[0].charge'),count:run('AX.runs.length'),ledger:run('REC.ledger.length')}));
""")
        self.assertIn('Unknown charge',data['unknown'])
        self.assertEqual(data['still'],'unknown')
        self.assertEqual(data['charge']['state'],'reported')
        self.assertEqual((data['count'],data['ledger']),(1,0))

    def test_limits_and_identity_only_chatgpt_preserve_question(self):
        data=browser(EV_PRE+AXS+"""
aiGo('chatgpt');run("AX.panel.eligibility='identity-only';render()");aiAsk(SPEND);const denied=screenText();run("AX.panel.eligibility='eligible';AX.panel.limit='exhausted';render()");aiAsk(SPEND);const limit=screenText();console.log(JSON.stringify({denied,limit,route:run('ST.ai.route'),sends:sentCount(),question:run('UI.aiQuery')}));
""")
        self.assertIn('Inference permission required',data['denied'])
        self.assertIn('Allowance exhausted',data['limit'])
        self.assertEqual((data['route'],data['sends'],data['question']),('chatgpt',0,'What did I spend in September?'))

class AIPeriodicTests(unittest.TestCase):
    def test_periodic_review_manual_deduplicates_and_denied_notifications_keeps_history(self):
        data=browser(EV_PRE+AXS+"""
aiGo('device');axs('ax-periodic');click('ax-policy-new');type('ax-name','Monthly check');type('ax-allowance','1.00');click('ax-review');click('ax-apply');const id=run('AX.policies[0].id');run("AX.panel.notification='denied'");click('ax-policy-run:'+id);const first=run('AX.runs.length');click('ax-policy-run:'+id);const second=run('AX.runs.length');click('ax-policy-pause:'+id);click('ax-policy-run:'+id);console.log(JSON.stringify({first,second,paused:run('AX.policies[0].state'),count:run('AX.runs.length'),notice:run('AX.policies[0].notice')}));
""")
        self.assertEqual((data['first'],data['second'],data['count']),(1,1,1))
        self.assertEqual(data['paused'],'paused')
        self.assertEqual(data['notice'],'denied')

class AIRecoveryBoundaryTests(unittest.TestCase):
    def test_source_edit_during_remote_generation_discards_late_result_and_keeps_charge_unknown(self):
        data=browser(EV_PRE+AXS+"""
aiGo('openai',false);approve();run("AIR.pace='hold'");aiAsk(SPEND);run('aitStep();aitStep()');const id=run('AIR.run.id');run("editRecord('video',{amount:'-112.99'});aitStep();aitDeliver("+id+",'answered')");console.log(JSON.stringify({status:run('AX.runs[0].status'),charge:run('AX.runs[0].charge.state'),result:run('AIR.result'),ledger:run('REC.ledger.length')}));
""")
        self.assertEqual((data['status'],data['charge'],data['result']),('stopped','unknown',None))

    def test_scope_change_starts_new_thread_and_renewed_disclosure_review(self):
        data=browser(EV_PRE+AXS+"""
answer('openai');const first=run('AX.runs[0].thread');setScope('aie-period:week');aiAsk('Compare this week');const review=dialog(),before=sentCount();click('ait-send');console.log(JSON.stringify({first,after:run('AX.runs.at(-1).thread'),review,before,afterSends:sentCount()}));
""")
        self.assertNotEqual(data['first'],data['after'])
        self.assertIn('scope changed',data['review'])
        self.assertEqual(data['afterSends'],data['before']+1)

    def test_periodic_expired_revoked_and_zero_allowance_block_without_send(self):
        data=browser(EV_PRE+AXS+"""
aiGo('openai');axs('ax-periodic');click('ax-policy-new');type('ax-name','Review');type('ax-allowance','0.00');click('ax-review');const zero=dialog();type('ax-allowance','1.00');click('ax-review');click('ax-apply');const id=run('AX.policies[0].id');run("AX.now='2026-11-01T14:00'");click('ax-policy-run:'+id);const expired=run('AX.policies[0].reason');click('ax-policy-revoke:'+id);click('ax-policy-run:'+id);console.log(JSON.stringify({zero,expired,state:run('AX.policies[0].state'),sends:sentCount(),runs:run('AX.runs.length')}));
""")
        self.assertIn('Enter a valid amount.',data['zero'])
        self.assertIn('expired',data['expired'])
        self.assertEqual((data['state'],data['sends'],data['runs']),('revoked',0,0))

    def test_eligible_apple_cloud_needs_explicit_route_and_payload_confirmation(self):
        data=browser(EV_PRE+AXS+"""
aiGo('device');axs('ax-profile');click('ax-pcc');const denied=dialog();run("AX.panel.pcc='ready'");axs('ax-profile');click('ax-pcc');click('ax-pcc-review');const routeBefore=run('ST.ai.route');click('st-ai-allow:pcc');run('UI.sheet=null;render()');aiAsk(SPEND);const review=dialog(),before=sentCount();click('ait-send');console.log(JSON.stringify({denied,routeBefore,review,before,after:sentCount(),result:run('AX.runs.at(-1).status')}));
""")
        self.assertIn('unavailable',data['denied'])
        self.assertEqual(data['routeBefore'],'device')
        self.assertIn('Apple Private Cloud Compute',data['review'])
        self.assertEqual((data['before'],data['after'],data['result']),(0,1,'answered'))

class AIIncompleteResponseTests(unittest.TestCase):
    def test_partial_stream_is_not_a_completed_result_and_no_paid_fallback_occurs(self):
        data=browser(EV_PRE+AXS+"""
aiGo('openai');approve();run("AX.panel.response='partial'");aiAsk(SPEND);const text=screenText();click('ax-history');console.log(JSON.stringify({text,status:run('AX.runs[0].status'),result:run('AX.runs[0].result'),charge:run('AX.runs[0].charge.state'),route:run('ST.ai.route')}));
""")
        self.assertIn('Incomplete response',data['text'])
        self.assertEqual((data['status'],data['result'],data['charge'],data['route']),('failed',None,'unknown','openai'))

    def test_history_trash_restore_keeps_same_result_without_remote_deletion_claim(self):
        data=browser(EV_PRE+AXS+"""
answer();const id=run('AX.runs[0].id'),before=res();click('ax-history');click('ax-run:'+id);click('ax-delete:'+id);const warning=dialog();click('ax-delete-confirm:'+id);click('ax-trash');click('ax-restore:'+id);click('ax-run:'+id);console.log(JSON.stringify({warning,result:run('AX.runs[0].result'),before,trashed:run('AX.runs[0].trashed')}));
""")
        self.assertIn('Provider retention is separate',data['warning'])
        self.assertEqual(data['before'],data['result'])
        self.assertFalse(data['trashed'])

class AIFinalUsageEvidenceTests(unittest.TestCase):
    def test_unavailable_lookup_does_not_erase_an_already_reported_charge(self):
        data=browser(EV_PRE+AXS+"""
answer('openai');const id=run('AX.runs[0].id');click('ax-history');click('ax-run:'+id);run("AX.panel.receipt='reported'");click('ax-cost-check:'+id);const before=run('AX.runs[0].charge.reported');run("AX.panel.receipt='unknown'");click('ax-cost-check:'+id);console.log(JSON.stringify({before,after:run('AX.runs[0].charge.reported'),state:run('AX.runs[0].charge.state')}));
""")
        self.assertEqual(data,{'before':2,'after':2,'state':'reported'})
