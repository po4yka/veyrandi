"""A failed owner command remains distinct from later accepted local work."""
import unittest
from test_root_mockup_p1 import browser
from test_automation_workflows import RUN_SETUP


class FailureMatrixTests(unittest.TestCase):
    def test_failed_review_then_unrelated_entry_and_resumed_operation_save_once_each(self):
        d=browser(RUN_SETUP+"""
const profile=install();expense(profile);run('REC.panel.fail=true');click('au-apply');const id=run('auStore().runs.at(-1).id');const failed={state:run('auRun("'+id+'").state'),balance:balance(),count:run('REC.ledger.length')};
run('REC.panel.fail=false');home();addExpense('Independent bus','2.00');automation();click('au-history');click('au-run:'+id);click('au-resume:'+id);click('au-apply');click('au-replay:'+id);
console.log(JSON.stringify({failed,balance:balance(),count:run('REC.ledger.length'),state:run('auRun("'+id+'").state'),names:run('REC.ledger.map(r=>r.title||r.payee)')}));
""")
        self.assertEqual(d['failed'],{'state':'failed','balance':100000,'count':0})
        self.assertEqual((d['balance'],d['count'],d['state']),(99000,2,'saved'))
        self.assertIn('Independent bus',d['names'])
        self.assertIn('Corner',d['names'])
