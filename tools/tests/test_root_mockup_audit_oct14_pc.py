"""Design audit of 2026-10-14, lane Planning and Capital: template checks of the fixes; this does not render a browser."""
import json
import os
import pathlib
import subprocess
import unittest

from test_mockup_device_chrome import render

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


def run_script(script, boot="page.run('render()'); "):
    return subprocess.run(
        ["node", "-e", "const assert = require('node:assert/strict'); "
         f"const {{loadMockup}} = require({json.dumps(str(RUNTIME))}); "
         f"const page = loadMockup({json.dumps(str(MOCKUP))}); " + boot + PRELUDE + script],
        cwd=ROOT, capture_output=True, text=True, check=False, timeout=90,
    )


class AuditOct14PlanningCapitalTests(unittest.TestCase):
    def assert_script(self, script, boot="page.run('render()'); "):
        result = run_script(script, boot)
        self.assertEqual(result.returncode, 0, result.stderr + result.stdout)
        return result.stdout

    # PC-01
    def test_record_payment_for_an_undated_stage_has_no_date_clause(self):
        self.assert_script("""
            for (const lang of ['en', 'ru']) {
              run("S.lang='" + lang + "'; S.screen='planning'; render(); plnOpenPlan('ps-2')");
              click('pln-pay:ps-2');
              const d = dialog();
              assert.ok(!/undefined|NaN|\\b0 undefined/.test(d), lang + ': no broken date: ' + d.slice(0, 160));
              assert.ok(/Tbilisi trip|Поездка в Тбилиси/.test(d.slice(0, 200)) && !/due|срок/.test(d.slice(0, 200)), lang + ': the settle line names the plan and no due date: ' + d.slice(0, 200));
              run("closeSheet(true)");
            }
        """)

    # PC-02
    def test_the_renewal_calendar_rounds_whole_units_half_even_and_does_not_cut_cents(self):
        self.assert_script("""
            for (const lang of ['en', 'ru']) {
              run("UI.page=null; UI.sheet=null; S.lang='" + lang + "'; S.screen='planning'; render()"); click('sub-costs');
              const tiles = qa('.sv-tile');
              assert.equal(tiles.length, 12);
              for (const tile of tiles) {
                const spoken = tile.getAttribute('aria-label'), exact = spoken.match(/(\\d+)[.,](\\d\\d)/), shown = tile.querySelector('.v').textContent.replace(/\\D/g, '');
                const whole = +exact[1], frac = +exact[2], want = frac > 50 || (frac === 50 && whole % 2) ? whole + 1 : whole;
                assert.equal(+shown, want, lang + ': ' + spoken + ' shows ' + tile.querySelector('.v').textContent);
                assert.ok(!tile.querySelector('.v').textContent.includes('≈'), 'a whole-unit figure is not an estimate (DESIGN.md section 4)');
              }
              assert.equal(+tiles[1].querySelector('.v').textContent.replace(/\\D/g, ''), 66, lang + ': 65.87 shows as 66');
              assert.ok(/65[.,]87/.test(tiles[1].getAttribute('aria-label')), lang + ': the spoken value stays exact');
            }
        """)

    # PC-03
    def test_every_yearly_subscription_figure_names_its_basis(self):
        self.assert_script("""
            const flatText = (sel) => (q(sel)?.textContent || '').replace(/\\u00a0/g, ' ').replace(/\\s+/g, ' ');
            run("S.screen='planning'; render()");
            const block = flatText('[aria-label="Subscriptions"]');
            assert.ok(/€787\\.44 next 12 months/.test(block), 'the Planning block names the basis of its total: ' + block.slice(0, 200));
            assert.ok(!/ \\/ year/.test(block), 'no bare "/ year" over the 12-month plan');
            run("subOpenList()");
            const list = flatText('#scroll');
            assert.ok(/Active\\s*€787\\.44 next 12 months/.test(list), 'the list page totals its rows and names the basis: ' + list.slice(0, 300));
            run("UI.page = 'subscription:Video streaming'; render()");
            const details = flatText('[aria-label="Details"]');
            assert.ok(/Next 12 months\\s*€188\\.88/.test(details), 'the detail shows the 12-month plan as the list does: ' + details);
            assert.ok(/At today.s price\\s*€155\\.88/.test(details), 'and the flat figure under its own label: ' + details);
            assert.ok(!/Cost a year/.test(details), 'the unlabeled yearly cell is gone');
            run("UI.page = 'subscription:Internet'; render()");
            const same = flatText('[aria-label="Details"]');
            assert.ok(/Next 12 months\\s*€298\\.80/.test(same) && !/At today.s price/.test(same), 'with no price change the two figures are one: ' + same);
            run("S.lang = 'ru'; UI.page = 'subscription:Video streaming'; render()");
            const ru = flatText('[aria-label="Подробности"]');
            assert.ok(/12 месяцев\\s*188,88/.test(ru) && /По сегодняшней цене\\s*155,88/.test(ru), 'RU: ' + ru);
            run("UI.page = null; S.lang = 'en'; render(); UI.page = 'sub-review'; render()");
            click('sw-use-no:video-streaming');
            const save = flatText('[aria-label="Could save"]');
            assert.ok(/€188\\.88 next 12 months/.test(save), 'Could save uses the same basis as the list: ' + save);
            assert.ok(!/Cancel what you do not use/.test(save), 'the header amount needs no advice footer: ' + save);
        """)

    # PC-04
    def test_plan_requirements_are_a_count_with_a_list_not_one_long_value(self):
        self.assert_script("""
            for (const lang of ['en', 'ru']) {
              run("UI.page=null; UI.sheet=null; S.lang='" + lang + "'; S.screen='planning'; render(); UI.page='plan:ps-2'; render()");
              const cell = qa('[data-action="px-gaps:ps-2"]')[0];
              assert.ok(cell, lang + ': the requirements open a list');
              const shown = cell.textContent.replace(/\\u00a0/g, ' ');
              assert.ok(shown.length < 60 && !/;/.test(shown), lang + ': the cell shows a count, not the joined gaps: ' + shown);
              assert.ok(/7/.test(shown), lang + ': the count is 7 (5 components, 2 payments): ' + shown);
              cell.click();
              const d = dialog();
              assert.equal((d.match(/Required component remains unfulfilled|Обязательная часть не исполнена/g) || []).length, 5, lang + ': one row for each open component: ' + d);
              assert.ok(!d.includes(';'), 'the rows are not joined');
              run("closeSheet(true)");
            }
        """)

    # PC-05
    def test_debt_detail_shows_the_next_planned_payments_and_no_zero_parameter_rows(self):
        self.assert_script("""
            run("S.screen='capital'; render()"); click('lf-open:debt|lf-family');
            const body = flat('#scroll');
            const head = body.slice(0, body.indexOf('Record repayment'));
            assert.ok(/Next payments/.test(head), 'a timeline of planned payments sits under the hero: ' + head);
            const steps = qa('.grp')[0].querySelectorAll('.cell');
            assert.equal(steps.length, 6, 'the 1,500.00 loan at 250.00 a month has six planned payments: ' + head);
            assert.ok(/15 Oct/.test(head) && /15 Mar/.test(head), 'dates are monthly from the planned date: ' + head);
            assert.ok(/Planned payments do not change the remaining amount/.test(body), 'a planned step never changes the remaining amount');
            for (const label of ['Repayment priority', 'Payment pause', 'Overpayment credit', 'Direction']) assert.ok(!body.includes(label), label + ' is not shown while it holds a default: ' + head);
            assert.ok(!/Fees\s*€0\\.00|Interest\s*€0\\.00/.test(body), 'zero interest and fees are not rows');
            assert.equal((body.match(/€1,500\\.00/g) || []).length <= 2, true, 'the outstanding amount is not repeated as Principal');
            run("S.lang='ru'; render()");
            assert.ok(/Ближайшие платежи/.test(flat('#scroll')), 'RU timeline title');
        """)

    # PC-06 (the story rules of DESIGN.md section 7)
    def test_the_debt_payoff_story_leads_with_the_debt_free_date_and_never_opens_blank(self):
        self.assert_script("""
            const save = "(function(){const g=lfGet('debt','lf-family');g.payoff=lfPayoff(g,{budget:'300.00',horizon:'120',start:budISO(budDay(REC_TODAY)),strategy:'avalanche'});})()";
            run("S.screen='capital'; render()");
            run("UI.page='lf-payoff-story:lf-family'; render()");
            let body = flat('#scroll');
            assert.ok(/Repayment plan/.test(body) && /Run a repayment scenario|Create a repayment plan/.test(body), 'with no saved plan the page names the next step: ' + body);
            assert.ok(q('[data-action="lf-action:payoff|lf-family"]'), 'and routes to the scenario form');
            run(save); run("UI.page='lf-payoff-story:lf-family'; render()");
            body = flat('#scroll');
            assert.ok(q('.scover'), 'a neutral cover leads the story');
            assert.ok(/Debt-free in January 2027/.test(flat('.scover')), 'the cover title is the debt-free date: ' + flat('.scover'));
            assert.ok(!/Estimated interest/.test(body), 'no estimated-interest hero on a 0 % loan');
            const paras = qa('.story-p');
            assert.ok(paras.length >= 3 && paras.length <= 5, 'three to five paragraphs: ' + paras.length);
            paras.forEach((x) => assert.ok(((x.textContent.match(/[€₾]\\s?[\\d,]+\\.\\d\\d/g)) || []).length <= 3, 'at most three amounts in one paragraph'));
            assert.ok(/No debt remains after the last payment/.test(body), body);
            assert.ok(/Payment schedule/.test(body), 'the source rows follow the paragraphs');
            run("S.lang='ru'; render()");
            assert.ok(/Долг погашен: январь 2027/.test(flat('.scover')), 'RU cover: ' + flat('.scover'));
            run("S.lang='en'; hiddenAmounts=true; render()");
            body = flat('#scroll');
            assert.ok(q('.scover') && /Amounts are hidden/.test(body) && !/€/.test(body), 'hidden mode keeps the cover and shows one sentence: ' + body);
        """)

    # PC-07
    def test_an_envelope_row_opens_the_limit_not_a_placeholder(self):
        self.assert_script("""
            run("S.screen='planning'; render()");
            const rows = qa('[data-action^="bud-open-env:"]');
            assert.ok(rows.length >= 3, 'every envelope row has its own route, not the placeholder detail');
            assert.ok(!qa('.row-main').some((r) => /^envelope:/.test(r.dataset.detailKey || '') && r.dataset.action === 'detail'), 'no envelope row opens the placeholder');
            click('bud-open-env:transport');
            let d = dialog();
            assert.ok(/Transport/.test(d) && q('#bud-limit'), 'the writer lands on the limit of that envelope: ' + d.slice(0, 200));
            assert.ok(!/Read-only demo detail/.test(d));
            run("closeSheet(true); S.detail='ro'; render()");
            click('bud-view-env:transport');
            d = dialog();
            assert.ok(/Transport/.test(d) && /€30\\.00/.test(d) && /€66\\.22/.test(d) && !/Read-only demo detail/.test(d), 'a viewer sees the figures of the envelope: ' + d);
            run("S.lang='ru'; render()"); click('bud-view-env:transport');
            assert.ok(/Сверх лимита/.test(dialog()) && !/Over the limit/.test(dialog()), 'RU: ' + dialog());
        """)

    # PC-08
    def test_a_mixed_currency_account_leads_with_its_converted_total(self):
        self.assert_script("""
            run("S.screen='capital'; render()"); click('account-page:Cash');
            const hero = q('.hero');
            assert.ok(hero.getAttribute('aria-label').startsWith('≈') && /157\\.50/.test(hero.getAttribute('aria-label')), 'the hero is the total of both units, marked: ' + hero.getAttribute('aria-label'));
            assert.ok(hero.querySelector('.approx'), 'the hero carries the estimate mark');
            const cap = flat('.cap');
            assert.equal((cap.match(/Estimate/g) || []).length, 1, 'the word Estimate appears once, in the hero caption: ' + cap);
            assert.ok(q('.cap [data-action="valuation-basis"]'), 'its detail says why');
            assert.ok(!/≈/.test(cap), 'the caption does not repeat the figure: ' + cap);
            const units = flat('[aria-label="Currency units"]') || flat('#scroll');
            assert.ok(/€140\\.00/.test(units) && /₾50\\.00/.test(units), 'the units stay below: ' + units);
            click('page-close'); click('account-page:Lari account');
            assert.ok(/2,350/.test(q('.hero').getAttribute('aria-label')) && !q('.hero .approx'), 'a single-currency account keeps its own unit');
        """)

    # PC-18
    def test_the_planning_lead_states_the_overshoot_once_and_the_pace_in_the_chart(self):
        self.assert_script("""
            run("S.screen='planning'; render()");
            const lead = q('.lead');
            const lt = lead.textContent.replace(/\\u00a0/g, ' ');
            assert.equal((lt.match(/107\\.72/g) || []).length, 1, 'the overshoot is the hero only: ' + lt);
            const ann = lead.querySelector('.pace .delta').textContent;
            assert.ok(/187\\.72/.test(ann) && /ahead/.test(ann), 'the chart labels the amount ahead of even pace (DESIGN.md section 5): ' + ann);
            const env = flat('[aria-label="Envelopes"]');
            assert.ok(/114\\.62/.test(env) && /6\\.90/.test(env) && /107\\.72/.test(env), 'the envelope total is bridged to the hero: ' + env);
            run("S.lang='ru'; render()");
            assert.ok(/сверх темпа/.test(q('.lead .pace .delta').textContent), 'RU label');
        """)

    # PC-09
    def test_plan_detail_marks_the_estimate_once_and_does_not_repeat_the_price(self):
        self.assert_script("""
            run("S.screen='planning'; render(); UI.page='plan:ps-1'; render()");
            const hero = q('.hero');
            assert.ok(hero.getAttribute('aria-label').startsWith('≈') && hero.querySelector('.approx'), 'the price of an estimated plan carries the mark: ' + hero.getAttribute('aria-label'));
            const cap = flat('.pl-head .cap');
            assert.ok(/Estimate/.test(cap), 'the hero caption names the state word: ' + cap);
            const body = flat('#scroll');
            assert.equal((body.match(/1,600\\.00/g) || []).length <= 5, true, 'the price does not appear six times: ' + (body.match(/1,600\\.00/g) || []).length);
            const est = flat('[aria-label="Estimate"]');
            assert.ok(!/1,600\\.00/.test(est) && /Own estimate/.test(est) && !/Quote/.test(est), 'the Estimate group holds the source, not the amount again: ' + est);
            const funding = flat('[aria-label="Funding"]');
            assert.ok(/Shortage/.test(funding) && !/Shortage\\s*€1,600\\.00/.test(funding), 'a shortage equal to Still to pay shows no second figure: ' + funding);
            run("UI.page=null; render()");
            const row = flat('[aria-label="Plans"]');
            assert.ok(/≈\\s?€1,600\\.00/.test(row) && !/Estimated/.test(row), 'a plan row marks the figure and does not say Estimated: ' + row);
        """)

    # PC-10
    def test_the_affordability_scenario_leads_with_the_answer_and_plain_words(self):
        self.assert_script("""
            const open = () => {
              run("UI.page=null; UI.sheet=null; S.screen='planning'; render(); UI.page='plan:ps-2'; render()");
              click('px-open:scenario|ps-2'); type('px-name', 'Pay flights in October'); click('px-review'); click('px-apply');
              click('px-scenario:ps-2|' + run("pxGet('ps-2').scenarios.at(-1).id"));
            };
            open();
            const lead = flat('.lead'), body = flat('#scroll');
            assert.ok(/needs more input: 1 input missing/.test(lead), 'with a gap the lead says what is missing, not just Incomplete: ' + lead);
            assert.ok(!/^Pay flights in October\\s*Personal\\s*Incomplete/.test(lead), lead);
            for (const jargon of ['Known projection minimum', 'Balance floor', 'Largest floor shortfall', 'Coverage gap', 'Complete stated inputs']) assert.ok(!body.includes(jargon), jargon + ' is jargon: ' + body.slice(0, 400));
            assert.ok(/Lowest balance/.test(body) && /Balance to keep/.test(body), 'plain names: ' + body.slice(0, 400));
            assert.ok(!/Debt commitment dates are missing/.test(body), 'the Family loan has a planned payment on Capital, so it is not a gap');
            assert.ok(/Missing input\\s*Payment date is missing/.test(body), 'the real gap stays: ' + body.slice(0, 500));
            run("S.lang='ru'; render()");
            assert.ok(/не хватает/.test(flat('.lead')), 'RU lead: ' + flat('.lead'));
        """)

    # PC-12
    def test_no_page_prints_a_heading_over_nothing_and_manage_commands_sit_in_the_more_menu(self):
        self.assert_script("""
            run("S.screen='capital'; render()"); click('lf-open:debt|lf-family');
            let body = flat('#scroll');
            assert.ok(!/Settlement history/.test(body), 'no settlements, no heading: ' + body);
            assert.ok(!qa('.cell').some((c) => /^(Edit|Archive)$/.test(c.querySelector('.k')?.textContent || '')), 'Edit and Archive are not cells of the page');
            click('lf-menu:debt|lf-family');
            assert.ok(q('[data-action="lf-edit:debt|lf-family"]') && q('[data-action="lf-archive:debt|lf-family"]'), 'the More menu holds Edit and Archive');
            click('lf-edit:debt|lf-family');
            assert.ok(/Edit debt/.test(dialog()), 'Edit opens the form: ' + dialog().slice(0, 80));
            run("closeSheet(true); UI.menu=null; pdPlans().forEach((p) => { p.wait = null; }); UI.page='pd-hub'; render()"); /* the fixture plan holds a started wait (R2F) */
            body = flat('#scroll');
            assert.ok(!/Outcomes/.test(body), 'a hub with no outcomes has no Outcomes heading: ' + body);
        """)

    # PC-11
    def test_goal_and_job_pages_answer_before_they_list_parameters(self):
        self.assert_script("""
            run("S.screen='planning'; render()");
            click('lf-open:goal|emergency');
            const goal = flat('#scroll');
            assert.ok(/60% of €5,000\\.00 is funded\\. €2,000\\.00 to go\\./.test(goal), 'the goal page shows its progress: ' + goal.slice(0, 300));
            assert.ok(q('.page .shr .trk'), 'with a track');
            for (const label of ['Image filename', 'Overfunding', 'Linked savings account']) assert.ok(!goal.includes(label), label + ' holds a default and is not shown: ' + goal.slice(0, 300));
            run("S.lang='ru'; render()");
            assert.ok(/Собрано 60\\s?% от 5.000,00 €|Собрано 60/.test(flat('#scroll')), 'RU progress: ' + flat('#scroll').slice(0, 200));
            run("S.lang='en'; UI.page=null; render()");
            run("lfRows('job', 'personal').length = 0"); /* the fixture holds one seeded job (R2F); this test is about a new, empty job */
            click('more'); click('lf-hub'); click('lf-list:job'); click('lf-new:job');
            type('lf-name', 'Workshop'); type('lf-rateAmount', '10.00'); click('lf-review'); click('lf-apply');
            run("UI.sheet=null; UI.page='lf-detail:job|' + lfRows('job')[0].id; render()");
            const job = flat('#scroll');
            assert.ok(/No shifts or receipts yet\\.Record shift/.test(job), 'an empty job states the state and offers the first action: ' + job);
            assert.ok(!/Gross estimate|Recorded receipts|Difference/.test(job), 'no row of zeros: ' + job);
        """)

    def test_the_value_of_a_capital_record_row_is_content_not_a_secondary_note(self):
        got = render('root-screens.html', 'screen=capital&frame=1', """
          UI.page = 'lf-detail:debt|lf-family'; render();
          const v = document.querySelector('.page .grp .cell .v'), k = document.querySelector('.page .grp .cell .k');
          return {v: getComputedStyle(v).color, k: getComputedStyle(k).color};
        """)
        self.assertEqual(got['v'], got['k'], 'the amount of a record row uses the label color: ' + json.dumps(got))

    # PC-13
    def test_charge_stream_marks_are_round_and_not_stretched(self):
        got = render('root-screens.html', 'screen=planning&frame=1', """
          document.querySelector('[data-action="sub-costs"]').click();
          const box = (e) => { const r = e.getBoundingClientRect(); return [Math.round(r.width * 10) / 10, Math.round(r.height * 10) / 10]; };
          return {ticks: [...document.querySelectorAll('.sv-tick')].map(box), marks: [...document.querySelectorAll('.sv-chg svg')].map(box), stretched: document.querySelectorAll('.sv-row svg[preserveAspectRatio="none"] circle, .sv-row svg[preserveAspectRatio="none"] path.sv-chg').length};
        """)
        self.assertGreater(len(got['ticks']), 50, json.dumps(got)[:300])
        for w, h in got['ticks']:
            self.assertAlmostEqual(w, h, delta=0.6, msg='a charge dot is round: ' + json.dumps([w, h]))
        self.assertEqual(got['stretched'], 0, 'no mark is drawn inside a stretched viewBox')
        self.assertTrue(got['marks'], 'a price change has an arrow symbol')
        for w, h in got['marks']:  # the mark is an arrow symbol and the new price as text (DESIGN.md, 2026-10-14)
            self.assertLessEqual(w, 2 * h + 0.5, 'the price-change arrow keeps its proportions: ' + json.dumps([w, h]))

    # PC-14
    def test_radial_plot_labels_are_44_pt_targets_and_its_ticks_scale_with_the_text(self):
        for size, want in (('L', 12), ('xxL', 15)):
            got = render('root-screens.html', 'screen=planning&frame=1&size=' + size, """
              document.querySelector('[data-action="sub-costs"]').click();
              const lbl = [...document.querySelectorAll('.rd-lbl')].map((e) => { const r = e.getBoundingClientRect(); return [Math.round(r.width), Math.round(r.height)]; });
              const tick = [...document.querySelectorAll('.rd-tick')].map((e) => ({t: e.textContent, px: parseFloat(getComputedStyle(e).fontSize)}));
              return {lbl, tick, svgText: document.querySelectorAll('.sc-chart svg text').length};
            """)
            self.assertEqual(len(got['lbl']), 12, json.dumps(got)[:200])
            for w, h in got['lbl']:
                self.assertGreaterEqual(min(w, h), 44, size + ': a spoke label is a 44 pt target: ' + json.dumps([w, h]))
            self.assertEqual((len(got['tick']), got['svgText']), (3, 0), size + ': three HTML ticks, none in the svg: ' + json.dumps(got))
            for tick in got['tick']:
                self.assertGreaterEqual(tick['px'], want, size + ': the tick text follows the text size: ' + json.dumps(tick))

    def test_the_radial_readout_does_not_name_one_of_several_equal_months_as_the_largest(self):
        self.assert_script("""
            for (const lang of ['en', 'ru']) {
              run("UI.page=null; UI.sheet=null; S.lang='" + lang + "'; S.screen='planning'; render()"); click('sub-costs');
              const read = flat('#sc-readout');
              assert.ok(!/Largest in|Больше всего: /.test(read), lang + ': no arbitrary month: ' + read);
              assert.ok(/11 (months share|месяц)/.test(read) && /65[.,]87/.test(read), lang + ': it says that 11 months share the largest amount: ' + read);
            }
        """)

    # PC-15
    def test_converted_positions_on_the_capital_records_page_carry_the_estimate_mark(self):
        self.assert_script("""
            run("S.screen='capital'; render()"); run("UI.page='lf-capital'; render()");
            const body = flat('#scroll');
            assert.ok(/Cash\\s*≈\\s?€157\\.50/.test(body) && /Lari account\\s*≈\\s?€822\\.50/.test(body), 'converted accounts carry the mark: ' + body.slice(0, 300));
            assert.ok(/Everyday\\s*€2,180\\.00/.test(body) && !/≈\\s?€2,180/.test(body), 'a euro account does not');
            assert.ok(q('.hero .approx'), 'the net worth that sums them carries it too');
        """)

    # PC-16
    def test_a_debt_looks_the_same_on_capital_and_on_the_debt_list(self):
        self.assert_script("""
            run("S.screen='capital'; render()");
            const header = flat('[aria-label="Debts"] .sh');
            assert.ok(!/€/.test(header), 'the Liabilities total is in the lead and is not repeated on the only section under it (the figure appears once): ' + header);
            const capRow = qa('[data-detail-key="debt:Family loan"]')[0] || q('[data-action="lf-open:debt|lf-family"]');
            const capText = capRow.textContent.replace(/\\u00a0/g, ' ');
            run("UI.page=null; render(); UI.page='lf-list:debt'; render()");
            const row = q('[data-action="lf-open:debt|lf-family"]');
            const listText = row.textContent.replace(/\\u00a0/g, ' ');
            assert.ok(row.querySelector('.g'), 'the list row has the debt icon');
            assert.ok(/Next €250\\.00 on 15 Oct · 6 payments left/.test(listText) && /Next €250\\.00 on 15 Oct · 6 payments left/.test(capText), 'the same line on both: ' + listText + ' | ' + capText);
            assert.ok(/€1,500\\.00/.test(listText) && /€1,500\\.00/.test(capText));
        """)

    # PC-17
    def test_the_envelope_status_uses_the_design_wording(self):
        self.assert_script("""
            run("S.screen='planning'; render()");
            const groceries = flat('[data-detail-key="envelope:groceries"]');
            assert.ok(/Ahead of even pace · ≈\\s?€243\\.10 of €250\\.00/.test(groceries), 'DESIGN.md section 5 words it Ahead of even pace: ' + groceries);
            run("S.lang='ru'; render()");
            assert.ok(/Быстрее равномерного темпа/.test(flat('[data-detail-key="envelope:groceries"]')), 'RU: ' + flat('[data-detail-key="envelope:groceries"]'));
        """)

    # PC-19
    def test_the_subscription_search_is_the_plans_search_pill(self):
        self.assert_script("""
            run("S.screen='planning'; render(); subOpenList()");
            const pill = q('.px-search');
            assert.ok(pill && pill.querySelector('input#sub-list-q') && pill.querySelector('input').getAttribute('placeholder') === 'Search subscriptions', 'the list reuses the Plans search pill');
            assert.ok(!q('label.rec-cur-q'), 'no unstyled box');
            type('sub-list-q', 'music');
            assert.ok(/Music streaming/.test(flat('#sub-list-res')) && !/Internet/.test(flat('#sub-list-res')), 'typing still filters: ' + flat('#sub-list-res'));
        """)

    # PC-21
    def test_russian_fixtures_use_russian_names_and_a_price_quote_is_not_an_offer(self):
        self.assert_script("""
            run("S.lang='ru'; S.screen='planning'; render()");
            const plan = flat('#scroll');
            for (const en of ['Weekly groceries', 'Music streaming', 'Video streaming', 'Mobile plan', 'Rent', 'Gym']) assert.ok(!plan.includes(en), en + ' is a seeded fixture name and shows in Russian: ' + plan.slice(0, 200));
            for (const ru of ['Продукты на неделю', 'Аренда', 'Спортзал', 'Мобильный тариф']) assert.ok(plan.includes(ru), ru + ' is shown');
            assert.equal(run("tr('Quote')"), 'Предложение продавца', 'a price quote is the seller offer, not a bare "Предложение"');
            run("S.lang='en'; UI.page=null; render()");
            assert.ok(/Weekly groceries/.test(flat('#scroll')) && /Music streaming/.test(flat('#scroll')), 'English keeps the seed names');
        """)

    # PC-22
    def test_the_month_grid_total_names_the_days_it_covers(self):
        self.assert_script("""
            run("S.screen='planning'; render()"); click('agenda-expand');
            const cap = flat('#sheet .cap, [role="dialog"] .cap');
            assert.ok(/Planned · 24–30 Sep · 2 items/.test(cap), 'the total under September covers 24 to 30 Sep, and says so: ' + cap);
            run("closeSheet(true); S.lang='ru'; render()"); click('agenda-expand');
            assert.ok(/Запланировано · 24–30 сент\\. · 2 платежа/.test(flat('[role="dialog"] .cap')), 'RU: ' + flat('[role="dialog"] .cap'));
        """)

    # PC-23
    def test_paid_from_rows_use_the_account_icons(self):
        self.assert_script("""
            run("S.screen='planning'; render(); UI.page='sub-review'; render()");
            const rows = qa('[aria-label="Paid from"] .cell');
            assert.equal(rows.length, 2, 'two accounts pay the subscriptions');
            const lead = (r) => r.querySelector('.ic').innerHTML;
            assert.equal(lead(rows[0]), run("lc('landmark')"), 'Everyday uses its bank icon');
            assert.equal(lead(rows[1]), run("lc('credit-card')"), 'Credit card uses the card icon');
            assert.ok(!rows.some((r) => lead(r).includes(run("sf('tag')").slice(0, 80))), 'no tag glyph');
        """)

    # Critic, Planning copy: the count (the status line of a planned row is declined, see evidence.md)
    def test_a_plan_count_shows_only_when_it_cuts_the_list(self):
        self.assert_script("""
            run("S.screen='planning'; render()");
            const plans = flat('[aria-label="Plans"]');
            assert.ok(!/\\b2 of 2\\b/.test(plans), 'a count that cuts nothing is noise: ' + plans);
            assert.ok(/3 of 5/.test(flat('[aria-label="Subscriptions"]')), 'a list that cuts keeps its count');
            run("S.lang='ru'; render()");
        """)

    # Critic, Capital chart
    def test_the_net_worth_chart_marks_the_open_month_and_does_not_label_the_band_by_name_alone(self):
        self.assert_script("""
            run("S.screen='capital'; render()");
            const svg = q('.capital-history svg.line');
            const deltas = qa('.capital-history svg.line text.delta').map((t) => t.textContent.replace(/\\u00a0/g, ' '));
            assert.ok(deltas.length >= 2, 'monthly changes are drawn: ' + deltas.join('|'));
            assert.ok(/so far$/.test(deltas.at(-1)), 'the open month is marked: ' + deltas.join('|'));
            assert.ok(!deltas.slice(0, -1).some((d) => /so far/.test(d)), 'only the open month: ' + deltas.join('|'));
            const labels = qa('.capital-history svg.line text.lbl').map((t) => t.textContent);
            assert.ok(!labels.includes('Liabilities'), 'a bare name on the band is not a label: ' + labels.join('|'));
            const legend = flat('.chart-foot');
            assert.ok(/change per month/.test(legend), 'the unit stays named once: ' + legend);
            run("S.lang='ru'; render()");
            assert.ok(/пока/.test(qa('.capital-history svg.line text.delta').at(-1).textContent), 'RU open month');
        """)

    # Critic, Capital labels
    def test_capital_labels_name_their_noun_keep_the_hierarchy_and_put_the_date_in_the_caption(self):
        self.assert_script("""
            run("S.screen='capital'; render()");
            const debt = flat('[data-detail-key="debt:Family loan"]');
            assert.ok(/Next €250\\.00 on 15 Oct · 6 payments left/.test(debt), 'a count has its noun: ' + debt);
            const lead = q('.lead');
            assert.ok(!lead.querySelector('.trow .asof') && !lead.querySelector('.asof'), 'the date does not float under the Add capsule');
            assert.ok(/Net worth.*As of 24 Sep/.test(flat('.lead .cap')), 'it sits in the caption: ' + flat('.lead .cap'));
            run("S.lang='ru'; render()");
            assert.ok(/осталось: 6 платежей/.test(flat('[data-detail-key="debt:Family loan"]')), 'RU: ' + flat('[data-detail-key="debt:Family loan"]'));
        """)

    def test_a_group_label_is_not_smaller_than_the_section_titles_under_it(self):
        got = render('root-screens.html', 'screen=capital&frame=1', """
          const size = (e) => parseFloat(getComputedStyle(e).fontSize);
          const group = document.querySelector('.bs-head .bs-name'), section = document.querySelector('.bs-head ~ .sec .sh h2');
          return {group: size(group), section: size(section), gw: getComputedStyle(group).fontWeight};
        """)
        self.assertGreater(got['group'], got['section'], 'the group label leads the section titles: ' + json.dumps(got))

    # PC-26
    def test_planning_add_offers_the_plan_entries_before_the_record_extras(self):
        self.assert_script("""
            run("S.screen='planning'; render()"); click('add');
            const d = dialog();
            assert.ok(/Plan ahead/.test(d) && /New purchase/.test(d) && /Subscription/.test(d), 'the Add chooser of Planning offers a plan and a subscription: ' + d.slice(0, 400));
            assert.ok(d.indexOf('Plan ahead') < d.indexOf('Drafts') && d.indexOf('Plan ahead') < d.indexOf('Repeat recent'), 'before the record extras, not below the fold: ' + d.indexOf('Plan ahead') + ' ' + d.indexOf('Drafts'));
        """)

    # PC-27
    def test_upcoming_opens_on_the_next_day_with_payments(self):
        self.assert_script("""
            run("S.screen='planning'; render()");
            const agenda = flat('#planning-agenda');
            assert.ok(!/^\\s*Thu 24 Sep\\s*No planned payment on this day/.test(agenda), 'the first content is not an empty day: ' + agenda.slice(0, 160));
            assert.equal(q('[data-day="2026-09-26"]').getAttribute('aria-pressed'), 'true', 'the next day with items is selected');
            assert.equal(q('[data-day="2026-09-24"]').getAttribute('aria-pressed'), 'false', 'today stays marked but is not the selection');
            click('agenda-day:2026-09-24');
            assert.ok(/Thu 24 Sep\\s*No planned payment on this day/.test(flat('#planning-agenda')), 'a person can still pick an empty day');
            run("resetTransient(); render()");
            assert.equal(q('[data-day="2026-09-26"]').getAttribute('aria-pressed'), 'true', 'a reset returns to the automatic selection');
        """)

    # PC-28
    def test_the_plans_page_puts_search_and_filters_in_one_row(self):
        self.assert_script("""
            run("S.screen='planning'; render()"); click('more'); click('pln-open');
            const row = q('.px-searchrow');
            assert.ok(row && row.querySelector('#px-search') && row.querySelector('[data-action="px-filters"]'), 'search and the filters control share one row');
            assert.ok(!qa('.cell').some((c) => /^Filters$/.test(c.querySelector('.k')?.textContent || '')), 'no separate Filters cell stacked under the search');
            assert.equal(row.querySelector('[data-action="px-filters"]').getAttribute('aria-label'), 'Filters');
        """)

    # PC-29
    def test_every_price_step_names_its_date(self):
        self.assert_script("""
            run("S.screen='planning'; render(); UI.page='subscription:Video streaming'; render()");
            const labels = qa('.sw-price text.sw-pl').map((t) => t.textContent.replace(/\\u00a0/g, ' '));
            assert.equal(labels.length, 2, 'two steps: ' + labels.join('|'));
            assert.ok(/22 Nov/.test(labels[1]) && /15\\.99/.test(labels[1]), 'the price change names its date: ' + labels.join('|'));
            run("S.lang='ru'; render()");
            assert.ok(/22 нояб/.test(qa('.sw-price text.sw-pl')[1].textContent), 'RU');
        """)

    # PC-30
    def test_an_empty_capital_list_offers_the_next_step_and_hides_the_archive_toggle(self):
        self.assert_script("""
            run("lfRows('job', 'personal').length = 0; S.screen='capital'; render()"); /* the fixture holds one seeded job (R2F); this test is about the empty list */
            click('more'); click('lf-hub'); click('lf-list:job');
            let body = flat('#scroll');
            assert.ok(/No records yet\\./.test(body) && !/Add a job to/.test(body), 'the empty state states the state; the button names the step: ' + body);
            assert.ok(!/Include archived/.test(body), 'a toggle that filters nothing is not shown: ' + body);
            assert.ok(q('[data-action="lf-new:job"]'), 'and the add command is there');
            run("S.lang='ru'; render()");
            assert.ok(/Записей пока нет\\./.test(flat('#scroll')) && !/Добавьте работу/.test(flat('#scroll')), 'RU: ' + flat('#scroll'));
            run("S.lang='en'; render()");
        """)

    # CC-09, CC-19 (hand-off of the catalogs lane): the sticker pill has an edge, and every chip style sits on one baseline
    EDGE_HELPERS = """const rgba = (c) => { if (c.startsWith('color(')) { const m = c.match(/color\\(srgb ([^)]+)\\)/)[1].split(/[ \\/]+/).map(Number); return { r: m[0] * 255, g: m[1] * 255, b: m[2] * 255, a: m.length > 3 ? m[3] : 1 }; } const m = c.match(/rgba?\\(([^)]+)\\)/)[1].split(/[ ,\\/]+/).map(Number); return { r: m[0], g: m[1], b: m[2], a: m.length > 3 ? m[3] : 1 }; };
const over = (top, under) => ({ r: top.r * top.a + under.r * (1 - top.a), g: top.g * top.a + under.g * (1 - top.a), b: top.b * top.a + under.b * (1 - top.a), a: 1 });
const lum = (c) => { const f = (v) => { v /= 255; return v <= 0.03928 ? v / 12.92 : ((v + 0.055) / 1.055) ** 2.4; }; return 0.2126 * f(c.r) + 0.7152 * f(c.g) + 0.0722 * f(c.b); };
const ratio = (a, b) => { const [x, y] = [lum(a), lum(b)].sort((p, q) => q - p); return (x + 0.05) / (y + 0.05); };
"""
    BASE_JS = r"""
const ctx = document.createElement('canvas').getContext('2d');
const base = (node, last) => { const cs = getComputedStyle(node.parentElement); ctx.font = `${cs.fontWeight} ${cs.fontSize} ${cs.fontFamily}`;
  const r = document.createRange(); r.selectNodeContents(node); const rects = r.getClientRects(); return (last ? rects[rects.length - 1] : rects[0]).top + ctx.measureText('Hx').fontBoundingBoxAscent; };
const firstText = (el) => { const w = document.createTreeWalker(el, NodeFilter.SHOW_TEXT); let n; while ((n = w.nextNode())) { if (n.textContent.trim()) return n; } return null; };
const host = document.querySelector('.lead'); const out = {};
for (const chips of ['sticker', 'flat']) {
  S.chips = chips;
  for (const [k, id] of [['category', 'housing'], ['account', {kind:'account', name:'Everyday', icon:'landmark'}], ['trip', {kind:'trip', name:'Tbilisi trip', icon:'luggage'}]]) {
    const p = document.createElement('p'); p.className = 'sent'; p.style.width = '420px';
    p.innerHTML = 'Spent on ' + echip(id) + ' today';
    host.appendChild(p);
    const chip = p.querySelector('.chip:not(.plain)');
    out[chips + ':' + k] = chip.previousSibling ? +(base(firstText(chip.querySelector('.cx-nm') || chip), false) - base(chip.previousSibling, true)).toFixed(2) : null;
  }
}
return out;"""

    def test_every_root_chip_style_sits_on_the_baseline_of_its_sentence(self):
        got = render('root-screens.html', 'screen=overview&frame=1', self.BASE_JS)
        self.assertEqual(len(got), 6, got)
        for case, offset in got.items():
            self.assertLessEqual(abs(offset), 0.6, 'the chip text sits on the sentence baseline: ' + json.dumps(got))

    def test_the_white_sticker_pill_on_paper_has_a_drawn_edge_in_light_and_dark(self):
        for mode in ('light', 'dark'):
            got = render('root-screens.html', 'screen=overview&frame=1&mode=' + mode, self.EDGE_HELPERS + """
              const lead = document.querySelector('.lead'), chip = lead.querySelector('.sent .chip:not(.plain)');
              const cs = getComputedStyle(chip), ground = rgba(getComputedStyle(lead).backgroundColor);
              const line = cs.boxShadow.match(/(rgba?|color)\\([^)]*\\)/);
              const pill = over(rgba(cs.backgroundColor), ground), edge = over(rgba(line ? line[0] : 'rgba(0, 0, 0, 0)'), ground);
              return {shadow: cs.boxShadow, cls: chip.className, edgeToPill: +ratio(edge, pill).toFixed(2), edgeToGround: +ratio(edge, ground).toFixed(2)};
            """)
            self.assertIn('inset', got['shadow'], mode + ': ' + json.dumps(got))
            self.assertGreaterEqual(got['edgeToPill'], 1.2, mode + ': ' + json.dumps(got))
            self.assertGreaterEqual(got['edgeToGround'], 1.4, mode + ': ' + json.dumps(got))

    # CC-18 (hand-off of the catalogs lane)
    def test_every_lari_sign_is_its_own_span_with_the_system_font_and_a_gap(self):
        got = render('root-screens.html', 'screen=capital&frame=1', """
          const bare = [], spans = [];
          const walk = () => { const w = document.createTreeWalker(document.querySelector('#stage .app'), NodeFilter.SHOW_TEXT); let n;
            while ((n = w.nextNode())) { if (!n.nodeValue.includes('₾')) continue; const p = n.parentElement; if (p.classList.contains('lari') && n.nodeValue === '₾') spans.push(p); else bare.push(n.nodeValue.slice(0, 20)); } };
          walk();
          const first = spans[0], cs = first && getComputedStyle(first);
          const early = {bare: bare.slice(), n: spans.length, family: cs && cs.fontFamily.split(',')[0].replace(/"/g, ''), gap: cs && parseFloat(cs.marginRight) / parseFloat(cs.fontSize)};
          UI.page = 'account:Cash'; render();
          bare.length = 0; spans.length = 0; walk();
          return {early, later: {bare: bare.slice(), n: spans.length}};
        """)
        self.assertEqual(got['early']['bare'], [], json.dumps(got))
        self.assertGreaterEqual(got['early']['n'], 2, json.dumps(got))
        self.assertNotEqual(got['early']['family'], 'Geist', json.dumps(got))
        self.assertGreaterEqual(got['early']['gap'], 0.05, json.dumps(got))
        self.assertEqual(got['later']['bare'], [], json.dumps(got))
        self.assertGreaterEqual(got['later']['n'], 1, json.dumps(got))

    # CC-12 (hand-off of the catalogs lane): the hidden summary sentences are full sentences
    def test_the_hidden_summary_sentences_are_full_sentences_in_english_and_russian(self):
        self.assert_script("""
            run("hiddenAmounts = true; S.screen='overview'; render()");
            assert.equal(flat('.lead .sent-hidden').trim(), 'Amounts are hidden, so the cash flow for 1–24 Sep is not shown.');
            run("S.screen='capital'; render()");
            assert.equal(flat('.lead .sent-hidden').trim(), 'Amounts are hidden, so the net worth as of 24 Sep is not shown.');
            run("S.screen='planning'; render()");
            assert.ok(/^Amounts are hidden, so the spending against the limit through 24 Sep is not shown\\. \\d+ days? left\\.$/.test(flat('.lead .sent-hidden').trim()), flat('.lead .sent-hidden'));
            run("S.lang='ru'; S.screen='overview'; render()");
            assert.equal(flat('.lead .sent-hidden').trim(), 'Суммы скрыты, поэтому движение денег за 1–24 сент. не показано.');
            run("S.screen='capital'; render()");
            assert.equal(flat('.lead .sent-hidden').trim(), 'Суммы скрыты, поэтому чистый капитал на 24 сентября не показан.');
        """)

    # Owner decision 4 of 2026-10-14 on the Capital hero
    def test_the_capital_hero_carries_the_estimate_mark(self):
        self.assert_script("""
            run("S.screen='capital'; render()");
            const hero = q('.lead .hero');
            assert.ok(hero.getAttribute('aria-label').startsWith('≈') && hero.querySelector('.approx'), 'net worth is an estimate: ' + hero.getAttribute('aria-label'));
            assert.equal((flat('.lead .cap').match(/Estimate/g) || []).length, 1, 'the word stays once in the caption');
        """)

    # PC-25 (and the critic): content never shows under the status bar once the page has scrolled
    def test_the_scroll_edge_is_full_as_soon_as_the_page_has_scrolled_far(self):
        got = render('root-screens.html', 'screen=capital&frame=1', """
          const sc = document.getElementById('scroll'), app = sc.parentElement, edge = app.querySelector(':scope > .edge');
          const at = (y) => { sc.scrollTop = y; sc.dispatchEvent(new Event('scroll')); return +getComputedStyle(edge).opacity; };
          return {top: at(0), start: at(12), far: at(820), back: at(0)};
        """)
        self.assertEqual(got['far'], 1, 'one frame after a jump the band already covers the status bar: ' + json.dumps(got))
        self.assertEqual(got['top'], 0, json.dumps(got))
        self.assertEqual(got['back'], 0, json.dumps(got))
        self.assertTrue(0 < got['start'] < 1, 'the band eases in with the scroll distance: ' + json.dumps(got))


if __name__ == "__main__":
    unittest.main()
