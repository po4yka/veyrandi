"""Shared permission changes do not advance queued delivery or mutate another book."""
import unittest
from test_root_mockup_p1 import browser
from test_space_record_journeys import SETUP


class AccessMatrixTests(unittest.TestCase):
    def test_queued_shared_expense_blocks_under_viewer_then_original_delivery_resumes(self):
        d=browser(SETUP+"setupSpace('shared');"+"""
const role=run("stSpace().members.find(m=>m.id==='you').role");addExpense('Shared pending market','8.00');run("UI.sheet=null;UI.page=null");click('st-open');click('st-page:sync');click('sr-hub');const id=run('srStore().jobs.at(-1).id'),operation=run('srJob("'+id+'").operation');
run("stSpace().members.find(m=>m.id==='you').role='Viewer';render()");click('sr-send:'+id);const denied={state:run('srJob("'+id+'").state'),balance:balance(),receipts:run('Object.keys(SR.cloudReceipts).length'),operation:run('srJob("'+id+'").operation')};
run("stSpace().members.find(m=>m.id==='you').role='"+role+"';render()");click('sr-send:'+id);click('sr-receive:'+id);click('sr-receive:'+id);
console.log(JSON.stringify({denied,operation,balance:balance(),count:run('REC.ledger.length'),received:run('Object.keys(srStore().received).length'),state:run('srJob("'+id+'").state')}));
""")
        self.assertEqual(d['denied'],{'state':'access-changed','balance':99200,'receipts':0,'operation':d['operation']})
        self.assertEqual((d['balance'],d['count'],d['received'],d['state']),(99200,1,1,'received'))
