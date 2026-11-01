"""Signature moves of the root screens: structure that the template must keep. Move 1 is the track and strip language; move 2 is the context cover card; move 3 is the entity mark family; move 4 is the fact cards, the story page, and the Ask AI conversation; move 5 is the Flow diagram with flat bands; move 6 is the calendar tile language."""
import decimal
import json
import os
import pathlib
import re
import subprocess
import unittest

from chrome_process import run_chrome
from tools.mockup_browser import verify_runtime

ROOT = pathlib.Path(__file__).resolve().parents[2]
MOCKUP = pathlib.Path(os.environ.get('MOCKUP_PATH', ROOT / 'docs/design/mockups/root-screens.html'))
RUNTIME = ROOT / 'tools/tests/mockup_runtime.cjs'
PALETTE_IDS = list(json.loads((ROOT / 'docs/design/color-tokens.json').read_text())['palettes'])


def browser(script, setup=''):
    source = (f"const {{loadMockup}} = require({json.dumps(str(RUNTIME))}); const page = loadMockup({json.dumps(str(MOCKUP))}); "
              f"page.run({json.dumps(setup + '; render()')}); {script}")
    result = subprocess.run(['node', '-e', source], capture_output=True, text=True, timeout=20)
    if result.returncode:
        raise AssertionError(result.stderr + result.stdout)
    return json.loads(result.stdout.strip().splitlines()[-1])


def css_rule(selector):
    """The declaration body of the first CSS rule that starts with this exact selector."""
    match = re.search(r'(?m)^' + re.escape(selector) + r'\{([^}]*)\}', MOCKUP.read_text())
    assert match, selector
    return match.group(1)


class TrackAndStripLanguageTests(unittest.TestCase):
    def test_overview_categories_are_a_labelled_ranked_strip(self):
        data = browser("""
const chart = page.document.querySelector('#category-chart-overview');
const segments = chart.querySelectorAll('.strip i');
console.log(JSON.stringify({hidden: chart.querySelector('.strip').getAttribute('aria-hidden'), labels: chart.querySelectorAll('.sl').map(x => x.textContent),
  firstHasLabel: segments[0].querySelectorAll('.sl').length, count: segments.length, caption: chart.querySelectorAll('.strip-cap').map(x => x.textContent),
  rows: page.document.querySelector('#category-values-overview').querySelectorAll('.row').map(x => x.textContent)}));
""")
        self.assertEqual(data['hidden'], 'true')
        self.assertEqual(data['count'], 5)
        self.assertEqual(data['labels'], ['Housing 54.60%'])
        self.assertEqual(data['firstHasLabel'], 1)
        self.assertEqual(data['caption'], ['Share of recorded expense'])
        self.assertEqual(len(data['rows']), 5)
        self.assertFalse([row for row in data['rows'] if 'of recorded expense' in row])
        strip = css_rule('.strip')
        self.assertIn('height:16px', strip)
        self.assertIn('border-radius:8px', strip)
        self.assertIn('gap:2px', strip)

    def test_category_lists_without_a_strip_state_the_share_basis(self):
        # the Overview Categories header page renders the list with no strip, so a bare share needs its basis; the Analytics report has the strip and prints the basis once
        data = browser("""
const sheet = () => { const root = page.document.createElement('div'); root.innerHTML = page.document.querySelector('[role="dialog"]').innerHTML;
  return {cap: root.querySelectorAll('.strip-cap').map(x => x.textContent), strip: root.querySelectorAll('.strip').length, rows: root.querySelectorAll('.category-values .row').length}; };
const out = {};
page.run("sectionDetail('Categories')"); const root = page.document.createElement('div'); root.innerHTML = page.document.getElementById('scroll').innerHTML;  /* a pushed list page (owner decision 2026-10-12) */
out.overview = {cap: root.querySelectorAll('.strip-cap').map(x => x.textContent), strip: root.querySelectorAll('.page .strip').length, rows: root.querySelectorAll('.page .category-values .row').length}; page.run('UI.page = null');
page.run("UI.sheet = null; S.screen = 'analytics'; render(); handleAction('analytics-categories', {})"); out.analytics = sheet();
page.run("UI.sheet = null; AN.report.account = D.accounts[0].n; anCategoriesReport()"); out.filtered = sheet();
page.run("S.lang = 'ru'; UI.sheet = null; render(); anCategoriesReport()"); out.ru = page.document.querySelector('[role="dialog"]').innerHTML.includes('Доля учтённых расходов');
console.log(JSON.stringify(out));
""")
        for name in ('overview', 'analytics', 'filtered'):
            self.assertEqual(data[name]['cap'], ['Share of recorded expense'], name)
            self.assertEqual(data[name]['strip'], 0 if name == 'overview' else 1, name)  # AS-2: the Analytics report draws the strip of the block, once, with the basis beside it
            self.assertGreater(data[name]['rows'], 0, name)
        self.assertTrue(data['ru'])

    def test_other_group_row_uses_the_lucide_category_glyph(self):
        data = browser("""
const rows = page.document.querySelector('#category-values-overview').querySelectorAll('.row');
const html = (row) => row.innerHTML;
console.log(JSON.stringify({other: html(rows[rows.length - 1]), first: html(rows[0]), lucide: page.run('LUCIDE.ellipsis').length > 0}));
""")
        self.assertTrue(data['lucide'])
        self.assertIn('class="lc"', data['other'])
        self.assertNotIn('class="sf', data['other'].split('class="tx"')[0])
        self.assertIn('class="lc"', data['first'])

    def test_day_total_scales_with_the_date_at_the_larger_text_size(self):
        text = MOCKUP.read_text()
        self.assertRegex(text, r'\.app\.xl \.gh b,\.app\.xl \.gh\.gh-bar>\.tab\{font-size:18px\}')

    def test_strip_label_needs_room_and_is_localized(self):
        data = browser("""
const label = () => page.document.querySelector('#category-chart-overview').querySelectorAll('.sl').map(x => x.textContent);
const results = {en: label()};
page.run("S.lang = 'ru'; render()"); results.ru = label();
page.run("S.lang = 'en'; S.profile = 'compact'; S.size = 'xxL'; render()"); results.compact = label();
page.run("S.lang = 'ru'; render()"); results.compactRu = label();
console.log(JSON.stringify(results));
""")
        self.assertEqual(data['en'], ['Housing 54.60%'])
        self.assertEqual(data['ru'], ['Жильё 54,60\u202f%'], 'a narrow no-break space keeps the Russian percent sign on its number')
        self.assertEqual(data['compact'], ['Housing 54.60%'])
        self.assertEqual(data['compactRu'], ['Жильё 54,60\u202f%'])
        # a segment too narrow for its label prints nothing: the rows name every segment
        narrow = browser("""
console.log(JSON.stringify(page.run("categoryStripLabel('housing', 20, 100, 5)")));
""")
        self.assertEqual(narrow, '')

    def test_envelopes_rank_by_status_and_show_the_limit_gap(self):
        data = browser("""
const rows = page.document.querySelectorAll('.row-main').filter(x => x.querySelector('.mini'));
console.log(JSON.stringify(rows.map(x => ({title: x.dataset.title, fills: x.querySelector('.mini').querySelectorAll('i').map(i => i.getAttribute('style')), ticks: x.querySelector('.mini').querySelectorAll('b').length}))));
""", "S.screen = 'planning'")
        self.assertEqual([x['title'] for x in data], ['Transport', 'Eating out', 'Groceries'])
        for over in data[:2]:
            self.assertEqual(len(over['fills']), 2)
            self.assertTrue(all('calc(' in fill and '- 1px' in fill for fill in over['fills']), over)  # a 2 pt gap of track at the limit
            self.assertEqual(over['ticks'], 0)
        self.assertEqual(data[2]['ticks'], 1)
        mini = css_rule('.mini')
        self.assertIn('height:8px', mini)
        self.assertIn('border-radius:4px', mini)
        self.assertIn('background:var(--track)', mini)

    def test_hidden_envelopes_keep_fixture_order_and_empty_tracks(self):
        data = browser("""
const rows = page.document.querySelectorAll('.row-main').filter(x => x.querySelector('.mini'));
console.log(JSON.stringify({titles: rows.map(x => x.dataset.title), fills: page.document.querySelectorAll('.mini i').length, tracks: page.document.querySelectorAll('.mini').length}));
""", "S.screen = 'planning'; hiddenAmounts = true")
        self.assertEqual(data['fills'], 0)
        self.assertEqual(data['tracks'], 3)

    def test_subscriptions_are_a_cost_list_with_share_bars(self):
        data = browser("""
const block = page.document.querySelector('[aria-label="Subscriptions"]');
const rows = block.querySelectorAll('.row-main');
console.log(JSON.stringify({head: block.querySelector('.sh').textContent, foot: block.querySelector('.secfoot').textContent,
  rows: rows.map(x => ({key: x.dataset.detailKey, text: x.querySelector('.tx').textContent, fill: x.querySelectorAll('.shr .trk i').map(i => i.getAttribute('style')), trackHidden: x.querySelector('.shr .trk').getAttribute('aria-hidden')}))}));
""", "S.screen = 'planning'")
        # taste audit 2026-10-12 (MA-5, MA-9): one yearly figure, the 12-month plan with the known price change; the rows show the plan, not the monthly charge of Upcoming
        self.assertIn('€787.44 next 12 months', data['head'])
        self.assertNotIn('/ month', data['head'])
        self.assertEqual([row['key'] for row in data['rows']], ['subscription:Internet', 'subscription:Video streaming', 'subscription:Mobile plan'])
        self.assertEqual([row['fill'] for row in data['rows']], [['width:37.9%'], ['width:24.0%'], ['width:18.3%']])  # 298.80, 188.88, and 144.00 of 787.44
        self.assertEqual([row['trackHidden'] for row in data['rows']], ['true'] * 3)
        internet, video, mobile = (row['text'] for row in data['rows'])
        self.assertIn('Renews 2 Oct', internet)
        self.assertIn('38%', internet)
        self.assertNotIn('Everyday', internet + mobile)
        self.assertIn('Credit card', video)  # the account shows only when it is not the default
        self.assertEqual(data['foot'], '3 of 5 · largest first')

    def test_hidden_subscriptions_keep_renewal_order_and_empty_tracks(self):
        data = browser("""
const block = page.document.querySelector('[aria-label="Subscriptions"]');
console.log(JSON.stringify({keys: block.querySelectorAll('.row-main').map(x => x.dataset.detailKey), fills: block.querySelectorAll('.shr .trk i').length, tracks: block.querySelectorAll('.shr .trk').length, text: block.textContent}));
""", "S.screen = 'planning'; hiddenAmounts = true")
        self.assertEqual(data['keys'], ['subscription:Music streaming', 'subscription:Internet', 'subscription:Mobile plan'])
        self.assertEqual(data['fills'], 0)
        self.assertEqual(data['tracks'], 3)
        self.assertNotRegex(data['text'], r'€\d|\d%|largest')

    def test_capital_lead_has_a_balance_bar_of_assets(self):
        data = browser("""
const bar = page.document.querySelector('.bb');
const net = bar.querySelector('.nw-seg'), liability = bar.querySelector('.li-seg'), stripes = bar.querySelector('svg');
console.log(JSON.stringify({net: net.getAttribute('style'), liability: liability.getAttribute('style'), solid: net.querySelector('.sol').getAttribute('style'), stripes: stripes.getAttribute('style'),
  pattern: bar.innerHTML.includes('id="bb-hatch"') && bar.innerHTML.includes('patternTransform="rotate(45)"'), hidden: bar.getAttribute('aria-hidden'),
  key: page.document.querySelector('.bb-key').textContent, assets: page.run('D.assets'), liabilities: page.run('D.liabilities'), netWorth: page.run('D.netWorth'),
  converted: page.run('r2(D.accounts.reduce((sum, a) => sum + (a.gel !== undefined ? a.v : a.gelPart !== undefined ? a.gelPart * D.rateGEL : 0), 0))')}));
""", "S.screen = 'capital'")
        flex = lambda style: float(re.search(r'flex:([\d.]+)', style).group(1))
        assets = decimal.Decimal(str(data['assets']))
        self.assertAlmostEqual(flex(data['net']), float(decimal.Decimal(str(data['netWorth'])) / assets), places=6)
        self.assertAlmostEqual(flex(data['liability']), float(decimal.Decimal(str(data['liabilities'])) / assets), places=6)
        self.assertAlmostEqual(flex(data['net']) + flex(data['liability']), 1.0, places=6)
        self.assertAlmostEqual(flex(data['solid']) + flex(data['stripes']), 1.0, places=6)
        self.assertAlmostEqual(flex(data['stripes']) * flex(data['net']), float(decimal.Decimal(str(data['converted'])) / assets), places=6)
        self.assertTrue(data['pattern'], 'the estimate is a hard-edged 135 degree stripe pattern')
        self.assertEqual(data['hidden'], 'true')
        for word in ('Net worth', 'Estimate', 'Liabilities'):
            self.assertIn(word, data['key'])

    def test_capital_sections_form_a_balance_sheet_with_share_tracks(self):
        data = browser("""
const groups = page.document.querySelectorAll('[role="group"]').filter(x => x.querySelector('.bs-head'));
console.log(JSON.stringify(groups.map(g => ({name: g.getAttribute('aria-label'), head: g.querySelector('.bs-head').textContent, sections: g.querySelectorAll('.sec').map(s => s.getAttribute('aria-label')),
  shares: g.querySelectorAll('.shr .pct').map(x => x.textContent), fills: g.querySelectorAll('.shr .trk i').map(i => i.getAttribute('style'))}))));
""", "S.screen = 'capital'")
        self.assertEqual([g['name'] for g in data], ['Assets', 'Liabilities'])
        self.assertEqual(data[0]['sections'], ['Accounts', 'Investments'])
        self.assertEqual(data[1]['sections'], ['Debts'])
        # taste audit 2026-10-12 (MA-6): the lead figures carry the Assets and Liabilities totals; a group header names its sections only
        self.assertEqual([g['head'] for g in data], ['Assets', 'Liabilities'])
        self.assertEqual([x.split(' of')[0] for g in data for x in g['shares']], ['91%', '9%', '15%'])
        self.assertTrue(all('% of assets' in x for g in data for x in g['shares']))
        self.assertEqual([x for g in data for x in g['fills']], ['width:91.3%', 'width:8.7%', 'width:14.8%'])

    def test_capital_tracks_stay_and_fills_hide_when_incomplete_or_hidden(self):
        for setup in ("S.screen = 'capital'; selectReviewScenario('missing-rate')", "S.screen = 'capital'; hiddenAmounts = true"):
            data = browser("""
const bar = page.document.querySelector('.bb');
console.log(JSON.stringify({bar: bar ? bar.innerHTML : null, fills: page.document.querySelectorAll('.shr .trk i').length, tracks: page.document.querySelectorAll('.shr .trk').length,
  pct: page.document.querySelectorAll('.shr .pct').length, heads: page.document.querySelectorAll('.bs-head').map(x => x.querySelector('.bs-name').textContent)}));
""", setup)
            self.assertEqual(data['bar'], '', setup)
            self.assertEqual(data['fills'], 0, setup)
            self.assertEqual(data['pct'], 0, setup)
            self.assertEqual(data['tracks'], 3, setup)
            self.assertEqual(data['heads'], ['Assets', 'Liabilities'], setup)

    def test_move_adds_no_gradient(self):
        text = MOCKUP.read_text()
        gradient_props = re.findall(r'([\w-]+)\s*:\s*(?:repeating-)?(?:linear|radial|conic)-gradient\(', text)
        self.assertTrue(gradient_props)
        self.assertTrue(all('mask' in prop for prop in gradient_props), gradient_props)  # only scroll-edge fade masks on chrome; no painted gradient
        for selector in ('.strip', '.strip i', '.strip .sl', '.mini', '.shr .trk', '.bs-head', '.bb', '.bb .nw-seg', '.bb .li-seg'):
            self.assertNotIn('gradient', css_rule(selector), selector)
        source = browser("console.log(JSON.stringify(page.run('BB_HATCH + balanceBar.toString() + categoryBreakdown.toString() + shareTrack.toString() + mini.toString()')));")
        self.assertNotIn('gradient', source)
        self.assertIn('pattern', source)


def luminance(color):
    channels = [int(color.lstrip('#')[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    linear = [c / 12.92 if c <= 0.03928 else ((c + 0.055) / 1.055) ** 2.4 for c in channels]
    return 0.2126 * linear[0] + 0.7152 * linear[1] + 0.0722 * linear[2]


def contrast(first, second):
    high, low = sorted((luminance(first), luminance(second)), reverse=True)
    return (high + 0.05) / (low + 0.05)


def expanded(color):
    return '#' + ''.join(c * 2 for c in color[1:]) if len(color) == 4 else color


class ContextCoverCardTests(unittest.TestCase):
    """Signature move 2: the Tbilisi trip is one solid cover card on Overview and Planning, and its cover leads the trip page."""

    def test_overview_trip_is_a_cover_card_with_a_plan_track(self):
        data = browser("""
const section = page.document.querySelector('section[aria-label="Trips and events"]');
const card = section.querySelector('.cvcard');
const fill = card.querySelector('.cvtrack i');
console.log(JSON.stringify({cards: section.querySelectorAll('.cvcard').length, rows: section.querySelectorAll('.row').length, action: card.getAttribute('data-action'), key: card.getAttribute('data-detail-key'),
  name: card.querySelector('.cvname').textContent, dates: card.querySelector('.cvdates').textContent.replace(/\u00a0/g, ' '), art: card.querySelector('.cvart').getAttribute('aria-hidden'), artGlyph: card.querySelectorAll('.cvart svg.lc').length,
  hero: card.querySelector('.hero-days').getAttribute('aria-label'), heroText: card.querySelector('.hero-days').textContent, plan: card.querySelector('.cvplan').textContent, sub: card.querySelector('.cvsub').textContent,
  track: card.querySelector('.cvtrack').getAttribute('aria-hidden'), width: fill.getAttribute('style'), cover: card.querySelectorAll('.cvcover').length,
  linked: page.run('tpSumMinor(tpLinked())'), planned: page.run("actualMinor(TP.planned)")}));
""")
        self.assertEqual((data['cards'], data['rows']), (1, 0), 'the compact row is replaced by the card')
        self.assertEqual((data['action'], data['key']), ('detail', 'context:tbilisi-trip'))
        self.assertEqual((data['name'], data['dates']), ('Tbilisi trip', '3\u20139 Oct'))
        self.assertEqual((data['art'], data['artGlyph']), ('true', 1))
        self.assertEqual(data['hero'], '9 days to start')
        self.assertTrue(data['heroText'].startswith('9'))
        self.assertEqual(data['plan'], '\u20ac48.03 spent of \u20ac900.00 planned')
        self.assertEqual(data['sub'], '7 days \u00b7 2 linked records')
        self.assertEqual(data['track'], 'true', 'the plan line is the text equivalent of the track')
        self.assertEqual((data['linked'], data['planned']), (4803, 90000))
        share = decimal.Decimal(data['linked']) / decimal.Decimal(data['planned']) * 100
        self.assertAlmostEqual(float(re.search(r'width:([\d.]+)%', data['width']).group(1)), float(share), places=1)

    def test_planning_shows_the_trip_once_in_plans_and_the_trip_page_leads_with_the_cover(self):
        data = browser("""
const out = {};
page.run("S.screen = 'planning'; render()");
out.planning = {cards: page.document.querySelectorAll('.cvcard').length, plans: page.document.querySelector('section[aria-label="Plans"]').textContent.includes('Tbilisi trip')};
page.run("S.screen = 'overview'; render()");
out.overviewCards = page.document.querySelectorAll('section[aria-label="Trips and events"] .cvcard').length;
page.run('tpOpen()');
const lead = page.document.querySelector('.page-trip .lead, .lead');
out.trip = {covers: lead.querySelectorAll('.cvcover').length, h1: lead.querySelectorAll('h1.cvname').map(x => x.textContent), heroes: lead.querySelectorAll('.hero-days').length, firstChild: lead.children[0].getAttribute('class'), old: lead.querySelectorAll('.cs-cv, .cs-trow').length, card: page.document.querySelectorAll('.cvcard').length};
console.log(JSON.stringify(out));
""")
        # taste audit 2026-10-12 (MA-9): Plans owns the trip on Planning; the context card stays on Overview
        self.assertEqual(data['planning'], {'cards': 0, 'plans': True})
        self.assertEqual(data['overviewCards'], 1)
        self.assertEqual(data['trip']['covers'], 1)
        self.assertEqual(data['trip']['h1'], ['Tbilisi trip'])
        self.assertEqual(data['trip']['heroes'], 1, 'the days hero is drawn once, on the cover')
        self.assertEqual(data['trip']['firstChild'], 'cvcover')
        self.assertEqual((data['trip']['old'], data['trip']['card']), (0, 0))

    def test_the_card_is_the_lead_block_when_it_is_first(self):
        data = browser("""
page.run("UI.dashboard = ['context', 'cashflow', 'accounts', 'upcoming', 'categories', 'insight', 'subscriptions']; render()");
const lead = page.document.querySelector('.lead');
console.log(JSON.stringify({inLead: lead.querySelectorAll('.cvcard').length, below: page.document.querySelectorAll('.page .cvcard').length}));
""")
        self.assertEqual(data, {'inLead': 1, 'below': 0})

    def test_sticker_tile_only_in_the_sticker_style_and_the_cover_stays_flat(self):
        sticker = browser("page.run(\"S.chips = 'sticker'; render()\"); const c = page.document.querySelector('.cvcard'); console.log(JSON.stringify({stk: c.querySelectorAll('.cvstk').length, glyph: c.querySelectorAll('.cvstk svg.lc').length, hidden: c.querySelector('.cvstk').getAttribute('aria-hidden'), cover: c.querySelectorAll('.cvcover').length}));")
        flat = browser("page.run(\"S.chips = 'flat'; render()\"); const c = page.document.querySelector('.cvcard'); console.log(JSON.stringify({stk: c.querySelectorAll('.cvstk').length, cover: c.querySelectorAll('.cvcover').length, art: c.querySelectorAll('.cvart').length}));")
        self.assertEqual(sticker, {'stk': 1, 'glyph': 1, 'hidden': 'true', 'cover': 1})
        self.assertEqual(flat, {'stk': 0, 'cover': 1, 'art': 1})
        self.assertIn('rotate(-6deg)', css_rule('.cvstk'))
        self.assertIn('0 0 0 2.5px #FFF', css_rule('.cvstk'))

    def test_hidden_amounts_keep_the_cover_and_the_track_and_drop_amounts_and_fill(self):
        data = browser("""
page.run("selectReviewScenario('hidden'); S.screen = 'overview'; render()");
const out = {};
for (const screen of ['overview']) {
  page.run("S.screen = '" + screen + "'; render()");
  const card = page.document.querySelector('.cvcard');
  out[screen] = {text: card.textContent.replace(/\u00a0/g, ' '), fills: card.querySelectorAll('.cvtrack i').length, tracks: card.querySelectorAll('.cvtrack').length, hero: card.querySelector('.hero-days').getAttribute('aria-label')};
}
page.run("S.screen = 'planning'; render()"); out.planningCards = page.document.querySelectorAll('.cvcard').length;
console.log(JSON.stringify(out));
""")
        self.assertEqual(data['planningCards'], 0, 'Planning shows the trip once, in Plans (taste audit 2026-10-12, MA-9)')
        for screen in ('overview',):
            card = data[screen]
            for part in ('Tbilisi trip', '3\u20139 Oct', '7 days', 'Amounts are hidden', 'days to start'):
                self.assertIn(part, card['text'], screen)
            self.assertEqual((card['fills'], card['tracks']), (0, 1), screen)
            self.assertNotRegex(card['text'], r'\d{2,}[.,]\d{2}|\u20ac\d|linked', screen)
            self.assertEqual(card['hero'], '9 days to start')

    def test_russian_strings_and_the_empty_period_fixture(self):
        ru = browser("""
page.run("S.lang = 'ru'; render()");
const card = page.document.querySelector('.cvcard');
console.log(JSON.stringify({text: card.textContent.replace(/\u00a0/g, ' '), hero: card.querySelector('.hero-days').getAttribute('aria-label')}));
""")
        for part in ('Поездка в Тбилиси', '3\u20139 окт', 'Потрачено', 'по плану', 'дней до начала', '7 дней', '2 связанные операции'):
            self.assertIn(part, ru['text'])
        self.assertEqual(ru['hero'], '9 дней до начала')
        empty = browser("""
page.run("selectReviewScenario('empty'); S.screen = 'overview'; render()");
const card = page.document.querySelector('.cvcard');
console.log(JSON.stringify({plan: card.querySelector('.cvplan').textContent, sub: card.querySelector('.cvsub').textContent, width: card.querySelector('.cvtrack i').getAttribute('style')}));
""")
        self.assertEqual(empty['sub'], '7 days \u00b7 0 linked records')
        self.assertIn('width:0%', empty['width'])

    def test_corners_are_concentric_and_the_cover_is_flat(self):
        card, cover = css_rule('.cvcard'), css_rule('.cvcover')
        outer, inset, inner = (int(re.search(pattern, text).group(1)) for pattern, text in ((r'border-radius:(\d+)px', card), (r'padding:(\d+)px', card), (r'border-radius:(\d+)px', cover)))
        self.assertEqual((outer, inset, inner), (26, 8, 18))
        self.assertGreaterEqual(inner, 4)
        self.assertEqual(inner, outer - inset)
        self.assertIn('min-height:132px', cover)
        self.assertIn('background:var(--cv-deep)', cover)
        self.assertIn('color:var(--cv-pale)', css_rule('.cvart'))
        self.assertIn('height:4px', css_rule('.cvtrack'))

    def test_cover_colors_come_from_the_token_source_and_white_text_sits_on_the_deep_color_at_7_to_1(self):
        css = MOCKUP.read_text()
        tokens = json.loads((ROOT / 'docs/design/color-tokens.json').read_text())
        found = {pal: (deep, mid, pale) for pal, deep, mid, pale in
                 re.findall(r'\.app\[data-pal=(\w+)\]\{[^}]*--cv-deep:(#\w+);--cv-mid:(#\w+);--cv-pale:(#\w+)\}', css)}
        expected = {pal: (p['cover']['deep'], p['cover']['mid'], p['cover']['pale']) for pal, p in tokens['palettes'].items()}
        self.assertEqual(found, expected, 'the generated cover colors equal the token source and do not change with the appearance')
        self.assertNotIn('--cv-ink', css)
        self.assertNotIn('var(--deep)', css)
        # DESIGN.md section 9: cover text is white and sits only on the deep color
        self.assertIn('background:var(--cv-deep);color:#FFF', css_rule('.cvcover'))
        for selector in ('.cvname', '.cvdates', '.cvcover .hero', '.cvcover .hero .unit'):
            self.assertIn('color:#FFF', css_rule(selector), selector)
        for pal, (deep, mid, pale) in found.items():
            self.assertGreaterEqual(contrast(deep, '#FFFFFF'), 7, pal + ' cover text')
            self.assertNotEqual(deep, pale)

    def test_zoom_between_card_and_trip_page_is_soft_and_reduced_motion_replaces_the_view(self):
        data = browser(MOTION_STUBS + """
E.prototype.getBoundingClientRect = function () { return this.classList.contains('cvcard') || (this.getAttribute('class') || '') === 'cvcover' && this.parentNode && this.parentNode.classList.contains('cvcard') ? {left: 20, top: 700, width: 384, height: 132} : {left: 20, top: 128, width: 400, height: 132}; };
const out = {};
page.run("window.matchMedia = (query) => ({ matches: false, media: query })");
calls.length = 0; page.run('tpOpen()');
out.open = calls.filter(c => c.cls === 'cvcover').map(c => ({frames: c.frames, options: c.options}));
out.fades = calls.filter(c => c.cls !== 'cvcover').map(c => c.options.duration);
calls.length = 0; page.run("handleAction('page-close', {})");
out.backCovers = calls.filter(c => c.cls === 'cvcover').length;
out.backPage = page.document.querySelectorAll('.cvcard').length;
page.run("window.matchMedia = (query) => ({ matches: query.includes('reduce'), media: query })");
calls.length = 0; page.run('tpOpen()'); out.reducedOpen = calls.length; out.reducedPage = page.document.querySelectorAll('.page-trip .cvcover, .lead .cvcover').length;
calls.length = 0; page.run("handleAction('page-close', {})"); out.reducedBack = calls.length;
console.log(JSON.stringify(out));
""")
        self.assertEqual(len(data['open']), 1)
        zoom = data['open'][0]
        tokens = motion_tokens()
        self.assertEqual(zoom['options']['duration'], 350, 'the medium motion token')
        self.assertEqual(zoom['frames'][1], {'transform': 'none'})
        self.assertEqual(zoom['frames'][0]['transform'], 'translate(0px, 572px) scale(0.96)')
        self.assertEqual(zoom['options']['easing'], tokens['--mo-ease'], 'the shared settle curve, not a literal')
        self.assertLessEqual(bezier_peak(zoom['options']['easing']), 1e-9, 'it never passes the end value')
        self.assertTrue(data['fades'] and set(data['fades']) == {200}, 'the short motion token')
        self.assertEqual(data['backCovers'], 1)
        self.assertEqual(data['backPage'], 1)
        self.assertEqual((data['reducedOpen'], data['reducedBack']), (0, 0), 'Reduce Motion plays no animation')
        self.assertEqual(data['reducedPage'], 1, 'the trip page still opens')

    def test_customize_move_settles_neighbors_without_overshoot_or_lift(self):
        data = browser(MOTION_STUBS + """
E.prototype.animate = function (frames, options) { calls.push({block: this.getAttribute('data-block'), frames, options}); return {cancel() {}, finished: new Promise(() => {})}; };
E.prototype.getBoundingClientRect = function () { const all = page.document.querySelectorAll('[role="dialog"] .dash-row[data-block]'); return {left: 0, width: 300, height: 50, top: all.indexOf(this) * 50}; };
page.run("window.matchMedia = (query) => ({ matches: false, media: query })");
page.document.querySelector('[data-action="customize"]').click();
const order = page.document.querySelectorAll('[role="dialog"] .dash-row[data-block]').map(x => x.getAttribute('data-block'));
page.document.querySelector('[data-action="dash-row:week"]').click(); /* a move is a row menu item (audit OT-02) */
calls.length = 0;
page.document.querySelector('[data-action="dashboard:up:week"]').click();
const moved = calls.map(c => ({block: c.block, from: c.frames[0].transform, to: c.frames[1].transform, duration: c.options.duration, easing: c.options.easing}));
page.run("window.matchMedia = (query) => ({ matches: query.includes('reduce'), media: query })");
page.document.querySelector('[data-action="dash-row:upcoming"]').click(); calls.length = 0; page.document.querySelector('[data-action="dashboard:up:upcoming"]').click();
console.log(JSON.stringify({order, moved, reduced: calls.length}));
""")
        self.assertEqual(data['order'][:2], ['cashflow', 'week'])
        self.assertEqual(sorted((m['block'], m['from']) for m in data['moved']), [('cashflow', 'translateY(-50px)'), ('week', 'translateY(50px)')])
        self.assertTrue(all(m['to'] == 'none' and m['duration'] == 350 and m['easing'] == motion_tokens()['--mo-ease'] for m in data['moved']), 'the medium duration and the shared settle curve')
        self.assertEqual(data['reduced'], 0)

    def test_move_adds_no_gradient_and_no_opacity_ramp_to_the_cover(self):
        text = MOCKUP.read_text()
        rules = [line for line in text.splitlines() if re.match(r'\.(cv\w*|lead>\.cvcover)[ .{:,>+]', line)]
        self.assertGreaterEqual(len(rules), 15)
        for line in rules:
            self.assertNotRegex(line, r'gradient|mask|opacity|filter|blur', line[:60])
        source = browser("console.log(JSON.stringify(page.run('tpCover.toString() + tpContextCard.toString() + playCoverZoom.toString() + settleBlocks.toString()')));")
        self.assertNotIn('gradient', source)
        self.assertNotIn('<img', source)
        gradient_props = re.findall(r'([\w-]+)\s*:\s*(?:repeating-)?(?:linear|radial|conic)-gradient\(', text)
        self.assertTrue(gradient_props)
        self.assertTrue(all('mask' in prop for prop in gradient_props), gradient_props)  # only scroll-edge fade masks on chrome; no painted gradient


if __name__ == '__main__':
    unittest.main()


class EntityMarkFamilyTests(unittest.TestCase):
    """Signature move 3: one entity-mark family. Recorded category rows are the section 9 tile, planned occurrences are the solid ring in the same 40 pt footprint, and non-category entities are a flat tile or, in the sticker chip style, the die-cut sticker."""

    def test_tile_recipe_mixes_the_identity_color_into_the_actual_surface(self):
        text = MOCKUP.read_text()
        mix = json.loads((ROOT / 'docs/design/color-tokens.json').read_text())['tileMix']
        generated = text[text.index('/* color-tokens:begin css'):text.index('/* color-tokens:end css */')]
        self.assertRegex(generated, r'(?m)^\.app\{[^}]*--tile-mix:%d%%\}' % round(mix['light'] * 100))  # the generated mode rules
        self.assertRegex(generated, r'(?m)^\.app\.dark\{[^}]*--tile-mix:%d%%\}' % round(mix['dark'] * 100))
        tile = css_rule('.g.tile')
        self.assertIn('border-radius:13px', tile)
        self.assertIn('color-mix(in srgb,var(--cc) var(--tile-mix),var(--tile-surface,var(--bg)))', tile)
        for surface in ('.preview-sheet{--tile-surface:var(--sheet)}', '.grp{--tile-surface:var(--sheet-cell)}', '.lead{--tile-surface:var(--lead)}'):
            self.assertIn(surface, text)
        footprint = css_rule('.g.tile,.g.ring,.g.die')
        self.assertIn('width:40px;height:40px', footprint)
        self.assertIn('width:22px;height:22px;stroke-width:2;color:var(--cc)', css_rule('.g.tile .lc,.g.ring .lc'))
        self.assertNotIn('c-uncat', css_rule('.g.tile'))  # no text sits on the tile and the neutral tile has its own rule

    def test_planned_ring_has_the_footprint_of_the_tile_and_no_fill(self):
        ring = css_rule('.g.ring')
        self.assertIn('border-radius:50%', ring)
        self.assertIn('inset 0 0 0 1.5px var(--cc)', ring)
        self.assertNotIn('background', ring)
        self.assertNotIn('dashed', ring)

    def test_every_recorded_category_row_is_a_tile_and_every_planned_row_a_ring(self):
        data = browser("""
const classes = (selector) => page.document.querySelectorAll(selector).map(x => x.getAttribute('class'));
const out = {};
page.run("S.screen = 'transactions'; render()"); out.transactions = classes('.rows .row .g');
page.run("S.screen = 'overview'; render()"); out.upcoming = classes('section[aria-label="Upcoming"] .row .g'); out.categories = classes('#category-values-overview .row .g');
page.run("S.screen = 'planning'; render()"); out.envelopes = classes('section[aria-label="Envelopes"] .row .g'); out.planned = classes('section[aria-label="Upcoming"] .row .g');
page.run("S.screen = 'analytics'; render()"); out.analytics = classes('.row .g');
console.log(JSON.stringify(out));
""")
        self.assertGreater(len(data['transactions']), 10)
        self.assertEqual(data['transactions'].count('g'), 1)  # the draft row keeps its SF Symbol; it is not a category
        self.assertTrue(all(c.startswith('g tile') for c in data['transactions'] if c != 'g'), data['transactions'])
        self.assertTrue(data['upcoming'] and all(c.startswith('g ring') for c in data['upcoming']), data['upcoming'])
        self.assertTrue(data['planned'] and all(c.startswith('g ring') for c in data['planned']), data['planned'])
        self.assertEqual(data['categories'][-1], 'g tile neutral')  # the Other group is a neutral tile
        self.assertTrue(all(c.startswith('g tile') for c in data['categories']), data['categories'])
        self.assertTrue(data['envelopes'] and all(c == 'g tile' for c in data['envelopes']), data['envelopes'])
        self.assertTrue(data['analytics'])
        self.assertFalse([c for c in data['transactions'] + data['categories'] + data['envelopes'] if c == 'g c'], 'no bare category glyph remains')

    def test_income_and_neutral_categories_and_the_planned_variants(self):
        data = browser("""
const g = (code) => page.run(code);
console.log(JSON.stringify({income: g("glyph('income')"), transfer: g("glyph('transfer')"), uncat: g("glyph('uncat')"), uncatRing: g("glyph('uncat', { ring: true })"),
  groceries: g("glyph('groceries')"), groceriesRing: g("glyph('groceries', { ring: true })"), big: g("glyph('eating', { lg: true })")}));
""")
        self.assertIn('class="g tile pos"', data['income'])
        self.assertNotIn('style=', data['income'])  # the positive color comes from the .pos class, so the lead sheet can use its own step
        self.assertIn('class="g tile neutral"', data['transfer'])
        self.assertIn('class="g tile neutral"', data['uncat'])
        self.assertIn('class="g ring neutral"', data['uncatRing'])  # DESIGN.md section 5: an uncategorized planned occurrence uses a solid neutral ring
        self.assertIn('class="g tile" style="--cc:var(--c-groceries)"', data['groceries'])
        self.assertIn('class="g ring" style="--cc:var(--c-groceries)"', data['groceriesRing'])
        self.assertIn('class="g tile lg"', data['big'])
        for markup in data.values():
            self.assertIn('aria-hidden="true"', markup)  # the row title and the secondary line carry the name
        self.assertIn('--cc:var(--label)', css_rule('.g.tile.neutral'))
        self.assertIn('.g.pos{--cc:var(--pos)}.lead .g.pos{--cc:var(--lead-pos)}', MOCKUP.read_text())

    def test_category_rows_stay_flat_in_both_chip_styles(self):
        for chips in ('sticker', 'flat'):
            data = browser("""
page.run("S.screen = 'transactions'; render()");
const rows = page.document.querySelectorAll('.rows .row .g');
console.log(JSON.stringify({dies: page.document.querySelectorAll('.g.die').length, tiles: rows.length}));
""", f"S.chips = '{chips}'")
            self.assertEqual(data['dies'], 0, chips)
            self.assertGreater(data['tiles'], 10)

    def test_record_lead_is_the_56_pt_mark_with_payee_and_category_above_the_hero(self):
        sticker = browser("""
page.run("openRecord('market')");
const lead = page.document.querySelector('.lead.detail'); const html = lead.innerHTML;
console.log(JSON.stringify({die: lead.querySelectorAll('.rid .g.die.lg').length, tile: lead.querySelectorAll('.rid .g.tile').length, name: lead.querySelector('.rid-n').textContent, category: lead.querySelector('.rid-c').textContent,
  before: html.indexOf('class="rid"') >= 0 && html.indexOf('class="rid"') < html.indexOf('class="hero'), cc: lead.querySelector('.rid .g').getAttribute('style')}));
""", "S.chips = 'sticker'")
        self.assertEqual(sticker, {'die': 0, 'tile': 1, 'name': 'Kalia', 'category': 'Groceries', 'before': True, 'cc': '--cc:var(--c-groceries)'})  # DESIGN.md §9: no sticker outside a sentence chip or a trip cover
        flat = browser("""
page.run("openRecord('market')"); const lead = page.document.querySelector('.lead.detail');
console.log(JSON.stringify({die: lead.querySelectorAll('.g.die').length, tile: lead.querySelectorAll('.rid .g.tile.lg').length}));
""", "S.chips = 'flat'")
        self.assertEqual(flat, {'die': 0, 'tile': 1})
        income = browser("""
page.run("openRecord('salary')"); const g = page.document.querySelector('.lead.detail .rid .g');
console.log(JSON.stringify({cls: g.getAttribute('class'), style: g.getAttribute('style')}));
""", "S.chips = 'flat'")
        self.assertEqual(income, {'cls': 'g tile pos lg', 'style': None})
        russian = browser("""
page.run("openRecord('market')"); console.log(JSON.stringify(page.document.querySelector('.lead.detail .rid-c').textContent));
""", "S.lang = 'ru'")
        self.assertEqual(russian, 'Продукты')
        name = css_rule('.rid-n')
        self.assertIn('font:600 22px/1.2 var(--font-content)', name)  # the system font; Geist stays on the hero and the sentence
        self.assertIn('font:400 13px/1.3 var(--font-content)', css_rule('.rid-c'))
        self.assertIn('width:56px;height:56px', css_rule('.g.tile.lg,.g.ring.lg,.g.die.lg'))

    def test_record_sheet_keeps_the_identity_row_on_the_sheet_surface(self):
        data = browser("""
page.run("S.screen = 'transactions'; render()");
page.run("showSheet(() => 'Test', () => recordHead(recordView('market')), false, null, { raw: true })");
const sheet = page.document.querySelector('[role="dialog"]');
console.log(JSON.stringify({mark: sheet.querySelectorAll('.rid .g.tile.lg').length, name: sheet.querySelector('.rid-n').textContent}));
""", "S.chips = 'flat'")
        self.assertEqual(data, {'mark': 1, 'name': 'Kalia'})
        self.assertIn('--die-key:var(--sheet)', MOCKUP.read_text())

    def test_subscription_marks_follow_the_category_color_and_invent_no_brand_color(self):
        data = browser("""
const out = {};
out.merchants = page.run('JSON.stringify(PL_MERCHANTS)');
page.run("S.screen = 'planning'; render()");
const subs = page.document.querySelector('section[aria-label="Subscriptions"]');
out.marks = subs.querySelectorAll('.row .g').map(x => [x.getAttribute('class'), x.getAttribute('style')]);
out.upcoming = page.document.querySelector('section[aria-label="Upcoming"]').querySelectorAll('.row .g').map(x => [x.getAttribute('class'), x.getAttribute('style')]).filter(x => x[1] === '--cc:var(--c-subs)').length;
console.log(JSON.stringify(out));
""", "S.chips = 'flat'")
        self.assertNotIn('#', data['merchants'])
        self.assertNotIn('color', data['merchants'])
        self.assertEqual(len(data['marks']), 3)
        self.assertTrue(all(m == ['g tile', '--cc:var(--c-subs)'] for m in data['marks']), data['marks'])
        self.assertGreaterEqual(data['upcoming'], 1)  # Upcoming shows the ring of the same items in the same hue
        text = MOCKUP.read_text()
        for invented in ('#D63B4A', '#1C8A5A', '#1F6FD1', '#6E2C70', '#2B7DD6', '.pl-mk'):
            self.assertNotIn(invented, text)

    def test_sticker_is_for_non_category_entities_only_and_flat_draws_the_flat_tile(self):
        sticker = browser("""
const out = {};
page.run("S.screen = 'planning'; render()");
out.subs = page.document.querySelector('section[aria-label="Subscriptions"]').querySelectorAll('.row .g.die').length;
out.subTiles = page.document.querySelector('section[aria-label="Subscriptions"]').querySelectorAll('.row .g.tile').length;
page.run("S.screen = 'analytics'; render()");
out.trip = page.document.querySelectorAll('.row .g.die').length;
out.glyphs = page.document.querySelectorAll('.row .g.tile.neutral svg.lc').length;
console.log(JSON.stringify(out));
""", "S.chips = 'sticker'")
        self.assertEqual((sticker['subs'], sticker['trip']), (0, 0))  # DESIGN.md §9 (2026-10-08): row and lead marks stay flat tiles in the sticker chip style too
        self.assertEqual(sticker['subTiles'], 3)
        self.assertGreaterEqual(sticker['glyphs'], 1)
        flat = browser("""
page.run("S.screen = 'analytics'; render()");
console.log(JSON.stringify({die: page.document.querySelectorAll('.g.die').length, trip: page.document.querySelectorAll('.row .g.tile.neutral').length}));
""", "S.chips = 'flat'")
        self.assertEqual(flat['die'], 0)
        self.assertGreaterEqual(flat['trip'], 1)
        die = css_rule('.g.die b')
        self.assertIn('transform:rotate(-6deg)', die)
        self.assertIn('0 0 0 2.5px var(--die-key)', die)
        self.assertIn('border-radius:34%', die)

    def test_footprints_and_corners_are_concentric(self):
        die = css_rule('.g.die b')
        side = int(re.search(r'width:(\d+)px', die).group(1))
        self.assertLessEqual(side + 2 * 2.5, 40)  # the tile and its keyline fit the 40 pt column
        lead = int(re.search(r'width:(\d+)px', css_rule('.g.die.lg b')).group(1))
        self.assertLessEqual(lead + 2 * 2.5, 56)
        tile, large = int(re.search(r'border-radius:(\d+)px', css_rule('.g.tile')).group(1)), int(re.search(r'border-radius:(\d+)px', css_rule('.g.tile.lg')).group(1))
        self.assertLess(abs(tile / 40 - large / 56), 0.01)  # one corner ratio at both sizes
        self.assertGreaterEqual(tile, 4)

    def test_hidden_amounts_keep_the_marks_where_rows_show_them(self):
        data = browser("""
page.run("selectReviewScenario('hidden'); S.screen = 'planning'; render()");
const subs = page.document.querySelector('section[aria-label="Subscriptions"]');
console.log(JSON.stringify({marks: subs.querySelectorAll('.row .g').length, env: page.document.querySelector('section[aria-label="Envelopes"]').querySelectorAll('.row .g.tile').length}));
""", "S.chips = 'flat'")
        self.assertEqual(data['marks'], 3)
        self.assertGreaterEqual(data['env'], 1)

    def test_notes_name_the_marks_and_mark_the_sticker_as_a_proposal(self):
        data = browser("""
page.run("S.screen = 'planning'; render()");
const notes = page.document.getElementById('notes');
const p = notes.querySelector('[data-proposal="entity-stickers"]');
console.log(JSON.stringify({text: notes.textContent.includes('Entity marks.'), bare: notes.textContent.includes('bare glyph'), gone: !p}));
""", "S.chips = 'sticker'")
        self.assertEqual(data, {'text': True, 'bare': False, 'gone': True})  # DESIGN.md §9 (2026-10-08): row stickers are not accepted, so no proposal entry remains

    def test_move_adds_no_gradient(self):
        for selector in ('.g.tile', '.g.ring', '.g.die', '.g.die b', '.g.tile.neutral', '.rid', '.rid-n', '.rid-c'):
            self.assertNotIn('gradient', css_rule(selector), selector)
        source = browser("console.log(JSON.stringify(page.run('glyph.toString() + entityMark.toString() + categoryLeadMark.toString() + plMark.toString()')));")
        self.assertNotIn('gradient', source)
        text = MOCKUP.read_text()
        gradient_props = re.findall(r'([\w-]+)\s*:\s*(?:repeating-)?(?:linear|radial|conic)-gradient\(', text)
        self.assertTrue(gradient_props)
        self.assertTrue(all('mask' in prop for prop in gradient_props), gradient_props)  # only scroll-edge fade masks on chrome; no painted gradient


class FactCardTests(unittest.TestCase):
    def test_overview_insight_is_a_fact_card_with_a_count_hero_and_an_hours_bar(self):
        data = browser("""
const card = page.document.querySelector('.fcard');
const fill = card.querySelector('.ftrk i');
console.log(JSON.stringify({text: card.textContent, hero: card.querySelectorAll('.hero-count').length, fill: fill.getAttribute('style'),
  track: card.querySelector('.ftrk').getAttribute('aria-label'), ends: card.querySelector('.fends').textContent, tile: card.querySelectorAll('.g.tile').length,
  acts: card.querySelectorAll('.act').map(x => x.dataset.action), lightbulb: page.document.getElementById('scroll').innerHTML.includes('lightbulb')}));
""", "S.screen = 'overview'")
        self.assertIn('Laptop plan', data['text'])
        self.assertIn('About 0.5 of a monthly net pay', data['text'])
        self.assertIn('Shown in money terms', data['text'])
        self.assertEqual(data['hero'], 1)
        self.assertEqual(data['fill'], 'width:50.0%')
        self.assertEqual(data['track'], '80 of 160 paid hours')
        self.assertEqual(data['ends'], '0160 paid hours')  # AS critic: the bar says what the hours are
        self.assertEqual(data['tile'], 1)
        self.assertEqual(data['acts'], ['insight-page:laptop'])
        self.assertFalse(data['lightbulb'])
        self.assertNotRegex(data['text'], r'(?i)clock|hourglass')

    def test_hidden_mode_keeps_the_track_and_drops_the_fill_and_the_figures(self):
        data = browser("""
const card = page.document.createElement('div'); card.innerHTML = page.run('anFactCard()');
console.log(JSON.stringify({track: card.querySelectorAll('.ftrk').length, fill: card.querySelectorAll('.ftrk i').length, label: card.querySelector('.ftrk').getAttribute('aria-label'),
  ends: card.querySelectorAll('.fends').length, hero: card.querySelectorAll('.hero').length, text: card.textContent}));
""", "hiddenAmounts = true")
        self.assertEqual((data['track'], data['fill'], data['label'], data['ends'], data['hero']), (1, 0, None, 0, 0))
        self.assertIn('Amounts are hidden', data['text'])
        self.assertNotRegex(data['text'], r'\d')

    def test_laptop_page_draws_the_hours_bar_of_the_owner_decision(self):
        data = browser("""
const lead = page.document.querySelector('.lead');
console.log(JSON.stringify({fill: lead.querySelector('.ftrk i').getAttribute('style'), ends: lead.querySelector('.fends').textContent, label: lead.querySelector('.ftrk').getAttribute('aria-label'),
  order: lead.innerHTML.indexOf('class="cap"') < lead.innerHTML.indexOf('class="fbar"') && lead.innerHTML.indexOf('class="fbar"') < lead.innerHTML.indexOf('class="sent"')}));
""", "UI.page = 'insight:laptop'")
        self.assertEqual(data['fill'], 'width:50.0%')
        self.assertEqual(data['ends'], '0160 paid hours · September')
        self.assertEqual(data['label'], '80 of 160 paid hours')
        self.assertTrue(data['order'])

    def test_missing_net_pay_draws_the_empty_track_only(self):
        data = browser("""
const card = page.document.createElement('div'); card.innerHTML = page.run('anFactCard()');
console.log(JSON.stringify({fill: card.querySelectorAll('.ftrk i').length, hero: card.querySelector('.hero').textContent, text: card.textContent}));
""", "selectReviewScenario('negative'); D.monthActual = D.monthActual.filter((x) => x.id !== 'salary')")
        self.assertEqual(data['fill'], 0)
        self.assertEqual(data['hero'], 'Incomplete')
        self.assertIn('has no comparison', data['text'])

    def test_analytics_insights_lead_with_the_fact_card_then_exact_facts(self):
        data = browser("""
const sec = page.document.querySelector('section[aria-label="Insights"]');
const rows = sec.querySelectorAll('.an-fact-rows .row');
console.log(JSON.stringify({card: sec.querySelectorAll('.fcard').length, rows: rows.map(r => [r.querySelector('.t').textContent, (r.querySelector('.amt .a')?.textContent ?? ''), r.querySelectorAll('.g.tile').length]),
  header: sec.querySelector('.sh').textContent, dots: sec.querySelectorAll('.nmark').length, lightbulb: sec.innerHTML.includes('lightbulb')}));
page.run("AN.seen.add('laptop'); render()");
const after = page.document.querySelector('section[aria-label="Insights"]');
console.log(JSON.stringify({card: sec.querySelectorAll('.fcard').length, rows: rows.map(r => [r.querySelector('.t').textContent, (r.querySelector('.amt .a')?.textContent ?? ''), r.querySelectorAll('.g.tile').length]), header: sec.querySelector('.sh').textContent, dots: sec.querySelectorAll('.nmark').length, lightbulb: sec.innerHTML.includes('lightbulb'), after: after.querySelector('.sh').textContent, afterDots: after.querySelectorAll('.nmark').length}));
""", "S.screen = 'analytics'")
        self.assertEqual(data['card'], 1)
        # taste audit 2026-10-12: the 12-month plan with known price changes (MA-5) and no share insight beside the Categories list (MA-7)
        self.assertEqual([[r[0].replace('New', ''), r[1]] for r in data['rows']], [['Subscriptions a year', '€787.44'], ['Personal facts', '']])  # AS-14: September coverage is a status, not an insight; AS-15: Personal facts is a row of the block
        self.assertTrue(all(r[2] == 1 for r in data['rows']))
        self.assertFalse(data['lightbulb'])
        self.assertNotRegex(data['header'], r'\d+ new')  # AS-14: the header repeats nothing; each unopened insight carries one New mark
        self.assertEqual(data['dots'], 2)
        self.assertEqual(data['afterDots'], 1)

    def test_opening_an_insight_marks_it_as_seen(self):
        data = browser("""
page.document.querySelector('[data-action="insight-page:subscriptions"]').click();
page.document.querySelector('[data-action="page-close"]').click();
console.log(JSON.stringify({seen: [...page.run('AN.seen')], header: page.document.querySelector('section[aria-label="Insights"] .sh').textContent}));
""", "S.screen = 'analytics'")
        self.assertEqual(data['seen'], ['subscriptions'])
        self.assertEqual(data['header'], 'Insights')  # AS-14: no count beside the title

    def test_fact_bar_is_a_neutral_capsule_track(self):
        track, fill, card = css_rule('.ftrk'), css_rule('.ftrk i'), css_rule('.fcard')
        self.assertIn('height:10px', track)
        self.assertIn('border-radius:5px', track)
        self.assertIn('background:var(--fb-fill)', fill)
        self.assertIn('--fb-fill:var(--ink)', css_rule('.fbar'))
        self.assertIn('border-radius:26px', card)
        self.assertIn('padding:16px', card)
        self.assertIn('font-size:34px', css_rule('.fcard .hero'))


class StoryPageTests(unittest.TestCase):
    def test_september_story_row_opens_a_story_page_not_an_unavailable_sheet(self):
        data = browser("""
page.document.querySelector('[data-action="story-page"]').click();
const scroll = page.document.getElementById('scroll');
console.log(JSON.stringify({page: page.run('UI.page'), dialog: page.document.querySelectorAll('[role="dialog"]').length, cover: scroll.querySelectorAll('.scover').length,
  title: scroll.querySelector('.scover h1').textContent, caption: scroll.querySelector('.scover p').textContent, text: scroll.textContent,
  sections: scroll.querySelectorAll('.story-sec').length, proofs: scroll.querySelectorAll('.story-sec .sproof').length, sentences: scroll.querySelectorAll('.story-sec .sent').length,
  glyph: scroll.querySelector('.scover .lc') !== null, back: page.document.querySelectorAll('[data-action="page-close"]').length}));
""", "S.screen = 'analytics'")
        self.assertEqual(data['page'], 'story:september')
        self.assertEqual(data['dialog'], 0)
        self.assertEqual(data['cover'], 1)
        self.assertEqual(data['title'], 'September 2026')
        self.assertIn('Incomplete, through 24 Sep', data['caption'].replace('\u00a0', ' '))
        self.assertNotIn('unavailable', data['text'])
        self.assertTrue(3 <= data['sections'] <= 5)
        self.assertEqual(data['sections'], data['proofs'])
        self.assertEqual(data['sections'], data['sentences'])
        self.assertTrue(data['glyph'])
        self.assertEqual(data['back'], 1)

    def test_paragraphs_state_saved_facts_and_every_value_has_a_source_row(self):
        data = browser("""
const scroll = page.document.getElementById('scroll');
const rows = scroll.querySelectorAll('.page .sec .row').map(r => r.textContent);
console.log(JSON.stringify({paras: scroll.querySelectorAll('.story-p').map(x => x.textContent), rows, proofs: scroll.querySelectorAll('.sproof').map(x => x.getAttribute('aria-label')),
  amounts: scroll.querySelectorAll('.story-p').map(x => x.querySelectorAll('.v').length)}));
""", "UI.page = 'story:september'")
        text = ' '.join(data['paras'])
        for amount in ('€3,410.00', '€1,378.22', '+€2,031.78', '€752.50', '€826.65'):
            self.assertIn(amount, text)
            self.assertTrue(any(amount in row for row in data['rows']), amount)
        self.assertIn('There are no August records to compare', text)
        self.assertIn('the month is incomplete', text)
        self.assertTrue(all(count <= 4 for count in data['amounts']))  # three amounts and the date at most
        self.assertTrue(all(label for label in data['proofs'] if label is not None))

    def test_hidden_mode_keeps_the_cover_and_one_sentence(self):
        data = browser("""
const scroll = page.document.getElementById('scroll');
console.log(JSON.stringify({cover: scroll.querySelectorAll('.scover').length, sentences: scroll.querySelectorAll('.story-p').map(x => x.textContent), proofs: scroll.querySelectorAll('.sproof').length, rows: scroll.querySelectorAll('.row').length, text: scroll.textContent}));
""", "hiddenAmounts = true; UI.page = 'story:september'")
        self.assertEqual(data['cover'], 1)
        self.assertEqual(data['sentences'], ['This story shows amounts. Amounts are hidden.'])
        self.assertEqual((data['proofs'], data['rows']), (0, 0))
        self.assertNotRegex(data['text'], r'€\d')

    def test_story_page_is_localized(self):
        data = browser("""
const scroll = page.document.getElementById('scroll');
console.log(JSON.stringify({title: scroll.querySelector('.scover h1').textContent, text: scroll.textContent}));
""", "S.lang = 'ru'; UI.page = 'story:september'")
        self.assertEqual(data['title'], 'Сентябрь 2026')
        self.assertIn('Операций за август для сравнения нет', data['text'])
        self.assertNotIn('Source records', data['text'])

    def test_proof_visuals_are_neutral_ink_on_tracks(self):
        self.assertIn('background:var(--track)', css_rule('.pcol .ptr'))
        self.assertIn('background:var(--ink)', css_rule('.pcol .ptr i'))
        self.assertIn('height:10px', css_rule('.sproof .shr .trk'))
        self.assertGreaterEqual(int(re.search(r'min-height:(\d+)px', css_rule('.sproof')).group(1)), 64)
        self.assertIn('min-height:188px', css_rule('.scover'))
        self.assertIn('border-radius:26px', css_rule('.scover'))
        self.assertIn('background:var(--lead-fill)', css_rule('.scover'))


class AskAiConversationTests(unittest.TestCase):
    def test_empty_page_has_scope_suggestions_and_composer_and_no_review_controls(self):
        data = browser("""
const scroll = page.document.getElementById('scroll');
console.log(JSON.stringify({scope: scroll.querySelector('.aiscope').textContent, scopeAction: scroll.querySelector('.aiscope').dataset.action,
  suggestions: scroll.querySelectorAll('.aisug').map(x => [x.dataset.action, x.textContent]), input: scroll.querySelectorAll('input#ai-query').length, textareas: scroll.querySelectorAll('textarea').length,
  send: scroll.querySelectorAll('.aisend[data-action="ai-submit"]').length, text: scroll.textContent, back: page.document.querySelectorAll('.toolbar [data-action="ai-back"]').length,
  panel: page.document.getElementById('panel').querySelectorAll('[data-act^="aistate:"]').map(x => x.dataset.act)}));
""", "ST.ai.route = 'device'; S.screen = 'analytics'; UI.page = 'ai'; UI.aiState = 'idle'")
        self.assertEqual(data['scope'], 'September 2026 · Personal · EUR')  # P1 B7: the scope is period, spaces and currency
        self.assertEqual(data['scopeAction'], 'ai-scope')
        self.assertEqual([s[0] for s in data['suggestions']], ['ai-example', 'ai-ask:1', 'ai-ask:2', 'ai-example-move'])  # AV-04: two scope-computed questions sit between the spend question and the change request
        self.assertEqual((data['input'], data['textareas'], data['send']), (1, 0, 1))
        self.assertNotIn('Preview provider state', data['text'])
        self.assertNotIn('Example: recategorize', data['text'])
        self.assertEqual(data['back'], 1)
        self.assertEqual(data['panel'], ['aistate:idle', 'aistate:review', 'aistate:reading', 'aistate:generating', 'aistate:validating', 'aistate:example', 'aistate:refused', 'aistate:runfailed', 'aistate:canceled', 'aistate:unavailable', 'aistate:recategorize'])  # P1 B6 extends the list

    def test_answer_card_leads_with_its_sentence_then_source_without_the_strip(self):
        data = browser("""
const scroll = page.document.getElementById('scroll');
const card = scroll.querySelector('.aians'), html = card.innerHTML;
console.log(JSON.stringify({question: scroll.querySelector('.aiq p').textContent, label: card.getAttribute('aria-label'), text: card.textContent,
  order: [html.indexOf('class="aitxt"'), html.indexOf('class="aisrc"'), html.indexOf('ai-records')], strip: card.querySelectorAll('.strip').length}));
""", "ST.ai.route = 'device'; S.screen = 'analytics'; UI.page = 'ai'; UI.aiState = 'example'")
        self.assertEqual(data['question'], 'What did I spend in September?')
        self.assertEqual(data['label'], 'Answer')
        self.assertIn('€1,378.22', data['text'])
        self.assertIn('No generated prediction or provider answer', data['text'])
        self.assertEqual(data['order'], sorted(data['order']))
        self.assertNotIn(-1, data['order'])
        self.assertEqual(data['strip'], 0, 'AV-07: the card leads with its sentence; the share strip moved to the Evidence sheet of the category claim')

    def test_hidden_answer_has_no_strip_and_no_amounts(self):
        data = browser("""
const card = page.document.querySelector('.aians');
console.log(JSON.stringify({off: card.querySelectorAll('.strip.off').length, segments: card.querySelectorAll('.strip i').length, text: card.textContent, records: card.querySelectorAll('[data-action="ai-records"]').length}));
""", "ST.ai.route = 'device'; hiddenAmounts = true; S.screen = 'analytics'; UI.page = 'ai'; UI.aiState = 'example'")
        self.assertEqual((data['off'], data['segments'], data['records']), (0, 0, 0))  # AV-07: no strip in the card, not even the empty track
        self.assertNotRegex(data['text'], r'€\d')
        self.assertIn('Amounts are hidden', data['text'])

    def test_progress_row_is_cancellable_and_cancel_says_nothing_changed(self):
        data = browser("""
const scroll = () => page.document.getElementById('scroll');
const reading = scroll().querySelector('.aiprog');
const before = {text: reading.textContent, role: reading.querySelector('[role="status"]') ? 'status' : null};
page.document.querySelector('[data-action="ait-stop"]').click();
console.log(JSON.stringify({before, after: scroll().textContent, progress: scroll().querySelectorAll('.aiprog').length}));
""", "ST.ai.route = 'device'; S.screen = 'analytics'; UI.page = 'ai'; UI.aiState = 'reading'")
        self.assertEqual(data['before'], {'text': 'Preparing the requestRead 23 recordsCancel', 'role': 'status'})  # the status row of a run (P1 B6); P2 R12: Cancel, not Stop; AV-06: the line says what was read
        self.assertIn('Canceled. Nothing changed.', data['after'])
        self.assertEqual(data['progress'], 0)

    def test_typed_question_without_a_provider_is_not_sent_and_shows_as_a_bubble(self):
        data = browser("""
page.document.getElementById('ai-query').value = 'Invent a prediction';
page.document.querySelector('[data-action="ai-submit"]').click();
const scroll = page.document.getElementById('scroll');
console.log(JSON.stringify({bubble: scroll.querySelector('.aiq p').textContent, text: scroll.textContent, answers: scroll.querySelectorAll('.aians').length}));
""", "ST.ai.route = 'device'; AIR.sync = true; S.screen = 'analytics'; UI.page = 'ai'")
        self.assertEqual(data['bubble'], 'Invent a prediction')
        self.assertIn('Answer', data['text'])  # a device question runs; the answer is a labelled fixture (P1 B6)
        self.assertEqual(data['answers'], 1)

    def test_change_request_offers_the_preview_entry_and_apply_shows_the_result(self):
        data = browser("""
const scroll = () => page.document.getElementById('scroll');
page.document.querySelector('[data-action="ai-example-move"]').click();
page.run("UI.sheet = null; render()");
const card = scroll().querySelector('.aians');
const entry = {label: card.getAttribute('aria-label'), act: card.querySelectorAll('.act[data-action="an-ai-open"]').length, text: card.textContent};
page.document.querySelector('[data-action="an-ai-open"]').click();
page.document.querySelector('[data-action="an-ai-apply"]').click();
console.log(JSON.stringify({entry, applied: scroll().querySelector('.an-ai-banner').textContent}));
""", "ST.ai.route = 'device'; AIR.sync = true; S.screen = 'analytics'; UI.page = 'ai'")
        self.assertEqual(data['entry']['label'], 'Proposed change')
        self.assertEqual(data['entry']['act'], 1)
        self.assertIn('Nothing is saved until you apply it', data['entry']['text'])
        self.assertIn('1 change applied', data['applied'])

    def test_review_panel_shortcut_sets_the_state(self):
        data = browser("""
page.document.querySelector('#panel [data-act="aistate:reading"]').click();
console.log(JSON.stringify({page: page.run('UI.page'), state: page.run('UI.aiState'), reading: page.document.querySelectorAll('.aiprog').length}));
""", "S.screen = 'planning'")
        self.assertEqual(data, {'page': 'ai', 'state': 'reading', 'reading': 1})

    def test_data_scope_sheet_names_the_scope(self):
        data = browser("""
page.document.querySelector('[data-action="ai-scope"]').click();
console.log(JSON.stringify(page.document.querySelector('[role="dialog"]').textContent));
""", "ST.ai.route = 'device'; S.screen = 'analytics'; UI.page = 'ai'")
        for word in ('Data scope', 'Period', 'Spaces', 'Currency', 'Domains', 'Left out', 'Done', '1 Sep to 24 Sep'):  # P1 B7: the scope can be edited
            self.assertIn(word, data)
        self.assertNotIn('not available in this offline preview', data)

    def test_send_is_the_one_prominent_control_with_a_44_pt_hit_area(self):
        send = css_rule('.aisend')
        self.assertIn('width:44px', send)
        self.assertIn('height:44px', send)
        self.assertIn('background:var(--tint)', css_rule('.aisend span'))
        self.assertIn('border-radius:50%', css_rule('.aisend span'))
        self.assertIn('border-radius:20px', css_rule('.aiq p'))
        self.assertIn('max-width:80%', css_rule('.aiq p'))
        self.assertIn('border-radius:26px', css_rule('.aians'))


class FactCardNotesAndNoGradientTests(unittest.TestCase):
    def test_notes_mark_the_count_hero_card_and_the_proof_visuals_as_proposals(self):
        data = browser("""
const notes = () => page.document.getElementById('notes');
const p = (id) => { const x = notes().querySelector(`[data-proposal="${id}"]`); return [x.getAttribute('data-status'), x.getAttribute('data-shown')]; };
const out = {};
page.run("S.screen = 'analytics'; render()");
out.insights = {fact: p('fact-card'), proof: p('story-proof'), text: ['Fact cards.', 'Story page.', 'Ask AI.'].map(x => notes().textContent.includes(x))};
page.run("UI.page = 'story:september'; render()");
out.story = {fact: p('fact-card'), proof: p('story-proof')};
console.log(JSON.stringify(out));
""")
        self.assertEqual(data, {'insights': {'fact': ['proposed', 'true'], 'proof': ['proposed', 'false'], 'text': [True, True, True]}, 'story': {'fact': ['proposed', 'false'], 'proof': ['proposed', 'true']}})

    def test_move_adds_no_gradient(self):
        for selector in ('.fcard', '.fbar', '.ftrk', '.ftrk i', '.fends', '.scover', '.story', '.sproof', '.pcol .ptr', '.pcol .ptr i', '.lead>button.aiscope', '.aians', '.aiq p', '.aicomp', '.aicomp div', '.aisend span', '.aisugs', '.aiprog'):
            self.assertNotIn('gradient', css_rule(selector), selector)
        source = browser("console.log(JSON.stringify(page.run('anFactCard.toString() + anFactBar.toString() + anStoryPage.toString() + aiPage.toString() + anAiAnswer.toString() + anProofWeeks.toString()')));")
        self.assertNotIn('gradient', source)
        text = MOCKUP.read_text()
        gradient_props = re.findall(r'([\w-]+)\s*:\s*(?:repeating-)?(?:linear|radial|conic)-gradient\(', text)
        self.assertTrue(gradient_props)
        self.assertTrue(all('mask' in prop for prop in gradient_props), gradient_props)  # only scroll-edge fade masks on chrome; no painted gradient

    def test_cards_hold_in_every_appearance_and_text_size_variant(self):
        variants = ['S.dark = true', "S.pal = 'stone'", "S.size = 'xxL'", "S.lead = 'ink'", "S.chips = 'flat'", "S.profile = 'compact'", "S.lang = 'ru'"]
        for variant in variants:
            data = browser("""
const out = {};
page.run("S.screen = 'analytics'; render()");
out.insights = page.document.querySelectorAll('.fcard').length;
page.run("UI.page = 'story:september'; render()");
out.story = page.document.querySelectorAll('.story-sec').length;
page.run("UI.page = 'ai'; UI.aiState = 'example'; render()");
out.ai = page.document.querySelectorAll('.aians').length;
console.log(JSON.stringify(out));
""", variant)
            self.assertEqual(data, {'insights': 1, 'story': 4, 'ai': 1}, variant)


CHROME = verify_runtime()
CHROME_BATCH = 8  # cases per browser launch; each case is a full mockup page in memory


def chrome_cases(cases, wait=300, budget=4000, prelude='', keep_errors=False, flags=()):
    """Run each (fragment, setup, measure) case in headless Chrome and return what each measure function returns, in order. The Node harness has no layout, so geometry and computed colors are measured here.
    One launch serves up to CHROME_BATCH cases. Each case is a page of its own in a full-viewport iframe, so it has its own document, state, and address; the frames share the position, so none is off-screen and throttled."""
    import html
    import tempfile
    results = []
    for start in range(0, len(cases), CHROME_BATCH):
        batch = cases[start:start + CHROME_BATCH]
        with tempfile.TemporaryDirectory() as folder:
            frames = []
            for index, (fragment, setup, measure) in enumerate(batch):
                errors = "window.__errors=[];window.addEventListener('error',e=>window.__errors.push(String(e.message)));" if keep_errors else ''
                caught = 'window.__errors.push(String(e.stack||e))' if keep_errors else ''
                script = ("<script>" + errors + "window.addEventListener('load',()=>{try{" + prelude + setup + "}catch(e){" + caught + "}setTimeout(()=>{let o;try{o=JSON.stringify((function(){" + measure
                          + "})())}catch(e){o='ERR '+e}parent.postMessage([" + str(index) + ",o],'*')}," + str(wait) + ")});</script></body>")
                (pathlib.Path(folder) / f'case-{index}.html').write_text(MOCKUP.read_text().replace('</body>', script, 1))
                frames.append(f'<iframe src="case-{index}.html#{html.escape(fragment)}" style="position:fixed;left:0;top:0;width:100%;height:100%;border:0"></iframe>')
            host = pathlib.Path(folder) / 'host.html'
            host.write_text("<!doctype html><body style='margin:0'><script>const out=[];let got=0;addEventListener('message',e=>{const [i,o]=e.data;if(out[i]===undefined){out[i]=o;if(++got===" + str(len(batch))
                            + "){const pre=document.createElement('pre');pre.id='__out';pre.textContent=JSON.stringify(out);document.body.appendChild(pre)}}});</script>" + ''.join(frames) + "</body>")
            result = run_chrome([str(CHROME), '--headless=new', '--disable-gpu', '--window-size=1600,1100', f'--virtual-time-budget={budget}', *flags, '--dump-dom', f'file://{host}'],
                                profile=pathlib.Path(folder) / 'profile', timeout=90 + 30 * len(batch))
        found = re.search(r'<pre id="__out">(.*?)</pre>', result.stdout, re.S)
        assert found, result.stderr[-400:]
        results += [json.loads(output) for output in json.loads(html.unescape(found.group(1)))]
    return results


def chrome_probe(fragment, setup, measure):
    """Run setup after load in headless Chrome and return what the measure function returns."""
    return chrome_cases([(fragment, setup, measure)])[0]


class ReviewFixTests(unittest.TestCase):
    def test_privacy_clears_a_typed_amount_from_the_question_bubble(self):
        data = browser("""
page.document.getElementById('ai-query').value = 'Did I spend 1234.50 on rent?';
page.document.querySelector('[data-action="ai-submit"]').click();
const out = {before: page.document.getElementById('scroll').textContent.includes('1234.50')};
page.run("handleAction('privacy', {})");
out.hidden = page.run('hiddenAmounts');
out.after = page.document.getElementById('scroll').textContent.includes('1234');
out.state = page.run('UI.aiAsked');
page.run("UI.page = 'ai'; UI.aiState = 'unavailable'; UI.aiAsked = 'Did I spend 99 on rent?'; selectReviewScenario('hidden'); render()");
out.scenario = page.run('UI.aiAsked');
console.log(JSON.stringify(out));
""", "ST.ai.route = 'device'; S.screen = 'analytics'; UI.page = 'ai'")
        self.assertEqual(data, {'before': True, 'hidden': True, 'after': False, 'state': '', 'scenario': ''})

    def test_a_scope_without_records_has_no_coverage_paragraph_and_no_source_rows(self):
        data = browser("""
const scroll = page.document.getElementById('scroll');
console.log(JSON.stringify({paras: scroll.querySelectorAll('.story-p').map(x => x.textContent), proofs: scroll.querySelectorAll('.sproof').length, rows: scroll.querySelectorAll('.row').length,
  bars: scroll.querySelectorAll('.fbar, .ftrk').length, text: scroll.textContent}));
""", "selectReviewScenario('empty'); S.screen = 'analytics'; UI.page = 'story:september'")
        self.assertEqual(data['paras'], ['No actual records in this scope, so there is no story to tell yet.'])
        self.assertEqual((data['proofs'], data['rows'], data['bars']), (0, 0, 0))
        self.assertNotIn('24 of 30', data['text'])

    def test_story_source_rows_share_one_40_pt_mark_column(self):
        data = browser("""
const rows = page.document.getElementById('scroll').querySelectorAll('.page .sec .row');
console.log(JSON.stringify(rows.map(r => ({title: r.querySelector('.t').textContent, mark: /\\bg\\b/.test(r.querySelector('.row-main').innerHTML.slice(0, 40)) ? 1 : 0}))));
""", "UI.page = 'story:september'")
        self.assertGreaterEqual(len(data), 6)
        self.assertEqual([row for row in data if row['mark'] != 1], [])

    def test_insight_share_keeps_the_two_decimals_of_the_strip(self):
        data = browser("""
console.log(JSON.stringify({en: page.document.getElementById('scroll').textContent, ru: (page.run("S.lang = 'ru'; UI.page = 'story:september'; render()"), page.document.getElementById('scroll').textContent)}));
""", "S.screen = 'analytics'")
        self.assertIn('54.60%', data['en'])
        self.assertNotIn('55%', data['en'])
        self.assertIn('54,60', data['ru'])

    def test_fact_card_tile_corner_is_concentric(self):
        self.assertIn('border-radius:10px', css_rule('.fcard .g.tile.neutral'))  # 26 pt card minus the 16 pt inset

    def test_ask_ai_composer_is_pinned_just_above_the_tab_bar_in_every_state(self):
        measure = ("const c=document.querySelector('.aicomp').getBoundingClientRect(),t=document.querySelector('.tabbar').getBoundingClientRect();"
                   "return {gap:Math.round(t.top-c.bottom)}")
        cases = (('screen=analytics&size=xxL', 'example'), ('screen=analytics&size=L', 'idle'), ('screen=analytics&size=xxL&lang=ru&profile=compact', 'recategorize'),
                 ('screen=analytics&size=L', 'unavailable'))
        results = chrome_cases([(fragment, f"ST.ai.route = 'device'; anReviewAiState('{state}'); render();", measure) for fragment, state in cases])
        for (fragment, state), data in zip(cases, results, strict=True):
            self.assertTrue(-8 <= data['gap'] <= 12, (fragment, state, data))  # the surface may run a few points under the glass tab bar, which grows with the text size, but never float above it

    def test_fact_card_action_holds_4_5_to_1_in_every_palette_and_lead(self):
        measure = """
const parse=(c)=>{let m=c.match(/color\\(srgb ([\\d.e-]+) ([\\d.e-]+) ([\\d.e-]+)/);if(m)return [+m[1]*255,+m[2]*255,+m[3]*255];m=c.match(/rgba?\\(([^)]+)\\)/);return m[1].split(/[ ,\\/]+/).slice(0,3).map(Number)};
const lum=([r,g,b])=>{const f=v=>{v/=255;return v<=.03928?v/12.92:Math.pow((v+.055)/1.055,2.4)};return .2126*f(r)+.7152*f(g)+.0722*f(b)};
const out={};
for(const scr of ['overview','analytics'])for(const dark of [false,true])for(const lead of ['paper','ink'])for(const pal of PALS.map((p)=>p[0])){
 S.screen=scr;S.dark=dark;S.lead=lead;S.pal=pal;render();
 const a=document.querySelector('.fcard .act'),st=getComputedStyle(a),x=lum(parse(st.color)),y=lum(parse(st.backgroundColor));
 out[[scr,dark,lead,pal].join('/')]=(Math.max(x,y)+.05)/(Math.min(x,y)+.05);
}
return out;"""
        data = chrome_probe('screen=overview', '', measure)
        self.assertEqual(len(data), 8 * len(PALETTE_IDS))
        self.assertEqual({key: value for key, value in data.items() if value < 4.5}, {})

    def test_ask_ai_scope_capsule_is_a_capsule_and_holds_4_5_to_1_in_every_case(self):
        measure = """
const parse=(c)=>{let m=c.match(/color\\(srgb ([\\d.e-]+) ([\\d.e-]+) ([\\d.e-]+)(?: \\/ ([\\d.e-]+))?/);if(m)return [+m[1]*255,+m[2]*255,+m[3]*255,m[4]===undefined?1:+m[4]];m=c.match(/rgba?\\(([^)]+)\\)/);const p=m[1].split(/[ ,\\/]+/).map(Number);return [p[0],p[1],p[2],p.length>3?p[3]:1]};
const lum=([r,g,b])=>{const f=v=>{v/=255;return v<=.03928?v/12.92:Math.pow((v+.055)/1.055,2.4)};return .2126*f(r)+.7152*f(g)+.0722*f(b)};
const over=(top,base)=>top.slice(0,3).map((v,i)=>v*top[3]+base[i]*(1-top[3]));
const out={};
for(const dark of [false,true])for(const lead of ['paper','ink'])for(const pal of PALS.map((p)=>p[0])){
 S.screen='analytics';S.dark=dark;S.lead=lead;S.pal=pal;UI.page='ai';UI.aiState='idle';render();
 const a=document.querySelector('.aiscope'),st=getComputedStyle(a),base=parse(getComputedStyle(document.querySelector('.lead')).backgroundColor);
 const bg=over(parse(st.backgroundColor),base),x=lum(parse(st.color)),y=lum(bg);
 out[[dark,lead,pal].join('/')]={ratio:(Math.max(x,y)+.05)/(Math.min(x,y)+.05),radius:st.borderRadius,height:a.getBoundingClientRect().height};
}
return out;"""
        data = chrome_probe('screen=analytics', '', measure)
        self.assertEqual(len(data), 4 * len(PALETTE_IDS))
        self.assertEqual({key: value for key, value in data.items() if value['ratio'] < 4.5}, {})
        self.assertEqual({key: value for key, value in data.items() if not value['radius'].startswith(('999', '22'))}, {})  # a capsule, not the 14 pt lead button
        self.assertEqual({key: value for key, value in data.items() if value['height'] < 44}, {})

    def test_the_scope_capsule_rule_wins_over_the_lead_button_rule(self):
        text = MOCKUP.read_text()
        self.assertIn('.lead>button.aiscope{', text)
        self.assertNotRegex(text, r'(?m)^\.aiscope\{')

    def test_empty_answer_has_no_records_claim_and_no_records_pill(self):
        data = browser("""
const scroll = page.document.getElementById('scroll');
console.log(JSON.stringify({pill: scroll.querySelectorAll('[data-action="ai-records"]').length, text: scroll.textContent}));
""", "selectReviewScenario('empty'); S.screen = 'analytics'; UI.page = 'ai'; UI.aiState = 'example'; UI.aiAsked = tr(AN_AI_SPEND)")
        self.assertEqual(data['pill'], 0)
        self.assertNotIn('0 actual', data['text'])
        self.assertIn('Answer', data['text'])

    def test_sending_an_empty_question_is_a_no_op_so_no_answer_lacks_a_question(self):
        data = browser("""
page.document.getElementById('ai-query').value = '   ';
page.document.querySelector('[data-action="ai-submit"]').click();
const scroll = page.document.getElementById('scroll');
console.log(JSON.stringify({state: page.run('UI.aiState'), asked: page.run('UI.aiAsked'), bubbles: scroll.querySelectorAll('.aiq').length, status: scroll.querySelectorAll('.aiprog').length}));
""", "ST.ai.route = 'device'; S.screen = 'analytics'; UI.page = 'ai'; UI.aiState = 'idle'")
        self.assertEqual(data, {'state': 'idle', 'asked': '', 'bubbles': 0, 'status': 0})

    def test_fact_card_action_name_keeps_the_new_state_until_the_insight_opens(self):
        data = browser("""
const label = () => page.document.querySelector('.fcard .act').getAttribute('aria-label');
const out = {before: label()};
page.run("AN.seen.add('laptop'); render()");
out.after = label();
console.log(JSON.stringify(out));
""", "S.screen = 'overview'")
        self.assertEqual(data, {'before': 'Open the insight: Laptop plan, New', 'after': 'Open the insight: Laptop plan'})

    def test_story_source_rows_carry_the_exact_share_and_the_days_left(self):
        data = browser("""
console.log(JSON.stringify(page.document.getElementById('scroll').querySelectorAll('.page .sec .row').map(r => r.textContent)));
""", "UI.page = 'story:september'")
        rows = ' | '.join(data)
        self.assertRegex(rows, r'54\.60\s?%[^|]*Share of expense')
        self.assertRegex(rows, r'Days covered[^|]*6 days left')

    def test_hidden_analytics_reaches_the_hidden_insights_and_the_hidden_story(self):
        data = browser("""
const doc = page.document, text = () => doc.getElementById('scroll').textContent;
const out = {screen: text(), fcard: doc.querySelectorAll('.fcard').length, fill: doc.querySelectorAll('.fcard .ftrk i').length, track: doc.querySelectorAll('.fcard .ftrk').length,
  rows: doc.querySelectorAll('.an-fact-rows .row').map(r => r.querySelector('.t').textContent), story: doc.querySelectorAll('[data-action="story-page"]').length};
doc.querySelector('[data-action="story-page"]').click();
out.storyText = text(); out.storyParas = doc.querySelectorAll('.story-p').map(x => x.textContent);
page.run("UI.page = null; render()");
doc.querySelector('[data-action="insight-page:subscriptions"]').click();
out.subs = text();
console.log(JSON.stringify(out));
""", "hiddenAmounts = true; S.screen = 'analytics'")
        self.assertEqual((data['fcard'], data['fill'], data['track'], data['story']), (1, 0, 1, 1))
        self.assertEqual(len(data['rows']), 2)  # the share row names a category chosen by rank and its percent, so it does not show; the status row is not an insight (AS-14); Personal facts is a row (AS-15)
        self.assertNotIn('Housing', data['screen'])
        self.assertNotRegex(data['screen'], r'€\d|\d\s?%|\d+\s?h\b')
        self.assertEqual(data['storyParas'], ['This story shows amounts. Amounts are hidden.'])
        self.assertNotRegex(data['storyText'], r'€\d')
        self.assertNotRegex(data['subs'], r'€\d')


SHORTFALL = "{const i = scenarioInput('normal'); i.ledger.forEach(x => { if (x.id === 'salary') x.amount = '900.00'; }); clearLedgerEdits(); D = deriveFixture(i);}"


class FlowDiagramTests(unittest.TestCase):
    """Signature move 5: Flow is a diagram with an Income node, category nodes, Other, a neutral Difference node, and flat bands."""

    def test_flow_draws_the_nodes_and_flat_bands_and_the_list_moves_behind_show_as_list(self):
        data = browser("""
const doc = page.document, scroll = doc.getElementById('scroll');
const nodes = scroll.querySelectorAll('.flow-n').map(n => n.getAttribute('style'));
const labels = scroll.querySelectorAll('.flow-node').map(b => ({name: b.querySelector('.fn-name').textContent, amount: b.querySelector('.fn-amt').textContent, action: b.getAttribute('data-action')}));
const out = {nodes, labels, bands: scroll.querySelectorAll('.flow-band').length, bandStyles: scroll.querySelectorAll('.flow-band').filter(b => b.getAttribute('style')).length,
  inlineList: scroll.querySelectorAll('.preview-summary').length, head: scroll.querySelectorAll('.flow-src').map(x => x.textContent), cashColumns: scroll.querySelectorAll('.cash-svg').length};
doc.querySelector('[data-action="flow-list"]').click();
const dialog = doc.querySelector('[role="dialog"]').textContent;
out.sheet = [dialog.includes('Pooled income'), dialog.includes('Records do not link an income source'), dialog.includes('€2,031.78')];
console.log(JSON.stringify(out));
""", "UI.flow = 'Flow'")
        self.assertEqual(data['nodes'], ['fill:var(--cash-pos)'] + ['fill:var(--c-housing)', 'fill:var(--c-groceries)', 'fill:var(--c-eating)', 'fill:var(--c-transport)', 'fill:var(--neutral)', 'fill:var(--cash-ink)'])
        self.assertEqual([(x['name'], x['amount'], x['action']) for x in data['labels']], [
            ('Housing', '€752.50', 'category:housing'), ('Groceries', '€243.10', 'category:groceries'), ('Eating out', '€168.40', 'category:eating'),
            ('Transport', '€96.22', 'category:transport'), ('Other', '€118.00', 'flow-other'), ('Difference', '+€2,031.78', 'detail')])
        self.assertEqual((data['bands'], data['bandStyles'], data['inlineList'], data['cashColumns']), (6, 0, 0, 0))
        self.assertEqual(data['head'], ['Income€3,410.00', 'Expense€1,378.22'])
        self.assertEqual(data['sheet'], [True, True, True])

    def test_node_heights_are_proportional_and_labels_are_44_pt_buttons_inside_the_plot(self):
        data = browser("""
const scroll = page.document.getElementById('scroll');
const rects = scroll.querySelectorAll('.flow-n').map(n => [Number(n.getAttribute('x')), Number(n.getAttribute('height')), Number(n.getAttribute('y'))]);
const slots = scroll.querySelectorAll('.flow-labels li').map(li => { const m = /top:([\\d.]+)px;height:([\\d.]+)px/.exec(li.getAttribute('style')); return [Number(m[1]), Number(m[2])]; });
console.log(JSON.stringify({rects, slots, plot: Number(scroll.querySelector('.flow-plot').getAttribute('style').match(/height:([\\d.]+)px/)[1]), svg: scroll.querySelector('.flow-svg').getAttribute('viewBox')}));
""", "UI.flow = 'Flow'")
        income, right = data['rects'][0], [r[:2] for r in data['rects'][1:]]
        self.assertEqual(income[0], 0)
        self.assertAlmostEqual(income[1], sum(h for _, h in right), places=1)
        self.assertLessEqual(data['plot'], 284 * 1.25 + 0.01, 'the column grows by at most a quarter over the base plot')
        for (_, h, y), (top, height) in zip(data['rects'][1:], data['slots']):
            self.assertAlmostEqual(y + h / 2, top + height / 2, delta=0.05, msg='each label is centered on its node, so a small node keeps its label beside it')
        self.assertTrue(all(h >= 8 for _, h in right))
        scale = right[0][1] / 752.50
        self.assertAlmostEqual(right[-1][1], 2031.78 * scale, delta=1.5)  # Difference is proportional; the small nodes sit near the minimum
        self.assertEqual(len({x for x, _ in right}), 1)
        for (top, height), (next_top, _) in zip(data['slots'], data['slots'][1:]):
            self.assertGreaterEqual(height, 44)
            self.assertLessEqual(top + height, next_top)
        self.assertGreaterEqual(data['slots'][0][0], 0)
        self.assertLessEqual(data['slots'][-1][0] + data['slots'][-1][1], data['plot'])
        self.assertTrue(data['svg'].startswith('0 0 400 '))

    def test_accessible_summary_and_node_order(self):
        data = browser("""
const scroll = page.document.getElementById('scroll');
const group = scroll.querySelector('.flow-plot');
console.log(JSON.stringify({role: group.getAttribute('role'), label: group.getAttribute('aria-label'), summary: scroll.querySelector('#' + group.getAttribute('aria-describedby')).textContent,
  svg: scroll.querySelector('.flow-svg').getAttribute('aria-hidden'), order: scroll.querySelectorAll('.flow-labels li button').map(b => b.querySelector('.fn-name').textContent), list: scroll.querySelectorAll('.flow-labels').length}));
""", "UI.flow = 'Flow'")
        self.assertEqual((data['role'], data['svg'], data['list']), ('group', 'true', 1))
        self.assertIn('Flow diagram', data['label'])
        self.assertEqual(data['summary'], 'Income €3,410.00 is pooled and flows to Housing €752.50, Groceries €243.10, Eating out €168.40, Transport €96.22 and Other €118.00. The difference is +€2,031.78.')
        self.assertEqual(data['order'], ['Housing', 'Groceries', 'Eating out', 'Transport', 'Other', 'Difference'])

    def test_a_shortfall_is_a_neutral_source_node_and_the_difference_node_is_absent(self):
        for setup, income in ((SHORTFALL, '€1,110.00'), ("selectReviewScenario('negative')", '€0.00')):
            data = browser("""
const scroll = page.document.getElementById('scroll');
const nodes = scroll.querySelectorAll('.flow-n').map(n => [Number(n.getAttribute('x')), n.getAttribute('style')]);
console.log(JSON.stringify({nodes, names: scroll.querySelectorAll('.flow-labels li button').map(b => b.querySelector('.fn-name').textContent), head: scroll.querySelectorAll('.flow-left .flow-src').map(x => x.textContent),
  summary: scroll.querySelector('#flow-summary').textContent}));
""", "UI.flow = 'Flow'; " + setup)
            self.assertNotIn('Difference', data['names'])
            self.assertIn('fill:var(--cash-ink)', [style for x, style in data['nodes'] if x == 0][-1])
            self.assertEqual(data['head'][0], 'Income' + income)
            self.assertTrue(data['head'][1].startswith('Shortfall€'))
            self.assertIn('is above income', data['summary'])

    def test_hidden_mode_keeps_neutral_tracks_and_hides_marks_amounts_and_names(self):
        outputs = []
        for setup in ("selectReviewScenario('hidden')", "selectReviewScenario('negative'); hiddenAmounts = true"):
            data = browser("""
const scroll = page.document.getElementById('scroll');
const chart = scroll.querySelector('.flow-chart');
console.log(JSON.stringify({role: chart.getAttribute('role'), label: chart.getAttribute('aria-label'), tracks: scroll.querySelectorAll('.flow-track').length, marks: scroll.querySelectorAll('.flow-n, .flow-band, .flow-leader').length,
  buttons: scroll.querySelectorAll('.flow-chart button').length, text: chart.textContent, html: chart.innerHTML.replace(/top:[\\d.]+px/, '')}));
""", "UI.flow = 'Flow'; " + setup)
            self.assertEqual(data['role'], 'img')
            self.assertEqual(data['label'], 'Amounts are hidden; neutral chart tracks only')
            self.assertEqual((data['tracks'], data['marks'], data['buttons']), (7, 0, 0))
            self.assertEqual(data['text'], 'IncomeExpenseDifference')
            self.assertNotRegex(data['text'], r'€|Housing|Shortfall')
            outputs.append(data['html'])
        self.assertEqual(outputs[0], outputs[1])  # the sign of the difference never changes the hidden diagram

    def test_flow_holds_in_russian_and_in_every_text_size_and_width(self):
        for variant in ("S.lang = 'ru'", "S.size = 'xxL'", "S.profile = 'compact'", "S.dark = true", "S.lead = 'ink'", "S.pal = 'stone'"):
            data = browser("""
const scroll = page.document.getElementById('scroll');
console.log(JSON.stringify({nodes: scroll.querySelectorAll('.flow-n').length, bands: scroll.querySelectorAll('.flow-band').length, names: scroll.querySelectorAll('.flow-node .fn-name').map(x => x.textContent), head: scroll.querySelectorAll('.flow-src').map(x => x.textContent),
  viewBox: scroll.querySelector('.flow-svg').getAttribute('viewBox'), summary: scroll.querySelector('#flow-summary').textContent}));
""", variant + "; UI.flow = 'Flow'")
            self.assertEqual((data['nodes'], data['bands'], len(data['names'])), (7, 6, 6), variant)
            if variant == "S.lang = 'ru'":
                self.assertEqual(data['names'], ['Жильё', 'Продукты', 'Кафе и рестораны', 'Транспорт', 'Остальные', 'Разница'])
                self.assertEqual([x.replace('\u00a0', ' ') for x in data['head']], ['Доход3 410,00 €', 'Расход1 378,22 €'])
                self.assertIn('Общий доход', data['summary'])
            if variant == "S.profile = 'compact'":
                self.assertTrue(data['viewBox'].startswith('0 0 335 '))

    def test_notes_describe_the_diagram_and_mark_the_shortfall_and_hidden_layout_as_a_proposal(self):
        data = browser("""
const notes = page.document.getElementById('notes');
const p = () => { const x = notes.querySelector('[data-proposal="flow-shortfall"]'); return [x.getAttribute('data-status'), x.getAttribute('data-shown')]; };
const out = {over: p(), text: notes.textContent.includes('Flow diagram.')};
page.run("UI.flow = 'Flow'; render()");
out.flow = p();
console.log(JSON.stringify(out));
""")
        self.assertEqual(data, {'over': ['proposed', 'false'], 'text': True, 'flow': ['proposed', 'true']})

    def test_flow_adds_no_gradient(self):
        for selector in ('.flow-chart', '.flow-head', '.flow-svg', '.flow-plot', '.flow-labels li', '.flow-node'):
            self.assertNotIn('gradient', css_rule(selector), selector)
        css = MOCKUP.read_text()
        for rule in re.findall(r'(?m)^[^\n]*\.(?:flow-band|flow-track|flow-leader|fn-name|fn-amt)[^\n]*$', css):
            self.assertNotRegex(rule, r'gradient|mask')
        source = browser("console.log(JSON.stringify(page.run('flowChart.toString() + hiddenFlowChart.toString() + flowModel.toString()')));")
        self.assertNotRegex(source, r'gradient|mask')
        self.assertEqual(len(re.findall(r'<linearGradient|<radialGradient', css)), 0)

    def test_flow_geometry_in_a_browser(self):
        cases = (('screen=overview', ''), ('screen=overview&size=xxL&lang=ru&profile=compact', ''), ('screen=overview&mode=dark', SHORTFALL))
        measure = """
const plot = document.querySelector('.flow-plot').getBoundingClientRect();
const labels = [...document.querySelectorAll('.flow-node')].map(b => b.getBoundingClientRect());
const svg = document.querySelector('.flow-svg').getBoundingClientRect();
const style = getComputedStyle(document.querySelector('.flow-band'));
return {plotW: plot.width, svgW: svg.width, heights: labels.map(r => r.height), inside: labels.every(r => r.left >= plot.left - 1 && r.right <= plot.right + 1 && r.top >= plot.top - 1 && r.bottom <= plot.bottom + 1),
  overlap: labels.some((r, i) => i && r.top < labels[i - 1].bottom - 0.5), fill: style.fill, image: style.backgroundImage, scroll: document.documentElement.scrollWidth <= window.innerWidth};
"""
        for (fragment, _), data in zip(cases, chrome_cases([(fragment, setup + "UI.flow='Flow';render();", measure) for fragment, setup in cases]), strict=True):
            self.assertAlmostEqual(data['plotW'], data['svgW'], delta=1, msg=fragment)
            self.assertTrue(all(h >= 43.5 for h in data['heights']), (fragment, data['heights']))
            self.assertTrue(data['inside'], fragment)
            self.assertFalse(data['overlap'], fragment)
            self.assertEqual(data['image'], 'none')
            self.assertNotIn('gradient', data['fill'])


class CalendarTileLanguageTests(unittest.TestCase):
    """Signature move 6: the Planning week strip, the month grid, and the Overview runway draw a day with one tile."""
    STUBS = """
const proto = Object.getPrototypeOf(page.document), calls = [];
proto.getBoundingClientRect = function () { return {top: this.getAttribute('id') === 'planning-calendar' ? 500 : 900}; };
proto.animate = function (frames, options) { calls.push([this.dataset.day || this.tagName, options.duration, frames.length, options.easing]); return {cancel() {}, finished: new Promise(() => {})}; };
"""

    def test_the_week_strip_is_built_from_the_month_grid_tile(self):
        data = browser("""
const strip = page.document.querySelector('#planning-calendar');
const tiles = strip.children;
const info = tiles.map(t => ({tag: t.tagName, cls: t.getAttribute('class'), day: t.dataset.day, disabled: t.disabled, pressed: t.getAttribute('aria-pressed'), action: t.dataset.action || '',
  disc: t.querySelectorAll('.disc').length, label: t.getAttribute('aria-label')}));
page.run("UI.sheet = null; monthSheet()");
const grid = page.document.querySelector('#month-grid');
console.log(JSON.stringify({info, inCal: strip.parentElement.matches('.cal'), old: page.document.querySelectorAll('.week, .dots').length, gridCls: grid.children.find(t => t.dataset.day === '2026-09-26').getAttribute('class')}));
""", "S.screen = 'planning'")
        self.assertTrue(data['inCal'])
        self.assertEqual(data['old'], 0)
        self.assertEqual([t['day'] for t in data['info']], ['2026-09-21', '2026-09-22', '2026-09-23', '2026-09-24', '2026-09-25', '2026-09-26', '2026-09-27'])
        self.assertTrue(all(t['tag'] == 'BUTTON' and t['cls'].split()[0] == 'c' for t in data['info']))
        by_day = {t['day']: t for t in data['info']}
        self.assertEqual(by_day['2026-09-26']['cls'], data['gridCls'].replace(' wk', ''), 'the strip and the grid draw a day with the same classes')
        self.assertIn('tint', by_day['2026-09-26']['cls'])
        self.assertEqual(by_day['2026-09-26']['disc'], 1)
        self.assertEqual(by_day['2026-09-26']['pressed'], 'true', 'the next day with a planned payment is selected by default (audit PC-27)')
        self.assertEqual(by_day['2026-09-24']['pressed'], 'false')
        self.assertIn('today', by_day['2026-09-24']['cls'])
        self.assertIn('Saturday, 26 Sep', by_day['2026-09-26']['label'])
        self.assertIn('1 planned item', by_day['2026-09-26']['label'])

    def test_days_before_today_are_inactive_and_cannot_be_selected(self):
        for start, past in (('monday', ['2026-09-21', '2026-09-22', '2026-09-23']), ('sunday', ['2026-09-20', '2026-09-21', '2026-09-22', '2026-09-23'])):
            data = browser("""
const tiles = page.document.querySelector('#planning-calendar').children;
const out = {disabled: tiles.filter(t => t.disabled).map(t => t.dataset.day), actions: tiles.filter(t => t.disabled && t.dataset.action).length,
  labels: tiles.filter(t => t.disabled).map(t => t.getAttribute('aria-label')), first: page.document.querySelector('.cal .wd .w').dataset.weekday};
page.run("handleAction('agenda-day:2026-09-21', {dataset: {}})");
out.selected = page.run('agendaSel()');
console.log(JSON.stringify(out));
""", f"S.screen = 'planning'; S.weekStart = '{start}'")
            self.assertEqual(data['disabled'], past)
            self.assertEqual(data['actions'], 0)
            self.assertTrue(all('past day' in label for label in data['labels']))
            self.assertEqual(data['selected'], '2026-09-26', 'a past day does not change the selection, which stays on the next day with a payment (audit PC-27)')
            self.assertEqual(data['first'], '1' if start == 'monday' else '0')

    def test_a_week_in_october_keeps_every_day_selectable_and_marks_the_same_row_in_the_grid(self):
        for start, first in (('monday', '2026-09-28'), ('sunday', '2026-09-27')):
            data = browser("""
page.run("handleAction('agenda-day:2026-10-01', {dataset: {}})");
const strip = page.document.querySelector('#planning-calendar').children;
page.run("monthSheet()");
const marked = page.document.querySelector('#month-grid').children.filter(t => t.classList.contains('wk')).map(t => t.dataset.day);
console.log(JSON.stringify({strip: strip.map(t => t.dataset.day), active: strip.filter(t => t.dataset.action).length, marked, range: page.document.querySelector('.agenda-controls b').textContent}));
""", f"S.screen = 'planning'; S.weekStart = '{start}'")
            self.assertEqual(data['strip'][0], first)
            self.assertEqual(data['active'], 7)
            self.assertEqual(data['marked'], data['strip'], 'the grid marks the strip week as one row')

    def test_expand_is_a_plain_text_button_and_the_label_shows_the_week_range(self):
        for lang, name, prefix in (('en', 'Expand', ''), ('ru', 'Развернуть', 'с ')):
            data = browser("""
const button = page.document.querySelector('[data-action="agenda-expand"]');
console.log(JSON.stringify({cls: button.getAttribute('class'), text: button.textContent, svg: button.querySelectorAll('svg.sf').length, haspopup: button.getAttribute('aria-haspopup'),
  range: page.document.querySelector('.agenda-controls b').textContent, miniLeft: page.document.querySelectorAll('.agenda-controls .btn-mini').length}));
""", f"S.screen = 'planning'; S.lang = '{lang}'")
            self.assertEqual(data['cls'], 'btn-text')
            self.assertEqual(data['text'], name)
            self.assertEqual(data['svg'], 1)
            self.assertEqual(data['haspopup'], 'dialog')
            self.assertEqual(data['miniLeft'], 0)
            self.assertTrue(data['range'].startswith(prefix) and ('21 Sep to 27 Sep' == data['range'] if lang == 'en' else ' по ' in data['range']), data['range'])
        css = css_rule('.btn-text')
        self.assertIn('min-height:44px', css)
        self.assertIn('min-width:44px', css)
        self.assertNotIn('box-shadow', css)

    def test_overview_runway_shows_fourteen_tiles_with_one_label_for_every_item(self):
        data = browser("""
const runway = page.document.querySelector('.runway');
const tiles = runway.querySelectorAll('.grid .c');
console.log(JSON.stringify({role: runway.getAttribute('role'), label: runway.getAttribute('aria-label'), count: tiles.length, tint: tiles.filter(t => t.classList.contains('tint')).length,
  discs: runway.querySelectorAll('.disc').length, first: tiles[0].getAttribute('class'), numbers: tiles.map(t => t.textContent.trim()), hiddenKids: runway.children.map(c => c.getAttribute('aria-hidden')),
  controls: runway.querySelectorAll('button').length}));
""", "S.screen = 'overview'; S.runway = 'on'")
        self.assertEqual(data['role'], 'img')
        self.assertEqual(data['count'], 14)
        self.assertEqual(data['tint'], 6)
        self.assertEqual(data['discs'], 6)
        self.assertIn('today', data['first'])
        self.assertEqual(data['numbers'][:3], ['24', '25', '26'])
        self.assertEqual(data['numbers'][-1], '7')
        self.assertEqual(data['controls'], 0)
        self.assertEqual(data['hiddenKids'], ['true', 'true'])
        for fragment in ('Next 14 days, 24 Sep to 7 Oct', 'Sat 26 Sep 1 planned item', 'Thu 1 Oct 1 planned item', 'Wed 7 Oct 1 planned item', '702.00'):
            self.assertIn(fragment, data['label'])
        self.assertEqual(data['label'].count('planned item'), 6)

    def test_runway_in_russian_and_in_hidden_mode(self):
        ru = browser("console.log(JSON.stringify(page.document.querySelector('.runway').getAttribute('aria-label')))", "S.screen = 'overview'; S.lang = 'ru'; S.runway = 'on'")
        self.assertTrue(ru.startswith('Ближайшие 14 дней, с '), ru)
        self.assertIn('плановый платёж', ru)
        hidden = browser("""
const runway = page.document.querySelector('.runway');
console.log(JSON.stringify({label: runway.getAttribute('aria-label'), tint: runway.querySelectorAll('.tint').length, rows: runway.parentElement.querySelectorAll('.row').length}));
""", "S.screen = 'overview'; hiddenAmounts = true; S.runway = 'on'")
        self.assertIn('Next 14 days', hidden['label'])
        self.assertEqual(hidden['label'].count('planned item'), 6)
        self.assertNotRegex(hidden['label'], r'\d{2,}\.\d{2}|\u20ac|EUR|\u2022')
        self.assertEqual(hidden['tint'], 6, 'the schedule stays: only the amounts are hidden')
        self.assertEqual(hidden['rows'], 3)

    def test_runway_with_nothing_planned_keeps_the_tiles_and_says_so(self):
        data = browser("""
const runway = page.document.querySelector('.runway');
console.log(JSON.stringify({count: runway.querySelectorAll('.grid .c').length, tint: runway.querySelectorAll('.tint').length, label: runway.getAttribute('aria-label')}));
""", "S.screen = 'overview'; D.upcoming = []; S.runway = 'on'")
        self.assertEqual(data['count'], 14)
        self.assertEqual(data['tint'], 0)
        self.assertEqual(data['label'], 'Next 14 days, 24 Sep to 7 Oct: nothing planned')

    def test_the_month_grid_opens_from_the_strip_and_reduce_motion_is_immediate(self):
        data = browser(self.STUBS + MOTION_TOKENS + """
page.run("window.matchMedia = () => ({matches: false})");
page.run("monthSheet()");
const moving = calls.filter(c => c[1] === 350), fading = calls.filter(c => c[1] === 200);
const out = {moving: moving.map(c => c[0]), fading: fading.length, easing: [...new Set(calls.map(c => c[3]))]};
calls.length = 0;
page.run("UI.sheet = null; render(); window.matchMedia = () => ({matches: true})");
page.run("monthSheet()");
out.reduced = calls.length;
console.log(JSON.stringify(out));
""", "S.screen = 'planning'")
        self.assertEqual(data['moving'], ['2026-09-21', '2026-09-22', '2026-09-23', '2026-09-24', '2026-09-25', '2026-09-26', '2026-09-27'])
        self.assertGreater(data['fading'], 0)
        self.assertEqual(data['easing'], [motion_tokens()['--mo-ease']], 'every tile and fade reads the shared settle curve')
        self.assertEqual(data['reduced'], 0, 'Reduce Motion shows the sheet at once')

    def test_the_transition_has_no_overshoot(self):
        source = browser("console.log(JSON.stringify(page.run('landWeek.toString()')))")
        self.assertIn('prefersReducedMotion()', source)
        self.assertNotRegex(source, r'cubic-bezier|ease-out|duration:\s*\d', 'the curve and the times are the --mo-* tokens')
        self.assertLessEqual(bezier_peak(motion_tokens()['--mo-ease']), 1e-9)

    def test_notes_and_decisions_state_what_is_applied_and_what_is_proposed(self):
        data = browser("""
const notes = page.document.getElementById('notes');
const p = notes.querySelector('[data-proposal="upcoming-runway"]');
console.log(JSON.stringify({status: p.getAttribute('data-status'), shown: p.getAttribute('data-shown'), tiles: notes.textContent.includes('Calendar tiles.')}));
""", "S.screen = 'overview'; S.runway = 'on'")
        self.assertEqual(data, {'status': 'proposed', 'shown': 'true', 'tiles': True})
        planning = browser("console.log(JSON.stringify(page.document.getElementById('notes').querySelector('[data-proposal=\"upcoming-runway\"]').getAttribute('data-shown')))", "S.screen = 'planning'")
        self.assertEqual(planning, 'false')
        index = (ROOT / 'docs/design/index.html').read_text()
        self.assertRegex(index, r"state: 'applied', item: 'Calendar tile language by the 2026-10-08 audit \(signature move 6\)")
        self.assertRegex(index, r"state: 'proposal', item: 'Overview Upcoming runway \(signature move 6\)[^\n]*note: 'DESIGN.md \u00a74")

    def test_the_tile_language_adds_no_gradient(self):
        for selector in ('.cal.weekrow', '.cal.runway', '.cal.runway .wd,.cal.runway .grid', '.cal.runway .c', '.cal.runway .c .disc', '.cal .c.past:disabled', '.btn-text', '.agenda-controls b'):
            self.assertNotIn('gradient', css_rule(selector), selector)
        source = browser("console.log(JSON.stringify(page.run('calTile.toString() + agendaWeek.toString() + agendaCalendar.toString() + upcomingRunway.toString() + monthGrid.toString() + landWeek.toString()')));")
        self.assertNotRegex(source, r'gradient|mask')
        css = MOCKUP.read_text()
        for line in css.splitlines():
            if re.search(r'\.cal\b|\.btn-text', line):
                self.assertNotRegex(line, r'gradient|mask-image')

    def test_tiles_fit_and_meet_the_hit_area_in_a_browser(self):
        planning = ('screen=planning', 'screen=planning&size=xxL&lang=ru&profile=compact&weekStart=sunday')
        overview = ('screen=overview', 'screen=overview&size=xxL&lang=ru&profile=compact')
        strip = """
const strip = document.querySelector('#planning-calendar'), tiles = [...strip.children], box = strip.getBoundingClientRect();
const button = document.querySelector('[data-action="agenda-expand"]').getBoundingClientRect();
return {n: tiles.length, h: tiles.map(t => t.getBoundingClientRect().height), w: tiles.map(t => t.getBoundingClientRect().width), inside: tiles.every(t => t.getBoundingClientRect().right <= box.right + 1),
  button: [button.width, button.height], scroll: document.documentElement.scrollWidth <= window.innerWidth, image: getComputedStyle(tiles[3]).backgroundImage};
"""
        runway = """
const runway = document.querySelector('.runway'), box = runway.getBoundingClientRect(), tiles = [...runway.querySelectorAll('.grid .c')].map(t => t.getBoundingClientRect());
const rows = document.querySelector('.runway ~ .rows').getBoundingClientRect();
return {n: tiles.length, inside: tiles.every(r => r.left >= box.left - 1 && r.right <= box.right + 1), w: Math.min(...tiles.map(r => r.width)), rowsBelow: rows.top >= box.bottom, scroll: document.documentElement.scrollWidth <= window.innerWidth};
"""
        results = chrome_cases([(fragment, "", strip) for fragment in planning] + [(fragment, "S.runway = 'on'; render();", runway) for fragment in overview])
        for fragment, data in zip(planning, results[:len(planning)], strict=True):
            self.assertEqual(data['n'], 7, fragment)
            self.assertTrue(all(h >= 44 for h in data['h']), (fragment, data['h']))
            self.assertTrue(all(w >= 40 for w in data['w']), (fragment, data['w']))
            self.assertTrue(data['inside'] and data['scroll'], fragment)
            self.assertGreaterEqual(data['button'][0], 44)
            self.assertGreaterEqual(data['button'][1], 44)
            self.assertEqual(data['image'], 'none')
        for fragment, data in zip(overview, results[len(planning):], strict=True):
            self.assertEqual(data['n'], 14, fragment)
            self.assertTrue(data['inside'] and data['rowsBelow'] and data['scroll'], (fragment, data))
            self.assertGreaterEqual(data['w'], 20, fragment)


def motion_tokens():
    """The --mo-* custom properties declared on :root: the single definition of the motion durations and curves."""
    root = re.search(r'(?m)^:root\{(.*?)^\}', MOCKUP.read_text(), re.S).group(1)
    return {name: value.strip() for name, value in re.findall(r'(--mo-[\w-]+)\s*:\s*([^;]+);', root)}


def bezier_peak(curve):
    """The largest value a cubic-bezier easing reaches above 1, as a fraction of the travel."""
    x1, y1, x2, y2 = [float(v) for v in re.search(r'cubic-bezier\(([^)]*)\)', curve).group(1).split(',')]
    points = [i / 2000 for i in range(2001)]
    return max(3 * (1 - t) ** 2 * t * y1 + 3 * (1 - t) * t ** 2 * y2 + t ** 3 for t in points) - 1


def motion_cases(cases, wait=600, flags=()):
    """Run each (fragment, setup, measure) case in headless Chrome, with script errors kept, and return what each measure returns after wait ms of virtual time."""
    return chrome_cases(cases, wait=wait, budget=5000, prelude=ANIMS, keep_errors=True, flags=flags)


def motion_probe(fragment, setup, measure, wait=600, flags=()):
    """Run one motion case; see motion_cases."""
    return motion_cases([(fragment, setup, measure)], wait=wait, flags=flags)[0]


ANIMS = ("window.anims=()=>document.getAnimations().map(a=>{const t=a.effect.target,k=t.className&&t.className.baseVal!==undefined?t.className.baseVal:t.className,g=a.effect.getTiming();"
         "return {cls:String(k),duration:g.duration,delay:g.delay,easing:g.easing,props:[...new Set(a.effect.getKeyframes().flatMap(f=>Object.keys(f)).filter(x=>!['offset','easing','composite','computedOffset'].includes(x)))]}});")
MOTION_TOKENS = """
page.run('globalThis.TOKENS = ' + JSON.stringify(__TOKENS__) + "; document.documentElement = {}; window.matchMedia = () => ({matches: false}); window.getComputedStyle = () => ({getPropertyValue: (name) => TOKENS[name] || '', backgroundColor: 'rgb(0, 0, 0)', boxShadow: 'none', borderTopLeftRadius: '50px'})");
""".replace('__TOKENS__', json.dumps(motion_tokens()))
MOTION_STUBS = """
const E = page.document.createElement('div').constructor;
const calls = [];
E.prototype.animate = function (frames, options) { calls.push({cls: this.getAttribute('class') || '', frames, options}); return {cancel() {}, finished: new Promise(() => {})}; };
E.prototype.getBoundingClientRect = function () { return {left: 0, top: 0, width: 100, height: 50, right: 100, bottom: 50}; };
""" + MOTION_TOKENS


class SoftContinuityMotionTests(unittest.TestCase):
    """Signature move 7: soft continuity motion, defined once. Tokens on :root, a Motion review control, and the motions of DESIGN.md section 10 that an HTML review can show."""

    def test_the_tokens_are_defined_once_and_nothing_but_the_selection_curve_overshoots(self):
        tokens = motion_tokens()
        self.assertEqual({k: v for k, v in tokens.items() if k.startswith('--mo-dur')},
                         {'--mo-dur-fast': '.12s', '--mo-dur-short': '.2s', '--mo-dur-medium': '.35s', '--mo-dur-long': '.45s', '--mo-dur-reduced': '.1s'})
        self.assertEqual(tokens['--mo-scan-cycle'], '1.2s')
        self.assertNotIn('--mo-dur-scan', tokens, 'the processing cycle is separate from transition durations')
        self.assertEqual({k: v for k, v in tokens.items() if k.startswith('--mo-ease')},
                         {'--mo-ease': 'cubic-bezier(.22,.61,.36,1)', '--mo-ease-select': 'cubic-bezier(.3,1.2,.5,1)', '--mo-ease-scan': 'linear'})
        self.assertLessEqual(bezier_peak(tokens['--mo-ease']), 1e-9, 'the settle curve never passes its end value')
        peak = bezier_peak(tokens['--mo-ease-select'])
        self.assertGreater(peak, 0, 'the selection curve has a small bounce')
        self.assertLessEqual(peak, 0.03, 'about 0.1 bounce, never a large overshoot')
        text = MOCKUP.read_text()
        for token in tokens:
            self.assertEqual(len(re.findall(re.escape(token) + r'\s*:', text)), 1, token)

    def test_the_scan_sweep_uses_the_canonical_duration_and_curve(self):
        data = browser(MOTION_STUBS + """
page.document.getElementById('stage').innerHTML = '<div class="preview-sheet"><div class="rec-scan"><i class="rec-sweep"></i></div></div>';
page.run('MO.running.clear(); recSweepMount()');
console.log(JSON.stringify({runs: calls.map(({frames, options}) => ({frames, duration: options.duration, easing: options.easing, loops: options.iterations === Infinity})), registered: page.run('MO.running.size')}));
""")
        self.assertEqual(data, {'runs': [{'frames': [{'transform': 'translateY(0)'}, {'transform': 'translateY(74.0px)'}],
                                        'duration': 1200, 'easing': 'linear', 'loops': True}], 'registered': 1})

    def test_the_motion_code_reads_only_tokens(self):
        source = browser("console.log(JSON.stringify(page.run('[moAnimate, moLens, moSegments, moMorph, moSheet, moMenu, moFrame, moPrivacy, moRoll, moFigures, moPlay, cashScrub, landWeek, settleBlocks, playCoverZoom].map(String).join(\"\\\\n\")')));")
        self.assertNotRegex(source, r'cubic-bezier|linear\(|ease-out|ease-in|duration:\s*\d|delay:\s*\d', 'no curve or time literal outside the tokens')
        durations = re.findall(r"dur: '([^']+)'", source)
        self.assertGreater(len(durations), 20)
        self.assertTrue(all(d in motion_tokens() and d.startswith('--mo-dur') for d in durations), durations)
        self.assertTrue(all(e in motion_tokens() and e.startswith('--mo-ease') for e in re.findall(r"ease: '([^']+)'", source)))
        self.assertEqual(sorted(set(re.findall(r"ease: '([^']+)'", source))), ['--mo-ease-select'], 'only the lens and the thumb use the selection curve')
        for fn in ('moLens', 'moSegments'):
            body = browser(f"console.log(JSON.stringify(page.run('{fn}.toString()')));")
            self.assertIn('--mo-ease-select', body)
        for fn in ('moSheet', 'moMenu', 'moFrame', 'moRoll', 'moPrivacy'):
            self.assertNotIn('--mo-ease-select', browser(f"console.log(JSON.stringify(page.run('{fn}.toString()')));"), fn + ' does not bounce')

    def test_the_review_panel_has_a_motion_control_stored_in_the_hash(self):
        data = browser("""
const panel = () => page.document.getElementById('panel');
const out = {labels: panel().querySelectorAll('[data-act^="motion:"]').map(b => b.textContent), pressed: panel().querySelectorAll('[data-act^="motion:"]').map(b => b.getAttribute('aria-pressed')),
  attr: page.document.querySelector('.app').getAttribute('data-motion'), hash: page.location.hash};
panel().querySelector('[data-act="motion:reduced"]').click();
out.after = {attr: page.document.querySelector('.app').getAttribute('data-motion'), hash: page.location.hash, state: page.run('S.motion')};
panel().querySelector('[data-act="motion:full"]').click();
out.back = {hash: page.location.hash, state: page.run('S.motion')};
page.location.hash = '#screen=planning&motion=reduced'; page.run('readHash()'); out.read = page.run('S.motion');
page.location.hash = '#motion=bounce'; page.run('readHash()'); out.invalid = page.run('S.motion');
console.log(JSON.stringify(out));
""")
        self.assertEqual(data['labels'], ['Full (default)', 'Reduced'])
        self.assertEqual(data['pressed'], ['true', 'false'])
        self.assertEqual(data['attr'], 'full')
        self.assertNotIn('motion=', data['hash'], 'the default state is not written')
        self.assertEqual(data['after']['attr'], 'reduced')
        self.assertIn('motion=reduced', data['after']['hash'])
        self.assertEqual(data['back']['state'], 'full')
        self.assertNotIn('motion=', data['back']['hash'])
        self.assertEqual((data['read'], data['invalid']), ('reduced', 'reduced'), 'a bad value is ignored')

    def test_the_review_control_and_the_system_setting_both_reduce_motion(self):
        data = browser("""
const out = {};
page.run("window.matchMedia = () => ({matches: false})"); out.full = page.run('prefersReducedMotion()');
page.run("S.motion = 'reduced'"); out.control = page.run('prefersReducedMotion()');
page.run("S.motion = 'full'; window.matchMedia = (q) => ({matches: q.includes('reduce')})"); out.system = page.run('prefersReducedMotion()');
console.log(JSON.stringify(out));
""")
        self.assertEqual(data, {'full': False, 'control': True, 'system': True})
        css = MOCKUP.read_text()
        self.assertIn('.app[data-motion=reduced] *', css)
        self.assertRegex(css, r'@media \(prefers-reduced-motion:reduce\)\{\.app \*')

    def test_the_older_transitions_read_the_duration_token(self):
        css = MOCKUP.read_text()
        self.assertEqual(re.findall(r'transition:[^;}]*', css).count('transition:color var(--mo-dur-short)'), 2)
        self.assertFalse([t for t in re.findall(r'transition:[^;}]*', css) if re.search(r'\d(ms|s)\b', t) and 'var(' not in t])

    def test_the_scrub_readout_is_the_markup_of_the_chart_readout(self):
        data = browser("""
page.run('UI.cashSelection = 17; render()');
const shown = page.document.querySelector('.cash-readout').innerHTML;
console.log(JSON.stringify({same: page.run('cashReadout(cashDay(17))') === shown, rest: page.run('cashReadout(null)').includes('Daily average'), tag: page.document.querySelector('.cash-readout').getAttribute('aria-live')}));
""")
        self.assertEqual(data, {'same': True, 'rest': True, 'tag': None}, 'the slider value text speaks the day, so the readout is not a live region')

    def test_only_the_changed_digits_roll_after_a_period_step_and_never_on_first_view(self):
        data = browser(MOTION_STUBS + """
const out = {};
calls.length = 0; page.run('MO.seen = null; render()'); out.first = calls.length;
page.document.querySelector('[data-action="segment:Period:Week"]').click();
page.document.querySelector('[data-action="period:previous"]').click(); /* 14-20 Sep: the step from the week with the converted record changes the approximate sign, so it crossfades (taste audit 2026-10-12, BL-1) */
calls.length = 0;
page.document.querySelector('[data-action="period:previous"]').click();
const hero = page.document.querySelector('.hero');
out.digits = calls.filter(c => c.cls === 'dg-old' || c.cls === 'dg-new').map(c => ({cls: c.cls, duration: c.options.duration, easing: c.options.easing, from: JSON.stringify(c.frames[0]), to: JSON.stringify(c.frames[1])}));
out.changed = hero.querySelectorAll('.dg.ch').length; out.still = hero.querySelectorAll('.dg').length - out.changed;
out.label = hero.getAttribute('aria-label');
out.fixed = hero.querySelectorAll('.cur').map(x => x.textContent);
console.log(JSON.stringify(out));
""", "S.screen = 'analytics'")
        self.assertEqual(data['first'], 0)
        self.assertGreater(data['changed'], 0)
        self.assertGreater(data['still'], 0, 'unchanged characters do not move')
        self.assertEqual(len(data['digits']), data['changed'] * 2)
        tokens = motion_tokens()
        for item in data['digits']:
            self.assertEqual(item['duration'], 350)
            self.assertEqual(item['easing'], tokens['--mo-ease'])
            self.assertNotIn('scale', item['from'] + item['to'])
        self.assertEqual(sorted(i['to'] for i in data['digits']), sorted(['{"transform":"translateY(-0.9em)","opacity":0}', '{"transform":"none","opacity":1}'] * (len(data['digits']) // 2)))
        self.assertEqual(data['fixed'], ['€'], 'the currency never moves')
        self.assertRegex(data['label'], r'^€[\d,]+\.\d\d$', 'the spoken value is the final value at once')

    def test_a_save_rolls_once_when_the_sheet_closes_and_the_other_causes_stay_still(self):
        data = browser(MOTION_STUBS + """
const out = {}, rolls = () => calls.filter(c => c.cls === 'dg-old' || c.cls === 'dg-new').length;
page.run("handleAction('record:rent', {})"); calls.length = 0;
page.run("handleAction('record-edit', {})");
const amount = page.document.getElementById('entry-amount'); amount.value = '650'; amount.dispatchEvent({type: 'input'});  /* the records lane's edit form: Save opens a preview, Save changes writes */
page.run("handleAction('entry-save', {})");
calls.length = 0; out.beforeSave = rolls();
page.run("handleAction('rec-edit-save', {})");
out.afterSave = rolls(); out.open = !!page.document.querySelector('[role="dialog"]');
calls.length = 0; page.run('render()'); out.rerender = rolls();
page.run("S.screen = 'overview'; UI.page = null; render()"); calls.length = 0;
page.run("handleAction('privacy', {})"); page.run("handleAction('privacy', {})");
out.show = rolls();
page.run("S.screen = 'capital'; render()"); page.run("S.screen = 'overview'; render()"); out.tabReturn = rolls();
console.log(JSON.stringify(out));
""")
        self.assertEqual((data['beforeSave'], data['open']), (0, False))
        self.assertEqual(data['afterSave'] % 2, 0)
        self.assertGreater(data['afterSave'], 0)
        self.assertEqual((data['rerender'], data['show'], data['tabReturn']), (0, 0, 0), 'plays once; no motion on show after hidden mode or on a tab return')

    def test_a_save_behind_an_open_sheet_waits_for_the_close(self):
        data = browser(MOTION_STUBS + """
const out = {}, rolls = () => calls.filter(c => c.cls === 'dg-old' || c.cls === 'dg-new').length;
page.run("handleAction('record:rent', {})"); page.run("handleAction('record-edit', {})");
page.run("editRecord('rent', {amount: '-700.00'}); render()"); out.whileOpen = rolls();
page.run("UI.sheet = null; render()"); out.onClose = rolls();
console.log(JSON.stringify(out));
""")
        self.assertEqual(data['whileOpen'], 0)
        self.assertGreater(data['onClose'], 0)

    def test_reduced_motion_plays_nothing_in_either_form(self):
        for setup in ("S.motion = 'reduced'", "window.matchMedia = (q) => ({matches: q.includes('reduce')})"):
            data = browser(MOTION_STUBS + """
page.run(%s);
page.run("window.matchMedia = window.matchMedia || (() => ({matches: false}))");
page.document.querySelector('[data-action="segment:Period:Week"]').click();
calls.length = 0;
page.document.querySelector('[data-action="period:previous"]').click();
page.run("handleAction('record:rent', {})"); page.run("handleAction('record-edit', {})");
page.run("editRecord('rent', {amount: '-700.00'}); UI.sheet = null; render()");
page.run("handleAction('privacy', {})"); page.run("handleAction('privacy', {})");
console.log(JSON.stringify({names: calls.map(c => c.cls), digits: page.document.querySelectorAll('.dg').length}));
""" % json.dumps(setup), "S.screen = 'analytics'")
            self.assertEqual(data['digits'], 0, setup)
            self.assertTrue(all(name in ('mo-frame', '') or 'cash-chart' in name or 'category' in name for name in data['names']), (setup, data['names']))

    def test_no_gradient_no_mask_and_no_fading_band_in_the_motion(self):
        text = MOCKUP.read_text()
        block = text[text.index('/* ===== Soft continuity motion (signature move 7'):text.index('</style>', text.index('/* ===== Soft continuity motion (signature move 7'))]
        self.assertNotRegex(block, r'gradient|mask')
        gradient_props = re.findall(r'([\w-]+)\s*:\s*(?:repeating-)?(?:linear|radial|conic)-gradient\(', text)
        self.assertTrue(gradient_props)
        self.assertTrue(all('mask' in prop for prop in gradient_props), gradient_props)  # only scroll-edge fade masks on chrome; no painted gradient
        source = browser("console.log(JSON.stringify(page.run('[moLens, moSegments, moMorph, moSheet, moMenu, moFrame, moRoll, cashScrub].map(String).join(\"\\\\n\")')));")
        self.assertNotRegex(source, r'gradient|mask')
        for selector in ('.tab-lens', '.seg-thumb', '.cash-svg .cash-guide', '.mo-ghost', '.dg-old'):
            self.assertNotIn('gradient', css_rule(selector), selector)

    def test_corners_stay_concentric_for_the_moving_objects(self):
        # the lens is the capsule of the tab item (27 = 31 bar corner - 4 inset), the thumb is the segment button (14 = 16 - 2)
        self.assertIn('border-radius:27px', css_rule('.tab-lens'))
        self.assertIn('border-radius:14px', css_rule('.seg-thumb'))
        self.assertIn('border-radius:31px', css_rule('.tabbar'))
        self.assertIn('border-radius:27px', css_rule('.tabbar .tab-item'))

    def test_notes_decisions_and_handoff_state_what_is_applied_and_what_is_proposed(self):
        data = browser("""
const notes = page.document.getElementById('notes');
const p = notes.querySelector('[data-proposal="motion-timing"]');
console.log(JSON.stringify({status: p.getAttribute('data-status'), shown: p.getAttribute('data-shown'), motion: notes.textContent.includes('Motion. One set of tokens'), reduced: notes.textContent.includes('address key motion')}));
""")
        self.assertEqual(data, {'status': 'proposed', 'shown': 'true', 'motion': True, 'reduced': True})
        self.assertEqual(browser("console.log(JSON.stringify(page.document.getElementById('notes').querySelector('[data-proposal=\"motion-timing\"]').getAttribute('data-shown')))", "S.motion = 'reduced'"), 'false')
        index = (ROOT / 'docs/design/index.html').read_text()
        self.assertRegex(index, r"state: 'applied', item: 'Soft continuity motion by the 2026-10-08 audit \(signature move 7\)")
        self.assertRegex(index, r"state: 'proposal', item: 'Motion timing constants \(signature move 7\)[^\n]*note: 'DESIGN.md \\u00a710")
        handoff = (ROOT / 'docs/design/mockups/root-screens.handoff.md').read_text()
        self.assertIn('## Soft continuity motion (signature move 7, 2026-10-08)', handoff)
        for word in ('withAnimation', 'sensoryFeedback', 'contentTransition', 'matchedTransitionSource', 'accessibilityReduceMotion'):
            self.assertIn(word, handoff)

    # The remaining checks run in headless Chrome: the tab lens, the segment thumb, the chart frame, the sheet, the menu, and the scrub need real layout.
    def test_the_tab_lens_slides_on_the_selection_curve_and_the_screen_swaps_at_once(self):
        tokens = motion_tokens()
        data = motion_probe('screen=overview', "window.first = anims().length; document.querySelector('[data-go=capital]').click(); window.a = anims(); window.now = document.querySelector('#scroll h1').textContent;",
                            "return {first: window.first, a: window.a, now: window.now, errors: window.__errors}")
        self.assertEqual(data['errors'], [])
        self.assertEqual(data['first'], 0, 'a first view plays nothing')
        self.assertEqual(data['now'], 'Capital', 'the body swaps at once')
        lens = [a for a in data['a'] if a['cls'] == 'tab-lens']
        self.assertEqual(len(lens), 1)
        self.assertEqual((lens[0]['duration'], lens[0]['props']), (350, ['transform']))
        self.assertEqual(lens[0]['easing'], 'cubic-bezier(0.3, 1.2, 0.5, 1)')
        # a tab symbol (`sf`) may change with the selection; the screen body may not
        self.assertEqual([a['cls'] for a in data['a'] if a['cls'].split()[0] not in ('tab-lens', 'sf')], [], 'no crossfade or slide of the screen body')
        self.assertEqual(tokens['--mo-ease-select'], 'cubic-bezier(.3,1.2,.5,1)')

    def test_the_lens_leaves_one_item_with_one_pill_when_it_lands(self):
        data = motion_probe('screen=overview', "document.querySelector('[data-go=capital]').click(); window.running = anims().length; document.getAnimations().forEach(a => a.finish());",
                            "return {running: window.running, lens: document.querySelectorAll('.tab-lens').length, travel: document.querySelector('.tabbar').classList.contains('lens-travel'), pills: [...document.querySelectorAll('.tab-item')].filter(t => getComputedStyle(t, '::before').opacity === '1').length}", wait=900)
        self.assertEqual(data, {'running': 2, 'lens': 0, 'travel': False, 'pills': 1})

    def test_a_tab_change_in_reduced_motion_is_one_short_crossfade(self):
        data = motion_probe('screen=overview&motion=reduced', "document.querySelector('[data-go=capital]').click(); window.a = anims();", "return {a: window.a, errors: window.__errors}")
        self.assertEqual(data['errors'], [])
        self.assertEqual([(a['cls'], a['duration'], a['props']) for a in data['a']], [('tab-lens', 100, ['opacity'])])

    def test_the_segment_thumb_travels_and_the_chart_crossfades_inside_one_frame(self):
        data = motion_probe('screen=overview', "window.before = document.querySelector('.lead .cash-chart').getBoundingClientRect().height; document.querySelector('[data-action=\"segment:Cash flow view:Flow\"]').click(); window.a = anims(); window.hero = document.querySelector('.hero').textContent;",
                            "return {a: window.a, errors: window.__errors, hero: window.hero}")
        self.assertEqual(data['errors'], [])
        by = {}
        for a in data['a']:
            by.setdefault(a['cls'].split(' ')[0] if 'ghost' not in a['cls'] else 'ghost', []).append(a)
        thumb = by['seg-thumb'][0]
        self.assertEqual((thumb['duration'], sorted(thumb['props'])), (350, ['height', 'left', 'top', 'width']), 'the thumb also travels vertically, so a wrapped control at the larger text size does not jump')
        ghost = by['ghost'][0]
        self.assertEqual((ghost['duration'], ghost['props']), (120, ['opacity']))
        frame = [a for a in data['a'] if 'mo-frame' in a['cls']]
        self.assertEqual(sorted((a['duration'], tuple(a['props'])) for a in frame), [(200, ('opacity',)), (350, ('height',))])
        fade = [a for a in frame if a['props'] == ['opacity']][0]
        self.assertEqual(fade['delay'], 120, 'the new chart fades in as the old one leaves, with no stagger between marks')
        self.assertEqual(len(data['a']), 4, 'no animation per mark: thumb, ghost, fade, height')
        self.assertTrue(all(a['easing'] != 'cubic-bezier(0.3, 1.2, 0.5, 1)' for a in frame + [ghost]), 'the chart never bounces')
        self.assertEqual(data['hero'], '≈+€2,031.78', 'the hero, the sentence, and the scope do not move for a mode change')

    def test_the_frame_is_clean_after_the_crossfade(self):
        data = motion_probe('screen=overview', "document.querySelector('[data-action=\"segment:Cash flow view:Flow\"]').click(); document.getAnimations().forEach(a => a.finish());",
                            "return {ghosts: document.querySelectorAll('.mo-ghost').length, frame: document.querySelectorAll('.mo-frame, .mo-host').length, thumbs: document.querySelectorAll('.seg-thumb').length, chart: document.querySelectorAll('.cash-chart').length}", wait=1200)
        self.assertEqual(data, {'ghosts': 0, 'frame': 0, 'thumbs': 0, 'chart': 1})

    SAMPLE = "window.sample = (times, pick) => { const all = document.getAnimations(); all.forEach(a => a.pause()); return times.map(ms => { all.forEach(a => { a.currentTime = ms; }); return pick(ms); }); };"

    def test_no_literal_curve_or_time_is_left_in_any_motion_of_the_file(self):
        text = MOCKUP.read_text()
        script = text[text.index('<script>'):]
        self.assertEqual(re.findall(r"\b(?:duration|delay):\s*\d", script), [], 'every duration and delay is a --mo-dur token')
        self.assertEqual(re.findall(r"easing:\s*'", script), [], 'every curve is a --mo-ease token')
        self.assertNotRegex(script, r"cubic-bezier|ease-out|ease-in|linear\(")

    def test_the_old_chart_is_gone_before_the_new_chart_arrives_in_every_frame(self):
        cases = (('screen=overview', 'segment:Cash flow view:Flow'), ('screen=analytics', 'segment:Period:Week'), ('screen=capital', 'capital-range:recent'))
        setups = [(fragment, self.SAMPLE + f"""
const o = (el) => el ? Number(getComputedStyle(el).opacity) : null;
document.querySelector('[data-action="{action}"]').click();
const fade = document.getAnimations().find(a => a.effect.getTiming().delay === 120 && a.effect.target.closest('.mo-host') !== null);
window.res = sample([0, 30, 60, 90, 119, 121, 160, 200, 250, 300], () => ({{ghost: o(document.querySelector('.mo-ghost')), chart: o(fade.effect.target)}}));
""", "return {res: window.res, errors: window.__errors}") for fragment, action in cases]
        for (fragment, _), data in zip(cases, motion_cases(setups), strict=True):
            self.assertEqual(data['errors'], [], fragment)
            res = data['res']
            ghosts = [r['ghost'] for r in res]
            charts = [r['chart'] for r in res]
            self.assertEqual(ghosts[0], 1, fragment)
            self.assertTrue(all(a >= b for a, b in zip(ghosts, ghosts[1:])), f'{fragment}: the old chart only fades out, it never pops back: {ghosts}')
            self.assertTrue(all(g <= 0.001 for g, ms in zip(ghosts, (0, 30, 60, 90, 119, 121, 160, 200, 250, 300)) if ms >= 119), f'{fragment}: gone after 0.12 s: {ghosts}')
            self.assertTrue(all(a <= b + 1e-9 for a, b in zip(charts, charts[1:])), f'{fragment}: the new chart only fades in: {charts}')
            self.assertTrue(all(g + c <= 1.02 for g, c in zip(ghosts, charts)), f'{fragment}: never a double image: {list(zip(ghosts, charts))}')
            self.assertEqual(charts[0], 0, fragment)
            self.assertGreater(charts[-1], 0.9, fragment)

    def test_the_leaving_sheet_and_menu_copies_hold_their_end_value_until_removed(self):
        data = motion_probe('screen=overview', self.SAMPLE + """
document.querySelector('[data-action=add]').click(); document.getAnimations().forEach(a => a.finish());
handleAction('close', {});
window.sheet = sample([0, 175, 340, 360], () => { const e = document.querySelector('.mo-out'), p = e && e.querySelector('.preview-sheet'); return {bg: e && getComputedStyle(e).backgroundColor, tf: p && getComputedStyle(p).transform}; });
document.getAnimations().forEach(a => a.finish());
""", "return {sheet: window.sheet, errors: window.__errors, left: document.querySelectorAll('.mo-out').length}", wait=1500)
        self.assertEqual(data['errors'], [])
        alpha = lambda color: float(re.findall(r'[\d.]+', color)[3]) if color.startswith('rgba') else 1.0
        backdrop = [alpha(r['bg']) for r in data['sheet']]
        self.assertAlmostEqual(backdrop[0], 0.20, places=2, msg='the leaving copy starts at the open backdrop (black 20 percent, iOS 27)')
        self.assertTrue(all(a >= b for a, b in zip(backdrop, backdrop[1:])), backdrop)
        self.assertEqual(backdrop[-1], 0, 'the backdrop stays clear until the copy is removed')
        self.assertEqual(data['sheet'][0]['tf'], 'matrix(1, 0, 0, 1, 0, 0)')
        self.assertNotEqual(data['sheet'][-1]['tf'], 'matrix(1, 0, 0, 1, 0, 0)', 'the panel stays at the source and does not pop back to full size')
        self.assertEqual(data['left'], 0, 'the copy is removed')
        data = motion_probe('screen=transactions', self.SAMPLE + """
document.querySelector('[data-action=more]').click(); document.getAnimations().forEach(a => a.finish());
closeMenu();
window.menu = sample([0, 60, 119, 125, 300], () => { const e = document.querySelector('.menu.mo-out'); return e && Number(getComputedStyle(e).opacity); });
""", "return {menu: window.menu, errors: window.__errors}")
        self.assertEqual(data['errors'], [])
        self.assertEqual(data['menu'][0], 1)
        self.assertTrue(0 < data['menu'][1] < 1)
        self.assertTrue(all(v <= 0.001 for v in data['menu'][2:]), data['menu'])

    def test_the_period_range_change_crossfades_the_analytics_chart_and_rolls_the_hero(self):
        data = motion_probe('screen=analytics', "document.querySelector('[data-action=\"segment:Period:Week\"]').click(); window.a = anims(); document.querySelector('[data-action=\"period:previous\"]').click(); anims(); document.querySelector('[data-action=\"period:previous\"]').click(); window.b = anims();",  # the second step leaves the approximate sign unchanged (taste audit 2026-10-12, BL-1)
                            "return {a: window.a, b: window.b, errors: window.__errors}")
        self.assertEqual(data['errors'], [])
        self.assertTrue(any('hero' in a['cls'] and a['props'] == ['opacity'] and a['duration'] == 200 for a in data['a']), 'a changed length crossfades the whole figure')
        self.assertTrue(any('mo-frame' in a['cls'] and a['props'] == ['opacity'] for a in data['a']))
        rolls = [a for a in data['b'] if a['cls'] in ('dg-old', 'dg-new')]
        self.assertGreater(len(rolls), 0)
        self.assertTrue(all(a['duration'] == 350 and a['props'] == ['opacity', 'transform'] or a['props'] == ['transform', 'opacity'] for a in rolls))

    def test_add_opens_its_sheet_from_the_capsule_and_closing_returns_to_it(self):
        data = motion_probe('screen=overview', "document.querySelector('[data-action=add]').click(); window.open = anims(); window.rolePresent = document.querySelectorAll('[role=dialog]').length;"
                            "handleAction('close', {}); window.close = anims(); window.ghostRoles = document.querySelectorAll('[role=dialog]').length + document.querySelectorAll('.mo-out [data-action], .mo-out [id]').length;",
                            "return {open: window.open, close: window.close, errors: window.__errors, role: window.rolePresent, ghostRoles: window.ghostRoles}")
        self.assertEqual(data['errors'], [])
        self.assertEqual(data['role'], 1)
        panel = [a for a in data['open'] if a['cls'] == 'preview-sheet'][0]
        self.assertEqual((panel['duration'], sorted(panel['props'])), (450, ['backgroundColor', 'clipPath', 'transform', 'transformOrigin']))
        self.assertEqual(panel['easing'], 'cubic-bezier(0.22, 0.61, 0.36, 1)', 'no overshoot')
        backdrop = [a for a in data['open'] if a['cls'] == 'preview-backdrop'][0]
        self.assertEqual((backdrop['duration'], backdrop['props']), (200, ['backgroundColor']))
        content = [a for a in data['open'] if a['cls'] in ('grab', 'nav', 'body')]
        self.assertEqual(sorted(a['cls'] for a in content), ['body', 'grab', 'nav'])
        self.assertTrue(all(a['delay'] == 120 and a['props'] == ['opacity'] for a in content), 'the content fades in after the morph starts')
        closing = [a for a in data['close'] if a['cls'].startswith('preview-sheet')]
        self.assertEqual([(a['duration'], sorted(a['props'])) for a in closing], [(350, ['backgroundColor', 'clipPath', 'transform', 'transformOrigin'])])
        self.assertEqual(data['ghostRoles'], 0, 'the leaving copy has no role, id, or action')

    def test_other_sheets_slide_up_and_the_menu_scales_from_its_control(self):
        data = motion_probe('screen=transactions', "document.querySelector('[data-action=search]').click(); window.sheet = anims(); handleAction('close', {}); document.querySelector('[data-action=more]').click(); window.menu = anims(); window.scale = getComputedStyle(document.documentElement).getPropertyValue('--mo-menu-from');",
                            "return {sheet: window.sheet, menu: window.menu, errors: window.__errors, scale: window.scale}")
        self.assertEqual(data['errors'], [])
        panel = [a for a in data['sheet'] if a['cls'] == 'preview-sheet'][0]
        self.assertEqual((panel['duration'], panel['props']), (450, ['transform']))
        menu = [a for a in data['menu'] if a['cls'] == 'menu']
        self.assertEqual([(a['duration'], sorted(a['props'])) for a in menu], [(200, ['opacity', 'transform', 'transformOrigin'])])
        self.assertEqual(data['scale'].strip(), '.92')

    def test_hide_is_at_once_show_fades_over_the_short_duration_and_a_hide_stops_a_show(self):
        data = motion_probe('screen=overview', "document.querySelector('[data-action=privacy]').click(); window.hide = anims(); window.hidden = [document.querySelector('.hero').textContent, document.querySelector('[data-action=privacy]').getAttribute('aria-label')];"
                            "document.querySelector('[data-action=privacy]').click(); window.show = anims(); document.querySelector('[data-action=privacy]').click(); window.stop = anims();",
                            "return {hide: window.hide, hidden: window.hidden, show: window.show, stop: window.stop, errors: window.__errors}")
        self.assertEqual(data['errors'], [])
        self.assertEqual(data['hidden'], ['€••••', 'Show amounts'])
        height = lambda a: a['props'] == ['height']  # the card height animation of the owner decision of 2026-10-15 (CC-20), tested apart
        self.assertEqual([a['cls'] for a in data['hide'] if not height(a)], ['sf'], 'a hide changes the symbol only: the values are replaced at once')
        self.assertEqual([a['duration'] for a in data['hide'] if not height(a)], [200])
        money = [a for a in data['show'] if a['cls'] != 'sf' and not height(a)]
        self.assertGreater(len(money), 10)
        self.assertTrue(all(a['duration'] == 200 and a['props'] == ['opacity'] for a in money))
        self.assertEqual([a['cls'] for a in data['stop'] if not height(a)], ['sf'], 'a hide stops the running show')

    def test_the_card_animates_its_height_when_hiding_amounts_shortens_it_and_changes_at_once_in_reduced_motion(self):
        # CC-20, owner decision 9 of 2026-10-15 (DESIGN.md section 10, Card height): the settle curve, the medium duration, no overshoot; Reduce Motion changes the height at once
        frames = "document.getAnimations().filter((a) => a.effect.getKeyframes().some((f) => f.height)).map((a) => a.effect.getKeyframes().map((f) => parseFloat(f.height)))"
        probe = ("const lead = () => document.querySelector('#scroll .lead'); window.h0 = lead().getBoundingClientRect().height; document.querySelector('[data-action=privacy]').click(); "
                 "window.hide = anims().filter((a) => a.props.includes('height')); window.hideFrames = " + frames + "; window.clipped = lead().classList.contains('mo-card'); document.getAnimations().forEach((a) => a.finish()); window.h1 = lead().getBoundingClientRect().height; "
                 "document.querySelector('[data-action=privacy]').click(); window.show = anims().filter((a) => a.props.includes('height')); window.showFrames = " + frames + "; document.getAnimations().forEach((a) => a.finish()); window.h2 = lead().getBoundingClientRect().height;")
        measure = "return {h0: window.h0, h1: window.h1, h2: window.h2, hide: window.hide, show: window.show, hideFrames: window.hideFrames, showFrames: window.showFrames, clipped: window.clipped, settled: !document.querySelector('#scroll .lead').classList.contains('mo-card'), errors: window.__errors}"
        full = motion_probe('screen=overview', probe, measure)
        self.assertEqual(full['errors'], [])
        self.assertLess(full['h1'], full['h0'] - 20, 'the hidden sentence is shorter, so the card is shorter')
        self.assertAlmostEqual(full['h2'], full['h0'], delta=1)
        self.assertEqual(len(full['hideFrames']), 1, full)
        self.assertAlmostEqual(full['hideFrames'][0][0], full['h0'], delta=1, msg='the card starts at its old height')
        self.assertAlmostEqual(full['hideFrames'][0][1], full['h1'], delta=1, msg='and ends at its new height')
        self.assertAlmostEqual(full['showFrames'][0][0], full['h1'], delta=1)
        self.assertAlmostEqual(full['showFrames'][0][1], full['h0'], delta=1)
        self.assertTrue(full['settled'], 'the card is not clipped after the animation')
        for name in ('hide', 'show'):
            self.assertEqual(len(full[name]), 1, (name, full[name]))
            self.assertEqual(full[name][0]['duration'], 350, 'the medium duration')
            numbers = lambda curve: [float(n) for n in re.findall(r'\d*\.?\d+', curve)]
            self.assertEqual(numbers(full[name][0]['easing']), numbers(motion_tokens()['--mo-ease']), 'the shared settle curve, never the selection curve')
        self.assertTrue(full['clipped'], 'the card clips its content while it animates')
        self.assertLessEqual(bezier_peak(motion_tokens()['--mo-ease']), 1e-9, 'no overshoot')
        reduced = motion_probe('screen=overview&motion=reduced', probe, measure)
        self.assertEqual(reduced['errors'], [])
        self.assertEqual((reduced['hide'], reduced['show']), ([], []), 'Reduce Motion changes the height at once')
        self.assertLess(reduced['h1'], reduced['h0'] - 20)

    def test_the_toolbar_symbol_follows_the_hidden_state(self):
        data = motion_probe('screen=overview', "", "const s = () => document.querySelector('[data-action=privacy] svg').getAttribute('viewBox') + document.querySelector('[data-action=privacy] svg path').getAttribute('d').length; const a = s(); document.querySelector('[data-action=privacy]').click(); return {a, b: s()};")
        self.assertNotEqual(data['a'], data['b'])
        source = MOCKUP.read_text()
        self.assertIn("[hiddenAmounts ? 'eye.slash' : 'eye'", source)

    def test_the_toolbar_and_the_more_menu_show_the_same_symbol_for_the_same_state(self):
        data = motion_probe('screen=overview', "", """
const sig = (el) => el.querySelector('svg path').getAttribute('d');
const pair = () => { document.querySelector('[data-action=more]').click(); const menu = sig(document.querySelector('.menu [data-action=privacy]')), bar = sig(document.querySelector('.toolbar [data-action=privacy]')); closeMenu(); return [menu, bar]; };
const visible = pair(); handleAction('privacy', {}); const hidden = pair();
return {visible, hidden, errors: window.__errors};""")
        self.assertEqual(data['errors'], [])
        self.assertEqual(data['visible'][0], data['visible'][1], 'visible amounts: the same symbol in both controls')
        self.assertEqual(data['hidden'][0], data['hidden'][1], 'hidden amounts: the same symbol in both controls')
        self.assertNotEqual(data['visible'][0], data['hidden'][0])

    def test_the_slider_scrub_moves_the_band_and_crossfades_the_readout_without_touching_the_columns(self):
        data = motion_probe('screen=overview', """
const s = document.querySelector('.cash-scrub'), fills = () => [...document.querySelectorAll('.cash-col')].map(c => getComputedStyle(c).fill + c.getAttribute('height')).join('|');
const before = fills(), move = (v, type) => { s.value = String(v); s.dispatchEvent(new Event(type, {bubbles: true})); };
move(17, 'input'); window.log = {drag: [UI.cashSelection, document.querySelector('.cash-dates').textContent, document.querySelectorAll('.cash-guide').length, fills() === before, !!document.querySelector('[data-action="cash-operations"]'), window.anims().map(a => a.cls + ':' + a.duration)]};
move(30, 'input'); window.log.over = [UI.cashSelection, Number(s.value)];
move(19, 'change'); window.log.up = [UI.cashSelection, !!document.querySelector('[data-action="cash-operations"]'), document.activeElement.className, fills() === before];
window.log.box = (() => { const a = document.querySelector('.cash-scrub').getBoundingClientRect(), p = document.querySelector('.cash-svg').getBoundingClientRect(); return [Math.round(a.left - p.left), Math.round(a.width / p.width * 400)]; })();
""", "return {log: window.log, errors: window.__errors, touch: getComputedStyle(document.querySelector('.cash-scrub')).touchAction}", wait=600)
        log = data['log']
        self.assertEqual(data['errors'], [])
        self.assertEqual(log['drag'][:5], [17, 'Thu 17 Sep 2026 \u00b7 EUR', 1, True, False], 'a drag moves the guide and the readout in place; the columns keep their fill')
        self.assertIn('cash-readout:120', log['drag'][5])
        self.assertEqual(log['over'], [24, 24], 'the slider stops at today')
        self.assertEqual(log['up'], [19, True, 'cash-scrub', True], 'release keeps the selection and shows Show operations')
        self.assertEqual(log['box'][0], 0)
        self.assertAlmostEqual(log['box'][1], 283, delta=2, msg='the slider covers the covered days only')
        self.assertEqual(data['touch'], 'pan-y')

    def test_the_columns_rise_one_after_another_and_a_selection_replays_nothing(self):
        data = motion_probe('screen=overview', "window.boot = window.anims().filter(a => a.cls === 'cash-col').length; handleAction('segment:Cash flow view:Flow', {}); handleAction('segment:Cash flow view:Over time', {}); window.rise = window.anims().filter(a => a.cls === 'cash-col'); document.getAnimations().forEach(a => a.finish()); UI.cashSelection = 6; render(); window.after = window.anims().filter(a => a.cls === 'cash-col').length;",
                            "return {boot: window.boot, rise: window.rise.map(a => [a.duration, a.delay, a.props]), after: window.after, errors: window.__errors}", wait=600)
        self.assertEqual(data['errors'], [])
        self.assertEqual(data['boot'], 0, 'a first view plays nothing')
        self.assertEqual(len(data['rise']), 18)
        self.assertTrue(all(d == 350 and p == ['transform'] for d, _, p in data['rise']), data['rise'][:2])
        self.assertEqual([round(dl) for _, dl, _ in data['rise']][:3], [0, 18, 36], 'the stagger token spaces the columns')
        self.assertEqual(data['after'], 0)
        data = motion_probe('screen=overview&motion=reduced', "handleAction('segment:Cash flow view:Flow', {}); handleAction('segment:Cash flow view:Over time', {});", "return {n: window.anims().filter(a => a.cls === 'cash-col').length}", wait=400)
        self.assertEqual(data['n'], 0, 'reduced motion: no rise')

    def test_a_hidden_chart_has_no_scrub(self):
        data = motion_probe('screen=overview', "handleAction('privacy', {});",
                            "return {scrub: document.querySelectorAll('.cash-scrub, .cash-guide').length, cols: document.querySelectorAll('.cash-col').length, plot: document.querySelectorAll('.lead .cash-svg').length}", wait=500)
        self.assertEqual(data, {'scrub': 0, 'cols': 0, 'plot': 1})

    def test_the_motion_renders_cleanly_at_the_review_settings(self):
        fragments = ('screen=overview&mode=dark&size=xxL&lang=ru&profile=compact&chips=flat&lead=ink', 'screen=capital&pal=stone', 'screen=planning&pal=graphite&mode=dark', 'screen=analytics&lang=ru')
        results = motion_cases([(fragment, "document.querySelector('[data-go=transactions]').click(); document.querySelector('[data-go=overview]').click(); const f = document.querySelector('[data-action=\"segment:Cash flow view:Flow\"]'); if (f) f.click(); document.querySelector('[data-action=add]').click(); handleAction('close', {}); document.querySelector('[data-action=more]').click(); handleAction('menu-close', {}); document.getAnimations().forEach(a => a.finish());",
                                "return {errors: window.__errors, scroll: document.documentElement.scrollWidth <= window.innerWidth, ghosts: document.querySelectorAll('.mo-out, .mo-ghost, .tab-lens, .seg-thumb').length}") for fragment in fragments], wait=1500)
        for fragment, data in zip(fragments, results, strict=True):
            self.assertEqual(data, {'errors': [], 'scroll': True, 'ghosts': 0}, fragment)

    def test_the_motion_survives_the_difficult_data_fixtures(self):
        data = motion_probe('screen=overview', "const out = []; for (const [key] of REVIEW_SCENARIOS) { selectReviewScenario(key); render(); for (const screen of ['transactions', 'planning', 'capital', 'analytics', 'overview']) { document.querySelector(`[data-go=${screen}]`).click(); } const flow = document.querySelector('[data-action=\"segment:Cash flow view:Flow\"]'); if (flow) flow.click(); const add = document.querySelector('[data-action=add]'); if (add) { add.click(); handleAction('close', {}); } document.querySelector('[data-action=more]').click(); handleAction('menu-close', {}); document.getAnimations().forEach(a => a.finish()); out.push(key); } window.keys = out;",
                            "return {keys: window.keys, errors: window.__errors, leftovers: document.querySelectorAll('.mo-out, .mo-ghost, .tab-lens, .seg-thumb').length, scenarios: REVIEW_SCENARIOS.length}", wait=1500)
        self.assertEqual(data['errors'], [])
        self.assertEqual(len(data['keys']), data['scenarios'])
        self.assertGreaterEqual(data['scenarios'], 6)
        self.assertEqual(data['leftovers'], 0)

    def test_the_system_reduce_motion_flag_replaces_every_change_in_a_browser(self):
        data = motion_probe('screen=overview', "document.querySelector('[data-go=capital]').click(); document.querySelector('[data-go=overview]').click(); document.querySelector('[data-action=add]').click(); window.a = anims();",
                            "return {a: window.a, reduced: prefersReducedMotion(), errors: window.__errors}", flags=('--force-prefers-reduced-motion',))
        self.assertEqual(data['errors'], [])
        self.assertTrue(data['reduced'])
        self.assertEqual([a['cls'] for a in data['a']], ['tab-lens'] if data['a'] else [], 'only the 0.1 s lens crossfade remains')


class InkLeadRowTests(unittest.TestCase):
    """CA-20: a row, section header, tile, track, separator or chevron that renders inside the lead reads the lead ink tokens. With the Ink lead in light appearance the page label tokens are dark, so rows in the lead (the Analytics category values) were unreadable on the near-black sheet."""

    LEAD_TEXT_CONTRAST = r"""
const parse=(c)=>{let m=c.match(/color\(srgb ([\d.e-]+) ([\d.e-]+) ([\d.e-]+)(?: \/ ([\d.e-]+))?/);if(m)return [+m[1]*255,+m[2]*255,+m[3]*255,m[4]===undefined?1:+m[4]];m=c.match(/rgba?\(([^)]+)\)/);if(!m)return [0,0,0,0];const p=m[1].split(/[ ,\/]+/).map(Number);return [p[0],p[1],p[2],p.length>3?p[3]:1]};
const lum=([r,g,b])=>{const f=v=>{v/=255;return v<=.03928?v/12.92:Math.pow((v+.055)/1.055,2.4)};return .2126*f(r)+.7152*f(g)+.0722*f(b)};
const over=(top,base)=>[0,1,2].map(i=>top[i]*top[3]+base[i]*(1-top[3])).concat([1]);
const ratio=(a,b)=>(Math.max(lum(a),lum(b))+.05)/(Math.min(lum(a),lum(b))+.05);
function backdrop(el,lead){const layers=[];for(let n=el;n&&n!==lead.parentElement;n=n.parentElement){const c=parse(getComputedStyle(n).backgroundColor);if(c[3]>0)layers.push(c);if(c[3]===1)break}
 let base=layers.length&&layers[layers.length-1][3]===1?layers.pop():parse(getComputedStyle(lead).backgroundColor);while(layers.length)base=over(layers.pop(),base);return base}
const out={};
for(const scr of ['overview','transactions','planning','capital','analytics'])for(const dark of [false,true])for(const hidden of [false,true])for(const page of [null,'category:housing','account:'+D.accounts[0].n,'trip','story:september','ai','menu']){
 S.screen=scr;S.dark=dark;S.lead='ink';UI.page=page&&page!=='menu'?page:null;UI.sheet=null;UI.menu=page==='menu'?'space':null;hiddenAmounts=hidden;render();
 const lead=document.querySelector('.lead'),bad=[];
 for(const el of lead.querySelectorAll('*')){
  if(el.closest('.vh,[aria-hidden=true]'))continue;
  const text=[...el.childNodes].some(n=>n.nodeType===3&&n.textContent.trim())||el.tagName==='text';
  const cs=getComputedStyle(el);if(!text||cs.visibility==='hidden'||cs.display==='none')continue;
  const bg=backdrop(el,lead),r=ratio(over(parse(el.tagName==='text'?cs.fill:cs.color),bg),bg);
  if(r<4.5)bad.push([el.tagName.toLowerCase()+'.'+(el.className.baseVal??el.className),el.textContent.trim().slice(0,24),Math.round(r*10)/10]);
 }
 out[[scr,dark,hidden,page].join('/')]=bad;
}
hiddenAmounts=false;
return out;"""

    def test_every_text_in_an_ink_lead_holds_4_5_to_1_on_every_root_screen_and_lead_page(self):
        data = chrome_probe('screen=overview', '', self.LEAD_TEXT_CONTRAST)
        self.assertEqual(len(data), 140)
        self.assertEqual({key: value for key, value in data.items() if value}, {})

    def test_the_analytics_category_rows_in_the_ink_lead_use_the_lead_ink_and_the_paper_lead_keeps_the_page_ink(self):
        measure = """
const rows=()=>{const r=document.querySelector('.lead .category-values .row');const lead=getComputedStyle(document.querySelector('.lead')).backgroundColor;
 const li=document.querySelectorAll('.lead .category-values li')[1].querySelector('.row'),sep=getComputedStyle(li,'::before').backgroundColor;
 return {count:document.querySelectorAll('.lead .category-values .row').length,name:getComputedStyle(r.querySelector('.t')).color,share:getComputedStyle(r.querySelector('.s')).color,
  amount:getComputedStyle(r.querySelector('.amt .a')).color,chevron:getComputedStyle(r.querySelector('.chev')).color,sep,lead}};
const out={};
for(const [name,dark,lead] of [['paper-light',false,'paper'],['paper-dark',true,'paper'],['ink-light',false,'ink']]){S.screen='analytics';S.dark=dark;S.lead=lead;UI.page=null;render();out[name]=rows()}
return out;"""
        data = chrome_probe('screen=analytics', '', measure)
        for name in data:
            self.assertGreaterEqual(data[name]['count'], 5, name)
        ink = data['ink-light']
        self.assertEqual(ink['name'], 'rgb(255, 255, 255)')
        for key in ('share', 'amount', 'chevron', 'sep'):
            self.assertNotEqual(ink[key], data['paper-light'][key], key)
        self.assertIn('235, 235, 245', ink['share'])
        self.assertIn('235, 235, 245', ink['chevron'])
        system = json.loads((ROOT / 'docs/design/color-tokens.json').read_text())['system']
        self.assertIn('84, 84, 88', ink['sep'])  # the dark separator of the token source
        self.assertEqual(data['paper-light']['name'], 'rgb(0, 0, 0)')
        self.assertEqual(data['paper-light']['share'], 'rgba(60, 60, 67, %g)' % system['capAlpha']['light'])  # the category share is a financial caption on the caption token (4.5:1)
        self.assertEqual(data['paper-dark']['name'], 'rgb(255, 255, 255)')
        self.assertEqual(data['paper-dark']['share'], 'rgba(235, 235, 245, %g)' % system['capAlpha']['dark'])

    def test_the_ink_lead_takes_the_dark_page_tokens_and_the_lead_inks_alias_them(self):
        tokens = json.loads((ROOT / 'docs/design/color-tokens.json').read_text())
        rule = css_rule('.app.ink:not(.dark) .lead,.app.ink:not(.dark) .tb.add')  # the generated ink-lead rule (rebuild-color-system D3); the toolbar Add shares it (D11.3)
        expected = {'--label': tokens['system']['label']['dark'], '--pos': tokens['status']['pos']['dark'], '--warn': tokens['status']['warn']['dark'],
                    '--neg': tokens['status']['neg']['dark'], '--c-housing': tokens['categories']['housing']['dark'], '--on-identity': tokens['onIdentity']['dark']}
        for token, value in expected.items():
            self.assertRegex(rule, re.escape(token + ':' + value) + r'(;|$)', token)
        aliases = css_rule('.app,.app.ink:not(.dark) .lead')
        for token, source in (('--lead-ink', '--label'), ('--lead-ink2', '--label2'), ('--lead-ink3', '--label3'), ('--lead-cap', '--cap'), ('--lead-fill', '--fill'),
                              ('--lead-track', '--track'), ('--lead-pos', '--pos'), ('--lead-warn', '--warn'), ('--lead-neg', '--neg'), ('--lead-mix', '--tile-mix')):
            self.assertRegex(aliases, re.escape(token + ':var(' + source + ')') + r'(;|$)', token)
        self.assertIn('\n.app.ink:not(.dark) .lead{--bg:var(--lead)}', MOCKUP.read_text())
        self.assertNotRegex(MOCKUP.read_text(), r'(?m)^\.app:not\(\.ink\) \.lead\{[^}]*--label')


class TransactionsSearchAndFilterTokenTests(unittest.TestCase):
    """TX-1 (merged with CH-20): the Transactions lead has one 44 pt capsule search field with a trailing filter control, and the applied filters are removable tint tokens in one wrapping row. The four grey chips with chevrons and no selected state are gone."""

    FILTERS = "UI.filters = {Account: 'Everyday', Category: 'Groceries'}"

    def test_no_filter_applied_shows_the_field_and_the_filter_control_but_no_token_row_and_no_grey_chips(self):
        data = browser("""
const lead = page.document.querySelector('.lead'), control = lead.querySelector('.record-search .rs-filter');
console.log(JSON.stringify({field: lead.querySelectorAll('.record-search').length, main: lead.querySelector('.record-search .rs-main').getAttribute('data-action'), control: control.getAttribute('data-action'),
  label: control.getAttribute('aria-label'), symbol: control.querySelectorAll('svg.sf').length, count: control.querySelectorAll('b').length, tokens: lead.querySelectorAll('.ftokens, .ftoken').length,
  chips: lead.querySelectorAll('.chips, .fchip').length, summary: lead.querySelectorAll('.record-summary').length}));
""", "S.screen = 'transactions'")
        self.assertEqual(data, {'field': 1, 'main': 'search', 'control': 'filters', 'label': 'Filters', 'symbol': 1, 'count': 0, 'tokens': 0, 'chips': 0, 'summary': 1})
        self.assertNotIn("class=\"chips\"", MOCKUP.read_text())
        self.assertNotIn('fchip', MOCKUP.read_text())

    def test_applied_filters_are_removable_tokens_with_a_remove_label_and_the_control_counts_them(self):
        data = browser("""
const lead = () => page.document.querySelector('.lead');
const tokens = () => lead().querySelectorAll('.ftoken').map((t) => ({text: t.querySelector('.ft-edit').textContent, edit: t.querySelector('.ft-edit').getAttribute('data-action'),
  editLabel: t.querySelector('.ft-edit').getAttribute('aria-label'), remove: t.querySelector('.ft-x').getAttribute('data-action'), removeLabel: t.querySelector('.ft-x').getAttribute('aria-label'), glyph: t.querySelectorAll('.ft-x svg.sf').length}));
const before = {tokens: tokens(), group: lead().querySelector('.ftokens').getAttribute('aria-label'), control: lead().querySelector('.rs-filter').getAttribute('aria-label'), on: lead().querySelector('.rs-filter').getAttribute('class'), ids: page.run('filteredRecords().length')};
lead().querySelector('[data-action="filter-remove:Account"]').click();
const after = {tokens: tokens(), control: lead().querySelector('.rs-filter').getAttribute('aria-label'), ids: page.run('filteredRecords().length'), filters: page.run('JSON.stringify(UI.filters)'), focus: page.document.activeElement && page.document.activeElement.getAttribute && page.document.activeElement.getAttribute('data-action')};
lead().querySelector('[data-action="filter-remove:Category"]').click();
const none = {tokens: lead().querySelectorAll('.ftokens, .ftoken').length, control: lead().querySelector('.rs-filter').getAttribute('aria-label'), records: page.run('filteredRecords().length'), note: lead().querySelectorAll('.private-note').length};
console.log(JSON.stringify({before, after, none}));
""", "S.screen = 'transactions'; " + self.FILTERS)
        self.assertEqual([t['text'] for t in data['before']['tokens']], ['Everyday', 'Groceries'])
        self.assertEqual([t['editLabel'] for t in data['before']['tokens']], ['Account: Everyday', 'Category: Groceries'])
        self.assertEqual([t['edit'] for t in data['before']['tokens']], ['filter:Account', 'filter:Category'])
        self.assertEqual([t['remove'] for t in data['before']['tokens']], ['filter-remove:Account', 'filter-remove:Category'])
        self.assertEqual([t['removeLabel'] for t in data['before']['tokens']], ['Remove filter Account: Everyday', 'Remove filter Category: Groceries'])
        self.assertEqual([t['glyph'] for t in data['before']['tokens']], [1, 1], 'a real SF Symbol xmark, not a text character')
        self.assertEqual(data['before']['group'], 'Applied filters')
        self.assertEqual(data['before']['control'], 'Filters, 2')
        self.assertIn('on', data['before']['on'].split())
        self.assertEqual(data['before']['ids'], 4)
        self.assertEqual([t['text'] for t in data['after']['tokens']], ['Groceries'])
        self.assertEqual(data['after']['control'], 'Filters, 1')
        self.assertEqual(data['after']['filters'], '{"Category":"Groceries"}')
        self.assertGreater(data['after']['ids'], data['before']['ids'])
        self.assertEqual(data['after']['focus'], 'filters', 'focus returns to the filter control after a removal')
        self.assertEqual(data['none'], {'tokens': 0, 'control': 'Filters', 'records': 23, 'note': 0})

    def test_the_filter_control_opens_one_sheet_with_the_record_filter_choices_and_an_empty_state(self):
        data = browser("""
const open = () => page.document.querySelector('.lead .rs-filter').click();
open();
const dialog = () => page.document.querySelector('[role="dialog"]');
const empty = {text: dialog().querySelector('.body').textContent, routes: dialog().querySelectorAll('.row-main').map((r) => r.getAttribute('data-action')), values: dialog().querySelectorAll('.row-main .s').map((r) => r.textContent)};
dialog().querySelector('[data-action="filter:Category"]').click();
const choices = dialog().querySelectorAll('[data-action^="set-filter:Category:"]').map((b) => b.getAttribute('data-action'));
dialog().querySelector('[data-action="set-filter:Category:Groceries"]').click();
const applied = {dialog: page.document.querySelectorAll('[role="dialog"]').length, tokens: page.document.querySelectorAll('.lead .ftoken').map((t) => t.querySelector('.ft-edit').textContent)};
open();
const again = {text: dialog().querySelector('.body').textContent, values: dialog().querySelectorAll('.row-main .s').map((r) => r.textContent)};
console.log(JSON.stringify({empty, choices, applied, again}));
""", "S.screen = 'transactions'")
        self.assertEqual(data['empty']['routes'], ['filter:' + f for f in ('Account', 'Type', 'Category', 'Currency', 'Tag', 'Payee', 'Date', 'Amount', 'State')])  # the records lane adds Tag, Payee, Date, Amount, and State (F-013, F-010)
        self.assertIn('No filters are applied', data['empty']['text'])
        self.assertEqual(data['empty']['values'], ['Any value'] * 9)
        self.assertIn('set-filter:Category:', data['choices'])
        self.assertIn('set-filter:Category:Groceries', data['choices'])
        self.assertEqual(data['applied'], {'dialog': 0, 'tokens': ['Groceries']})
        self.assertIn('Applied: 1', data['again']['text'])
        self.assertEqual(data['again']['values'], ['Any value', 'Any value', 'Groceries', 'Any value'] + ['Any value'] * 5)

    def test_russian_names_the_tokens_the_remove_action_and_the_empty_state(self):
        data = browser("""
const lead = page.document.querySelector('.lead');
const tokens = lead.querySelectorAll('.ftoken').map((t) => [t.querySelector('.ft-edit').textContent, t.querySelector('.ft-edit').getAttribute('aria-label'), t.querySelector('.ft-x').getAttribute('aria-label')]);
const control = lead.querySelector('.rs-filter').getAttribute('aria-label'), group = lead.querySelector('.ftokens').getAttribute('aria-label');
lead.querySelector('.rs-filter').click();
const sheet = page.document.querySelector('[role="dialog"]').textContent;
console.log(JSON.stringify({tokens, control, group, sheet}));
""", "S.lang = 'ru'; S.screen = 'transactions'; " + self.FILTERS)
        self.assertEqual(data['tokens'], [['Основной', 'Счёт: Основной', 'Убрать фильтр: Счёт: Основной'], ['Продукты', 'Категория: Продукты', 'Убрать фильтр: Категория: Продукты']])
        self.assertEqual(data['control'], 'Фильтры, 2')
        self.assertEqual(data['group'], 'Применённые фильтры')
        self.assertIn('Применено: 2', data['sheet'])
        empty = browser("page.document.querySelector('.lead .rs-filter').click(); console.log(JSON.stringify(page.document.querySelector('[role=\"dialog\"]').textContent))", "S.lang = 'ru'; S.screen = 'transactions'")
        self.assertIn('Фильтры не заданы', empty)
        self.assertIn('Любое значение', empty)

    def test_hidden_amounts_keep_the_field_the_control_and_the_tokens_on_the_page_below_the_lead(self):
        data = browser("""
const tools = page.document.querySelector('.rec-tools');
console.log(JSON.stringify({inLead: page.document.querySelector('.lead').querySelectorAll('.record-search, .ftoken').length, control: !!tools.querySelector('.rs-filter'), tokens: tools.querySelectorAll('.ftoken').length,
  rows: page.document.querySelectorAll('.page .row').length, text: page.document.getElementById('scroll').textContent.includes('€3')}));
""", "hiddenAmounts = true; S.screen = 'transactions'; " + self.FILTERS)
        self.assertEqual(data, {'inLead': 0, 'control': True, 'tokens': 2, 'rows': 4, 'text': False})

    def test_the_read_only_space_and_the_difficult_data_fixtures_keep_the_filter_controls(self):
        data = browser("""
const lead = page.document.querySelector('.lead');
console.log(JSON.stringify({control: !!lead.querySelector('.rs-filter'), tokens: lead.querySelectorAll('.ftoken').length, edit: lead.querySelectorAll('.ftoken [data-action^="filter:"]').length, remove: lead.querySelectorAll('.ft-x').length}));
""", "S.detail = 'ro'; S.screen = 'transactions'; " + self.FILTERS)
        self.assertEqual(data, {'control': True, 'tokens': 2, 'edit': 2, 'remove': 2})

    def test_the_field_is_a_44_pt_capsule_and_a_token_is_a_32_pt_tint_capsule_with_no_gradient(self):
        field = css_rule('.record-search')
        self.assertIn('min-height:44px', field)
        self.assertIn('border-radius:22px', field)
        self.assertIn('background:var(--lead-fill)', field)
        token = css_rule('.ftoken')
        self.assertIn('min-height:32px', token)
        self.assertIn('border-radius:16px', token)
        self.assertIn('background:color-mix(in srgb,var(--tint) 14%,transparent)', token)
        self.assertIn('color:color-mix(in srgb,var(--tint) 70%,var(--lead-ink))', token)
        self.assertIn('font:500 15px', token)
        for selector in ('.record-search', '.ftokens', '.ftoken', '.ftoken .ft-x', '.rec-tools'):
            self.assertNotIn('gradient', css_rule(selector), selector)
        self.assertIn('inset:-6px -6px -6px 0', MOCKUP.read_text(), 'the remove control keeps a 44 pt hit area')

    def test_geometry_hit_areas_and_wrapping_hold_at_both_widths_and_xxl_with_four_filters(self):
        measure = """
const out = {};
for (const [name, profile, size, lang] of [['440', 'large', 'L', 'en'], ['375', 'compact', 'L', 'ru'], ['375-xxl', 'compact', 'xxL', 'ru'], ['440-xxl', 'large', 'xxL', 'en']]) {
  S.profile = profile; S.size = size; S.lang = lang; S.screen = 'transactions'; UI.filters = {Account: 'Everyday', Type: 'Expense', Category: 'Groceries', Currency: 'EUR'}; hiddenAmounts = false; render();
  const lead = document.querySelector('.lead'), field = lead.querySelector('.record-search').getBoundingClientRect(), lr = lead.getBoundingClientRect();
  const tokens = [...lead.querySelectorAll('.ftoken')].map((t) => t.getBoundingClientRect()), x = [...lead.querySelectorAll('.ft-x')].map((b) => b.getBoundingClientRect());
  const control = lead.querySelector('.rs-filter').getBoundingClientRect();
  const hit = (b) => { const a = getComputedStyle(b, '::after'); return {h: b.getBoundingClientRect().height - parseFloat(a.top) - parseFloat(a.bottom) * -1, w: b.getBoundingClientRect().width - parseFloat(a.left) * -1 - parseFloat(a.right) * -1}; };
  out[name] = {fieldH: field.height, controlW: control.width, controlH: control.height, tokenH: tokens.map((t) => Math.round(t.height)), xW: x.map((b) => Math.round(b.width)),
    inside: tokens.every((t) => t.left >= lr.left && t.right <= lr.right + 0.5), pageScroll: document.documentElement.scrollWidth <= document.documentElement.clientWidth,
    rows: new Set(tokens.map((t) => Math.round(t.top))).size, xHit: [...lead.querySelectorAll('.ft-x')].map((b) => { const a = getComputedStyle(b, '::after'); return [parseFloat(a.top), parseFloat(a.bottom), parseFloat(a.right)]; })[0], noClip: [...lead.querySelectorAll('.ft-edit')].every((e) => e.scrollWidth <= e.clientWidth + 1)};
}
return out;"""
        data = chrome_probe('screen=transactions', '', measure)
        for name, one in data.items():
            self.assertGreaterEqual(one['fieldH'], 44, name)
            self.assertGreaterEqual(one['controlW'], 44, name)
            self.assertGreaterEqual(one['controlH'], 44, name)
            self.assertTrue(one['inside'], name)
            self.assertTrue(one['noClip'], name)
            self.assertEqual(one['xHit'], [-6, -6, -6], name)
            self.assertTrue(all(h >= (44 if 'xxl' in name else 32) for h in one['tokenH']), name)
        self.assertEqual(data['440']['tokenH'], [32, 32, 32, 32])
        self.assertEqual(data['440']['fieldH'], 44)
        self.assertEqual(data['440']['xW'], [38, 38, 38, 38], 'the remove control is 38 pt wide with a 6 pt reach: a 44 pt target (audit OT-20)')
        self.assertGreaterEqual(data['375-xxl']['rows'], 2, 'tokens wrap at xxL instead of scrolling or clipping')

    def test_the_token_label_holds_4_5_to_1_on_its_tint_in_every_palette_and_lead(self):
        measure = """
const parse = (c) => { let m = c.match(/color\\(srgb ([\\d.e-]+) ([\\d.e-]+) ([\\d.e-]+)(?: \\/ ([\\d.e-]+))?/); if (m) return [+m[1] * 255, +m[2] * 255, +m[3] * 255, m[4] === undefined ? 1 : +m[4]]; m = c.match(/rgba?\\(([^)]+)\\)/); const p = m[1].split(/[ ,\\/]+/).map(Number); return [p[0], p[1], p[2], p[3] === undefined ? 1 : p[3]]; };
const lum = ([r, g, b]) => { const f = (v) => { v /= 255; return v <= .03928 ? v / 12.92 : Math.pow((v + .055) / 1.055, 2.4); }; return .2126 * f(r) + .7152 * f(g) + .0722 * f(b); };
const over = (top, base) => [0, 1, 2].map((i) => top[i] * top[3] + base[i] * (1 - top[3])).concat([1]);
const ratio = (a, b) => (Math.max(lum(a), lum(b)) + .05) / (Math.min(lum(a), lum(b)) + .05);
const out = {};
S.screen = 'transactions'; UI.filters = {Category: 'Groceries'};
for (const pal of PALS.map((p) => p[0])) for (const [name, dark, lead] of [['paper', false, 'paper'], ['dark', true, 'paper'], ['ink', false, 'ink']]) {
  S.pal = pal; S.dark = dark; S.lead = lead; render();
  const token = document.querySelector('.ftoken'), base = parse(getComputedStyle(document.querySelector('.lead')).backgroundColor), fill = parse(getComputedStyle(token).backgroundColor);
  const surface = over(fill, base), text = parse(getComputedStyle(token.querySelector('.ft-edit')).color);
  out[pal + '-' + name] = Math.round(ratio(over(text, surface), surface) * 100) / 100;
  const field = over(parse(getComputedStyle(document.querySelector('.record-search')).backgroundColor), base), count = parse(getComputedStyle(document.querySelector('.rs-filter b')).color);
  out[pal + '-' + name + '-count'] = Math.round(ratio(over(count, field), field) * 100) / 100;
}
return out;"""
        data = chrome_probe('screen=transactions', '', measure)
        self.assertEqual(len(data), 6 * len(PALETTE_IDS))
        self.assertEqual({key: value for key, value in data.items() if value < 4.5}, {})

    def test_the_hub_records_the_change_as_applied_and_the_handoff_describes_it(self):
        index = (ROOT / 'docs/design/index.html').read_text()
        entry = [line for line in index.splitlines() if 'Transactions search and filters by the 2026-10-08 audit' in line]
        self.assertEqual(len(entry), 1)
        self.assertIn("state: 'applied'", entry[0])
        handoff = (ROOT / 'docs/design/mockups/root-screens.handoff.md').read_text()
        self.assertIn('## Transactions search and filter tokens (audit finding TX-1, 2026-10-08)', handoff)
        self.assertIn('Remove filter Category: Groceries', handoff)


# one record per caption or figures row: its line count, the first and last visible character of each line, and whether text runs past the lead
CAPTION_LINE_MEASURE = """
const out = [];
document.getElementById('scroll').querySelectorAll('div.cap, .figs').forEach((el) => {
  const chars = [], walker = document.createTreeWalker(el, NodeFilter.SHOW_TEXT);
  for (let n = walker.nextNode(); n; n = walker.nextNode()) for (let i = 0; i < n.textContent.length; i++) {
    const ch = n.textContent[i]; if (/\\s/.test(ch) && ch !== '\\u00A0') continue;
    const r = document.createRange(); r.setStart(n, i); r.setEnd(n, i + 1); const b = r.getBoundingClientRect();
    const clipped = n.parentElement.classList.contains('cs') && b.left < el.getBoundingClientRect().left + 0.8 * parseFloat(getComputedStyle(el).fontSize) - 0.5; /* the separator of a part that starts a line sits in the clipped margin */
    if (b.width && !clipped) chars.push({ch, top: Math.round(b.top), left: b.left, right: b.right});
  }
  const lines = {};
  chars.forEach((c) => { const k = Object.keys(lines).find((t) => Math.abs(t - c.top) < 6); (lines[k ?? c.top] ||= []).push(c); });
  const firsts = Object.values(lines).map((l) => l.sort((a, b) => a.left - b.left)[0].ch).join('');
  const lasts = Object.values(lines).map((l) => l.sort((a, b) => a.left - b.left).at(-1).ch).join('');
  const lead = el.closest('.lead, .tp-card') || el.parentElement, edge = lead.getBoundingClientRect().right;
  out.push({text: el.textContent.slice(0, 50), lines: Object.keys(lines).length, firsts, lasts, over: Math.max(0, ...chars.map((c) => c.right)) > edge + 0.5});
});
return out;"""


class CaptionSeparatorAndPlanningFiguresTests(unittest.TestCase):
    """PL-1 (merged with CA-13) and AS-19: a caption separator never starts a line (DESIGN.md section 4, Localization) and, since 2026-10-14, never ends one: it sits in a clipped margin before the part that it introduces. The Planning lead keeps one caption row and states the even-pace amount and the status unit as two labelled figures under it."""

    def test_capline_draws_each_part_after_the_first_with_its_separator_in_a_clipped_margin_and_keeps_the_text(self):
        data = browser("""
const cap = (parts) => page.run('capLine(' + JSON.stringify(parts) + ')');
const text = (parts) => { page.document.getElementById('scroll').innerHTML = cap(parts); return page.document.querySelector('#scroll .cap').textContent; };
console.log(JSON.stringify({
  two: cap([{b: 'Remaining'}, 'Expense limit']),
  one: cap(['Only']),
  skipped: cap(['A', '', null, 'B']),
  unit: cap([{b: 'Spent'}, {su: ['neg', 'Over', '\u20ac1.00']}, 'tail']),
  text: text([{b: 'Remaining'}, 'Expense limit', 'Estimate']),
}));
""")
        nbsp = '\u00a0'
        sep = f'<span class="cs" aria-hidden="true">{nbsp}\u00b7 </span>'
        self.assertEqual(data['two'], f'<div class="cap capsep"><span class="ci"><b class="nw">Remaining</b></span><wbr><span class="ci">{sep}<span class="nw">Expense limit</span></span></div>')
        self.assertEqual(data['one'], '<div class="cap"><span class="nw">Only</span></div>', 'a caption of one part has no separator and no wrapper')
        self.assertEqual(data['skipped'], f'<div class="cap capsep"><span class="ci"><span class="nw">A</span></span><wbr><span class="ci">{sep}<span class="nw">B</span></span></div>', 'an empty part leaves no dangling dot')
        self.assertIn(f'<span class="ci">{sep}<b class="su neg">', data['unit'])
        self.assertIn(f'<span class="ci">{sep}<span class="nw">tail</span></span>', data['unit'])
        self.assertEqual(data['text'], f'Remaining{nbsp}\u00b7 Expense limit{nbsp}\u00b7 Estimate', 'the text of the caption reads as before')

    def test_every_capline_caller_keeps_its_separators_in_the_margins(self):
        pages = ["S.screen = 'planning'", "S.screen = 'planning'; UI.page = 'subscription:Internet'", "S.screen = 'planning'; UI.page = 'trip'", "S.screen = 'planning'; UI.page = 'category:groceries'",
                 "S.screen = 'planning'; UI.page = 'category:transport'", "S.screen = 'capital'", "S.screen = 'capital'; UI.page = 'account:Everyday'", "S.screen = 'analytics'; UI.page = 'insight:laptop'",
                 "S.screen = 'planning'; selectReviewScenario('hidden')"]
        for setup in pages:
            for lang in ('en', 'ru'):
                data = browser("""
const caps = page.document.getElementById('scroll').querySelectorAll('div.cap').map((c) => c.innerHTML);
console.log(JSON.stringify(caps));
""", (f"S.lang = '{lang}'; " if lang == 'ru' else '') + setup)
                self.assertTrue(data, setup)
                for html in data:
                    seps, parts = len(re.findall(r'<span class="cs"', html)), len(re.findall(r'<span class="ci">', html))
                    self.assertEqual(seps, max(parts - 1, 0), f'{setup} {lang}: every part after the first carries one separator, in its margin')
                    self.assertNotIn('·', re.sub(r'<span class="cs"[^>]*>[^<]*</span>', '', html), f'{setup} {lang}: no separator sits in the text flow')

    def test_the_planning_caption_row_has_two_parts_and_the_over_state_states_the_overshoot_in_the_chart_once(self):
        # The hero states the €107.72 overshoot; the chart labels €187.72 ahead of even pace. The figures row keeps Even pace only.
        for lang, keys, cap, status in (('en', ['Even pace'], 'Remaining\u00a0· Expense limit \u00a0· Estimate', '€187.72 ahead'), ('ru', ['Равномерный темп'], 'Остаток\u00a0· лимит расходов \u00a0· Оценка', '187,72 € сверх темпа')):  # the budget holds a converted record: the Estimate word (taste audit 2026-10-12, BL-1)
            data = browser("""
const lead = page.document.querySelector('.lead'), cap = lead.querySelector('div.cap'), figs = lead.querySelector('.figs');
const f = figs.querySelectorAll('.f');
console.log(JSON.stringify({cap: cap.textContent, capInfo: cap.querySelectorAll('button.info').length, paceInCap: cap.textContent.includes('320') || cap.querySelectorAll('.su').length,
  count: f.length, keys: f.map((x) => x.querySelector('.k').textContent), chart: lead.querySelector('svg.pace .delta').textContent, figs: figs.textContent,
  order: [cap, figs, lead.querySelector('.sentcard, .sent')].map((el) => lead.children.indexOf(el))}));
""", f"S.screen = 'planning'; S.lang = '{lang}'")
            self.assertEqual(data['cap'].strip(), cap, lang)
            self.assertEqual((data['capInfo'], data['paceInCap']), (1, False), lang)
            self.assertEqual((data['count'], data['keys']), (1, keys), lang)
            self.assertEqual(data['chart'].replace('\u00a0', ' '), status, lang)
            self.assertNotIn('107', data['figs'], lang)
            self.assertEqual(data['order'], sorted(data['order']), 'the caption row is followed by the figures row and then the summary sentence')
            self.assertEqual(data['order'][1], data['order'][0] + 1, 'the figures row directly follows the caption row')

    def test_ahead_shows_the_warning_unit_on_pace_shows_only_the_pace_figure_and_hidden_mode_has_no_figures_row(self):
        data = browser("""
const read = (setup) => { page.run(setup + '; render()'); const lead = page.document.querySelector('.lead');
  return {keys: lead.querySelectorAll('.figs .k').map((k) => k.textContent), warn: lead.querySelectorAll('.figs .su.warn').length, neg: lead.querySelectorAll('.figs .su.neg').length, status: lead.querySelectorAll('.figs .f')[1]?.querySelector('.v').textContent ?? null,
    figs: lead.querySelectorAll('.figs').length, cap: lead.querySelector('div.cap').textContent}; };
console.log(JSON.stringify({ahead: read('D.budget.spent = 380; D.budget.ahead = 60'), pace: read('D.budget.spent = 320; D.budget.ahead = 0'), hidden: read("selectReviewScenario('hidden')")}));
""", "S.screen = 'planning'")
        self.assertEqual((data['ahead']['keys'], data['ahead']['warn'], data['ahead']['neg'], data['ahead']['status']), (['Even pace', 'Status'], 1, 0, 'Ahead €60.00'))
        self.assertEqual((data['pace']['keys'], data['pace']['warn'] + data['pace']['neg'], data['pace']['status']), (['Even pace'], 0, None))
        self.assertEqual(data['hidden']['figs'], 0)
        self.assertEqual(data['hidden']['cap'].strip(), 'Remaining · Expense limit')

    def test_the_figures_status_word_uses_the_label_color_and_a_caption_part_may_wrap_inside_itself(self):
        css = MOCKUP.read_text()
        self.assertRegex(css, r'\.lead \.figs \.su\{[^}]*color:var\(--lead-ink\)')
        self.assertIn('.lead .cap .su,.lead .figs .su{white-space:nowrap', css)
        rule = css_rule('.cap>.nw')
        for declaration in ('display:inline-block', 'max-width:100%', 'white-space:normal'):
            self.assertIn(declaration, rule)

    def test_no_caption_line_starts_or_ends_with_a_separator_or_runs_past_the_lead_in_english_and_russian_at_both_widths_and_sizes(self):
        measure = CAPTION_LINE_MEASURE
        cases = [('screen=planning', ''), ('screen=planning', "UI.page='subscription:Internet';render()"), ('screen=planning&detail=ro', "UI.page='trip';render()"),
                 ('screen=planning', "UI.page='category:groceries';render()"), ('screen=capital', "selectReviewScenario('missing-rate');render()"),
                 ('screen=analytics', "UI.page='insight:laptop';render()")]
        variants = ('', '&size=xxL', '&size=xxL&profile=compact', '&size=xxL&lang=ru&profile=compact', '&lang=ru&size=xxL')
        probes = [(fragment + variant, setup) for fragment, setup in cases for variant in variants]
        for (fragment, setup), lines in zip(probes, chrome_cases([(fragment, setup, measure) for fragment, setup in probes]), strict=True):
            for line in lines:
                self.assertNotRegex(line['firsts'], r'[·–—-]', f'{fragment} {setup} {line}')
                self.assertNotIn('·', line['lasts'], f'{fragment} {setup} {line}: no line ends with a separator')
                self.assertFalse(line['over'], f'{fragment} {setup} {line}')

    def test_the_hub_records_the_change_as_applied_and_the_handoff_describes_it(self):
        index = (ROOT / 'docs/design/index.html').read_text()
        entry = [line for line in index.splitlines() if 'Caption separator and Planning figures by the 2026-10-08 audit' in line]
        self.assertEqual(len(entry), 1)
        self.assertIn("state: 'applied'", entry[0])
        self.assertIn('PL-1', entry[0])
        handoff = (ROOT / 'docs/design/mockups/root-screens.handoff.md').read_text()
        self.assertIn('## Caption separator and Planning figures (audit findings PL-1 and CA-13, 2026-10-08)', handoff)
        self.assertIn('a figures row with the even-pace amount and the status unit', handoff)
