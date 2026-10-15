"""Current-book connector/local API/delivery mockup journeys, not live provider proof."""
import unittest
from test_root_mockup_p1 import browser
from test_space_record_journeys import SETUP

CN_SETUP=SETUP+"""
setupSpace('fresh');
const connections=()=>{home();click('st-open');click('st-page:connections');};
const cnSave=()=>{click('cn-review');click('cn-apply');};
const connect=()=>{connections();click('cn-discover');click('cn-source:north');click('cn-authorize:north');click('cn-auth-continue');click('cn-auth-return');};
"""

class ConnectionAuthorizationTests(unittest.TestCase):
    def test_positive_discovery_auth_and_binding_do_not_import_before_review(self):
        data=browser(CN_SETUP+"""
connections();const route=!!q('[data-action="cn-discover"]');if(!route)console.log(JSON.stringify({route}));else{
click('cn-discover');click('cn-filters');type('cn-region','GE');type('cn-dataset','transactions');click('close');click('cn-source:north');const capabilities=screenText();click('cn-authorize:north');click('cn-auth-continue');click('cn-auth-return');const form=dialog();type('cn-external','spending');type('cn-account',run('recAccounts()[0].key'));type('cn-start','2026-09-24');cnSave();
console.log(JSON.stringify({route,capabilities,form,text:screenText(),balance:balance(),actuals:run('REC.ledger.length'),connections:run('cnStore().connections.length')}));}
""")
        self.assertTrue(data['route'])
        self.assertIn('Read-only',data['capabilities'])
        self.assertIn('Available history',data['capabilities'])
        self.assertIn('Bind source account',data['form'])
        self.assertEqual((data['balance'],data['actuals'],data['connections']),(100000,0,1))

    def test_cancel_wrong_callback_and_backend_bound_source_create_no_access(self):
        data=browser(CN_SETUP+"""
connections();const route=!!q('[data-action="cn-discover"]');if(!route)console.log(JSON.stringify({route}));else{
click('cn-discover');click('cn-source:legacy');const unsupported=screenText(),connect=!!q('[data-action="cn-authorize:legacy"]');click('cn-catalog');click('cn-source:north');click('cn-authorize:north');click('cn-auth-cancel');
run("CN.panel.auth='wrong-callback'");click('cn-authorize:north');click('cn-auth-continue');click('cn-auth-return');console.log(JSON.stringify({route,unsupported,connect,text:dialog(),actuals:run('REC.ledger.length'),connections:run('cnStore().connections.length')}));}
""")
        self.assertTrue(data['route'])
        self.assertIn('Requires an operator backend',data['unsupported'])
        self.assertFalse(data['connect'])
        self.assertIn('Authorization could not be accepted',data['text'])
        self.assertEqual((data['actuals'],data['connections']),(0,0))

class ConnectionIngestionTests(unittest.TestCase):
    def test_backfill_review_replay_and_correction_preserve_one_actual_and_user_label(self):
        data=browser(CN_SETUP+"""
connect();type('cn-account',run('recAccounts()[0].key'));type('cn-start','2026-09-24');cnSave();const id=run('cnStore().connections[0].id');const route=!!q('[data-action="cn-sync:'+id+'"]');if(!route)console.log(JSON.stringify({route}));else{
click('cn-sync:'+id);const staged=balance(),text=dialog();cnSave();const first=balance(),count=run('REC.ledger.length');click('cn-sync:'+id);cnSave();const repeated=balance();
const actual=run('REC.ledger[0].id');home();click('record:'+actual);click('record-edit');type('entry-payee','Chosen label');click('entry-save');click('rec-edit-save');run("CN.panel.feed='correction';UI.page='cn-detail:"+id+"';UI.sheet=null;render()");click('cn-sync:'+id);const proposed=dialog();cnSave();
console.log(JSON.stringify({route,staged,text,first,count,repeated,proposed,balance:balance(),records:run('REC.ledger.length'),name:run('payeeOf(lfRecords()[0])'),cursor:run('cnStore().connections[0].cursor')}));}
""")
        self.assertTrue(data['route'])
        self.assertEqual(data['staged'],100000)
        self.assertIn('Not confirmed',data['text'])
        self.assertEqual((data['first'],data['count'],data['repeated']),(95720,1,95720))
        self.assertIn('Review correction',data['proposed'])
        self.assertEqual((data['balance'],data['records'],data['name']),(95500,1,'Chosen label'))
        self.assertTrue(data['cursor'])

    def test_staging_failure_and_late_revocation_cannot_advance_checkpoint(self):
        data=browser(CN_SETUP+"""
connect();type('cn-account',run('recAccounts()[0].key'));cnSave();const id=run('cnStore().connections[0].id');click('cn-sync:'+id);const route=!!q('[data-action="cn-review"]');if(!route)console.log(JSON.stringify({route}));else{
click('cn-review');run('REC.panel.fail=true');click('cn-apply');const failed=dialog(),cursor=run('cnGet('+JSON.stringify(id)+').cursor');run('REC.panel.fail=false');run('cnGet('+JSON.stringify(id)+').generation++;cnGet('+JSON.stringify(id)+').state="disconnected"');click('cn-apply');
console.log(JSON.stringify({route,failed,cursor,balance:balance(),records:run('REC.ledger.length'),text:dialog()}));}
""")
        self.assertTrue(data['route'])
        self.assertIn('Could not save',data['failed'])
        self.assertEqual((data['cursor'],data['balance'],data['records']),('',100000,0))
        self.assertIn('Review changed',data['text'])

class ConnectionLifecycleTests(unittest.TestCase):
    def test_failed_refresh_disconnect_retirement_keep_accepted_history_and_last_success(self):
        data=browser(CN_SETUP+"""
connect();type('cn-account',run('recAccounts()[0].key'));cnSave();const id=run('cnStore().connections[0].id');click('cn-sync:'+id);cnSave();const last=run('cnGet('+JSON.stringify(id)+').last');
run("CN.panel.refresh='offline'");click('cn-sync:'+id);const health=dialog();click('cn-health-close');click('cn-access:'+id);const route=!!q('#cn-operation');if(!route)console.log(JSON.stringify({route}));else{
type('cn-operation','disconnect');cnSave();const disconnected=screenText();click('cn-history:'+id);const history=screenText();run("CN.retired.add('north');UI.page='cn-detail:"+id+"';render()");const retired=screenText();
console.log(JSON.stringify({route,last,health,disconnected,history,retired,after:run('cnGet('+JSON.stringify(id)+').last'),balance:balance(),count:run('REC.ledger.length'),credential:run('cnGet('+JSON.stringify(id)+').credential')}));}
""")
        self.assertTrue(data['route'])
        self.assertIn('Offline',data['health'])
        self.assertIn('Remote revocation unknown',data['disconnected'])
        self.assertIn('Source market label',data['history'])
        self.assertIn('Retired',data['retired'])
        self.assertEqual(data['last'],data['after'])
        self.assertEqual((data['balance'],data['count'],data['credential']),(95720,1,False))

    def test_pause_generation_and_resume_do_not_duplicate_accepted_source(self):
        data=browser(CN_SETUP+"""
connect();type('cn-account',run('recAccounts()[0].key'));cnSave();const id=run('cnStore().connections[0].id');click('cn-sync:'+id);cnSave();click('cn-access:'+id);const route=!!q('#cn-operation');if(!route)console.log(JSON.stringify({route}));else{
type('cn-operation','pause');cnSave();const paused=screenText(),generation=run('cnGet('+JSON.stringify(id)+').generation');click('cn-access:'+id);type('cn-operation','resume');cnSave();click('cn-sync:'+id);cnSave();console.log(JSON.stringify({route,paused,generation,balance:balance(),count:run('REC.ledger.length')}));}
""")
        self.assertTrue(data['route'])
        self.assertIn('paused',data['paused'])
        self.assertGreater(data['generation'],1)
        self.assertEqual((data['balance'],data['count']),(95720,1))

class PersonalInterfaceTests(unittest.TestCase):
    def test_read_only_grant_positive_read_denies_write_and_revoke_denies_next_request(self):
        data=browser(CN_SETUP+"""
home();addExpense('Market','60.00');connections();click('cn-api');const route=!!q('[data-action="cn-new-grant"]');if(!route)console.log(JSON.stringify({route}));else{
click('cn-new-grant');type('cn-name','Home tool');type('cn-rights','read');cnSave();const grant=run('cnStore().grants[0].id');click('cn-request');type('cn-grant',grant);type('cn-requestId','read-1');cnSave();const read=screenText();
click('cn-request');type('cn-grant',grant);type('cn-operation','create');type('cn-name','Tool expense');type('cn-amount','10.00');type('cn-cat','groceries');const denied=q('#rec-why').textContent;click('cn-cancel');click('cn-cancel-discard');click('cn-revoke:'+grant);cnSave();click('cn-request');type('cn-grant',grant);const revoked=q('#rec-why').textContent;console.log(JSON.stringify({route,read,denied,revoked,balance:balance(),count:run('REC.ledger.length')}));}
""")
        self.assertTrue(data['route'])
        self.assertIn('Market',data['read'])
        self.assertIn('read-only',data['denied'])
        self.assertIn('revoked',data['revoked'])
        self.assertEqual((data['balance'],data['count']),(94000,1))

    def test_write_replay_and_stale_update_keep_one_actual_and_user_correction(self):
        data=browser(CN_SETUP+"""
connections();click('cn-api');const route=!!q('[data-action="cn-new-grant"]');if(!route)console.log(JSON.stringify({route}));else{
click('cn-new-grant');type('cn-name','Entry tool');type('cn-rights','write');cnSave();const grant=run('cnStore().grants[0].id');
const submit=()=>{click('cn-request');type('cn-grant',grant);type('cn-operation','create');type('cn-requestId','create-1');type('cn-name','Tool expense');type('cn-amount','10.00');type('cn-cat','groceries');cnSave();};submit();submit();const count=run('REC.ledger.length'),id=run('REC.ledger[0].id');
click('cn-request');type('cn-grant',grant);type('cn-operation','update');type('cn-record',id);type('cn-requestId','update-1');type('cn-amount','12.00');type('cn-cat','groceries');click('cn-review');run('REC.ledger[0].payee="Corrected label"');click('cn-apply');const stale=dialog();
console.log(JSON.stringify({route,count,stale,balance:balance(),name:run('payeeOf(lfRecords()[0])'),actuals:run('REC.ledger.length')}));}
""")
        self.assertTrue(data['route'])
        self.assertEqual(data['count'],1)
        self.assertIn('Review changed',data['stale'])
        self.assertEqual((data['balance'],data['name'],data['actuals']),(99000,'Corrected label',1))

class SpreadsheetDeliveryTests(unittest.TestCase):
    def test_positive_and_partial_retry_use_one_copy_with_selected_rows_and_no_ledger_effect(self):
        data=browser(CN_SETUP+"""
home();addExpense('Market','60.00');home();addExpense('Rail','20.00');connections();click('cn-spreadsheets');const route=!!q('[data-action="cn-export"]');if(!route)console.log(JSON.stringify({route}));else{
click('cn-sheet-connect');cnSave();click('cn-export');type('cn-name','September report');type('cn-destination','monthly');type('cn-from','2026-09-01');type('cn-through','2026-09-30');type('cn-fields','date,payee,amount,currency,category');click('cn-review');const preview=dialog();run("CN.panel.delivery='partial'");click('cn-apply');const partial=screenText(),job=run('cnStore().deliveries[0].id');run("CN.panel.delivery='success'");click('cn-delivery-check:'+job);click('cn-delivery-retry:'+job);cnSave();
console.log(JSON.stringify({route,preview,partial,text:screenText(),copies:run('cnStore().copies.length'),rows:run('cnStore().copies[0].rows.length'),balance:balance(),actuals:run('REC.ledger.length')}));}
""")
        self.assertTrue(data['route'])
        self.assertIn('€80.00',data['preview'])
        self.assertIn('Partial delivery',data['partial'])
        self.assertIn('Delivered',data['text'])
        self.assertEqual((data['copies'],data['rows'],data['balance'],data['actuals']),(1,2,92000,2))

    def test_unknown_completion_is_resolved_before_retry_and_disconnect_keeps_external_copy(self):
        data=browser(CN_SETUP+"""
home();addExpense('Market','60.00');connections();click('cn-spreadsheets');const route=!!q('[data-action="cn-export"]');if(!route)console.log(JSON.stringify({route}));else{
click('cn-sheet-connect');cnSave();click('cn-export');type('cn-name','Expense report');type('cn-destination','monthly');run("CN.panel.delivery='unknown'");cnSave();const job=run('cnStore().deliveries[0].id'),unknown=screenText(),retry=!!q('[data-action="cn-delivery-retry:'+job+'"]');click('cn-delivery-check:'+job);const resolved=screenText();click('cn-sheet-disconnect');cnSave();console.log(JSON.stringify({route,unknown,retry,resolved,copies:run('cnStore().copies.length'),balance:balance(),count:run('REC.ledger.length')}));}
""")
        self.assertTrue(data['route'])
        self.assertIn('Unknown delivery result',data['unknown'])
        self.assertFalse(data['retry'])
        self.assertIn('Delivered',data['resolved'])
        self.assertEqual((data['copies'],data['balance'],data['count']),(1,94000,1))

class ConnectionBoundaryTests(unittest.TestCase):
    def test_equal_value_source_ids_remain_distinct_and_pending_settles_only_once(self):
        data=browser(CN_SETUP+"""
connect();type('cn-account',run('recAccounts()[0].key'));cnSave();const id=run('cnStore().connections[0].id');run("CN.panel.feed='equal'");click('cn-sync:'+id);cnSave();const equal=run('REC.ledger.length');run("CN.panel.feed='settled'");click('cn-sync:'+id);cnSave();const settled=run('REC.ledger.length');click('cn-sync:'+id);cnSave();console.log(JSON.stringify({equal,settled,final:run('REC.ledger.length'),balance:balance()}));
""")
        self.assertEqual((data['equal'],data['settled'],data['final'],data['balance']),(2,3,3,89440))

    def test_partial_and_malformed_pages_never_advance_complete_cursor(self):
        data=browser(CN_SETUP+"""
connect();type('cn-account',run('recAccounts()[0].key'));cnSave();const id=run('cnStore().connections[0].id');run("CN.panel.feed='partial'");click('cn-sync:'+id);cnSave();const partial={cursor:run('cnGet('+JSON.stringify(id)+').cursor'),last:run('cnGet('+JSON.stringify(id)+').last'),balance:balance()};run("CN.panel.feed='malformed'");click('cn-sync:'+id);console.log(JSON.stringify({partial,invalid:q('#rec-why').textContent,balance:balance(),records:run('REC.ledger.length')}));
""")
        self.assertEqual(data['partial'],{'cursor':'','last':'','balance':95720})
        self.assertIn('source amount is invalid',data['invalid'])
        self.assertEqual((data['balance'],data['records']),(95720,1))

    def test_reader_can_query_existing_read_grant_but_not_create_access_or_write(self):
        data=browser(CN_SETUP+"""
connections();click('cn-api');click('cn-new-grant');type('cn-name','Read tool');cnSave();const grant=run('cnStore().grants[0].id');run("S.detail='ro';render()");const create=!!q('[data-action="cn-new-grant"]');click('cn-request');type('cn-grant',grant);cnSave();console.log(JSON.stringify({create,text:screenText(),balance:balance(),count:run('REC.ledger.length')}));
""")
        self.assertFalse(data['create'])
        self.assertIn('"state": "ok"',data['text'])
        self.assertEqual((data['balance'],data['count']),(100000,0))

    def test_reconnect_reuses_binding_and_known_history_without_a_new_account_or_actual(self):
        data=browser(CN_SETUP+"""
connect();type('cn-account',run('recAccounts()[0].key'));cnSave();const id=run('cnStore().connections[0].id');click('cn-sync:'+id);cnSave();click('cn-access:'+id);type('cn-operation','disconnect');cnSave();click('cn-reauthorize:'+id);click('cn-auth-continue');click('cn-auth-return');cnSave();click('cn-sync:'+id);cnSave();console.log(JSON.stringify({connections:run('cnStore().connections.length'),accounts:run('recAccounts().length'),records:run('REC.ledger.length'),balance:balance()}));
""")
        self.assertEqual((data['connections'],data['accounts'],data['records'],data['balance']),(1,1,1,95720))

class ConnectionRecordSemanticsTests(unittest.TestCase):
    def test_local_income_and_delete_use_the_existing_record_boundaries(self):
        data=browser(CN_SETUP+"""
connections();click('cn-api');click('cn-new-grant');type('cn-name','Record tool');type('cn-rights','write');cnSave();const grant=run('cnStore().grants[0].id');click('cn-request');type('cn-grant',grant);type('cn-operation','create');const kinds=!!q('#cn-kind');if(!kinds)console.log(JSON.stringify({kinds}));else{
type('cn-kind','Income');type('cn-requestId','income');type('cn-name','Pay');type('cn-amount','12.00');cnSave();const paid=balance(),id=run('REC.ledger[0].id');click('cn-request');type('cn-grant',grant);type('cn-operation','delete');type('cn-record',id);type('cn-requestId','delete');cnSave();console.log(JSON.stringify({kinds,paid,after:balance(),live:run('lfRecords().length')}));}
""")
        self.assertTrue(data['kinds'])
        self.assertEqual((data['paid'],data['after'],data['live']),(101200,100000,0))

    def test_bank_refund_and_owned_transfer_are_not_income_or_another_expense(self):
        data=browser(CN_SETUP+"""
connect();type('cn-account',run('recAccounts()[0].key'));cnSave();const id=run('cnStore().connections[0].id');click('cn-sync:'+id);cnSave();run("CN.panel.feed='refund'");click('cn-sync:'+id);cnSave();const refunded=balance(),income=run('recActualSum(lfRecords(),1)');
home();run("S.screen='capital';render()");click('add-account');type('rec-acct-name','Cash');type('rec-acct-balance','0.00');click('rec-acct-save');run("CN.panel.feed='transfer';UI.page='cn-detail:"+id+"';UI.sheet=null;render()");click('cn-sync:'+id);const transfer=!!q('#cn-to-0');if(transfer){type('cn-to-0',run("recAcctByName('Cash').key"));cnSave();}
console.log(JSON.stringify({refunded,income,transfer,bank:balance(),cash:run("recAcctBals(stSpace(),recAcctByName('Cash'))[0].minor"),spent:run('recActualSum(lfRecords(),-1)')}));
""")
        self.assertEqual((data['refunded'],data['income']),(97720,0))
        self.assertTrue(data['transfer'])
        self.assertEqual((data['bank'],data['cash'],data['spent']),(94720,3000,2280))

class SourceCoverageRecoveryTests(unittest.TestCase):
    def test_new_account_uses_explicit_opening_and_only_selected_history(self):
        data=browser(CN_SETUP+"""
connect();type('cn-account','new');type('cn-name','North account');type('cn-opening','950.00');type('cn-start','2026-09-24');cnSave();const id=run('cnStore().connections[0].id');click('cn-sync:'+id);cnSave();console.log(JSON.stringify({accounts:run('recAccounts().length'),original:balance(),connected:run("recAcctBals(stSpace(),recAcctByName('North account'))[0].minor"),count:run('REC.ledger.length')}));
""")
        self.assertEqual((data['accounts'],data['original'],data['connected'],data['count']),(2,100000,90720,1))

    def test_role_loss_and_hidden_export_prevent_writes_and_amount_disclosure(self):
        data=browser(CN_SETUP+"""
connect();type('cn-account',run('recAccounts()[0].key'));cnSave();const id=run('cnStore().connections[0].id');click('cn-sync:'+id);click('cn-review');run("S.detail='ro'");click('cn-apply');const denied=dialog();run("S.detail='rw';CN.draft=null;UI.sheet=null;UI.page='cn-spreadsheets';hiddenAmounts=true;render()");click('cn-export');console.log(JSON.stringify({denied,hidden:dialog(),balance:balance(),count:run('REC.ledger.length')}));
""")
        self.assertIn('Access changed',data['denied'])
        self.assertNotIn('42.80',data['hidden'])
        self.assertEqual((data['balance'],data['count']),(100000,0))

    def test_api_expiry_request_limit_and_identity_conflict_have_no_extra_effect(self):
        data=browser(CN_SETUP+"""
connections();click('cn-api');click('cn-new-grant');type('cn-name','Limited tool');type('cn-rights','write');type('cn-limit','1');cnSave();const grant=run('cnStore().grants[0].id');click('cn-request');type('cn-grant',grant);type('cn-operation','create');type('cn-requestId','one');type('cn-name','Tool expense');type('cn-amount','10.00');type('cn-cat','groceries');cnSave();
click('cn-request');type('cn-grant',grant);type('cn-operation','create');type('cn-requestId','one');type('cn-name','Changed payload');type('cn-amount','11.00');type('cn-cat','groceries');const conflict=q('#rec-why').textContent;type('cn-requestId','two');const limit=q('#rec-why').textContent;run("CN.now='2026-10-25T14:00'");type('cn-requestId','expired');console.log(JSON.stringify({conflict,limit,expired:q('#rec-why').textContent,balance:balance(),count:run('REC.ledger.length')}));
""")
        self.assertIn('different values',data['conflict'])
        self.assertIn('Request limit reached',data['limit'])
        self.assertIn('expired',data['expired'])
        self.assertEqual((data['balance'],data['count']),(99000,1))

class LocalTransferCorrectionTests(unittest.TestCase):
    def test_local_transfer_create_and_update_keep_both_sides_and_principal_neutral(self):
        data=browser(CN_SETUP+"""
run("S.screen='capital';render()");click('add-account');type('rec-acct-name','Reserve');type('rec-acct-balance','0.00');click('rec-acct-save');connections();click('cn-api');click('cn-new-grant');type('cn-name','Transfer tool');type('cn-rights','write');cnSave();const grant=run('cnStore().grants[0].id');click('cn-request');type('cn-grant',grant);type('cn-operation','create');type('cn-kind','Transfer');type('cn-name','Reserve move');type('cn-requestId','transfer');type('cn-amount','100.00');type('cn-toAccount',run("recAcctByName('Reserve').key"));type('cn-amountTo','100.00');cnSave();const first={bank:balance(),reserve:run("recAcctBals(stSpace(),recAcctByName('Reserve'))[0].minor")},id=JSON.parse(q('.cn-response').textContent).record;
click('cn-request');type('cn-grant',grant);type('cn-operation','update');type('cn-record',id);const fields=!!q('#cn-amountTo');if(fields){type('cn-amount','120.00');type('cn-amountTo','120.00');type('cn-requestId','correction');cnSave();}console.log(JSON.stringify({first,fields,bank:balance(),reserve:run("recAcctBals(stSpace(),recAcctByName('Reserve'))[0].minor"),spent:run('recActualSum(lfRecords(),-1)')}));
""")
        self.assertEqual(data['first'],{'bank':90000,'reserve':10000})
        self.assertTrue(data['fields'])
        self.assertEqual((data['bank'],data['reserve'],data['spent']),(88000,12000,0))
