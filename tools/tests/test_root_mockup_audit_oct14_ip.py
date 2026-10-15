"""Design audit of 2026-10-14, lane iPad and adaptive layout: Node template checks and headless Chrome geometry checks of the fixes."""
import unittest

from test_root_mockup_p1 import ibrowser
from test_root_mockup_signature import chrome_cases


class TransactionsPaneTests(unittest.TestCase):
    # IP-03
    BAND = """const r = (e) => e.getBoundingClientRect(), sc = document.getElementById('scroll');
sc.scrollTop = 500; sc.dispatchEvent(new Event('scroll'));
const edge = document.querySelector('.app > .edge'), tool = [...document.querySelectorAll('.app > .toolbar .tb')], ttl = document.querySelector('.app > .toolbar .ttl');
const shown = ttl && getComputedStyle(ttl).display !== 'none';
return {edgeBottom: Math.round(r(edge).bottom), toolBottom: Math.round(Math.max(...tool.map((e) => r(e).bottom))), title: shown ? {w: ttl.querySelector('b').clientWidth, sw: ttl.querySelector('b').scrollWidth} : null};"""

    def test_the_list_band_covers_the_toolbar_row_and_the_title_is_never_cut(self):
        cases = [(f'profile={p}&screen=transactions&size={s}&lang={l}&frame=1', '', self.BAND)
                 for p in ('ipad11l', 'ipad13l') for s in ('L', 'xxL') for l in ('en', 'ru')]
        for case, data in zip(cases, chrome_cases(cases)):
            with self.subTest(case=case[0]):
                self.assertGreaterEqual(data['edgeBottom'], data['toolBottom'], data)  # rows never show through the toolbar row
                if data['title']:
                    self.assertLessEqual(data['title']['sw'], data['title']['w'], data)  # a title that stays is whole, never "Trans..."

    # IP-04
    def test_a_regular_width_transactions_screen_opens_on_the_newest_record(self):
        data = ibrowser("""
prof('ipad11l', 'transactions');
const first = q('#scroll .row-main[data-action^="record:"]').dataset.action;
const out = {first, page: run('UI.page'), auto: run('UI.ipdAuto'), detail: q('.ipd-detail').textContent, current: qa('#scroll [aria-current="true"]').map((x) => x.dataset.action), menu: !!q('.ipd-dtool [data-action="record-menu"]'), empty: !!q('.ipd-empty')};
click('record-menu'); out.menuItems = qa('.menu [data-action]').map((x) => x.dataset.action).length;
console.log(JSON.stringify(out));
""")
        self.assertEqual(data['page'], data['first'], data)
        self.assertEqual(data['current'], [data['first']], data)
        self.assertFalse(data['empty'], data)
        self.assertNotIn('Select a record', data['detail'])
        self.assertTrue(data['menu'] and data['menuItems'] > 3, data)  # the commands of the detail pane work on the default record

    def test_the_default_record_is_not_a_pushed_page_and_leaves_with_the_layout(self):
        data = ibrowser("""
prof('ipad11l', 'transactions');
const auto = run('UI.page');
run("S.profile = 'ipadsplit'; render()");
const split = {page: run('UI.page'), pushed: !!q('[data-action="page-back"]'), rows: qa('#scroll .row-main').length > 5};
run("S.profile = 'ipad11l'; render()"); const back = run('UI.page');
click('ipd-go:overview'); click('ipd-go:transactions'); const again = run('UI.page');
click('record:coffee'); const explicit = {page: run('UI.page'), auto: run('UI.ipdAuto')};
run("S.profile = 'ipadsplit'; render()"); const keptPushed = run('UI.page');
console.log(JSON.stringify({auto, split, back, again, explicit, keptPushed}));
""")
        self.assertTrue(data['auto'].startswith('record:'), data)
        self.assertEqual(data['split']['page'], None, data)  # the compact window shows the list
        self.assertFalse(data['split']['pushed'], data)
        self.assertEqual(data['back'], data['auto'], data)
        self.assertEqual(data['again'], data['auto'], data)
        self.assertEqual(data['explicit'], {'page': 'record:coffee', 'auto': None}, data)
        self.assertEqual(data['keptPushed'], 'record:coffee', data)  # a chosen record stays

    def test_no_default_record_in_select_mode_or_hidden_mode(self):
        data = ibrowser("""
prof('ipad11l', 'transactions');
click('more'); click('rec-select-start'); const select = {page: run('UI.page'), empty: !!q('.ipd-empty')};
prof('ipad11l', 'transactions'); run('hiddenAmounts = true; UI.page = null; render()');
const hidden = {page: run('UI.page'), text: q('.ipd-detail').textContent};
console.log(JSON.stringify({select, hidden}));
""")
        self.assertEqual(data['select'], {'page': None, 'empty': True}, data)
        self.assertIsNone(data['hidden']['page'], data)
        self.assertIn('Amounts are hidden', data['hidden']['text'])


if __name__ == '__main__':
    unittest.main()
