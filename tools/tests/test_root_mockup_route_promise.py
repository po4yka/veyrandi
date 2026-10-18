"""The route promise appears once per surface (state-route-promise-once, audit AV-12). Template and event checks only; browser rendering is not run."""
import unittest

from test_root_mockup_p1 import AI_PRE, browser

# the long promise of the Settings route group foot and the short one of the failure banners (EN, RU)
GRAB = """
const SENT = {en: ['Veyrandi never switches to another route or provider by itself.', 'Veyrandi did not switch routes.'], ru: ['Veyrandi никогда не переключается на другой способ или провайдера сам.', 'Veyrandi не менял маршрут.']};
const count = (text) => SENT[page.run('S.lang')].map((s) => text.split(s).length - 1);
const onPage = () => count(screenText());
const inSettings = () => count(dialog()); /* the Settings AI page is a pushed sheet */
const inSheet = () => count(dialog());
"""


class RoutePromiseOncePerSurfaceTests(unittest.TestCase):
    def test_the_settings_ai_page_keeps_the_long_promise_once(self):
        data = browser(AI_PRE + GRAB + """
click('st-open'); click('st-page:ai');
console.log(JSON.stringify({counts: inSettings(), foot: q('[role="radiogroup"]') ? true : false}));
""")
        self.assertEqual(data['counts'], [1, 0])
        self.assertTrue(data['foot'])

    def test_the_review_request_sheet_has_no_promise_on_any_cloud_route(self):
        data = browser(AI_PRE + GRAB + """
const out = {};
for (const route of ['openai', 'anthropic', 'openrouter', 'chatgpt']) {
  aiGo(route); aiAsk(SPEND);
  out[route] = {counts: inSheet(), title: q('[role="dialog"]').textContent.includes('Where it goes'), other: !!q('[data-action="st-page:ai"]'), intro: dialog().includes('The recipient receives the data below')};
  click('ait-cancel');
}
console.log(JSON.stringify(out));
""")
        for route, o in data.items():
            self.assertEqual(o['counts'], [0, 0], route)
            self.assertTrue(o['title'] and o['other'] and o['intro'], route)

    def test_a_failure_that_offers_a_route_action_says_it_once_and_the_key_failure_not_at_all(self):
        data = browser(AI_PRE + GRAB + """
const out = {};
for (const kind of ['rate', 'credit', 'key', 'timeout']) {
  aiGo('openai'); panel('p1:ait-out-' + kind); approve(); aiAsk('Why was March high?');
  out[kind] = {counts: onPage(), banner: count(q('[role="alert"]').textContent), actions: qa('[role="alert"] [data-action]').map((x) => x.dataset.action)};
}
console.log(JSON.stringify(out));
""")
        offline = browser(AI_PRE + GRAB + """
aiGo('openai', false); panel('p1:ait-pace-hold'); aiAsk(SPEND); click('ait-send');
run("REC.panel.net = 'offline'"); panel('p1:ait-step');
console.log(JSON.stringify({st: aiSt(), counts: onPage(), banner: count(q('[role="alert"]').textContent), actions: qa('[role="alert"] [data-action]').map((x) => x.dataset.action)}));
""")
        data['offline'] = offline
        self.assertEqual(offline['st'], 'runfailed')
        for kind in ('rate', 'credit', 'timeout', 'offline'):
            self.assertEqual(data[kind]['counts'], [0, 1], kind)
            self.assertEqual(data[kind]['banner'], [0, 1], kind)
        self.assertEqual(data['key']['counts'], [0, 0], 'a rejected key offers Replace the key, not a route action')
        self.assertEqual(data['key']['actions'], ['st-page:ai'])

    def test_the_second_attempt_page_does_not_repeat_the_sentence_in_the_prior_line(self):
        data = browser(AI_PRE + GRAB + """
aiGo('openai'); panel('p1:ait-out-rate'); approve(); aiAsk('Why was March high?');
click('ait-retry');
console.log(JSON.stringify({counts: onPage(), prior: qa('.ait-prior').length, st: aiSt(), acts: qa('[role="alert"] [data-action]').map((x) => x.dataset.action)}));
""")
        self.assertEqual(data['st'], 'runfailed')
        self.assertEqual(data['prior'], 1)
        self.assertEqual(data['counts'], [0, 1])

    def test_an_unavailable_cloud_route_says_it_once_and_a_canceled_run_not_at_all(self):
        data = browser(AI_PRE + GRAB + """
aiGo('openai'); panel('aistate:unavailable');
const unavailable = {counts: onPage(), acts: qa('.rec-note [data-action]').map((x) => x.dataset.action)};
panel('aistate:canceled');
console.log(JSON.stringify({unavailable, canceled: onPage()}));
""")
        self.assertEqual(data['unavailable']['counts'], [0, 1])
        self.assertIn('ait-choose-route', data['unavailable']['acts'])
        self.assertEqual(data['canceled'], [0, 0])

    def test_russian_keeps_the_same_counts(self):
        data = browser(AI_PRE + GRAB + """
click('st-open'); click('st-page:ai');
const settings = inSettings();
aiGo('openai'); aiAsk(SPEND);
const sheet = inSheet();
click('ait-cancel');
panel('p1:ait-out-credit'); approve(); aiAsk('Why was March high?');
console.log(JSON.stringify({settings, sheet, failure: onPage()}));
""", lang='ru')
        self.assertEqual(data['settings'], [1, 0])
        self.assertEqual(data['sheet'], [0, 0])
        self.assertEqual(data['failure'], [0, 1])


if __name__ == '__main__':
    unittest.main()
