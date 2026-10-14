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
const strip = (s) => dec(s.replace(/<svg[\\s\\S]*?<\\/svg>/g, '').replace(/<\\/?(?:span|b|i|strong|small|em)\\b[^>]*>/g, '').replace(/<[^>]+>/g, ' ').replace(/\\s+/g, ' ').trim()).replace(/[\\u00A0\\u202F]/g, ' ');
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
                            before = board['text'][max(0, found.start() - 2):found.start()]
                            if re.search(r'(earned|получили) $', board['text'][:found.start()]):
                                continue  # the Income of the zero board equals the Expense
                            with self.subTest(name=name, lang=lang, case=case, figure=figure):
                                self.assertRegex(before, r'≈[ +−]$', board['text'][max(0, found.start() - 40):found.end()])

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
        self.assertIn('Планирование Личное Сен 2026', planning)
        self.assertIn('Остаток · Лимит расходов · Оценка Равномерный темп 320,00 €', planning)
        self.assertIn('Перерасход — Транспорт: 66,22 €.', planning)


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
  caption: app.querySelector('.cap').textContent.replace(/\\u00A0/g, ' '),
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


if __name__ == '__main__':
    unittest.main()
