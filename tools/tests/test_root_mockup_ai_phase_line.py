"""The second line of the Ask AI progress row accumulates what was established (accumulate-ask-ai-phase-line, audit AV-06). Markup only; no typing, reveal, or stagger."""
import unittest

from test_root_mockup_p1 import AI_PRE, EV_PRE, browser, no_english

# one snapshot per held phase: the first line (phase text), the second line, the Draft tag, the provenance footer, and the Cancel control
SNAP = """
const snap = () => ({status: (q('.aiprog [role="status"]')?.textContent || '').replace(q('.aiprog small')?.textContent || '', ''), line: q('.aiprog small')?.textContent || '',
  draft: qa('.aiprov').length, prov: qa('.aie-prov').length, cancel: !!q('.aiprog [data-action="ait-stop"]'), state: aiSt()});
"""


class AiPhaseLineTests(unittest.TestCase):
    def test_the_line_gathers_read_sent_and_checking_on_a_cloud_route(self):
        data = browser(AI_PRE + SNAP + """
aiGo('openai', false); panel('p1:ait-pace-hold'); approve(); aiAsk(SPEND);
const rows = [snap()];
for (let i = 0; i < 3; i++) { panel('p1:ait-step'); rows.push(snap()); }
console.log(JSON.stringify(rows));
""")
        self.assertEqual([r['status'] for r in data], ['Preparing the request', 'Sending to OpenAI', 'Writing the answer', 'Checking the numbers against your records'], 'the first line stays the phase text')
        self.assertEqual([r['line'] for r in data], [
            'Read 23 records',
            'Read 23 records',
            'Read 23 records · Sent to OpenAI',
            'Read 23 records · Sent to OpenAI · Checking 2 amounts',
        ])
        self.assertTrue(all(r['cancel'] for r in data), 'Cancel stays in every phase')

    def test_the_device_route_has_no_sent_part(self):
        data = browser(AI_PRE + SNAP + """
aiGo('device', false); panel('p1:ait-pace-hold'); aiAsk(SPEND);
const rows = [snap()];
for (let i = 0; i < 2; i++) { panel('p1:ait-step'); rows.push(snap()); }
console.log(JSON.stringify(rows));
""")
        self.assertEqual([r['line'] for r in data], ['Read 23 records', 'Read 23 records', 'Read 23 records · Checking 2 amounts'])
        for row in data:
            self.assertNotIn('Sent', row['line'])

    def test_the_count_follows_the_claims_hidden_mode_and_an_empty_scope(self):
        data = browser(EV_PRE + SNAP + """
aiGo('device', false); panel('p1:ait-pace-hold'); run("AIR.scope.domains.budgets = true; AIR.scope = aieNorm(AIR.scope)");
aiAsk(SPEND); panel('p1:ait-step'); panel('p1:ait-step');
const budget = snap().line;
run('hiddenAmounts = true; render()'); const hidden = snap().line;
console.log(JSON.stringify({budget, hidden, one: [run('anAmounts(1)'), run('anAmounts(2)')]}));
""")
        self.assertEqual(data['budget'], 'Read 23 records · Checking 3 amounts', 'one more claim, one more amount')
        self.assertEqual(data['hidden'], 'Read 23 records · Checking 3 amounts', 'hidden mode keeps the counts')
        self.assertEqual(data['one'], ['1 amount', '2 amounts'])

    def test_an_empty_scope_has_nothing_to_check(self):
        data = browser(EV_PRE + SNAP + """
aiGo('device', false); panel('p1:ait-pace-hold'); run('AIR.scope.period = "prev"; AIR.scope = aieNorm(AIR.scope)');
aiAsk(SPEND); panel('p1:ait-step'); panel('p1:ait-step');
console.log(JSON.stringify({line: snap().line, status: snap().status}));
""")
        self.assertEqual(data['status'], 'Checking the numbers against your records')
        self.assertEqual(data['line'], 'Read 0 records', 'no claim, nothing to check')

    def test_russian_has_every_part(self):
        data = browser(AI_PRE + SNAP + """
aiGo('openai', false); panel('p1:ait-pace-hold'); approve(); aiAsk(SPEND);
const rows = [snap()];
for (let i = 0; i < 3; i++) { panel('p1:ait-step'); rows.push(snap()); }
console.log(JSON.stringify({rows, plural: [1, 2, 5].map((n) => run('anAmounts(' + n + ')'))}));
""", lang='ru')
        self.assertEqual(data['rows'][0]['line'], 'Прочитано: 23 операции')
        self.assertEqual(data['rows'][3]['line'], 'Прочитано: 23 операции · Отправлено: OpenAI · Проверяю: 2 суммы')
        self.assertEqual(data['plural'], ['1 сумма', '2 суммы', '5 сумм'])
        for row in data['rows']:
            self.assertEqual(no_english(row['line'], ('OpenAI',)), [], row['line'])

    def test_the_draft_tag_gives_way_to_the_provenance_footer(self):
        data = browser(AI_PRE + SNAP + """
aiGo('device', false); panel('p1:ait-pace-hold'); aiAsk(SPEND);
const rows = [snap()];
panel('p1:ait-step'); rows.push({...snap(), text: q('.aiprov').textContent});
panel('p1:ait-step'); rows.push(snap());
panel('p1:ait-step'); const done = {...snap(), text: q('.aians').textContent, page: q('#scroll').textContent, id: run('AIR.result.id')};
console.log(JSON.stringify({rows, done}));
""")
        self.assertEqual([(r['draft'], r['prov']) for r in data['rows']], [(0, 0), (1, 0), (1, 0)], 'the Draft tag shows from generating until the answer')
        self.assertIn('Draft, not checked', data['rows'][1]['text'])
        self.assertEqual((data['done']['state'], data['done']['draft'], data['done']['prov']), ('example', 0, 1), 'the footer replaces the tag')
        self.assertEqual(data['done']['id'], 1, 'counting the claims for the line does not use up an answer id')
        self.assertNotIn('Draft, not checked', data['done']['page'], 'no Draft tag remains in the final answer')
        self.assertIn('Checked against 23 records', data['done']['text'])
        self.assertRegex(data['done']['text'], r'€\d', 'the validated answer shows its amounts')


if __name__ == '__main__':
    unittest.main()
