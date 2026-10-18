"""The Analysis runs link sits in the Ask AI lead, not in the conversation (move-ask-ai-runs-link, audit AV-10)."""
import json
import pathlib
import re
import unittest

from test_root_mockup_p1 import AI_PRE, EV_PRE, browser

SOURCE = pathlib.Path(__file__).resolve().parents[2] / 'docs/design/mockups/root-screens.html'
LINK = "const link = () => q('.lead .ai-runs');"


class AiRunsLinkTests(unittest.TestCase):
    def test_no_link_before_the_first_run(self):
        data = browser(EV_PRE + LINK + """
aiGo('device');
console.log(JSON.stringify({link: !!link(), anywhere: qa('[data-action="ax-history"]').length}));
""")
        self.assertFalse(data['link'])
        self.assertEqual(data['anywhere'], 0)

    def test_after_a_run_the_lead_holds_the_link_and_the_conversation_holds_no_row(self):
        data = browser(EV_PRE + LINK + """
answer();
const l = link(), lead = q('.lead').innerHTML, html = q('.ai-page').innerHTML;
console.log(JSON.stringify({
  tag: l && l.tagName, type: l && l.getAttribute('type'), action: l && l.dataset.action,
  text: l && l.textContent.replace(/\\s+/g, ' ').trim(), count: qa('[data-action="ax-history"]').length,
  inLead: lead.includes('data-action="ax-history"'), afterRoute: lead.indexOf('class="ai-route"') > 0 && lead.indexOf('class="ai-route"') < lead.indexOf('class="ai-runs"'),
  inPage: html.includes('ax-history'), pageRow: qa('.ai-page .cell').length,
}));
""")
        self.assertEqual(data['tag'], 'BUTTON')
        self.assertEqual(data['type'], 'button')
        self.assertEqual(data['action'], 'ax-history')
        self.assertEqual(data['text'], 'Analysis runs · 1')
        self.assertEqual(data['count'], 1, 'one entry point to the runs page on the Ask AI page')
        self.assertTrue(data['inLead'])
        self.assertTrue(data['afterRoute'], 'the link follows the route line')
        self.assertFalse(data['inPage'], 'no runs row between the conversation and the composer')
        self.assertEqual(data['pageRow'], 0)

    def test_the_link_opens_the_runs_page_and_the_count_follows_a_second_run(self):
        data = browser(EV_PRE + LINK + """
answer();
const first = link().textContent.replace(/\\s+/g, ' ').trim();
click('ax-history');
const sheet = dialog(), runRows = qa('[role="dialog"] [data-action^="ax-run:"]').length;
run('UI.sheet = null; render()');
aiAsk('Why this category?');
console.log(JSON.stringify({first, sheet, runRows, second: link().textContent.replace(/\\s+/g, ' ').trim(), count: run('AX.runs.length')}));
""")
        self.assertIn('Analysis runs', data['sheet'])
        self.assertEqual(data['runRows'], 1)
        self.assertEqual(data['first'], 'Analysis runs · 1')
        self.assertEqual(data['count'], 2)
        self.assertEqual(data['second'], 'Analysis runs · 2')

    def test_the_link_stays_in_the_lead_when_the_route_is_off(self):
        data = browser(EV_PRE + LINK + """
answer();
run("ST.ai.route = 'off'; render()");
console.log(JSON.stringify({off: !!link(), inLead: q('.lead').innerHTML.includes('class="ai-runs"')}));
""")
        self.assertTrue(data['off'], 'runs stay reachable when the route is Off: they are stored on this iPhone')
        self.assertTrue(data['inLead'])

    def test_russian(self):
        data = browser(EV_PRE + LINK + "answer(); console.log(JSON.stringify({text: link().textContent.replace(/\\s+/g, ' ').trim()}));", lang='ru')
        self.assertEqual(data['text'], 'Запуски анализа · 1')

    def test_the_link_is_a_44_point_tertiary_text_link_and_settings_keeps_its_row(self):
        source = SOURCE.read_text()
        self.assertRegex(source, r'\.lead>button\.ai-runs\{[^}]*min-height:44px', 'the link is 44 pt tall')
        rule = re.search(r'\.lead>button\.ai-runs\{[^}]*\}', source).group(0)
        self.assertIn('background:none', rule, 'a tertiary text link has no fill')
        self.assertIn("stCell('Analysis runs', { value: '0'", source, 'the Settings AI page keeps its Analysis runs row')
        self.assertIn("'st-runs'", source)
        self.assertIn('AV-10', source)


if __name__ == '__main__':
    unittest.main()
