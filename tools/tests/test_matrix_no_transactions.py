"""Empty-ledger matrix routes, using the real HTML event boundary."""
import unittest
from test_root_mockup_p1 import browser
from test_space_record_journeys import SETUP


class EmptyLedgerMatrixTests(unittest.TestCase):
    def test_empty_roots_offer_add_and_first_record_keeps_selected_book(self):
        for kind in ('fresh', 'shared'):
            with self.subTest(book=kind):
                d = browser(SETUP + f"setupSpace('{kind}');" + """
const roots={};for(const name of ['overview','transactions','planning','capital','analytics']){
 run("UI.page=null;UI.sheet=null;S.screen='"+name+"';render()");
 roots[name]={text:screenText(),add:!!q('[data-action="add"]'),account:!!q('[data-action="add-account"]')};
}
const original=run('ST.space');home();const id=addExpense('First market','8.00');click('record:'+id);
const detail=screenText();click('record-edit');type('entry-amount','9.00');click('entry-save');click('rec-edit-save');
console.log(JSON.stringify({roots,original,book:run('ST.space'),detail,balance:balance(),count:run('REC.ledger.length'),amount:run('REC.ledger[0].amount')}));
""")
                self.assertTrue(all((r['add'] or r['account']) and r['text'] for r in d['roots'].values()))
                self.assertEqual(d['book'], d['original'])
                self.assertIn('First market', d['detail'])
                self.assertEqual((d['balance'], d['count'], d['amount']), (99100, 1, '-9.00'))

    def test_cancel_first_entry_leaves_empty_ledger_and_all_roots_usable(self):
        d = browser(SETUP + "setupSpace('fresh');" + """
click('add');click('entry:Expense');type('entry-payee','Unaccepted market');type('entry-amount','8.00');click('close');
const discard=q('[data-action="rec-discard"]');if(discard)discard.click();
const roots=[];for(const name of ['overview','transactions','planning','capital','analytics']){
 run("UI.sheet=null;UI.page=null;S.screen='"+name+"';render()");roots.push(screenText());
}
console.log(JSON.stringify({roots,balance:balance(),count:run('REC.ledger.length')}));
""")
        self.assertEqual((d['balance'], d['count']), (100000, 0))
        self.assertTrue(all(s and 'NaN' not in s and 'undefined' not in s for s in d['roots']))
        self.assertTrue(all('Unaccepted market' not in s for s in d['roots']))
