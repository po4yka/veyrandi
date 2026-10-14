"""Taste audit of 2026-10-12, task 4 (records, rates, Russian copy, fixtures): template checks of the fixes; this does not render a browser."""
import json
import pathlib
import subprocess
import unittest
from decimal import ROUND_HALF_UP, Decimal

ROOT = pathlib.Path(__file__).resolve().parents[2]
MOCKUP = ROOT / "docs/design/mockups/root-screens.html"
PRELUDE = """
const q = (s) => page.document.querySelector(s), qa = (s) => page.document.querySelectorAll(s);
const run = (s) => page.run(s), act = (a) => page.run('handleAction(' + JSON.stringify(a) + ', null)');
const click = (a) => { const el = q('[data-action="' + a + '"]'); assert.ok(el, 'no control for ' + a); el.click(); };
const scroll = () => page.document.getElementById('scroll');
const flat = (el) => el ? el.textContent.replace(/\\s+/g, ' ').trim() : null;
const sec = (name) => scroll().querySelector('section[aria-label="' + name + '"]');
const amounts = (row) => [flat(row.querySelector('.amt .a')), flat(row.querySelector('.amt .b'))];
const fig = (k) => { const f = scroll().querySelectorAll('.record-summary .f').find((x) => flat(x.querySelector('.k')) === k); return flat(f.querySelector('.v')); };
"""
OLD_PAYEES = {'Supermarket', 'Market', 'Coffee', 'Clinic', 'Lunch'}


def run_script(script):
    return subprocess.run(
        ["node", "-e", "const assert = require('node:assert/strict'); "
         "const {loadMockup} = require('./tools/tests/mockup_runtime.cjs'); "
         "const page = loadMockup(process.argv[1]); page.run('render()'); " + PRELUDE + script, str(MOCKUP)],
        cwd=ROOT, capture_output=True, text=True, check=False, timeout=60,
    )


class RootMockupTasteRecordsTests(unittest.TestCase):
    def js(self, script):
        result = run_script(script)
        self.assertEqual(result.returncode, 0, result.stderr + result.stdout)
        lines = result.stdout.strip().splitlines()
        return json.loads(lines[-1]) if lines else None

    def ledger(self):
        return self.js("console.log(JSON.stringify(run('FIXTURE_INPUT.ledger')));")

    # BL-1: rows and the record detail
    def test_a_converted_row_shows_the_original_amount_first_and_the_converted_amount_with_the_sign(self):
        data = self.js("""
            run("S.screen='transactions'; render()");
            const out = {list: amounts(q('[data-action="record:market"]'))};
            act('category-page:groceries');
            out.category = amounts(scroll().querySelector('[data-action="record:market"]'));
            run("UI.page=null; S.lang='ru'; S.screen='transactions'; render()");
            out.ru = amounts(q('[data-action="record:market"]'));
            run("S.lang='en'; hiddenAmounts=true; render()");
            out.hidden = scroll().textContent.includes('150.71') || scroll().textContent.includes('≈');
            console.log(JSON.stringify(out));
        """)
        self.assertEqual(data['list'], ['−₾150.71', '≈ −€52.75'])
        self.assertEqual(data['category'], ['−₾150.71', '≈ −€52.75'])
        self.assertEqual([x.replace(' ', ' ').replace(' ', ' ') for x in data['ru']], ['−150,71 ₾', '≈ −52,75 €'])
        self.assertFalse(data['hidden'], 'hidden mode shows no value and no approximate sign')

    def test_the_record_detail_agrees_with_the_row_and_uses_the_fixture_rate(self):
        data = self.js("""
            act('record:market');
            const lead = scroll().querySelector('.lead');
            const conv = scroll().querySelector('.grp[aria-label="Conversion"]');
            const cells = conv.querySelectorAll('.cell').map((c) => [flat(c.querySelector('.k')), flat(c.querySelector('.v'))]);
            const out = {hero: flat(lead.querySelector('.hero')), cap: flat(lead.querySelector('p.cap')), cells};
            run("UI.page=null; S.screen='capital'; render()"); act('valuation-basis');
            out.basis = flat(q('[role="dialog"]'));
            console.log(JSON.stringify(out));
        """)
        self.assertEqual(data['hero'], '−₾150.71', 'the original amount is primary, as in the row')
        self.assertNotIn('150.71', data['cap'])
        self.assertEqual(data['cells'], [['Rate', '1 GEL = 0.35 EUR · Tue 22 Sep'], ['Reporting amount', '≈ −€52.75']])
        self.assertIn('1 GEL = 0.35 EUR', data['basis'], 'one rate direction at the fixture precision')
        self.assertEqual((Decimal('150.71') * Decimal('0.35')).quantize(Decimal('0.01'), rounding=ROUND_HALF_UP), Decimal('52.75'))

    # BL-1: totals
    def test_totals_that_include_a_converted_record_show_the_approximate_sign(self):
        ledger = self.ledger()
        expense = -sum(Decimal(x['amount']) for x in ledger if Decimal(x['amount']) < 0)
        income = sum(Decimal(x['amount']) for x in ledger if Decimal(x['amount']) > 0)
        groceries = -sum(Decimal(x['amount']) for x in ledger if x['category'] == 'groceries')
        self.assertEqual((expense, income, groceries), (Decimal('1378.22'), Decimal('3410.00'), Decimal('243.10')))
        data = self.js("""
            run("S.screen='transactions'; render()");
            const out = {inc: fig('Income'), exp: fig('Expense'), diff: fig('Difference')};
            run("UI.query='Pharmacy'; render()");
            out.filtered = fig('Expense');
            run("UI.query=''; S.screen='overview'; render()");
            out.cats = Object.fromEntries(sec('Categories').querySelectorAll('.row-main').map((r) => [r.dataset.title, flat(r.querySelector('.amt .a'))]));
            out.week = flat(sec('Week').querySelector('.hero')); out.top = flat(sec('Top spending').querySelector('.hero'));
            act('category-page:groceries'); out.page = flat(scroll().querySelector('.lead .hero'));
            run("UI.page=null; S.screen='analytics'; render()"); out.analytics = flat(scroll().querySelector('.lead .hero'));
            out.ai = run("aieAnswer(aieNorm(aieDefaultScope()), null).claims.map((c) => c.text)");
            console.log(JSON.stringify(out));
        """)
        self.assertEqual(data['inc'], f'€{income:,.2f}', 'no converted income record')
        self.assertEqual(data['exp'], f'≈ €{expense:,.2f}')
        self.assertEqual(data['diff'], f'≈ +€{income - expense:,.2f}')
        self.assertNotIn('≈', data['filtered'], 'a total without a converted record is exact')
        self.assertEqual(data['cats']['Groceries'], f'≈ €{groceries:,.2f}')
        self.assertEqual(data['cats']['Housing'], '€752.50')
        self.assertEqual(data['page'], f'≈€{groceries:,.2f}')
        self.assertEqual(data['analytics'], f'≈€{expense:,.2f}')
        self.assertTrue(data['week'].startswith('≈') and data['top'].startswith('≈'), (data['week'], data['top']))
        self.assertEqual(data['ai'], [f'You spent ≈\u00a0€{expense:,.2f} between 1 Sep and 24 Sep.', 'Housing is the largest category: €752.50.'], 'the Ask AI total follows the same rule')

    def test_the_ask_ai_correction_line_follows_the_same_rule(self):
        data = self.js("""
            const fixed = (lang, hidden) => run(`(() => { S.lang = '${lang}'; hiddenAmounts = ${hidden}; const t = aieAnswer(aieNorm(aieDefaultScope()), null).claims.find((x) => x.id === 'total');
              return aieClaim({ ...t, status: 'corrected', said: t.value + 100 }).replace(/<[^>]*>/g, ' '); })()`);
            console.log(JSON.stringify({en: fixed('en', false), ru: fixed('ru', false), hidden: fixed('en', true)}));
        """)
        data = {k: ' '.join(v.replace('\u00a0', ' ').replace('\u202f', ' ').split()) for k, v in data.items()}
        self.assertIn('The answer first said €1,379.22. Your records say ≈ €1,378.22.', data['en'])
        self.assertIn('По вашим операциям: ≈ 1 378,22 €.', data['ru'])
        self.assertNotIn('≈', data['hidden'])

    def test_the_other_totals_of_the_converted_record_show_the_sign_too(self):
        data = self.js("""
            run("S.screen='overview'; render()");
            const nw = sec('Net worth'), out = {nwHero: flat(nw.querySelector('.hero')), nwFoot: flat(nw.querySelector('.tile-parts')), week: flat(sec('Week').querySelector('.tile-foot'))};
            run("S.screen='planning'; render()");
            const g = sec('Envelopes').querySelector('[data-detail-key="envelope:groceries"]');
            out.env = [flat(g.querySelector('.s')), flat(g.querySelector('.amt .a'))];
            run("S.screen='analytics'; render()");
            out.report = flat(scroll().querySelectorAll('section[aria-label="Reports"] .row-main').find((r) => r.dataset.title === 'Cash flow').querySelector('.s'));
            run("S.screen='overview'; render()"); act('category-page:groceries'); out.cap = flat(scroll().querySelector('.lead .cap'));
            run("UI.page=null; S.screen='capital'; render()"); out.capital = flat(scroll().querySelector('.lead .sent'));
            run("hiddenAmounts=true; S.screen='planning'; render()"); out.hidden = flat(scroll());
            console.log(JSON.stringify(out));
        """)
        self.assertTrue(data['nwHero'].startswith('≈'), data['nwHero'])
        self.assertEqual(data['week'], '≈ €60.01 less than at this point last week')
        self.assertTrue(data['nwFoot'].startswith('Cash flow ≈ +€2,031.78 · valuation'), data['nwFoot'])
        self.assertIn('≈ €243.10 of €250.00', data['env'][0])
        self.assertEqual(data['env'][1], '≈ €6.90')
        self.assertIn('Difference ≈ +€2,031.78', data['report'])
        self.assertIn('≈ €6.90 left of €250.00', data['cap'])
        # DESIGN.md section 4 and the owner decision of 2026-10-14: the Capital net worth card is in its estimate state, so its figures carry ≈ and the sentence does not say estimated
        self.assertIn('Your net worth grew by ≈ €2,075.78', data['capital'])
        self.assertNotIn('≈', data['hidden'])

    def test_hidden_mode_masks_the_converted_record_detail(self):
        data = self.js("""
            run('hiddenAmounts = true'); act('record:market');
            const conv = scroll().querySelector('.grp[aria-label="Conversion"]');
            console.log(JSON.stringify({lead: flat(scroll().querySelector('.lead')), conv: conv ? flat(conv) : ''}));
        """)
        self.assertNotRegex(data['lead'], r'52[.,]75|150[.,]71', 'no value in the hero')
        self.assertIn('••••', data['lead'])
        self.assertNotIn('≈', data['lead'] + data['conv'], 'hidden mode shows no approximate sign')

    def test_the_overview_cash_flow_card_is_in_the_estimate_state_of_design_section_4(self):
        data = self.js("""
            run("S.screen='overview'; render()");
            const lead = scroll().querySelector('.lead');
            const out = {hero: flat(lead.querySelector('.hero')), cap: flat(lead.querySelector('.cap')), sent: flat(lead.querySelector('.sent'))};
            run("S.lang='ru'; render()");
            out.ru = [flat(scroll().querySelector('.lead .cap')), flat(scroll().querySelector('.lead .sent'))];
            run("S.lang='en'; hiddenAmounts=true; render()");
            out.hidden = flat(scroll().querySelector('.lead'));
            console.log(JSON.stringify(out));
        """)
        self.assertEqual(data['hero'], '≈+€2,031.78', 'owner decision 2026-10-14: the estimated hero carries ≈ and the caption carries the word Estimate')
        self.assertTrue(data['cap'].endswith('Estimate'), data['cap'])
        self.assertIn('spent ≈ €1,378.22', data['sent'])
        self.assertTrue(data['ru'][0].endswith('Оценка'), data['ru'][0])
        self.assertIn('потратили ≈', data['ru'][1])
        self.assertNotIn('≈', data['hidden'])
        self.assertNotIn('estimated', data['hidden'])

    def test_the_planning_budget_card_is_in_the_estimate_state_too(self):
        data = self.js("""
            run("S.screen='planning'; render()");
            const lead = scroll().querySelector('.lead');
            const out = {cap: flat(lead.querySelector('div.cap')), sent: flat(lead.querySelector('.sent'))};
            run("S.lang='ru'; render()"); out.ru = flat(scroll().querySelector('.lead .sent'));
            console.log(JSON.stringify(out));
        """)
        self.assertTrue(data['cap'].endswith('Estimate'), data['cap'])
        self.assertIn('You spent ≈ €507.72 of your €400.00 limit', data['sent'])
        self.assertIn('Вы потратили ≈', data['ru'])

    # MI-2
    def test_russian_copy_uses_one_word_one_date_form_and_one_translation(self):
        data = self.js("""
            run("S.lang='ru'; S.screen='planning'; render()");
            const out = {planning: flat(scroll())};
            run("S.screen='overview'; render()");
            out.trip = flat(q('.cvcard'));
            out.na = [run("tr('Not available in this preview')"), run("tr('Not available in this preview.')")];
            console.log(JSON.stringify(out));
        """)
        self.assertIn('Оценка', data['planning'])
        self.assertNotIn('Примерно', data['planning'])
        self.assertIn('3–9 окт.', data['trip'])
        self.assertEqual(data['na'], ['Недоступно в этом примере', 'Недоступно в этом примере.'])
        source = MOCKUP.read_text()
        self.assertNotIn('Примерно', source)
        self.assertNotIn('Недоступно в этом просмотре', source)

    # MI-4
    def test_the_fixture_names_payees_without_category_words_and_the_rent_template_matches_the_plan(self):
        ledger = self.ledger()
        titles = {x['title'] for x in ledger}
        self.assertFalse(titles & OLD_PAYEES, titles & OLD_PAYEES)
        # the ledger amounts stay: every reconciled total depends on them, and a fixed €30.00 pass or fee is realistic
        self.assertEqual([x['amount'] for x in ledger if x['amount'] == '-30.00'], ['-30.00'] * 3)
        data = self.js("""
            click('add');
            const tpl = q('[role="dialog"] [data-action="rec-tpl-use:t3"]');
            console.log(JSON.stringify({rent: flat(tpl), plan: run("occPlan('seed-rent').curMinor")}));
        """)
        self.assertIn('€702.00', data['rent'])
        self.assertEqual(data['plan'], 70200)

    # MI-5
    def test_the_cost_page_footer_is_true_by_default_and_the_lifecycle_scenario_shows_the_views(self):
        data = self.js("""
            run("S.screen='planning'; render()"); click('sub-costs');
            const out = {plain: flat(scroll().querySelectorAll('.st-foot').at(-1)), total: flat(scroll().querySelector('.lead .hero'))};
            run("UI.page=null; render()");
            q('[data-act="scenario:sub-lifecycle"]').click();
            run("S.screen='planning'; render()"); click('sub-costs');
            out.foot = flat(scroll().querySelectorAll('.st-foot').at(-1));
            out.rows = sec('By subscription').querySelectorAll('.row-main').map((r) => r.dataset.title);
            out.states = run("subList('personal').map((s) => [s.name, subState(s), s.terms[0].interval.type])");
            out.skipped = run("Object.entries(OCC.state).filter(([k, v]) => k.startsWith('sub-') && v.s === 'skipped').map(([k]) => k)");
            out.ledger = run('D.monthActual.length');
            q('[data-act="scenario:normal"]').click();
            console.log(JSON.stringify(out));
        """)
        self.assertNotIn('A trial, a pause', data['plain'], 'the default fixture holds none of them')
        self.assertEqual(data['total'], '€787.44', 'the default session totals stay reconciled')
        self.assertIn('A trial, a pause, an end date, and a skipped charge are included.', data['foot'])
        states = {name: (state, kind) for name, state, kind in data['states']}
        self.assertIn('yearly', [kind for _, kind in states.values()])
        self.assertIn('trial', [state for state, _ in states.values()])
        self.assertIn('paused', [state for state, _ in states.values()])
        self.assertTrue(any(state in ('fixed', 'cancelling') for state, _ in states.values()), states)
        self.assertEqual(len(data['skipped']), 1)
        self.assertEqual(data['ledger'], 23, 'the scenario does not change the ledger')


if __name__ == "__main__":
    unittest.main()
