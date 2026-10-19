"""Design audit of 2026-10-14, lane Overview and Transactions: template checks of the fixes; this does not render a browser."""
import json
import os
import re
import pathlib
import subprocess
import unittest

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
"""


def run_script(script, boot="page.run('render()'); "):
    return subprocess.run(
        ["node", "-e", "const assert = require('node:assert/strict'); "
         f"const {{loadMockup}} = require({json.dumps(str(RUNTIME))}); "
         f"const page = loadMockup({json.dumps(str(MOCKUP))}); " + boot + PRELUDE + script],
        cwd=ROOT, capture_output=True, text=True, check=False, timeout=90,
    )


class AuditOct14OvertimeTests(unittest.TestCase):
    def assert_script(self, script, boot="page.run('render()'); "):
        result = run_script(script, boot)
        self.assertEqual(result.returncode, 0, result.stderr + result.stdout)
        return result.stdout

    # OT-01 / AS-1
    def test_ru_category_health_is_not_the_run_status(self):
        self.assert_script("""
            run("S.lang='ru'; render()");
            assert.equal(run("tr('Health')"), 'Здоровье', 'the category keeps its RU name');
            assert.ok(run("Object.hasOwn(RU_COPY, 'Run status')"), 'the run status has its own key');
            assert.equal(run("tr('Run status')"), 'Состояние работы');
            assert.ok(!run("auProfileBody.toString()").includes("auPair('Health'"), 'the profile page does not label the run status Health');
        """)

    # Owner decision 4 (2026-10-14): one mark per estimated figure, one word Estimate with its reason, no "estimated" in sentences
    def test_overview_estimate_follows_the_one_mark_rule(self):
        self.assert_script("""
            const stage = () => text('#stage');
            assert.ok(q('.hero').querySelector('.approx'), 'the lead hero carries the estimate mark');
            assert.ok(q('.hero').getAttribute('aria-label').startsWith('≈'), 'the spoken hero carries it too');
            assert.equal((stage().match(/estimat/gi) || []).length, 1, 'the word Estimate appears once on Overview: ' + (stage().match(/.{20}estimat.{20}/gi) || []));
            assert.ok(!/an estimated|spent an/i.test(stage()), 'a sentence does not say estimated');
            assert.ok(/You earned €3,410\\.00 and spent ≈\\s?€1,378\\.22\\./.test(stage()), 'the sentence marks the expense figure');
            assert.ok(!q('.cap .info'), 'DESIGN.md (2026-10-07): no Info button on the Overview Difference card');
            click('overview-summary');
            const detail = text('[role="dialog"]');
            assert.ok(/Estimate.*converted at the rate of each record/.test(detail), 'the detail says why: a converted amount');
            assert.ok(/Expense\\s*≈\\s?€1,378\\.22/.test(detail) && /Kalia.*≈\\s?−?€52\\.75/.test(detail), 'the detail figures carry the mark: ' + detail.slice(0, 500));
            run("UI.sheet=null; render()");
            assert.ok(/Daily average\\s*≈\\s?€57\\.43/.test(stage()) && /Spent ≈\\s?€1,378\\.22/.test(stage()), 'the readout figures derive from converted records');
            const upcoming = text('section[aria-label="Upcoming"]');
            assert.ok(/≈\\s?€45\\.00/.test(upcoming) && !/Estimated/.test(upcoming), 'a planned estimated amount carries the mark, not the word');
            run("S.lang='ru'; render()");
            const ru = stage();
            assert.ok(!/примерно|оценочн/i.test(ru), 'RU sentences do not say estimated');
            assert.equal((ru.match(/Оценка/g) || []).length, 1, 'RU shows Оценка once');
            assert.ok(/потратили ≈\\s?1\\s?378,22/.test(ru), 'RU marks the expense figure: ' + ru.slice(0, 600));
        """)

    # Owner decision 5 (2026-10-14), OT-17, CC-10: a colon flush to the chip, in EN and RU
    def test_summary_sentence_colon_is_flush_to_the_chip(self):
        self.assert_script("""
            const sent = () => q('.lead .sent').textContent.replace(/\\s+/g, ' ');
            assert.ok(/went to Housing: €752\\.50\\./.test(sent()), 'EN: ' + sent());
            const flush = () => /<\/span><span class="pn">:<\/span>/.test(q('.lead .sent').innerHTML);
            assert.ok(flush(), 'the colon is the punctuation span that follows the chip, so the sentence style pulls it flush');
            run("S.lang='ru'; render()");
            assert.ok(/Жильё: 752,50/.test(sent()), 'RU: ' + sent());
            assert.ok(flush(), 'the RU colon is the same punctuation span');
        """)

    # Owner decision 2 (2026-10-14): Week, Top spending, and Net worth follow the one period control
    def test_overview_tiles_follow_the_period_control(self):
        self.assert_script("""
            const stage = () => text('#stage');
            const tile = (name) => text('section.tile[aria-label="' + name + '"]');
            assert.ok(/Spent this week/.test(tile('Week')) && /this week/.test(tile('Top spending')) && /Change this month/.test(tile('Net worth')), 'the current period: the current week and the month to date');
            const week = run("JSON.stringify(ovWeekDays().map(x => x.iso))"), top = run("JSON.stringify(ovWeekCats().cats.map(c => c[0]))");
            assert.equal(week, '["2026-09-21","2026-09-22","2026-09-23","2026-09-24","2026-09-25","2026-09-26","2026-09-27"]', 'Week and Top spending read one window');
            assert.ok(run("ovWeekCats().total") > 0 && run("ovWeekCats().cats.every(([, v]) => v > 0)"), 'Top spending is built from that window: ' + top);
            run("selectReviewScenario('empty'); render()");
            assert.ok(/No records this week/.test(tile('Week')) && /No spending this week/.test(tile('Top spending')), 'a period without records: both week tiles are empty together');
            run("selectReviewScenario('normal'); UI.period.overview = -1; render()");
            assert.ok(!/this week|this month/i.test(stage()) && /No records for Aug 2026/.test(stage()), 'a period with no data claims no tile for the current week or month');
        """)

    # OT-04
    def test_upcoming_total_names_the_payment_count_that_the_rows_do_not_show(self):
        self.assert_script("""
            const head = () => text('section[aria-label="' + run("tr('Upcoming')") + '"] .sh');
            assert.equal(run("D.upcoming.length"), 6);
            assert.equal(qa('section[aria-label="Upcoming"] .rows .row').length, 3, 'the block still shows three rows');
            assert.ok(/€828\\.89\\s*·\\s*6 payments\\s*·\\s*14 days/.test(head()), 'the total names its six payments: ' + head());
            run("S.lang='ru'; render()");
            assert.ok(/828,89\\s€\\s*·\\s*6 платежей\\s*·\\s*14 дней/.test(head()), 'RU: ' + head());
        """)

    # OT-05
    def test_net_worth_tile_does_not_rename_the_lead_difference(self):
        self.assert_script("""
            const foot = () => text('section.tile[aria-label="' + run("tr('Net worth')") + '"] .tile-parts');
            assert.equal(foot().replace(/\\u00a0/g, ' '), 'Cash flow ≈ +€2,031.78 · valuation +€44.00');
            assert.ok(!/Difference/.test(text('section.tile[aria-label="Net worth"]')), 'the lead keeps the name Difference alone');
            run("S.lang='ru'; render()");
            assert.ok(/^Движение денег ≈\\s?\\+2\\s?031,78\\s€/.test(foot()), 'RU: ' + foot());
        """)

    # OT-06
    def test_top_spending_figure_names_its_category_not_the_week(self):
        self.assert_script("""
            const tile = () => q('section.tile[aria-label="' + run("tr('Top spending')") + '"]');
            const scope = () => tile().querySelector('.tile-k').textContent, foot = () => tile().querySelector('.tile-top').textContent;
            assert.equal(scope(), 'Groceries this week', 'the line above the figure names the category');
            assert.equal(tile().querySelector('.hero').textContent.replace(/\\s/g, ''), '≈€90.95');
            assert.equal(foot(), '66% of this week');
            run("S.lang='ru'; render()");
            assert.equal(scope(), 'Продукты на этой неделе', scope());
            assert.ok(/^66\\s%\\sнедели$/.test(foot()), foot());
            run("S.lang='en'; selectReviewScenario('empty'); render()");
            assert.equal(scope(), 'This week', 'with no spending the scope line names the week');
        """)

    # OT-08
    def test_the_estimate_mark_is_bound_to_its_amount_with_a_no_break_space(self):
        self.assert_script("""
            let seen = 0;
            for (const lang of ['en', 'ru']) for (const screen of ['overview', 'transactions', 'planning', 'capital', 'analytics']) {
              run("S.lang='" + lang + "'; S.screen='" + screen + "'; render()");
              const t = text('#stage');
              seen += (t.match(/≈/g) || []).length;
              assert.ok(!/≈ /.test(t), lang + ' ' + screen + ': a breaking space follows ≈: ' + (t.match(/.{12}≈ .{12}/) || ''));
              assert.ok(!/≈$/.test(t.trim()), 'no mark ends the text');
            }
            assert.ok(seen > 20, 'the screens show the mark: ' + seen);
        """)

    # Critic, Overview hierarchy
    def test_the_resting_daily_average_is_body_size_and_a_selected_day_keeps_the_large_readout(self):
        source = MOCKUP.read_text(encoding="utf-8")
        rule = re.search(r"\.cash-readout \.cash-big\.rest\{([^}]*)\}", source)
        self.assertTrue(rule, "a body-size rule for the resting readout")
        size = re.search(r"font-size:(\d+)px", rule.group(1))
        self.assertTrue(size and int(size.group(1)) <= 17, "the resting figure is not a second hero")
        xl = re.search(r"\.app\.xl \.cash-readout \.cash-big\.rest\{([^}]*)\}", source)
        self.assertTrue(xl and int(re.search(r"font-size:(\d+)px", xl.group(1)).group(1)) <= 22, "the larger text size scales it with the body")
        self.assert_script("""
            assert.ok(q('.cash-readout .cash-big.rest'), 'the resting readout uses the body-size figure');
            assert.ok(/Daily average/.test(text('.cash-readout')), 'it keeps its label');
            run("UI.cashSelection = 3; render()");
            const picked = q('.cash-readout .cash-big');
            assert.ok(picked && !q('.cash-readout .cash-big.rest'), 'a selected day keeps the large readout');
        """)

    # Render audit (coordinator note): SVG chart labels were drawn at 9.2 to 10.9 pt on the compact profile
    def test_the_overview_chart_viewbox_is_the_content_width_so_labels_keep_their_size(self):
        self.assert_script("""
            for (const [profile, width] of [['large', 400], ['compact', 335]]) {
              run("S.profile='" + profile + "'; S.screen='overview'; render()");
              const box = q('.cash-svg').getAttribute('viewBox').split(' ').map(Number);
              assert.equal(box[2], width, profile + ': the viewBox is the content width, so a 12 px label is not scaled down');
            }
        """)

    # OT-07
    def test_the_filtered_state_names_its_scope_once_in_tokens_and_has_one_result_line(self):
        self.assert_script("""
            run("S.screen='transactions'; UI.filters={Category:'Groceries'}; UI.query='Vela'; render()");
            const visible = () => qa('#scroll *').filter((el) => !el.classList.contains('vh') && !el.closest('.vh') && !el.closest('.record-search'));
            assert.ok(!/Filtered records/.test(text('#scroll')), 'no separate Filtered records line');
            assert.ok(q('.ftokens [data-action="clear-search"]'), 'Clear sits in the token row');
            assert.equal(qa('[data-action="clear-search"]').length, 1);
            const line = q('#rec-res-line');
            assert.ok(line && line.classList.contains('vh'), 'the live result line stays for assistive technology, not as a second visible line');
            const shown = text('.record-summary p');
            assert.ok(/^4 matching records/.test(shown), 'the one visible result line: ' + shown);
            assert.ok(!/Category: Groceries|Search: Vela/.test(visible().map((el) => el.children.length ? '' : el.textContent).join(' ')), 'the scope is not repeated in a visible line');
            run("UI.filters={}; UI.query='Vela'; render()");
            assert.ok(q('.ftokens [data-action="clear-search"]'), 'a search alone also gets the Clear control');
        """)

    # Critic, Transactions hierarchy, and OT-23
    def test_transactions_summary_leads_with_difference_and_never_wraps_two_plus_one(self):
        source = MOCKUP.read_text(encoding="utf-8")
        main = re.search(r"\.record-summary \.f\.main \.v\{([^}]*)\}", source)
        other = re.search(r"\.record-summary \.f:not\(\.main\) \.v\{([^}]*)\}", source)
        self.assertTrue(main and other, "rules for the lead figure and the two small figures")
        self.assertGreaterEqual(int(re.search(r"font-size:(\d+)px", main.group(1)).group(1)), 24)
        self.assertLessEqual(int(re.search(r"font-size:(\d+)px", other.group(1)).group(1)), 15)
        self.assertRegex(source, r"\.record-summary \.f\.main\{[^}]*flex:1 1 100%")
        self.assert_script("""
            run("S.screen='transactions'; render()");
            const figs = qa('.record-summary .f');
            assert.deepEqual(figs.map((f) => f.querySelector('.k').textContent), ['Difference', 'Income', 'Expense'], 'Difference leads');
            assert.ok(figs[0].classList.contains('main') && !figs[1].classList.contains('main') && !figs[2].classList.contains('main'));
        """)

    # OT-09
    def test_day_headers_carry_no_unlabeled_total_bar(self):
        source = MOCKUP.read_text(encoding="utf-8")
        self.assertNotIn("day-track", source, "the unlabeled bar, its style, and its motion hook are gone")
        self.assertNotIn("dayTrack", source)
        self.assert_script("""
            run("S.screen='transactions'; render()");
            assert.ok(qa('.gh-bar').length > 5, 'the day headers stay');
            assert.equal(qa('.day-track').length, 0);
            assert.ok(!/Day-total bars/.test(page.document.getElementById('notes').textContent), 'the review notes no longer list the bar');
        """)

    # Owner decision 4: a day total that holds a converted record carries the mark
    def test_a_day_total_with_a_converted_record_carries_the_estimate_mark(self):
        self.assert_script("""
            run("S.screen='transactions'; render()");
            const days = qa('.gh-bar').map((h) => h.textContent.replace(/\\u00a0/g, ' '));
            const day22 = days.find((d) => /22 Sep/.test(d)), day23 = days.find((d) => /23 Sep/.test(d));
            assert.ok(/≈ −€65\\.74/.test(day22), 'the day of the lari record: ' + day22);
            assert.ok(!/≈/.test(day23), 'a day without a converted record has no mark: ' + day23);
        """)

    # Critic, copy: the row meta says how a record came in in spoken words
    def test_row_meta_uses_spoken_words_for_the_capture_origin(self):
        self.assert_script("""
            run("S.screen='transactions'; render()");
            const rows = text('#scroll');
            assert.ok(!/· (Text|Voice|Notification|Document)(?![a-z])/.test(rows), 'no bare origin noun in a row: ' + (rows.match(/.{25}· (Text|Voice|Notification|Document).{5}/) || ''));
            for (const word of ['Dictated', 'From a bank alert', 'From a document']) assert.ok(rows.includes('· ' + word), word);
            assert.ok(rows.includes('· Receipt photo') || rows.includes('· Import'), 'the other origins keep their words');
            run("S.lang='ru'; render()");
            const ru = text('#scroll');
            for (const word of ['Надиктовано', 'Из банковского уведомления', 'Из документа']) assert.ok(ru.includes('· ' + word), word);
            run("S.lang='en'; render()"); click('record:dinner-17');
            assert.ok(/SourceVoice/.test(text('#scroll')), 'the record detail keeps the source value');
        """)

    # OT-15
    def test_hidden_transactions_say_amounts_are_hidden_once_and_keep_dates_and_context(self):
        self.assert_script("""
            run("S.screen='transactions'; hiddenAmounts=true; render()");
            const shown = text('#scroll');
            assert.equal((shown.match(/Amounts are hidden/g) || []).length, 1, 'said once: ' + (shown.match(/Amounts are hidden/g) || []).length);
            assert.ok(/Wed 2 Sep · Groceries · Everyday/.test(shown), 'a row keeps its date and category · account');
            assert.ok(!/[€₾$]\\s?\\d/.test(shown), 'no amount appears');
            assert.ok(/Difference · 1–24 Sep/.test(text('.lead').replace(/\u00a0/g, ' ')), 'the masked hero has a label');
            assert.equal(qa('.row').length > 20, true);
            run("S.lang='ru'; render()");
            assert.ok(((text('#scroll').match(/Суммы скрыты/g)) || []).length === 1, 'RU says it once');
        """)

    # OT-10
    def test_daily_records_sheet_is_a_ledger_not_a_stack_of_cards(self):
        self.assert_script("""
            click('cash-list');
            const dialog = () => q('[role="dialog"]');
            const rows = dialog().querySelectorAll('.rows .row');
            assert.equal(rows.length, 18, 'one ledger row for each day with records');
            assert.equal(dialog().querySelectorAll('.cash-day-list button').length, 0, 'no tinted card buttons');
            const first = rows[0].textContent.replace(/\\u00a0/g, ' ');
            assert.ok(/Tue 1 Sep/.test(first) && /−€702\\.00/.test(first) && /\\+€3,200\\.00/.test(first), 'a row names the day, the expense, and the income: ' + first);
            assert.ok(/2 records/.test(first), 'and the record count');
            const body = dialog().querySelector('.body').textContent.replace(/\\u00a0/g, ' ');
            assert.ok(body.startsWith('September 2026 · all accounts · through 24 Sep'), 'one scope line: ' + body.slice(0, 120));
            assert.ok(!/Choose a day|Each row is a day/.test(body), 'no explainer paragraph');
            assert.ok(/Average expense per day ≈ €57\\.43/.test(body), 'the average stays, with its mark');
            assert.ok(/25–30 Sep: unavailable/.test(body), 'the unavailable range stays');
            dialog().querySelector('[data-action="cash-day:19"]').click();
            assert.ok(/Sat 19 Sep 2026/.test(text('.cash-readout')), 'a row still selects its day in the chart');
        """)

    # OT-24
    def test_a_selected_day_offers_one_operations_command_and_a_second_tap_clears(self):
        self.assert_script("""
            run("UI.cashSelection = 19; render()");
            assert.ok(!q('.cash-selected'), 'no card with a heading and an explainer: the readout already names the day');
            assert.ok(!q('[data-action="cash-clear"]'), 'no Clear selection pill');
            assert.equal(qa('.cash-actions [data-action="cash-operations"]').length, 1, 'one Show operations');
            assert.equal(qa('.cash-actions').length, 1, 'one action row');
            assert.ok(q('.cash-actions [data-action="cash-list"]'), 'the list equivalent stays');
            const tap = (x) => { const input = q('.cash-scrub'); input.getBoundingClientRect = () => ({ left: 0, width: 240 }); input.dispatchEvent({ type: 'pointerdown', clientX: x, bubbles: true }); input.dispatchEvent({ type: 'click', clientX: x, pointerType: 'touch', bubbles: true }); };
            tap(185); /* the 19th of 24 slots */
            assert.equal(run("UI.cashSelection"), null, 'tapping the selected column again clears the selection');
            assert.ok(!q('[data-action="cash-operations"]'), 'and the command goes with it');
            run("UI.cashSelection = 19; render()");
            tap(35); /* another day is a change of the slider, not a second tap on the selected column */
            assert.equal(run("UI.cashSelection"), 19, 'a tap on another column does not clear');
            q('.cash-scrub').dispatchEvent({ type: 'keydown', key: 'Escape', bubbles: true });
            assert.equal(run("UI.cashSelection"), null, 'Escape clears it for the keyboard');
        """)

    # OT-21, PC-24, AS-24; owner decision 10 of 2026-10-15: the row menu is the native Menu, iOS sets its row height, and the mockup draws the 42 pt of the iOS 27.0 probe
    def test_the_shared_menu_row_is_the_native_42_pt_row(self):
        source = MOCKUP.read_text(encoding="utf-8")
        rule = re.search(r"\n\.menu button\{([^}]*)\}", source)
        self.assertTrue(rule)
        self.assertEqual(re.search(r"min-height:(\d+)px", rule.group(1)).group(1), "42", "every menu row of the shared component is 42 pt, as the iOS 27.0 probe measured")
        self.assertNotRegex(source, r"\.menu[^{}]*\{[^}]*min-height:(?!42px)\d+px", "no menu variant has another row height")

    # OT-27 (iPhone part; the iPad part is IP-09, tested in test_root_mockup_audit_oct14_ip.py)
    def test_the_iphone_add_control_keeps_its_label_at_compact_width_and_larger_text(self):
        source = MOCKUP.read_text(encoding="utf-8")
        hiding = re.findall(r"([^\n{}]*\.tb\.add span\{display:none\}[^\n]*)", source)
        self.assertTrue(hiding)
        for line in hiding:
            for selector in re.findall(r"([^,{}]*\.tb\.add span)", line):
                self.assertTrue('[data-profile="compact"]' in selector and ".past-title" in selector,
                                "only the compact profile, once the large title has scrolled away, may hide the label (IP-09 removed the iPad xxL rule): " + selector)
        self.assertIn(".tb.add", source)

    # Critic: the label of the list equivalent names what the list holds
    def test_the_overview_chart_list_command_says_days(self):
        self.assert_script("""
            const label = () => q('.cash-actions [data-action="cash-list"]').textContent.trim();
            assert.equal(label(), 'Show days as a list');
            run("S.lang='ru'; render()");
            assert.equal(label(), 'Показать дни списком');
        """)

    # OT-11, OT-12
    def test_the_add_chooser_is_full_screen_short_pickers_are_not_large_and_template_rows_align(self):
        source = MOCKUP.read_text(encoding="utf-8")
        rule = re.search(r"\.preview-sheet\[data-detent=medium\]\{([^}]*)\}", source)
        self.assertTrue(rule, "a medium detent rule")
        self.assertLessEqual(int(re.search(r"max-height:(\d+)%", rule.group(1)).group(1)), 62)
        self.assert_script("""
            click('add');
            const sheet = () => q('[role="dialog"]');
            assert.equal(sheet().getAttribute('data-presentation'), 'add-fullscreen', 'DESIGN.md section 6: toolbar Add is full-screen');
            assert.equal(sheet().getAttribute('data-detent'), null, 'the chooser has no sheet detent');
            assert.equal(sheet().getAttribute('data-stack'), null, 'and is not the large settings stack');
            for (const key of ['rec:type', 'rec:attach-src']) assert.equal(run("recLarge({key:'" + key + "'})"), false, key + ' is a short list: it does not take the large detent');
            assert.equal(run("recLarge({key:'rec:entry'})"), true, 'the independent record-edit form keeps its large-sheet classification');
            const lead = (action) => { const cell = sheet().querySelector('[data-action^="' + action + '"]'); return cell.querySelector('.ic') ? 'ic' : cell.querySelector('.g') ? 'g' : 'none'; };
            assert.equal(lead('rec-tpl-use:'), lead('rec-recent:'), 'a template row and a repeat-recent row use the same lead mark and inset');
            assert.equal(lead('rec-tpl-use:'), 'g');
            click('entry:Expense');
            assert.equal(sheet().getAttribute('data-presentation'), 'add-fullscreen', 'the form keeps the same full-screen Add flow');
            assert.equal(sheet().getAttribute('data-detent'), null, 'the form has no sheet detent');
            assert.equal(sheet().getAttribute('data-stack'), null, 'the form does not become the Settings sheet stack');
        """)

    # OT-13
    def test_a_docked_save_bar_stacks_above_sticker_marks_in_the_form(self):
        source = MOCKUP.read_text(encoding="utf-8")
        sticker = re.search(r"\.chip\.sticker \.stk\{[^}]*z-index:(\d+)", source)
        self.assertTrue(sticker, "the sticker mark has a stacking level")
        for selector in (r"\.preview-sheet \.rec-dock", r"\.preview-sheet \.st-dock"):
            rule = re.search(selector + r"\{([^}]*)\}", source)
            self.assertTrue(rule, selector)
            level = re.search(r"z-index:(\d+)", rule.group(1))
            self.assertTrue(level and int(level.group(1)) > int(sticker.group(1)), selector + " stacks above the sticker mark")

    # OT-14
    def test_record_detail_does_not_repeat_the_hero_or_show_empty_rows(self):
        self.assert_script("""
            run("S.screen='transactions'; render()");
            click('record:supermarket');
            const detail = text('#scroll');
            assert.ok(/−€38\\.20/.test(detail), 'the hero shows the amount');
            assert.ok(!/Amount€38\\.20/.test(detail), 'the Amount row does not repeat it');
            for (const label of ['Currency', 'Account', 'Type', 'Date']) assert.ok(detail.includes(label), label + ' stays');
            assert.ok(!/Existing disputes/.test(detail) && /Dispute or refund handoff/.test(detail), 'no row for zero disputes; the handoff stays');
            assert.ok(!/Return by.*None/.test(detail), 'no empty Return by row');
            assert.ok(q('[data-action^="pd-record-return:"]'), 'the return date stays reachable');
            assert.ok(/Add return date/.test(detail), 'as an action, not as an empty value');
        """)

    # OT-18
    def test_transfer_form_names_a_missing_amount_once(self):
        self.assert_script("""
            click('add'); click('entry:Expense'); click('entry-type:Transfer');
            const times = () => (text('[role="dialog"]').match(/Enter an amount above zero\\./g) || []).length;
            assert.equal(times(), 1, 'an empty amount: the docked Save says why it is grey, and the field says nothing before input');
            assert.ok(q('.rec-dock .why').textContent.includes('Enter an amount above zero.'));
            const input = q('#entry-amount'); input.value = '0'; input.dispatchEvent({ type: 'input', bubbles: true });
            assert.equal(times(), 1, 'after an input of zero the reason still shows once: ' + times());
        """)

    # OT-19
    def test_planned_payment_form_keeps_its_type_on_one_line_and_asks_for_the_amount_before_the_amount_type(self):
        source = MOCKUP.read_text(encoding="utf-8")
        rule = re.search(r"\.rec-typecell \.cell \.v\{([^}]*)\}", source)
        self.assertTrue(rule and "white-space:nowrap" in rule.group(1) and "max-width:none" in rule.group(1), "the Type value does not wrap")
        self.assert_script("""
            click('add'); click('entry:Expense'); click('entry-type-more'); click('entry-type:Planned payment');
            const html = q('[role="dialog"] .body').innerHTML;
            const at = (needle) => html.indexOf(needle);
            assert.ok(at('id="rec-ptype-lab"') > 0 && at('id="entry-amount"') > 0 && at('id="rec-est-lab"') > 0, 'the form has the three parts');
            assert.ok(at('id="entry-amount"') < at('id="rec-est-lab"'), 'the amount comes before the Amount type control');
            assert.ok(at('id="entry-payee"') < at('id="entry-amount"'), 'the name stays before the amount');
        """)

    # OT-20
    def test_rows_without_a_lead_have_flush_separators_and_the_token_remove_target_is_44_pt_wide(self):
        source = MOCKUP.read_text(encoding="utf-8")
        self.assertRegex(source, r"\.row\+\.row:has\(>\.row-main>\.tx:first-child\)::before\{[^}]*left:0", "a row without a lead mark starts its separator at the text, not at 54 pt")
        ft = re.search(r"\.ftoken \.ft-x\{[^}]*width:(\d+)px", source)
        after = re.search(r"\.ftoken \.ft-x::after\{[^}]*inset:-6px -(\d+)px -6px 0", source)
        self.assertTrue(ft and after, "the remove control rules")
        self.assertGreaterEqual(int(ft.group(1)) + int(after.group(1)), 44, "the remove target is at least 44 pt wide (height is 32 + 12)")
        self.assert_script("""
            run("S.screen='transactions'; render()");
            click('filters');
            const rows = qa('[role="dialog"] .rows .row');
            assert.ok(rows.length >= 9, 'one row per filter field');
            assert.equal(qa('[role="dialog"] .rows .row .g').length, 0, 'the rows carry no lead mark, which is why the separator must be flush');
        """)

    # OT-22
    def test_select_commands_pair_and_show_only_the_one_that_applies(self):
        self.assert_script("""
            /* AI draft review */
            run("REC.sync = true; ST.ai.route = 'device'");
            click('add'); click('rec-method:text');
            const field = q('#rec-text'); field.value = 'coffee 4.50, vela 38.20, dinner'; field.dispatchEvent({ type: 'input', bubbles: true });
            click('rec-analyze');
            const bar = () => qa('.rec-selbar button').map((b) => b.textContent.trim());
            assert.deepEqual(bar(), ['Select none'], 'all drafts are selected, so the one command clears: ' + bar());
            click('rec-select-none');
            assert.deepEqual(bar(), ['Select all'], 'none is selected, so the one command selects; it is not called Accept all: ' + bar());
            click('rec-accept-all');
            assert.deepEqual(bar(), ['Select none']);
            assert.ok(!/Accept all/.test(text('[role="dialog"]')));
            run("S.lang='ru'; render()");
            assert.deepEqual(bar(), ['Снять выбор'], 'RU: ' + bar());
            run("S.lang='en'; UI.sheet = null; UI.entry = null; render()");
            /* Select mode of the Transactions list */
            run("S.screen='transactions'; render()");
            click('more'); click('rec-select-start');
            const tools = () => qa('.rec-tsel .acts button').map((b) => b.textContent.trim());
            assert.deepEqual(tools(), ['Select all', 'Cancel'], 'nothing selected: select all, and cancel: ' + tools());
            click('rec-sel-all');
            assert.deepEqual(tools(), ['Select none', 'Cancel'], 'everything selected: one clearing command, and cancel: ' + tools());
        """)
        source = MOCKUP.read_text(encoding="utf-8")
        rule = re.search(r"\.rec-tsel \.acts button\{([^}]*)\}", source)
        self.assertTrue(rule and "border-radius:22px" in rule.group(1) and "background:var(--fill)" in rule.group(1), "the Select panel commands are capsules, not plain text")

    # OT-26
    def test_a_saved_record_without_a_payee_or_category_is_titled_by_its_category_state(self):
        self.assert_script("""
            run("REC.sync = true");
            click('add'); click('entry:Expense');
            const field = q('#entry-amount'); field.value = '5'; field.dispatchEvent({ type: 'input', bubbles: true });
            click('entry-save');
            const saved = text('[role="dialog"]').replace(/\\u00a0/g, ' ');
            assert.ok(!/Record · /.test(saved), 'the sheet does not title the record "Record": ' + saved);
            assert.ok(/Uncategorized · −€5\\.00/.test(saved), 'it names the missing category instead: ' + saved);
            const title = run("REC.ledger[REC.ledger.length - 1].title");
            assert.equal(title, 'Uncategorized', 'the same title in the ledger row');
        """)

    # OT-02
    def test_customize_overview_is_an_ordered_list_with_row_menus_and_bar_buttons(self):
        self.assert_script("""
            click('customize');
            const dialog = () => q('[role="dialog"]');
            const navButtons = () => dialog().querySelectorAll('.nav button').map((b) => b.textContent.trim()).filter(Boolean);
            assert.deepEqual(navButtons(), ['Cancel', 'Done'], 'Cancel and Done sit in the navigation bar');
            assert.ok(!dialog().querySelector('.body [data-action="dashboard-done"]'), 'not at the end of the scroll');
            const order = () => run("JSON.stringify(UI.draftDashboard.order.filter((id) => !UI.draftDashboard.hidden.includes(id)))");
            const ids = JSON.parse(order());
            const rows = dialog().querySelectorAll('.dash-row');
            assert.equal(rows.length, ids.length, 'one row per block on the dashboard');
            assert.ok(rows.every((r) => r.querySelector('.grip') && r.querySelector('[data-action^="dash-row:"]')), 'a drag handle and one row menu on every row');
            assert.equal(dialog().querySelectorAll('.preview-item').length, 0, 'no stacked cards');
            for (const label of ['Move up', 'Move down', 'Hide']) assert.ok(!rows.some((r) => r.textContent.includes(label)), label + ' is a menu item, not a pill on the row');
            const menuItems = () => qa('.menu [role="menuitem"]').map((b) => b.textContent.trim());
            click('dash-row:' + ids[0]);
            assert.deepEqual(menuItems(), ['Move down', 'Move to bottom', 'Hide'], 'the first row cannot move up: ' + menuItems());
            click('dashboard:bottom:' + ids[0]);
            assert.deepEqual(JSON.parse(order()), [...ids.slice(1), ids[0]], 'Move to bottom');
            const mid = JSON.parse(order())[2];
            click('dash-row:' + mid);
            assert.deepEqual(menuItems(), ['Move up', 'Move down', 'Move to top', 'Move to bottom', 'Hide']);
            click('dashboard:top:' + mid);
            assert.equal(JSON.parse(order())[0], mid, 'Move to top');
            click('dash-row:' + mid); click('dashboard:hide:' + mid);
            assert.ok(!JSON.parse(order()).includes(mid), 'Hide');
            assert.ok(dialog().querySelector('[data-action="dashboard:show:' + mid + '"]'), 'a hidden block offers Show');
            click('dashboard-done');
            assert.equal(run("UI.dashboard.indexOf('" + mid + "') >= 0 && UI.hiddenBlocks.includes('" + mid + "')"), true, 'Done applies the arrangement');
        """)
        source = MOCKUP.read_text(encoding="utf-8")
        rule = re.search(r"\.preview-sheet \.dash-row\{([^}]*)\}", source)
        self.assertTrue(rule and re.search(r"min-height:44px", rule.group(1)), "a row is one 44 pt line, not a 107 pt card")


if __name__ == "__main__":
    unittest.main()
