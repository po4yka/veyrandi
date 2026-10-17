"""Ask AI suggestions computed from the scope's own facts (compute-ask-ai-suggestions, audit AV-04)."""
import pathlib
import re
import unittest

from test_root_mockup_p1 import browser

SOURCE = pathlib.Path(__file__).resolve().parents[2] / 'docs/design/mockups/root-screens.html'
OPEN = "run(\"ST.ai.route = 'device'; AIR.sync = true; S.screen = 'analytics'; render()\"); click('ai');"
ROWS = "const rows = () => qa('.aisugs .aisug').map((b) => ({action: b.dataset.action, text: b.textContent.replace(/\\s+/g, ' ').trim(), chip: !!b.querySelector('.chip')}));"


class AiSuggestionTests(unittest.TestCase):
    def test_three_questions_come_from_the_scope_and_start_a_run(self):
        data = browser(OPEN + ROWS + """
const idle = rows();
const facts = JSON.parse(run("JSON.stringify((() => { const c = analysisComparison(), s = aieSnapshot(AIR.scope); return {change: c && c.changes[0], subs: s.subsMonth, top: aieCats(s.data.records)[0]}; })())"));
click('ai-ask:1');
const asked = {state: run('UI.aiState'), bubble: q('.aiq')?.textContent, gone: qa('.aisugs').length};
console.log(JSON.stringify({idle, facts, asked}));
""")
        rows = data['idle']
        self.assertEqual([r['action'] for r in rows], ['ai-example', 'ai-ask:1', 'ai-ask:2', 'ai-example-move'])
        self.assertEqual(rows[0]['text'], 'What did I spend in September?')
        self.assertEqual(data['facts']['change'][0], 'eating')
        self.assertIn('Eating out', rows[1]['text'])
        self.assertIn('€107.50', rows[1]['text'])
        self.assertTrue(rows[1]['text'].startswith('Why did'))
        self.assertTrue(rows[1]['chip'], 'the category is a chip in the sentence')
        self.assertIn('subscriptions', rows[2]['text'])
        self.assertIn('€%.2f' % data['facts']['subs'], rows[2]['text'].replace(',', ''))
        self.assertEqual(data['asked']['state'], 'example')
        self.assertEqual(data['asked']['bubble'], rows[1]['text'])
        self.assertEqual(data['asked']['gone'], 0, 'suggestions show on an empty conversation only')

    def test_hidden_amounts_week_scope_and_russian(self):
        data = browser(OPEN + ROWS + """
run('hiddenAmounts = true; render()');
const hidden = rows();
run("hiddenAmounts = false; AIR.scope.period = 'week'; AIR.scope = aieNorm(AIR.scope); UI.range = 'Week'; render()");
const week = rows();
console.log(JSON.stringify({hidden, week}));
""")
        for r in data['hidden']:
            self.assertNotRegex(r['text'], r'\d', r['text'])
        self.assertIn('Eating out', data['hidden'][1]['text'])
        self.assertEqual(len(data['week']), 4)
        self.assertNotIn('Why did', data['week'][1]['text'], 'no week comparison in the Week view: the largest category stands in')
        self.assertIn('my largest category (€', data['week'][1]['text'])
        ru = browser(OPEN + ROWS + "console.log(JSON.stringify(rows()));", lang='ru')
        self.assertTrue(ru[1]['text'].startswith('Почему'), ru[1]['text'])
        self.assertIn('подписки', ru[2]['text'].lower())

    def test_suggestions_sit_above_the_composer(self):
        source = SOURCE.read_text()
        self.assertRegex(source, r'\.aisugs\{[^}]*margin-top:auto', 'the group anchors to the bottom of the page, above the composer')
