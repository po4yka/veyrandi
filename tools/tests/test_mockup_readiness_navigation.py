"""Destination navigation regressions through rendered mockup controls."""
import unittest
from test_root_mockup_p1 import browser


class DestinationNavigationTests(unittest.TestCase):
    def test_phone_and_ipad_keep_each_destination_page_and_back_route(self):
        for profile in ('large', 'ipad13l'):
            with self.subTest(profile=profile):
                data = browser("""
run("S.profile = '%s'; S.screen = 'transactions'; render()");
const go = id => { const el = q('[data-action="ipd-go:' + id + '"]') || q('[data-go="' + id + '"]'); if (!el) throw Error(id); el.click(); };
click('record:supermarket');
const original = run('UI.page');
go('overview'); const root = run('UI.page');
go('transactions'); const restored = run('UI.page');
run("S.profile = 'large'; render()"); click('page-back'); const back = run('UI.page');
click('record:supermarket'); go('capital');
click('account-page:Everyday'); const capital = run('UI.page');
go('transactions'); const selected = run('UI.page');
go('capital'); const capitalRestored = run('UI.page');
console.log(JSON.stringify({original,root,restored,back,capital,selected,capitalRestored}));
""" % profile)
                self.assertEqual(data['restored'], data['original'])
                self.assertIsNone(data['root'])
                self.assertIsNone(data['back'])
                self.assertEqual(data['selected'], 'record:supermarket')
                self.assertEqual(data['capitalRestored'], data['capital'])

    def test_deleted_selection_and_space_switch_do_not_restore_old_detail(self):
        data = browser("""
page.run("stSetSpaces('persisted'); render()"); /* the test uses the persisted-space fixture (review scenario) */
run("S.screen = 'transactions'; render()"); click('record:supermarket');
q('[data-go="overview"]').click();
run("TRASHED.add('supermarket'); rederive()");
q('[data-go="transactions"]').click(); const deleted = run('UI.page');
click('record:video'); q('[data-go="overview"]').click();
run("ACTION_HANDLERS['st-switch']('home')");
q('[data-go="transactions"]').click(); const switched = run('UI.page');
console.log(JSON.stringify({deleted, switched}));
""")
        self.assertIsNone(data['deleted'])
        self.assertIsNone(data['switched'])
