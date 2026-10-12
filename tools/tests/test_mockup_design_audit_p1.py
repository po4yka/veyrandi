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


if __name__ == '__main__':
    unittest.main()
