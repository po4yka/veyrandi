"""Taste audit of 2026-10-12, task 3 (Planning, Capital, Analytics): template checks of the fixes; this does not render a browser."""
import json
import pathlib
import re
import subprocess
import unittest
from decimal import ROUND_HALF_EVEN, ROUND_HALF_UP, Decimal

ROOT = pathlib.Path(__file__).resolve().parents[2]
MOCKUP = ROOT / "docs/design/mockups/root-screens.html"
CALENDAR = ROOT / "docs/design/mockups/upcoming-calendar.html"
PRELUDE = """
const q = (s) => page.document.querySelector(s), qa = (s) => page.document.querySelectorAll(s);
const run = (s) => page.run(s), act = (a) => page.run('handleAction(' + JSON.stringify(a) + ', null)');
const click = (a) => { const el = q('[data-action="' + a + '"]'); assert.ok(el, 'no control for ' + a); el.click(); };
const scroll = () => page.document.getElementById('scroll');
const flat = (el) => el.textContent.replace(/\\s+/g, ' ').trim();
const sec = (name) => scroll().querySelector('section[aria-label="' + name + '"]');
"""
# Subscription fixture (synthetic, exact): monthly charges and the one announced price change.
MONTHLY = {'Internet': Decimal('24.90'), 'Video streaming': Decimal('12.99'), 'Mobile plan': Decimal('12.00'),
           'Music streaming': Decimal('9.99'), 'Cloud storage': Decimal('2.99')}
VIDEO_NEW = Decimal('15.99')  # from 22 Nov; the 12-month window starts in October, so 1 charge at 12.99 and 11 at 15.99


def money(value):
    return f"€{value:,.2f}"


def exact_pct(part, total):
    return (Decimal(part) * 100 / Decimal(total)).quantize(Decimal('0.01'), rounding=ROUND_HALF_UP)


def half_up(value):
    """Math.round of the mockup: half up, not the half-to-even of the Python round()."""
    return int(Decimal(value).quantize(Decimal('1'), rounding=ROUND_HALF_UP))


def largest_remainder(parts, total):
    raw = [Decimal(p) * 100 / Decimal(total) for p in parts]
    out = [int(r) for r in raw]
    order = sorted(range(len(raw)), key=lambda i: raw[i] - out[i], reverse=True)
    for i in order[:100 - sum(out)]:
        out[i] += 1
    return out


def plan_year():
    year = {name: value * 12 for name, value in MONTHLY.items()}
    year['Video streaming'] = MONTHLY['Video streaming'] + VIDEO_NEW * 11
    return year


def run_script(mockup, script):
    return subprocess.run(
        ["node", "-e", "const assert = require('node:assert/strict'); "
         "const {loadMockup} = require('./tools/tests/mockup_runtime.cjs'); "
         "const page = loadMockup(process.argv[1]); page.run('render()'); " + PRELUDE + script, str(mockup)],
        cwd=ROOT, capture_output=True, text=True, check=False, timeout=60,
    )


def css_rule(source, selector):
    match = re.search(r'(?m)^' + re.escape(selector) + r"\{([^}]*)\}", source)
    return match.group(1) if match else ''


class RootMockupTastePlanningTests(unittest.TestCase):
    def assert_script(self, script, mockup=MOCKUP):
        result = run_script(mockup, script)
        self.assertEqual(result.returncode, 0, result.stderr + result.stdout)
        lines = result.stdout.strip().splitlines()
        return json.loads(lines[-1]) if lines else None

    # MA-4
    def test_the_over_budget_lead_shows_the_overshoot_once_and_names_the_envelope_figure(self):
        data = self.assert_script("""
            run("S.screen='planning'; render()");
            const lead = scroll().querySelector('.lead');
            console.log(JSON.stringify({figs: flat(lead.querySelector('.figs')), lead: flat(lead), env: flat(sec('Envelopes').querySelector('.sh'))}));
        """)
        self.assertNotIn('Status', data['figs'])
        self.assertNotIn('107.72', data['figs'], 'the figures row does not repeat the overshoot')
        self.assertEqual(data['lead'].count('107.72'), 1, 'the hero states the overshoot once')
        self.assertIn('€187.72 ahead', data['lead'], 'the pace chart labels the amount ahead of even pace (DESIGN.md section 5, audit PC-18)')
        self.assertEqual(data['figs'], 'Even pace€320.00')
        # 66.22 + 48.40 over two envelope limits; the budget total nets the 6.90 left in Groceries: 114.62 - 6.90 = 107.72
        self.assertEqual(Decimal('66.22') + Decimal('48.40'), Decimal('114.62'))
        self.assertIn('2 over · €114.62 above envelope limits', data['env'])  # one word "over" per header (review follow-up)
        ru = self.assert_script("""
            run("S.lang='ru'; S.screen='planning'; render()");
            console.log(JSON.stringify(flat(sec('Конверты').querySelector('.sh'))));
        """)
        self.assertIn('сверх лимитов конвертов', ru)

    # MA-5
    def test_one_yearly_subscription_cost_with_the_known_price_change_everywhere(self):
        year = plan_year()
        total = sum(year.values())
        self.assertEqual(total, Decimal('787.44'))
        self.assertEqual(year['Video streaming'], Decimal('188.88'))
        data = self.assert_script("""
            run("S.screen='planning'; render()");
            const subs = sec('Subscriptions');
            const rows = subs.querySelectorAll('.row-main').map((r) => [r.dataset.title, flat(r.querySelector('.amt .a')), flat(r.querySelector('.s'))]);
            const head = flat(subs.querySelector('.sh'));
            const cell = flat(q('[data-action="sub-costs"]'));
            click('sub-costs');
            const costs = flat(scroll().querySelector('.lead'));
            run("UI.page=null; S.screen='analytics'; render()");
            const insight = scroll().querySelectorAll('.an-fact-rows .row-main').find((r) => r.dataset.title.startsWith('Subscriptions a year'));
            click('insight-page:subscriptions');
            const page_ = flat(scroll().querySelector('.lead'));
            console.log(JSON.stringify({rows, head, cell, costs, insight: [flat(insight.querySelector('.amt .a')), flat(insight.querySelector('.s'))], page: page_}));
        """)
        self.assertIn(money(total) + ' next 12 months', data['head'])
        self.assertNotIn('754.44', json.dumps(data), 'no flat projection at the current prices')
        self.assertNotIn('155.88', json.dumps(data))
        self.assertNotIn(money(total), data['cell'], 'the cost page entry does not repeat the block total')
        self.assertIn(money(total), data['costs'])
        self.assertEqual(data['insight'][0], money(total))
        self.assertIn('known price changes', data['insight'][1])
        self.assertIn(money(total), data['page'])
        shown = {title: amount for title, amount, _ in data['rows']}
        self.assertEqual(shown, {name: money(year[name]) for name in ('Internet', 'Video streaming', 'Mobile plan')})

    # MA-6
    def test_capital_shows_each_total_and_the_as_of_date_once(self):
        data = self.assert_script("""
            run("S.screen='capital'; render()");
            const heads = qa('.bs-head').map(flat), debts = flat(sec('Debts').querySelector('.sh'));
            console.log(JSON.stringify({text: flat(scroll()), lead: flat(scroll().querySelector('.lead')), heads, debts}));
        """)
        head = data['lead'].split('Net worth history')[0]  # the history caption names its own snapshot basis
        self.assertEqual(head.lower().count('as of 24 sep'), 1, head[:200])
        self.assertEqual(data['heads'], ['Assets', 'Liabilities'], 'the group headers carry no total; the lead figures do')
        self.assertNotIn('€', data['debts'], 'the only section of Liabilities does not repeat the group total')
        self.assertEqual(data['text'].count('12,979.00'), 1)
        self.assertEqual(data['text'].count('€1,920.00'), 1)
        self.assertEqual(data['text'].count('11,855.00'), 1)

    # MA-7
    def test_analytics_insights_repeat_no_share_of_the_categories_list(self):
        data = self.assert_script("""
            run("S.screen='analytics'; render()");
            const ins = sec('Insights');
            console.log(JSON.stringify({rows: ins.querySelectorAll('.an-fact-rows .row-main').map((r) => r.dataset.title), head: flat(ins.querySelector('.sh')), text: flat(ins)}));
        """)
        self.assertNotIn('Share of expense', data['text'])
        self.assertNotIn('54.60', data['text'])
        self.assertEqual(len(data['rows']), 2, 'Subscriptions a year and Personal facts (AS-14, AS-15)')
        self.assertNotRegex(data['head'], r'\d+ new', 'AS-14: the header repeats no count; each unopened insight carries one New mark')

    # MA-9
    def test_planning_shows_each_item_and_amount_in_one_owner_block(self):
        data = self.assert_script("""
            run("S.screen='planning'; render()");
            const blocks = {};
            for (const s of scroll().querySelectorAll('.page section')) {
              const name = s.getAttribute('aria-label'); if (/^(Mon|Tue|Wed|Thu|Fri|Sat|Sun)/.test(name)) continue;
              blocks[name] = s.querySelectorAll('.row-main').map((r) => [r.dataset.title, r.querySelector('.amt .a') ? flat(r.querySelector('.amt .a')) : '']);
            }
            const rules = sec('Repeating payments').querySelectorAll('.row-main').map((r) => !!r.querySelector('.amt'));
            run("S.screen='overview'; render()");
            console.log(JSON.stringify({blocks, rules, overviewTrip: !!sec('Trips and events')}));
        """)
        upcoming = {tuple(r) for r in data['blocks']['Upcoming'] if r[1]}
        for name, rows in data['blocks'].items():
            if name == 'Upcoming':
                continue
            for title, amount in rows:
                self.assertNotIn((title, amount), upcoming, f'{name} repeats the occurrence {title} {amount}')
        self.assertEqual(data['rules'], [False, False], 'a repeating rule shows its rule and next date, not the occurrence amount')
        self.assertNotIn('Trips and events', data['blocks'], 'Plans owns the trip on Planning')
        self.assertIn('Tbilisi trip', [t for t, _ in data['blocks']['Plans']])
        self.assertTrue(data['overviewTrip'], 'Overview keeps the context block')

    # MA-13
    def test_a_repeating_rule_shows_a_state_word_only_when_it_is_not_active(self):
        data = self.assert_script("""
            run("S.screen='planning'; render()");
            const before = sec('Repeating payments').querySelectorAll('.row').map(flat);
            run("occPlan('seed-gym').until = '2026-12-31'; render()");
            const after = sec('Repeating payments').querySelectorAll('.row').map(flat);
            console.log(JSON.stringify({before, after}));
        """)
        self.assertTrue(all('Active' not in r for r in data['before']), data['before'])
        self.assertIn('Ends after', next(r for r in data['after'] if r.startswith('Gym')))
        self.assertNotIn('Active', next(r for r in data['after'] if r.startswith('Rent')))

    # MA-15
    def test_the_pace_chart_has_no_area_fill(self):
        data = self.assert_script("""
            run("S.screen='planning'; render()");
            const svg = scroll().querySelector('svg.pace');
            console.log(JSON.stringify({fills: svg.querySelectorAll('path').map((p) => p.getAttribute('fill')), html: svg.innerHTML.includes('fill-opacity')}));
        """)
        self.assertTrue(data['fills'] and all(f in ('none', None) for f in data['fills']), data['fills'])  # the readout symbol path has no fill attribute
        self.assertFalse(data['html'])

    # MA-17
    def test_the_month_grid_uses_the_large_sheet_shell_of_the_calendar(self):
        data = self.assert_script("""
            run("S.screen='planning'; render()");
            click('agenda-expand');
            const back = q('.preview-backdrop');
            console.log(JSON.stringify({cls: back.getAttribute('class')}));
        """)
        self.assertIn('large', data['cls'].split())
        source = MOCKUP.read_text()
        shell = css_rule(source, '.preview-backdrop.large .preview-sheet')
        for part in ('border-radius:38px 38px 0 0', 'height:calc(100% - 62px)', 'max-height:none'):
            self.assertIn(part, shell)
        self.assertIn('padding:0', css_rule(source, '.preview-backdrop.large'))
        calendar = css_rule(CALENDAR.read_text(), '.sheet')
        self.assertIn('top:62px', calendar)
        self.assertIn('border-radius:38px 38px 0 0', calendar)

    def test_the_cost_page_readouts_keep_the_visible_qualifier(self):
        data = self.assert_script("""
            run("S.screen='planning'; render()"); click('sub-costs'); click('sc-view:sub');
            const en = flat(q('.sc-readout [aria-hidden="true"]'));
            run("S.lang='ru'; render()");
            console.log(JSON.stringify({en, ru: flat(q('.sc-readout [aria-hidden="true"]'))}));
        """)
        self.assertEqual(data['en'], '38% of the 12-month total')
        self.assertEqual(data['ru'].replace('\u202f', ' ').replace('\u00a0', ' '), '38 % от суммы за 12 месяцев')

    def test_review_follow_up_removes_dead_code_and_keeps_one_sheet_fill(self):
        source = MOCKUP.read_text()
        self.assertNotIn('subsYear', source)
        self.assertNotIn('.bs-total', source)
        self.assertEqual(source.count('function plSubRow('), 0, 'the subscription lane owns the row')
        root, calendar = css_rule(source, '.app'), CALENDAR.read_text()
        # the large sheet uses the grouped background: --sheet in the root and --lead in the calendar have the same Paper values
        self.assertIn('--sheet:#F2F2F7', source)
        self.assertIn('--sheet:#1C1C1E', source)
        self.assertIn('--lead:#F2F2F7', calendar)
        self.assertIn('--lead:#1C1C1E', calendar)

    # OQ-2
    def test_secondary_percents_are_whole_with_exact_accessible_values(self):
        data = self.assert_script("""
            run("S.screen='capital'; render()");
            const pct = (el) => [flat(el.querySelector('[aria-hidden="true"]')), flat(el.querySelector('.vh'))];
            const cap = ['Accounts', 'Investments', 'Debts'].map((n) => pct(sec(n).querySelector('.shr .pct')));
            run("S.screen='planning'; render()");
            const subs = sec('Subscriptions').querySelectorAll('.row-main').map((r) => [r.dataset.title, pct(r.querySelector('.shr .pct')), flat(r.querySelector('.s'))]);
            const video = sec('Subscriptions').querySelectorAll('.row-main').find((r) => r.dataset.title === 'Video streaming').querySelector('.s');
            const price = [flat(video.querySelector('[aria-hidden="true"]')), flat(video.querySelector('.vh'))];
            click('sub-costs');
            const rows = sec('By subscription').querySelectorAll('.row-main').map((r) => [r.dataset.title, pct(r.querySelector('.shr .pct'))]);
            const diff = pct(scroll().querySelector('.sv-diff'));
            const share = sec('Share of the month').querySelectorAll('.cell').map((c) => pct(c.querySelector('.v')));
            console.log(JSON.stringify({cap, subs, price, rows, diff, share}));
        """)
        assets, accounts, investments, debts = Decimal('12979.00'), Decimal('11855.00'), Decimal('1124.00'), Decimal('1920.00')
        whole = largest_remainder([accounts, investments], assets)
        self.assertEqual(sum(whole), 100)
        self.assertEqual(data['cap'][0], [f'{whole[0]}% of assets', f'{exact_pct(accounts, assets)}% of assets'])
        self.assertEqual(data['cap'][1], [f'{whole[1]}% of assets', f'{exact_pct(investments, assets)}% of assets'])
        self.assertEqual(data['cap'][2], [f'{half_up(exact_pct(debts, assets))}% of assets', f'{exact_pct(debts, assets)}% of assets'])
        year = plan_year()
        total = sum(year.values())
        names = sorted(year, key=lambda n: year[n], reverse=True)
        parts = dict(zip(names, largest_remainder([year[n] for n in names], total)))
        self.assertEqual(sum(parts.values()), 100)
        for title, (shown, exact) in data['rows']:
            self.assertEqual(shown, f'{parts[title]}%', title)
            self.assertEqual(exact, f'{exact_pct(year[title], total)}% of the 12-month total', title)
        for title, (shown, exact), _ in data['subs']:
            self.assertEqual(shown, f'{parts[title]}%', title)
            self.assertTrue(exact.startswith(f'{exact_pct(year[title], total)}%'), exact)
        rise = exact_pct(VIDEO_NEW - MONTHLY['Video streaming'], MONTHLY['Video streaming'])
        self.assertEqual(data['price'], [f'+{half_up(rise)}%', f'+{rise}%'])
        past, plan = Decimal('674.09'), total  # recorded history to September and the 12-month plan
        change = exact_pct(plan - past, past)
        self.assertIn(f'{money(plan - past)} more than the last 12 months, {half_up(change)}%', data['diff'][0])
        self.assertIn(f'{change}%', data['diff'][1])
        month = (total / 12).quantize(Decimal('0.01'), rounding=ROUND_HALF_EVEN)  # subDiv of the mockup rounds half to even
        for (shown, exact), base in zip(data['share'], (Decimal('1378.22'), Decimal('3410.00'))):
            self.assertEqual(shown, f'{half_up(exact_pct(month, base))}%')
            self.assertEqual(exact, f'{exact_pct(month, base)}%')


if __name__ == "__main__":
    unittest.main()
