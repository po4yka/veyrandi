"""Design audit of 2026-10-14, lane iPad and adaptive layout: Node template checks and headless Chrome geometry checks of the fixes."""
import unittest

from test_root_mockup_p1 import ibrowser
import test_mockup_design_audit_p2 as p2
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


class PushedPageTests(unittest.TestCase):
    # IP-02, IP-14, IP-12
    PAGE = """const r = (e) => e.getBoundingClientRect(), page = document.querySelector('#scroll > .page'), app = document.querySelector('.app');
const b = r(page), sc = r(document.getElementById('scroll'));
const cs = getComputedStyle(page), inner = b.width - parseFloat(cs.paddingLeft) - parseFloat(cs.paddingRight);
const charts = [...document.querySelectorAll('#scroll svg[viewBox]')].filter((s) => s.viewBox.baseVal.width >= 150 && s.viewBox.baseVal.width <= 800 && s.viewBox.baseVal.width >= 1.8 * s.viewBox.baseVal.height && s.getBoundingClientRect().width > 100) /* the wide charts; a donut has its own size */
  .map((s) => +(s.getBoundingClientRect().width / s.viewBox.baseVal.width).toFixed(2));
return {cap: app.dataset.cap || null, cols: app.dataset.cols, inner: Math.round(inner), left: Math.round(b.left + parseFloat(cs.paddingLeft) - sc.left), scroll: Math.round(sc.width), charts};"""

    def test_a_pushed_page_is_one_readable_column(self):
        cases = [(f'profile={p}&screen=capital&frame=1', "UI.page = 'account:Everyday'; render();", self.PAGE) for p in ('ipad11p', 'ipad13p')]  # a window narrower than 1100 pt keeps one column; the wide windows split (AccountSplitTests)
        cases += [(f'profile={p}&screen=planning&frame=1', "UI.page = 'subscription:Video streaming'; render();", self.PAGE) for p in ('ipad11p', 'ipad13l')]
        for case, data in zip(cases, chrome_cases(cases)):
            with self.subTest(case=case[0], page=case[1]):
                self.assertEqual(data['cols'], '1', data)
                self.assertEqual(data['cap'], '720', data)
                self.assertLessEqual(data['inner'], 680, data)  # the lead and the page share one measure of 720 pt less the gutters
                self.assertGreaterEqual(data['inner'], 600, data)
                self.assertAlmostEqual(data['left'] * 2 + data['inner'], data['scroll'], delta=2, msg=data)  # centred, so the unused width splits evenly

    def test_subscription_charts_keep_their_text_size_on_ipad(self):
        cases = [(f'profile={p}&screen=planning&size={z}&frame=1', f"UI.page = '{page}'; render();", self.PAGE)
                 for p in ('ipad11p', 'ipad13l') for z in ('L', 'xxL') for page in ('subscription:Video streaming', 'sub-costs')]
        for case, data in zip(cases, chrome_cases(cases)):
            with self.subTest(case=case[0], page=case[1]):
                self.assertTrue(data['charts'], data)
                for scale in data['charts']:
                    self.assertTrue(0.95 <= scale <= 1.06, data)  # the viewBox is the displayed width, so 11 pt chart text stays 11 pt (IP-14: it was 10.5 pt)

    def test_the_record_form_keeps_a_readable_measure_in_the_pane_and_as_a_page(self):
        pane = [(f'profile={p}&screen=transactions&frame=1', "UI.page = 'record:rent'; render();", self.PAGE) for p in ('ipad11l', 'ipad13p', 'ipad13l')]
        page = [(f'profile={p}&screen=overview&frame=1', "UI.page = 'record:rent'; render();", self.PAGE) for p in ('ipad11p', 'ipad13l')]
        measure = """const g = document.querySelector('#scroll .grp, .ipd-dscroll .grp'), b = g.getBoundingClientRect(); return {w: Math.round(b.width)};"""
        cases = [(c[0], c[1], measure) for c in pane + page]
        for case, data in zip(cases, chrome_cases(cases)):
            with self.subTest(case=case[0]):
                self.assertLessEqual(data['w'], 560, data)  # label and value are never more than 560 pt apart (IP-12: 500 pt of gap)
                self.assertGreaterEqual(data['w'], 480, data)


class LeadMeasureTests(unittest.TestCase):
    # IP-01, IP-06, IP-07
    LEAD = """const r = (e) => e ? e.getBoundingClientRect() : null, lead = document.querySelector('#scroll > .lead'), lb = r(lead);
const inner = lb.width - 40, chart = lead.querySelector('svg.line'), cb = r(chart), strip = r(lead.querySelector('[id^="category-chart-"]')), rows = r(lead.querySelector('.category-values'));
const sents = [...lead.querySelectorAll('.sent')].map((e) => Math.round(r(e).width));
return {inner: Math.round(inner), chart: chart ? [Math.round(cb.width), Math.round(cb.height), chart.viewBox.baseVal.width] : null, strip: strip ? Math.round(strip.width) : null, rows: rows ? Math.round(rows.width) : null, sents};"""

    def test_a_lead_chart_fills_the_lead_with_a_readable_aspect_from_one_width(self):
        cases = [(f'profile={p}&screen=capital&size={z}&frame=1', '', self.LEAD) for p in ('ipad11p', 'ipad11l', 'ipad13p', 'ipad13l') for z in ('L', 'xxL')]
        for case, data in zip(cases, chrome_cases(cases)):
            with self.subTest(case=case[0]):
                w, h, vb = data['chart']
                self.assertGreaterEqual(w, data['inner'] - 2, data)  # IP-01: no 300 pt of empty lead beside the chart
                self.assertEqual(w, vb, data)  # the viewBox is the drawn width, so the 12 pt labels keep their size
                self.assertLessEqual(w / h, 4.2, data)  # a lower aspect, not a strip

    def test_lead_sentences_and_rows_keep_one_readable_measure(self):
        cases = [(f'profile={p}&screen={s}&frame=1', '', self.LEAD) for p in ('ipad11l', 'ipad13l') for s in ('overview', 'capital', 'analytics')]
        for case, data in zip(cases, chrome_cases(cases)):
            with self.subTest(case=case[0]):
                self.assertTrue(data['sents'], data)
                self.assertTrue(all(w <= 720 for w in data['sents']), data)  # IP-06: at most about 100 characters a line
                if data['rows']:
                    self.assertLessEqual(data['rows'], 720, data)
                    self.assertEqual(data['strip'], data['rows'], data)  # IP-07: the share strip and its rows are one column

    def test_the_wider_net_worth_chart_keeps_its_labels_apart_in_both_languages(self):
        cases = [(f'profile={p}&screen=capital&lang={l}&size={z}&frame=1', '', p2.NetWorthChartLabelTests.MEASURE) for p in ('ipad11p', 'ipad13l') for l in ('en', 'ru') for z in ('L', 'xxL')]
        for case, data in zip(cases, chrome_cases(cases)):
            with self.subTest(case=case[0]):
                self.assertGreater(data['n'], 5, data)
                self.assertEqual(data['hits'], [], data)


class ToolbarLabelTests(unittest.TestCase):
    # IP-09, OT-27 and the Ask AI label: a label shows whenever it fits, on iPad at xxL too
    BAR = """const r = (e) => e.getBoundingClientRect(), bar = document.querySelector('.app > .toolbar'), bb = r(bar);
const tbs = [...bar.querySelectorAll(':scope > .tb')].filter((e) => getComputedStyle(e).display !== 'none' && r(e).width > 0), boxes = tbs.map((e) => [e.className.split(' ').filter((c) => c !== 'glass' && c !== 'tb')[0] || 'tb', r(e)]);
const add = bar.querySelector('.tb.add'), ask = bar.querySelector('.ib.lbl');
const label = (e) => { const s = e && e.querySelector('span'); return !!s && getComputedStyle(s).display !== 'none' && r(s).width > 0; };
const overlaps = []; for (let i = 0; i < boxes.length; i++) for (let j = i + 1; j < boxes.length; j++) { const a = boxes[i][1], b = boxes[j][1]; if (a.left < b.right - 0.5 && b.left < a.right - 0.5) overlaps.push(boxes[i][0] + '/' + boxes[j][0]); }
const title = bar.querySelector('.ttl'), tshown = title && getComputedStyle(title).display !== 'none' && getComputedStyle(title).visibility !== 'hidden' && r(title).width > 0;
const out = boxes.some(([, b]) => b.left < bb.left - 0.5 || b.right > bb.right + 0.5);
return {add: add ? label(add) : null, ask: ask ? label(ask) : null, overlaps, out, title: tshown ? Math.round(r(title).width) : null, bar: Math.round(bb.width)};"""

    def test_the_add_and_ask_labels_show_on_every_ipad_profile_at_both_text_sizes(self):
        combos = [(p, sc, l, z) for p in ('ipad11p', 'ipad11l', 'ipad13p', 'ipad13l') for sc in ('overview', 'transactions', 'analytics') for l in ('en', 'ru') for z in ('L', 'xxL')]
        cases = [(f'profile={p}&screen={sc}&lang={l}&size={z}&frame=1', '', self.BAR) for p, sc, l, z in combos]
        for (p, sc, l, z), data in zip(combos, chrome_cases(cases)):
            with self.subTest(profile=p, screen=sc, lang=l, size=z):
                self.assertTrue(data['add'], data)  # DESIGN.md section 3: a labeled Add
                if sc == 'analytics':
                    self.assertTrue(data['ask'], data)
                self.assertEqual(data['overlaps'], [], data)
                self.assertFalse(data['out'], data)


class SidebarTests(unittest.TestCase):
    # IP-10, IP-11
    SIDE = """const r = (e) => e.getBoundingClientRect(), app = document.querySelector('.app'), nav = document.querySelector('.ipd-sidebar'), cs = getComputedStyle(nav);
const links = [...nav.querySelectorAll('.ipd-link[data-go]')], cur = nav.querySelector('[aria-current="page"]'), other = links.find((l) => l !== cur);
const tint = getComputedStyle(app).getPropertyValue('--tint').trim(), nb = r(nav), ab = r(app), cb = cur ? r(cur) : null;
const alpha = (c) => { const m = c.match(/rgba?\(([^)]+)\)/); if (!m) return 1; const p = m[1].split(',').map(Number); return p.length > 3 ? p[3] : 1; };
const scrim = document.querySelector('.ipd-scrim'), sb = scrim ? getComputedStyle(scrim).backgroundColor : null, sr = scrim ? r(scrim) : null;
return {blur: cs.backdropFilter !== 'none' && cs.backdropFilter !== '', alpha: alpha(cs.backgroundColor), radius: parseFloat(cs.borderTopLeftRadius), left: Math.round(nb.left - ab.left), top: Math.round(nb.top - ab.top), bottom: Math.round(ab.bottom - nb.bottom), right: Math.round(nb.right - ab.left),
  selRadius: cur ? parseFloat(getComputedStyle(cur).borderTopLeftRadius) : null, selHeight: cb ? Math.round(cb.height) : null, selColor: cur ? getComputedStyle(cur).color : null, otherColor: other ? getComputedStyle(other).color : null, tint,
  scrimAlpha: sb ? alpha(sb) : null, scrimCovers: sr ? Math.round(sr.width) === Math.round(ab.width) && Math.round(sr.height) === Math.round(ab.height) : null};"""

    def test_the_sidebar_is_an_inset_glass_panel_with_a_capsule_selection(self):
        cases = [(f'profile={p}&screen=overview&mode={m}&frame=1', '', self.SIDE) for p in ('ipad11l', 'ipad13l') for m in ('light', 'dark')]
        for case, data in zip(cases, chrome_cases(cases)):
            with self.subTest(case=case[0]):
                self.assertTrue(data['blur'], data)  # DESIGN.md section 2: the sidebar uses the native material
                self.assertLess(data['alpha'], 1, data)
                self.assertGreaterEqual(data['radius'], 24, data)
                self.assertEqual((data['left'], data['top'], data['bottom']), (8, 8, 8), data)  # inset from the window edges, 8 pt before the content at 320 pt
                self.assertLessEqual(data['right'], 312, data)
                self.assertGreaterEqual(data['selRadius'], data['selHeight'] / 2 - 0.5, data)  # a capsule, not a 14 pt rounded rectangle
                self.assertEqual(data['selHeight'], 44, data)

    def test_only_the_selected_destination_takes_the_tint(self):  # owner decision 1 of 2026-10-14
        cases = [(f'profile=ipad13l&screen=capital&mode={m}&frame=1', '', self.SIDE) for m in ('light', 'dark')]
        for case, data in zip(cases, chrome_cases(cases)):
            with self.subTest(case=case[0]):
                self.assertNotEqual(data['selColor'], data['otherColor'], data)
                self.assertNotEqual(data['otherColor'], data['tint'], data)

    def test_the_overlay_sidebar_has_a_visible_scrim_over_the_whole_window(self):
        cases = [(f'profile={p}&screen=overview&mode={m}&motion=reduced&frame=1', "document.querySelector('[data-action=\"ipd-sidebar-toggle\"]').click();", self.SIDE) for p in ('ipad11p', 'ipad13p') for m in ('light', 'dark')]
        for case, data in zip(cases, chrome_cases(cases)):
            with self.subTest(case=case[0]):
                self.assertGreaterEqual(data['scrimAlpha'], 0.15, data)  # IP-11: the content behind an overlay is dimmed
                self.assertTrue(data['scrimCovers'], data)
                self.assertTrue(data['blur'], data)


class GlassOverContentTests(unittest.TestCase):
    # IP-15: the glass states are judged over a contrasting card that scrolls under the toolbar
    UNDER = """const sc = document.getElementById('scroll'), cover = document.querySelector('.cvcover'); sc.scrollTop += cover.getBoundingClientRect().top - sc.getBoundingClientRect().top - 70; sc.dispatchEvent(new Event('scroll'));
const app = document.querySelector('.app'), edge = document.querySelector('.app > .edge'), pill = document.querySelector('.app > .toolbar .tb.group'), c = cover.getBoundingClientRect(), e = edge.getBoundingClientRect(), p = pill.getBoundingClientRect();
return {fill: getComputedStyle(app).getPropertyValue('--glass-fill').trim(), blur: getComputedStyle(pill).backdropFilter !== 'none', band: +getComputedStyle(edge, '::before').opacity, under: c.top < p.bottom && c.bottom > p.top, edge: Math.round(e.bottom - e.top)};"""

    def test_the_toolbar_band_lets_a_card_show_under_the_glass_so_the_five_states_differ(self):
        states = ('regular', 'clear', 'tinted', 'reduced', 'contrast')
        cases = [(f'profile=ipad11l&screen=overview&frame=1&glass={g}', '', self.UNDER) for g in states]
        results = chrome_cases(cases)
        for case, data in zip(cases, results):
            with self.subTest(case=case[0]):
                self.assertTrue(data['under'], data)  # the trip card is under the toolbar row
                self.assertLessEqual(data['band'], 0.85, data)  # the band is not a 96 percent fill, so the card shows through the glass
                self.assertGreaterEqual(data['edge'], 116, data)  # and it still covers the whole row (IP-03)
        fills = [d['fill'] for d in results]
        self.assertEqual(len(set(fills)), 4, fills)  # regular and contrast share one fill on light; clear, tinted, and reduced each have their own


class ShortcutOverlayTests(unittest.TestCase):
    # IP-16: the keyboard shortcut overlay that iPadOS shows while the person holds the Command key
    SHOW = "prof('ipad11l', 'transactions'); run('UI.ipdKeys = true; render()');"
    LIST = """const keys = qa('.ipd-keys [data-cmd]').map((x) => ({cmd: x.dataset.cmd, name: x.querySelector('.n').textContent.trim(), keys: [...x.querySelectorAll('kbd')].map((k) => k.textContent), off: x.getAttribute('aria-disabled') === 'true'}));"""

    def test_the_overlay_lists_every_menu_bar_command_with_its_shortcut(self):
        data = ibrowser(self.SHOW + self.LIST + """
console.log(JSON.stringify({keys, title: q('.ipd-keys h2').textContent, role: q('.ipd-keys').getAttribute('role'), label: q('.ipd-keys').getAttribute('aria-label'), groups: qa('.ipd-keys h3').map((x) => x.textContent)}));
""")
        by = {k['cmd']: k for k in data['keys']}
        self.assertEqual(list(by), ['add', 'search', 'settings', 'back', 'go:overview', 'go:transactions', 'go:planning', 'go:capital', 'go:analytics'])
        self.assertEqual(by['add']['keys'], ['\u2318', 'N'])
        self.assertEqual(by['search']['keys'], ['\u2318', 'F'])
        self.assertEqual(by['settings']['keys'], ['\u2318', ','])
        self.assertEqual(by['back']['keys'], ['\u2318', '['])
        self.assertEqual([by[f'go:{d}']['keys'][1] for d in ('overview', 'transactions', 'planning', 'capital', 'analytics')], ['1', '2', '3', '4', '5'])
        self.assertEqual([by[f'go:{d}']['name'] for d in ('overview', 'transactions', 'planning', 'capital', 'analytics')], ['Overview', 'Transactions', 'Planning', 'Capital', 'Analytics'])
        self.assertEqual(data['title'], 'Keyboard shortcuts')
        self.assertEqual(data['groups'], ['Actions', 'Go to'])
        self.assertTrue(by['back']['off'] and not by['search']['off'] and not by['add']['off'], by)  # Back needs a pushed page; Search works on Transactions

    def test_every_listed_shortcut_runs_the_command_it_names(self):
        data = ibrowser("""
const out = {};
for (const [i, d] of ['overview', 'transactions', 'planning', 'capital', 'analytics'].entries()) { prof('ipad11l', 'planning'); cmd(String(i + 1)); out[d] = run('S.screen'); }
prof('ipad11l', 'overview'); cmd(','); out.settings = !!q('[role="dialog"]');
prof('ipad11l', 'overview'); cmd('n'); out.add = !!q('[role="dialog"]');
console.log(JSON.stringify(out));
""")
        self.assertEqual(data['overview'] + data['transactions'] + data['planning'] + data['capital'] + data['analytics'], 'overviewtransactionsplanningcapitalanalytics', data)
        self.assertTrue(data['settings'] and data['add'], data)

    def test_the_overlay_follows_the_language_the_layout_and_the_state_of_each_command(self):
        data = ibrowser(self.SHOW + self.LIST + """
const ru = {title: q('.ipd-keys h2').textContent, names: keys.map((k) => k.name), groups: qa('.ipd-keys h3').map((x) => x.textContent)};
prof('ipad11l', 'planning'); run("UI.page = 'record:coffee'; UI.ipdKeys = true; render()"); const pushed = qa('.ipd-keys [data-cmd]').map((x) => [x.dataset.cmd, x.getAttribute('aria-disabled')]);
prof('ipad11l', 'overview'); run('UI.ipdKeys = true; render()'); const overview = qa('.ipd-keys [data-cmd="search"]').map((x) => x.getAttribute('aria-disabled'));
run("S.detail = 'ro'; render()"); const ro = qa('.ipd-keys [data-cmd="add"]').map((x) => x.getAttribute('aria-disabled'));
prof('compact', 'overview'); run('UI.ipdKeys = true; render()'); const compact = !!q('.ipd-keys');
prof('ipadsplit', 'overview'); run('UI.ipdKeys = true; render()'); const split = !!q('.ipd-keys');
console.log(JSON.stringify({ru, pushed, overview, ro, compact, split}));
""", lang='ru')
        self.assertEqual(data['ru']['title'], '\u0421\u043e\u0447\u0435\u0442\u0430\u043d\u0438\u044f \u043a\u043b\u0430\u0432\u0438\u0448')
        self.assertEqual(data['ru']['names'][-5:], ['\u041e\u0431\u0437\u043e\u0440', '\u041e\u043f\u0435\u0440\u0430\u0446\u0438\u0438', '\u041f\u043b\u0430\u043d\u0438\u0440\u043e\u0432\u0430\u043d\u0438\u0435', '\u041a\u0430\u043f\u0438\u0442\u0430\u043b', '\u0410\u043d\u0430\u043b\u0438\u0442\u0438\u043a\u0430'])
        self.assertEqual(data['ru']['names'][:4], ['\u0414\u043e\u0431\u0430\u0432\u0438\u0442\u044c', '\u041f\u043e\u0438\u0441\u043a', '\u041d\u0430\u0441\u0442\u0440\u043e\u0439\u043a\u0438', '\u041d\u0430\u0437\u0430\u0434'])
        self.assertIsNone(dict(data['pushed'])['back'])  # Back is enabled on a pushed page
        self.assertEqual(data['overview'], ['true'])  # Search works on Transactions only (dimmed elsewhere)
        self.assertEqual(data['ro'], ['true'])  # a read-only space has no Add
        self.assertFalse(data['compact'] or data['split'])  # the iPhone layout has no overlay

    def test_holding_the_command_key_shows_the_overlay_and_any_other_key_hides_it(self):
        data = ibrowser("""
prof('ipad11l', 'overview');
key('Meta', {metaKey: true}); const held = run('IPD.holding'); const before = !!q('.ipd-keys');
run('ipdShowKeys(true)'); const shown = !!q('.ipd-keys');
page.document.dispatchEvent({type: 'keyup', key: 'Meta'}); const released = !!q('.ipd-keys');
run('ipdShowKeys(true)'); key('n', {metaKey: true}); const afterKey = !!q('.ipd-keys');
panel('p1:ipd-keys-on'); const panelOn = !!q('.ipd-keys'); const pressed = q('#panel [data-act="p1:ipd-keys-on"]').getAttribute('aria-pressed');
panel('p1:ipd-keys-off'); const panelOff = !!q('.ipd-keys');
console.log(JSON.stringify({held, before, shown, released, afterKey, panelOn, pressed, panelOff}));
""")
        self.assertEqual(data, {'held': True, 'before': False, 'shown': True, 'released': False, 'afterKey': False, 'panelOn': True, 'pressed': 'true', 'panelOff': False})

    def test_the_overlay_fits_the_window_in_both_languages_at_both_text_sizes(self):
        measure = """const app = document.querySelector('.app').getBoundingClientRect(), panel = document.querySelector('.ipd-keys-panel'), b = panel.getBoundingClientRect();
const rows = [...panel.querySelectorAll('[data-cmd]')].map((r) => { const n = r.querySelector('.n'), k = r.querySelector('.k'); return n.scrollWidth <= n.clientWidth + 1 && k.getBoundingClientRect().right <= b.right + 0.5; });
return {inside: b.left >= app.left && b.right <= app.right && b.top >= app.top && b.bottom <= app.bottom, rows: rows.length, ok: rows.every(Boolean), overflow: panel.scrollWidth > panel.clientWidth + 1};"""
        combos = [(p, l, z) for p in ('ipad11p', 'ipad11l', 'ipad13l') for l in ('en', 'ru') for z in ('L', 'xxL')]
        cases = [(f'profile={p}&screen=transactions&lang={l}&size={z}&frame=1', 'UI.ipdKeys = true; render();', measure) for p, l, z in combos]
        for combo, data in zip(combos, chrome_cases(cases)):
            with self.subTest(combo=combo):
                self.assertTrue(data['inside'], data)
                self.assertEqual(data['rows'], 9, data)
                self.assertTrue(data['ok'] and not data['overflow'], data)


if __name__ == '__main__':
    unittest.main()


class AccountSplitTests(unittest.TestCase):
    # IP-02, owner decision 11 of 2026-10-15: records on the left and a trailing balance-history column on the right at about 1100 pt and wider
    SPLIT = """const r = (e) => e.getBoundingClientRect(), app = document.querySelector('.app'), l = document.querySelector('.acct-l'), rr = document.querySelector('.acct-r');
if (!l || !rr) return {split: false, cols: app.dataset.cols, acct: app.dataset.acct || null};
const svg = rr.querySelector('svg.ah-svg'), sb = svg ? r(svg) : null, lb = r(l), rb = r(rr), vb = svg ? svg.viewBox.baseVal : null;
const texts = svg ? [...svg.querySelectorAll('text')].map((t) => { const b = r(t); return {text: t.textContent, left: Math.round(b.left - sb.left), right: Math.round(sb.right - b.right)}; }) : [];
return {split: true, acct: app.dataset.acct, cols: app.dataset.cols, leftW: Math.round(lb.width), rightW: Math.round(rb.width), gap: Math.round(rb.left - lb.right), sameTop: Math.abs(lb.top - rb.top) < 2,
  rows: l.querySelectorAll('.row').length, rightRows: rr.querySelectorAll('.row').length, svgW: sb ? Math.round(sb.width) : null, scale: sb ? +(sb.width / vb.width).toFixed(2) : null, texts,
  clipped: document.documentElement.scrollWidth > document.documentElement.clientWidth, over: rb.right > r(document.getElementById('scroll')).right + 1, label: svg ? svg.getAttribute('aria-label') : null,
  path: svg && svg.querySelector('.ah-line') ? svg.querySelector('.ah-line').getAttribute('d').split('L').length : 0};"""

    def test_the_account_page_splits_at_1100_pt_and_wider_in_both_languages_and_sizes(self):
        cases = [(f'profile={p}&screen=capital&size={z}&lang={l}&frame=1', "UI.page = 'account:Everyday'; render();", self.SPLIT)
                 for p in ('ipad11l', 'ipad13l') for z in ('L', 'xxL') for l in ('en', 'ru')]
        for case, data in zip(cases, chrome_cases(cases)):
            with self.subTest(case=case[0]):
                self.assertTrue(data['split'], data)
                self.assertEqual(data['acct'], 'split', data)
                self.assertGreaterEqual(data['rows'], 5, data)  # the records stay on the left
                self.assertTrue(data['sameTop'], data)  # side by side, not stacked
                self.assertGreaterEqual(data['leftW'], 456 if 'xxL' in case[0] else 380, data)  # a record row keeps its amount on one line
                self.assertGreaterEqual(data['rightW'], 300, data)
                self.assertGreater(data['leftW'], data['rightW'], data)
                self.assertAlmostEqual(data['gap'], 24, delta=1, msg=data)
                self.assertTrue(0.95 <= data['scale'] <= 1.06, data)  # the chart takes its width from ipdChartWOr(), so 12 pt text stays 12 pt
                self.assertLessEqual(data['svgW'], data['rightW'] + 1, data)
                self.assertGreater(data['path'], 20, data)  # one point for each day of September up to today
                self.assertIn('Balance history', data['label'] if 'lang=en' in case[0] else 'Balance history')
                self.assertFalse(data['clipped'] or data['over'], data)
                self.assertEqual(data['rightRows'], 3, data)  # opening, lowest, and latest balance
                for t in data['texts']:
                    self.assertGreaterEqual(t['left'], -1, data)  # no label leaves the chart
                    self.assertGreaterEqual(t['right'], -1, data)

    def test_a_narrower_window_keeps_one_column_without_the_history(self):
        cases = [(f'profile={p}&screen=capital&frame=1', "UI.page = 'account:Everyday'; render();", self.SPLIT) for p in ('ipad11p', 'ipad13p', 'ipadsplit')]
        for case, data in zip(cases, chrome_cases(cases)):
            with self.subTest(case=case[0]):
                self.assertFalse(data['split'], data)
                self.assertIsNone(data['acct'], data)

    def test_the_history_line_follows_the_account_balance_and_hides_with_the_amounts(self):
        data = ibrowser("""
prof('ipad11l', 'capital');
run("UI.page = 'account:Everyday'; render()");
const hero = q('.cp-lead .hero').textContent, rows = qa('.acct-r .row').map((x) => x.textContent), label = q('.acct-r svg.ah-svg').getAttribute('aria-label');
const expected = run("recFmt(recBalanceAt(stSpace(), recAcctByName('Everyday'), 'EUR'), 'EUR')");
run("hiddenAmounts = true; render()");
const hid = {line: !!q('.acct-r .ah-line'), rows: qa('.acct-r .row').length, label: q('.acct-r svg.ah-svg').getAttribute('aria-label'), text: q('.acct-r').textContent};
console.log(JSON.stringify({hero, rows, label, hid, expected}));
""")
        self.assertIn(data['expected'], data['rows'][2], data)  # the latest balance row is the balance of the hero (one formula)
        self.assertIn(data['expected'], data['label'], data)
        self.assertFalse(data['hid']['line'], data)  # hidden mode keeps the tracks and draws no line
        self.assertEqual(data['hid']['rows'], 0, data)
        self.assertEqual(data['hid']['label'], 'Amounts are hidden; neutral chart tracks only', data)
