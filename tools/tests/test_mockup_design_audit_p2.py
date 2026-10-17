"""Regressions for the P2 findings of the 2026-10-12 mockup design audit (shared tokens and root screens)."""
import json
import pathlib
import re
import unittest

from test_mockup_design_audit_p1 import chrome_page
from test_root_mockup_p1 import browser  # noqa: F401  (Node runtime tests below)
from test_root_mockup_signature import chrome_cases

ROOT = pathlib.Path(__file__).resolve().parents[2]
MOCKUPS = ROOT / 'docs/design/mockups'
ARTIFACTS = ['root-screens', 'upcoming-calendar', 'difference-card', 'card-use-cases', 'widgets', 'motion-effects']
TOKENS = json.loads((ROOT / 'docs/design/color-tokens.json').read_text())
TINT = TOKENS['palettes'][TOKENS['defaultPalette']]['tint']


def rgb(hex_value):
    return 'rgb(%d, %d, %d)' % tuple(int(hex_value[i:i + 2], 16) for i in (1, 3, 5))


def label_color(key, mode, computed=True):
    """A system label token of the token source: the base label color at its alpha, as CSS computes it or as the generator writes it."""
    system = TOKENS['system']
    r, g, b = (int(system['labelBase'][mode][i:i + 2], 16) for i in (1, 3, 5))
    alpha = system[key][mode]
    return f'rgba({r}, {g}, {b}, {alpha:g})' if computed else f'rgba({r},{g},{b},{alpha:g})'.replace(',0.', ',.')


def fill_color(mode):
    base, alpha = TOKENS['system']['fill'][mode]
    return 'rgba(%d, %d, %d, %g)' % (*(int(base[i:i + 2], 16) for i in (1, 3, 5)), alpha)


def migrated(name):
    """An artifact whose color tokens tools/color_tokens.py generates. rebuild-color-system task 8 migrates the artifacts one at a time; root-screens is migrated."""
    return '/* color-tokens:begin css' in (MOCKUPS / f'{name}.html').read_text()


def token_block(name, selector):
    css = '\n'.join(re.findall(r'<style[^>]*>(.*?)</style>', (MOCKUPS / f'{name}.html').read_text(), re.S))
    generated = re.search(r'/\* color-tokens:begin css[^*]*\*/(.*?)/\* color-tokens:end css \*/', css, re.S)
    pattern = r'(?:^|\n|\})\s*' + re.escape(selector) + r'\s*\{([^}]*)\}'
    # a generated artifact: the generated rule of the selector first, then the whole stylesheet (for example :root)
    found = (generated and re.search(pattern, generated.group(1))) or re.search(pattern, css)
    body = found.group(1)
    return {k: ' '.join(v.split()) for k, v in re.findall(r'(--[\w-]+)\s*:\s*([^;]+);?', body)}


class SharedTextTokenTests(unittest.TestCase):
    """The generated text tokens equal the token source (rebuild-color-system D2); the lead inks alias them; financial captions use the caption token."""

    def test_every_migrated_artifact_declares_the_token_source_text_tokens(self):
        self.assertTrue(migrated('root-screens'))
        for name in ARTIFACTS:
            if not migrated(name):
                continue  # not migrated yet; its own task 8 step checks it
            for selector, mode in (('.app', 'light'), ('.app.dark', 'dark')):
                with self.subTest(name=name, selector=selector):
                    block = token_block(name, selector)
                    self.assertEqual({k: block.get(k) for k in ('--label2', '--cap')},
                                     {'--label2': label_color('label2Alpha', mode, False), '--cap': label_color('capAlpha', mode, False)})
        text = (MOCKUPS / 'root-screens.html').read_text()
        self.assertIn('--lead-ink2:var(--label2)', text)
        self.assertIn('--lead-cap:var(--cap)', text)

    def test_lead_caption_and_hero_currency_use_the_caption_color_in_every_lead_artifact(self):
        measure = """const out = {};
for (const sel of ['.lead .cap', '.lead .hero .cur']) { const el = document.querySelector(sel); out[sel] = el ? getComputedStyle(el).color : null; }
return out;"""
        cap = label_color('capAlpha', 'light')
        for name, fragment in (('difference-card.html', 'mode=light&pal=slate&lang=en'), ('card-use-cases.html', 'mode=light&pal=slate&lang=en'),
                               ('upcoming-calendar.html', 'mode=light&pal=slate')):
            if not migrated(name[:-5]):
                continue  # not migrated yet
            with self.subTest(name=name):
                colors = chrome_page(name, fragment, measure)
                self.assertEqual(colors, {'.lead .cap': cap, '.lead .hero .cur': cap})
        root = chrome_cases([('screen=planning&mode=light&pal=slate', '', measure)])[0]
        self.assertEqual(root, {'.lead .cap': cap, '.lead .hero .cur': cap})


class FeesOliveTests(unittest.TestCase):
    """Fees keeps the value of the token source (rebuild-color-system D5) in every generated artifact."""

    def test_every_migrated_artifact_uses_the_token_source_fees_color(self):
        fees = TOKENS['categories']['fees']
        self.assertTrue(migrated('root-screens'))
        for name in ARTIFACTS:
            if not migrated(name):
                continue  # not migrated yet; only the generated artifacts are checked
            with self.subTest(name=name):
                self.assertEqual(token_block(name, '.app')['--c-fees'], fees['light'])
                self.assertEqual(token_block(name, '.app.dark')['--c-fees'], fees['dark'])
        for path in [*(MOCKUPS / f'{n}.html' for n in ARTIFACTS), ROOT / 'docs/design/index.html']:
            self.assertNotRegex(path.read_text(), r'(?i)#02828F|#02D2E1', path.name)

    def test_token_matrix_reports_no_fees_separation_warning(self):
        # The 2026-10-12 decision moved Fees away from status colors and the palette tint. The OKLab
        # separation rule (rebuild-color-system) replaces the hue rule for that check. The old category set
        # also has Eating out and Fees color-blindness and hue-gap findings; rebuild-color-system task 8
        # replaces that set.
        import subprocess
        result = subprocess.run(['python3', str(ROOT / '.agents/skills/ios-html-mockup/scripts/token-matrix.py'), str(MOCKUPS / 'root-screens.html'), '--fail-only'],
                                capture_output=True, text=True, timeout=60)
        self.assertIn('Veyrandi token matrix:', result.stdout)
        self.assertNotIn('separation --c-fees vs', result.stdout)



class IconTileCollisionTests(unittest.TestCase):
    """R1: the dashboard tile rule (.tile) must not reach the 40 pt icon tiles (.g.tile)."""

    MEASURE = """return [...document.querySelectorAll('.g.tile')].slice(0, 40).map((t) => {
  const svg = t.querySelector('svg'), r = svg ? svg.getBoundingClientRect() : null, cs = getComputedStyle(t);
  return {w: r && Math.round(r.width), h: r && Math.round(r.height), pad: cs.paddingTop + ' ' + cs.paddingLeft, dir: cs.flexDirection,
    lead: !!t.closest('.lead'), bg: cs.backgroundColor}; });"""

    def test_icon_glyphs_keep_their_square_size_and_identity_tile(self):
        for fragment in ('screen=overview&mode=light&pal=slate', 'screen=analytics&mode=light&pal=slate', 'screen=transactions&mode=dark&pal=slate'):
            with self.subTest(fragment=fragment):
                tiles = chrome_cases([(fragment, '', self.MEASURE)])[0]
                self.assertTrue(tiles, fragment)
                for t in tiles:
                    self.assertEqual((t['pad'], t['dir']), ('0px 0px', 'row'), t)
                    if t['w']:
                        self.assertEqual(t['w'], t['h'], t)
                        self.assertGreaterEqual(t['w'], 16, t)
                    self.assertNotEqual(t['bg'], fill_color('dark' if 'mode=dark' in fragment else 'light'), t)  # not the lead fill of a dashboard tile



class SheetButtonScopeTests(unittest.TestCase):
    """R2: the action-button style of a sheet must not turn list rows or segments into grey cards."""

    MEASURE = """const look = (b) => { const cs = getComputedStyle(b); return cs.backgroundColor + ' ' + cs.borderTopLeftRadius; };
const out = {};
handleAction('filters', document.body);
out.rows = [...document.querySelectorAll('[role="dialog"] .row-main')].map(look);
UI.sheet = null; render(); handleAction('entry:Expense', document.body);
out.segs = [...document.querySelectorAll('[role="dialog"] .seg button:not([aria-pressed="true"])')].map(look);
out.actions = [...document.querySelectorAll('[role="dialog"] .preview-actions button:not([class])')].map(look);
return out;"""

    def test_component_buttons_in_sheets_keep_their_own_look(self):
        # review follow-up: the exclusion must not raise the rule's specificity over component rules such as .rec-tile and .rec-link
        measure = """handleAction('add', document.body);
const tile = document.querySelector('[role="dialog"] .rec-tile'), tcs = getComputedStyle(tile);
const out = {tileH: Math.round(tile.getBoundingClientRect().height), tileR: tcs.borderTopLeftRadius, tileBg: tcs.backgroundColor};
UI.sheet = null; render(); handleAction('entry:Expense', document.body);
const link = document.querySelector('[role="dialog"] .rec-link'); out.link = link ? getComputedStyle(link).backgroundColor : null;
return out;"""
        data = chrome_cases([('screen=overview&mode=light&pal=slate', '', measure)])[0]
        self.assertGreaterEqual(data['tileH'], 96, data)
        self.assertEqual(data['tileR'], '20px', data)
        self.assertNotEqual(data['tileBg'], 'rgba(118, 118, 128, 0.12)', data)
        if data['link'] is not None:
            self.assertEqual(data['link'], 'rgba(0, 0, 0, 0)', data)

    def test_rows_and_unselected_segments_in_sheets_keep_their_own_look(self):
        data = chrome_cases([('screen=transactions&mode=light&pal=slate', '', self.MEASURE)])[0]
        self.assertTrue(data['rows'] and data['segs'], data)
        for look in data['rows'] + data['segs']:
            self.assertFalse(look.startswith('rgba(118, 118, 128, 0.12)'), data)
        for look in data['rows']:
            self.assertFalse(look.endswith(' 14px'), data)



class SegmentedControlTests(unittest.TestCase):
    """R3: visual-system.md: track 32 pt, radius 16, thumb radius 14, label text on the thumb; the hit area stays 44 pt."""

    MEASURE = """const seg = (root) => { const s = root.querySelector('.seg'); if (!s) return null; const r = s.getBoundingClientRect();
  const sel = s.querySelector('button[aria-pressed="true"]'), b = sel.getBoundingClientRect(), cx = b.left + b.width / 2;
  const hit = [b.top + b.height / 2 - 20, b.top + b.height / 2 + 20].map((y) => (document.elementFromPoint(cx, y) || {}).closest?.('button') === sel);
  return {h: Math.round(r.height), radius: getComputedStyle(s).borderTopLeftRadius, color: getComputedStyle(sel).color, hit}; };
const out = {overview: seg(document.querySelector('.lead'))};
handleAction('entry:Expense', document.body);
out.form = seg(document.querySelector('[role="dialog"]'));
return out;"""

    def test_tracks_are_32_pt_with_label_text_and_a_44_pt_hit_area(self):
        data = chrome_cases([('screen=overview&mode=light&pal=slate&size=L', '', self.MEASURE)])[0]
        for name, seg in data.items():
            with self.subTest(name=name):
                self.assertEqual(seg['h'], 32, seg)
                self.assertEqual(seg['radius'], '16px', seg)
                self.assertEqual(seg['color'], 'rgb(0, 0, 0)', seg)
                self.assertEqual(seg['hit'], [True, True], seg)



class ListSectionTests(unittest.TestCase):
    """R4: visual-system.md list section: radius 26 at margin 20, rows 52 (68 for two lines), separate from the page."""

    MEASURE = """const groups = (root) => [...root.querySelectorAll('.grp')].slice(0, 6).map((g) => {
  const cs = getComputedStyle(g), host = getComputedStyle(g.closest('.preview-sheet') || g.closest('.screen, .app'));
  const cells = [...g.querySelectorAll(':scope > .cell')].map((c) => ({h: Math.round(c.getBoundingClientRect().height), two: !!c.querySelector('.k small'),
    bg: getComputedStyle(c).backgroundColor, radius: getComputedStyle(c).borderTopLeftRadius}));
  return {radius: cs.borderTopLeftRadius, bg: cs.backgroundColor, host: host.backgroundColor, cells}; });
const out = {page: groups(document.querySelector('#scroll'))};
handleAction('entry:Expense', document.body); out.form = groups(document.querySelector('[role="dialog"]'));
UI.sheet = null; render(); handleAction('st-open', document.body); out.settings = groups(document.querySelector('[role="dialog"]'));
return out;"""

    def test_sections_use_the_list_metrics_and_cells_keep_the_row_look(self):
        data = chrome_cases([('screen=planning&mode=light&pal=slate&size=L', '', self.MEASURE)])[0]
        self.assertTrue(data['page'] and data['form'] and data['settings'], data)
        for where, groups in data.items():
            for g in groups:
                with self.subTest(where=where):
                    self.assertEqual(g['radius'], '26px', g)
                    self.assertNotEqual(g['bg'], g['host'], g)  # a section is visible on its surface
                    for c in g['cells']:
                        self.assertGreaterEqual(c['h'], 68 if c['two'] else 52, c)
                        self.assertEqual(c['radius'], '0px', c)  # a cell is a row, not an action button
                        self.assertNotEqual(c['bg'], 'rgba(118, 118, 128, 0.12)', c)



class CategoryTileTests(unittest.TestCase):
    """R5: DESIGN.md §9: stickers only on a sentence chip and a trip cover; a category row shows its identity tile."""

    def test_rows_use_flat_tiles_even_in_the_sticker_chip_style(self):
        data = browser("""
run("S.chips = 'sticker'; S.screen = 'planning'; render()");
const planning = qa('#scroll .g.die').length;
run("S.screen = 'analytics'; render()"); const analytics = qa('#scroll .g.die').length;
run("S.screen = 'transactions'; render()"); click('record:supermarket'); const detail = qa('#scroll .g.die').length;
run("UI.page = null; render()"); click('add');
const recent = qa('[role="dialog"] .grp .cell').filter((c) => c.dataset.action && c.dataset.action.startsWith('rec-recent:')).map((c) => !!c.querySelector('.g.tile'));
run("UI.sheet = null; render()"); run("handleAction('filter:Category', document.body)");
const filter = {tiles: qa('[role="dialog"] .g.tile').length, rows: qa('[role="dialog"] [data-action^="set-filter:Category:"]').length};
console.log(JSON.stringify({planning, analytics, detail, recent, filter}));
""")
        self.assertEqual((data['planning'], data['analytics'], data['detail']), (0, 0, 0))
        self.assertTrue(data['recent'] and all(data['recent']), data)
        self.assertGreaterEqual(data['filter']['tiles'], data['filter']['rows'] - 1, data)  # every category value has its tile; "Any" has none
        self.assertGreater(data['filter']['rows'], 2)



class LeadFigureRepetitionTests(unittest.TestCase):
    """R6: DESIGN.md §4 Block content: a block shows its result once. (The Planning hero, Status unit, and chart readout are accepted elements: PL-1 and §5.)"""

    def test_plans_sentence_does_not_repeat_still_to_pay_when_nothing_is_assigned(self):
        data = browser("""
run("S.screen = 'planning'; render()"); run("ACTION_HANDLERS['pln-open']()");
const lead = q('#scroll .lead'), sum = run('plnSummary(plnKey())');
console.log(JSON.stringify({sentence: lead.querySelector('.sent').textContent, unpaid: sum.unpaid, shortage: sum.shortage, still: run('fmt(plnSummary(plnKey()).unpaid / 100)')}));
""")
        if data['shortage'] == data['unpaid']:
            self.assertNotIn(data['still'], data['sentence'], data)
        else:
            self.assertTrue(data['sentence'])



class ChartStatusLabelTests(unittest.TestCase):
    """R7: visual-system.md status rule: the symbol carries the status color; the text stays in the label color."""

    MEASURE = """const svg = document.querySelector('.lead svg.pace'), text = svg.querySelector('text.lbl.delta'), rect = svg.querySelector('rect.ann'), sym = svg.querySelector('.ann-sym');
return {text: getComputedStyle(text).fill, label: text.textContent, rect: getComputedStyle(rect).fill, sym: sym ? getComputedStyle(sym).color : null,
  overlap: sym ? sym.getBoundingClientRect().right > text.getBoundingClientRect().left + 1 : null};"""

    def test_over_limit_readout_has_a_negative_symbol_and_label_color_text(self):
        for mode, ink, neg in (('light', 'rgb(0, 0, 0)', rgb(TOKENS['status']['neg']['light'])), ('dark', 'rgb(255, 255, 255)', rgb(TOKENS['status']['neg']['dark']))):
            with self.subTest(mode=mode):
                data = chrome_cases([(f'screen=planning&mode={mode}&pal=slate', '', self.MEASURE)])[0]
                self.assertIn('187.72', data['label'])  # the callout labels the amount ahead of even pace (DESIGN.md section 5, audit PC-18)
                self.assertEqual(data['text'], ink, data)
                self.assertEqual(data['sym'], neg, data)
                self.assertFalse(data['overlap'], data)
                self.assertNotIn(rgb(TOKENS['status']['neg'][mode])[4:-1], data['rect'])



class TabBarLabelTests(unittest.TestCase):
    """R8: visual-system.md: bar items keep their size at larger text (the Large Content Viewer shows them); a label stays inside its slot."""

    MEASURE = """return [...document.querySelectorAll('.tabbar .tab-item')].map((t) => { const s = t.querySelector('span'), r = s.getBoundingClientRect(), tr = t.getBoundingClientRect();
  return {size: getComputedStyle(t).fontSize, inside: r.left >= tr.left - 0.5 && r.right <= tr.right + 0.5, text: s.textContent}; });"""

    def test_labels_keep_10_pt_and_stay_inside_their_slots(self):
        for fragment in ('screen=overview&size=xxL&lang=ru', 'screen=overview&size=L&lang=ru&profile=compact', 'screen=overview&size=xxL&lang=en&profile=compact'):
            with self.subTest(fragment=fragment):
                tabs = chrome_cases([(fragment, '', self.MEASURE)])[0]
                self.assertEqual(len(tabs), 5)
                for t in tabs:
                    self.assertEqual(t['size'], '10px', t)
                    self.assertTrue(t['inside'], t)



class LocaleLineBreakTests(unittest.TestCase):
    """R9: DESIGN.md §4 Localization: a separator dot does not start a line, a date keeps day and month together; one term per status."""

    def test_liabilities_change_line_glues_the_date_and_the_dot(self):
        for lang in ('en', 'ru'):
            with self.subTest(lang=lang):
                data = browser("""
run("S.screen = 'overview'; render()");
const line = qa('.tile-change').map((x) => x.textContent)[0] || '';
console.log(JSON.stringify({line, over: run("msg('paceOverLabel', { value: '1' })"), status: run('S.lang') === 'ru' ? 'Перерасход' : 'Over'})); /* the Status word of the over state; the taste audit (MA-4) removed the Status figure, so the word is a literal here */
""", lang=lang)
                self.assertRegex(data['line'], r'\d\u00a0\S', data)          # day and month stay together
                self.assertNotRegex(data['line'], r'[^\u00a0]· ', data)          # the dot is glued to the part before it
                self.assertTrue(data['over'].startswith(data['status']), data)  # the chart readout uses the Status word

    def test_tile_titles_hyphenate_instead_of_breaking_inside_a_word(self):
        data = chrome_cases([('screen=overview&lang=ru&profile=compact', '', "const t = document.querySelector('.tile-h'); return {h: getComputedStyle(t).hyphens, wrap: getComputedStyle(t).overflowWrap, lang: t.closest('[lang]').getAttribute('lang')};")])[0]
        self.assertEqual((data['h'], data['lang']), ('auto', 'ru'), data)
        self.assertNotEqual(data['wrap'], 'anywhere', data)



class DetailPagesPushTests(unittest.TestCase):
    """R10 (owner decision 2026-10-12): a block header pushes its detail page; sheets stay for tasks."""

    def test_envelopes_upcoming_and_subscriptions_headers_push_pages_and_back_returns(self):
        data = browser("""
const open = (screen, title) => { run(`S.screen = '${screen}'; UI.page = null; UI.sheet = null; render()`); click('section:' + title); return {page: run('UI.page'), sheet: run('UI.sheet && UI.sheet.key || null'), rows: qa('#scroll .row').length}; };
const out = {envelopes: open('planning', 'Envelopes'), upcoming: open('overview', 'Upcoming'), subs: open('planning', 'Subscriptions')};
out.search = !!q('#scroll #sub-list-q'); out.add = !!q('#scroll [data-action="sub-add"]');
const sub = q('#scroll [data-action^="subscription:"]'); sub.click(); out.detail = run('UI.page');
click('page-close'); out.back = run('UI.page');
click('page-close'); out.root = run('UI.page');
run("S.screen = 'transactions'; UI.sheet = null; render()"); click('filters'); out.filters = {page: run('UI.page'), sheet: run('UI.sheet && UI.sheet.title ? 1 : 0')};
console.log(JSON.stringify(out));
""")
        self.assertEqual(data['envelopes']['page'], 'section:Envelopes', data)
        self.assertIsNone(data['envelopes']['sheet'])
        self.assertGreater(data['envelopes']['rows'], 2)
        self.assertEqual(data['upcoming']['page'], 'section:Upcoming', data)
        self.assertEqual(data['subs']['page'], 'sub-list', data)
        self.assertTrue(data['search'] and data['add'], data)
        self.assertTrue(data['detail'].startswith('subscription:'), data)
        self.assertEqual(data['back'], 'sub-list')  # Back from the detail returns to the list page
        self.assertIsNone(data['root'])
        self.assertEqual(data['filters'], {'page': None, 'sheet': 1})  # a task stays a sheet

    def test_the_subscription_list_page_keeps_visible_sections_field_and_action(self):
        measure = """handleAction('section:Subscriptions', document.body);
const bg = (e) => getComputedStyle(e).backgroundColor, scroll = document.getElementById('scroll'), act = scroll.querySelector('.preview-actions .act');
return {page: UI.page, scroll: bg(scroll), grp: bg(scroll.querySelector('.grp')), input: bg(scroll.querySelector('#sub-list-q')), radius: getComputedStyle(act).borderTopLeftRadius};"""
        data = chrome_cases([('screen=planning&mode=light&pal=slate', '', measure)])[0]
        self.assertEqual(data['page'], 'sub-list')
        self.assertNotEqual(data['grp'], data['scroll'], data)
        self.assertNotEqual(data['input'], data['scroll'], data)
        self.assertEqual(data['radius'], '999px', data)

    def test_the_list_return_never_goes_stale(self):
        # review follow-up: Back returns to a list page only when that list page opened the detail
        data = browser("""
const toSubFromList = () => { run("S.screen = 'planning'; UI.page = null; UI.sheet = null; render()"); click('section:Subscriptions'); q('#scroll [data-action^="subscription:"]').click(); };
toSubFromList(); run('resetTransient(); UI.page = null; render()'); q('#scroll [data-action^="subscription:"]').click(); click('page-close'); const afterReset = run('UI.page');
toSubFromList(); run("selectReviewScenario('normal')"); run("S.screen = 'planning'; UI.page = null; render()"); q('#scroll [data-action^="subscription:"]').click(); click('page-close'); const afterScenario = run('UI.page');
toSubFromList(); click('page-close'); const focus = page.document.activeElement?.dataset?.action || '';
console.log(JSON.stringify({afterReset, afterScenario, focus}));
""")
        self.assertIsNone(data['afterReset'], data)
        self.assertIsNone(data['afterScenario'], data)
        self.assertTrue(data['focus'].startswith('subscription:'), data)  # Back returns focus to the row that opened the detail

    def test_list_pages_take_one_column_on_ipad(self):
        measure = """handleAction('section:Upcoming', document.body); return {page: UI.page, cols: document.querySelector('.app').getAttribute('data-cols')};"""
        data = chrome_cases([('profile=ipad13l&screen=overview&mode=light&pal=slate', '', measure)])[0]
        self.assertEqual(data, {'page': 'section:Upcoming', 'cols': '1'})

    def test_a_section_page_in_hidden_mode_shows_no_amounts(self):
        data = browser("""
run("S.screen = 'planning'; render()"); click('section:Envelopes'); run("handleAction('privacy', {})");
console.log(JSON.stringify({page: run('UI.page'), text: q('#scroll').textContent}));
""")
        self.assertEqual(data['page'], 'section:Envelopes')
        self.assertNotRegex(data['text'], r'€\d')



class RecordPlannedPaymentTests(unittest.TestCase):
    """R10b: Record on a planned payment opens a form that says which planned payment it settles."""

    def test_the_form_names_the_planned_payment_and_its_due_date(self):
        for lang, word in (('en', 'Settles'), ('ru', 'Закрывает')):
            with self.subTest(lang=lang):
                data = browser("""
run("S.screen = 'planning'; render()");
q('[data-action^="occ-row:"]').click(); const btn = q('.menu [data-action^="rec-plan-pay:"]'); btn.click(); /* Record payment is in the row menu since the taste audit (MA-3) */
console.log(JSON.stringify({ctx: qa('[role="dialog"] .rec-plan-ctx').map((x) => x.textContent), plan: run('UI.entry && UI.entry.planId')}));
""", lang=lang)
                self.assertTrue(data['plan'], data)
                self.assertEqual(len(data['ctx']), 1, data)
                self.assertIn(word, data['ctx'][0])
                self.assertIn('Weekly groceries', data['ctx'][0])  # the typed plan name



class TripsReportRouteTests(unittest.TestCase):
    """R10c: DESIGN.md §7/§8: a report row leads to its source; the Trips and events row opens the trip page."""

    def test_trips_and_events_report_row_opens_the_trip_page_and_back_returns(self):
        data = browser("""
run("S.screen = 'analytics'; render()");
const row = qa('#scroll .row-main').find((b) => b.dataset.title === 'Trips and events'); row.click();
const pg = run('UI.page'), sheet = run('UI.sheet && UI.sheet.title || null');
click('page-close');
console.log(JSON.stringify({page: pg, sheet, back: run('UI.page'), screen: run('S.screen')}));
""")
        self.assertEqual((data['page'], data['sheet']), ('trip', None), data)
        self.assertEqual((data['back'], data['screen']), (None, 'analytics'))



class EntryFormTests(unittest.TestCase):
    """R11: no validation message before input (the dock says why Save is grey), the app date format, unavailable methods look unavailable."""

    def test_untouched_form_date_and_off_methods(self):
        data = browser("""
click('add');
const tiles = qa('[role="dialog"] .rec-tile').map((t) => ({text: t.textContent, off: t.classList.contains('off')}));
click('entry:Expense');
const help = q('#rec-amt-help').textContent.trim(), why = q('#rec-why').textContent.trim();
const datebtn = q('[role="dialog"] [data-action="entry-date-pick"]'), input = q('#entry-date');
console.log(JSON.stringify({tiles, help, why, date: datebtn ? datebtn.textContent.trim() : null, label: datebtn && datebtn.getAttribute('aria-label'), input: input && input.getAttribute('type'), hidden: input && input.classList.contains('vh')}));
""")
        self.assertEqual(data['help'], '', data)
        self.assertIn('amount', data['why'].lower())
        self.assertEqual(data['date'], 'Thu 24 Sep', data)
        self.assertIn('Thu 24 Sep', data['label'])
        self.assertEqual((data['input'], data['hidden']), ('date', True))
        offs = {t['text']: t['off'] for t in data['tiles']}
        self.assertFalse(offs['FormManual entry'])
        self.assertTrue(all(v for k, v in offs.items() if k.endswith('Off')), offs)

    def test_date_capsule_in_every_form_focus_and_clear(self):
        # review follow-up: the planned-payment form, a failed date check, and a cleared date
        data = browser("""
click('add'); click('entry:Expense'); run("UI.entry.kind = 'Planned payment'; REC_TYPES['Planned payment'].init?.(UI.entry); render(); recOpenEntry({}, null)");
const planned = {btn: !!q('[role="dialog"] [data-action="entry-date-pick"]'), dateType: q('#entry-date')?.getAttribute('type'), hidden: q('#entry-date')?.classList.contains('vh')};
run("UI.sheet = null; UI.entry = null; render()"); click('add'); click('entry:Expense'); type('entry-amount', '5');
const i = page.document.getElementById('entry-date'); i.value = ''; i.dispatchEvent({type: 'input'});
const cleared = q('[data-action="entry-date-pick"]').textContent.trim();
click('entry-save'); const focus = page.document.activeElement?.dataset?.action || page.document.activeElement?.id || '';
console.log(JSON.stringify({planned, cleared, focus}));
""")
        self.assertEqual(data['planned'], {'btn': True, 'dateType': 'date', 'hidden': True}, data)
        self.assertEqual(data['cleared'], 'Choose a date', data)
        self.assertEqual(data['focus'], 'entry-date-pick', data)

    def test_a_typed_zero_still_shows_the_message(self):
        data = browser("""
click('add'); click('entry:Expense'); type('entry-amount', '0');
console.log(JSON.stringify(q('#rec-amt-help').textContent.trim()));
""")
        self.assertEqual(data, 'Enter an amount above zero.')



class AskAiPageTests(unittest.TestCase):
    """R12: no review control in the app layer, styled headings, one Cancel control, one clear next action."""

    MEASURE = """const out = {};
S.screen = 'analytics'; UI.page = 'ai'; UI.aiState = 'idle'; render();
const sc = document.getElementById('scroll'), h = sc.querySelector('.lead h2'), choose = sc.querySelector('[data-action="st-page:ai"]');
out.orbInApp = !!sc.querySelector('[data-action="orb-start"]'); out.orbInPanel = !!document.querySelector('#panel [data-act="orb:start"]');
out.h2 = h ? getComputedStyle(h).fontSize : null; out.choose = getComputedStyle(choose).backgroundColor; out.chooseText = getComputedStyle(choose).color;
UI.aiState = 'processing'; render();
const oc = document.getElementById('scroll').querySelector('.orb-status button');  /* render() replaced the scroll element */ out.orbCancel = {text: oc.textContent.trim(), radius: getComputedStyle(oc).borderTopLeftRadius, bg: getComputedStyle(oc).backgroundColor, border: getComputedStyle(oc).borderTopStyle};
return out;"""

    def test_ai_page_controls(self):
        data = chrome_cases([('screen=analytics&mode=light&pal=slate', '', self.MEASURE)])[0]
        self.assertFalse(data['orbInApp'], data)
        self.assertTrue(data['orbInPanel'], data)
        self.assertEqual(data['h2'], '17px', data)
        self.assertEqual(data['choose'], rgb(TINT['light']), data)  # the one prominent action of the off state
        self.assertEqual(data['chooseText'], 'rgb(255, 255, 255)', data)  # white on the tint
        # A standalone text action is a capsule with the neutral fill (DESIGN.md, 2026-10-14).
        self.assertEqual(data['orbCancel'], {'text': 'Cancel', 'radius': '999px', 'bg': 'rgba(120, 120, 128, 0.16)', 'border': 'none'}, data)

    def test_cancel_of_the_processing_example_keeps_focus_on_the_page(self):
        # review follow-up: orb-cancel focused the removed app-layer start control
        data = browser("""
run("ST.ai.route = 'device'; S.screen = 'analytics'; UI.page = 'ai'; UI.aiState = 'idle'; render()"); panel('orb:start'); click('orb-cancel');
const a = page.document.activeElement; console.log(JSON.stringify({id: a?.id || '', action: a?.dataset?.action || '', st: run('UI.aiState')}));
""")
        self.assertEqual(data['st'], 'canceled')
        self.assertTrue(data['id'] == 'ai-query' or data['action'] == 'ai-back', data)

    def test_run_row_uses_cancel(self):
        data = browser("""
run("ST.ai.route = 'device'; S.screen = 'analytics'; UI.page = 'ai'; render()");
run("aitStart('What did I spend in September?', null, true)");
console.log(JSON.stringify(qa('.aiprog [data-action="ait-stop"]').map((b) => b.textContent.trim())));
""")
        self.assertEqual(data, ['Cancel'])



class IpadLayoutTests(unittest.TestCase):
    """R13: no empty column, a readable chart aspect, cover art inside a bounded cover, bounded rows, 44 pt sidebar rows."""

    MEASURE = """const app = document.querySelector('.app'), r = (e) => e ? e.getBoundingClientRect() : null;
const svg = document.querySelector('.lead svg.line'), cover = document.querySelector('.cvcard'), rows = document.querySelector('.lead .category-values');
return {cols: app.getAttribute('data-cols'), link: document.querySelector('.ipd-link') ? Math.round(r(document.querySelector('.ipd-link')).height) : null,
  chart: svg ? {w: Math.round(r(svg).width), h: Math.round(r(svg).height)} : null, cover: cover ? Math.round(r(cover).width) : null, rows: rows ? Math.round(r(rows).width) : null,
  blocks: document.querySelectorAll('#scroll > .page > *').length};"""

    def test_ipad_profiles(self):
        capital, overview, analytics = chrome_cases([(f'profile={pr}&screen={sc}&mode=light&pal=slate', '', self.MEASURE)
                                                    for pr, sc in (('ipad13l', 'capital'), ('ipad13l', 'overview'), ('ipad11p', 'analytics'))])
        self.assertLessEqual(int(capital['cols']), capital['blocks'], capital)  # no empty column
        self.assertEqual(capital['link'], 44, capital)
        self.assertGreaterEqual(capital['chart']['w'], 1014, capital)  # IP-01 (2026-10-14) replaces the 720 pt cap: the chart fills the lead and grows taller
        self.assertLessEqual(capital['chart']['w'] / capital['chart']['h'], 4.2, capital)
        self.assertLessEqual(overview['cover'], 560, overview)
        self.assertLessEqual(analytics['rows'], 720, analytics)



class NetWorthChartLabelTests(unittest.TestCase):
    """R14: no two text labels of the net worth chart overlap, also in Russian at xxL."""

    MEASURE = """const t = [...document.querySelectorAll('.lead svg.line text')].filter((x) => x.textContent.trim()).map((x) => { const r = x.getBoundingClientRect(); return {s: x.textContent, l: r.left, r: r.right, t: r.top, b: r.bottom}; });
const hits = []; for (let i = 0; i < t.length; i++) for (let j = i + 1; j < t.length; j++) { const a = t[i], b = t[j];
  if (a.l < b.r - 1 && b.l < a.r - 1 && a.t < b.b - 1 && b.t < a.b - 1) hits.push(a.s + ' × ' + b.s); }
return {n: t.length, hits};"""

    def test_labels_do_not_overlap(self):
        for fragment in ('screen=capital&lang=ru&size=xxL', 'screen=capital&lang=en&size=xxL', 'screen=capital&lang=ru&size=L', 'screen=capital&lang=ru&size=xxL&profile=compact'):
            with self.subTest(fragment=fragment):
                data = chrome_cases([(fragment, '', self.MEASURE)])[0]
                self.assertGreater(data['n'], 5)
                self.assertEqual(data['hits'], [], data)



class AppLockNeutralTests(unittest.TestCase):
    """R15: DESIGN.md §9 neutral first: the app lock glyph takes the tint only while the lock is on; the lock cover icon is not a tint decoration."""

    MEASURE = """const lockSf = () => { const b = [...document.querySelectorAll('[role="dialog"] .st-quick button')].find((x) => /lock/.test(x.dataset.action || '') || /app lock|Lock now/i.test(x.textContent)); return getComputedStyle(b.querySelector('.sf')).color; };
handleAction('st-open', document.body); const off = lockSf();
UI.sheet = null; ST.lock.on = true; render(); handleAction('st-open', document.body); const on = lockSf();
UI.sheet = null; ST.lock.locked = true; render(); const icon = document.querySelector('.st-lock .appicon');
return {off, on, icon: icon ? getComputedStyle(icon).backgroundColor : null};"""

    def test_lock_glyph_and_cover_icon(self):
        data = chrome_cases([('screen=overview&mode=light&pal=slate', '', self.MEASURE)])[0]
        self.assertEqual(data['off'], label_color('label2Alpha', 'light'), data)
        self.assertEqual(data['on'], rgb(TINT['light']), data)
        self.assertIsNotNone(data['icon'], data)
        self.assertNotEqual(data['icon'], rgb(TINT['light']), data)



class UpcomingGridCaseAndSelectionTests(unittest.TestCase):
    """R16: no case change in code (docs/design/AGENTS.md Copy); a selected day uses the tint (DESIGN.md §9 selection)."""

    MEASURE = """S.screen = 'planning'; render();
const wdEl = document.querySelector('.cal .wd'), selEl = document.querySelector('.cal .c[aria-pressed="true"]');
const wd = getComputedStyle(wdEl).textTransform, sel = selEl ? getComputedStyle(selEl).boxShadow : null;  /* read before render() detaches them */
S.screen = 'capital'; render(); const bs = document.querySelector('.bs-head .bs-name');
return {wd, bs: bs ? getComputedStyle(bs).textTransform : null, sel};"""

    def test_case_and_selection(self):
        data = chrome_cases([('screen=planning&mode=light&pal=slate', '', self.MEASURE)])[0]
        self.assertEqual((data['wd'], data['bs']), ('none', 'none'), data)
        self.assertIn(rgb(TINT['light']), data['sel'] or '', data)


if __name__ == '__main__':
    unittest.main()
