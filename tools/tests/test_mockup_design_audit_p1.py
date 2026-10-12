"""Regressions for the P1 findings of the 2026-10-12 mockup design audit."""
import unittest

from test_root_mockup_p1 import browser
from test_root_mockup_signature import chrome_cases


class OneSpaceUntilSpacesPersistTests(unittest.TestCase):
    """DESIGN.md §3 (2026-10-08): the menu lists the active space and Settings; no switching, New space, or Join."""

    def test_default_app_layer_has_one_space_and_no_create_or_join(self):
        data = browser("""
click('space');
const menu = qa('[role^="menuitem"]').map((x) => x.textContent.trim());
const menuActions = qa('[role^="menuitem"]').map((x) => x.dataset.action);
click('st-open');
const settings = dialog();
const settingsActions = qa('[role="dialog"] [data-action]').map((x) => x.dataset.action);
const hash = page.location.hash;
console.log(JSON.stringify({menu, menuActions, settings, settingsActions, hash}));
""")
        self.assertEqual(data['menu'], ['Personal', 'Settings'])
        self.assertEqual(data['menuActions'], ['st-switch:personal', 'st-open'])
        for text in ('Home', 'New space', 'Join with an invitation'):
            self.assertNotIn(text, data['settings'])
        for action in ('st-new', 'st-join', 'st-switch:home'):
            self.assertNotIn(action, data['settingsActions'])
        self.assertNotIn('spaces=', data['hash'])

    def test_private_members_page_offers_no_new_shared_space(self):
        data = browser("""
click('space'); click('st-open'); click('st-page:members');
console.log(JSON.stringify({text: dialog(), actions: qa('[role="dialog"] [data-action]').map((x) => x.dataset.action)}));
""")
        self.assertNotIn('New shared space', data['text'])
        self.assertNotIn('st-new', data['actions'])

    def test_create_and_join_handlers_do_nothing_while_spaces_do_not_persist(self):
        data = browser("""
run("ACTION_HANDLERS['st-new'](); ACTION_HANDLERS['st-join']()");
console.log(JSON.stringify({sheet: run('UI.sheet ? UI.sheet.key : null'), spaces: run('ST.spaces.map((x) => x.id)')}));
""")
        self.assertIsNone(data['sheet'])
        self.assertEqual(data['spaces'], ['personal'])

    def test_review_scenario_restores_persisted_space_flows_and_its_address_key(self):
        data = browser("""
panel('spaces:persisted');
click('space');
const menu = qa('[role^="menuitem"]').map((x) => x.dataset.action);
click('st-switch:home');
const current = run('ST.space'), hash = page.location.hash;
panel('spaces:one');
const back = {space: run('ST.space'), spaces: run('ST.spaces.map((x) => x.id)'), hash: page.location.hash};
panel('spaces:persisted');
const again = run('ST.spaces.map((x) => x.id)');
console.log(JSON.stringify({menu, current, hash, back, again}));
""")
        for action in ('st-switch:personal', 'st-switch:home', 'st-new', 'st-join', 'st-open'):
            self.assertIn(action, data['menu'])
        self.assertEqual(data['current'], 'home')
        self.assertIn('spaces=persisted', data['hash'])
        self.assertEqual(data['back'], {'space': 'personal', 'spaces': ['personal'], 'hash': data['back']['hash']})
        self.assertNotIn('spaces=', data['back']['hash'])
        self.assertEqual(data['again'], ['personal', 'home'])

    def test_address_key_opens_the_persisted_scenario(self):
        data = browser("""
page.location.hash = '#screen=overview&spaces=persisted'; run('readHash(); render()');
console.log(JSON.stringify(run('ST.spaces.map((x) => x.id)')));
""")
        self.assertEqual(data, ['personal', 'home'])



class HarborCoverTests(unittest.TestCase):
    """DESIGN.md §9 (2026-10-08): Harbor adds no middle or pale colors; covers use the deep tint and neutral faces."""

    MEASURE = """const c = document.querySelector('.cvcover'); if (!c) return null;
return {bg: getComputedStyle(c).backgroundColor, art: getComputedStyle(c.querySelector('.cvart')).color, ink: getComputedStyle(c.querySelector('.cvname')).color};"""

    def test_harbor_cover_uses_the_deep_tint_with_white_text_and_artwork_in_both_appearances(self):
        cases = [(f'screen=overview&pal={pal}&mode={mode}', '', self.MEASURE)
                 for pal in ('harbor', 'lagoon') for mode in ('light', 'dark')]
        harbor_light, harbor_dark, lagoon_light, lagoon_dark = chrome_cases(cases)
        for cover in (harbor_light, harbor_dark):
            self.assertEqual(cover, {'bg': 'rgb(31, 111, 127)', 'art': 'rgb(255, 255, 255)', 'ink': 'rgb(255, 255, 255)'})
        for cover in (lagoon_light, lagoon_dark):  # the four original palettes keep their accepted middle and pale colors
            self.assertEqual(cover, {'bg': 'rgb(8, 127, 140)', 'art': 'rgb(120, 222, 199)', 'ink': 'rgb(255, 255, 255)'})



AI_PREVIEW = """
panel('aistate:recategorize'); click('an-ai-open');
const sheet = () => q('[role="dialog"]');
const state = () => ({
  stack: sheet()?.getAttribute('data-stack') || null,
  nav: [...sheet().querySelectorAll('.nav [data-action]')].map((x) => x.dataset.action),
  dock: [...sheet().querySelectorAll('.an-pv-dock [data-action]')].map((x) => [x.dataset.action, x.textContent.trim()]),
  locked: [...sheet().querySelectorAll('.an-pv-x')].map((x) => x.disabled),
  status: [...sheet().querySelectorAll('.an-pv-res')].map((x) => x.textContent.trim()),
  backdrop: q('.preview-backdrop')?.dataset.action || null,
});
"""


class AiChangePreviewTests(unittest.TestCase):
    """DESIGN.md §7: a large sheet; pinned footer with Cancel and "Apply N changes"; locked results per row; Done closes."""

    def test_preview_is_a_large_sheet_with_a_pinned_footer_and_no_nav_actions(self):
        data = browser(AI_PREVIEW + "console.log(JSON.stringify(state()));")
        self.assertEqual(data['stack'], 'settings')  # the large detent of this artifact
        self.assertEqual(data['nav'], [])
        self.assertEqual(data['dock'], [['an-ai-cancel', 'Cancel'], ['an-ai-apply', 'Apply 1 change']])
        self.assertEqual(data['locked'], [False])
        self.assertEqual(data['backdrop'], 'an-ai-cancel')

    def test_apply_locks_the_controls_shows_saved_and_done_closes_to_the_banner(self):
        data = browser(AI_PREVIEW + """
click('an-ai-apply');
const result = state(), text = sheet().textContent, category = run("recordView('market').category");
click('an-ai-done');
console.log(JSON.stringify({result, text, category, sheet: run('UI.sheet'), banner: q('.an-ai-banner')?.textContent || '', focus: focused()}));
""")
        self.assertEqual(data['result']['stack'], 'settings')
        self.assertEqual(data['result']['dock'], [['an-ai-done', 'Done']])
        self.assertEqual(data['result']['locked'], [True])
        self.assertEqual(data['result']['status'], ['Saved'])
        self.assertEqual(data['result']['backdrop'], 'an-ai-done')
        self.assertEqual(data['category'], 'travel')
        self.assertIn('Groceries', data['text'])  # the before value stays visible after the save
        self.assertIsNone(data['sheet'])
        self.assertIn('1 change applied', data['banner'])

    def test_failed_storage_shows_not_saved_with_the_reason_and_keeps_the_record(self):
        data = browser(AI_PREVIEW + """
run('REC.panel.fail = true'); click('an-ai-apply');
console.log(JSON.stringify({result: state(), category: run("recordView('market').category")}));
""")
        self.assertEqual(data['category'], 'groceries')
        self.assertEqual(len(data['result']['status']), 1)
        self.assertTrue(data['result']['status'][0].startswith('Not saved'), data['result']['status'])
        self.assertIn('keeps its category', data['result']['status'][0])
        self.assertEqual(data['result']['dock'], [['an-ai-done', 'Done']])

    def test_excluded_change_stays_visible_as_excluded_after_apply(self):
        data = browser("""
run("AN.ai = { changes: [{ id: 'market', source: 'groceries', target: 'travel', included: true }, { id: 'supermarket', source: 'groceries', target: 'eating', included: true }], result: null }; S.screen = 'analytics'; UI.page = 'ai'; UI.aiState = 'preview'; render(); anAiSheet()");
const sheet = () => q('[role="dialog"]');
const dock = () => [...sheet().querySelectorAll('.an-pv-dock [data-action]')].map((x) => x.textContent.trim());
const before = dock();
click('an-ai-toggle:supermarket'); const toggled = dock();
click('an-ai-apply');
console.log(JSON.stringify({before, toggled, status: [...sheet().querySelectorAll('.an-pv-res')].map((x) => x.textContent.trim()),
  categories: run("['market', 'supermarket'].map((id) => recordView(id).category)")}));
""")
        self.assertEqual(data['before'][1], 'Apply 2 changes')
        self.assertEqual(data['toggled'][1], 'Apply 1 change')
        self.assertEqual(data['status'], ['Saved', 'Excluded by you'])
        self.assertEqual(data['categories'], ['travel', 'groceries'])

    def test_apply_with_every_change_excluded_cancels_without_changes(self):
        data = browser(AI_PREVIEW + """
click('an-ai-toggle:market'); const label = state().dock[1][1]; click('an-ai-apply');
console.log(JSON.stringify({label, sheet: run('UI.sheet'), st: run('UI.aiState'), category: run("recordView('market').category")}));
""")
        self.assertEqual(data, {'label': 'Apply 0 changes', 'sheet': None, 'st': 'canceled', 'category': 'groceries'})

    def test_russian_footer_and_result(self):
        data = browser(AI_PREVIEW + "click('an-ai-apply'); console.log(JSON.stringify(state()));", lang='ru')
        self.assertEqual(data['dock'], [['an-ai-done', 'Готово']])
        self.assertEqual(data['status'], ['Сохранено'])



class StickerGlyphInkTests(unittest.TestCase):
    """The sentence chip sticker uses the mark ink of the other stickers: white in light, #1C1C1E in dark and on the Ink lead."""

    MEASURE = """const g = document.querySelector('.lead .chip.sticker:not(.plain) .stk .lc'); if (!g) return null;
return {glyph: getComputedStyle(g).color, tile: getComputedStyle(g.parentNode).backgroundColor};"""

    def test_overview_sentence_sticker_glyph_follows_the_mark_ink(self):
        light, dark, ink = chrome_cases([(f'screen=overview&chips=sticker&mode={mode}&lead={lead}', '', self.MEASURE)
                                         for mode, lead in (('light', 'paper'), ('dark', 'paper'), ('light', 'ink'))])
        self.assertEqual(light['glyph'], 'rgb(255, 255, 255)')
        self.assertEqual(dark['glyph'], 'rgb(28, 28, 30)')
        self.assertEqual(ink['glyph'], 'rgb(28, 28, 30)')
        self.assertEqual(dark['tile'], 'rgb(183, 138, 102)')  # dark Housing identity color under the glyph


if __name__ == '__main__':
    unittest.main()
