"""Current-space mockup journeys. Synthetic event checks do not establish native acceptance."""
import unittest

from test_root_mockup_records import browser


SETUP = """
const home = () => run("UI.page=null;UI.sheet=null;UI.menu=null;S.screen='transactions';render()");
const setupSpace = (kind) => {
  if (kind === 'fresh') {
    run("stPanel('setup');render()"); click('st-setup-cur:EUR'); click('st-setup-next');
    type('st-name','Pocket'); click('st-setup-next'); type('st-balance','1000.00'); click('st-setup-next');
    run('stSetupFinish()'); click('close');
  } else {
    run("stSetSpaces('persisted');render()"); click('space'); click('st-switch:home');
    run("S.screen='capital';render()"); click('add-account');
    type('rec-acct-name','Household'); type('rec-acct-balance','1000.00'); click('rec-acct-save');
  }
  home();
};
const addExpense = (name, amount='60.00') => {
  click('add'); click('entry:Expense'); type('entry-payee',name); type('entry-amount',amount);
  click('entry-cat:groceries'); click('entry-save'); const id=run('REC.ledger.at(-1).id'); click('rec-done'); return id;
};
const balance = () => run("recAcctBals(stSpace(),recAccounts()[0])[0].minor");
"""


class FirstRecordJourneyTests(unittest.TestCase):
    def test_correction_failure_retry_and_duplicate_keep_one_effect(self):
        for kind in ('fresh', 'shared'):
            with self.subTest(space=kind):
                data = browser(SETUP + f"setupSpace('{kind}');" + """
const id=addExpense('Market visit'); click('record:'+id); click('record-edit');
type('entry-amount','65.00'); click('entry-save'); const preview=dialog();
run('REC.panel.fail=true'); click('rec-edit-save'); const failed={balance:balance(),draft:run('UI.entry.amount'),text:ask()};
run('REC.panel.fail=false'); click('rec-edit-retry'); const after=balance();
click('record-menu'); click('record-duplicate'); const duplicate={balance:balance(),amount:q('#entry-amount').value};
console.log(JSON.stringify({preview,failed,after,duplicate,count:run('REC.ledger.length')}));
""")
                self.assertIn('940.00', data['preview'])
                self.assertIn('935.00', data['preview'])
                self.assertIn('Expense €60.00 to €65.00', data['preview'])
                self.assertEqual(data['failed']['balance'], 94000)
                self.assertEqual(data['failed']['draft'], '65.00')
                self.assertIn('Could not save', data['failed']['text'])
                self.assertEqual(data['after'], 93500)
                self.assertEqual(data['duplicate'], {'balance': 93500, 'amount': '65.00'})
                self.assertEqual(data['count'], 1)

    def test_first_fresh_and_shared_record_rows_open_their_detail(self):
        for kind in ('fresh', 'shared'):
            with self.subTest(space=kind):
                data = browser(SETUP + f"setupSpace('{kind}');" + """
const id=addExpense('Market visit'), button=q(`[data-action="record:${id}"]`);
const before=balance(); if(button) button.click();
console.log(JSON.stringify({routed:!!button,before,detail:q('#scroll').textContent,edit:!!q('[data-action="record-edit"]')}));
""")
                self.assertTrue(data['routed'], kind)
                self.assertEqual(data['before'], 94000)
                self.assertIn('Market visit', data['detail'])
                self.assertTrue(data['edit'])


class SelectionJourneyTests(unittest.TestCase):
    def test_transfer_detail_edit_and_selection_exclude_principal(self):
        for kind in ('fresh', 'shared'):
            with self.subTest(space=kind):
                data = browser(SETUP + f"setupSpace('{kind}');" + """
const expense=addExpense('Market visit');
run("S.screen='capital';render()"); click('add-account'); type('rec-acct-name','Reserve'); type('rec-acct-balance','0.00'); click('rec-acct-save'); home();
click('add'); click('entry:Expense'); click('entry-type:Transfer'); click('entry-xfer-account:to'); click('entry-xfer-set:to:Reserve');
type('entry-amount','100.00'); click('entry-save'); const id=run('Object.values(REC.groups).at(-1).ids[0]'); click('rec-done');
click('record:'+id); const detail=q('#scroll').textContent;
click('record-edit'); type('entry-amount','120.00'); click('entry-save'); click('rec-edit-save');
home(); click('more'); click('rec-select-start'); click('rec-sel-all');
console.log(JSON.stringify({detail,selected:q('#rec-tsel').textContent,balance:balance(),reserve:run("recAcctBals(stSpace(),recAcctByName('Reserve'))[0].minor")}));
""")
                self.assertIn('100.00', data['detail'])
                self.assertIn('Reserve', data['detail'])
                self.assertIn('2 selected', data['selected'])
                self.assertIn('Expense €60.00', data['selected'])
                self.assertEqual(data['balance'], 82000)
                self.assertEqual(data['reserve'], 12000)

    def test_batch_trash_is_recoverable_in_current_space_trash(self):
        for kind in ('fresh', 'shared'):
            with self.subTest(space=kind):
                data = browser(SETUP + f"setupSpace('{kind}');" + """
const a=addExpense('Market visit','35.00'), b=addExpense('Cafe lunch','25.00');
click('more'); click('rec-select-start'); click('rec-sel-all'); click('rec-batch:trash'); click('rec-batch-trash-confirm');
const removed=balance(); click('st-open'); click('st-trash'); const trash=dialog();
const restore=q('[data-action="untrash:'+a+'"]'); if(restore) restore.click();
console.log(JSON.stringify({removed,trash,restore:!!restore,after:balance()}));
""")
                self.assertEqual(data['removed'], 100000)
                self.assertIn('Market visit', data['trash'])
                self.assertIn('Cafe lunch', data['trash'])
                self.assertNotIn('Salary', data['trash'])
                self.assertTrue(data['restore'])
                self.assertEqual(data['after'], 96500)

    def test_select_preview_failed_batch_retry_and_unrelated_record(self):
        for kind in ('fresh', 'shared'):
            with self.subTest(space=kind):
                data = browser(SETUP + f"setupSpace('{kind}');" + """
const a=addExpense('Market visit','35.00'), b=addExpense('Cafe lunch','25.00'), untouched=addExpense('Bus fare','2.00');
click('more'); const select=q('[data-action="rec-select-start"]');
if (select) select.click(); const enabled=run('REC.sel.on');
if (!enabled) { console.log(JSON.stringify({enabled})); } else {
  click('rec-sel-toggle:'+a); click('rec-sel-toggle:'+b); const selected=q('#rec-tsel').textContent;
  click('rec-batch-edit'); click('rec-batch:category'); click('rec-batch-pick:eating'); const preview=dialog();
  run('REC.panel.fail=true'); click('rec-batch-apply'); const failed=run('REC.ledger.map(r=>r.category)');
  run('REC.panel.fail=false'); click('rec-batch-retry');
  console.log(JSON.stringify({enabled,selected,preview,failed,after:run('REC.ledger.map(r=>r.category)'),balance:balance(),ids:run('[...REC.sel.ids]')}));
}
""")
                self.assertTrue(data['enabled'], kind)
                self.assertIn('2 selected', data['selected'])
                self.assertIn('60.00', data['selected'])
                self.assertIn('Market visit', data['preview'])
                self.assertIn('Cafe lunch', data['preview'])
                self.assertNotIn('Bus fare', data['preview'])
                self.assertEqual(data['failed'], ['groceries', 'groceries', 'groceries'])
                self.assertEqual(data['after'], ['eating', 'eating', 'groceries'])
                self.assertEqual(data['balance'], 93800)


class EvidenceJourneyTests(unittest.TestCase):
    def test_shared_location_search_does_not_list_private_saved_places(self):
        data = browser(SETUP + """
setupSpace('shared'); const id=addExpense('Market visit'); click('record:'+id); click('rec-loc-open');
type('rec-place','Corner'); console.log(JSON.stringify(q('#rec-loc-sug').textContent));
""")
        self.assertNotIn('Saved places', data)
        self.assertNotIn('14 Chavchavadze', data)

    def test_attachment_replace_remove_failure_and_location_keep_payment(self):
        for kind in ('fresh', 'shared'):
            with self.subTest(space=kind):
                data = browser(SETUP + f"setupSpace('{kind}');" + """
const id=addExpense('Market visit'); click('record:'+id);
click('field:attachment'); click('rec-att-src:file'); click('rec-att-pick:receipt');
click('field:attachment'); click('rec-att-view'); const viewed=dialog(); click('sheet-back');
click('rec-att-replace'); click('rec-att-src:photo'); run('REC.panel.fail=true'); click('rec-att-pick:photo'); const failed=dialog();
run('REC.panel.fail=false'); click('rec-att-retry'); const replaced=q('#scroll').textContent;
click('field:attachment'); click('rec-att-remove'); const removal=ask(); click('rec-att-remove-go');
click('rec-loc-open'); type('rec-place','Market square'); click('rec-loc-done');
console.log(JSON.stringify({viewed,failed,replaced,removal,balance:balance(),record:run('recordView('+JSON.stringify(id)+')')}));
""")
                self.assertIn('Receipt.pdf', data['viewed'])
                self.assertIn('Could not save', data['failed'])
                self.assertIn('Photo.jpg', data['replaced'])
                self.assertIn('Remove', data['removal'])
                self.assertIsNone(data['record'].get('attachment'))
                self.assertEqual(data['record']['location'], 'Market square')
                self.assertEqual(data['record']['amount'], '-60.00')
                self.assertEqual(data['balance'], 94000)


class SplitJourneyTests(unittest.TestCase):
    def test_split_failure_parts_evidence_and_undo_keep_one_payment(self):
        for kind in ('fresh', 'shared'):
            with self.subTest(space=kind):
                data = browser(SETUP + f"setupSpace('{kind}');" + """
const id=addExpense('Market visit'); click('record:'+id); click('field:attachment'); click('rec-att-src:file'); click('rec-att-pick:receipt');
click('record-menu'); click('rec-split'); type('rec-sp-amt-0','35.00'); type('rec-sp-amt-1','25.00'); click('rec-sp-cat:1:eating');
run('REC.panel.fail=true'); click('rec-sp-go'); const failed={balance:balance(),count:run('REC.ledger.length'),text:ask()};
run('REC.panel.fail=false'); click('rec-sp-retry'); const sid=run('Object.keys(REC.splits)[0]'), parts=run('REC.ledger.map(r=>({category:r.category,amount:r.amount,attachment:r.attachment||null}))');
const after=balance(); click('rec-undo-split:'+sid); const preview=dialog(); click('rec-undo-split-go');
home(); const restored=q('[data-action="record:'+id+'"]'); if(restored) restored.click();
console.log(JSON.stringify({failed,parts,after,preview,restored:!!restored,balance:balance(),record:run('recordView('+JSON.stringify(id)+')')}));
""")
                self.assertEqual(data['failed']['balance'], 94000)
                self.assertEqual(data['failed']['count'], 1)
                self.assertIn('Could not save', data['failed']['text'])
                self.assertEqual(data['parts'], [
                    {'category': 'groceries', 'amount': '-35.00', 'attachment': 'Receipt.pdf'},
                    {'category': 'eating', 'amount': '-25.00', 'attachment': None},
                ])
                self.assertEqual(data['after'], 94000)
                self.assertIn('Groceries: €35.00 to €60.00', data['preview'])
                self.assertTrue(data['restored'])
                self.assertEqual(data['balance'], 94000)
                self.assertEqual(data['record']['attachment'], 'Receipt.pdf')


class PermissionJourneyTests(unittest.TestCase):
    def test_foreign_record_and_split_routes_do_not_resolve_or_mutate(self):
        data = browser(SETUP + "setupSpace('shared');" + """
const id=addExpense('Shared picnic'); click('record:'+id); click('record-menu'); click('rec-split');
type('rec-sp-amt-0','35.00'); type('rec-sp-amt-1','25.00'); click('rec-sp-cat:1:eating'); click('rec-sp-go');
const sid=run('Object.keys(REC.splits)[0]'), part=run('REC.splits['+JSON.stringify(sid)+'].parts[0].id');
home(); click('space'); click('st-switch:personal');
run('handleAction("open-record:"+'+JSON.stringify(part)+',null)');
const read=run('recordView('+JSON.stringify(part)+')'), write=run('editRecord('+JSON.stringify(part)+',{amount:"-99.00"})');
run('handleAction("rec-split-view:"+'+JSON.stringify(sid)+',null)');
run('REC.undoSid='+JSON.stringify(sid)+';recUndoGo()');
run('REC.rowId='+JSON.stringify(part)+';ACTION_HANDLERS["rec-row-cat-set"]("eating")');
run('TRASHED.add('+JSON.stringify(part)+');handleAction("untrash:"+'+JSON.stringify(id)+',null)');
console.log(JSON.stringify({read,write,keptTrashed:run('TRASHED.has('+JSON.stringify(part)+')'),sheet:!!q('[role="dialog"]'),text:q('#scroll').textContent,amount:run('REC.ledger.find(r=>r.id==='+JSON.stringify(part)+').amount')}));
""")
        self.assertIsNone(data['read'])
        self.assertFalse(data['write'])
        self.assertTrue(data['keptTrashed'])
        self.assertFalse(data['sheet'])
        self.assertNotIn('Shared picnic', data['text'])
        self.assertEqual(data['amount'], '-35.00')

    def test_batch_undo_keeps_current_permissions_and_failure_recovery(self):
        data = browser(SETUP + "setupSpace('shared');" + """
const id=addExpense('Market visit'); click('more'); click('rec-select-start'); click('rec-sel-all');
click('rec-batch-edit'); click('rec-batch:category'); click('rec-batch-pick:eating'); click('rec-batch-apply');
const undo=q('[data-action="rec-batch-undo"]');
if (!undo) console.log(JSON.stringify({available:false})); else {
  run("stSpace().members.find(m=>m.id==='you').role='Viewer'"); undo.click(); const denied=run('REC.ledger[0].category');
  run("stSpace().members.find(m=>m.id==='you').role='Owner';REC.panel.fail=true;render()"); click('rec-batch-undo'); const failed=run('REC.ledger[0].category');
  run('REC.panel.fail=false'); click('rec-batch-undo');
  console.log(JSON.stringify({available:true,denied,failed,restored:run('REC.ledger[0].category'),balance:balance()}));
}
""")
        self.assertTrue(data['available'])
        self.assertEqual(data['denied'], 'eating')
        self.assertEqual(data['failed'], 'eating')
        self.assertEqual(data['restored'], 'groceries')
        self.assertEqual(data['balance'], 94000)

    def test_access_changed_before_edit_commit_keeps_the_draft_and_balance(self):
        for role in ('Viewer', 'removed'):
            with self.subTest(role=role):
                data = browser(SETUP + "setupSpace('shared');" + """
const id=addExpense('Market visit'); click('record:'+id); click('record-edit'); type('entry-amount','65.00'); click('entry-save');
const commit=q('[data-action="rec-edit-save"]');
""" + ("run(\"stSpace().members=stSpace().members.filter(m=>m.id!=='you')\");" if role == 'removed' else "run(\"stSpace().members.find(m=>m.id==='you').role='Viewer'\");") + """
commit.click(); console.log(JSON.stringify({balance:balance(),amount:run('REC.ledger[0].amount'),draft:run('UI.entry?.amount'),text:ask(),canWrite:run('stCanWrite()')}));
""")
                self.assertFalse(data['canWrite'])
                self.assertEqual(data['balance'], 94000)
                self.assertEqual(data['amount'], '-60.00')
                self.assertEqual(data['draft'], '65.00')
                self.assertIn('Access changed', data['text'])


class ClassificationRecoveryTests(unittest.TestCase):
    def test_space_category_survives_detail_inplace_batch_and_rule_review(self):
        for kind in ('fresh', 'shared'):
            with self.subTest(space=kind):
                data = browser(SETUP + f"setupSpace('{kind}');" + """
click('st-open'); click('st-page:categories'); click('st-add-category'); type('rec-cat-name','Market produce'); click('rec-cat-save');
const cat=run('stCatRows().find(c=>c.name==="Market produce").id'); home();
const a=addExpense('Market visit','35.00'), b=addExpense('Market visit','25.00');
click('record:'+b); click('field:category'); const pick=q('[data-action="set-category:'+cat+'"]');
if(!pick) console.log(JSON.stringify({available:false})); else {
 pick.click(); const detail=q('#scroll').textContent; click('rule-batch'); run('REC.panel.fail=true'); click('rule-batch-apply');
 const failed=run('recordView('+JSON.stringify(a)+').category'); run('REC.panel.fail=false'); click('rule-batch-apply');
 const applied=run('recordView('+JSON.stringify(a)+').catId'); home(); click('more'); click('rec-select-start'); click('rec-sel-all');
 click('rec-batch-edit'); click('rec-batch:category'); click('rec-batch-pick:groceries'); click('rec-batch-apply');
 click('more'); click('rec-select-start'); click('rec-sel-all'); click('rec-batch-edit'); click('rec-batch:category');
 const batch=q('[data-action="rec-batch-pick:'+cat+'"]'); let preview=''; if(batch) {batch.click();preview=dialog();click('rec-batch-apply');}
 const after=run('REC.ledger.map(r=>r.catId)'); home(); click('record:'+a); click('record-menu'); click('record-duplicate'); const duplicate=run('UI.entry.cat');
 console.log(JSON.stringify({available:true,detail,failed,applied,cat,batch:!!batch,after,duplicate,preview,balance:balance()}));
}
""")
                self.assertTrue(data['available'])
                self.assertIn('Market produce', data['detail'])
                self.assertEqual(data['failed'], 'groceries')
                self.assertEqual(data['applied'], data['cat'])
                self.assertTrue(data['batch'])
                self.assertEqual(data['after'], [data['cat'], data['cat']])
                self.assertNotIn('Uncategorized', data['preview'])
                self.assertEqual(data['duplicate'], data['cat'])
                self.assertEqual(data['balance'], 94000)

    def test_single_restore_storage_failure_and_retry_keep_trash(self):
        data = browser(SETUP + "setupSpace('shared');" + """
const id=addExpense('Market visit'); click('record:'+id); click('record-menu'); click('record-trash'); click('trash-confirm'); home(); click('st-open'); click('st-trash');
run('REC.panel.fail=true'); click('untrash:'+id); const failed={balance:balance(),trashed:run('TRASHED.has('+JSON.stringify(id)+')'),text:ask()};
run('REC.panel.fail=false'); click('untrash:'+id); console.log(JSON.stringify({failed,balance:balance(),trashed:run('TRASHED.has('+JSON.stringify(id)+')')}));
""")
        self.assertEqual(data['failed']['balance'], 100000)
        self.assertTrue(data['failed']['trashed'])
        self.assertIn('Could not save', data['failed']['text'])
        self.assertFalse(data['trashed'])
        self.assertEqual(data['balance'], 94000)

class AdaptiveReviewTests(unittest.TestCase):
    def test_hidden_and_ipad_details_use_current_space_in_both_languages(self):
        for lang in ('en', 'ru'):
            for kind in ('fresh', 'shared'):
                with self.subTest(lang=lang, space=kind):
                    data = browser(SETUP + f"setupSpace('{kind}');" + """
const id=addExpense('Market visit'); run("S.profile='ipad11l';S.size='xxL';render()"); click('record:'+id);
const shown=q('.ipd-detail').textContent; click('more'); click('rec-select-start'); const selected=run('REC.sel.on');
run('REC.sel=recSelOff();render()'); click('record:'+id); run('hiddenAmounts=true;render()'); const hidden=q('.ipd-detail').textContent;
run('hiddenAmounts=false;render()'); const restored=q('.ipd-detail').textContent;
console.log(JSON.stringify({shown,hidden,restored,selected,panes:q('.app').getAttribute('data-panes'),list:!!q('[data-action="record:'+id+'"]')}));
""", lang=lang)
                    self.assertEqual(data['panes'], '2')
                    self.assertTrue(data['selected'], 'Select starts from the open iPad list/detail workspace')
                    self.assertTrue(data['list'])
                    self.assertIn('Market visit', data['shown'])
                    self.assertIn('60', data['shown'])
                    self.assertNotIn('Market visit', data['hidden'])
                    self.assertNotIn('60', data['hidden'])
                    self.assertIn('Market visit', data['restored'])

    def test_viewer_can_read_evidence_and_denied_location_retains_draft(self):
        data = browser(SETUP + "setupSpace('shared');" + """
const id=addExpense('Market visit'); click('record:'+id); click('field:attachment'); click('rec-att-src:file'); click('rec-att-pick:receipt');
click('rec-loc-open'); click('rec-loc-here'); click('rec-loc-deny'); const denied=dialog(); type('rec-place','Market square'); run('REC.panel.fail=true'); click('rec-loc-done'); const failed={draft:q('#rec-place').value,balance:balance()};
run('REC.panel.fail=false'); click('rec-loc-done');
run("stSpace().members.find(m=>m.id==='you').role='Viewer';render()"); const view=q('#scroll').textContent, edit=!!q('[data-action="record-edit"]');
click('rec-att-view'); const evidence=dialog(); click('close'); panel('rec:att-unavailable'); run('render()'); click('rec-att-view');
console.log(JSON.stringify({failed,view,edit,evidence,denied,unavailable:dialog(),amount:run('REC.ledger[0].amount'),balance:balance()}));
""")
        self.assertEqual(data['failed'], {'draft': 'Market square', 'balance': 94000})
        self.assertIn('Market square', data['view'])
        self.assertFalse(data['edit'])
        self.assertIn('Receipt.pdf', data['evidence'])
        self.assertIn('Location access is off', data['denied'])
        self.assertIn('The file is not on this iPhone', data['unavailable'])
        self.assertEqual(data['amount'], '-60.00')
        self.assertEqual(data['balance'], 94000)
