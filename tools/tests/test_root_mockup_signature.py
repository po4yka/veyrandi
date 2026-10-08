"""Signature moves of the root screens: structure that the template must keep. Move 1 is the track and strip language."""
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


if __name__ == '__main__':
    unittest.main()
