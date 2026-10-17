"""The Thinking Orb as the AI mark and subject glyphs on the data-path lines (adopt-orb-ai-mark, audit AV-02)."""
import pathlib
import unittest

from test_root_mockup_records import AI_DEVICE, browser

SOURCE = pathlib.Path(__file__).resolve().parents[2] / 'docs/design/mockups/root-screens.html'
MARK = "const mark = (root) => { const c = root && root.querySelector('canvas[data-orb-mark]'); return c ? {state: c.dataset.orbMark, hidden: c.getAttribute('aria-hidden'), w: c.getAttribute('width')} : null; };"


class AiMarkTests(unittest.TestCase):
    def test_toolbar_and_settings_rows_carry_the_orb_mark(self):
        data = browser(AI_DEVICE + MARK + """
run("S.screen = 'analytics'; render()");
const button = q('.toolbar [data-action="ai"]');
const toolbar = {mark: mark(button), sparkle: !!button.querySelector('svg.sf'), name: button.getAttribute('aria-label'), text: button.textContent.trim()};
click('st-open');
const row = qa('[role="dialog"] .cell').find((c) => c.dataset.action === 'st-page:ai');
const settings = {mark: mark(row), sparkle: !!(row && row.querySelector('.ic svg.sf')), text: row && row.textContent};
const group = run('aitRouteGroup()');
console.log(JSON.stringify({toolbar, settings, device: {mark: /data-orb-mark="working"[^>]*aria-hidden="true" width="20"/.test(group) ? {state: 'working', hidden: 'true', w: '20'} : null, sparkle: /<span class="ic"><svg class="sf"/.test(group)}}));
""")
        self.assertEqual(data['toolbar'], {'mark': {'state': 'working', 'hidden': 'true', 'w': '20'}, 'sparkle': False, 'name': 'Ask AI', 'text': 'Ask AI'})
        self.assertEqual((data['settings']['mark'], data['settings']['sparkle']), ({'state': 'working', 'hidden': 'true', 'w': '20'}, False))
        self.assertIn('AI analysis', data['settings']['text'])
        self.assertEqual((data['device']['mark'], data['device']['sparkle']), ({'state': 'working', 'hidden': 'true', 'w': '20'}, False))

    def test_data_path_lines_carry_the_glyph_of_their_route(self):
        data = browser(AI_DEVICE + """
const is = (name) => run(`(() => { const p = document.querySelector('.rec-path svg.sf path'); return !!p && p.getAttribute('d') === SF[${JSON.stringify(name)}][5]; })()`);
click('add'); click('rec-method:text');
const device = {lock: is('lock.fill'), spark: is('sparkles')};
click('close'); click('add'); click('rec-method:voice');
const voice = {lock: is('lock.fill')};
click('close');
run("ST.ai.route = 'openai'; ST.ai.keys.openai = 'sk-1'; ST.ai.ask = false; render()");
click('add'); click('rec-method:text');
const cloud = {out: is('arrow.up.right'), spark: is('sparkles')};
console.log(JSON.stringify({device, voice, cloud}));
""")
        self.assertEqual(data, {'device': {'lock': True, 'spark': False}, 'voice': {'lock': True}, 'cloud': {'out': True, 'spark': False}})

    def test_no_sparkle_in_the_app_layer(self):
        source = SOURCE.read_text()
        self.assertNotIn("sf('sparkles')", source)
        self.assertNotIn("icon: 'sparkles'", source)
        self.assertNotIn("['sparkles', 'Ask AI']", source)
        self.assertIn('drawThinkingOrbMark', source, 'the adapter draws the one-frame mark')
