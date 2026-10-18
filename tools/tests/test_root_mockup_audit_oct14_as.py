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
            assert.ok(!q('[data-action="ax-history"]'), 'no runs yet: no history link');
            type('ai-query', 'What did I spend in September?'); click('ai-submit');
            assert.equal(qa('[data-action="ax-history"]').length, 1, 'after a run there is one Analysis runs entry');
            const html = q('.ai-page').innerHTML;
            assert.ok(!html.includes('ax-history') && html.includes('class="aians"') && html.includes('class="aicomp"'), 'AV-10: no runs row between the answer and the composer');
            assert.ok(q('.lead .ai-runs') && q('.lead').innerHTML.indexOf('class="ai-route"') < q('.lead').innerHTML.indexOf('class="ai-runs"'), 'AV-10: the entry is a link in the lead under the route line');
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

    # AS-6 and the critic item on the Analytics hierarchy
    def test_the_week_over_week_card_leads_with_one_sentence_and_shows_nothing_when_it_cannot_compare(self):
        self.assert_script("""
            run("S.lang='en'; UI.range='Month'; S.screen='analytics'; render()");
            const card = q('.analysis-change');
            assert.ok(card, 'the Month view has the card');
            assert.ok(/Week over week/.test(card.textContent), 'the heading names what is compared: ' + card.textContent);
            assert.ok(!/What changed in September/.test(text('#scroll')), 'a month title over a two week comparison is gone');
            assert.ok(/Expense rose €42\\.36 from 7.13 Sep to 14.20 Sep\\./.test(card.textContent), 'one sentence: ' + card.textContent);
            assert.ok(card.querySelector('p.sent'), 'the lead fact uses the summary sentence style');
            assert.equal(qa('#scroll [data-action="analysis-comparison"]').length, 1, 'one entry to the comparison, not a card and a report row');
            run("UI.range='Week'; render()");
            assert.ok(!q('.analysis-change') && !/comparison needs two complete/i.test(text('#scroll')), 'Week view: nothing about a comparison');
            run("S.lang='ru'; UI.range='Month'; render()");
            assert.ok(/Неделя к неделе/.test(text('.analysis-change')) && /42,36/.test(text('.analysis-change')), 'RU: ' + text('.analysis-change'));
        """)

    # AS-18
    def test_the_comparison_sheet_keeps_a_sign_with_its_amount_and_says_each_caption_once(self):
        self.assert_script("""
            run("S.lang='en'; UI.range='Month'; S.screen='analytics'; render(); handleAction('analysis-comparison', null)");
            const d = dialog();
            assert.ok(/Expense rose €42\\.36 from 7.13 Sep to 14.20 Sep\\./.test(d), 'the sheet opens on the same sentence: ' + d.slice(0, 200));
            assert.ok(!/Change \\+ ?€/.test(d), 'no sign split from its amount');
            assert.ok((d.match(/Second week minus first week/g) || []).length <= 1, 'the caption stands once');
            assert.ok(qa('[role="dialog"] .row').length >= 7, 'every category keeps its row');
        """)
        css = MOCKUP.read_text(encoding="utf-8")
        self.assertRegex(css, r"\.sent \.tab[^{]*\{white-space:nowrap\}", "a signed figure in a sentence never breaks after its sign")

    # AS-2: a report keeps the scope of the Analytics control
    def test_the_cash_flow_report_of_a_week_draws_that_week(self):
        self.assert_script("""
            run("S.screen='analytics'; UI.range='Week'; UI.period.analytics=-1; UI.flow='Over time'; render(); handleAction('analytics-flow', null)");
            const scrub = q('[role="dialog"] .cash-scrub');
            assert.ok(scrub, 'the Over time component is in the report');
            assert.equal(scrub.getAttribute('min') + '-' + scrub.getAttribute('max'), '14-20', 'the slider covers the seven days of the selected week');
            assert.equal(qa('[role="dialog"] .cash-col').length, 5, 'one column for each day with an expense in the week');
            const d = dialog();
            assert.ok(/14.20 Sep/.test(d) && /−€17\\.98/.test(d) && !/2,031\\.78/.test(d), 'the figures are the week: ' + d.slice(0, 300));
            assert.ok(qa('[role="dialog"] [data-action^="cash-op-day:"]').length >= 4 && /By day/.test(d), 'the drill-in lists days');
            click('segment:Cash flow view:Flow');
            assert.ok(/Flow|Pooled/.test(dialog()) && q('[role="dialog"] .flow-chart') && !/752\\.50/.test(dialog()), 'the Flow component sums the week, not the month: ' + dialog().slice(0, 300));
            run("closeSheet(true); UI.range='Month'; UI.period.analytics=0; handleAction('analytics-flow', null)");
            assert.equal(q('[role="dialog"] .cash-scrub') ? 1 : 0, 0, 'Flow is the mode last used');
            click('segment:Cash flow view:Over time');
            const month = q('[role="dialog"] .cash-scrub');
            assert.equal(month.getAttribute('min') + '-' + month.getAttribute('max'), '1-24', 'the month report covers the month to date');
        """)

    # AS-7
    def test_the_recovery_value_rule_does_not_reach_the_settings_root_and_captions_do_not_hyphenate(self):
        css = MOCKUP.read_text(encoding="utf-8")
        # the Settings root holds a recovery row (data-action sr-hub), so a dialog-wide :has() rule broke "10 categories" mid-word (render audit word-break, 2026-10-14)
        self.assertNotRegex(css, r"\[role=dialog\]:has\(\[data-action\^=sr-\]\) \.cell \.v")
        self.assertRegex(css, r"\.sr-content \.cell \.v,\.app \[role=dialog\]:has\(\.nav \[data-action\^=sr-\]\) \.cell \.v\{")
        self.assertRegex(css, r"\.grp \.cell \.k small\{[^}]*hyphens:manual")

    # AS-8
    def test_the_income_chip_takes_the_positive_tone_because_no_income_category_token_exists(self):
        self.assert_script("""
            for (const style of ['sticker', 'flat']) {
              run("S.chips='" + style + "'");
              for (const html of [run("echip('income')"), run("chip('income', 'Income')")]) {
                assert.ok(!/--c-income/.test(html), style + ': no reference to a token that does not exist: ' + html.slice(0, 160));
                assert.ok(/--chipc:var\\(--pos\\)/.test(html), style + ': the positive tone');
              }
            }
            run("S.chips='sticker'");
            assert.ok(/--fb:var\\(--pos\\)/.test(run("echip('income')")), 'the sticker face takes the same tone');
        """)
        css = MOCKUP.read_text(encoding="utf-8")
        self.assertNotIn("--c-income:", css, "income has no category color token")

    # AS-9
    def test_the_face_id_caption_follows_the_switch(self):
        self.assert_script("""
            for (const lang of ['en', 'ru']) {
              run("S.lang='" + lang + "'; ST.lock.on=false; S.screen='analytics'; render(); handleAction('st-open', null); handleAction('st-page:privacy', null)");
              const off = text('[role="dialog"]');
              run("handleAction('st-toggle:lock', null)");
              const on = text('[role="dialog"]');
              assert.ok(run('ST.lock.on'), lang + ': the switch is on');
              const caption = (t) => (t.match(/(?:Require Face ID|Запрашивать Face ID)(.*?)(?:Lock after leaving|Lock Screen|Блокировать|Экран блокировки)/s) || [])[1] || '';
              assert.notEqual(caption(off), caption(on), lang + ': the caption changes with the switch: ' + caption(off));
              if (lang === 'en') {
                assert.ok(/opens without Face ID/.test(caption(off)) && !/Normal opening/.test(caption(off)), 'off: ' + caption(off));
                assert.ok(/Face ID or the passcode opens the app/.test(caption(on)), 'on: ' + caption(on));
              }
              run("ST.lock.on=false");
            }
        """)

    # AS-10: the finding held at the audit commit; the shared group builder of the Planning and Capital lane (PC-12) already drops a heading over nothing, and this test guards the Restore page
    def test_the_restore_page_prints_no_group_header_over_no_rows(self):
        self.assert_script("""
            for (const empty of [false, true]) {
              if (empty) run("SR.backups.length = 0");
              run("handleAction('st-open', null); handleAction('st-page:restore', null)");
              const html = q('[role="dialog"]').innerHTML;
              const heads = html.match(/<p class="sh2"[^>]*>[^<]*<\\/p>/g) || [];
              for (const h of heads) {
                const after = html.slice(html.indexOf(h) + h.length);
                assert.ok(/^<div class="grp"[^>]*>\\s*<[a-z]/.test(after), 'a heading is followed by rows: ' + h);
              }
              run("closeSheet(true)");
            }
        """)

    # AS-11
    def test_the_catalog_and_the_fact_feed_keep_their_selects_in_one_filters_sheet(self):
        self.assert_script("""
            run("handleAction('st-open', null); handleAction('st-page:connections', null); handleAction('cn-discover', null)");
            assert.equal(qa('.page select').length, 0, 'no select on the catalog page: the results are on the first screen');
            assert.ok(q('.page [data-action="cn-filters"]'), 'one Filters row');
            assert.ok(qa('.page [data-action^="cn-source:"]').length >= 1, 'the results follow the row');
            click('cn-filters');
            assert.equal(qa('[role="dialog"] .cn-catalog-filters select').length, 6, 'the six filters are in the sheet');
            type('cn-region', 'DE'); run("closeSheet(true)"); /* the catalog page is one level under the Filters sheet, inside Settings (AS-21) */
            assert.ok(/Germany/.test(text('.page [data-action="cn-filters"]')), 'the row names the selection: ' + text('.page [data-action="cn-filters"]'));
            run("closeSheet(true); UI.page=null; UI.sheet=null; S.screen='analytics'; render(); handleAction('sa-facts', null)");
            assert.equal(qa('.page select').length, 0, 'no select on the fact feed page');
            assert.ok(q('.page #sa-filter-query') && q('.page [data-action="sa-feed-filters"]'), 'the search field stays and the selects are one Filters row');
            click('sa-feed-filters');
            assert.equal(qa('[role="dialog"] select').length, 2, 'the topic and the list are in the sheet');
        """)

    # AS-12
    def test_the_connection_rows_have_six_different_marks(self):
        self.assert_script("""
            run("handleAction('st-open', null); handleAction('st-page:connections', null)");
            const actions = ['cn-api', 'cn-spreadsheets', 'pd-system', 'st-na:Bank notifications', 'pax-hub', 'au-hub'];
            const icons = actions.map((a) => { const el = q('[role="dialog"] [data-action="' + a + '"]'); assert.ok(el, 'no row for ' + a); return (el.innerHTML.match(/<svg[\\s\\S]*?<\\/svg>/) || [''])[0]; });
            assert.ok(icons.every(Boolean), 'every row has a mark');
            assert.equal(new Set(icons).size, 6, 'six rows, six different marks');
        """)

    # AS-13
    def test_the_places_card_fills_its_detent_with_the_largest_places(self):
        self.assert_script("""
            run("S.screen='analytics'; render(); handleAction('places-page', null)");
            const rows = qa('.spm-card .spm-toprow');
            assert.equal(rows.length, 3, 'the three largest places are rows of the summary card');
            const names = rows.map((r) => r.textContent);
            assert.ok(/Corner Supermarket/.test(names[0]) && /Riverside Kitchen/.test(names[1]), 'largest first: ' + names.join(' | '));
            rows[0].click();
            assert.ok(q('#spm-name') && /Corner Supermarket/.test(text('#spm-name')), 'a row selects its pin');
            run("hiddenAmounts = true; spmSelect(-1); render()");
            assert.ok(!/€\\d/.test(text('.spm-card')), 'hidden mode: no amount in the card');
        """)

    # AS-14
    def test_insights_say_new_once_list_every_insight_and_leave_status_out(self):
        self.assert_script("""
            run("S.screen='analytics'; render()");
            const sec = q('section[aria-label="Insights"]');
            assert.ok(!/\\d+ new/.test(sec.querySelector('.sh').textContent), 'the header does not repeat the New marks: ' + sec.querySelector('.sh').textContent);
            assert.equal(sec.querySelectorAll('.nmark').length, 2, 'each unopened insight carries one New mark');
            assert.ok(!/September coverage/.test(sec.textContent), 'a status line is not an insight');
            run("sectionDetail('Insights')");
            const list = text('#scroll');
            assert.ok(/Laptop plan/.test(list) && /Subscriptions a year/.test(list) && !/coverage/i.test(list), 'the list page holds every insight: ' + list.slice(0, 300));
        """)

    # Critic: the sparkle button has no label; "80 h" on a "0 to 160 h paid" bar has no meaning for a stranger
    def test_the_ask_ai_button_names_itself_and_the_work_time_fact_names_its_unit(self):
        self.assert_script("""
            for (const lang of ['en', 'ru']) {
              run("S.lang='" + lang + "'; S.screen='analytics'; render()");
              const ai = q('.toolbar [data-action="ai"]');
              assert.ok(ai && ai.textContent.trim().length > 2, lang + ': the toolbar button shows its name, not only a sparkle: ' + (ai && ai.textContent));
              assert.equal(ai.textContent.trim(), ai.getAttribute('aria-label'), lang + ': the visible name is the accessible name');
              run("S.screen='transactions'; render()");
              assert.equal(q('.toolbar [data-action="search"]').textContent.trim(), '', lang + ': the other context buttons stay icons');
            }
            run("S.lang='en'; S.screen='analytics'; render()");
            const card = q('.fcard');
            assert.ok(/work hours/.test(card.querySelector('.hero-count, .hero').textContent), 'the hero names its unit: ' + card.querySelector('.hero-count, .hero').textContent);
            assert.ok(/paid hours/.test(card.querySelector('.fends').textContent), 'the bar end names the hours: ' + card.querySelector('.fends').textContent);
        """)

    # AS-15
    def test_analytics_below_the_reports_header_uses_one_row_style(self):
        self.assert_script("""
            run("S.screen='analytics'; render()");
            const page_ = q('#scroll .page');
            assert.equal(qa('#scroll .page .grp').length, 0, 'no card group of cells next to the rows');
            const reports = q('section[aria-label="Reports"]');
            const rows = reports.querySelectorAll('.rows .row');
            assert.ok(rows.length >= 6, 'the report rows include Purchase reviews and Purchase patterns: ' + rows.length);
            for (const r of rows) assert.ok(r.querySelector('.g.tile.neutral'), 'every report row leads with the neutral tile: ' + r.textContent.slice(0, 40));
            const insights = q('section[aria-label="Insights"]');
            assert.ok(/Personal facts/.test(insights.textContent) && insights.querySelector('[data-action="sa-hub"]'), 'Personal facts is a row of Insights');
            for (const r of insights.querySelectorAll('.an-fact-rows .row')) assert.ok(r.querySelector('.g.tile'), 'the insight rows use the same tile');
        """)

    # AS-16
    def test_setup_has_a_short_intro_a_balance_placeholder_and_a_lock_cover_without_a_letter_tile(self):
        self.assert_script("""
            for (const [lang, zero] of [['en', '0.00'], ['ru', '0,00']]) {
              run("S.lang='" + lang + "'; stPanel('setup'); update()");
              const intro = q('.st-over .intro, .intro') ? text('.intro') : '';
              assert.ok(intro.split(/\\s+/).length <= 14, lang + ': the step 1 intro is short: ' + intro);
              run("ST.setup.step = 3; ST.setup.currency = 'EUR'; ST.setup.name = 'Everyday'; update()");
              const input = page.document.getElementById('st-balance');
              assert.equal(input.getAttribute('placeholder'), zero, lang + ': the amount field shows the shape of the answer');
              run("stPanel('lock'); update()");
              const cover = q('.st-lock .appicon');
              assert.ok(cover && !/^\\s*V\\s*$/.test(cover.textContent) && /<svg/.test(cover.innerHTML), lang + ': the lock cover shows a lock, not a letter tile: ' + cover.innerHTML.slice(0, 60));
            }
        """)

    # AS-17
    def test_the_review_request_sheet_has_one_way_out_in_its_navigation(self):
        self.assert_script("""
            run("ST.ai.route='openai'; S.screen='analytics'; UI.page='ai'; render(); aitOpenReview('What did I spend?')");
            const nav = q('[role="dialog"] .nav');
            assert.ok(nav.querySelector('[data-action="ait-cancel"]'), 'Cancel stays');
            assert.ok(!nav.querySelector('[data-action="close"]'), 'no second close button beside Cancel');
        """)

    # AS-19
    def test_the_laptop_caption_line_never_ends_in_a_separator(self):
        self.assert_script("""
            for (const lang of ['en', 'ru']) {
              run("S.lang='" + lang + "'; S.screen='analytics'; UI.page='insight:laptop'; render()");
              const caps = qa('.lead .cap');
              assert.ok(caps.length >= 2, lang + ': the dotted line and the qualifier line');
              const dotted = caps[0].textContent.replace(/\\u00a0/g, ' ').trim();
              assert.ok(!/[·]\\s*$/.test(dotted) && !/money terms|денежном выражении/.test(dotted), lang + ': the dotted caption holds facts only: ' + dotted);
              assert.ok(/money terms|денежном выражении/.test(caps[1].textContent), lang + ': the qualifier has its own line');
            }
        """)

    # AS-21
    def test_a_connection_page_opens_inside_settings_and_back_returns_to_settings(self):
        self.assert_script("""
            const title = () => text('[role="dialog"] h2');
            run("S.screen='planning'; render()"); click('st-open'); click('st-page:connections');
            assert.equal(title(), 'Connections');
            click('cn-api');
            assert.equal(title(), 'Personal data API', 'the page opens inside the Settings sheet');
            assert.equal(run('UI.page'), 'cn-api');
            assert.ok(q('[role="dialog"] [data-action="cn-new-grant"]') && !q('#scroll [data-action="cn-new-grant"]'), 'the page is drawn in the sheet, the tab behind keeps its own content');
            assert.ok(/Planning/.test(text('#scroll .lead')) || /Plan/.test(text('#scroll')), 'the tab behind is still Planning');
            click('sheet-back');
            assert.equal(title(), 'Connections', 'Back returns to the Connections level of Settings');
            assert.equal(run('UI.page'), null);
            click('sheet-back');
            assert.equal(title(), 'Settings', 'and Back again to the Settings root');
            click('close');
            assert.ok(!q('[role="dialog"]'), 'the close button closes Settings');
            assert.equal(run('UI.page'), null);
            // a deeper page names the page it returns to, and its Back stays inside Settings
            click('st-open'); click('st-page:connections'); click('cn-discover');
            assert.equal(title(), 'Find a connection');
            run("handleAction('cn-source:north', null)");
            const left = q('[role="dialog"] .nav [data-action="cn-catalog"]');
            assert.ok(left && left.textContent.trim() === 'Find a connection', 'a deeper page names the page it returns to');
            click('cn-catalog');
            assert.equal(title(), 'Find a connection');
            click('sheet-back');
            assert.equal(title(), 'Connections');
            run("S.lang='ru'; render()");
            assert.ok(/Подключения/.test(title()), 'RU: ' + title());
            run("handleAction('cn-api', null)");
            assert.ok(q('[role="dialog"] [data-action="cn-new-grant"]'), 'RU: the page opens inside Settings too');
            // a draft sheet over a hosted page returns to the page
            click('cn-new-grant');
            assert.ok(q('#cn-name'), 'the draft form is one level above the page');
            run("closeSheet(true)");
            assert.ok(q('[role="dialog"] [data-action="cn-new-grant"]') && run('UI.page') === 'cn-api', 'closing the draft shows the hosted page again');
            // the legacy hub page and page-close return to Settings
            run("handleAction('page-close', null)");
            assert.ok(/Подключения/.test(title()), 'page-close returns to Connections');
        """)

    # AS-23
    def test_the_trip_page_names_a_payee_once_and_says_no_records_yet_at_most_once(self):
        self.assert_script("""
            run("S.screen='analytics'; render(); tpOpen()");
            const page_ = flat('#scroll');
            assert.ok((page_.match(/no actual records yet/g) || []).length <= 1, 'the repeated plan line is gone: ' + (page_.match(/no actual records yet/g) || []).length);
            assert.ok(!q('.lead .sent .chip, .lead button.sent .chip'), 'the payee is not drawn as a mark in the sentence while its row has another mark');
            const sentence = flat('.lead button.sent');
            assert.ok(/€48\\.03 is linked so far\\./.test(sentence) && /First booking: Nordlight Air, €30\\.00 on 14 Sep\\./.test(sentence), 'a plain sentence: ' + sentence);
            const rows = qa('[data-detail-key^="tp-plan:"]').map((r) => r.textContent);
            assert.ok(rows.some((r) => /Spent €30\\.00/.test(r)) && rows.some((r) => /Spent €18\\.03/.test(r)), 'a plan row says what is spent: ' + rows.join(' | '));
            run("S.lang='ru'; render()");
            assert.ok(/Связано/.test(flat('.lead button.sent')), 'RU: ' + flat('.lead button.sent'));
        """)

    # AS-25
    def test_removing_a_device_is_a_destructive_row_not_a_grey_value(self):
        self.assert_script("""
            for (const lang of ['en', 'ru']) {
              run("S.lang='" + lang + "'; handleAction('st-open', null); handleAction('st-page:sync', null)");
              const row_ = q('[role="dialog"] [data-action="st-device-ask:ipad"]');
              assert.ok(row_, lang + ': the device can be removed');
              assert.ok(/danger/.test(row_.getAttribute('class') || ''), lang + ': the remove row carries the destructive style: ' + row_.getAttribute('class'));
              assert.ok(/iPad/.test(row_.textContent), lang + ': it names the device: ' + row_.textContent);
              const device = [...qa('[role="dialog"] .cell')].find((c) => /23 Sep|23 сент/.test(c.textContent));
              assert.ok(device && !device.querySelector('[data-action]') && !/Remove|Удалить/.test(device.textContent), lang + ': the device row is information');
              run("closeSheet(true)");
            }
        """)

    # AS-26
    def test_the_progress_row_shows_the_thinking_orb_large_enough_to_read(self):
        self.assert_script("""
            run("ST.ai.route='device'; S.screen='analytics'; UI.page='ai'; UI.aiState='reading'; render()");
            const orb = q('.aiprog canvas[data-thinking-orb]');
            assert.ok(orb, 'the progress row holds the orb');
            const shown = parseFloat(orb.getAttribute('style').match(/width:([\\d.]+)px/)[1]);
            assert.ok(shown >= 32, 'the orb is at least 32 pt: ' + shown);
            assert.equal(orb.getAttribute('data-orb-size'), '64', 'the engine draws its 64 preset (the 20 preset is a faint ring)');
        """)

    # AS-27
    def test_the_answer_cites_its_claims_inline_and_keeps_the_rest_behind_one_details_row(self):
        self.assert_script("""
            run("ST.ai.route='device'; AIR.sync = true; S.screen='analytics'; UI.page='ai'; render(); aitStart(tr(AN_AI_SPEND))");
            const card = q('.aians');
            const cites = qa('.aians .aie-claim .aipill.cite');
            assert.ok(cites.length >= 2, 'each claim carries an inline numbered citation');
            for (const c of cites) assert.ok(/^Evidence/.test(c.getAttribute('aria-label')) && /aie-cite:/.test(c.getAttribute('data-action')), 'a citation opens the evidence of its claim');  // AV-08: a tap expands the source rows; Show all opens the sheet
            assert.ok(cites.every((c, i) => c.textContent.trim() === String(i + 1) && /class="chip sticker"/.test(c.innerHTML)), 'AV-08: the visible text of a citation is its number, set in a sticker chip');
            assert.ok(!qa('.aians .aipill').some((p) => !(p.getAttribute('class') || '').includes('cite') && /aie-evidence/.test(p.getAttribute('data-action'))), 'no separate Evidence row under a claim');
            const toggle = q('.aians [data-action="aie-coverage"]');
            assert.ok(/Details/.test(toggle.textContent) && toggle.getAttribute('aria-expanded') === 'false', 'one collapsed Details row: ' + toggle.textContent);
            const meta = q('.aians .aie-meta');
            assert.ok(meta && meta.getAttribute('hidden') !== null, 'the source, the model, the cutoff, and Show records sit behind it');
            assert.ok(/Answered by/.test(meta.textContent) && meta.querySelector('[data-action="ai-records"]'), 'they are still there for a reader who opens it');
            click('aie-coverage');
            assert.ok(q('.aians .aie-meta').getAttribute('hidden') === null && q('.aians .aie-covbody'), 'opened: the coverage and the lines show');
        """)
        css = MOCKUP.read_text(encoding="utf-8")
        self.assertRegex(css, r"\.aians \.aipill\.cite\{[^}]*min-width:44px;min-height:44px", "the citation keeps its 44 pt target around the chip")  # AV-08: the number is printed in the chip, so the CSS counter is gone
        self.assertNotIn("counter-reset:cite", css)


if __name__ == "__main__":
    unittest.main()
