"""Route facts on the AI analysis page and the Apply motion of the change preview (refine-ai-settings-and-preview, audit AV-13, AV-14)."""
import unittest

from test_root_mockup_p1 import browser

ROWS = "const routes = () => Object.fromEntries(qa('[role=\"dialog\"] [role=\"radiogroup\"] .cell').map((c) => [c.dataset.action.replace('st-ai:', ''), {sub: c.querySelector('.k small')?.textContent, orb: !!c.querySelector('canvas[data-thinking-orb=\"breathing\"]')}]));"


class AiSettingsPreviewTests(unittest.TestCase):
    def test_route_rows_show_recipient_payer_and_device_readiness(self):
        data = browser(ROWS + """
run("ST.aiDevice = 'ready'"); click('st-open'); click('st-page:ai');
const ready = routes();
run("ST.aiDevice = 'downloading'; render()");
const downloading = routes();
console.log(JSON.stringify({ready, downloading}));
""")
        self.assertEqual(data['ready']['openai']['sub'], 'Recipient: OpenAI · Paid by: your API account')
        self.assertEqual(data['ready']['chatgpt']['sub'], 'Recipient: OpenAI · Paid by: your ChatGPT plan')
        self.assertEqual(data['ready']['anthropic']['sub'], 'Recipient: Anthropic · Paid by: your API account')
        self.assertEqual(data['ready']['openrouter']['sub'], 'Recipient: OpenRouter · Paid by: your OpenRouter account')
        self.assertTrue(data['ready']['device']['orb'])
        self.assertFalse(data['ready']['off']['orb'])
        self.assertFalse(data['downloading']['device']['orb'])
        self.assertIn('download', data['downloading']['device']['sub'].lower())

    def test_preview_shows_both_chips_and_apply_draws_the_check_once(self):
        data = browser("""
run("ST.ai.route = 'device'; AIR.sync = true; S.screen = 'analytics'; render()"); click('ai'); click('ai-example-move');
const chips = qa('[role="dialog"] .an-pv-sent .chip').length;
const beforeTotals = qa('[role="dialog"] .an-pv-pn').map((b) => b.textContent);
click('an-ai-apply');
const saved = q('[role="dialog"] .an-pv-res');
const applied = {text: saved?.textContent.trim(), check: !!saved?.querySelector('.rec-check path'), draw: (saved?.getAttribute('class') || '').includes('draw'), rolled: run("(() => { const el = document.querySelector('[role=\\"dialog\\"] .an-pv-pn'), is = el.textContent, was = is.replace(/\\\\d/g, '0'); moRollText(el, was, is); const n = el.querySelectorAll('.ch').length; el.textContent = is; S.motion = 'reduced'; moRollText(el, was, is); const still = el.querySelectorAll('.dg').length; S.motion = 'full'; return {n, still}; })()"), totals: qa('[role="dialog"] .an-pv-pn').map((b) => b.textContent)};
run('render()');
const again = {draw: (q('[role="dialog"] .an-pv-res')?.getAttribute('class') || '').includes('draw'), check: !!q('[role="dialog"] .an-pv-res .rec-check path')};
console.log(JSON.stringify({chips, beforeTotals, applied, again}));
""")
        self.assertEqual(data['chips'], 2, 'the source and the target category are chips')
        self.assertEqual(data['applied']['text'], 'Saved')
        self.assertTrue(data['applied']['check'])
        self.assertTrue(data['applied']['draw'])
        self.assertGreater(data['applied']['rolled']['n'], 0, 'the changed digits of a total are marked for the roll')
        self.assertEqual(data['applied']['rolled']['still'], 0, 'Reduce Motion keeps the figure static')
        self.assertEqual(data['beforeTotals'], data['applied']['totals'], 'Apply confirms the projected totals, so nothing rolls in this package')
        self.assertEqual(data['again'], {'draw': False, 'check': True}, 'the check draws once')
