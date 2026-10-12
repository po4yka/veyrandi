"""Regressions for the P2 card-catalog findings (K1–K4) of the 2026-10-12 mockup design audit."""
import pathlib
import re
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

    def test_ink_remains_a_proposal_in_the_panel_and_on_its_boards(self):
        # DESIGN.md: "the Ink variant remains a proposal"; §9 (2026-10-08) only says that decision did not accept it.
        for name in CATALOGS:
            with self.subTest(name=name):
                data = page(name, DEFAULT, self.MEASURE)
                self.assertTrue(data['ink'])
                for button in data['ink']:
                    self.assertIn('prop', button['cls'].split(), button)
                    self.assertNotIn('not accepted', button['after'], button)
                for board in data['inkBoards']:
                    self.assertIn('Proposal', board['tags'], board)
                    self.assertNotIn('Not accepted', board['tags'], board)
                self.assertIn('Ink lead remains a proposal', data['notes'])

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
                flat = page(name, DEFAULT + '&chips=flat', self.MEASURE)['notAccepted']
                self.assertGreater(sticker, 0)
                self.assertEqual(flat, sticker)


class SystemSurfacePrivacyTests(unittest.TestCase):
    """DESIGN.md §12 and §16, widgets.handoff.md (2026-10-12): a Live Activity and a notification are generic by default.
    Names and amounts need the Settings permission; hidden mode is generic. A board that shows them says Permitted.
    DESIGN.md §4 (2026-10-06): a hidden sentence shows no chip."""

    MEASURE = TAGS + """
const out = {};
for (const b of document.querySelectorAll('#g-live section.board, #g-notification section.board')) {
  const app = b.querySelector('.app');
  const aria = [...app.querySelectorAll('[aria-label]')].map((x) => x.getAttribute('aria-label')).join(' | ');
  out[b.dataset.case] = { shown: app.innerText + ' | ' + aria, tags: tags(b) };
}
const hk = document.querySelector('[data-case="hk-count-hidden"]');
out.cur = Object.fromEntries(['la-lock', 'la-permitted', 'la-expanded'].map((id) => [id, getComputedStyle(document.querySelector(`[data-case="${id}"] .hero .cur`)).color]));
out['hk-count-hidden'] = { chips: hk.querySelectorAll('.app p.sent .chip').length, sentence: hk.querySelector('.app p.sent').textContent };
return out;"""
    NAMES = re.compile(r'Lisbon|Лиссабон|Anna|Анна|Main card|Основная карта|Groceries|Продукты|Rent|аренды')
    AMOUNT = re.compile("[€₾$][\\u00a0\\u202f ]?\\d|\\d[\\d.,\\u00a0\\u202f]*[\\u00a0\\u202f ]?[€₾$]")

    def boards(self, lang):
        return page('card-use-cases.html', f'mode=light&pal=harbor&lang={lang}', self.MEASURE)

    def test_live_activity_defaults_to_the_generic_projection(self):
        for lang, title in (('en', 'Trip'), ('ru', 'Поездка')):
            data = self.boards(lang)
            for case in ('la-lock', 'la-minimal', 'la-compact', 'la-hidden', 'la-ru'):
                with self.subTest(lang=lang, case=case):
                    shown = data[case]['shown']
                    self.assertIn('Поездка' if case == 'la-ru' else title, shown)
                    self.assertIsNone(self.NAMES.search(shown), shown)
                    self.assertIsNone(self.AMOUNT.search(shown), shown)
                    self.assertNotIn('Permitted', data[case]['tags'])
            self.assertIn('Amounts are hidden' if lang == 'en' else 'Суммы скрыты', data['la-hidden']['shown'])

    def test_every_system_board_with_a_name_or_an_amount_says_permitted(self):
        for lang in ('en', 'ru'):
            data = self.boards(lang)
            permitted = 0
            for case, board in data.items():
                if not case.startswith(('la-', 'nt-')) or case == 'nt-inbox':
                    continue
                with self.subTest(lang=lang, case=case):
                    reveals = bool(self.NAMES.search(board['shown']) or self.AMOUNT.search(board['shown']))
                    self.assertEqual('Permitted' in board['tags'], reveals, board)
                    permitted += reveals
            self.assertGreaterEqual(permitted, 8)
            self.assertIn('la-permitted', data)
            self.assertNotIn('Permitted', data['nt-default']['tags'])

    def test_live_activity_currency_uses_the_dark_caption_token_on_the_dark_material(self):
        cur = self.boards('en')['cur']
        self.assertEqual(cur, {k: 'rgba(235, 235, 245, 0.6)' for k in ('la-lock', 'la-permitted', 'la-expanded')})

    def test_hidden_count_sentence_shows_no_chip(self):
        for lang, date in (('en', '1 Oct'), ('ru', '1 окт')):
            with self.subTest(lang=lang):
                board = self.boards(lang)['hk-count-hidden']
                self.assertEqual(board['chips'], 0)
                self.assertIn(date, board['sentence'])


class StoryPageClaimTests(unittest.TestCase):
    """The card-use-cases catalog has no story page group, so neither it nor the catalog row claims one.
    The month review story page (DESIGN.md §7) is in the root mockup."""

    MEASURE = """const notes = document.getElementById('notes');
return { groups: [...document.querySelectorAll('#stage > section.group')].map((g) => g.id), notes: notes.textContent,
  links: [...notes.querySelectorAll('a')].filter((a) => /story/i.test(a.textContent)).map((a) => a.getAttribute('href')) };"""

    def test_catalog_row_and_notes_claim_no_story_pages_and_point_to_the_root_story_page(self):
        data = page('card-use-cases.html', DEFAULT, self.MEASURE)
        self.assertFalse([g for g in data['groups'] if 'story' in g])
        self.assertNotIn('Story pages and the AI change preview', data['notes'])
        self.assertEqual(data['links'], ['root-screens.html#screen=analytics'])
        row = next(line for line in (ROOT / 'docs/design/mockups/README.md').read_text().splitlines()
                   if line.startswith('| [Card use cases]'))
        self.assertNotIn('story pages', row)
        self.assertIn('root-screens.html', row)


class ReviewKeyTests(unittest.TestCase):
    """The catalogs use the review keys of the root mockup: chips for the chip style and lead=paper|ink for the lead sheet,
    with mode=light|dark only. The old keys sticker= and mode=ink have no alias (pre-release policy)."""

    MEASURE = """const s = JSON.parse(JSON.stringify(S));
const ink = !!document.querySelector('#stage .app.ink');
const actions = [...document.querySelectorAll('#panel button[data-action]')].map((b) => b.dataset.action.split(':')[0]);
writeHash();
return { chips: s.chips, lead: s.lead, dark: s.dark, sticker: s.sticker, ink, hash: location.hash, actions: [...new Set(actions)] };"""

    def test_new_keys_select_the_chip_style_and_the_ink_lead_and_round_trip(self):
        for name in CATALOGS:
            with self.subTest(name=name):
                data = page(name, 'mode=light&lead=ink&chips=tile&card=page&lang=ru&width=440&pal=verdant', self.MEASURE)
                self.assertEqual((data['chips'], data['lead'], data['dark'], data['ink']), ('tile', 'ink', False, True))
                self.assertNotIn('sticker', data)
                self.assertEqual(data['hash'], '#mode=light&lead=ink&chips=tile&card=page&lang=ru&width=440&pal=verdant')
                self.assertTrue({'mode', 'lead', 'chips'} <= set(data['actions']), data['actions'])
                self.assertNotIn('sticker', data['actions'])

    def test_old_keys_have_no_alias(self):
        for name in CATALOGS:
            with self.subTest(name=name):
                data = page(name, 'mode=ink&sticker=tile', self.MEASURE)
                self.assertEqual((data['chips'], data['lead'], data['dark'], data['ink']), ('sticker', 'paper', False, False))
                self.assertTrue(data['hash'].startswith('#mode=light&lead=paper&chips=sticker&'), data['hash'])

    def test_documentation_and_index_name_the_new_keys(self):
        readme = (ROOT / 'docs/design/README.md').read_text()
        self.assertIn('| `mode` | `light`, `dark` |', readme)
        self.assertNotIn('also accept `ink`', readme)
        self.assertIn('`chips`, `lead`, `card`, and\n`width` on the card catalogs', readme)
        index = (ROOT / 'docs/design/index.html').read_text()
        self.assertIn("keys: 'chips=sticker' }, b: { label: 'Tile, the proposal', keys: 'chips=tile' }", index)
        self.assertNotIn("keys: 'sticker=", index)


if __name__ == '__main__':
    unittest.main()
