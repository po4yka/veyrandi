"""Signature moves of the root screens: structure that the template must keep. Move 1 is the track and strip language; move 2 is the context cover card; move 3 is the entity mark family; move 4 is the fact cards, the story page, and the Ask AI conversation; move 5 is the Flow diagram with flat bands; move 6 is the calendar tile language."""
import decimal
import json
import os
import pathlib
import re
import subprocess
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
MOCKUP = pathlib.Path(os.environ.get('MOCKUP_PATH', ROOT / 'docs/design/mockups/root-screens.html'))
RUNTIME = ROOT / 'tools/tests/mockup_runtime.cjs'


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
        # the Overview Categories header sheet and both Analytics Categories sheets render the list with no strip; a bare share needs its basis
        data = browser("""
const sheet = () => { const root = page.document.createElement('div'); root.innerHTML = page.document.querySelector('[role="dialog"]').innerHTML;
  return {cap: root.querySelectorAll('.strip-cap').map(x => x.textContent), strip: root.querySelectorAll('.strip').length, rows: root.querySelectorAll('.category-values .row').length}; };
const out = {};
page.run("sectionDetail('Categories')"); out.overview = sheet();
page.run("UI.sheet = null; S.screen = 'analytics'; render(); handleAction('analytics-categories', {})"); out.analytics = sheet();
page.run("UI.sheet = null; AN.report.account = D.accounts[0].n; anCategoriesReport()"); out.filtered = sheet();
page.run("S.lang = 'ru'; UI.sheet = null; render(); anCategoriesReport()"); out.ru = page.document.querySelector('[role="dialog"]').innerHTML.includes('Доля учтённых расходов');
console.log(JSON.stringify(out));
""")
        for name in ('overview', 'analytics', 'filtered'):
            self.assertEqual(data[name]['cap'], ['Share of recorded expense'], name)
            self.assertEqual(data[name]['strip'], 0, name)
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
        self.assertEqual(data['ru'], ['Жильё 54,60%'])
        self.assertEqual(data['compact'], ['Housing 54.60%'])
        self.assertEqual(data['compactRu'], ['Жильё 54,60%'])
        # a segment too narrow for its label prints nothing: the rows name every segment
        narrow = browser("""
console.log(JSON.stringify(page.run("categoryStripLabel('housing', 20, 100, 5)")));
""")
        self.assertEqual(narrow, '')

    def test_transactions_day_headers_carry_a_day_total_bar(self):
        data = browser("""
const headers = page.document.querySelectorAll('.gh-bar');
console.log(JSON.stringify({ledger: page.run('D.monthActual'), days: headers.map(h => ({text: h.querySelector('b').textContent, hidden: h.querySelector('.day-track').getAttribute('aria-hidden'),
  width: h.querySelectorAll('.day-track i').map(i => i.getAttribute('style'))}))}));
""", "S.screen = 'transactions'")
        spend = {}
        for record in data['ledger']:
            amount = decimal.Decimal(record['amount'])
            if amount < 0:
                spend[record['date']] = spend.get(record['date'], decimal.Decimal(0)) - amount
        self.assertEqual(len(data['days']), len({x['date'] for x in data['ledger']}))
        largest = max(spend.values())
        fills = [width for day in data['days'] for width in day['width']]
        self.assertEqual(len(fills), len(spend))
        self.assertIn('width:100.0%', fills)
        expected = sorted(f"width:{float(value / largest * 100):.1f}%" for value in spend.values())
        self.assertEqual(sorted(fills), expected)
        self.assertTrue(all(day['hidden'] == 'true' for day in data['days']))
        track = css_rule('.gh .day-track')
        self.assertIn('height:3px', track)
        self.assertIn('background:var(--track)', track)
        self.assertIn('background:var(--ink)', css_rule('.gh .day-track i'))

    def test_hidden_transactions_show_no_day_fill(self):
        data = browser("console.log(JSON.stringify({fills: page.document.querySelectorAll('.day-track i').length}));", "S.screen = 'transactions'; hiddenAmounts = true")
        self.assertEqual(data['fills'], 0)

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
        self.assertIn('€62.87', data['head'])
        self.assertIn('/ month', data['head'])
        self.assertIn('€754.44 / year', data['head'])
        self.assertEqual([row['key'] for row in data['rows']], ['subscription:Internet', 'subscription:Video streaming', 'subscription:Mobile plan'])
        self.assertEqual([row['fill'] for row in data['rows']], [['width:39.6%'], ['width:20.7%'], ['width:19.1%']])
        self.assertEqual([row['trackHidden'] for row in data['rows']], ['true'] * 3)
        internet, video, mobile = (row['text'] for row in data['rows'])
        self.assertIn('€298.80 / year · renews 2 Oct', internet)
        self.assertIn('40%', internet)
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
        self.assertIn('≈ €12,979.00', data[0]['head'])
        self.assertIn('€1,920.00', data[1]['head'])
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
        for selector in ('.strip', '.strip i', '.strip .sl', '.mini', '.gh .day-track', '.shr .trk', '.bs-head', '.bb', '.bb .nw-seg', '.bb .li-seg'):
            self.assertNotIn('gradient', css_rule(selector), selector)
        source = browser("console.log(JSON.stringify(page.run('BB_HATCH + balanceBar.toString() + categoryBreakdown.toString() + dayTrack.toString() + shareTrack.toString() + mini.toString()')));")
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

    def test_planning_shows_the_same_card_and_the_trip_page_leads_with_the_cover(self):
        data = browser("""
const out = {};
page.run("S.screen = 'planning'; render()");
const plan = page.document.querySelector('section[aria-label="Trips and events"]');
out.planning = {cards: plan.querySelectorAll('.cvcard').length, html: plan.querySelector('.cvcard').innerHTML};
page.run("S.screen = 'overview'; render()");
out.overviewHtml = page.document.querySelector('section[aria-label="Trips and events"] .cvcard').innerHTML;
page.run('tpOpen()');
const lead = page.document.querySelector('.page-trip .lead, .lead');
out.trip = {covers: lead.querySelectorAll('.cvcover').length, h1: lead.querySelectorAll('h1.cvname').map(x => x.textContent), heroes: lead.querySelectorAll('.hero-days').length, firstChild: lead.children[0].getAttribute('class'), old: lead.querySelectorAll('.cs-cv, .cs-trow').length, card: page.document.querySelectorAll('.cvcard').length};
console.log(JSON.stringify(out));
""")
        self.assertEqual(data['planning']['cards'], 1)
        self.assertEqual(data['planning']['html'], data['overviewHtml'], 'Planning reuses the Overview card')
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
for (const screen of ['overview', 'planning']) {
  page.run("S.screen = '" + screen + "'; render()");
  const card = page.document.querySelector('.cvcard');
  out[screen] = {text: card.textContent.replace(/\u00a0/g, ' '), fills: card.querySelectorAll('.cvtrack i').length, tracks: card.querySelectorAll('.cvtrack').length, hero: card.querySelector('.hero-days').getAttribute('aria-label')};
}
console.log(JSON.stringify(out));
""")
        for screen in ('overview', 'planning'):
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
        self.assertIn('background:var(--cv-mid)', cover)
        self.assertIn('color:var(--cv-pale)', css_rule('.cvart'))
        self.assertIn('height:4px', css_rule('.cvtrack'))

    def test_cover_colors_follow_design_md_and_the_cover_ink_holds_4_5_to_1(self):
        css = MOCKUP.read_text()
        design = (ROOT / 'DESIGN.md').read_text()
        table = {name.lower(): colors for name, *colors in re.findall(r'\|\s*(Lagoon|Verdant|Twilight|Copper)[^|]*\|\s*`(#\w+)`\s*\|\s*`(#\w+)`\s*\|\s*`(#\w+)`', design)}
        self.assertEqual(sorted(table), ['copper', 'lagoon', 'twilight', 'verdant'])
        found = {}
        for pal, mid, pale, ink in re.findall(r'\.app\[data-pal=(\w+)\]\{--cv-mid:(#\w+);--cv-pale:(#\w+);--cv-ink:(#\w+)\}', css):
            found[pal] = (mid.upper(), pale.upper(), expanded(ink).upper())
        self.assertEqual(sorted(found), ['copper', 'harbor', 'lagoon', 'twilight', 'verdant'])
        for pal, (_deep, mid, pale) in table.items():
            self.assertEqual(found[pal][:2], (mid.upper(), pale.upper()), pal + ' takes the middle and pale colors of DESIGN.md section 9')
        for pal, (mid, pale, ink) in found.items():
            self.assertGreaterEqual(contrast(mid, ink), 4.5, pal + ' cover text')
            self.assertNotEqual(mid, pale)

    def test_zoom_between_card_and_trip_page_is_soft_and_reduced_motion_replaces_the_view(self):
        data = browser("""
const E = page.document.createElement('div').constructor;
const calls = [];
E.prototype.animate = function (frames, options) { calls.push({cls: this.getAttribute('class') || '', frames, options}); };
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
        self.assertEqual(zoom['options']['duration'], 320)
        self.assertEqual(zoom['frames'][1], {'transform': 'none'})
        self.assertEqual(zoom['frames'][0]['transform'], 'translate(0px, 572px) scale(0.96)')
        easing = [float(x) for x in re.search(r'cubic-bezier\(([^)]*)\)', zoom['options']['easing']).group(1).split(',')]
        self.assertTrue(all(0 <= easing[i] <= 1 for i in (1, 3)), 'an ease-out curve that never passes the end value')
        self.assertTrue(data['fades'] and set(data['fades']) == {200})
        self.assertEqual(data['backCovers'], 1)
        self.assertEqual(data['backPage'], 1)
        self.assertEqual((data['reducedOpen'], data['reducedBack']), (0, 0), 'Reduce Motion plays no animation')
        self.assertEqual(data['reducedPage'], 1, 'the trip page still opens')

    def test_customize_move_settles_neighbors_without_overshoot_or_lift(self):
        data = browser("""
const E = page.document.createElement('div').constructor;
const calls = [];
E.prototype.animate = function (frames, options) { calls.push({block: this.getAttribute('data-block'), frames, options}); };
E.prototype.getBoundingClientRect = function () { const all = page.document.querySelectorAll('[role="dialog"] .preview-item[data-block]'); return {left: 0, width: 300, height: 50, top: all.indexOf(this) * 50}; };
page.run("window.matchMedia = (query) => ({ matches: false, media: query })");
page.document.querySelector('[data-action="customize"]').click();
const order = page.document.querySelectorAll('[role="dialog"] .preview-item[data-block]').map(x => x.getAttribute('data-block'));
page.document.querySelector('[data-action="dashboard:up:accounts"]').click();
const moved = calls.map(c => ({block: c.block, from: c.frames[0].transform, to: c.frames[1].transform, duration: c.options.duration}));
page.run("window.matchMedia = (query) => ({ matches: query.includes('reduce'), media: query })");
calls.length = 0; page.document.querySelector('[data-action="dashboard:up:upcoming"]').click();
console.log(JSON.stringify({order, moved, reduced: calls.length}));
""")
        self.assertEqual(data['order'][:2], ['cashflow', 'accounts'])
        self.assertEqual(sorted((m['block'], m['from']) for m in data['moved']), [('accounts', 'translateY(50px)'), ('cashflow', 'translateY(-50px)')])
        self.assertTrue(all(m['to'] == 'none' and m['duration'] == 240 for m in data['moved']))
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
        self.assertIn('.app{--tile-mix:14%}.app.dark{--tile-mix:22%}', text)
        tile = css_rule('.g.tile')
        self.assertIn('border-radius:13px', tile)
        self.assertIn('color-mix(in srgb,var(--cc) var(--tile-mix),var(--tile-surface,var(--bg)))', tile)
        for surface in ('.preview-sheet{--tile-surface:var(--sheet)}', '.grp{--tile-surface:var(--sheet-cell)}', '.lead{--tile-surface:var(--lead);--tile-mix:var(--lead-mix)}'):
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
        self.assertEqual(sticker, {'die': 1, 'tile': 0, 'name': 'Market', 'category': 'Groceries', 'before': True, 'cc': '--cc:var(--c-groceries)'})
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
        self.assertEqual(data, {'mark': 1, 'name': 'Market'})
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
out.keyline = page.document.querySelector('section[aria-label="Subscriptions"] .row .g.die b').getAttribute('class');
page.run("S.screen = 'analytics'; render()");
out.trip = page.document.querySelectorAll('.row .g.die.ctx').length;
out.glyphs = page.document.querySelectorAll('.row .g.die b svg.lc').length;
console.log(JSON.stringify(out));
""", "S.chips = 'sticker'")
        self.assertEqual(sticker['subs'], 3)
        self.assertEqual(sticker['trip'], 1)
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
console.log(JSON.stringify({text: notes.textContent.includes('Entity marks.'), bare: notes.textContent.includes('bare glyph'), status: p.getAttribute('data-status'), shown: p.getAttribute('data-shown')}));
""", "S.chips = 'sticker'")
        self.assertEqual(data, {'text': True, 'bare': False, 'status': 'proposed', 'shown': 'true'})
        flat = browser("""
page.run("S.screen = 'planning'; render()");
console.log(JSON.stringify(page.document.querySelector('[data-proposal="entity-stickers"]').getAttribute('data-shown')));
""", "S.chips = 'flat'")
        self.assertEqual(flat, 'false')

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
        self.assertIn('A money comparison, not time lost', data['text'])
        self.assertEqual(data['hero'], 1)
        self.assertEqual(data['fill'], 'width:50.0%')
        self.assertEqual(data['track'], '80 of 160 paid hours')
        self.assertEqual(data['ends'], '0160 h paid')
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
console.log(JSON.stringify({card: sec.querySelectorAll('.fcard').length, rows: rows.map(r => [r.querySelector('.t').textContent, r.querySelector('.amt .a').textContent, r.querySelectorAll('.g.tile').length]),
  header: sec.querySelector('.sh').textContent, dots: sec.querySelectorAll('.ndot').length, lightbulb: sec.innerHTML.includes('lightbulb')}));
page.run("AN.seen.add('laptop'); AN.seen.add('coverage'); render()");
const after = page.document.querySelector('section[aria-label="Insights"]');
console.log(JSON.stringify({card: sec.querySelectorAll('.fcard').length, rows: rows.map(r => [r.querySelector('.t').textContent, r.querySelector('.amt .a').textContent, r.querySelectorAll('.g.tile').length]), header: sec.querySelector('.sh').textContent, dots: sec.querySelectorAll('.ndot').length, lightbulb: sec.innerHTML.includes('lightbulb'), after: after.querySelector('.sh').textContent, afterDots: after.querySelectorAll('.ndot').length}));
""", "S.screen = 'analytics'")
        self.assertEqual(data['card'], 1)
        self.assertEqual([[r[0].replace('New', ''), r[1]] for r in data['rows']], [['Subscriptions a year', '€754.44'], ['September coverage', '24 days'], ['Housing', '54.60%']])
        self.assertTrue(all(r[2] == 1 for r in data['rows']))
        self.assertFalse(data['lightbulb'])
        self.assertIn('4 new', data['header'])
        self.assertEqual(data['dots'], 4)
        self.assertIn('2 new', data['after'])
        self.assertEqual(data['afterDots'], 2)

    def test_opening_an_insight_marks_it_as_seen(self):
        data = browser("""
page.document.querySelector('[data-action="insight-page:subscriptions"]').click();
page.document.querySelector('[data-action="page-close"]').click();
console.log(JSON.stringify({seen: [...page.run('AN.seen')], header: page.document.querySelector('section[aria-label="Insights"] .sh').textContent}));
""", "S.screen = 'analytics'")
        self.assertEqual(data['seen'], ['subscriptions'])
        self.assertIn('3 new', data['header'])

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
        self.assertEqual(data['scope'], 'Sep 2026 · Personal · EUR · All accounts')
        self.assertEqual(data['scopeAction'], 'ai-scope')
        self.assertEqual([s[0] for s in data['suggestions']], ['ai-example', 'ai-example-move'])
        self.assertEqual((data['input'], data['textareas'], data['send']), (1, 0, 1))
        self.assertNotIn('Preview provider state', data['text'])
        self.assertNotIn('Example: recategorize', data['text'])
        self.assertEqual(data['back'], 1)
        self.assertEqual(data['panel'], ['aistate:idle', 'aistate:reading', 'aistate:example', 'aistate:unavailable', 'aistate:recategorize'])

    def test_answer_card_leads_with_its_evidence_then_sentence_then_source(self):
        data = browser("""
const scroll = page.document.getElementById('scroll');
const card = scroll.querySelector('.aians'), html = card.innerHTML;
console.log(JSON.stringify({question: scroll.querySelector('.aiq p').textContent, label: card.getAttribute('aria-label'), text: card.textContent,
  order: [html.indexOf('class="strip"'), html.indexOf('class="aitxt"'), html.indexOf('class="aisrc"'), html.indexOf('ai-records')], strip: card.querySelector('.strip').getAttribute('aria-hidden')}));
""", "ST.ai.route = 'device'; S.screen = 'analytics'; UI.page = 'ai'; UI.aiState = 'example'")
        self.assertEqual(data['question'], 'What did I spend in September?')
        self.assertEqual(data['label'], 'Fixture response')
        self.assertIn('€1,378.22', data['text'])
        self.assertIn('No generated prediction or provider answer', data['text'])
        self.assertEqual(data['order'], sorted(data['order']))
        self.assertNotIn(-1, data['order'])
        self.assertEqual(data['strip'], 'true')

    def test_hidden_answer_keeps_the_track_and_no_amounts(self):
        data = browser("""
const card = page.document.querySelector('.aians');
console.log(JSON.stringify({off: card.querySelectorAll('.strip.off').length, segments: card.querySelectorAll('.strip i').length, text: card.textContent, records: card.querySelectorAll('[data-action="ai-records"]').length}));
""", "ST.ai.route = 'device'; hiddenAmounts = true; S.screen = 'analytics'; UI.page = 'ai'; UI.aiState = 'example'")
        self.assertEqual((data['off'], data['segments'], data['records']), (1, 0, 0))
        self.assertNotRegex(data['text'], r'€\d')
        self.assertIn('Amounts are hidden', data['text'])

    def test_progress_row_is_cancellable_and_cancel_says_nothing_changed(self):
        data = browser("""
const scroll = () => page.document.getElementById('scroll');
const reading = scroll().querySelector('.aiprog');
const before = {text: reading.textContent, role: reading.getAttribute('role')};
page.document.querySelector('[data-action="ai-cancel"]').click();
console.log(JSON.stringify({before, after: scroll().textContent, progress: scroll().querySelectorAll('.aiprog').length}));
""", "ST.ai.route = 'device'; S.screen = 'analytics'; UI.page = 'ai'; UI.aiState = 'reading'")
        self.assertEqual(data['before'], {'text': 'Reading 23 recordsCancel', 'role': 'status'})
        self.assertIn('Canceled. Nothing changed.', data['after'])
        self.assertEqual(data['progress'], 0)

    def test_typed_question_without_a_provider_is_not_sent_and_shows_as_a_bubble(self):
        data = browser("""
page.document.getElementById('ai-query').value = 'Invent a prediction';
page.document.querySelector('[data-action="ai-submit"]').click();
const scroll = page.document.getElementById('scroll');
console.log(JSON.stringify({bubble: scroll.querySelector('.aiq p').textContent, text: scroll.textContent, answers: scroll.querySelectorAll('.aians').length}));
""", "ST.ai.route = 'device'; S.screen = 'analytics'; UI.page = 'ai'")
        self.assertEqual(data['bubble'], 'Invent a prediction')
        self.assertIn('Your question was not sent', data['text'])
        self.assertEqual(data['answers'], 0)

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
""", "ST.ai.route = 'device'; S.screen = 'analytics'; UI.page = 'ai'")
        self.assertEqual(data['entry']['label'], 'Proposed change')
        self.assertEqual(data['entry']['act'], 1)
        self.assertIn('Nothing is applied before Apply', data['entry']['text'])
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
        for word in ('Data scope', 'Sep 2026', 'EUR', 'All accounts', 'not available in this offline preview'):
            self.assertIn(word, data)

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
        variants = ['S.dark = true', "S.pal = 'copper'", "S.size = 'xxL'", "S.lead = 'ink'", "S.chips = 'flat'", "S.profile = 'compact'", "S.lang = 'ru'"]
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


CHROME = pathlib.Path('/Applications/Google Chrome.app/Contents/MacOS/Google Chrome')


def chrome_probe(fragment, setup, measure):
    """Run setup after load in headless Chrome and return what the measure function returns. The Node harness has no layout, so geometry and computed colors are measured here."""
    import tempfile
    with tempfile.TemporaryDirectory() as folder:
        page = pathlib.Path(folder) / 'page.html'
        script = ("<script>window.addEventListener('load',()=>{try{" + setup + "}catch(e){}setTimeout(()=>{let o;try{o=JSON.stringify((function(){" + measure
                  + "})())}catch(e){o='ERR '+e}const pre=document.createElement('pre');pre.id='__out';pre.textContent=o;document.body.appendChild(pre)},300)});</script></body>")
        page.write_text(MOCKUP.read_text().replace('</body>', script, 1))
        result = subprocess.run([str(CHROME), '--headless=new', '--disable-gpu', '--window-size=1600,1100', '--virtual-time-budget=4000', '--dump-dom', f'file://{page}#{fragment}'],
                                capture_output=True, text=True, timeout=90)
    found = re.search(r'<pre id="__out">(.*?)</pre>', result.stdout, re.S)
    assert found, result.stderr[-400:]
    import html
    return json.loads(html.unescape(found.group(1)))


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

    @unittest.skipUnless(CHROME.exists(), 'needs Chrome for layout')
    def test_ask_ai_composer_is_pinned_just_above_the_tab_bar_in_every_state(self):
        measure = ("const c=document.querySelector('.aicomp').getBoundingClientRect(),t=document.querySelector('.tabbar').getBoundingClientRect();"
                   "return {gap:Math.round(t.top-c.bottom)}")
        for fragment, state in (('screen=analytics&size=xxL', 'example'), ('screen=analytics&size=L', 'idle'), ('screen=analytics&size=xxL&lang=ru&profile=compact', 'recategorize'),
                                ('screen=analytics&size=L', 'unavailable')):
            data = chrome_probe(fragment, f"ST.ai.route = 'device'; anReviewAiState('{state}'); render();", measure)
            self.assertTrue(-8 <= data['gap'] <= 12, (fragment, state, data))  # the surface may run a few points under the glass tab bar, which grows with the text size, but never float above it

    @unittest.skipUnless(CHROME.exists(), 'needs Chrome for layout')
    def test_fact_card_action_holds_4_5_to_1_in_every_palette_and_lead(self):
        measure = """
const parse=(c)=>{let m=c.match(/color\\(srgb ([\\d.e-]+) ([\\d.e-]+) ([\\d.e-]+)/);if(m)return [+m[1]*255,+m[2]*255,+m[3]*255];m=c.match(/rgba?\\(([^)]+)\\)/);return m[1].split(/[ ,\\/]+/).slice(0,3).map(Number)};
const lum=([r,g,b])=>{const f=v=>{v/=255;return v<=.03928?v/12.92:Math.pow((v+.055)/1.055,2.4)};return .2126*f(r)+.7152*f(g)+.0722*f(b)};
const out={};
for(const scr of ['overview','analytics'])for(const dark of [false,true])for(const lead of ['paper','ink'])for(const pal of ['harbor','lagoon','verdant','twilight','copper']){
 S.screen=scr;S.dark=dark;S.lead=lead;S.pal=pal;render();
 const a=document.querySelector('.fcard .act'),st=getComputedStyle(a),x=lum(parse(st.color)),y=lum(parse(st.backgroundColor));
 out[[scr,dark,lead,pal].join('/')]=(Math.max(x,y)+.05)/(Math.min(x,y)+.05);
}
return out;"""
        data = chrome_probe('screen=overview', '', measure)
        self.assertEqual(len(data), 40)
        self.assertEqual({key: value for key, value in data.items() if value < 4.5}, {})

    @unittest.skipUnless(CHROME.exists(), 'needs Chrome for layout')
    def test_ask_ai_scope_capsule_is_a_capsule_and_holds_4_5_to_1_in_every_case(self):
        measure = """
const parse=(c)=>{let m=c.match(/color\\(srgb ([\\d.e-]+) ([\\d.e-]+) ([\\d.e-]+)(?: \\/ ([\\d.e-]+))?/);if(m)return [+m[1]*255,+m[2]*255,+m[3]*255,m[4]===undefined?1:+m[4]];m=c.match(/rgba?\\(([^)]+)\\)/);const p=m[1].split(/[ ,\\/]+/).map(Number);return [p[0],p[1],p[2],p.length>3?p[3]:1]};
const lum=([r,g,b])=>{const f=v=>{v/=255;return v<=.03928?v/12.92:Math.pow((v+.055)/1.055,2.4)};return .2126*f(r)+.7152*f(g)+.0722*f(b)};
const over=(top,base)=>top.slice(0,3).map((v,i)=>v*top[3]+base[i]*(1-top[3]));
const out={};
for(const dark of [false,true])for(const lead of ['paper','ink'])for(const pal of ['harbor','lagoon','verdant','twilight','copper']){
 S.screen='analytics';S.dark=dark;S.lead=lead;S.pal=pal;UI.page='ai';UI.aiState='idle';render();
 const a=document.querySelector('.aiscope'),st=getComputedStyle(a),base=parse(getComputedStyle(document.querySelector('.lead')).backgroundColor);
 const bg=over(parse(st.backgroundColor),base),x=lum(parse(st.color)),y=lum(bg);
 out[[dark,lead,pal].join('/')]={ratio:(Math.max(x,y)+.05)/(Math.min(x,y)+.05),radius:st.borderRadius,height:a.getBoundingClientRect().height};
}
return out;"""
        data = chrome_probe('screen=analytics', '', measure)
        self.assertEqual(len(data), 20)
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
        self.assertIn('Fixture response', data['text'])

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
        self.assertEqual(len(data['rows']), 2)  # the share row names a category chosen by rank and its percent, so it does not show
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
  inlineList: scroll.querySelectorAll('.preview-summary').length, head: scroll.querySelectorAll('.flow-src').map(x => x.textContent), cashColumns: scroll.querySelectorAll('.cash-columns').length};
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
const rects = scroll.querySelectorAll('.flow-n').map(n => [Number(n.getAttribute('x')), Number(n.getAttribute('height'))]);
const slots = scroll.querySelectorAll('.flow-labels li').map(li => { const m = /top:([\\d.]+)px;height:([\\d.]+)px/.exec(li.getAttribute('style')); return [Number(m[1]), Number(m[2])]; });
console.log(JSON.stringify({rects, slots, plot: Number(scroll.querySelector('.flow-plot').getAttribute('style').match(/height:([\\d.]+)px/)[1]), svg: scroll.querySelector('.flow-svg').getAttribute('viewBox')}));
""", "UI.flow = 'Flow'")
        income, right = data['rects'][0], data['rects'][1:]
        self.assertEqual(income[0], 0)
        self.assertAlmostEqual(income[1], sum(h for _, h in right), places=1)
        self.assertAlmostEqual(sum(h for _, h in right) + 4 * (len(right) - 1), data['plot'], places=1)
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
        for variant in ("S.lang = 'ru'", "S.size = 'xxL'", "S.profile = 'compact'", "S.dark = true", "S.lead = 'ink'", "S.pal = 'copper'"):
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
        for fragment, setup in (('screen=overview', ''), ('screen=overview&size=xxL&lang=ru&profile=compact', ''), ('screen=overview&mode=dark', SHORTFALL)):
            data = chrome_probe(fragment, setup + "UI.flow='Flow';render();", """
const plot = document.querySelector('.flow-plot').getBoundingClientRect();
const labels = [...document.querySelectorAll('.flow-node')].map(b => b.getBoundingClientRect());
const svg = document.querySelector('.flow-svg').getBoundingClientRect();
const style = getComputedStyle(document.querySelector('.flow-band'));
return {plotW: plot.width, svgW: svg.width, heights: labels.map(r => r.height), inside: labels.every(r => r.left >= plot.left - 1 && r.right <= plot.right + 1 && r.top >= plot.top - 1 && r.bottom <= plot.bottom + 1),
  overlap: labels.some((r, i) => i && r.top < labels[i - 1].bottom - 0.5), fill: style.fill, image: style.backgroundImage, scroll: document.documentElement.scrollWidth <= window.innerWidth};
""")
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
proto.animate = function (frames, options) { calls.push([this.dataset.day || this.tagName, options.duration, frames.length]); };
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
        self.assertEqual(by_day['2026-09-24']['pressed'], 'true')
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
out.selected = page.run('UI.agendaDay');
console.log(JSON.stringify(out));
""", f"S.screen = 'planning'; S.weekStart = '{start}'")
            self.assertEqual(data['disabled'], past)
            self.assertEqual(data['actions'], 0)
            self.assertTrue(all('past day' in label for label in data['labels']))
            self.assertEqual(data['selected'], '2026-09-24')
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
""", "S.screen = 'overview'")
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
        ru = browser("console.log(JSON.stringify(page.document.querySelector('.runway').getAttribute('aria-label')))", "S.screen = 'overview'; S.lang = 'ru'")
        self.assertTrue(ru.startswith('Ближайшие 14 дней, с '), ru)
        self.assertIn('плановый платёж', ru)
        hidden = browser("""
const runway = page.document.querySelector('.runway');
console.log(JSON.stringify({label: runway.getAttribute('aria-label'), tint: runway.querySelectorAll('.tint').length, rows: runway.parentElement.querySelectorAll('.row').length}));
""", "S.screen = 'overview'; hiddenAmounts = true")
        self.assertIn('Next 14 days', hidden['label'])
        self.assertEqual(hidden['label'].count('planned item'), 6)
        self.assertNotRegex(hidden['label'], r'\d{2,}\.\d{2}|\u20ac|EUR|\u2022')
        self.assertEqual(hidden['tint'], 6, 'the schedule stays: only the amounts are hidden')
        self.assertEqual(hidden['rows'], 3)

    def test_runway_with_nothing_planned_keeps_the_tiles_and_says_so(self):
        data = browser("""
const runway = page.document.querySelector('.runway');
console.log(JSON.stringify({count: runway.querySelectorAll('.grid .c').length, tint: runway.querySelectorAll('.tint').length, label: runway.getAttribute('aria-label')}));
""", "S.screen = 'overview'; D.upcoming = []")
        self.assertEqual(data['count'], 14)
        self.assertEqual(data['tint'], 0)
        self.assertEqual(data['label'], 'Next 14 days, 24 Sep to 7 Oct: nothing planned')

    def test_the_month_grid_opens_from_the_strip_and_reduce_motion_is_immediate(self):
        data = browser(self.STUBS + """
page.run("window.matchMedia = () => ({matches: false})");
page.run("monthSheet()");
const moving = calls.filter(c => c[1] === 260), fading = calls.filter(c => c[1] === 200);
const out = {moving: moving.map(c => c[0]), fading: fading.length};
calls.length = 0;
page.run("UI.sheet = null; render(); window.matchMedia = () => ({matches: true})");
page.run("monthSheet()");
out.reduced = calls.length;
console.log(JSON.stringify(out));
""", "S.screen = 'planning'")
        self.assertEqual(data['moving'], ['2026-09-21', '2026-09-22', '2026-09-23', '2026-09-24', '2026-09-25', '2026-09-26', '2026-09-27'])
        self.assertGreater(data['fading'], 0)
        self.assertEqual(data['reduced'], 0, 'Reduce Motion shows the sheet at once')

    def test_the_transition_has_no_overshoot(self):
        source = browser("console.log(JSON.stringify(page.run('landWeek.toString()')))")
        self.assertIn('cubic-bezier(.22,.61,.36,1)', source)
        self.assertIn('prefersReducedMotion()', source)
        for curve in re.findall(r'cubic-bezier\(([^)]*)\)', source):
            values = [float(v) for v in curve.split(',')]
            self.assertTrue(all(0 <= v <= 1 for v in (values[1], values[3])), curve)

    def test_notes_and_decisions_state_what_is_applied_and_what_is_proposed(self):
        data = browser("""
const notes = page.document.getElementById('notes');
const p = notes.querySelector('[data-proposal="upcoming-runway"]');
console.log(JSON.stringify({status: p.getAttribute('data-status'), shown: p.getAttribute('data-shown'), tiles: notes.textContent.includes('Calendar tiles.')}));
""", "S.screen = 'overview'")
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
        for fragment in ('screen=planning', 'screen=planning&size=xxL&lang=ru&profile=compact&weekStart=sunday'):
            data = chrome_probe(fragment, "", """
const strip = document.querySelector('#planning-calendar'), tiles = [...strip.children], box = strip.getBoundingClientRect();
const button = document.querySelector('[data-action="agenda-expand"]').getBoundingClientRect();
return {n: tiles.length, h: tiles.map(t => t.getBoundingClientRect().height), w: tiles.map(t => t.getBoundingClientRect().width), inside: tiles.every(t => t.getBoundingClientRect().right <= box.right + 1),
  button: [button.width, button.height], scroll: document.documentElement.scrollWidth <= window.innerWidth, image: getComputedStyle(tiles[3]).backgroundImage};
""")
            self.assertEqual(data['n'], 7, fragment)
            self.assertTrue(all(h >= 44 for h in data['h']), (fragment, data['h']))
            self.assertTrue(all(w >= 40 for w in data['w']), (fragment, data['w']))
            self.assertTrue(data['inside'] and data['scroll'], fragment)
            self.assertGreaterEqual(data['button'][0], 44)
            self.assertGreaterEqual(data['button'][1], 44)
            self.assertEqual(data['image'], 'none')
        for fragment in ('screen=overview', 'screen=overview&size=xxL&lang=ru&profile=compact'):
            data = chrome_probe(fragment, "", """
const runway = document.querySelector('.runway'), box = runway.getBoundingClientRect(), tiles = [...runway.querySelectorAll('.grid .c')].map(t => t.getBoundingClientRect());
const rows = document.querySelector('.runway ~ .rows').getBoundingClientRect();
return {n: tiles.length, inside: tiles.every(r => r.left >= box.left - 1 && r.right <= box.right + 1), w: Math.min(...tiles.map(r => r.width)), rowsBelow: rows.top >= box.bottom, scroll: document.documentElement.scrollWidth <= window.innerWidth};
""")
            self.assertEqual(data['n'], 14, fragment)
            self.assertTrue(data['inside'] and data['rowsBelow'] and data['scroll'], (fragment, data))
            self.assertGreaterEqual(data['w'], 20, fragment)
