"""Protected record/map/attachment projections at the public route boundary."""
import unittest
from test_root_mockup_p1 import browser
from test_space_record_journeys import SETUP


class PrivacyMatrixTests(unittest.TestCase):
    def test_hide_closes_attachment_and_masks_record_and_places_before_reveal(self):
        for lang in ('en','ru'):
            with self.subTest(language=lang):
                d=browser(SETUP+"setupSpace('fresh');"+"""
const id=addExpense('Private market','63.27');click('record:'+id);click('rec-loc-open');type('rec-place','Private market square');click('rec-loc-done');click('field:attachment');click('rec-att-src:file');click('rec-att-pick:receipt');click('field:attachment');click('rec-att-view');const attachment=dialog();run("handleAction('privacy',{})");
const hidden={sheet:dialog(),detail:screenText(),aria:qa('#scroll [aria-label]').map(x=>x.getAttribute('aria-label')).join(' ')};
run("UI.sheet=null;UI.page='places-page';S.screen='analytics';render()");const places=screenText();run("handleAction('privacy',{})");home();click('record:'+id);
console.log(JSON.stringify({attachment,hidden,places,revealed:screenText(),balance:balance(),count:run('REC.ledger.length')}));
""",lang=lang)
                self.assertIn('Receipt.pdf',d['attachment'])
                self.assertFalse(d['hidden']['sheet'])
                for projection in [*d['hidden'].values(),d['places']]:
                    self.assertNotIn('63.27',projection)
                    self.assertNotIn('63,27',projection)
                self.assertIn('Private market',d['revealed'])
                self.assertEqual((d['balance'],d['count']),(93673,1))

    def test_lock_cover_hides_financial_context(self):
        d=browser(SETUP+"setupSpace('fresh');"+"""
addExpense('Private market','63.27');home();click('st-open');click('st-page:privacy');click('st-toggle:lock');click('st-lock-now');
const cover=q('.st-lock').textContent,inert=['#scroll','.toolbar','.tabbar'].every(s=>q(s).getAttribute('inert')!==null);
console.log(JSON.stringify({cover,inert,locked:run('ST.lock.locked'),sheet:run('UI.sheet!==null'),balance:balance(),count:run('REC.ledger.length')}));
""")
        self.assertTrue(d['locked'] and d['inert'])
        self.assertFalse(d['sheet'])
        self.assertNotIn('63.27',d['cover'])
        self.assertNotIn('Private market',d['cover'])
        self.assertNotIn('Pocket',d['cover'])
        self.assertEqual((d['balance'],d['count']),(93673,1))
