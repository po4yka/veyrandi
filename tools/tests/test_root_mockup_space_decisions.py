"""A shared space owns its work-time comparison and its purchase decisions (DESIGN.md sections 7 and 8, owner decisions 2026-10-16). Template and event checks only."""
import unittest

from test_root_mockup_records import browser
from test_root_mockup_space_privacy import OPEN, PERSONAL

LANGS = ('en', 'ru')
SHARED = ('family', 'home')

HELPERS = """
const stageActions = () => { const out = []; const visit = (n) => n.children.forEach((c) => { const a = c.getAttribute('data-action'); if (a) out.push(a); visit(c); }); visit(page.document.getElementById('stage')); return out; };
const show = (screen, opts = {}) => { run(`UI.sheet = null; UI.page = ${JSON.stringify(opts.page || null)}; hiddenAmounts = ${!!opts.hidden}; S.screen = ${JSON.stringify(screen)}; render()`); return page.document.getElementById('stage').textContent; };
const T = (s) => run('tr(' + JSON.stringify(s) + ')');
const makeJob = (name) => { run("UI.page = null; UI.sheet = null; S.screen = 'planning'; render()"); click('more'); click('lf-hub'); click('lf-list:job'); click('lf-new:job');
  type('lf-name', name); type('lf-rateAmount', '20.00'); type('lf-basis', 'hourly'); type('lf-basisHours', '8'); type('lf-cur', 'EUR'); type('lf-deduction', '0'); click('lf-review'); click('lf-apply'); return run('lfRows("job").at(-1).id'); };
const planFor = (key, name, price) => run(`(() => { const p = plnBlank({ key: ${JSON.stringify(key)}, name: ${JSON.stringify(name)}, price: ${price}, cur: 'EUR' }); (PS.by[${JSON.stringify(key)}] ||= []).push(p); return p.id; })()`);
"""


class SharedSpaceEntryTests(unittest.TestCase):
    maxDiff = None

    def test_each_shared_space_offers_both_entries_in_planning_and_the_purchase_routes_in_analytics(self):
        for lang in LANGS:
            for space in SHARED:
                for hidden in (False, True):
                    with self.subTest(lang=lang, space=space, hidden=hidden):
                        data = browser(OPEN[space] + HELPERS + f"""
const planning = show('planning', {{ hidden: {str(hidden).lower()} }}), planningActions = stageActions();
const analytics = show('analytics', {{ hidden: {str(hidden).lower()} }}), analyticsActions = stageActions();
console.log(JSON.stringify({{ planning, planningActions, analytics, analyticsActions, work: T('Work-time comparison'), purchase: T('Purchase decisions') }}));
""", lang)
                        self.assertIn('insight-page:worktime', data['planningActions'])
                        self.assertIn('pd-hub', data['planningActions'])
                        self.assertIn(data['work'], data['planning'])
                        self.assertIn(data['purchase'], data['planning'])
                        self.assertNotIn('insight-page:laptop', data['planningActions'] + data['analyticsActions'])
                        self.assertIn('pd-reviews', data['analyticsActions'])
                        self.assertIn('pd-patterns', data['analyticsActions'])

    def test_entries_stay_with_plans_and_are_not_doubled(self):
        data = browser(OPEN['family'] + HELPERS + """
planFor('family', 'Family tablet', 25000);
show('planning');
const actions = stageActions();
console.log(JSON.stringify({ work: actions.filter((a) => a === 'insight-page:worktime').length, decisions: actions.filter((a) => a === 'pd-hub').length }));
""")
        self.assertEqual(data, {'work': 1, 'decisions': 1})

    def test_personal_keeps_its_laptop_card_and_has_no_worktime_row_in_planning(self):
        data = browser("""
const actions = (screen) => { run(`UI.page = null; UI.sheet = null; S.screen = ${JSON.stringify(screen)}; render()`); const out = []; const visit = (n) => n.children.forEach((c) => { const a = c.getAttribute('data-action'); if (a) out.push(a); visit(c); }); visit(page.document.getElementById('stage')); return out; };
console.log(JSON.stringify({ analytics: actions('analytics'), planning: actions('planning') }));
""")
        self.assertIn('insight-page:laptop', data['analytics'])
        self.assertIn('pd-reviews', data['analytics'])
        self.assertNotIn('insight-page:worktime', data['planning'])
        self.assertIn('pd-hub', data['planning'])


class SharedSpaceNoPersonalDataTests(unittest.TestCase):
    maxDiff = None

    def test_comparison_and_purchase_pages_show_no_personal_data(self):
        pages = ['insight:worktime', 'pd-hub', 'pd-waiting', 'pd-reviews', 'pd-patterns', 'pd-rules', 'pd-challenges', 'pd-system']
        for lang in LANGS:
            for space in SHARED:
                with self.subTest(lang=lang, space=space):
                    data = browser(OPEN[space] + HELPERS + PERSONAL + f"""
const own = JSON.parse(run(`(() => {{ const sp = stSpace(); const names = new Set(); recSpaceRecords(sp).forEach((r) => {{ names.add(payeeOf(r)); names.add(r.title); names.add(tr(r.title || '')); }}); (sp.accounts || []).forEach((a) => {{ names.add(a.name); names.add(tr(a.name)); }}); return JSON.stringify([...names].filter(Boolean)); }})()`));
const GENERIC = ['Cash', T('Cash')];
const personalNames = PERSONAL.names.filter((n) => !own.includes(n) && !GENERIC.includes(n));
const laptop = [run('fmt(AN_LAPTOP.amount)'), T('Laptop plan'), 'Laptop plan', T('Personal facts')];
const leaks = [];
for (const hidden of [false, true]) for (const id of {pages!r}) {{
  const text = show('planning', {{ page: id, hidden }});
  const where = id + (hidden ? ' (hidden)' : '');
  for (const name of personalNames) if (text.includes(name) && !own.some((o) => o.includes(name))) leaks.push(where + ': name ' + name);
  for (const c of laptop) if (c && text.includes(c)) leaks.push(where + ': ' + c);
  for (const a of stageActions()) for (const part of a.split(':')) if (PERSONAL.ids.includes(part)) leaks.push(where + ': id ' + a);
}}
console.log(JSON.stringify({{ leaks }}));
""", lang)
                    self.assertEqual(data['leaks'], [])


class SharedSpaceComparisonTests(unittest.TestCase):
    maxDiff = None

    def test_without_own_plans_the_comparison_has_no_default_cost_and_asks_for_one(self):
        for lang in LANGS:
            for space in SHARED:
                with self.subTest(lang=lang, space=space):
                    data = browser(OPEN[space] + HELPERS + """
const text = show('planning', { page: 'insight:worktime' });
console.log(JSON.stringify({ text, cost: run('wbStore().cost'), prompt: T('Choose a cost'), laptop: run('fmt(AN_LAPTOP.amount)'), title: T('Work-time comparison') }));
""", lang)
                    self.assertEqual(data['cost'], 'none')
                    self.assertIn(data['prompt'], data['text'])
                    self.assertIn(data['title'], data['text'])
                    self.assertNotIn(data['laptop'], data['text'])
                    self.assertNotIn(T_LAPTOP[lang], data['text'])

    def test_the_default_cost_is_the_first_own_plan_never_the_personal_laptop(self):
        data = browser(OPEN['family'] + HELPERS + """
const id = planFor('family', 'Family tablet', 25000);
const job = makeJob('Contract');
const cost = run('wbStore().cost');
show('planning', { page: 'insight:worktime' });
click('wb-setup'); type('wb-mode', 'jobs'); click('wb-job:' + job); click('wb-review'); click('wb-apply');
const v = run('(() => { const v = anLaptopValues(); return { cost: v.cost, hours: v.hours, available: v.available, gap: v.gap }; })()');
const text = show('planning', { page: 'insight:worktime' });
const options = (() => { click('wb-setup'); const o = qa('#wb-cost option').map((x) => x.value + '|' + x.textContent); click('wb-cancel'); return o; })();
console.log(JSON.stringify({ id, cost, v, text, options, laptop: run('fmt(AN_LAPTOP.amount)') }));
""")
        self.assertEqual(data['cost'], 'plan:' + data['id'])
        self.assertEqual((data['v']['cost'], data['v']['hours'], data['v']['available']), (250, 12.5, True))
        self.assertIn('Family tablet', data['text'])
        self.assertNotIn(data['laptop'], data['text'])
        self.assertNotIn('Laptop plan', data['text'])
        self.assertFalse([o for o in data['options'] if o.startswith('fixture')], data['options'])
        self.assertTrue([o for o in data['options'] if o.startswith('plan:')], data['options'])

    def test_the_comparison_says_it_uses_the_viewing_persons_own_jobs_and_pay(self):
        for lang in LANGS:
            with self.subTest(lang=lang):
                data = browser(OPEN['family'] + HELPERS + """
const pageText = show('planning', { page: 'insight:worktime' });
click('wb-setup');
console.log(JSON.stringify({ pageText, sheet: dialog(), line: T('Uses your own jobs and pay') }));
""", lang)
                self.assertEqual(data['pageText'].count(data['line']), 1)
                self.assertEqual(data['sheet'].count(data['line']), 1)

    def test_a_viewer_gets_the_read_only_state(self):
        data = browser(OPEN['family'] + HELPERS + """
run("stSpace().members.find((m) => m.id === 'you').role = 'Viewer'");
const actions = (show('planning'), stageActions());
click('insight-page:worktime'); click('wb-setup');
console.log(JSON.stringify({ actions, sheet: dialog(), draft: run('WB.draft') }));
""")
        self.assertIn('insight-page:worktime', data['actions'])
        self.assertIn('Read-only', data['sheet'])
        self.assertIsNone(data['draft'])

    def test_a_fixture_cost_cannot_be_chosen_outside_personal(self):
        data = browser(OPEN['family'] + HELPERS + """
run("WB.by.family = { ...wbDefault(), mode: 'jobs', cost: 'fixture' }");
console.log(JSON.stringify({ v: run('(() => { const v = anLaptopValues(); return { cost: v.cost, available: v.available, gap: v.gap }; })()'), def: run('wbDefault().cost') }));
""")
        self.assertFalse(data['v']['available'])
        self.assertNotEqual(data['v']['cost'], 1600)
        self.assertNotEqual(data['def'], 'fixture')

    def test_personal_keeps_the_laptop_default_cost(self):
        data = browser("""
console.log(JSON.stringify({ cost: run('wbStore().cost'), amount: run('anLaptopValues().cost') }));
""")
        self.assertEqual((data['cost'], data['amount']), ('fixture', 1600))


T_LAPTOP = {'en': 'Laptop plan', 'ru': 'План покупки ноутбука'}


class SharedSpacePurchaseCountTests(unittest.TestCase):
    maxDiff = None

    def test_reviews_and_patterns_count_only_the_space_own_records(self):
        # Family: one own expense of 54.20 in Housing makes one review due. Personal: its own reviews differ and never reach Family.
        data = browser(OPEN['family'] + HELPERS + """
run("PD.now = '2026-10-10T09:00'; pdStore('family').reviewCats = ['housing']; pdStore('home').reviewCats = ['housing', 'groceries']");
const value = () => { const cell = q('[data-action="pd-reviews"]'); return cell ? cell.textContent : null; };
show('analytics'); const family = value(), familyActions = stageActions();
show('planning', { page: 'pd-hub' }); const familyHub = page.document.getElementById('stage').textContent;
show('planning', { page: 'pd-reviews' }); const familyReviews = page.document.getElementById('stage').textContent;
run("ST.space = 'home'; UI.page = null");
show('analytics'); const home = value();
show('planning', { page: 'pd-hub' }); const homeHub = page.document.getElementById('stage').textContent;
run("ST.space = 'personal'; UI.page = null; pdStore('personal').reviewCats = ['groceries', 'housing', 'eating', 'transport', 'health']");
show('analytics'); const personal = value();
show('planning', { page: 'pd-reviews' }); const personalReviews = page.document.getElementById('stage').textContent;
console.log(JSON.stringify({ family, home, personal, familyHub, homeHub, familyReviews, personalReviews, today: run('pdToday()') }));
""")
        self.assertRegex(data['family'], r'Reviews to answer\s*1$')
        self.assertRegex(data['home'], r'Reviews to answer\s*0$')
        self.assertNotRegex(data['personal'], r'Reviews to answer\s*[01]$')
        self.assertIn('Review on', data['familyReviews'])
        self.assertNotIn('Vela', data['familyReviews'])
        self.assertIn('1 to review', data['familyHub'])
        self.assertNotIn('to review', data['homeHub'])

    def test_hub_waiting_and_outcomes_count_only_the_space_own_plans(self):
        data = browser(OPEN['family'] + HELPERS + """
const own = planFor('family', 'Family tablet', 25000);
run(`(() => { const p = pdGet(${JSON.stringify(own)}); p.wait = { start: '2026-09-24T09:00', end: '2026-09-30T09:00', zone: PD.zone }; })()`);
const family = show('planning', { page: 'pd-hub' });
const waiting = show('planning', { page: 'pd-waiting' });
run("ST.space = 'home'; UI.page = null");
const home = show('planning', { page: 'pd-hub' }), homeWaiting = show('planning', { page: 'pd-waiting' });
console.log(JSON.stringify({ family, waiting, home, homeWaiting }));
""")
        self.assertIn('Family tablet', data['waiting'])
        self.assertIn('1 purchase', data['family'])
        self.assertNotIn('Family tablet', data['homeWaiting'])
        self.assertNotIn('purchase waiting', data['home'])


if __name__ == '__main__':
    unittest.main()
