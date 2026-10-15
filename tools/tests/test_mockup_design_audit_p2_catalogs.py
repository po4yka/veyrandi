"""Regressions for the P2 card-catalog findings (K1–K4) of the 2026-10-12 mockup design audit, and the generated color
tokens of the rebuild-color-system change (2026-10-13)."""
import json
import pathlib
import re
import subprocess
import unittest

from test_mockup_design_audit_p1 import chrome_page

ROOT = pathlib.Path(__file__).resolve().parents[2]
CATALOGS = ['difference-card.html', 'card-use-cases.html']
TOKENS = json.loads((ROOT / 'docs/design/color-tokens.json').read_text())
DEFAULT = f"mode=light&pal={TOKENS['defaultPalette']}&lang=en"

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
    NAMES = re.compile(r'Tbilisi|Тбилиси|Anna|Анна|Everyday|Groceries|Продукты|Rent|аренды|Transport|Транспорт')
    AMOUNT = re.compile("[€₾$][\\u00a0\\u202f ]?\\d|\\d[\\d.,\\u00a0\\u202f]*[\\u00a0\\u202f ]?[€₾$]")

    def boards(self, lang):
        return page('card-use-cases.html', f"mode=light&pal={TOKENS['defaultPalette']}&lang={lang}", self.MEASURE)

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
        system = TOKENS['system']
        r, g, b = (int(system['labelBase']['dark'][i:i + 2], 16) for i in (1, 3, 5))
        dark_cap = f"rgba({r}, {g}, {b}, {system['capAlpha']['dark']:g})"
        cur = self.boards('en')['cur']
        self.assertEqual(cur, {k: dark_cap for k in ('la-lock', 'la-permitted', 'la-expanded')})

    def test_hidden_count_sentence_shows_no_chip(self):
        for lang, date in (('en', '28\u00a0Sep'), ('ru', '28\u00a0сен')):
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
                data = page(name, 'mode=light&lead=ink&chips=tile&card=page&lang=ru&width=440&pal=sage', self.MEASURE)
                self.assertEqual((data['chips'], data['lead'], data['dark'], data['ink']), ('tile', 'ink', False, True))
                self.assertNotIn('sticker', data)
                self.assertEqual(data['hash'], '#mode=light&lead=ink&chips=tile&card=page&lang=ru&width=440&pal=sage')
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
        self.assertIn('`chips`, `lead`, `card`, `width`, and `show` (`all` or `decided`) on the card catalogs', ' '.join(readme.split()))
        index = (ROOT / 'docs/design/index.html').read_text()
        self.assertIn("keys: 'chips=sticker' }, b: { label: 'Tile, the proposal', keys: 'chips=tile' }", index)
        self.assertNotIn("keys: 'sticker=", index)


def runtime(name, body):
    """Run the catalog script in tools/tests/mockup_runtime.cjs; the body logs one JSON value."""
    script = ("const {loadMockup}=require('./tools/tests/mockup_runtime.cjs');"
              f"const page=loadMockup('docs/design/mockups/{name}');" + body)
    result = subprocess.run(['node', '-e', script], cwd=ROOT, text=True, capture_output=True, check=True)
    return json.loads(result.stdout)


def values(mode):
    """The tokens that the Ink checks read, in one mode of the token source, for each palette."""
    return {pid: {'tint': pal['tint'][mode], 'onTint': pal['onTint'][mode], 'pos': TOKENS['status']['pos'][mode],
                  'onIdentity': TOKENS['onIdentity'][mode], 'housing': TOKENS['categories']['housing'][mode]}
            for pid, pal in TOKENS['palettes'].items()}


class ColorTokenTests(unittest.TestCase):
    """rebuild-color-system (design.md D3, D8; tasks 8.1-8.5): the catalogs take their tokens and palettes from the generated
    region of docs/design/color-tokens.json. A removed or unknown palette selects the default palette and rewrites the address.
    The Ink card and the Ink lead take the dark values; the cards on the page under an Ink lead keep the light values."""

    INK = """
const v = (el, name) => getComputedStyle(el).getPropertyValue(name).trim().toUpperCase();
const pick = (el) => el ? { tint: v(el, '--tint'), onTint: v(el, '--on-tint'), pos: v(el, '--pos'), onIdentity: v(el, '--on-identity'), housing: v(el, '--c-housing') } : null;
const leads = [...document.querySelectorAll('#stage .app.ink .lead:not(.cs-inkcard)')];
return {
  inkcard: pick(document.querySelector('#stage .app .lead.cs-inkcard')),
  inkLead: pick(leads.find((l) => !l.closest('.pagebg'))),
  pageCard: pick(leads.find((l) => l.closest('.pagebg'))),
};"""

    def test_palettes_follow_the_token_source(self):
        expected = [[pid, pal['name'], pal['tint']['light']] for pid, pal in TOKENS['palettes'].items()]
        for name in CATALOGS:
            with self.subTest(name=name):
                data = runtime(name, "console.log(JSON.stringify({pals: page.run('PALS'), pal: page.run('S.pal')}));")
                self.assertEqual(data, {'pals': expected, 'pal': TOKENS['defaultPalette']})

    def test_a_removed_or_unknown_palette_selects_the_default_and_rewrites_the_address(self):
        default = TOKENS['defaultPalette']
        for name in CATALOGS:
            for old in ('harbor', 'copper', 'unknown'):
                with self.subTest(name=name, pal=old):
                    data = runtime(name, f"page.location.hash = '#mode=dark&pal={old}&lang=ru'; page.run('S.pal = \"graphite\"; readHash()');"
                                   "console.log(JSON.stringify({pal: page.run('S.pal'), hash: page.location.hash}));")
                    self.assertEqual(data, {'pal': default, 'hash': f'#mode=dark&pal={default}&lang=ru'})

    def test_a_token_palette_keeps_the_address(self):
        for name in CATALOGS:
            for pid in TOKENS['palettes']:
                with self.subTest(name=name, pal=pid):
                    data = runtime(name, f"page.location.hash = '#mode=light&pal={pid}'; page.run('readHash()');"
                                   "console.log(JSON.stringify({pal: page.run('S.pal'), hash: page.location.hash}));")
                    self.assertEqual(data, {'pal': pid, 'hash': f'#mode=light&pal={pid}'})

    def test_the_generated_region_is_current_and_the_removed_tokens_are_gone(self):
        removed = re.compile(r'--tint-text|--tint-lead|(?<![\w-])--deep\b|--cv-ink|86%,\s*#000|\b(?:harbor|lagoon|verdant|twilight|copper)\b')
        for name in CATALOGS:
            with self.subTest(name=name):
                path = f'docs/design/mockups/{name}'
                check = subprocess.run(['python3', 'tools/color_tokens.py', '--check', '--target', path], cwd=ROOT,
                                       capture_output=True, text=True)
                self.assertEqual(check.returncode, 0, check.stdout + check.stderr)
                # the dated notes name the removed tokens in code spans; the styles and the script must not use them
                self.assertEqual(removed.findall(re.sub(r'<code>[^<]*</code>', '', (ROOT / path).read_text())), [])

    def test_the_contrast_gate_passes(self):
        for name in CATALOGS:
            with self.subTest(name=name):
                gate = subprocess.run(['python3', '.agents/skills/ios-html-mockup/scripts/token-matrix.py', f'docs/design/mockups/{name}',
                                       '--gate', '--fail-only'], cwd=ROOT, capture_output=True, text=True)
                self.assertEqual(gate.returncode, 0, gate.stdout[-2000:] + gate.stderr)
                self.assertIn('Gate: 0 failure(s)', gate.stdout)

    def test_ink_card_and_ink_lead_take_the_dark_values_and_page_cards_keep_the_light_values(self):
        dark, light = values('dark'), values('light')
        for name in CATALOGS:
            for pid in ('slate', 'graphite'):
                with self.subTest(name=name, pal=pid):
                    data = page(name, f'mode=light&lead=ink&pal={pid}&lang=en', self.INK)
                    # the use-case boards show the Ink card only when the panel selects it as the card style
                    inkcard = data['inkcard'] or page(name, f'mode=light&lead=paper&card=inkcard&pal={pid}&lang=en', self.INK)['inkcard']
                    self.assertEqual(inkcard, dark[pid])
                    self.assertEqual(data['inkLead'], dark[pid])
                    self.assertEqual(data['pageCard'], light[pid])

    CUES = """
const found = [];
for (const el of document.querySelectorAll('#stage .app *')) {
  const probe = document.createElement('span'); probe.style.color = 'var(--tint)'; el.appendChild(probe);
  const tint = getComputedStyle(probe).color; probe.remove();
  const cs = getComputedStyle(el);
  const text = [...el.childNodes].some((n) => n.nodeType === 3 && n.textContent.trim());
  if (!text || cs.color !== tint) continue;
  const shape = (x) => x && !/rgba\\(0, 0, 0, 0\\)|transparent/.test(getComputedStyle(x).backgroundColor);
  found.push({ text: el.textContent.trim().slice(0, 40), button: !!el.closest('button'), shape: shape(el) || shape(el.closest('button')),
    underline: cs.textDecorationLine.includes('underline'), chevron: !!el.querySelector('svg') });
}
return found;"""

    def test_tint_text_keeps_a_non_color_cue(self):
        # design.md D9: interactive text in the tint keeps a button shape, an underline for an inline link, or a chevron.
        for name in CATALOGS:
            for fragment in ('mode=light&pal=slate', 'mode=dark&pal=graphite', 'mode=light&lead=ink&pal=graphite'):
                with self.subTest(name=name, fragment=fragment):
                    found = page(name, fragment + '&lang=en', self.CUES)
                    self.assertTrue(found)
                    for item in found:
                        self.assertTrue(item['button'], item)
                        self.assertTrue(item['shape'] or item['underline'] or item['chevron'], item)

if __name__ == '__main__':
    unittest.main()
