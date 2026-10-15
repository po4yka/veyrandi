"""Design audit of 2026-10-14, lane Analytics, Ask AI, and system surfaces: template checks of the fixes; this does not render a browser."""
import json
import os
import pathlib
import re
import subprocess
import unittest

from test_root_mockup_p1 import browser
from test_statistical_fact_workflows import RANK_SETUP

ROOT = pathlib.Path(__file__).resolve().parents[2]
MOCKUP = pathlib.Path(os.environ.get("MOCKUP_PATH", ROOT / "docs/design/mockups/root-screens.html"))
RUNTIME = ROOT / "tools/tests/mockup_runtime.cjs"
PRELUDE = """
const q = (s) => page.document.querySelector(s), qa = (s) => page.document.querySelectorAll(s);
const run = (s) => page.run(s), act = (a) => page.run('handleAction(' + JSON.stringify(a) + ', null)');
const click = (a) => { const el = q('[data-action="' + a + '"]'); assert.ok(el, 'no control for ' + a); el.click(); };
const panel = (a) => { const el = q('[data-act="' + a + '"]'); assert.ok(el, 'no review option ' + a); el.click(); };
const text = (s) => { const el = q(s); assert.ok(el, 'no element for ' + s); return el.textContent; };
const flat = (s) => text(s).replace(/\\u00a0/g, ' ');
const dialog = () => flat('[role="dialog"]');
const type = (id, v) => { const i = page.document.getElementById(id); if (!i) throw new Error('missing field ' + id); i.value = v; i.dispatchEvent({type: 'input'}); };
"""

# Words that name the prototype, not the product (AS-5, OT-03). The app layer reads every string through tr() and msg(), so the translation tables list all of its text.
PROTOTYPE_EN = re.compile(r"\b(?:demo|fixtures?|synthetic|mock-?up|prototype|samples?|simulated|simulation|stand-in|previews?|browsers?)\b|(?<!for )(?<!For )\bexamples?\b", re.I)
PROTOTYPE_RU = re.compile(r"превью|(?<![а-яё])пример(?:а|у|е|ом|ы|ов|ам|ами|ах)?(?![а-яё])|макет|синтетич|синтетик|искусственн\w+ данн|фикстур|образ[её]ц|образц|имитац|прототип|браузер", re.I)

# Product concepts that use one of the words: a preview of a change, a file, or a share before it happens (Russian: предпросмотр), the system browser that a link opens in, and a placeholder that shows a site name. Each entry is a whole source string.
PRODUCT_USES = {
    "Budget limit preview", "Change preview", "Open the preview", "Preview", "Restore preview", "Preview of the attachment", "PDF preview",
    "Preview of the file", "Period preview", "Preview check", "Preview fact sharing", "Fact sharing preview", "Preview reminder notification",
    "Reminder notification preview", "preview-only", "Preparing the change preview\u2026",
    "Turn on the automation in Shortcuts. Dismissing the preview creates nothing.",
    "The privacy policy opens in your browser.", "Opened in your browser.", "It opens in your browser. Veyrandi sends nothing.",
    "Complete the source verification in its secure browser.", "Enter a website such as example.org.", "Try an example",
}
PRODUCT_MESSAGES = {"ruleBody", "coverIntro", "anPvConflict", "anPvMissing", "stAskOff"}

DUMP = "JSON.stringify({ru: Object.entries(RU_COPY), msgs: Object.entries(MESSAGES), orb: Object.values(ORB_STATES)})"


def run_script(script, boot="page.run('render()'); "):
    return subprocess.run(
        ["node", "-e", "const assert = require('node:assert/strict'); "
         f"const {{loadMockup}} = require({json.dumps(str(RUNTIME))}); "
         f"const page = loadMockup({json.dumps(str(MOCKUP))}); " + boot + PRELUDE + script],
        cwd=ROOT, capture_output=True, text=True, check=False, timeout=90,
    )


class AuditOct14AnalyticsSystemTests(unittest.TestCase):
    def assert_script(self, script, boot="page.run('render()'); "):
        result = run_script(script, boot)
        self.assertEqual(result.returncode, 0, result.stderr + result.stdout)
        return result.stdout

    # AS-5, OT-03
    def test_no_app_text_names_the_prototype(self):
        out = self.assert_script("console.log(run(" + json.dumps(DUMP) + "));")
        tables = json.loads(out)
        hits = []
        for key, ru in tables["ru"]:
            if key in PRODUCT_USES:
                continue
            if PROTOTYPE_EN.search(key) or PROTOTYPE_RU.search(ru) or PROTOTYPE_EN.search(ru):
                hits.append(f"{key} => {ru}")
        for ident, (en, ru) in tables["msgs"]:
            if ident in PRODUCT_MESSAGES:
                continue
            if PROTOTYPE_EN.search(en) or PROTOTYPE_RU.search(ru):
                hits.append(f"{ident}: {en} => {ru}")
        for en, ru in tables["orb"]:
            if en in PRODUCT_USES:
                continue
            if PROTOTYPE_EN.search(en) or PROTOTYPE_RU.search(ru):
                hits.append(f"orb: {en} => {ru}")
        self.assertEqual([], hits)

    def test_prototype_inputs_sit_in_the_review_panel_not_in_the_app(self):
        self.assert_script("""
            const panelText = text('#panel');
            for (const w of ['Voice sample', 'Receipt image', 'The recovery kit words are a sample', 'Join links', 'The passcode still unlocks']) assert.ok(panelText.includes(w), 'the review panel holds: ' + w);
            for (const lang of ['en', 'ru']) {
              run("S.lang='" + lang + "'; S.screen='overview'; render()");
              const app = text('#stage');
              assert.ok(!/passcode: \\d|Preview passcode|Код-пароль в этом/.test(app), 'the app never prints the prototype passcode');
            }
        """)

    # AS-2
    def test_the_cash_flow_report_holds_the_block_component_in_the_mode_last_used_and_a_week_drill_in(self):
        self.assert_script("""
            run("S.screen='analytics'; render()");
            for (const [mode, sel] of [['Over time', '.cash-scrub'], ['Flow', '.flow-chart']]) {
              run("UI.flow='" + mode + "'; handleAction('analytics-flow', null)");
              assert.ok(q('[role="dialog"] ' + sel), mode + ': the report opens in the mode last used on the block');
              assert.equal(qa('[role="dialog"] [data-action^="segment:Cash flow view:"]').length, 2, 'the same Flow and Over time control');
              run("closeSheet(true)");
            }
            run("UI.flow='Over time'; handleAction('analytics-flow', null)");
            click('segment:Cash flow view:Flow');
            assert.ok(q('[role="dialog"] .flow-chart') && !q('[role="dialog"] .cash-scrub'), 'the control switches the component inside the report');
            assert.equal(run('UI.flow'), 'Flow', 'the mode is the one of the block');
            const rows = qa('[role="dialog"] [data-action^="cash-week:"]');
            assert.equal(rows.length, 4, 'one row for each covered week: ' + dialog());
            click('cash-week:2');
            const d = dialog();
            assert.ok(/14.20 Sep/.test(d) && /210\\.00/.test(d) && /227\\.98/.test(d), 'the week opens its income, expense, and source records: ' + d.slice(0, 300));
        """)

    def test_the_categories_report_adds_the_strip_and_an_account_drill_in(self):
        self.assert_script("""
            run("S.screen='analytics'; render(); handleAction('analytics-categories', null)");
            assert.ok(q('[role="dialog"] .strip'), 'the report shows the share strip of the block');
            const rows = qa('[role="dialog"] [data-action^="an-filter-set:account:"]');
            assert.ok(rows.length >= 2, 'a By account group that the root rows do not have: ' + dialog());
            const names = rows.map((r) => r.getAttribute('data-action').slice('an-filter-set:account:'.length));
            rows[0].click();
            assert.ok(q('[role="dialog"] .an-fi'), 'a row applies the account as a filter chip');
            assert.ok(!qa('[role="dialog"] [data-action^="an-filter-set:account:"]').length, 'under an account filter the group is not offered again');
        """)

    # AS-3
    def test_ask_ai_opens_on_the_conversation_and_keeps_the_settings_rows_in_settings(self):
        self.assert_script("""
            run("ST.ai.route = 'device'; AIR.sync = true; S.screen = 'analytics'; UI.page = 'ai'; render()");
            const scroll = () => text('#scroll');
            for (const w of ['Model choice', 'Profile detail', 'Usage and limits', 'Periodic reviews', 'Grounded review model']) assert.ok(!scroll().includes(w), 'the conversation page does not carry the setting: ' + w);
            assert.equal(qa('.lead .cell').length, 0, 'no route card in the lead');
            assert.ok(q('.lead [data-action="st-page:ai"]'), 'the route is one line that opens Settings');
            assert.ok(q('.aisugs') && q('.aicomp'), 'the suggestions and the composer are on the page');
            assert.ok(!q('[data-action="ax-history"]'), 'no runs yet: no history row');
            type('ai-query', 'What did I spend in September?'); click('ai-submit');
            assert.equal(qa('[data-action="ax-history"]').length, 1, 'after a run there is one Analysis runs row');
            const html = q('.ai-page').innerHTML, at = (needle) => html.indexOf(needle);
            assert.ok(at('class="aians"') > 0 && at('class="aians"') < at('data-action="ax-history"') && at('data-action="ax-history"') < at('class="aicomp"'), 'answer, then the history row, then the composer');
            run("UI.page = null; render()"); click('st-open'); click('st-page:ai');
            const settings = dialog();
            for (const w of ['Model choice', 'Profile detail', 'Usage and limits', 'Periodic reviews', 'Standard model']) assert.ok(settings.includes(w), 'Settings holds: ' + w + ' ' + settings.slice(0, 200));
            assert.ok(!settings.includes('Grounded review model'), 'the model has a plain name');
        """)

    # AS-4
    def test_the_personal_facts_hub_opens_with_a_setup_card_that_names_the_missing_basis(self):
        self.assert_script("""
            run("S.screen='analytics'; handleAction('sa-hub', null)");
            const card = q('#scroll .rec-note');
            assert.ok(card && /comparison profile/i.test(card.textContent) && q('#scroll .rec-note [data-action="sa-new-profile"]'), 'with no profile: one setup card that names the missing basis and offers its setup');
            const html = q('#scroll').innerHTML;
            assert.ok(html.indexOf('rec-note') < html.indexOf('data-action="sa-rank:income"'), 'the card comes first');
            assert.ok(/class="gh"[^>]*>Facts|>Facts</.test(html) && /Setup/.test(text('#scroll')), 'facts and setup are two groups: ' + text('#scroll'));
            for (const route of ['sa-rank:income', 'sa-reach']) {
              run("handleAction('" + route + "', null)");
              const t = text('#scroll');
              assert.ok(!/Unavailable/.test(t), route + ': no bare Unavailable: ' + t);
              assert.ok(q('#scroll .rec-note [data-action="sa-new-profile"]'), route + ': the gap card offers the setup');
            }
        """)

    def test_a_profile_replaces_the_setup_card_with_the_fact(self):
        data = browser(RANK_SETUP + """
stats();fetchSeries('income-ge');profileIncome();run("handleAction('sa-hub', null)");
console.log(JSON.stringify({card: !!q('#scroll .rec-note'), text: screenText()}));
""")
        self.assertFalse(data['card'], 'a profile exists: no setup card')
        self.assertRegex(data['text'], r'Income distribution\S*\d+(?:[.,]\d+)?(?:–\d+(?:[.,]\d+)?)?%', 'the Income distribution row carries its band')


if __name__ == "__main__":
    unittest.main()
