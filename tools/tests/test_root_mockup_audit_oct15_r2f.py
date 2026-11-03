"""Design audit round 2 of 2026-10-15, flows and sheets (R2F): template checks of the fixes; this does not render a browser."""
import json
from decimal import Decimal
import os
import pathlib
import subprocess
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
MOCKUP = pathlib.Path(os.environ.get("MOCKUP_PATH", ROOT / "docs/design/mockups/root-screens.html"))
RUNTIME = ROOT / "tools/tests/mockup_runtime.cjs"
PRELUDE = """
const q = (s) => page.document.querySelector(s), qa = (s) => page.document.querySelectorAll(s);
const run = (s) => page.run(s);
const click = (a) => { const el = q('[data-action="' + a + '"]'); assert.ok(el, 'no control for ' + a); el.click(); };
const text = (s) => { const el = q(s); assert.ok(el, 'no element for ' + s); return el.textContent; };
const flat = (s) => text(s).replace(/\\u00a0/g, ' ');
const dialog = () => flat('[role="dialog"]');
"""


def run_script(script, boot="page.run('render()'); "):
    return subprocess.run(
        ["node", "-e", "const assert = require('node:assert/strict'); "
         f"const {{loadMockup}} = require({json.dumps(str(RUNTIME))}); "
         f"const page = loadMockup({json.dumps(str(MOCKUP))}); " + boot + PRELUDE + script],
        cwd=ROOT, capture_output=True, text=True, check=False, timeout=90,
    )


class AuditOct15FlowsTests(unittest.TestCase):
    def assert_script(self, script, boot="page.run('render()'); "):
        result = run_script(script, boot)
        self.assertEqual(result.returncode, 0, result.stderr + result.stdout)
        return result.stdout

    # R2F-01: a read-only space draws no editing control, so no Cover action
    def test_read_only_planning_has_no_cover_action(self):
        self.assert_script("""
            run("S.screen='planning'; S.detail='rw'; render()");
            assert.ok(qa('[data-action^="cover:"]').length >= 2, 'the editable space offers Cover on the over envelopes');
            run("S.detail='ro'; render()");
            assert.equal(qa('[data-action^="cover:"]').length, 0, 'no Cover action in a read-only space');
        """)

    # R2F-07: one status line under the space label says why Add is missing (DESIGN.md section 13)
    def test_read_only_root_screens_state_the_reason(self):
        self.assert_script("""
            for (const screen of ['overview', 'transactions', 'planning', 'capital']) {
              run("S.detail='rw'; S.screen='" + screen + "'; render()");
              assert.equal(qa('.rostat').length, 0, screen + ' editable: no status line');
              run("S.detail='ro'; render()");
              assert.equal(qa('.rostat').length, 1, screen + ' read-only: one status line');
              assert.ok(/Read-only space/.test(flat('.rostat')), flat('.rostat'));
            }
            run("S.lang='ru'; render()");
            assert.ok(/Только для чтения|только для чтения/.test(flat('.rostat')), flat('.rostat'));
        """)

    # R2F-04: Anna's 10.00 is a repayment to the owner who paid the whole trip, so the row never says she paid it
    def test_trip_member_repayment_reads_paid_back(self):
        self.assert_script("""
            run("UI.page='trip'; render()");
            const members = flat('#scroll');
            assert.ok(/You.*Owner · paid €48\\.03 · share €24\\.01/.test(members), 'the owner paid the whole trip: ' + members.slice(-600));
            assert.ok(/Member · paid back €10\\.00 · share €24\\.02/.test(members), 'a repayment is paid back, not paid');
            assert.ok(!/Member · paid €10/.test(members));
            run("S.lang='ru'; render()");
            assert.ok(/Участник · возвращено 10,00\\s?€ · доля 24,02\\s?€/.test(flat('#scroll')) || /возвращено/.test(flat('#scroll')), flat('#scroll').slice(-500));
        """)

    # R2F-20: the join preview is a card (space, role, rights) with Join and Decline under it and an empty link field below
    def test_join_preview_leads_with_the_card_and_clears_the_field(self):
        self.assert_script("""
            run("stSetSpaces('persisted'); render()");
            click('st-open'); click('st-join');
            q('#st-join-link').value = 'veyrandi://join/studio'; click('st-join-preview');
            const html = q('[role="dialog"]').innerHTML, body = dialog();
            assert.ok(body.includes('You join as Viewer'), body);
            assert.ok(!/Link checked|ends studio|veyrandi:\\/\\/join/.test(body), 'no token read-out: ' + body);
            assert.ok(html.indexOf('st-invite') < html.indexOf('st-join-accept'), 'the card comes before Join');
            assert.ok(html.indexOf('st-join-accept') < html.indexOf('st-join-link'), 'Join and Decline come before the link field');
            assert.equal(q('#st-join-link').value, '', 'the checked link leaves the field empty');
            run("S.lang='ru'; render()");
            assert.ok(/Ваша роль: [А-Яа-я]+/.test(dialog()), dialog());
        """)

    # R2F-21: a person who cannot invite sees no invitation links; each member row names the role only
    def test_viewer_members_page_hides_invitations_and_repeated_rights(self):
        self.assert_script("""
            run("stSetSpaces('persisted'); stSpace('home').members.find((x) => x.id === 'you').role = 'Viewer'; ST.space = 'home'; render()");
            click('st-open'); click('st-page:members');
            const body = dialog();
            assert.ok(!/Invitation link|Invitations|#1|expires/.test(body), 'a viewer sees no invitation: ' + body);
            assert.ok(!/Can read records|Can add records/.test(body), 'member rows state the role only: ' + body);
            assert.ok(/Anna.*Editor/.test(body) && /Lev.*Viewer/.test(body), body);
            click('close');
            run("stSpace('home').members.find((x) => x.id === 'you').role = 'Owner'; render()");
            click('st-open'); click('st-page:members');
            assert.ok(/Invitations/.test(dialog()) && /Invitation 1/.test(dialog()), 'the owner still manages invitations');
        """)

    # R2F-26: each side of a sync conflict shows the value both started from and when it changed
    def test_sync_conflict_rows_show_the_earlier_value_and_time(self):
        self.assert_script("""
            run("ST.sync = 'conflict'; render()");
            click('st-open'); click('st-page:sync');
            const body = dialog();
            assert.ok(/You.*was €1,150\\.00 · changed 23 Sep, 18:10.*€1,250\\.00/.test(body), body);
            assert.ok(/Anna.*was €1,150\\.00 · changed 23 Sep, 18:32.*€1,200\\.00/.test(body), body);
            run("hiddenAmounts = true; render()");
            click('st-open'); click('st-page:sync');
            assert.ok(!/1,150|1,250|1,200/.test(dialog()), 'hidden mode masks the earlier value: ' + dialog());
        """)

    # R2F-02, R2F-03, R2F-23: the job detail never mixes gross and net, shows dates in the app format, and names the job
    def test_job_detail_separates_gross_net_and_receipts(self):
        # independent expectation: (7.5 + 6 + 8.25) paid hours at 25.00 an hour, 20 percent deductions
        hours = Decimal("7.5") + Decimal("6") + Decimal("8.25")
        gross = hours * Decimal("25.00")
        net = gross * Decimal("0.8")
        self.assertEqual((gross, net, gross - net), (Decimal("543.75"), Decimal("435.00"), Decimal("108.75")))
        self.assert_script("""
            run("UI.page='lf-detail:job|lf-studio'; render()");
            const body = flat('#scroll');
            assert.ok(/Gross pay\\s*≈ €543\\.75/.test(body) && /Deductions\\s*≈ −€108\\.75/.test(body) && /Net pay\\s*≈ €435\\.00/.test(body), body); // R3B-07: renamed, and the deductions are signed
            assert.ok(/Recorded receipts\\s*€0\\.00/.test(body) && !/Still to receive/.test(body), body); // R3B-07: nothing to receive against before a receipt
            assert.ok(!/Difference/.test(body), 'no difference that mixes gross and net');
            assert.ok(q('.hero .approx'), 'the hero carries the estimate mark');
            assert.ok(body.includes('Net pay · 15–22 Sep · Estimate'), 'the caption names the period and says Estimate once: ' + body);
            assert.ok(/Tue 15 Sep, 09:00 to 17:00\\s*7\\.5 h · net after deductions\\s*≈ €150\\.00/.test(body) && /Tue 22 Sep, 09:00 to 18:00\\s*8\\.25 h · net after deductions\\s*≈ €165\\.00/.test(body), body);
            assert.ok(!/\\d{4}-\\d{2}-\\d{2}T/.test(body), 'no ISO time in the page');
            assert.equal(q('.toolbar .ttl b').textContent, 'Studio shifts', 'the inline title is the job');
            run("UI.page='lf-list:job'; render()");
            assert.ok(/Studio shifts\\s*Net pay · 15–22 Sep.*≈ €435\\.00/.test(flat('#scroll')), flat('#scroll'));
            run("S.lang='ru'; UI.page='lf-detail:job|lf-studio'; render()");
            assert.ok(/Смены в студии/.test(flat('#scroll')) && /вт, 15 сент\\., 09:00 до 17:00/.test(flat('#scroll')), flat('#scroll'));
        """)

    # R2F-08, R2F-09: a shift asks only for what its pay basis uses, in grouped rows with a native date picker
    def test_shift_form_follows_the_pay_basis_in_grouped_rows(self):
        self.assert_script("""
            run("UI.page='lf-detail:job|lf-studio'; render()"); run("ACTION_HANDLERS['lf-action']('shift|lf-studio')");
            const ids = () => qa('.fcell input, .fcell select').map((x) => x.id);
            assert.deepEqual(ids(), ['lf-start', 'lf-end', 'lf-break', 'lf-overtime', 'lf-multiplier', 'lf-note']);
            assert.equal(q('#lf-start').getAttribute('type'), 'datetime-local');
            assert.equal(q('#lf-start').getAttribute('step'), null, 'the picker shows no seconds');
            assert.ok(!qa('.rec-field').length, 'no plain label-over-field rows');
            assert.ok(/More options/.test(dialog()) && !/UTC/.test(dialog()), dialog());
            run("closeSheet(true); LF.draft = null; lfRows('job', 'personal').push({ id: 'lf-piece', key: 'personal', name: 'Pieces', cur: 'EUR', terms: [{ date: '2026-09-01', amount: 500, deduction: 0, basis: 'piece', cur: 'EUR', hours: null }], order: 1, note: '', shifts: [], receipts: [], rev: 0 }); ACTION_HANDLERS['lf-action']('shift|lf-piece')");
            assert.deepEqual(ids(), ['lf-start', 'lf-end', 'lf-break', 'lf-pieces', 'lf-note']);
            run("closeSheet(true); LF.draft = null; lfRows('job', 'personal').push({ id: 'lf-fixed', key: 'personal', name: 'Fixed', cur: 'EUR', terms: [{ date: '2026-09-01', amount: 5000, deduction: 0, basis: 'fixed', cur: 'EUR', hours: null }], order: 2, note: '', shifts: [], receipts: [], rev: 0 }); ACTION_HANDLERS['lf-action']('shift|lf-fixed')");
            assert.deepEqual(ids(), ['lf-start', 'lf-end', 'lf-break', 'lf-periods', 'lf-note']);
        """)

    # R2F-08, R2F-09: the purchase check is one grouped form; Decide now starts with no decision and shows days only for Wait longer
    def test_purchase_forms_are_grouped_and_ask_only_what_applies(self):
        self.assert_script("""
            run("UI.page='pd-plan:ps-1'; render()"); run("ACTION_HANDLERS['pd-check']()");
            assert.ok(!qa('.rec-field').length && qa('.fcell').length >= 8, 'grouped rows');
            const more = dialog().split('More options')[1] || '';
            assert.ok(/Product link/.test(more) && /Note/.test(more) && !/optional/.test(dialog()), dialog());
            run("closeSheet(true); PD.draft = null; ACTION_HANDLERS['pd-decide']('ps-1')");
            assert.equal(q('#pd-outcome').value, '', 'no decision is preselected');
            assert.ok(!q('#pd-extra'), 'no extra days before Wait longer');
            assert.ok(/Choose a decision/.test(dialog()), 'Review waits for a choice: ' + dialog());
            q('#pd-outcome').value = 'extend'; run("REC_FIELD['pd-outcome'](document.getElementById('pd-outcome'))");
            assert.ok(q('#pd-extra'), 'the days appear for Wait longer');
        """)

    # R2F-09: Compare plan options needs two options
    def test_compare_options_needs_two_options(self):
        self.assert_script("""
            run("UI.page='plan:ps-1'; render()");
            assert.ok(q('[data-action="px-open:compare|ps-1"]'), 'the fixture plan has two options');
            run("pxGet('ps-1').options.pop(); render()");
            assert.ok(!q('[data-action="px-open:compare|ps-1"]') && q('[data-action="px-open:option|ps-1"]'), 'one option: no comparison, Add option stays');
            run("pxGet('ps-1').options.length = 0; render()");
            assert.ok(!q('[data-action="px-open:compare|ps-1"]'));
        """)

    # R2F-11, R2F-22: the plan page carries its own facts; the hub leads with the state and shows no zero figures
    def test_purchase_plan_page_and_hub(self):
        self.assert_script("""
            run("UI.page='pd-plan:ps-1'; render()");
            const plan = flat('#scroll');
            assert.ok(q('.hero .approx') && /Estimate · Purchase price/.test(plan), 'the price is marked and captioned: ' + plan);
            assert.ok(!/Not spent|Moved to goals/.test(plan), 'the hub totals stay on the hub');
            assert.ok(/Started\\s*Tue 22 Sep, 09:00/.test(plan) && /Wait until\\s*Tue 29 Sep, 09:00/.test(plan), plan);
            assert.ok(!/\\d{4}-\\d{2}-\\d{2}T/.test(plan));
            run("UI.page='pd-hub'; render()");
            const hub = flat('#scroll');
            assert.ok(/1 purchase waiting · next ends Tue 29 Sep/.test(hub), hub);
            assert.ok(!/€0\\.00/.test(hub), 'no zero figures before a decision: ' + hub);
            run("pdPlans()[0].wait = null; render()");
            assert.ok(/Nothing waiting/.test(flat('#scroll')));
            run("UI.page='pd-reviews'; render()");
            assert.ok(/Review on (Mon|Tue|Wed|Thu|Fri|Sat|Sun) \\d+ Oct/.test(flat('#scroll')), 'review date in the app format: ' + flat('#scroll'));
        """)

    # R2F-27: Buy now and Decide now keep the medium detent; the long purchase form stays large. The Buy now list header names the choice.
    def test_short_purchase_sheets_are_not_large_and_buy_now_explains_itself(self):
        self.assert_script("""
            const large = (mode) => run("PD.draft = { mode: '" + mode + "' }; recLarge({ key: 'pd:form' })");
            assert.equal(large('check'), true, 'the check form is long');
            assert.equal(large('buy'), false, 'Buy now is short');
            assert.equal(large('decide'), false, 'Decide now is short');
            run("PD.draft = null; UI.page='pd-plan:ps-1'; render()"); run("ACTION_HANDLERS['pd-buy-plan']('ps-1')");
            assert.ok(/Paid with/.test(dialog()) && !/Choose the record that paid/.test(dialog()), 'the list header names the choice: ' + dialog());
        """)

    # R2F-13 (opening balance): the preview names the account and the direction
    def test_opening_balance_preview_names_the_account(self):
        self.assert_script("""
            const msgText = (lang) => run("S.lang='" + lang + "'; msg('recOpenPreview', { account: 'Savings', from: '€8,695.00', to: '€8,800.00' })");
            assert.equal(msgText('en'), 'Savings balance after saving: €8,800.00 (now €8,695.00)');
            // PC-21: a seeded account name shows in the app language; a typed name stays as typed
            assert.ok(/Баланс счёта «Сбережения» после сохранения: €8,800\\.00 \\(сейчас €8,695\\.00\\)/.test(msgText('ru')));
            assert.equal(run("S.lang='ru'; msg('recOpenPreview', { account: 'My stash', from: '€1.00', to: '€2.00' })"), 'Баланс счёта «My stash» после сохранения: €2.00 (сейчас €1.00)');
        """)
