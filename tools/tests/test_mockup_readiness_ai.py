"""Completed mockup AI runs retain the evidence they calculated."""
import unittest
from test_root_mockup_p1 import browser, EV_PRE


class ImmutableAnswerTests(unittest.TestCase):
    def test_record_edits_mark_stale_without_rewriting_answer_or_evidence(self):
        data = browser(EV_PRE + """
answer(); const before = res();
run("editRecord('video', {amount: '-112.99'}); render()");
const stale = !!q('.aie-stale'); click('aie-cite:total'); click('aie-evidence:total'); const evidence = dialog();
run("UI.sheet = null; hiddenAmounts = true; render(); hiddenAmounts = false; S.lang = 'ru'; render()");
const after = res(); const translated = cardText();
run("S.lang = 'en'; render()"); click('aie-ask-again'); const fresh = res();
console.log(JSON.stringify({before,after,stale,evidence,translated,fresh}));
""")
        self.assertTrue(data['stale'])
        self.assertEqual(data['after'], data['before'])
        self.assertIn('12.99', data['evidence'])
        self.assertNotIn('112.99', data['evidence'])
        self.assertIn('1\u00a0378,22', data['translated'])
        self.assertEqual(data['fresh']['claims'][0]['value'], 147822)

    def test_domain_sources_and_rates_remain_at_the_completed_run(self):
        data = browser(EV_PRE + """
aiGo('device'); setScope('aie-domain:budgets', 'aie-domain:subs', 'aie-domain:planned'); aiAsk(SPEND);
const before = res();
click('aie-cite:budget'); click('aie-cite:subs'); click('aie-cite:planned'); click('aie-evidence:budget'); const oldBudget = dialog(); run('UI.sheet = null; render()');
click('aie-evidence:subs'); const oldSubs = dialog(); run('UI.sheet = null; render()');
click('aie-evidence:planned'); const oldPlanned = dialog();
run("UI.sheet = null; D.envelopes[0].limit = 999; D.subs[0].v = 999; D.upcoming[0].v = 999; D.rateGEL = 0.9; render()");
const stale = !!q('.aie-stale');
click('aie-evidence:budget'); const budget = dialog(); run('UI.sheet = null; render()');
click('aie-evidence:subs'); const subs = dialog(); run('UI.sheet = null; render()');
click('aie-evidence:planned'); const planned = dialog();
run('UI.sheet = null; hiddenAmounts = true; render(); hiddenAmounts = false; render()');
console.log(JSON.stringify({before,after:res(),stale,oldBudget,budget,oldSubs,subs,oldPlanned,planned}));
""")
        self.assertTrue(data['stale'])
        self.assertEqual(data['after'], data['before'])
        for key in ('Budget', 'Subs', 'Planned'):
            self.assertEqual(data['old' + key], data[key.lower()])
