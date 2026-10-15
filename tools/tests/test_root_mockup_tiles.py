"""The Overview tiles under Cash flow read the fixture through public markup; exact values come from independent decimal sums."""
import decimal
import json
import math
import os
import re
import pathlib
import subprocess
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
MOCKUP = pathlib.Path(os.environ.get('MOCKUP_PATH', ROOT / 'docs/design/mockups/root-screens.html'))
RUNTIME = ROOT / 'tools/tests/mockup_runtime.cjs'
D = decimal.Decimal

# Reads every tile: its title, route, scope, figure, legend, and chart label.
TILES = """const tileEl = (title) => page.document.querySelectorAll('.tiles .tile').find(t => t.getAttribute('aria-label') === title); const tile = (title) => tiles().find(t => t.title === title); const tiles = () => page.document.querySelectorAll('.tiles .tile').map(t => { const h = t.querySelector('.tile-h'), q = (s) => t.querySelector(s);
  return {title: h.textContent, action: h.getAttribute('data-action'), scope: q('.tile-k')?.textContent ?? null, hero: q('.hero')?.getAttribute('aria-label') ?? null,
    note: q('.tile-note')?.textContent ?? null, foot: q('.tile-foot')?.textContent ?? null, img: q('[role="img"]')?.getAttribute('aria-label') ?? null,
    cols: t.querySelectorAll('.tcol').map(c => ({cls: c.getAttribute('class'), track: c.querySelector('.trk').getAttribute('class'), mark: c.querySelector('i')?.getAttribute('class') ?? '', fill: c.querySelector('i')?.getAttribute('style') ?? null})),
    legendLabel: q('.tile-legend')?.getAttribute('aria-label') ?? null, ringLabel: q('.ring')?.getAttribute('aria-label') ?? null,
    legend: t.querySelectorAll('.tile-legend li').map(li => li.textContent), of: q('.tile-of')?.textContent ?? null, left: q('.tile-left')?.textContent ?? null, circles: t.querySelectorAll('circle').map(c => ({r: Number(c.getAttribute('r')), sw: Number(c.getAttribute('stroke-width')), dash: c.getAttribute('stroke-dasharray'), cap: c.getAttribute('stroke-linecap')})), arcs: t.querySelectorAll('circle').map(c => c.getAttribute('stroke-dasharray'))}; });"""


def browser(script):
    source = f"const {{loadMockup}} = require({json.dumps(str(RUNTIME))}); const page = loadMockup({json.dumps(str(MOCKUP))}); page.run('render()'); {TILES} {script}"
    result = subprocess.run(['node', '-e', source], capture_output=True, text=True, timeout=20)
    if result.returncode:
        raise AssertionError(result.stderr + result.stdout)
    return json.loads(result.stdout)


class RootMockupTilesTests(unittest.TestCase):
    def test_six_tiles_follow_cash_flow_in_one_grid_with_their_routes(self):
        data = browser("""const t = tiles(), grids = page.document.querySelectorAll('.tiles').length;
page.document.querySelector('[data-action="ov-goal"]').click(); page.document.querySelector('[role="dialog"] [data-action="ov-go:planning"]').click(); const screen = page.run('S.screen');
console.log(JSON.stringify({tiles: t, grids, screen, order: page.run('UI.dashboard')}));""")
        self.assertEqual(data['screen'], 'planning', 'the goal detail opens Planning like the tab bar')
        self.assertEqual(data['order'][:7], ['cashflow', 'week', 'spending', 'growth', 'liabilities', 'assets', 'goal'], 'rows: Week and Top spending, Net worth and Liabilities, Assets and the goal')
        self.assertEqual(data['grids'], 1, 'adjacent tiles share one two-up grid')
        routes = [(t['title'], t['action']) for t in data['tiles']]
        self.assertEqual(routes, [('Week', 'cash-list'), ('Top spending', 'ov-week-cats'), ('Net worth', 'capital-snapshots'), ('Liabilities', 'ov-liabilities'), ('Assets', 'ov-assets'), ('Emergency fund', 'ov-goal')])

    def test_week_is_the_recorded_expense_of_the_week_with_today(self):
        data = browser("""const a = tile('Week'); page.run("S.weekStart = 'sunday'; render()"); const b = tile('Week');
console.log(JSON.stringify({a, b, ledger: page.run('D.ledger')}));""")
        def spent(first, last):
            return sum((-D(r['amount']) for r in data['ledger'] if D(r['amount']) < 0 and first <= int(r['date'][-2:]) <= last), D(0))
        for tile, first in ((data['a'], 21), (data['b'], 20)):
            self.assertEqual(tile['hero'], f"≈\u00a0€{spent(first, 24):,.2f}", 'the week runs from the week start to today; it holds the converted record of 22 Sep (taste audit 2026-10-12, BL-1)')
            classes = [c['cls'] for c in tile['cols']]
            self.assertEqual(len(classes), 7)
            self.assertEqual(classes.index('tcol cur'), 24 - first, 'today is the current column')
            self.assertEqual(classes.count('tcol future'), 6 - (24 - first), 'the days after today show their tracks only')
            self.assertTrue(all(c['fill'] is None for c in tile['cols'] if 'future' in c['cls']))
        self.assertIsNone(data['a']['cols'][0]['fill'], 'Monday 21 Sep has no expense and draws no column')
        self.assertIn('Tue 22 Sep €65.74', data['a']['img'])

    def test_top_spending_names_the_other_segments_and_fills_the_ring(self):
        data = browser("""const el = page.document.querySelectorAll('.tiles .tile').find(t => t.getAttribute('aria-label') === 'Top spending');
console.log(JSON.stringify({legend: el.querySelectorAll('.tile-cats li').map(li => li.textContent), icon: el.querySelector('.tile-donut-ic')?.getAttribute('style'), foot: el.querySelector('.tile-top').textContent}));""")
        self.assertEqual(data['legend'], ['Health13%', 'Eating out12%', 'Subscriptions9%'], 'the other segments in ring order')
        shares = [int(re.search(r'(\d+)%', x).group(1)) for x in data['legend'] + [data['foot']]]
        self.assertEqual(sum(shares), 100, 'the legend and the top share add up to 100%')
        self.assertIn('var(--c-groceries)', data['icon'], 'the top category icon fills the ring in its color')

    def test_top_spending_arcs_are_the_shares_of_the_week(self):
        data = browser("console.log(JSON.stringify({t: tile('Top spending'), ledger: page.run('D.monthActual')}));")
        cats = {}
        for r in data['ledger']:
            if D(r['amount']) < 0 and '2026-09-21' <= r['date'] <= '2026-09-24':
                cats[r['category']] = cats.get(r['category'], D(0)) - D(r['amount'])
        total = sum(cats.values())
        shares = [float(v / total) for v in sorted(cats.values(), reverse=True)]
        arcs = data['t']['circles']
        c = 2 * math.pi * arcs[0]['r']
        visible = [float(a['dash'].split()[0]) + (a['sw'] if a['cap'] == 'round' else 0) for a in arcs]
        gap = (c - sum(visible)) / len(arcs)
        self.assertGreater(gap, 0, 'surface gaps between the segments')
        for share, v in zip(shares, visible):
            self.assertAlmostEqual((v + gap) / c, share, places=3, msg='each segment and its gap is the category share of the week')

    def test_a_tile_can_lead_and_russian_covers_every_tile(self):
        data = browser("""page.run("UI.dashboard = ['week', 'cashflow', 'spending']; render()"); const lead = page.document.querySelectorAll('.lead .tiles .tile').length;
page.run("UI.dashboard = ['cashflow', 'week', 'spending', 'growth', 'liabilities', 'assets', 'goal']; S.lang = 'ru'; render()");
console.log(JSON.stringify({lead, ru: page.document.querySelector('.tiles').textContent}));""")
        self.assertEqual(data['lead'], 1, 'a tile first in the order leads the screen inside its own grid')
        for english in ('Week', 'Top spending', 'Net worth', 'Liabilities', 'Assets', 'Emergency fund', 'This week', 'less than', 'Cash flow', 'valuation', 'Since', 'Decreasing', 'As of', 'Target', 'Remaining', 'Groceries'):
            self.assertNotIn(english, data['ru'], f'no English left in the Russian tiles: {english}')
        for russian in ('Неделя', 'Главные траты', 'Чистый капитал', 'Обязательства', 'Активы', 'Резервный фонд', 'Продукты'):
            self.assertIn(russian, data['ru'])

    def test_ipad_columns_keep_the_tiles_whole(self):
        data = browser("""page.run("S.profile = 'ipad11l'; render()"); const page_ = page.document.querySelector('.page');
console.log(JSON.stringify({cols: page.document.querySelector('.app').getAttribute('data-cols'), grids: page_.querySelectorAll('.tiles').length, tiles: page_.querySelectorAll('.tiles .tile').length}));""")
        self.assertEqual(data['cols'], '2')
        self.assertEqual((data['grids'], data['tiles']), (1, 6), 'one grid of six tiles inside the dashboard columns')

    def test_liabilities_do_not_depend_on_the_exchange_rate(self):
        data = browser("""page.run("selectReviewScenario('missing-rate'); render()"); console.log(JSON.stringify(tile('Liabilities')));""")
        self.assertEqual((data['hero'], data['of']), ('€1,920.00', 'Down €600.00 since 31\u00a0Mar\u00a0· −24%'), 'what is owed is in euros, so a missing GEL rate does not change it')

    def test_week_compares_with_the_same_days_of_last_week(self):
        data = browser("""const a = tile('Week'); page.run("S.weekStart = 'sunday'; render()"); console.log(JSON.stringify({a, b: tile('Week'), ledger: page.run('D.ledger')}));""")
        def spent(first, last):
            return sum((-D(r['amount']) for r in data['ledger'] if D(r['amount']) < 0 and first <= int(r['date'][-2:]) <= last and r['date'].startswith('2026-09')), D(0))
        for tile, first in ((data['a'], 21), (data['b'], 20)):
            diff = spent(first, 24) - spent(first - 7, 17)
            word = 'less' if diff < 0 else 'more'
            self.assertEqual(tile['foot'], f"≈\u00a0€{abs(diff):,.2f} {word} than at this point last week", f'week from {first} Sep')  # BL-1: the week holds the converted record
        self.assertEqual(data['a']['foot'], '≈\u00a0€60.01 less than at this point last week', '137.97 this week against 197.98 for 14–17 Sep')

    def test_net_worth_splits_the_change_into_cash_flow_and_valuation(self):
        data = browser("console.log(JSON.stringify({t: tile('Net worth'), diff: page.run('D.diff'), valuation: page.run('D.valuation'), growth: page.run('D.growth')}));")
        self.assertEqual(D(str(data['diff'])) + D(str(data['valuation'])), D(str(data['growth'])))
        self.assertEqual(data['t']['foot'], f"Cash flow ≈\u00a0+€{D(str(data['diff'])):,.2f} · valuation +€{D(str(data['valuation'])):,.2f}")  # BL-1: the Difference holds the converted record

    def test_net_worth_columns_are_the_monthly_change_of_the_snapshots(self):
        data = browser("console.log(JSON.stringify({t: tile('Net worth'), trend: page.run('D.trend'), now: page.run('D.netWorth')}));")
        ends = [D(str(v)) for _, v, _ in data['trend']] + [D(str(data['now']))]
        changes = [b - a for a, b in zip(ends, ends[1:])]
        self.assertEqual(data['t']['hero'], f"≈\u00a0+€{changes[-1]:,.2f}")  # the month holds the converted record (taste audit 2026-10-12, BL-1)
        self.assertEqual(data['t']['hero'], '≈\u00a0+€2,075.78')
        self.assertEqual(len(data['t']['cols']), 6, 'April to September')
        self.assertEqual(data['t']['cols'][-1]['cls'], 'tcol cur')
        top = max(changes)
        for col, v in zip(data['t']['cols'], changes):
            self.assertEqual(col['fill'].split(';')[0], 'bottom:0.0%', 'with no loss the zero line is the bottom of the track')
            self.assertAlmostEqual(float(col['fill'].split(';')[1].removeprefix('height:').removesuffix('%')), float(v / top * 100), delta=0.06)
        self.assertIn('August +€223.22', data['t']['img'])

    def test_assets_strip_rows_are_the_three_largest_parts_and_other(self):
        data = browser("console.log(JSON.stringify({t: tile('Assets'), acc: page.run('FIXTURE_INPUT.accounts'), inv: page.run('FIXTURE_INPUT.investments'), rate: page.run('FIXTURE_INPUT.rateGEL')}));")
        rate = D(str(data['rate']))
        eur = lambda a: D(str(a['gel'])) * rate if 'gel' in a else D(str(a['v'])) + D(str(a.get('gelPart', 0))) * rate
        parts = sorted([(a['n'], eur(a)) for a in data['acc']] + [(x['n'], D(str(x['v']))) for x in data['inv']], key=lambda x: -x[1])
        total = sum(v for _, v in parts)
        self.assertEqual(total, D('12979.00'), 'the Cash account counts its 50 GEL part')
        self.assertEqual((data['t']['scope'], data['t']['hero']), ('As of 24 Sep', f"€{total:,.2f}"), 'the total is the figure; the scope says when it is valued')
        shown = parts[:3] + [('Other', sum(v for _, v in parts[3:]))]
        raw = [v / total * 100 for _, v in shown]
        pct = [int(r) for r in raw]
        for i in sorted(range(len(raw)), key=lambda i: -(raw[i] - pct[i]))[:100 - sum(pct)]:
            pct[i] += 1
        self.assertEqual(data['t']['legend'], [f"{n}{p}%" for (n, _), p in zip(shown, pct)])
        self.assertEqual(pct, [67, 17, 9, 7], 'the rows add up to 100%; plain rounding gives 101%')

    def test_goal_ring_keeps_a_gap_below_the_target(self):
        data = browser("console.log(JSON.stringify({t: tiles().find(t => ['Emergency fund', 'Goals'].includes(t.title)), fund: page.run('FUND.goals[0]')}));")
        g = data['fund']
        self.assertEqual((data['t']['scope'], data['t']['hero']), (None, '€3,000.00'), 'the saved amount is the figure')
        self.assertEqual((data['t']['of'], data['t']['left']), ('of €5,000.00', '€2,000.00to go'), 'the figure says what it is out of; the rest reads value first')
        self.assertEqual(data['t']['foot'], 'Next €250.00 on 1 Oct', 'the next step of the goal')
        arc = data['t']['circles'][1]
        c, dash = 2 * math.pi * arc['r'], float(arc['dash'].split()[0])
        visible = dash + (arc['sw'] if arc['cap'] == 'round' else 0)
        self.assertAlmostEqual(visible / c, g['balance'] / g['target'], places=3, msg='the drawn arc, caps included, is the saved share of the ring')
        self.assertGreaterEqual(c - visible, arc['sw'], 'one stroke width of track shows between the caps')

    def test_liabilities_line_states_the_change_and_its_direction(self):
        data = browser("console.log(JSON.stringify({t: tile('Liabilities'), trend: page.run('D.trend'), now: page.run('D.liabilities'), debts: page.run('FIXTURE_INPUT.debts'), dots: page.document.querySelectorAll('.tiles .tile').find(t => t.getAttribute('aria-label') === 'Liabilities').querySelectorAll('.tline .dot').length}));")
        first, now = D(str(data['trend'][0][2]['liabilities'])), D(str(data['now']))
        self.assertEqual(now, sum(D(str(d['v'])) for d in data['debts']), 'what is owed is the sum of the debts')
        self.assertEqual(data['t']['hero'], f"€{now:,.2f}", 'the amount owed is the figure')
        self.assertEqual(data['t']['of'], f"Down €{first - now:,.2f} since 31\u00a0Mar\u00a0· −{round((first - now) / first * 100)}%", 'the change in words, then its scale')
        self.assertEqual(data['t']['of'], 'Down €600.00 since 31\u00a0Mar\u00a0· −24%')
        due = min((d for d in data['debts'] if d.get('repayment')), key=lambda d: d['repayment']['date'])['repayment']
        self.assertEqual((due['amount'], due['date']), ('250.00', '2026-10-15'))
        self.assertEqual(data['t']['foot'], 'Next payment €250.00 on 15 Oct', 'the next payment of a debt is the next step')
        self.assertEqual((data['t']['scope'], data['dots']), (None, 2), 'a dot at the start and at today')
        self.assertEqual(data['t']['img'], 'Liabilities went from €2,520.00 on 31 Mar to €1,920.00 on 24 Sep.')

    def test_top_spending_is_this_weeks_spending_by_category(self):
        data = browser("""const t = tile('Top spending'); page.run("handleAction('ov-week-cats', {})"); console.log(JSON.stringify({t, ledger: page.run('D.monthActual'), sheet: page.document.querySelector('[role="dialog"]').textContent}));""")
        cats = {}
        for r in data['ledger']:
            if D(r['amount']) < 0 and '2026-09-21' <= r['date'] <= '2026-09-24':
                cats[r['category']] = cats.get(r['category'], D(0)) - D(r['amount'])
        total, top = sum(cats.values()), max(cats.items(), key=lambda x: x[1])
        self.assertEqual(total, D('137.97'), 'the same records as the Week tile')
        self.assertEqual(top, ('groceries', D('90.95')))
        self.assertEqual((data['t']['scope'], data['t']['hero']), ('Groceries this week', f"≈\u00a0€{top[1]:,.2f}"))  # Groceries holds the converted record (taste audit 2026-10-12, BL-1)
        self.assertEqual(data['t']['foot'], f"{round(top[1] / total * 100)}% of this week")
        self.assertEqual(len(data['t']['arcs']), len(cats), 'up to five categories show as their own segments')
        self.assertTrue(all(float(a.split()[0]) > 0 for a in data['t']['arcs']))
        self.assertNotIn('Housing', data['t']['img'], 'the month\'s rent is not this week\'s spending')
        self.assertIn('Total €137.97', data['sheet'], 'the tile opens the week\'s categories with exact values')

    def test_flow_its_list_the_strip_and_the_ring_share_one_grouping(self):
        data = browser("""const out = {};
for (const n of [7, 5]) {
  page.run(`D.cats = D.cats.slice(0, ${n}); UI.flow = 'Flow'; UI.sheet = null; render()`);
  const nodes = page.document.querySelectorAll('.flow-labels li .fn-name').map(x => x.textContent).filter(x => x !== 'Difference');
  const strip = page.document.querySelectorAll('#category-chart-overview .strip i').length;
  page.run("handleAction('flow-list', {})");
  const list = page.document.querySelectorAll('[role="dialog"] .rows .row .t').map(x => x.textContent).filter(x => !['Income', 'Difference'].includes(x));
  out[n] = {nodes, strip, list};
}
console.log(JSON.stringify(out));""")
        self.assertEqual(data['7']['nodes'], ['Housing', 'Groceries', 'Eating out', 'Transport', 'Other'])
        self.assertEqual(data['5']['nodes'], ['Housing', 'Groceries', 'Eating out', 'Transport', 'Health'], 'a single leftover category stays its own node')
        for n in ('7', '5'):
            self.assertEqual(data[n]['list'], data[n]['nodes'], f'{n} categories: the Flow list rows are the Flow nodes')
            self.assertEqual(data[n]['strip'], len(data[n]['nodes']), f'{n} categories: the strip segments are the Flow nodes')

    def test_tiles_have_headings_and_open_their_details(self):
        data = browser("""const heads = page.document.querySelectorAll('.tiles .tile').map(t => [t.querySelector('h3.tile-t > button.tile-h, h3.tile-t button.tile-h') ? 'h3' : null, t.querySelector('h3')?.textContent]);
const sheets = {};
for (const a of ['ov-assets', 'ov-liabilities', 'ov-goal']) { page.run('UI.sheet = null; render()'); page.run(`handleAction('${a}', {})`); sheets[a] = page.document.querySelector('[role="dialog"]').textContent; }
console.log(JSON.stringify({heads, sheets, fixture: page.run('FIXTURE_INPUT')}));""")
        self.assertEqual([h for h, _ in data['heads']], ['h3'] * 6, 'each tile title is a heading, like a section title')
        f = data['fixture']
        for a in f['accounts'] + f['investments']:
            self.assertIn(a['n'], data['sheets']['ov-assets'], 'the Assets detail lists every part')
        for d in f['debts']:
            self.assertIn(d['n'], data['sheets']['ov-liabilities'])
            self.assertIn(f"€{D(str(d['v'])):,.2f}", data['sheets']['ov-liabilities'])
        self.assertIn('Remaining€2,000.00', data['sheets']['ov-goal'])

    def test_a_reached_goal_says_so(self):
        data = browser("page.run('FUND.goals[0].balance = 500000; render()'); console.log(JSON.stringify(tiles().find(t => t.title === 'Emergency fund')));")
        self.assertEqual((data['left'], data['foot']), ('Reached', None), 'a reached goal says so and has no next step')
        self.assertEqual(data['ringLabel'], '100% of the goal')

    def test_one_percent_sign_and_the_week_start_axis(self):
        data = browser("""page.run("S.lang = 'ru'; render()"); const ru = {pct: page.run('percentText("54,60")'), an: page.run('anPct(5)'), tile: page.run('pctText(66)'), share: page.run('categoryShareOf(752.5, 1378.22)')};
page.run("S.lang = 'en'; S.weekStart = 'sunday'; render()"); const sunday = page.run('cashAxisDays()'); page.run("S.weekStart = 'monday'; render()");
console.log(JSON.stringify({ru, sunday, monday: page.run('cashAxisDays()'), en: page.run('percentText("54.60")')}));""")
        self.assertEqual(data['ru'], {'pct': '54,60\u202f%', 'an': '5\u202f%', 'tile': '66\u202f%', 'share': '54,60\u202f%'}, 'one sign with a narrow no-break space in Russian')
        self.assertEqual(data['en'], '54.60%')
        self.assertEqual(data['monday'], [1, 7, 14, 21, 24, 28], 'September 2026 starts on a Tuesday; the Mondays are 7, 14, 21, and 28')
        self.assertEqual(data['sunday'], [1, 6, 13, 20, 24, 27], 'the axis follows the week-start setting like the Week tile')

    def test_assets_strengths_keep_three_to_one_against_the_tile(self):
        data = browser("console.log(JSON.stringify(page.document.querySelectorAll('.tiles .tile').find(t => t.getAttribute('aria-label') === 'Assets').querySelectorAll('.strip i').map(i => Number(/opacity:([\\d.]+)/.exec(i.getAttribute('style'))[1]))));")
        lin = lambda c: (c / 255 / 12.92) if c / 255 <= 0.04045 else ((c / 255 + 0.055) / 1.055) ** 2.4
        lum = lambda rgb: 0.2126 * lin(rgb[0]) + 0.7152 * lin(rgb[1]) + 0.0722 * lin(rgb[2])
        for ink, sheet in (((0x1D, 0x1D, 0x1F), (0xF2, 0xF2, 0xF7)), ((0xF2, 0xF2, 0xF7), (0x1C, 0x1C, 0x1E))):
            for a in data:
                mix = tuple(a * i + (1 - a) * b for i, b in zip(ink, sheet))
                hi, lo = sorted((lum(mix), lum(sheet)), reverse=True)
                self.assertGreaterEqual((hi + 0.05) / (lo + 0.05), 3, f'strength {a} against the tile')

    def test_compact_tiles_use_whole_percents_and_full_views_keep_two_decimals(self):
        data = browser("""const grid = page.document.querySelector('.tiles').innerHTML.replace(/<[^>]+>/g, ' '), rows = page.document.querySelector('#category-values-overview').textContent;
page.run("handleAction('ov-week-cats', {})"); const sheet = page.document.querySelector('[role="dialog"]').textContent;
page.run("UI.sheet = null; S.screen = 'analytics'; render()"); const analytics = page.document.getElementById('scroll').textContent;
page.run("S.lang = 'ru'"); const ru = [page.run("msg('svMore', {amount: 'x', pct: percentText(5)})"), page.run("msg('svLess', {amount: 'x', pct: percentText(5)})"), page.run("msg('swPriceUp', {from: 'a', to: 'b', pct: percentText(5)})")]; /* the templates take the percent text (taste audit 2026-10-12, OQ-2) */
console.log(JSON.stringify({grid, rows, sheet, analytics, ru}));""")
        tile_pcts = re.findall(r'(\d+(?:\.\d+)?)%', data['grid'])
        self.assertTrue(tile_pcts and all('.' not in p for p in tile_pcts), f'the tiles show whole percents: {tile_pcts}')
        for view in ('rows', 'sheet'):
            pcts = re.findall(r'(\d+(?:\.\d+)?)%', data[view])
            self.assertTrue(pcts and all(re.fullmatch(r'\d+\.\d\d', p) for p in pcts), f'{view}: a full category view keeps two decimals: {pcts}')
        self.assertIn('54.60%', data['analytics'])
        self.assertTrue(all('5\u202f%' in m for m in data['ru']), 'the subscription percents use the one Russian percent sign')

    def test_incomplete_values_show_their_state(self):
        data = browser("page.run(\"selectReviewScenario('missing-rate'); render()\"); console.log(JSON.stringify(Object.fromEntries(tiles().map(x => [x.title, x]))));")
        self.assertEqual(data['Net worth']['hero'], 'Current value is incomplete', 'an incomplete net worth shows its state, not a figure')
        self.assertIsNone(data['Net worth']['cols'][-1]['fill'])
        self.assertEqual(data['Net worth']['cols'][-1]['track'], 'trk na', 'a missing month draws a dashed track, unlike a valid zero')
        self.assertEqual(data['Net worth']['foot'], None, 'no cash flow and valuation parts for an incomplete change')
        self.assertEqual(data['Assets']['hero'], 'Current value is incomplete')

    def test_a_negative_month_hangs_below_one_zero_line(self):
        data = browser("page.run(\"selectReviewScenario('negative'); render()\"); console.log(JSON.stringify({t: tile('Net worth'), zero: tileEl('Net worth').querySelectorAll('.tz').length, trend: page.run('D.trend'), now: page.run('D.netWorth')}));")
        ends = [D(str(v)) for _, v, _ in data['trend']] + [D(str(data['now']))]
        changes = [b - a for a, b in zip(ends, ends[1:])]
        self.assertLess(changes[-1], 0, 'the negative scenario loses money in September')
        self.assertEqual(data['zero'], 1)
        span = max(changes) - min(changes)
        zero = -min(changes) / span * 100
        for col, v in zip(data['t']['cols'], changes):
            style = dict(part.split(':') for part in col['fill'].split(';'))
            if v > 0:
                self.assertAlmostEqual(float(style['bottom'].rstrip('%')), float(zero), delta=0.06, msg='a gain rises from the zero line')
            else:
                self.assertIn('neg', col['mark'])
                self.assertAlmostEqual(float(style['top'].rstrip('%')), float(max(changes) / span * 100), delta=0.06, msg='a loss hangs from the zero line')
            self.assertAlmostEqual(float(style['height'].rstrip('%')), float(abs(v) / span * 100), delta=0.06)

    def test_shares_need_a_positive_total_without_negative_parts(self):
        data = browser("""page.run("selectReviewScenario('negative'); render()"); const neg = tile('Assets');
const helper = page.run('[ovShares([1, 2], 3), ovShares([5, -1], 4), ovShares([1, 1], 0), ovShares([1, 1], 3)]');
const strip = page.run("categoryBreakdown([['groceries', -5], ['eating', 10]], 5, categoryScope('overview'), 'overview')");
const none = page.run("categoryBreakdown([['groceries', 5]], null, categoryScope('overview'), 'overview')");
console.log(JSON.stringify({neg, helper, strip, none}));""")
        self.assertEqual((data['neg']['legend'], data['neg']['note']), ([], 'Shares are not shown: the total holds a negative balance.'), 'an overdraft hides the strip, as the §5 share strip rule asks')
        self.assertEqual(data['helper'], [[33, 67], None, None, None])
        self.assertNotRegex(data['strip'], r'class="strip[ "]')
        self.assertIn('The share strip is hidden: a category has a negative net amount.', data['strip'])
        self.assertIn('The share strip is hidden: the total is incomplete.', data['none'])

    def test_spoken_and_shown_shares_are_the_same_numbers(self):
        data = browser("console.log(JSON.stringify([tile('Assets'), tile('Top spending')]));")
        assets, spending = data
        self.assertEqual([re.search(r'\d+%$', row).group() for row in assets['legend']], [re.search(r'\((\d+%)\)$', part).group(1) for part in assets['legendLabel'].split('; ')])
        shown = [int(part.rsplit('(', 1)[1].rstrip('%)')) for part in spending['img'].removesuffix('.').split('; ')]
        self.assertEqual(sum(shown), 100, 'the category shares in the label add up to 100%')
        self.assertTrue(spending['foot'].startswith(f"{shown[0]}%"))

    def test_goal_percent_stays_exact_and_an_empty_goal_has_a_state(self):
        data = browser("""page.run('FUND.goals[0].balance = 600000; render()'); const over = tiles().find(t => ['Emergency fund', 'Goals'].includes(t.title));
page.run('FUND.goals[0].target = 0; render()'); const none = tiles().find(t => ['Emergency fund', 'Goals'].includes(t.title));
page.run('FUND.goals.length = 0; render()'); console.log(JSON.stringify({over, none, empty: tiles().find(t => ['Emergency fund', 'Goals'].includes(t.title))}));""")
        self.assertEqual(data['over']['ringLabel'], '120% of the goal', 'the text stays exact above the target')
        self.assertEqual(data['over']['arcs'][1].split()[0], data['over']['arcs'][1].split()[1], 'the arc closes at a full ring')
        self.assertEqual(data['none']['note'], 'This goal has no target.')
        self.assertEqual((data['empty']['title'], data['empty']['note']), ('Goals', 'No goals yet'))

    def test_liabilities_from_zero_show_the_amount_and_no_percentage(self):
        data = browser("page.run('D.trend[0][2].liabilities = 0; render()'); console.log(JSON.stringify(tile('Liabilities')));")
        self.assertEqual(data['hero'], '€1,920.00')
        self.assertEqual(data['of'], 'Up €1,920.00 since 31\u00a0Mar', 'from a start of zero the change has no percent')

    def test_customize_hides_a_tile_and_a_block_splits_the_grid(self):
        data = browser("""page.run("UI.hiddenBlocks = ['goal']; render()"); const without = tiles().map(t => t.title);
page.run("UI.dashboard = ['cashflow', 'week', 'accounts', 'growth']; UI.hiddenBlocks = []; render()"); const grids = page.document.querySelectorAll('.tiles').length;
page.run("S.lang = 'ru'; render()"); console.log(JSON.stringify({without, grids, ru: tiles().map(t => [t.title, t.scope])}));""")
        self.assertNotIn('Emergency fund', data['without'])
        self.assertEqual(len(data['without']), 5)
        self.assertEqual(data['grids'], 2, 'a block between tiles splits the grid')
        self.assertEqual(data['ru'], [['Неделя', 'Потрачено за неделю'], ['Чистый капитал', 'Изменение за месяц']])

    def test_hidden_tiles_keep_their_tracks_and_hide_every_mark(self):
        data = browser("""page.run('hiddenAmounts = true; render()'); const grid = page.document.querySelector('.tiles');
console.log(JSON.stringify({tiles: tiles(), text: grid.textContent, marks: grid.querySelectorAll('.trk i, .strip, .tline, .dot, .tile-legend').length,
  tracks: grid.querySelectorAll('.trk').length, rings: grid.querySelectorAll('circle').map(c => c.getAttribute('stroke'))}));""")
        self.assertEqual([t['title'] for t in data['tiles']], ['Week', 'Top spending', 'Net worth', 'Liabilities', 'Assets', 'Emergency fund'])
        self.assertEqual(data['marks'], 0, 'no column, strip, line, or legend shows a value')
        self.assertEqual(data['tracks'], 13, 'seven day tracks and six month tracks stay')
        self.assertEqual(data['rings'], ['var(--track)', 'var(--track)'], 'the goal and spending rings keep their tracks only')
        self.assertNotRegex(data['text'], r'\d+\s?%|Housing|Groceries|Decreasing|less than|\d,\d{3}', 'no share, category, direction, comparison, or amount')
        self.assertEqual({t['hero'] for t in data['tiles'] if t['hero']}, {'Amounts are hidden'})

    def test_an_empty_period_keeps_the_tiles_that_do_not_use_its_records(self):
        data = browser("""page.run("selectReviewScenario('empty'); render()"); console.log(JSON.stringify({tiles: tiles(), lead: page.document.querySelector('.lead').textContent}));""")
        t = {x['title']: x for x in data['tiles']}
        self.assertEqual(list(t), ['Week', 'Top spending', 'Net worth', 'Liabilities', 'Assets', 'Emergency fund'])
        self.assertEqual((t['Week']['scope'], t['Week']['hero']), ('No records this week', None), 'no records is not a zero')
        self.assertEqual(t['Top spending']['note'], 'No spending this week')
        self.assertEqual(t['Assets']['hero'], '€12,979.00', 'balances do not come from the period records')
        self.assertEqual(t['Liabilities']['hero'], '€1,920.00')
        self.assertIn('No records', data['lead'])

    def test_cash_flow_stays_when_it_is_not_first_in_every_mode(self):
        data = browser("""const out = {};
for (const [mode, setup] of [['normal', ''], ['hidden', 'hiddenAmounts = true;'], ['empty', "hiddenAmounts = false; selectReviewScenario('empty');"]]) {
  page.run(setup + " UI.dashboard = ['accounts', 'cashflow', 'upcoming']; render()");
  const sec = page.document.querySelectorAll('#scroll .sec').find(s => s.getAttribute('aria-label') === 'Cash flow');
  out[mode] = {lead: page.document.querySelector('.lead .sec')?.getAttribute('aria-label') ?? null, cash: sec ? sec.textContent : null, plot: !!sec?.querySelector('.cash-plot')};
}
console.log(JSON.stringify(out));""")
        for mode in ('normal', 'hidden', 'empty'):
            self.assertEqual(data[mode]['lead'], 'Accounts', mode)
            self.assertIsNotNone(data[mode]['cash'], f'{mode}: Cash flow is a section when it is not first')
        self.assertIn('+€2,031.78', data['normal']['cash'])
        self.assertTrue(data['hidden']['plot'], 'hidden mode keeps the neutral tracks of the chart')
        self.assertNotIn('2,031.78', data['hidden']['cash'])
        self.assertIn('No records', data['empty']['cash'])

if __name__ == '__main__':
    unittest.main()
