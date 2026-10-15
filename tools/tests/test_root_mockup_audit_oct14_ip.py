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


class DashboardFlowTests(unittest.TestCase):
    # IP-05, IP-08
    FLOW = """const r = (e) => e.getBoundingClientRect(), page = document.querySelector('#scroll > .page'), strip = page.querySelector('.tiles');
const tiles = [...page.querySelectorAll('.tiles > .tile')].map((e) => { const b = r(e); return [Math.round(b.left), Math.round(b.top), Math.round(b.width)]; });
const blocks = [...page.children].filter((e) => !e.classList.contains('tiles')).map((e) => { const b = r(e); return [(e.querySelector('h2, h3') || e).textContent.trim().slice(0, 14), Math.round(b.left), Math.round(b.top), Math.round(b.width)]; });
return {cols: document.querySelector('.app').dataset.cols, tiles, blocks, strip: Math.round(r(strip).width), page: Math.round(r(page).width), count: page.children.length};"""

    def test_tiles_form_one_strip_and_blocks_flow_row_by_row_in_the_customize_order(self):
        cases = [(f'profile={p}&screen=overview&frame=1', '', self.FLOW) for p in ('ipad11p', 'ipad11l', 'ipad13p', 'ipad13l')]
        for case, data in zip(cases, chrome_cases(cases)):
            with self.subTest(case=case[0]):
                self.assertEqual(data['cols'], '2', data)  # a column is at least 380 pt: 13 inch does not get three narrow ones
                self.assertEqual(len(data['tiles']), 6, data)
                self.assertGreaterEqual(data['strip'], data['page'] - 41, data)  # the strip spans the page, so a tile is never a single narrow column
                rows = {}
                for left, top, width in data['tiles']:
                    rows.setdefault(top, []).append(width)
                self.assertEqual([len(v) for v in rows.values()], [3, 3], data)  # 3 x 2, never fewer tiles per row on the larger screen
                self.assertTrue(all(w >= 180 for v in rows.values() for w in v), data)
                blocks = data['blocks']
                self.assertGreaterEqual(len(blocks), 4, data)
                for before, after in zip(blocks, blocks[1:]):
                    self.assertTrue(after[2] > before[2] + 1 or after[1] > before[1], (before, after))  # the next block is below, or to the right in the same row
                    self.assertGreaterEqual(min(before[3], after[3]), 380, data)
                names = [b[0] for b in blocks]
                self.assertLess(names.index('Accounts'), names.index('Upcoming'), names)
                self.assertEqual(blocks[names.index('Accounts')][2], blocks[names.index('Upcoming')][2], blocks)  # Accounts and Upcoming share a row

    def test_larger_text_keeps_two_columns_on_13_inch_and_one_on_11_inch(self):
        cases = [(f'profile={p}&screen=overview&size=xxL&frame=1', '', self.FLOW) for p in ('ipad11p', 'ipad11l', 'ipad13p', 'ipad13l')]
        for case, data in zip(cases, chrome_cases(cases)):
            with self.subTest(case=case[0]):
                self.assertEqual(data['cols'], '2' if '13' in case[0] else '1', data)
                rows = {t[1] for t in data['tiles']}
                self.assertEqual(len(rows), 6 if '11' in case[0] else 3, data)  # one tile per row on 11 inch; 440 pt or wider, two across, on 13 inch
                self.assertTrue(all(t[2] >= 440 for t in data['tiles']), data)


if __name__ == '__main__':
    unittest.main()
