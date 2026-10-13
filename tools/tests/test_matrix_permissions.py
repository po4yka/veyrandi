"""Permission denial retains local alternatives and rechecks current authority."""
import unittest
from test_root_mockup_p1 import browser
from test_space_record_journeys import SETUP


class PermissionMatrixTests(unittest.TestCase):
    def test_denied_location_manual_draft_survives_write_access_loss_and_retry(self):
        d=browser(SETUP+"setupSpace('shared');"+"""
const id=addExpense('Manual place market','8.00');click('record:'+id);click('rec-loc-open');click('rec-loc-here');click('rec-loc-deny');const denied=dialog();type('rec-place','Manual market square');
run("stSpace().members.find(m=>m.id==='you').role='Viewer'");click('rec-loc-done');const blocked={balance:balance(),place:run('REC.ledger[0].location||null'),draft:run('REC.loc.place')};
run("stSpace().members.find(m=>m.id==='you').role='Owner';render()");click('rec-loc-done');
console.log(JSON.stringify({denied,blocked,balance:balance(),place:run('REC.ledger[0].location'),records:run('REC.ledger.length')}));
""")
        self.assertIn('Location access is off',d['denied'])
        self.assertEqual(d['blocked'],{'balance':99200,'place':None,'draft':'Manual market square'})
        self.assertEqual((d['balance'],d['place'],d['records']),(99200,'Manual market square',1))
