"""The provenance footer of an Ask AI answer (add-ask-ai-provenance, audit AV-05). Markup only; the once-drawn check is a CSS animation."""
import unittest

from test_root_mockup_p1 import EV_PRE, browser

OPEN = "run(\"ST.ai.route = 'device'; AIR.sync = true; S.screen = 'analytics'; render()\"); click('ai'); click('ai-example');"
GRAB = "const prov = () => { const p = q('.aians .aie-prov'); return p ? {text: p.textContent.replace(/\\s+/g, ' ').trim(), check: !!p.querySelector('.rec-check path'), draw: p.getAttribute('class').includes('draw'), role: p.getAttribute('role')} : null; };"


class AiProvenanceTests(unittest.TestCase):
    def test_render_preserves_answer_data_and_keeps_later_presentations_static(self):
        data = browser(EV_PRE + "answer();" + GRAB + """
const before = res(), retained = JSON.parse(run('JSON.stringify(AX.runs[0].result)'));
run('hiddenAmounts = true; render()'); const hidden = prov();
run("S.lang = 'ru'; render()"); const russian = prov();
run("hiddenAmounts = false; S.lang = 'en'; render()"); const again = prov();
console.log(JSON.stringify({before, retained, after: res(), hidden, russian, again,
  history: JSON.parse(run('JSON.stringify(AX.runs[0].result)'))}));
""")
        self.assertEqual(data['before'], data['retained'])
        self.assertEqual(data['after'], data['retained'])
        self.assertEqual(data['history'], data['retained'])
        for state in ('hidden', 'russian', 'again'):
            self.assertFalse(data[state]['draw'], state)

    def test_the_answer_names_its_check_route_and_count_once(self):
        data = browser(OPEN + GRAB + """
const first = prov();
run('render()');
const again = prov();
const order = (() => { const h = q('.aians').innerHTML; return [h.indexOf('aie-claim'), h.indexOf('aie-prov'), h.indexOf('aie-cov')]; })();
run("hiddenAmounts = true; render()");
const hidden = prov();
console.log(JSON.stringify({first, again, order, hidden}));
""")
        self.assertEqual(data['first']['text'], 'Checked against 23 records · On this iPhone')
        self.assertEqual((data['first']['check'], data['first']['draw'], data['first']['role']), (True, True, 'status'))
        self.assertFalse(data['again']['draw'], 'the check draws once; a later render shows it static')
        self.assertLess(data['order'][0], data['order'][1])
        self.assertLess(data['order'][1], data['order'][2], 'the footer sits after the claims and before Details')
        self.assertEqual(data['hidden']['text'], 'Checked against 23 records · On this iPhone')

    def test_corrected_cloud_empty_and_russian(self):
        data = browser(EV_PRE + """
panel('p1:aie-model-corrected'); answer();
""" + GRAB + """
const corrected = prov();
run("AIR.model = 'matches'"); answer('openai');
const cloud = prov();
run("AIR.scope.period = 'prev'; AIR.scope = aieNorm(AIR.scope)"); answer();
const empty = {prov: prov(), text: q('.aians').textContent};
console.log(JSON.stringify({corrected, cloud, empty}));
""")
        self.assertEqual(data['corrected']['text'], 'Checked and corrected against 23 records · On this iPhone')
        self.assertEqual(data['cloud']['text'], 'Checked against 23 records · OpenAI')
        self.assertIsNone(data['empty']['prov'], 'no claim, no check')
        self.assertIn('No recorded expense', data['empty']['text'])
        ru = browser(OPEN + GRAB + "console.log(JSON.stringify(prov()));", lang='ru')
        self.assertEqual(ru['text'], 'Сверено с вашими операциями (23 операции) · На этом iPhone')
