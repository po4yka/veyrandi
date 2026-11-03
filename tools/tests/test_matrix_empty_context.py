"""Empty owner contexts and first actions through the root mockup event boundary."""
import unittest
from test_root_mockup_p1 import browser
from test_connection_workflows import CN_SETUP

class EmptyContextTests(unittest.TestCase):
    def test_empty_connector_filters_explain_scope_and_reset_to_reachable_sources(self):
        d=browser(CN_SETUP+"""
connections();click('cn-discover');click('cn-filters');type('cn-region','RU');type('cn-type','brokerage');type('cn-dataset','trades');click('close');const empty=screenText(),sources=qa('[data-action^="cn-source:"]').length,reset=!!q('[data-action="cn-reset-filters"]');if(reset)click('cn-reset-filters');console.log(JSON.stringify({empty,sources,reset,restored:qa('[data-action^="cn-source:"]').length,balance:balance(),connections:run('cnStore().connections.length')}));
""")
        self.assertIn('No matching connections',d['empty'])
        self.assertEqual(d['sources'],0)
        self.assertTrue(d['reset'])
        self.assertGreater(d['restored'],0)
        self.assertEqual((d['balance'],d['connections']),(100000,0))

    def test_empty_connector_manual_and_file_alternatives_keep_book_and_no_access(self):
        for action in ('entry:Expense','rec-import-open'):
            with self.subTest(action=action):
                d=browser(CN_SETUP+f"""
connections();click('cn-discover');click('cn-filters');type('cn-region','RU');type('cn-type','brokerage');type('cn-dataset','trades');click('close');const alternative=!!q('[data-action="{action}"]');if(alternative)click('{action}');console.log(JSON.stringify({{alternative,dialog:dialog(),book:run('ST.space'),balance:balance(),connections:run('cnStore().connections.length')}}));
""")
                self.assertTrue(d['alternative'])
                self.assertIn('Pocket',d['dialog'])
                self.assertEqual((d['book'],d['balance'],d['connections']),('personal',100000,0))

    def test_empty_challenge_names_absence_and_new_action_opens_reviewable_form(self):
        d=browser(CN_SETUP+"""
run("S.screen='planning';render()");click('more');click('pd-hub');click('pd-challenges');const empty=screenText(),first=!!q('[data-action="pd-new-challenge"]');if(first)click('pd-new-challenge');console.log(JSON.stringify({empty,first,form:dialog(),balance:balance(),count:run('pdStore().challenges.length')}));
""")
        self.assertIn('No spending challenges yet',d['empty'])
        self.assertTrue(d['first'])
        self.assertIn('Spending challenge',d['form'])
        self.assertIn('Allowance',d['form'])
        self.assertEqual((d['balance'],d['count']),(100000,0))

    def test_nine_empty_life_contexts_offer_their_first_owned_action(self):
        d=browser(CN_SETUP+"""
const result=[];for(const kind of ['goal','debt','position','asset','job','business','list','habit','item']){home();run("S.screen='planning';render()");click('more');click('lf-hub');click('lf-list:'+kind);const empty=screenText(),first=!!q('[data-action="lf-new:'+kind+'"]');if(first)click('lf-new:'+kind);result.push({kind,empty,first,form:dialog()});}console.log(JSON.stringify({result,balance:balance(),ledger:run('REC.ledger.length')}));
""")
        self.assertEqual(len(d['result']),9)
        for item in d['result']:
            self.assertIn('No records yet',item['empty'],item['kind'])
            self.assertTrue(item['first'],item['kind'])
            self.assertNotIn('Review before saving',item['form'],'the scope line holds the space only (simplicity standard)')
        self.assertEqual((d['balance'],d['ledger']),(100000,0))

    def test_hidden_russian_empty_sources_keep_recovery_and_role_does_not_grant_writes(self):
        d=browser(CN_SETUP+"""
connections();click('cn-discover');click('cn-filters');type('cn-region','RU');type('cn-type','brokerage');type('cn-dataset','trades');click('close');run('hiddenAmounts=true;S.detail="ro";render()');console.log(JSON.stringify({text:screenText(),reset:!!q('[data-action="cn-reset-filters"]'),manual:!!q('[data-action="entry:Expense"]'),file:!!q('[data-action="rec-import-open"]'),balance:balance()}));
""",lang='ru')
        self.assertIn('Нет подходящих подключений',d['text'])
        self.assertNotIn('No matching connections',d['text'])
        self.assertTrue(d['reset'])
        self.assertFalse(d['manual'])
        self.assertFalse(d['file'])
        self.assertEqual(d['balance'],100000)

    def test_catalog_recovery_uses_native_rows_and_controls_have_full_size_targets(self):
        import re
        from test_root_mockup_p1 import MOCKUP
        source=MOCKUP.read_text()
        controls=re.search(r'\.cn-catalog-filters select\{([^}]+)\}',source)
        self.assertIsNotNone(controls)
        height=re.search(r'min-height:(\d+)px',controls.group(1))
        self.assertIsNotNone(height)
        self.assertGreaterEqual(int(height.group(1)),44)
        self.assertIn('var(--font-content)',controls.group(1))
        d=browser(CN_SETUP+"""
connections();click('cn-discover');click('cn-filters');type('cn-region','RU');type('cn-type','brokerage');type('cn-dataset','trades');const filters=qa('.cn-catalog-filters select').length;click('close');console.log(JSON.stringify({filters,rows:['cn-reset-filters','rec-import-open','entry:Expense'].map(a=>q('[data-action="'+a+'"]')?.classList.contains('cell')),text:screenText()}));
""",lang='ru')
        self.assertEqual(d['filters'],6)
        self.assertEqual(d['rows'],[True,True,True])
        self.assertNotIn('Brokerage',d['text'])
        self.assertNotIn('Balances',d['text'])
