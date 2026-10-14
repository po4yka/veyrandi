"""Regressions for the card-catalog findings CC-01 to CC-20 of the 2026-10-14 design audit (change fix-design-audit-card-catalogs).

Both catalogs, docs/design/mockups/difference-card.html and card-use-cases.html, are checked with the same measures. Geometry
and computed style run in headless Chrome through chrome_page; template output runs in the Node VM through mockup_runtime.cjs.
"""
import json
import pathlib
import re
import subprocess
import unittest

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
