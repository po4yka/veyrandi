"""Public automation mockup controls. Synthetic session evidence, not App Intents runtime proof."""
import unittest
from test_root_mockup_p1 import browser, no_english
from test_space_record_journeys import SETUP

AU_SETUP=SETUP+"""
setupSpace('fresh');
const automation=()=>{run("UI.sheet=null;UI.page='cn-hub';render()");click('au-hub');};
const install=(policy='review')=>{
 automation();click('au-install:expense');type('au-name','Pocket expense');
 click('au-pick:account');click('au-entity:'+run('recAccounts()[0].key'));
 click('au-pick:cat');click('au-entity:groceries');
 type('au-policy',policy);click('au-review');click('au-apply');
 const id=run('auStore().profiles.at(-1).id');click('au-test:'+id);click('au-activate:'+id);return id;
};
"""

class AutomationInstallationTests(unittest.TestCase):
 def test_install_select_test_and_activate_is_positive_but_creates_no_record(self):
  d=browser(AU_SETUP+"""
const id=install();console.log(JSON.stringify({balance:balance(),ledger:run('REC.ledger.length'),profile:run('auGet("'+id+'")'),text:screenText()}));
""")
  self.assertEqual((d['balance'],d['ledger']),(100000,0))
  self.assertEqual(d['profile']['state'],'active')
  self.assertTrue(d['profile']['tested'])
  self.assertIn('System setup is user-reported',d['text'])
  self.assertIn('No observed invocation',d['text'])

RUN_SETUP=AU_SETUP+"""
const expense=(id,amount='8.00')=>{click('au-start:'+id);type('au-payee','Corner');type('au-amount',amount);type('au-cur','EUR');type('au-date','2026-09-24');click('au-review');};
"""

class AutomationExecutionTests(unittest.TestCase):
 def test_review_refresh_save_and_replay_keep_one_effect(self):
  d=browser(RUN_SETUP+"""
const id=install();expense(id);const preview=dialog(),before=balance();run('render();render()');click('au-apply');const runid=run('auStore().runs.at(-1).id');click('au-replay:'+runid);console.log(JSON.stringify({preview,before,after:balance(),count:run('REC.ledger.length'),status:run('auRun("'+runid+'").state'),text:screenText()}));
""")
  self.assertEqual((d['before'],d['after'],d['count']),(100000,99200,1))
  self.assertIn('€8.00',d['preview'])
  self.assertIn('Pocket',d['preview'])
  self.assertEqual(d['status'],'saved')
 def test_invalid_amount_currency_and_cancel_do_not_post(self):
  d=browser(RUN_SETUP+"""
const id=install();expense(id,'8.001');const bad=dialog();type('au-amount','8.00');type('au-cur','KWD');click('au-review');const currency=dialog();type('au-cur','EUR');click('au-review');click('au-cancel');console.log(JSON.stringify({bad,currency,balance:balance(),count:run('REC.ledger.length'),state:run('auStore().runs.at(-1).state')}));
""")
  self.assertIn('decimal',d['bad'])
  self.assertIn('Currency',d['currency'])
  self.assertEqual((d['balance'],d['count'],d['state']),(100000,0,'cancelled'))
 def test_lost_response_resolves_before_retry_and_checkpoint_reset_is_not_replay_authority(self):
  d=browser(RUN_SETUP+"""
const id=install();expense(id);run("AU.panel.outcome='unknown'");click('au-apply');const rid=run('auStore().runs.at(-1).id');const unknown=screenText();click('au-replay:'+rid);const noRetry=balance();click('au-resolve:'+rid);click('au-replay:'+rid);click('au-profile:'+id);click('au-checkpoint-reset:'+id);click('au-history');click('au-run:'+rid);click('au-replay:'+rid);console.log(JSON.stringify({unknown,noRetry,after:balance(),count:run('REC.ledger.length'),state:run('auRun("'+rid+'").state')}));
""")
  self.assertIn('Outcome unknown',d['unknown'])
  self.assertEqual((d['noRetry'],d['after'],d['count'],d['state']),(99200,99200,1,'saved'))
 def test_background_review_defers_and_protected_data_blocks_without_private_output(self):
  d=browser(RUN_SETUP+"""
const id=install();expense(id);run("AU.panel.mode='background'");click('au-apply');const rid=run('auStore().runs.at(-1).id');const deferred=screenText();run("AU.panel.mode='foreground';AU.panel.data='locked'");click('au-resume:'+rid);const locked=screenText();run("AU.panel.data='available'");click('au-resume:'+rid);click('au-apply');console.log(JSON.stringify({deferred,locked,after:balance(),count:run('REC.ledger.length')}));
""")
  self.assertIn('Open in foreground',d['deferred'])
  self.assertNotIn('€8.00',d['locked'])
  self.assertEqual((d['after'],d['count']),(99200,1))
 def test_conflict_reapproval_and_real_local_undo(self):
  d=browser(RUN_SETUP+"""
const id=install();expense(id);run('auGet("'+id+'").rev++');click('au-apply');const conflict=dialog();click('au-review');click('au-apply');const rid=run('auStore().runs.at(-1).id');click('au-undo:'+rid);const undo=dialog();click('au-apply');console.log(JSON.stringify({conflict,undo,balance:balance(),state:run('auRun("'+rid+'").state'),trash:run('TRASHED.size')}));
""")
  self.assertIn('changed',d['conflict'])
  self.assertIn('Move to Trash',d['undo'])
  self.assertEqual((d['balance'],d['state'],d['trash']),(100000,'undone',1))

class AutomationCompositionTests(unittest.TestCase):
 def test_import_template_strips_private_bindings_and_requires_rebinding(self):
  d=browser(AU_SETUP+"""
const id=install();click('au-share:'+id);const template=run('AU.shared');click('au-hub');click('au-import');type('au-template',JSON.stringify(template));click('au-review');click('au-apply');const p=run('auStore().profiles.at(-1)');const activation=!!q('[data-action="au-activate:'+p.id+'"]');console.log(JSON.stringify({template,p:run('auGet("'+p.id+'")'),count:run('REC.ledger.length'),text:screenText()}));
""")
  self.assertNotIn('account',d['template'])
  self.assertNotIn('book',d['template'])
  self.assertEqual((d['p']['state'],d['p']['account'],d['p']['tested'],d['count']),('setup','',False,0))
 def test_atomic_manual_batch_rejects_invalid_row_and_selected_import_preserves_unresolved(self):
  d=browser(AU_SETUP+"""
automation();click('au-install:capture');type('au-name','Selected capture');click('au-pick:account');click('au-entity:'+run('recAccounts()[0].key'));click('au-review');click('au-apply');const id=run('auStore().profiles.at(-1).id');click('au-test:'+id);click('au-activate:'+id);click('au-start:'+id);type('au-rows',JSON.stringify([{id:'a',payee:'Corner',amount:'8.00',cur:'EUR',date:'2026-09-24'},{id:'b',payee:'Other',amount:'9.00',cur:'',date:'2026-09-24'}]));click('au-review');const manual=dialog(),before=balance();type('au-batch','selected-import');type('au-selected','a');click('au-review');click('au-apply');const rid=run('auStore().runs.at(-1).id');click('au-replay:'+rid);console.log(JSON.stringify({manual,before,after:balance(),count:run('REC.ledger.length'),result:run('auRun("'+rid+'")')}));
""")
  self.assertIn('No row will be saved',d['manual'])
  self.assertEqual((d['before'],d['after'],d['count']),(100000,99200,1))
  self.assertEqual(d['result']['state'],'partial')
  self.assertEqual(d['result']['unresolved'][0]['id'],'b')
 def test_same_amount_with_distinct_operations_remains_two_purchases(self):
  d=browser(RUN_SETUP+"""
const id=install();expense(id);click('au-apply');click('au-profile:'+id);expense(id);click('au-apply');console.log(JSON.stringify({balance:balance(),count:run('REC.ledger.length')}));
""")
  self.assertEqual(d,{'balance':98400,'count':2})
 def test_query_is_bounded_read_only_and_empty_is_explicit(self):
  d=browser(AU_SETUP+"""
addExpense('Corner','8.00');automation();click('au-install:query');type('au-name','Query');click('au-review');click('au-apply');const id=run('auStore().profiles.at(-1).id');click('au-test:'+id);click('au-activate:'+id);click('au-start:'+id);type('au-limit','1');type('au-search','No such payee');click('au-review');click('au-apply');console.log(JSON.stringify({balance:balance(),count:run('REC.ledger.length'),result:run('auStore().runs.at(-1)')}));
""")
  self.assertEqual((d['balance'],d['count'],d['result']['state']),(99200,1,'empty'))
 def test_planning_owner_handoff_has_real_review_and_no_payment(self):
  d=browser(AU_SETUP+"""
automation();click('au-install:plan');type('au-name','Ticket intention');click('au-review');click('au-apply');const id=run('auStore().profiles.at(-1).id');click('au-test:'+id);click('au-activate:'+id);click('au-start:'+id);const actions=screenText();click('au-owner:new-plan');console.log(JSON.stringify({actions,review:dialog(),balance:balance(),count:run('REC.ledger.length')}));
""")
  self.assertIn('Funding',d['actions'])
  self.assertIn('New purchase',d['review'])
  self.assertEqual((d['balance'],d['count']),(100000,0))
 def test_context_schedule_and_widget_are_configuration_without_financial_authority(self):
  d=browser(AU_SETUP+"""
automation();click('au-install:context');type('au-name','Weekly review');type('au-trigger','time');click('au-review');click('au-apply');const id=run('auStore().profiles.at(-1).id');click('au-test:'+id);click('au-activate:'+id);click('au-start:'+id);const context=screenText();click('au-hub');click('au-widget');type('au-shortcut','Weekly review');click('au-review');click('au-apply');click('au-widget-launch');const launch=screenText();console.log(JSON.stringify({context,launch,balance:balance(),count:run('REC.ledger.length')}));
""")
  self.assertIn('Unobserved schedule',d['context'])
  self.assertIn('Launcher only',d['launch'])
  self.assertEqual((d['balance'],d['count']),(100000,0))

class AutomationHandoffTests(unittest.TestCase):
 def test_url_encodes_selected_name_and_callback_cannot_assert_financial_success(self):
  d=browser(AU_SETUP+"""
automation();click('au-url');type('au-shortcut','Weekly / review & tea');click('au-review');const review=dialog();click('au-apply');const request=run('auStore().handoffs.at(-1)');click('au-url-return:'+request.id);console.log(JSON.stringify({review,request,result:run('auStore().handoffs.at(-1)'),text:screenText(),balance:balance(),count:run('REC.ledger.length')}));
""")
  self.assertIn('No finance input',d['review'])
  self.assertIn('Weekly%20%2F%20review%20%26%20tea',d['request']['url'])
  self.assertEqual((d['result']['state'],d['balance'],d['count']),('unverified-success',100000,0))
  self.assertIn('Callback is unverified workflow output',d['text'])
 def test_unknown_and_invalid_returns_require_original_request_resolution(self):
  d=browser(AU_SETUP+"""
automation();click('au-url');type('au-shortcut','Weekly review');click('au-review');run("AU.panel.callback='no-return'");click('au-apply');const id=run('auStore().handoffs.at(-1).id');click('au-url-return:'+id);const unknown=screenText();run("AU.panel.callback='wrong-request'");click('au-url-return:'+id);const wrong=screenText();click('au-url-check:'+id);console.log(JSON.stringify({unknown,wrong,state:run('auStore().handoffs.at(-1).state'),count:run('REC.ledger.length')}));
""")
  self.assertIn('Return unknown',d['unknown'])
  self.assertIn('does not match',d['wrong'])
  self.assertEqual(d['count'],0)
 def test_selected_text_needs_disclosure_and_hidden_mode_emits_no_finance_text(self):
  d=browser(AU_SETUP+"""
automation();click('au-url');type('au-shortcut','Receipt review');type('au-content','selected');type('au-text','secret amount 8.00');click('au-review');const blocked=dialog();type('au-disclosure','yes');click('au-review');run('hiddenAmounts=true;render()');click('au-apply');console.log(JSON.stringify({blocked,requests:run('auStore().handoffs.length'),text:dialog()}));
""")
  self.assertIn('Approve selected text disclosure',d['blocked'])
  self.assertEqual(d['requests'],0)

class AutomationOutputTests(unittest.TestCase):
 def test_export_creation_and_unknown_delivery_are_separate_and_cleanup_retains_copy(self):
  d=browser(AU_SETUP+"""
addExpense('Corner','8.00');automation();click('au-install:report');type('au-name','Report');click('au-review');click('au-apply');const id=run('auStore().profiles.at(-1).id');click('au-test:'+id);click('au-activate:'+id);click('au-start:'+id);type('au-fields','date,payee,amount,currency');type('au-format','csv');click('au-review');const preview=dialog();click('au-apply');const output=run('auStore().outputs.at(-1)'),before=run('AU.copies.length');click('au-output:'+output.id);click('au-deliver:'+output.id);type('au-recipient','Files / Reviewed');click('au-review');run("AU.panel.delivery='unknown'");click('au-apply');const after=run('JSON.parse(JSON.stringify(auStore().outputs.at(-1)))');click('au-delivery-check:'+output.id);console.log(JSON.stringify({preview,output,before,after,final:run('auStore().outputs.at(-1)'),copies:run('AU.copies.length'),balance:balance()}));
""")
  self.assertIn('€8.00',d['preview'])
  self.assertIn('date,payee,amount,currency',d['preview'])
  self.assertEqual((d['before'],d['after']['delivery'],d['final']['delivery'],d['copies'],d['balance']),(0,'unknown','delivered',1,99200))
  self.assertIsNone(d['final']['temporary'])
 def test_unsupported_fields_and_hidden_export_do_not_disclose_values(self):
  d=browser(AU_SETUP+"""
addExpense('Corner','8.00');automation();click('au-install:report');type('au-name','Report');click('au-review');click('au-apply');const id=run('auStore().profiles.at(-1).id');click('au-test:'+id);click('au-activate:'+id);click('au-start:'+id);type('au-fields','credentials,attachments');click('au-review');const bad=dialog();type('au-fields','date,payee,amount,currency');run('hiddenAmounts=true;render()');click('au-review');click('au-apply');console.log(JSON.stringify({bad,output:run('auStore().outputs.at(-1)'),text:screenText()}));
""")
  self.assertIn('supported',d['bad'])
  self.assertNotIn('-8.00',d['output']['temporary'])
  self.assertNotIn('amount',d['output']['fields'])
  self.assertIn('Amounts are hidden',d['text'])

class AutomationAuthorityTests(unittest.TestCase):
 def test_unattended_requires_active_deterministic_policy_and_denied_unlock_blocks(self):
  d=browser(RUN_SETUP+"""
const id=install('unattended');expense(id);run("AU.panel.mode='background';AU.panel.auth='denied'");click('au-apply');const rid=run('auStore().runs.at(-1).id'),before=balance();run("AU.panel.auth='allowed'");click('au-resume:'+rid);click('au-apply');const saved=balance();click('au-profile:'+id);click('au-state:'+id+'|paused');click('au-start:'+id);type('au-payee','Corner');type('au-amount','8.00');type('au-cur','EUR');type('au-date','2026-09-24');click('au-review');console.log(JSON.stringify({before,saved,after:balance(),text:dialog()}));
""")
  self.assertEqual((d['before'],d['saved'],d['after']),(100000,99200,99200))
  self.assertIn('Activate',d['text'])
 def test_stale_undo_preserves_later_edit_and_replay_after_undo_does_not_revive(self):
  d=browser(RUN_SETUP+"""
const id=install();expense(id);click('au-apply');const rid=run('auStore().runs.at(-1).id'),record=run('REC.ledger.at(-1).id');run('REC.ledger.at(-1).note="Later correction"');click('au-undo:'+rid);const conflict=dialog();click('au-apply');const later=balance();click('au-cancel');run('delete REC.ledger.at(-1).note');click('au-undo:'+rid);click('au-apply');click('au-replay:'+rid);console.log(JSON.stringify({conflict,later,after:balance(),state:run('auRun("'+rid+'").state')}));
""")
  self.assertIn('unavailable after another edit',d['conflict'])
  self.assertEqual((d['later'],d['after'],d['state']),(99200,100000,'undone'))
 def test_hidden_after_delivery_review_and_protected_export_confirmation_emit_nothing(self):
  d=browser(AU_SETUP+"""
addExpense('Corner','8.00');automation();click('au-install:report');type('au-name','Report');click('au-review');click('au-apply');const id=run('auStore().profiles.at(-1).id');click('au-test:'+id);click('au-activate:'+id);click('au-start:'+id);click('au-review');click('au-apply');const oid=run('auStore().outputs.at(-1).id');click('au-deliver:'+oid);type('au-recipient','Files');click('au-review');run('hiddenAmounts=true;render()');click('au-apply');console.log(JSON.stringify({copies:run('AU.copies.length'),text:dialog()}));
""")
  self.assertEqual(d['copies'],0)
  self.assertIn('hidden',d['text'].lower())
 def test_income_and_transfer_use_existing_typed_commands_with_exact_cash_effect(self):
  d=browser(AU_SETUP+"""
run("S.screen='capital';UI.page=null;render()");click('add-account');type('rec-acct-name','Reserve');type('rec-acct-balance','0.00');click('rec-acct-save');
automation();click('au-install:income');type('au-name','Income');click('au-pick:account');click('au-entity:'+run('recAccounts()[0].key'));click('au-review');click('au-apply');let id=run('auStore().profiles.at(-1).id');click('au-test:'+id);click('au-activate:'+id);click('au-start:'+id);type('au-payee','Pay');type('au-amount','10.00');type('au-cur','EUR');type('au-date','2026-09-24');click('au-review');click('au-apply');
automation();click('au-install:transfer');type('au-name','Transfer');click('au-pick:account');click('au-entity:'+run('recAccounts()[0].key'));click('au-pick:toAccount');click('au-entity:'+run('recAccounts()[1].key'));click('au-review');click('au-apply');id=run('auStore().profiles.at(-1).id');click('au-test:'+id);click('au-activate:'+id);click('au-start:'+id);type('au-amount','100.00');type('au-cur','EUR');type('au-date','2026-09-24');type('au-amountTo','100.00');type('au-toCur','EUR');type('au-fee','2.00');click('au-review');click('au-apply');console.log(JSON.stringify({balance:balance(),reserve:run('recAcctBals(stSpace(),recAccounts()[1])[0].minor'),groups:run('Object.keys(REC.groups).length'),count:run('REC.ledger.length')}));
""")
  self.assertEqual((d['balance'],d['reserve'],d['groups']),(90800,10000,1))

class AutomationRecoveryAndCopyTests(unittest.TestCase):
 def test_untrusted_callback_payload_cannot_choose_account_and_duplicate_return_is_rejected(self):
  d=browser(AU_SETUP+"""
automation();click('au-url');type('au-shortcut','Weekly review');click('au-review');click('au-apply');const id=run('auStore().handoffs.at(-1).id');type('au-callback-url','veyrandi://automation/return?request='+id+'&state=success&account=another&amount=9999&result=saved');click('au-url-verify:'+id);const accepted=screenText();type('au-callback-url','veyrandi://automation/return?request='+id+'&state=success');click('au-url-verify:'+id);console.log(JSON.stringify({accepted,again:screenText(),state:run('auStore().handoffs.at(-1).state'),balance:balance(),count:run('REC.ledger.length')}));
""")
  self.assertIn('Unverified workflow success',d['accepted'])
  self.assertIn('does not match',d['again'])
  self.assertEqual((d['state'],d['balance'],d['count']),('unverified-success',100000,0))
 def test_selected_url_input_rejects_credentials_and_editor_route_is_distinct(self):
  d=browser(AU_SETUP+"""
automation();click('au-url');type('au-shortcut','Weekly review');type('au-content','selected');type('au-disclosure','yes');type('au-text','api_key=private');click('au-review');const denied=dialog();type('au-content','none');type('au-text','');type('au-operation','edit');click('au-review');click('au-apply');console.log(JSON.stringify({denied,url:run('auStore().handoffs.at(-1).url'),count:run('REC.ledger.length')}));
""")
  self.assertIn('Credentials cannot',d['denied'])
  self.assertTrue(d['url'].startswith('shortcuts://open-shortcut?name='))
  self.assertEqual(d['count'],0)
 def test_deleted_binding_is_not_replaced_by_another_account(self):
  d=browser(RUN_SETUP+"""
const id=install();expense(id);run("ST.personalSetup.id='replacement-account'");click('au-apply');console.log(JSON.stringify({text:dialog()||screenText(),count:run('REC.ledger.length'),account:run('auGet("'+id+'").account')}));
""")
  self.assertEqual(d['count'],0)
  self.assertTrue(d['account'])
  self.assertIn('account',d['text'].lower())
 def test_balance_capture_is_not_spending_and_invoice_is_an_unpaid_draft(self):
  d=browser(AU_SETUP+"""
automation();click('au-install:capture');type('au-name','Messages');click('au-pick:account');click('au-entity:'+run('recAccounts()[0].key'));click('au-review');click('au-apply');const id=run('auStore().profiles.at(-1).id');click('au-test:'+id);click('au-activate:'+id);click('au-start:'+id);type('au-classification','balance');click('au-review');click('au-apply');const balanceState=run('auStore().runs.at(-1).state');click('au-profile:'+id);click('au-start:'+id);type('au-classification','invoice');type('au-payee','Supplier');click('au-review');click('au-apply');click('au-draft-open:'+run('auStore().runs.at(-1).id'));console.log(JSON.stringify({balanceState,invoice:dialog(),count:run('REC.ledger.length'),balance:balance()}));
""")
  self.assertEqual((d['balanceState'],d['count'],d['balance']),('empty',0,100000))
  self.assertIn('Supplier',d['invoice'])
 def test_query_totals_keep_exact_original_basis(self):
  d=browser(AU_SETUP+"""
addExpense('Corner','8.00');automation();click('au-install:query');type('au-name','Totals');click('au-review');click('au-apply');const id=run('auStore().profiles.at(-1).id');click('au-test:'+id);click('au-activate:'+id);click('au-start:'+id);type('au-query','totals');click('au-review');click('au-apply');console.log(JSON.stringify({result:run('auStore().runs.at(-1).result'),balance:balance()}));
""")
  self.assertEqual(d['result']['rows'][0]['amount'],'-8.00')
  self.assertEqual(d['balance'],99200)
 def test_russian_setup_and_review_copy_is_complete_and_hidden_review_masks_amount(self):
  d=browser(RUN_SETUP+"""
const id=install();expense(id);const review=dialog();run('hiddenAmounts=true;render()');const hidden=dialog();console.log(JSON.stringify({review,hidden}));
""",lang='ru')
  self.assertEqual(no_english(d['review'],allow_extra={'Pocket','Personal'}),[])
  self.assertNotIn('8,00',d['hidden'])
  self.assertIn('Суммы скрыты',d['hidden'])

class AutomationOutputLifecycleTests(unittest.TestCase):
 def test_retained_fact_export_keeps_attribution_without_private_profile_and_rechecks_rights(self):
  from test_statistical_fact_workflows import RANK_SETUP
  d=browser(RANK_SETUP+"""
stats();fetchSeries('income-ge');profileIncome();click('sa-rank:income');click('sa-save-fact:income:income');const fact=run('saStore().facts.at(-1).id');run("UI.page='cn-hub';render()");click('au-hub');click('au-install:fact');type('au-name','Income fact');click('au-review');click('au-apply');const id=run('auStore().profiles.at(-1).id');click('au-test:'+id);click('au-activate:'+id);click('au-start:'+id);type('au-fact',fact);click('au-review');click('au-apply');const exported=run('JSON.parse(auStore().outputs.at(-1).temporary)');click('au-hub');click('au-profile:'+id);click('au-start:'+id);type('au-fact',fact);click('au-review');run("saData('income-ge').rights='revoked'");click('au-apply');console.log(JSON.stringify({exported,count:run('auStore().outputs.length'),balance:balance(),error:dialog()}));
""")
  self.assertTrue(d['exported']['sources'])
  self.assertTrue(d['exported']['created'])
  self.assertNotIn('profile',d['exported']['result'])
  self.assertEqual((d['count'],d['balance']),(1,100000))
  self.assertIn('changed',d['error'])
 def test_expiry_clears_temporary_content_without_recipient_copy(self):
  d=browser(AU_SETUP+"""
automation();click('au-install:report');type('au-name','Report');click('au-review');click('au-apply');const id=run('auStore().profiles.at(-1).id');click('au-test:'+id);click('au-activate:'+id);click('au-start:'+id);click('au-review');click('au-apply');run("AU.now='2026-09-26T14:00'");click('au-hub');click('au-outputs');click('au-output:'+run('auStore().outputs.at(-1).id'));console.log(JSON.stringify({temporary:run('auStore().outputs.at(-1).temporary'),copies:run('AU.copies.length'),text:screenText(),deliver:!!q('[data-action^="au-deliver:"]')}));
""")
  self.assertIsNone(d['temporary'])
  self.assertEqual(d['copies'],0)
  self.assertFalse(d['deliver'])
  self.assertIn('Cleared or expired',d['text'])
 def test_shared_book_binding_confirmation_rechecks_current_role(self):
  d=browser(SETUP+"""
setupSpace('shared');run("UI.page='cn-hub';render()");click('au-hub');click('au-install:expense');type('au-name','Household expense');click('au-pick:account');click('au-entity:'+run('recAccounts()[0].key'));click('au-review');click('au-apply');const id=run('auStore().profiles.at(-1).id');click('au-test:'+id);click('au-activate:'+id);click('au-start:'+id);type('au-payee','Corner');type('au-amount','8.00');type('au-cur','EUR');type('au-date','2026-09-24');click('au-review');run("stSpace().members.find(x=>x.id==='you').role='Reader'");click('au-apply');console.log(JSON.stringify({balance:balance(),count:run('REC.ledger.length'),text:dialog()||screenText()}));
""")
  self.assertEqual((d['balance'],d['count']),(100000,0))
  self.assertIn('changed',d['text'])

class AutomationBindingBoundaryTests(unittest.TestCase):
 def test_archived_transfer_destination_blocks_synthetic_test_and_confirmation(self):
  d=browser(AU_SETUP+"""
run("S.screen='capital';UI.page=null;render()");click('add-account');type('rec-acct-name','Reserve');type('rec-acct-balance','0.00');click('rec-acct-save');automation();click('au-install:transfer');type('au-name','Transfer');click('au-pick:account');click('au-entity:'+run('recAccounts()[0].key'));click('au-pick:toAccount');click('au-entity:'+run('recAccounts()[1].key'));click('au-review');click('au-apply');const id=run('auStore().profiles.at(-1).id');click('au-test:'+id);click('au-activate:'+id);click('au-start:'+id);type('au-amount','100.00');type('au-cur','EUR');type('au-date','2026-09-24');type('au-amountTo','100.00');type('au-toCur','EUR');click('au-review');run('recAcctMod(recAccounts()[1].key).archived=true');click('au-apply');if(!q('[data-action="au-review"]'))click('au-resume:'+run('auStore().runs.at(-1).id'));click('au-review');const canConfirm=!!q('[data-action="au-apply"]');if(canConfirm)click('au-apply');console.log(JSON.stringify({canConfirm,balance:balance(),count:run('REC.ledger.length'),text:dialog()||screenText()}));
""")
  self.assertEqual((d['balance'],d['count']),(100000,0))
  self.assertFalse(d['canConfirm'])
  self.assertIn('account',d['text'].lower())
 def test_partial_selected_import_has_genuine_local_undo(self):
  d=browser(AU_SETUP+"""
automation();click('au-install:capture');type('au-name','Capture');click('au-pick:account');click('au-entity:'+run('recAccounts()[0].key'));click('au-review');click('au-apply');const id=run('auStore().profiles.at(-1).id');click('au-test:'+id);click('au-activate:'+id);click('au-start:'+id);type('au-rows',JSON.stringify([{id:'a',amount:'8.00',cur:'EUR',date:'2026-09-24'},{id:'b',amount:'9.00',cur:'',date:'2026-09-24'}]));type('au-batch','selected-import');type('au-selected','a');click('au-review');click('au-apply');const rid=run('auStore().runs.at(-1).id');click('au-undo:'+rid);click('au-apply');console.log(JSON.stringify({balance:balance(),state:run('auRun("'+rid+'").state'),unresolved:run('auRun("'+rid+'").unresolved.length')}));
""")
  self.assertEqual(d,{'balance':100000,'state':'undone','unresolved':1})

class AutomationOwnedHandoffTests(unittest.TestCase):
 def test_url_resolution_uses_selected_app_operation_without_trusting_returned_identity(self):
  d=browser(RUN_SETUP+"""
const profile=install();expense(profile);run("AU.panel.outcome='unknown'");click('au-apply');const rid=run('auStore().runs.at(-1).id');automation();click('au-url');type('au-shortcut','Review original operation');type('au-appOperation',rid);click('au-review');click('au-apply');const hid=run('auStore().handoffs.at(-1).id');type('au-callback-url','veyrandi://automation/return?request='+hid+'&state=success&operation=untrusted');click('au-url-verify:'+hid);click('au-url-check:'+hid);console.log(JSON.stringify({operation:run('auStore().handoffs.at(-1).operation'),text:screenText(),balance:balance(),count:run('REC.ledger.length')}));
""")
  self.assertTrue(d['operation'].startswith('au-op-'))
  self.assertIn('App-owned operation resolved',d['text'])
  self.assertEqual((d['balance'],d['count']),(99200,1))
