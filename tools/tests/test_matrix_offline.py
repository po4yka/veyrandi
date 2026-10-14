"""Offline mixed-command delivery keeps local effects and original identities."""
import unittest
from test_root_mockup_p1 import browser
from test_recovery_entitlement_workflows import SR_SETUP


class OfflineMatrixTests(unittest.TestCase):
    def test_expense_and_transfer_survive_deferred_unknown_and_repeated_receipts(self):
        d=browser(SR_SETUP+"""
run("S.screen='capital';render()");click('add-account');type('rec-acct-name','Reserve');type('rec-acct-balance','0.00');click('rec-acct-save');home();run("ST.sync='offline';REC.panel.net='offline'");addExpense('Offline market','8.00');
click('add');click('entry:Expense');click('entry-type:Transfer');click('entry-xfer-account:to');click('entry-xfer-set:to:Reserve');type('entry-amount','100.00');click('entry-save');click('rec-done');
const before=balance();recovery();const ids=run('srStore().jobs.map(x=>x.id)');run("REC.panel.net='online';SR.panel.execution='deferred'");for(const id of ids)click('sr-send:'+id);
const deferred=run('srStore().jobs.map(x=>x.state)');run("SR.panel.execution='available';SR.panel.delivery='unknown'");for(const id of ids){click('sr-send:'+id);click('sr-send:'+id);click('sr-check:'+id);click('sr-receive:'+id);click('sr-receive:'+id);}
console.log(JSON.stringify({before,deferred,after:balance(),target:run("recAcctBals(stSpace(),recAcctByName('Reserve'))[0].minor"),records:run('REC.ledger.length'),groups:run('Object.keys(REC.groups).length'),jobs:run('srStore().jobs.map(x=>({state:x.state,attempts:x.attempts,ids:x.ids.length}))'),receipts:run('Object.keys(srStore().received).length')}));
""")
        self.assertEqual((d['before'],d['after'],d['target'],d['records'],d['receipts']),(89200,89200,10000,1,2))
        self.assertEqual(d['groups'],1)
        self.assertEqual(d['deferred'],['deferred','deferred'])
        self.assertEqual(d['jobs'],[{'state':'received','attempts':1,'ids':1},{'state':'received','attempts':1,'ids':2}])
