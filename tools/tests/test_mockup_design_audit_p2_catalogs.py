"""Regressions for the P2 card-catalog findings (K1–K4) of the 2026-10-12 mockup design audit."""
import pathlib
import unittest

from test_mockup_design_audit_p1 import chrome_page

ROOT = pathlib.Path(__file__).resolve().parents[2]
CATALOGS = ['difference-card.html', 'card-use-cases.html']
DEFAULT = 'mode=light&pal=harbor&lang=en'

TAGS = "const tags = (b) => [...b.querySelectorAll('h3 .tag')].map((t) => t.textContent);"
_PAGES = {}


def page(name, fragment, measure):
    """chrome_page with one headless run for each file, fragment, and measure in this module."""
    key = (name, fragment, measure)
    if key not in _PAGES:
        _PAGES[key] = chrome_page(name, fragment, measure)
    return _PAGES[key]


class CurrentDecisionStateTests(unittest.TestCase):
    """DESIGN.md §9 (owner decision 2026-10-08): stickers are the default, Paper is the default lead; no new chip kinds,
    several chips, or Ink surfaces. Both catalogs state this decision and tag the forms that it does not accept."""

    MEASURE = TAGS + """
const notes = document.getElementById('notes');
const button = (re) => [...document.querySelectorAll('#panel button')].filter((b) => re.test(b.textContent))
  .map((b) => ({ text: b.textContent, cls: b.className, after: getComputedStyle(b, '::after').content }));
const boards = (sel) => [...document.querySelectorAll(sel)].map((b) => ({ id: b.dataset.case, tags: tags(b) }));
return {
  heads: [...notes.querySelectorAll('h2')].map((h) => h.textContent),
  notes: notes.textContent,
  ink: button(/Ink/),
  several: boards('#g-sticker-several section.board'),
  inkBoards: [...document.querySelectorAll('#stage section.board')].filter((b) => b.querySelector('.app .cs-inkcard')).map((b) => ({ id: b.dataset.case, tags: tags(b) })),
  kinds: boards('#g-sticker-kinds section.board'),
  notAccepted: document.querySelectorAll('#stage .tag.no').length,
};"""

    def test_notes_state_the_decision_of_2026_10_08_and_the_token_changes_of_2026_10_12(self):
        for name in CATALOGS:
            with self.subTest(name=name):
                data = page(name, DEFAULT, self.MEASURE)
                section = [h for h in data['heads'] if '2026-10-08' in h]
                self.assertTrue(section, data['heads'])
                notes = data['notes']
                for phrase in ('Restrained stickers are the default', 'Paper is the default lead', 'not accept new chip kinds',
                               'several chips', 'Ink surfaces', 'caption token', 'olive'):
                    self.assertIn(phrase, notes)
                for stale in ('remain proposals; the default is the flat chip', 'needs an owner decision', 'need an owner decision'):
                    self.assertNotIn(stale, notes)

    def test_ink_is_not_accepted_in_the_panel_and_on_its_boards(self):
        for name in CATALOGS:
            with self.subTest(name=name):
                data = page(name, DEFAULT, self.MEASURE)
                self.assertTrue(data['ink'])
                for button in data['ink']:
                    self.assertNotIn('prop', button['cls'].split(), button)
                    self.assertIn('not accepted', button['after'], button)
                for board in data['inkBoards']:
                    self.assertIn('Not accepted', board['tags'], board)
                    self.assertNotIn('Proposal', board['tags'], board)

    def test_several_chips_and_new_chip_kinds_are_tagged_not_accepted_in_the_difference_card(self):
        data = page("difference-card.html", DEFAULT, self.MEASURE)
        self.assertEqual(len(data['several']), 9)
        for board in data['several']:
            self.assertEqual(board['tags'], ['Not accepted'], board)
        tags = {b['id']: b['tags'] for b in data['kinds']}
        for accepted in ('stk-kind-category', 'stk-kind-account', 'stk-kind-trip'):
            self.assertNotIn('Not accepted', tags[accepted], accepted)
        for kind in ('merchant', 'person', 'date', 'count', 'count-group', 'status', 'rate', 'app', 'space'):
            self.assertEqual(tags[f'stk-kind-{kind}'], ['Not accepted'], kind)
        self.assertEqual(len(data['inkBoards']), 1)

    def test_the_flat_chip_style_does_not_change_which_boards_are_not_accepted(self):
        for name in CATALOGS:
            with self.subTest(name=name):
                sticker = page(name, DEFAULT, self.MEASURE)['notAccepted']
                flat = page(name, DEFAULT + '&sticker=flat', self.MEASURE)['notAccepted']
                self.assertGreater(sticker, 0)
                self.assertEqual(flat, sticker)


if __name__ == '__main__':
    unittest.main()
