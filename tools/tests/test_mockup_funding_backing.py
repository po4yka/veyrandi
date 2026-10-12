"""Accepted allocations must retain current liquid backing."""
import unittest
from test_root_mockup_records import browser, S5_PRELUDE


class FundingBackingTests(unittest.TestCase):
    def test_removing_backing_preserves_assignment_and_shows_shortage(self):
        d = browser(S5_PRELUDE + """
run("UI.sheet=null;UI.page=null;S.screen='planning';pevFundOpen('ps-1')");
type('pev-fund-pool','1600');click('pev-fund-save');const assigned=run('JSON.stringify(FUND.alloc)');
for (const name of ['Everyday','Savings','Cash','Lari account']) {open(name);menu('rec-acct-funding');}
run("UI.sheet=null;UI.page='plan:ps-1';S.screen='planning';render()");
const figures=run("plnFigures(plnFind('ps-1'))"), text=page_();
run("pevFundOpen('ps-1')");const preview=q('#pev-fund-result').textContent;
console.log(JSON.stringify({assigned,after:run('JSON.stringify(FUND.alloc)'),figures,text,preview}));
""")
        self.assertEqual(d['after'], d['assigned'])
        self.assertEqual(d['figures']['reserved'], 0)
        self.assertEqual(d['figures']['shortage'], 160000)
        self.assertIn('Shortage', d['text'])
        self.assertNotIn('Funded', d['text'])
        self.assertIn('Shortage', d['preview'])
        self.assertNotIn('Funded', d['preview'])

    def test_backing_is_not_counted_twice_across_plans(self):
        d = browser(S5_PRELUDE + """
for (const name of ['Everyday','Savings','Cash','Lari account']) {open(name);menu('rec-acct-funding');}
mk({name:'Backing',balance:'150'});
run("FUND.alloc=[{plan:'ps-1',source:'pool',minor:10000},{plan:'ps-2',source:'pool',minor:10000}]");
console.log(JSON.stringify({a:run("plnFigures(plnFind('ps-1')).reserved"),b:run("plnFigures(plnFind('ps-2')).reserved")}));
""")
        self.assertEqual((d['a'], d['b']), (10000, 5000))
