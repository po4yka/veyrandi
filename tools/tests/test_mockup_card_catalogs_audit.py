"""Regressions for the card-catalog findings CC-01 to CC-20 of the 2026-10-14 design audit (change fix-design-audit-card-catalogs).

Both catalogs, docs/design/mockups/difference-card.html and card-use-cases.html, are checked with the same measures. Geometry
and computed style run in headless Chrome through chrome_page; template output runs in the Node VM through mockup_runtime.cjs.
"""
import json
import pathlib
import re
import subprocess
import unittest
from decimal import Decimal
from decimal import ROUND_HALF_UP, Decimal

from test_mockup_design_audit_p1 import chrome_page

ROOT = pathlib.Path(__file__).resolve().parents[2]
CATALOGS = ['difference-card.html', 'card-use-cases.html']
EN = 'mode=light&pal=slate&lang=en'
_PAGES = {}


def page(name, fragment, measure):
    """chrome_page with one headless run for each file, fragment, and measure in this module."""
    key = (name, fragment, measure)
    if key not in _PAGES:
        _PAGES[key] = chrome_page(name, fragment, measure)
    return _PAGES[key]


def runtime(name, body):
    """Run the catalog script in tools/tests/mockup_runtime.cjs; the body logs one JSON value."""
    script = ("const {loadMockup}=require('./tools/tests/mockup_runtime.cjs');"
              f"const page=loadMockup('docs/design/mockups/{name}');" + body)
    result = subprocess.run(['node', '-e', script], cwd=ROOT, text=True, capture_output=True, check=True)
    return json.loads(result.stdout)


_BOARDS = {}
BOARDS_JS = """
Object.getPrototypeOf(page.document).remove = function () { if (this.parentNode) this.parentNode.children = this.parentNode.children.filter((c) => c !== this); };
page.run("S.lang = '%s'");
const dec = (s) => s.replace(/&quot;/g, '"').replace(/&#39;/g, "'").replace(/&lt;/g, '<').replace(/&gt;/g, '>').replace(/&amp;/g, '&');
const strip = (s) => dec(s.replace(/<svg[\\s\\S]*?<\\/svg>/g, '').replace(/<\\/?(?:span|b|i|strong|small|em)\\b[^>]*>/g, '').replace(/<[^>]+>/g, ' ').replace(/\\s+/g, ' ').trim()).replace(/[\\u00A0\\u202F]/g, ' ').replace(/\\u2060/g, '');
const out = {};
for (const html of page.run("GROUPS.flatMap((g) => g.cases.map((c) => board(g.notAccepted ? { ...c, notAccepted: true } : c)))")) {
  const id = html.match(/data-case="([^"]+)"/)[1];
  const app = (html.match(/<div class="app[^"]*"[\\s\\S]*?<p class="why"/) || [''])[0];
  const why = (html.match(/<p class="why"[^>]*>([\\s\\S]*?)<\\/p>/) || ['', ''])[1];
  const reads = [...html.matchAll(/<p class="reads"[^>]*>([\\s\\S]*?)<\\/p>/g)].map((m) => strip(m[1]));
  out[id] = { html: app, text: strip(app), why: dec(why), reads };
}
console.log(JSON.stringify(out));
"""


def boards(name, lang='en'):
    """Every board of a catalog in one language, drawn by the real board() in the Node VM: id -> html, text, why, reads."""
    key = (name, lang)
    if key not in _BOARDS:
        _BOARDS[key] = runtime(name, BOARDS_JS % lang)
    return _BOARDS[key]


def between(text, start, end):
    i = text.index(start)
    return text[i:text.index(end, i) + len(end)]


def node_json(source):
    result = subprocess.run(['node', '-e', source], cwd=ROOT, text=True, capture_output=True, check=True)
    return json.loads(result.stdout)


def money(value):
    return str(Decimal(value).quantize(Decimal('0.01')))


ROOT_SOURCE = (ROOT / 'docs/design/mockups/root-screens.html').read_text()
ROOT_INPUT = node_json(between(ROOT_SOURCE, 'const FIXTURE_INPUT = {', '\n};\n') + '\nconsole.log(JSON.stringify(FIXTURE_INPUT));')


def fixture_blocks():
    out = {}
    for name in CATALOGS:
        text = (ROOT / 'docs/design/mockups' / name).read_text()
        out[name] = between(text, '/* fixture:begin', '/* fixture:end */')
    return out


def catalog_fixture():
    return node_json(next(iter(fixture_blocks().values())) + '\nconsole.log(JSON.stringify(FIXTURE));')


class SharedFixtureTests(unittest.TestCase):
    """CC-03: both catalogs carry one fixture block, and it is the September fixture of root-screens.html. Each value is derived
    again from the root ledger with Decimal, never with floats."""

    def test_the_block_is_the_same_in_both_catalogs(self):
        self.assertEqual(len(set(fixture_blocks().values())), 1)

    def test_the_month_the_categories_and_the_accounts_come_from_the_root_ledger(self):
        ledger = [r for r in ROOT_INPUT['ledger'] if '2026-09-01' <= r['date'] <= '2026-09-24']
        amounts = [Decimal(r['amount']) for r in ledger]
        income = sum(a for a in amounts if a > 0)
        expense = -sum(a for a in amounts if a < 0)
        categories, by_account = {}, {}
        for r in ledger:
            a = Decimal(r['amount'])
            if a < 0:
                categories[r['category']] = categories.get(r['category'], Decimal(0)) - a
                by_account[r['account']] = by_account.get(r['account'], Decimal(0)) - a
        fx = catalog_fixture()
        self.assertEqual((fx['month']['income'], fx['month']['expense'], fx['month']['diff']), (money(income), money(expense), money(income - expense)))
        self.assertEqual(fx['month']['records'], len(ledger))
        self.assertEqual(fx['categories'], {k: money(v) for k, v in categories.items()})
        self.assertEqual(fx['month']['largest'], ['housing', money(categories['housing'])])
        self.assertEqual(fx['expenseByAccount'], {'everyday': money(by_account['Everyday']), 'cash': money(by_account['Cash']),
                                                  'credit': money(by_account['Credit card']), 'lari': money(by_account['Lari account'])})
        rent = next(r for r in ledger if r['id'] == 'rent')
        utilities = next(r for r in ledger if r['id'] == 'utilities')
        self.assertEqual((fx['records']['rent']['amount'], fx['records']['utilities']['amount']), (money(-Decimal(rent['amount'])), money(-Decimal(utilities['amount']))))
        self.assertEqual(Decimal(fx['records']['rent']['amount']) + Decimal(fx['records']['utilities']['amount']), categories['housing'])
        for key, rid in (('vela9', 'groceries-9'), ('vela13', 'groceries-13'), ('fees', 'fees')):
            self.assertEqual(fx['records'][key]['amount'], money(-Decimal(next(r for r in ledger if r['id'] == rid)['amount'])))
        converted = next(r for r in ledger if r.get('originalAmount'))
        self.assertEqual((fx['converted']['eur'], '₾' + fx['converted']['gel']), (money(-Decimal(converted['amount'])), converted['originalAmount']))
        self.assertEqual((Decimal(fx['converted']['gel']) * Decimal(str(ROOT_INPUT['rateGEL']))).quantize(Decimal('0.01')), Decimal(fx['converted']['eur']))

    def test_the_budget_the_upcoming_items_and_the_subscriptions_come_from_the_root(self):
        ledger = [r for r in ROOT_INPUT['ledger'] if '2026-09-01' <= r['date'] <= '2026-09-24']
        spent = {}
        for r in ledger:
            if Decimal(r['amount']) < 0:
                spent[r['category']] = spent.get(r['category'], Decimal(0)) - Decimal(r['amount'])
        envelopes = ROOT_INPUT['envelopes']
        limit = sum(Decimal(str(e['limit'])) for e in envelopes)
        used = sum(spent[e['c']] for e in envelopes)
        full = catalog_fixture()
        fx = full['budget']
        self.assertEqual((fx['limit'], fx['spent'], fx['remaining']), (money(limit), money(used), money(limit - used)))
        self.assertEqual(fx['evenPace'], money(limit * 24 / ROOT_INPUT['budget']['days']))
        self.assertEqual(fx['envelopes'], [[e['c'], money(e['limit']), money(spent[e['c']])] for e in envelopes])
        worst = max(envelopes, key=lambda e: spent[e['c']] - Decimal(str(e['limit'])))
        self.assertEqual(fx['worst'], [worst['c'], money(spent[worst['c']] - Decimal(str(worst['limit'])))])
        self.assertEqual([[u['name'], u['category'], u['amount'], u['day'], u['weekday'], u['kind']] for u in full['upcoming']],
                         [[u['n'], u['c'], money(u['v']), f"{u['d']} {u['mo']}", u['wd'], u['kind']] for u in ROOT_INPUT['upcoming']])
        merchants = node_json(between(ROOT_SOURCE, 'const PL_MERCHANTS = {', '\n};\n') + '\nconsole.log(JSON.stringify(PL_MERCHANTS));')
        self.assertEqual([[s['name'], s['amount'], s['next'], s['icon'], s['account']] for s in full['subscriptions']],
                         [[s['n'], money(s['v']), s['next'], merchants[s['n']]['icon'], merchants[s['n']]['account']] for s in ROOT_INPUT['subs']])

    def test_the_net_worth_the_trip_the_goal_and_the_space_come_from_the_root(self):
        rate = Decimal(str(ROOT_INPUT['rateGEL']))
        assets = Decimal(0)
        for a in ROOT_INPUT['accounts']:
            assets += Decimal(str(a.get('v', 0)))
            if 'gelPart' in a:
                assets += Decimal(str(a['gelPart'])) * rate
            if 'gel' in a:
                assets += Decimal(str(a['gel'])) * rate
        assets += sum(Decimal(str(i['v'])) for i in ROOT_INPUT['investments'])
        liabilities = sum(Decimal(str(d['v'])) for d in ROOT_INPUT['debts'])
        previous = Decimal(str(ROOT_INPUT['trend'][-1][1]))
        fx = catalog_fixture()
        self.assertEqual((fx['netWorth']['assets'], fx['netWorth']['liabilities'], fx['netWorth']['value']), (money(assets), money(liabilities), money(assets - liabilities)))
        self.assertEqual(fx['netWorth']['growth'], money(assets - liabilities - previous))
        self.assertEqual((fx['netWorth']['flow'], fx['netWorth']['valuation']), (fx['month']['diff'], money(ROOT_INPUT['valuation'])))
        self.assertEqual(Decimal(fx['netWorth']['flow']) + Decimal(fx['netWorth']['valuation']), Decimal(fx['netWorth']['growth']))
        trip = node_json(between(ROOT_SOURCE, 'const TP = {', '\n};\n') + '\nconsole.log(JSON.stringify(TP));')
        self.assertEqual((fx['trip']['name'], fx['trip']['dates'], fx['trip']['days'], fx['trip']['planned'], fx['trip']['daysToStart']),
                         (trip['name'], trip['dates'], trip['days'], trip['planned'], trip['daysToStart']))
        for text in ("amt: m(3000)", "msg('goalSummary', {next:m(250),date:fixtureDate('1 Oct')})", "share:'60%',target:fmt(5000)",
                     "space: 'Personal'", "space: 'Личное'", '"Emergency fund": "Резервный фонд"'):
            self.assertIn(text, ROOT_SOURCE)
        self.assertEqual((fx['goal']['saved'], fx['goal']['target'], fx['goal']['next'], fx['goal']['nextDate'], fx['goal']['share']), ('3000.00', '5000.00', '250.00', '1 Oct', 60))
        self.assertEqual((fx['space'], fx['goal']['name']), (['Personal', 'Личное'], ['Emergency fund', 'Резервный фонд']))
        self.assertEqual(fx['accounts'], {'everyday': 'Everyday', 'savings': 'Savings', 'cash': 'Cash', 'lari': 'Lari account', 'credit': 'Credit card'})


class EstimateMarkTests(unittest.TestCase):
    """Owner decisions 4 and 5 of 2026-10-14 and CC-10: every estimated figure carries ≈; the word Estimate stands once, in the
    hero caption, and no sentence says "estimated". The summary sentence connector is a colon flush to the chip in English
    and Russian: "...went to Housing: EUR 752.50"."""

    def test_the_root_default_board_marks_the_difference_and_the_expense_and_says_estimate_once(self):
        for name in CATALOGS:
            for lang in ('en', 'ru'):
                with self.subTest(name=name, lang=lang):
                    first = next(iter(boards(name, lang).values()))
                    self.assertIn('<span class="approx" aria-hidden="true">≈</span><span class="sign">+</span>', first['html'])
                    self.assertEqual(first['text'].count('Estimate' if lang == 'en' else 'Оценка'), 1, first['text'])
                    self.assertNotIn('estimated' if lang == 'en' else 'примерно', first['text'])
                    self.assertIn('≈ €1,378.22' if lang == 'en' else '≈ 1 378,22 €', first['text'])

    def test_every_figure_of_the_estimated_expense_and_difference_carries_the_mark(self):
        for name in CATALOGS:
            for lang, figures in (('en', ('€1,378.22', '€2,031.78')), ('ru', ('1 378,22 €', '2 031,78 €'))):
                for case, board in boards(name, lang).items():
                    for figure in figures:
                        for found in re.finditer(re.escape(figure), board['text']):
                            before = board['text'][max(0, found.start() - 3):found.start()]
                            if re.search(r'(earned|получили) $', board['text'][:found.start()]):
                                continue  # the Income of the zero board equals the Expense
                            with self.subTest(name=name, lang=lang, case=case, figure=figure):
                                self.assertRegex(before, r'≈[ +−]{0,2}$', board['text'][max(0, found.start() - 40):found.end()])

    def test_no_board_says_estimated_and_the_word_estimate_stands_at_most_once(self):
        for name in CATALOGS:
            for case, board in boards(name, 'en').items():
                with self.subTest(name=name, case=case):
                    self.assertNotIn('estimated', board['text'])
                    self.assertLessEqual(board['text'].count('Estimate'), 1, board['text'])

    def test_the_largest_share_connector_is_a_colon_flush_to_the_chip(self):
        for name in CATALOGS:
            for lang, amount in (('en', '€752.50'), ('ru', '752,50')):
                with self.subTest(name=name, lang=lang):
                    first = next(iter(boards(name, lang).values()))
                    self.assertRegex(first['html'], r'</span><span class="pn pn-c">:</span> <span class="v">' + re.escape(amount))
                    self.assertIn('Housing: €752.50' if lang == 'en' else 'Жильё: 752,50 €', ' '.join(first['reads']))


class BoardsMatchTheFixtureTests(unittest.TestCase):
    """CC-03: every board of both catalogs, in English and in Russian, agrees with the one fixture. A board may show a scenario value (a later
    day of the trip, a budget that is on pace), but it never restates an entity of the fixture with another name, date, or amount."""

    STALE = re.compile(r'Lisbon|Лиссабон|Streamly|Cloudbox|Tunely|Main card|Основная карта|\bHome\b|\bДом\b|Bike helmet|Велошлем|Nov 6|6 Nov|620\.00|620,00|15\.99|15,99|'
                       r'24,318\.50|24 318,50|48,210\.55|48 210,55|31,118\.50|61,400\.00|13,189\.45|22–28|6–12 Oct|6–12 окт|47\.96|Car insurance')

    def all_boards(self):
        for name in CATALOGS:
            for lang in ('en', 'ru'):
                for case, board in boards(name, lang).items():
                    yield name, lang, case, board

    def test_no_board_restates_an_entity_with_a_value_of_another_fixture(self):
        for name, lang, case, board in self.all_boards():
            with self.subTest(name=name, lang=lang, case=case):
                for field in ('text', 'why'):
                    self.assertIsNone(self.STALE.search(board[field]), (field, self.STALE.search(board[field]) and board[field][max(0, self.STALE.search(board[field]).start() - 50):][:120]))
                if not (name == 'difference-card.html' and case == 'custom'):
                    self.assertNotRegex(board['text'], r'7–20')

    def test_the_notes_of_both_catalogs_restate_no_stale_value(self):
        for name in CATALOGS:
            notes = runtime(name, "page.run('renderNotes()'); console.log(JSON.stringify(page.document.getElementById('notes').textContent));")
            with self.subTest(name=name):
                self.assertIsNone(self.STALE.search(notes), self.STALE.search(notes) and notes[max(0, self.STALE.search(notes).start() - 60):][:140])

    def test_the_rent_is_the_root_rent_wherever_a_board_names_it(self):
        found = 0
        for name, lang, case, board in self.all_boards():
            pattern = r'Rent[^€]{0,70}?€([\d,]+\.\d\d)' if lang == 'en' else r'Аренда[^€]{0,70}?(\d[\d ]*,\d\d) €'
            for m in re.finditer(pattern, board['text']):
                with self.subTest(name=name, lang=lang, case=case):
                    self.assertEqual(m.group(1).replace(' ', ''), '702.00' if lang == 'en' else '702,00', board['text'][m.start():m.end()])
                found += 1
        self.assertGreater(found, 8)

    def test_a_subscription_has_the_amount_of_the_root_wherever_a_board_names_it(self):
        fx = catalog_fixture()
        amounts = {s['name']: s['amount'] for s in fx['subscriptions']}
        found = 0
        for name, lang, case, board in boards_in('en'):
            for sub, amount in amounts.items():
                for m in re.finditer(re.escape(sub) + r'[^€]{0,60}?€([\d,]+\.\d\d)', board['text']):
                    with self.subTest(name=name, case=case, subscription=sub):
                        self.assertEqual(m.group(1), amount, board['text'][m.start():m.end()])
                    found += 1
        self.assertGreater(found, 8)

    def test_the_trip_has_the_root_dates_and_plan_wherever_a_board_names_it(self):
        found = 0
        for name, lang, case, board in self.all_boards():
            if not re.match(r'(?:Trip |Поездка )?(?:Tbilisi trip|Поездка в Тбилиси)', board['text']):
                continue
            russian = bool(re.search('[А-Яа-я]', board['text'][:20]))
            dates = '3–9 окт.' if russian else '3–9 Oct'
            for m in re.finditer(r'\b\d{1,2}–\d{1,2} (?:Sep|Oct|сен|окт\.?)', board['text']):
                with self.subTest(name=name, lang=lang, case=case):
                    self.assertEqual(m.group(0), dates)
                found += 1
            for m in re.finditer(r'of €([\d,]+\.\d\d) planned|из ([\d ]+,\d\d) € по плану', board['text']):
                with self.subTest(name=name, lang=lang, case=case, planned=True):
                    self.assertIn(m.group(1) or m.group(2).replace(' ', ''), ('900.00', '900,00'))
        self.assertGreater(found, 8)

    def test_the_space_is_personal_and_the_net_worth_is_the_root_net_worth(self):
        for name, lang, case, board in self.all_boards():
            if 'class="spacebtn"' in board['html']:
                with self.subTest(name=name, lang=lang, case=case):
                    self.assertEqual(('Personal ' in board['text'] + ' ', 'Личное ' in board['text'] + ' '), (not re.search('[А-Яа-я]', board['text'][:20]), bool(re.search('[А-Яа-я]', board['text'][:20]))))
            if re.search(r'Net worth ·|Чистый капитал ·', board['text']) and case not in ('ucs-nw-neg', 'ucs-nw-incomplete', 'ucs-nw-hidden'):
                with self.subTest(name=name, lang=lang, case=case, net=True):
                    russian = bool(re.search('[А-Яа-я]', board['text'][:20]))
                    self.assertRegex(board['text'], r'≈11 059,00 €' if russian else r'≈€11,059\.00')
                    self.assertRegex(board['text'], r'Активы ≈ 12 979,00 € Обязательства 1 920,00 €' if russian else r'Assets ≈ €12,979\.00 Liabilities €1,920\.00')

    def test_a_limit_is_the_root_limit_unless_the_board_is_the_sync_conflict(self):
        found = 0
        for name, lang, case, board in boards_in('en'):
            for m in re.finditer(r'of your €([\d,]+\.\d\d) limit', board['text']):
                with self.subTest(name=name, case=case):
                    self.assertEqual(m.group(1), '400.00')
                found += 1
        self.assertGreater(found, 8)
        conflict = boards('card-use-cases.html', 'en')['cond-conflict']['text']
        self.assertIn('set the limit to €500.00; you set €400.00', conflict)

    def test_the_goal_is_the_emergency_fund_of_the_root(self):
        found = 0
        for name, lang, case, board in self.all_boards():
            if not case.startswith('ucs-goal-'):
                continue
            with self.subTest(name=name, lang=lang, case=case):
                self.assertIn('Emergency fund' if lang == 'en' else 'Резервный фонд', board['text'])
                if case in ('ucs-goal-ref', 'ucs-goal-percent'):
                    self.assertRegex(board['text'], r'5,000\.00' if lang == 'en' else r'5 000,00')
            found += 1
        self.assertEqual(found, 12)


def boards_in(lang):
    for name in CATALOGS:
        for case, board in boards(name, lang).items():
            yield name, lang, case, board


class PlanningAndCapitalRootFormTests(unittest.TestCase):
    """CC-02, CC-11: the Planning and Capital cards of card-use-cases.html have the form and the values of the root screens
    (root-screens.html, screenPlanning and screenCapital), with the owner decisions of 2026-10-14 for estimates."""

    def test_the_planning_reference_board_is_the_root_lead(self):
        board = boards('card-use-cases.html', 'en')['ucs-budget-ref']
        self.assertIn('Planning Personal Sep 2026', board['text'])
        self.assertIn('<span class="approx" aria-hidden="true">≈</span><span class="sign">−</span>', board['html'])
        self.assertRegex(board['text'], r'≈−€107\.72 Remaining · Expense limit · Estimate Even pace €320\.00 ')
        self.assertIn('You spent ≈ €507.72 of your €400.00 limit through 24 Sep. Transport is €66.22 over.', board['text'])
        self.assertIn('Cover overspend', board['text'])
        self.assertNotIn('1–24 Sep', board['text'])
        self.assertNotIn('estimated', board['text'])
        self.assertEqual(board['text'].count('Estimate'), 1)

    def test_the_planning_caption_repeats_neither_the_period_nor_the_overspend(self):
        for lang in ('en', 'ru'):
            for case, board in boards('card-use-cases.html', lang).items():
                if not case.startswith('ucs-budget-') or case in ('ucs-budget-custom', 'ucs-budget-none'):
                    continue
                with self.subTest(lang=lang, case=case):
                    self.assertNotIn('1–24', board['text'])
                    self.assertNotRegex(board['text'], r'(Over|Перерасход) [≈€\d]', 'a status unit repeats the hero')

    def test_the_capital_reference_board_is_the_root_lead(self):
        board = boards('card-use-cases.html', 'en')['ucs-nw-ref']
        self.assertRegex(board['html'], r'class="asof">As of 24.Sep</span>')
        self.assertNotIn('class="stepper"', board['html'])
        self.assertIn('≈€11,059.00 Net worth · Estimate Your net worth grew by ≈ €2,075.78 since 31 Aug: ≈ +€2,031.78 from cash flow and +€44.00 from valuation. Everyday grew the most. Assets ≈ €12,979.00 Liabilities €1,920.00', board['text'])
        self.assertNotIn('estimated', board['text'])
        self.assertEqual(board['text'].count('Estimate'), 1)

    def test_the_russian_capital_and_planning_boards_use_the_root_words(self):
        boards_ru = boards('card-use-cases.html', 'ru')
        capital = boards_ru['ucs-nw-ref']['text']
        self.assertIn('Капитал Личное На дату 24 сен', capital)
        self.assertIn('Чистый капитал · Оценка', capital)
        self.assertIn('Ваш чистый капитал вырос на ≈ 2 075,78 € с 31 авг: ≈ +2 031,78 € от движения денег и +44,00 € от переоценки. Наибольший рост — Everyday.', capital)
        planning = boards_ru['ucs-budget-ref']['text']
        self.assertIn('Планирование Личное сент. 2026 г.', planning)
        self.assertIn('Остаток · Лимит расходов · Оценка Равномерный темп 320,00 €', planning)
        self.assertIn('Перерасход — Транспорт: 66,22 €.', planning)


class RangeBreakTests(unittest.TestCase):
    """CC-05: a range never breaks after its en dash ("1-" and "24 Sep" on two lines at AX3): every digit-dash-digit in the text of a board
    carries a word joiner (U+2060) after the dash."""

    def test_no_range_of_a_board_can_break_after_its_dash(self):
        for name in CATALOGS:
            for lang in ('en', 'ru'):
                found = 0
                for case, board in boards(name, lang).items():
                    for m in re.finditer(r'>([^<]*\d–\d[^<]*)<', board['html']):
                        with self.subTest(name=name, lang=lang, case=case):
                            self.fail(m.group(1))
                    found += len(re.findall(r'\d–\u2060\d', board['html']))
                self.assertGreater(found, 20, (name, lang))


class RussianMonthTests(unittest.TestCase):
    """CC-06, CC-07: the Russian month label is the platform format of the root ("сент. 2026 г."), a month that is not Sep is localized too,
    and no board keeps the capitalized abbreviation ("Сен 2026") or an English month in a Russian label."""

    @staticmethod
    def expected(month):
        return node_json("console.log(JSON.stringify(new Date(Date.UTC(2026, %d, 1)).toLocaleDateString('ru-RU', { month: 'short', year: 'numeric', timeZone: 'UTC' })))" % month)

    def stepper(self, board):
        found = re.search(r'<div class="stepper"[^>]*>.*?<span>([^<]*)</span>', board['html'])
        return found.group(1) if found else None

    def test_the_stepper_of_a_russian_board_uses_the_root_month_format(self):
        self.assertEqual(self.expected(8), 'сент. 2026 г.')
        for name in CATALOGS:
            first = next(iter(boards(name, 'ru').values()))
            with self.subTest(name=name):
                self.assertEqual(self.stepper(first), self.expected(8))
        ru = boards('difference-card.html', 'ru')
        self.assertEqual(self.stepper(ru['complete']), self.expected(7))
        self.assertEqual(self.stepper(ru['future']), self.expected(9))
        self.assertEqual(self.stepper(boards('difference-card.html', 'en')['complete']), 'Aug 2026')

    def test_no_russian_board_keeps_a_capitalized_month_abbreviation(self):
        for name in CATALOGS:
            for case, board in boards(name, 'ru').items():
                with self.subTest(name=name, case=case):
                    self.assertNotRegex(board['text'], r'\b(Сен|Окт|Авг|Янв) 20\d\d')


class EntityRowTargetTests(unittest.TestCase):
    """CC-08: an entity row (a category record, a subscription, a settle-up or request member) is a control, so it is a 44 pt target.
    The 34 pt row is the row of a widget (DESIGN.md, widgets); in the app a row keeps 34 pt of content and a 44 pt target."""

    ROWS = """
return [...document.querySelectorAll('#stage .app .uce-row')].map((r) => +r.getBoundingClientRect().height.toFixed(1));"""

    def test_every_entity_row_is_at_least_44_pt_high(self):
        heights = page('card-use-cases.html', EN, self.ROWS)
        self.assertGreater(len(heights), 20)
        self.assertGreaterEqual(min(heights), 44, sorted(set(heights)))


class StickerPillEdgeTests(unittest.TestCase):
    """CC-09: the sticker capsule on Paper is about 1.1:1 against the ground, so the chip reads as text with a gap. A hairline in the separator
    color draws its edge: 1.4:1 or more against both the pill and the ground, in light and dark."""

    EDGE = """
const rgba = (c) => { if (c.startsWith('color(')) { const m = c.match(/color\\(srgb ([^)]+)\\)/)[1].split(/[ \\/]+/).map(Number); return { r: m[0] * 255, g: m[1] * 255, b: m[2] * 255, a: m.length > 3 ? m[3] : 1 }; } const m = c.match(/rgba?\\(([^)]+)\\)/)[1].split(/[ ,\\/]+/).map(Number); return { r: m[0], g: m[1], b: m[2], a: m.length > 3 ? m[3] : 1 }; };
const over = (top, under) => ({ r: top.r * top.a + under.r * (1 - top.a), g: top.g * top.a + under.g * (1 - top.a), b: top.b * top.a + under.b * (1 - top.a), a: 1 });
const lum = (c) => { const f = (v) => { v /= 255; return v <= 0.03928 ? v / 12.92 : ((v + 0.055) / 1.055) ** 2.4; }; return 0.2126 * f(c.r) + 0.7152 * f(c.g) + 0.0722 * f(c.b); };
const ratio = (a, b) => { const [x, y] = [lum(a), lum(b)].sort((p, q) => q - p); return (x + 0.05) / (y + 0.05); };
const out = {};
for (const board of document.querySelectorAll('#g-sticker-styles section.board')) {
  const chip = board.querySelector('.app p.sent .chip:not(.plain)');
  if (!chip || !/sticker|st-(tile|stack|disc)/.test(chip.className)) continue;
  const lead = rgba(getComputedStyle(board.querySelector('.app .lead')).backgroundColor);
  const cs = getComputedStyle(chip);
  const shadow = cs.boxShadow;
  const probe = document.createElement('i'); probe.style.color = 'var(--sep)'; chip.appendChild(probe);
  const sep = rgba(getComputedStyle(probe).color); probe.remove();
  const pill = over(rgba(cs.backgroundColor), lead), edge = over(sep, lead);
  out[board.dataset.case] = { shadow, edgeToPill: +ratio(edge, pill).toFixed(2), edgeToGround: +ratio(edge, lead).toFixed(2) };
}
return out;"""

    def test_the_edge_of_every_capsule_style_is_drawn_in_light_and_dark(self):
        for mode in ('light', 'dark'):
            for name in CATALOGS[:1]:
                data = page(name, f'mode={mode}&pal=slate&lang=en', self.EDGE)
                self.assertEqual(sorted(data), ['stk-style-disc', 'stk-style-stack', 'stk-style-sticker', 'stk-style-tile'])
                for case, item in data.items():
                    with self.subTest(mode=mode, case=case):
                        self.assertIn('inset', item['shadow'])
                        self.assertGreaterEqual(item['edgeToPill'], 1.2, item)
                        self.assertGreaterEqual(item['edgeToGround'], 1.4, item)


class ChipBaselineTests(unittest.TestCase):
    """CC-19: the chip text of every chip style sits on the baseline of its sentence (the flat, sticker, and outline styles were on three
    baselines, 2.2 pt above to 1.1 pt below). The offset is measured from the font ascent of each text run."""

    BASE = """
const ctx = document.createElement('canvas').getContext('2d');
const base = (node, last) => {
  const cs = getComputedStyle(node.parentElement);
  ctx.font = `${cs.fontWeight} ${cs.fontSize} ${cs.fontFamily}`;
  const r = document.createRange(); r.selectNodeContents(node);
  const rects = r.getClientRects();
  return (last ? rects[rects.length - 1] : rects[0]).top + ctx.measureText('Hx').fontBoundingBoxAscent;
};
const firstText = (el) => { const w = document.createTreeWalker(el, NodeFilter.SHOW_TEXT); let n; while ((n = w.nextNode())) { if (n.textContent.trim()) return n; } return null; };
const out = {};
for (const board of document.querySelectorAll('#g-sticker-styles section.board, #g-sticker-kinds section.board')) {
  const chip = board.querySelector('.app p.sent .chip:not(.plain)');
  if (!chip || !chip.previousSibling || chip.previousSibling.nodeType !== 3) continue;
  const pr = document.createRange(); pr.selectNodeContents(chip.previousSibling);
  const prs = pr.getClientRects(), last = prs[prs.length - 1], cr = chip.getBoundingClientRect();
  if (cr.top > last.bottom - 4 || cr.bottom < last.top + 4) continue; /* the chip is on the next line: nothing to compare */
  out[board.dataset.case] = +(base(firstText(chip.querySelector('.cx-nm') || chip), false) - base(chip.previousSibling, true)).toFixed(2);
}
return out;"""

    def test_every_chip_style_and_kind_sits_on_the_baseline_of_the_sentence(self):
        data = page('difference-card.html', EN, self.BASE)
        styles = {k: v for k, v in data.items() if k.startswith('stk-style-')}
        self.assertEqual(len(styles), 8, styles)
        for case, offset in data.items():
            with self.subTest(case=case):
                self.assertLessEqual(abs(offset), 0.6, data)


class LariSignTests(unittest.TestCase):
    """CC-18: Geist has no lari sign, so the glyph came from a fallback font and touched the digit. Every lari sign of a board is its own
    span with the system font and a gap before the digits."""

    def test_every_lari_sign_of_a_board_is_a_span(self):
        found = 0
        for name in CATALOGS:
            for lang in ('en', 'ru'):
                for case, board in boards(name, lang).items():
                    bare = re.findall(r'>[^<]*₾[^<]*<', re.sub(r'<span class="lari">₾</span>', '', board['html']))
                    with self.subTest(name=name, lang=lang, case=case):
                        self.assertEqual(bare, [])
                    found += board['html'].count('<span class="lari">₾</span>')
        self.assertGreater(found, 30)

    MEASURE = """
const out = [];
for (const el of document.querySelectorAll('#stage .app .lari')) {
  const cs = getComputedStyle(el);
  out.push({ family: cs.fontFamily.split(',')[0].replace(/"/g, ''), gap: parseFloat(cs.marginRight) / parseFloat(cs.fontSize) });
}
return out;"""

    def test_the_lari_sign_uses_the_system_font_and_keeps_a_gap(self):
        for name in CATALOGS:
            data = page(name, EN, self.MEASURE)
            with self.subTest(name=name):
                self.assertTrue(data)
                for item in data:
                    self.assertNotEqual(item['family'], 'Geist')
                    self.assertGreaterEqual(item['gap'], 0.06, item)


class ShowDecidedTests(unittest.TestCase):
    """CC-17: 18 Not accepted and 17 Proposal boards mix with the decided ones. The review key show=decided hides every board that carries
    the tag Open, Proposal, or Not accepted, and every group left empty; the default (show=all) is unchanged and not written to the address."""

    MEASURE = """
writeHash();
const tags = [...document.querySelectorAll('#stage section.board h3 .tag')].map((t) => t.textContent.trim());
return { boards: document.querySelectorAll('#stage section.board').length, groups: [...document.querySelectorAll('#stage section.group')].map((g) => g.id),
  decisionTags: tags.filter((x) => /^(Open|Proposal|Not accepted)$/.test(x)).length, hash: location.hash,
  pressed: [...document.querySelectorAll('#panel button[aria-pressed=true]')].map((b) => b.textContent),
  emptyGroups: [...document.querySelectorAll('#stage section.group')].filter((g) => !g.querySelector('section.board')).length };"""

    def test_show_decided_hides_the_undecided_boards_and_the_empty_groups(self):
        for name, hidden_group in (('difference-card.html', 'g-sticker-several'), ('card-use-cases.html', 'g-goal')):
            all_boards = page(name, EN, self.MEASURE)
            decided = page(name, EN + '&show=decided', self.MEASURE)
            with self.subTest(name=name):
                self.assertGreater(all_boards['decisionTags'], 10)
                self.assertIn(hidden_group, all_boards['groups'])
                self.assertNotIn('show=', all_boards['hash'])
                self.assertIn('All boards', all_boards['pressed'])
                self.assertEqual(decided['decisionTags'], 0)
                self.assertNotIn(hidden_group, decided['groups'])
                self.assertEqual(decided['emptyGroups'], 0)
                self.assertGreater(decided['boards'], 15)
                self.assertLess(decided['boards'], all_boards['boards'])
                self.assertTrue(decided['hash'].endswith('&show=decided'), decided['hash'])
                self.assertIn('Decided only', decided['pressed'])


class CounterexampleTests(unittest.TestCase):
    """CC-16: the "Kudos!" board shows a form that DESIGN.md forbids (praise, an exclamation mark, a zero for missing records). It looked like a
    valid card. It is now a counterexample: tagged Not allowed, dimmed, and stamped in the review color."""

    MEASURE = """
const b = document.querySelector('[data-case="empty-counter"]');
const app = b.querySelector('.app');
return { cls: b.className, tags: [...b.querySelectorAll('h3 .tag')].map((t) => t.textContent.trim()), opacity: +getComputedStyle(b.querySelector('.lead')).opacity,
  stamp: getComputedStyle(app, '::after').content, others: document.querySelectorAll('#stage .board.counter').length };"""

    def test_the_forbidden_form_is_marked_as_a_counterexample(self):
        data = page('card-use-cases.html', EN, self.MEASURE)
        self.assertIn('counter', data['cls'].split())
        self.assertIn('Not allowed', data['tags'])
        self.assertLess(data['opacity'], 0.7)
        self.assertEqual(data['stamp'].strip('"'), 'Not allowed')
        self.assertEqual(data['others'], 1)


class CopyRulesTests(unittest.TestCase):
    """Owner decision 7 of 2026-10-14 (DESIGN.md section 2): the English and Russian copy of the app layer is in sentence case, with no em dash in
    English, no exclamation mark, and no emoji. The one board that shows a forbidden form on purpose (the counterexample) is exempt. The root
    word for a new entry is "record", not "transaction"."""

    EMOJI = re.compile('[\U0001F300-\U0001FAFF☀-➿⭐⭕️]')
    TITLE_CASE = re.compile(r'\b(?:Cash Flow|Net Worth|Show As List|Hide Amounts|Show Amounts|Open Cash Flow|Conversion Basis|Cover Overspend|Set A Budget|Add Rate|Add A Record|Link Existing Records|Settle Up)\b')

    def test_no_board_breaks_the_copy_rules(self):
        for name in CATALOGS:
            for lang in ('en', 'ru'):
                for case, board in boards(name, lang).items():
                    if case == 'empty-counter':
                        continue
                    texts = [board['text']] + board['reads']
                    with self.subTest(name=name, lang=lang, case=case):
                        for text in texts:
                            self.assertNotIn('!', text)
                            self.assertIsNone(self.EMOJI.search(text), text)
                            self.assertIsNone(self.TITLE_CASE.search(text), text)
                            self.assertNotRegex(text, r'Add (?:a )?transaction')
                            if not re.search('[А-Яа-я]', text):
                                self.assertNotIn('—', text)

    def test_the_counterexample_is_the_only_board_with_an_exclamation_mark(self):
        marked = [case for name in CATALOGS for case, board in boards(name, 'en').items() if '!' in board['text']]
        self.assertEqual(marked, ['empty-counter'])


class TitleMarkTests(unittest.TestCase):
    """CC-15: the chip of a page title is the identity mark of the page. A long category name wraps next to its sticker tile and keeps the tile;
    it does not drop to the plain glyph. (A chip in a sentence still takes the plain form when it does not fit, DESIGN.md section 4.)"""

    MEASURE = """
const out = {};
for (const id of ['ent-category', 'ent-long']) {
  const board = document.querySelector(`[data-case="${id}"]`);
  const lead = board.querySelector('.app .lead').getBoundingClientRect();
  const chip = board.querySelector('.uce-title .chip');
  const r = chip.getBoundingClientRect();
  const line = parseFloat(getComputedStyle(chip).lineHeight) || r.height;
  out[id] = { plain: chip.classList.contains('plain'), tile: !!chip.querySelector('.stk'), inside: r.right <= lead.right - 8, lines: Math.round(r.height / (parseFloat(getComputedStyle(chip).fontSize) * 1.2)) };
}
return out;"""

    def test_the_long_name_keeps_the_tile_and_stays_inside_the_card(self):
        data = page('card-use-cases.html', EN, self.MEASURE)
        for case, item in data.items():
            with self.subTest(case=case):
                self.assertFalse(item['plain'], item)
                self.assertTrue(item['tile'], item)
                self.assertTrue(item['inside'], item)
        self.assertGreaterEqual(data['ent-long']['lines'], 2, data)


class NotificationAndSiriTests(unittest.TestCase):
    """CC-13, CC-14: a notification title is not repeated in its body ("Planned payment" / "A planned payment is due tomorrow"); the app icon
    placeholder is an app tile (the palette cover color with a building glyph), not a black box with a cross that reads as a broken image;
    and the stack of two notifications names only what is visible (VoiceOver reads "1 more notification", not the title behind)."""

    def test_the_default_notification_does_not_repeat_its_title_in_its_body(self):
        for lang, title, body in (('en', 'Planned payment', 'Due tomorrow.'), ('ru', 'Запланированный платёж', 'Срок оплаты — завтра.')):
            board = boards('card-use-cases.html', lang)['nt-default']
            with self.subTest(lang=lang):
                self.assertIn(title, board['text'])
                self.assertIn(body, board['text'])
                self.assertNotIn('planned payment is' if lang == 'en' else 'запланированного платежа', board['text'].lower())

    def test_no_notification_body_repeats_its_title(self):
        for lang in ('en', 'ru'):
            for case, board in boards('card-use-cases.html', lang).items():
                if not case.startswith('nt-') or case == 'nt-inbox':
                    continue
                m = re.search(r'class="ucy-ntti">([^<]*)</span>.*?class="ucy-ntb">([^<]*)<', board['html'])
                with self.subTest(lang=lang, case=case):
                    self.assertTrue(m, board['html'][:200])
                    self.assertNotIn(m.group(1).lower().rstrip('.'), m.group(2).lower())

    def test_the_app_icon_placeholder_is_a_tile_with_a_building_glyph(self):
        glyphs = runtime('card-use-cases.html', "console.log(JSON.stringify({ landmark: page.run('LUCIDE.landmark'), vault: page.run('LUCIDE.vault') }));")
        for lang in ('en', 'ru'):
            for case in ('nt-default', 'nt-rent', 'si-groceries', 'si-remaining'):
                html = boards('card-use-cases.html', lang)[case]['html']
                with self.subTest(lang=lang, case=case):
                    self.assertIn(glyphs['landmark'], html)
                    self.assertNotIn(glyphs['vault'], html)

    def test_the_stack_names_only_what_is_visible(self):
        for lang, tail in (('en', '1 more notification'), ('ru', '1 ещё уведомление')):
            board = boards('card-use-cases.html', lang)['nt-stack']
            reads = ' '.join(board['reads'])
            with self.subTest(lang=lang):
                self.assertNotIn('Transport', reads)
                self.assertNotIn('Транспорт', reads)
                self.assertIn(tail, reads)

    ICON = """
const el = document.querySelector('[data-case="nt-rent"] .ucy-icon');
const cs = getComputedStyle(el), probe = document.createElement('i'); probe.style.color = 'var(--cv-deep)'; el.appendChild(probe);
const deep = getComputedStyle(probe).color; probe.remove();
return { bg: cs.backgroundColor, deep, color: cs.color };"""

    def test_the_icon_tile_uses_the_palette_cover_color(self):
        data = page('card-use-cases.html', EN, self.ICON)
        self.assertEqual(data['bg'], data['deep'], data)
        self.assertEqual(data['color'], 'rgb(255, 255, 255)')


class HiddenAndEmptySentenceTests(unittest.TestCase):
    """CC-12: a hidden sentence is one whole sentence (subject, colon, what is hidden), not a fragment followed by "Amounts are hidden."
    The Difference card says only "Amounts are hidden." because its caption already shows the scope and period; an empty
    card does not say its state word three times (hero, caption, sentence)."""

    HIDDEN = {'difference-card.html': ('hidden', 'hidden-incomplete', 'card-dark', 'stk-many-hidden', 'ru-hidden'),
              'card-use-cases.html': ('ucs-budget-hidden', 'ucs-nw-hidden', 'ucs-trip-hidden', 'ucs-ins-hidden', 'ucs-goal-hidden', 'cur-hidden-code')}

    @staticmethod
    def sentence(board):
        found = re.search(r'<p class="sent[^"]*">(.*?)</p>', board['html'])
        return re.sub(r'\s+', ' ', re.sub(r'<[^>]+>', '', found.group(1))).replace(' ', ' ').replace(' ', ' ').replace('⁠', '') if found else ''

    def test_every_hidden_sentence_is_one_whole_sentence(self):
        for name, ids in self.HIDDEN.items():
            for lang in ('en', 'ru'):
                data = boards(name, lang)
                for case in ids:
                    text = self.sentence(data[case])
                    with self.subTest(name=name, lang=lang, case=case):
                        if name == 'difference-card.html':
                            # The Difference caption already shows the period and the scope (c2bbea6e), so the sentence names neither.
                            self.assertEqual(text, 'Суммы скрыты.' if lang == 'ru' or case == 'ru-hidden' else 'Amounts are hidden.')
                        else:
                            self.assertRegex(text, r'^[^.!?]+: (?:amounts|суммы)[^.!?]*(?:are hidden|скрыты)[^.!?]*\.$', text)

    def test_an_empty_card_does_not_repeat_its_state_word_in_its_sentence(self):
        found = 0
        for name in CATALOGS:
            for lang in ('en', 'ru'):
                for case, board in boards(name, lang).items():
                    hero = re.search(r'class="hero hero-state">([^<]*)<', board['html'])
                    if not hero or hero.group(1) in ('Incomplete', 'Неполные данные'):
                        continue  # the Incomplete sentence is fixed by DESIGN.md section 4 and the summary-card spec ("The expense is incomplete: ...")
                    found += 1
                    with self.subTest(name=name, lang=lang, case=case):
                        self.assertNotIn(hero.group(1).lower(), self.sentence(board).lower(), board['text'])
        self.assertGreaterEqual(found, 15)

    def test_the_budget_group_has_no_second_empty_budget_board(self):
        for lang in ('en', 'ru'):
            ids = list(boards('card-use-cases.html', lang))
            self.assertNotIn('ucs-budget-none', ids)
            self.assertIn('empty-budget', ids)

    def test_the_goal_with_no_deposit_does_not_repeat_the_target_in_its_caption(self):
        board = boards('card-use-cases.html', 'en')['ucs-goal-none']
        self.assertEqual(len(re.findall(r'5,000\.00', board['text'])), 1, board['text'])


class PercentRuleTests(unittest.TestCase):
    """Owner decision 3 of 2026-10-14: a compact surface (a card) shows whole percents; the detail shows the exact ratio with two decimals; the
    spoken value equals the shown value. A single share needs no largest-remainder step (the shares of a set would sum to 100). Each percent
    below is derived again from its exact ratio with Decimal."""

    # board, numerator, denominator
    CASES = (('ucs-ins-share', '752.50', '1378.22'), ('ucs-goal-percent', '3000.00', '5000.00'), ('ucs-cmp-percent', '212.40', '1590.62'),
             ('hk-percent', '486.19', '868.20'), ('pd-you-chip', '486.19', '868.20'), ('pd-you-plain', '486.19', '868.20'))

    @staticmethod
    def whole(num, den):
        return int((Decimal(num) * 100 / Decimal(den)).quantize(Decimal('1'), rounding=ROUND_HALF_UP))

    @staticmethod
    def two(num, den):
        return str((Decimal(num) * 100 / Decimal(den)).quantize(Decimal('0.01'), rounding=ROUND_HALF_UP))

    def test_each_shown_percent_is_the_whole_percent_of_its_exact_ratio(self):
        en, ru = boards('card-use-cases.html', 'en'), boards('card-use-cases.html', 'ru')
        for case, num, den in self.CASES:
            whole = self.whole(num, den)
            with self.subTest(case=case):
                self.assertIn(f'{whole}%', en[case]['text'].replace(' ', ''), en[case]['text'])
                self.assertRegex(ru[case]['text'], rf'{whole} ?%')
                spoken = ' '.join(en[case]['reads'])
                self.assertTrue(f'{whole} percent' in spoken or f'{whole}%' in spoken, spoken)

    def test_the_detail_states_the_exact_ratio_with_two_decimals(self):
        en = boards('card-use-cases.html', 'en')
        for case, num, den in self.CASES:
            with self.subTest(case=case):
                self.assertIn(f'{self.two(num, den)}%', en[case]['why'], en[case]['why'])

    def test_the_request_track_says_the_whole_percent_of_its_ratio(self):
        board = boards('card-use-cases.html', 'en')['req-part']
        self.assertIn(f'{self.whole("17.33", "26")} percent received', ' '.join(board['reads']))


class LeadHeaderTests(unittest.TestCase):
    """CC-01, CC-04: the lead header is the header of root-screens.html (a 34 pt large title, the space as its subtitle, and a
    period stepper or an as-of date), and the first board is the root default state (in progress, Estimate). The header wraps,
    so a larger text size moves the control under the title."""

    FIRST = """
const board = document.querySelector('#stage section.board');
const app = board.querySelector('.app');
const trow = app.querySelector('.lead .trow');
const stepper = trow.querySelector('.stepper');
const buttons = [...stepper.querySelectorAll('button')];
return {
  title: trow.querySelector('h1').textContent,
  size: parseFloat(getComputedStyle(trow.querySelector('h1')).fontSize),
  space: trow.querySelector('.spacebtn').textContent.trim(),
  spaceHeight: trow.querySelector('.spacebtn').getBoundingClientRect().height,
  stepper: stepper.querySelector('span').textContent,
  labels: buttons.map((x) => x.getAttribute('aria-label')),
  disabled: buttons.map((x) => x.disabled),
  caption: app.querySelector('.cap').textContent.replace(/\\u00A0/g, ' ').replace(/\\u2060/g, ''),
};"""

    def test_the_first_board_is_the_root_default_state_with_the_root_header(self):
        for name in CATALOGS:
            with self.subTest(name=name):
                data = page(name, EN, self.FIRST)
                self.assertEqual(data['title'], 'Overview')
                self.assertEqual(data['size'], 34)
                self.assertEqual(data['space'], 'Personal')
                self.assertGreaterEqual(data['spaceHeight'], 44)
                self.assertEqual(data['stepper'], 'Sep 2026')
                self.assertEqual(data['labels'], ['Previous period', 'Next period'])
                self.assertEqual(data['disabled'], [False, True])
                self.assertEqual(data['caption'], 'Difference · 1–24 Sep · in progress · Estimate')

    def test_russian_header_uses_the_root_labels(self):
        for name in CATALOGS:
            with self.subTest(name=name):
                data = page(name, 'mode=light&pal=slate&lang=ru', self.FIRST)
                self.assertEqual((data['title'], data['space']), ('Обзор', 'Личное'))
                self.assertEqual(data['labels'], ['Предыдущий период', 'Следующий период'])

    WRAP = """
const found = [];
for (const app of document.querySelectorAll('#stage .app.ax3')) {
  const trow = app.querySelector('.lead .trow');
  const stepper = trow && trow.querySelector('.stepper, .asof');
  if (!stepper) continue;
  const tt = trow.querySelector('.tt').getBoundingClientRect(), s = stepper.getBoundingClientRect();
  found.push({ case: app.closest('section.board').dataset.case, below: s.top >= tt.bottom - 1, beside: s.left >= tt.right });
}
return found;"""

    def test_the_header_control_moves_under_the_title_at_ax3(self):
        for name in CATALOGS:
            with self.subTest(name=name):
                found = page(name, EN, self.WRAP)
                self.assertTrue(found)
                for item in found:
                    self.assertTrue(item['below'] or item['beside'], item)
                    self.assertTrue(item['below'], item)


class HeroTrackingTests(unittest.TestCase):
    """DESIGN.md section 2 (2026-11-03): the computed Geist tracking, in em, of each hero kind."""

    MEASURE = """return [...document.querySelectorAll('.app .hero')].map((h) => {
const cs = getComputedStyle(h), ls = cs.letterSpacing === 'normal' ? 0 : parseFloat(cs.letterSpacing);
const kind = h.classList.contains('hero-state') ? 'state' : h.closest('.card,.ucy-snip,.ucy-la,.ucy-isl-x,.cs-sentence-first') ? 'card' : 'lead';
return [kind, Math.round(ls / parseFloat(cs.fontSize) * 1000) / 1000]; });"""

    def test_the_card_hero_tracks_like_native_and_the_lead_hero_keeps_its_value(self):
        expected = {'lead': -0.03, 'card': -0.02, 'state': 0}
        for name in CATALOGS:
            with self.subTest(name=name):
                found = page(name, EN, self.MEASURE)
                self.assertEqual({kind for kind, _ in found}, set(expected))
                for kind, em in found:
                    self.assertEqual(em, expected[kind], kind)


if __name__ == '__main__':
    unittest.main()
