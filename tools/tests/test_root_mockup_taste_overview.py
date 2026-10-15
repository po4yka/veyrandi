"""Taste audit of 2026-10-12, task 2 (Overview and shared rows): template checks of the fixes; this does not render a browser."""
import pathlib
import re
import subprocess
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
MOCKUP = ROOT / "docs/design/mockups/root-screens.html"
CALENDAR = ROOT / "docs/design/mockups/upcoming-calendar.html"
DIFFERENCE = ROOT / "docs/design/mockups/difference-card.html"
PRELUDE = """
const q = (s) => page.document.querySelector(s), qa = (s) => page.document.querySelectorAll(s);
const run = (s) => page.run(s), act = (a) => page.run('handleAction(' + JSON.stringify(a) + ', null)');
const click = (a) => { const el = q('[data-action="' + a + '"]'); assert.ok(el, 'no control for ' + a); el.click(); };
const panel = (a) => { const el = q('[data-act="' + a + '"]'); assert.ok(el, 'no review option ' + a); el.click(); };
const scroll = () => page.document.getElementById('scroll');
"""
KEY = 'seed-groceries:2026-09-26'


def run_script(mockup, script, boot="page.run('render()'); "):
    return subprocess.run(
        ["node", "-e", "const assert = require('node:assert/strict'); "
         "const {loadMockup} = require('./tools/tests/mockup_runtime.cjs'); "
         "const page = loadMockup(process.argv[1]); " + boot + PRELUDE + script, str(mockup)],
        cwd=ROOT, capture_output=True, text=True, check=False, timeout=60,
    )


def css_rule(source, selector):
    match = re.search(re.escape(selector) + r"\{([^}]*)\}", source)
    return match.group(1) if match else ''


class RootMockupTasteOverviewTests(unittest.TestCase):
    def assert_script(self, script, mockup=MOCKUP):
        result = run_script(mockup, script)
        self.assertEqual(result.returncode, 0, result.stderr + result.stdout)
        return result.stdout

    # MA-1 (main, 2026-10-12: DESIGN.md section 9 accepts the sticker for the sentence chip and the trip cover only, so no die-cut review option remains)
    def test_entity_marks_are_flat_in_every_chip_style(self):
        self.assert_script("""
            for (const chips of ['sticker', 'flat']) {
              run("S.chips='" + chips + "'; S.screen='planning'; render()");
              const subs = q('section[aria-label="Subscriptions"]');
              assert.equal(qa('.g.die').length, 0, chips + ': no die-cut entity mark');
              assert.ok(subs.querySelectorAll('.row .g.tile').length > 0, chips + ': the subscription rows use the flat tile');
              act('record:market');
              assert.ok(q('.rid .g.tile.lg') && !q('.rid .g.die'), chips + ': the record detail lead is flat');
              run("UI.page=null; render()");
            }
            assert.ok(!q('[data-act^="marks:"]'), 'no review option brings back the rejected die-cut mark');
            run("S.chips='sticker'; S.screen='overview'; render()");
            assert.ok(q('.sent .chip.sticker'), 'the sentence chip keeps the accepted sticker');
            panel('chips:flat');
            assert.ok(!q('.sent .chip.sticker'), 'the chip option still switches the sentence chip');
            panel('chips:sticker');
        """)

    def test_review_follow_up_leaves_no_stale_code_or_handoff_rows(self):
        source = MOCKUP.read_text()
        self.assertNotIn('.sr-t{', source, 'the New mark is visible text; the hidden-text class has no user')
        self.assertNotIn('leading swipe', source, 'the planned row swipe is trailing (Postpone, Skip)')
        handoff = (ROOT / 'docs/design/mockups/root-screens.handoff.md').read_text()
        self.assertNotIn('Die-cut sticker (proposal)', handoff, 'MA-1: no die-cut entity mark remains')

    # MA-2
    def test_overview_upcoming_shows_the_compact_list_and_the_runway_only_under_its_review_option(self):
        self.assert_script("""
            run("S.screen='overview'; render()");
            const up = () => q('section[aria-label="Upcoming"]');
            assert.ok(!up().querySelector('.runway'), 'no runway by default');
            assert.equal(up().querySelectorAll('.rows .row').length, 3, 'the compact list keeps three rows');
            assert.equal(q('[data-act="runway:off"]').getAttribute('aria-pressed'), 'true');
            panel('runway:on');
            assert.ok(up().querySelector('.runway'), 'the review option shows the runway');
            panel('runway:off');
            assert.ok(!up().querySelector('.runway'));
        """)

    # MA-3
    def test_planned_rows_have_no_inline_record_button(self):
        self.assert_script("""
            for (const screen of ['overview', 'planning']) {
              run("S.screen='" + screen + "'; render()");
              assert.equal(scroll().querySelectorAll('.rec-pay').length, 0, screen + ': no inline Record button');
              assert.equal(scroll().querySelectorAll('[data-action^="rec-plan-pay:"]').length, 0, screen + ': Record payment is not on the row');
            }
        """)

    def test_record_payment_stays_in_the_row_menu_and_the_occurrence_sheet(self):
        self.assert_script(f"""
            const key = '{KEY}';
            run("S.screen='overview'; render()");
            const row = () => q('[data-occ="' + key + '"]');
            assert.ok(row(), 'the planned row carries its occurrence key');
            const anchor = row().querySelector('[data-action="occ-row:' + key + '"]');
            assert.equal(anchor.getAttribute('aria-haspopup'), 'menu');
            assert.equal(anchor.getAttribute('aria-label'), 'Actions: Weekly groceries');
            anchor.click();
            const items = qa('.menu [role="menuitem"]').map((x) => [x.dataset.action, x.textContent]);
            assert.deepEqual(items.map((x) => x[0]), ['rec-plan-pay:' + key, 'occ-row-sheet:occ-link:' + key, 'occ-row-sheet:occ-postpone:' + key, 'occ-skip:' + key]);
            assert.deepEqual(items.map((x) => x[1]), ['Record early', 'Link a record', 'Postpone', 'Skip this payment']);
            click('rec-plan-pay:' + key);
            assert.equal(run('UI.entry && UI.entry.planId'), 'seed-groceries', 'the menu opens the payment draft');
            run("UI.sheet=null; UI.entry=null; UI.menu=null; render()");
            click('rec-plan:' + key);
            assert.ok(q('[role="dialog"] [data-action="rec-plan-pay:' + key + '"]'), 'the occurrence sheet keeps Record payment');
            run("UI.sheet=null; S.screen='planning'; render()");
            assert.ok(q('#planning-agenda [data-action="occ-row:' + key + '"]'), 'Planning Upcoming rows have the same menu');
            run("S.detail='ro'; S.screen='overview'; render()");
            assert.equal(qa('[data-action^="occ-row:"]').length, 0, 'a read-only space has no row menu');
            run("S.detail='rw'; render()");
        """)

    def test_row_menu_follows_the_order_of_the_occurrence_sheet(self):
        self.assert_script("""
            run("REC.planned.push({id: 'pl-9', space: 'personal', demo: true, kind: 'expense', name: 'Late fee', est: 'Fixed', cur: 'EUR', curMinor: 2500, eur: 2500, cat: 'health', account: 'Everyday', toAccount: '', toCur: '', date: '2026-09-20', repeat: {type: 'none'}, policy: 'ask', note: '', source: 'form'}); rederive(); S.screen='planning'; render()");
            const ORDER = /^(occ-approve|rec-plan-pay|occ-link|occ-postpone|occ-skip):/;
            for (const key of ['pl-9:2026-09-20', 'seed-groceries:2026-09-26', 'seed-rent:2026-10-01']) {
              run("UI.menu='occ-row:" + key + "'; render()"); /* an overdue row is outside the agenda window; the menu builder is the same */
              const menu = qa('.menu [role="menuitem"]').map((x) => x.dataset.action.replace(/^occ-row-sheet:/, ''));
              run('UI.menu=null; render()');
              act('rec-plan:' + key);
              const sheet = qa('[role="dialog"] [data-action]').map((x) => x.dataset.action).filter((a) => ORDER.test(a));
              run('UI.sheet=null; render()');
              assert.deepEqual(menu, sheet, key + ': the menu lists the actions of the sheet in the same order');
            }
            run("UI.menu='occ-row:pl-9:2026-09-20'; render()");
            assert.equal(qa('.menu [role="menuitem"]')[0].textContent, 'Approve', 'a due fixed payment starts with Approve, as in the sheet');
            click('occ-row-sheet:occ-approve:pl-9:2026-09-20');
            assert.ok(q('[data-action="occ-approve-go:pl-9:2026-09-20"]'), 'Approve asks in the occurrence sheet');
        """)

    def test_trailing_swipe_gives_postpone_and_skip(self):
        self.assert_script(f"""
            const key = '{KEY}';
            run("S.screen='overview'; render()");
            const row = () => q('[data-occ="' + key + '"]');
            act('occ-swipe:' + key);
            assert.ok(row().getAttribute('class').includes('occ-open'), 'the swipe opens the row');
            const acts = row().querySelectorAll('.rec-swipe-acts button').map((b) => [b.dataset.action, b.textContent]);
            assert.deepEqual(acts, [['occ-row-sheet:occ-postpone:' + key, 'Postpone'], ['occ-skip:' + key, 'Skip']]);
            assert.ok(!row().querySelector('[data-action^="rec-plan-pay:"]'), 'Record payment is not a swipe action');
            act('occ-swipe:' + key);
            assert.ok(!row().getAttribute('class').includes('occ-open'), 'a second swipe closes the row');
            act('occ-swipe:' + key);
            click('occ-row-sheet:occ-postpone:' + key);
            assert.equal(q('[role="dialog"] h2').textContent, 'Postpone', 'Postpone opens the postpone step of the occurrence sheet');
            assert.equal(run('OCC.cur && OCC.cur.iso'), '2026-09-26');
            click('occ-postpone-go');
            assert.equal(run("OCC.state['" + key + "'].s"), 'postponed');
            run("UI.sheet=null; render()");
            act('occ-swipe:seed-rent:2026-10-01'); click('occ-skip:seed-rent:2026-10-01');
            assert.equal(run("OCC.state['seed-rent:2026-10-01'].s"), 'skipped', 'Skip is the row menu action');
            run("S.lang='ru'; render()"); act('occ-swipe:sub-music-streaming:2026-09-28');
            assert.deepEqual(q('[data-occ="sub-music-streaming:2026-09-28"]').querySelectorAll('.rec-swipe-acts button').map((b) => b.textContent), ['Отложить', 'Пропустить']);
        """)

    def test_skip_from_the_row_menu_changes_the_occurrence_without_the_sheet(self):
        self.assert_script(f"""
            const key = '{KEY}';
            run("S.screen='overview'; render()");
            click('occ-row:' + key); click('occ-skip:' + key);
            assert.equal(run("OCC.state['" + key + "'] && OCC.state['" + key + "'].s"), 'skipped');
            assert.equal(run('UI.menu'), null, 'the chosen item closes the menu');
        """)

    def test_planned_rows_show_the_category_only_under_one_caption_in_the_root_and_the_calendar(self):
        self.assert_script(f"""
            run("S.screen='planning'; render()");
            const s = q('#planning-agenda [data-detail-key="occurrence:{KEY}"] .s');
            assert.equal(s.textContent.replace(/\\s+/g, ' ').trim(), 'Groceries', 'owner decision 13 of 2026-10-15 (replaces MA-3): the category only');
            assert.equal(qa('.list-cap').filter((c) => c.textContent === 'Planned payments are not paid yet').length, 1, 'one caption above the list');
            assert.ok(q('#planning-agenda [data-detail-key="occurrence:{KEY}"]').getAttribute('aria-label').includes('Planned, not paid'), 'the accessible label still says planned and not paid');
            assert.equal(s.querySelectorAll('svg').length, 0, 'the ring marks the plan; the line has no extra symbol');
            const renews = qa('#planning-agenda .row-main').find((b) => (b.getAttribute('data-detail-key') || '').startsWith('occurrence:sub-'));
            assert.ok(renews && renews.querySelector('.s').textContent.includes(' · Renews') && !renews.querySelector('.s svg'), 'a renewal row names the event in words only');
        """)
        self.assert_script("""
            run("S.view='planned'; render()");
            const text = scroll().textContent;
            assert.ok(!text.includes('Planned, not paid'), 'the calendar rows show the category only (owner decision 13 of 2026-10-15)');
            assert.ok(text.includes('Planned payments are not paid yet'), 'one caption above the planned list');
            assert.ok(qa('.dg .row').some((r) => /^Weekly groceries, Groceries, Planned, not paid, /.test(r.getAttribute('aria-label') || '')), 'the accessible label says planned and not paid');
            assert.ok(text.includes(' · Renews'), 'a renewal uses the root word');
            assert.ok(text.includes('Repayment · Handled'), 'a handled row says Handled only');
            assert.ok(qa('.dg .row .s').every((s) => !/· (planned|renews|handled)\\b/.test(s.textContent)), 'no lowercase kind words in the rows');
        """, CALENDAR)

    # MA-8
    def test_overview_categories_header_repeats_no_total_of_the_sentence(self):
        self.assert_script("""
            run("S.screen='overview'; render()");
            const total = run('fmt(D.expense)');
            assert.ok(q('.sent').textContent.includes(total), 'the sentence carries the month expense');
            const head = q('section[aria-label="Categories"] .sh');
            assert.ok(!head.querySelector('.v'), 'the Categories header shows no total');
            run("UI.hiddenBlocks=['cashflow']; render()");
            assert.ok(q('section[aria-label="Categories"] .sh .v').textContent.includes(total), 'without the sentence the header keeps the total');
            run("UI.hiddenBlocks=[]; S.screen='analytics'; render()");
            assert.ok(scroll().querySelector('.hero').textContent.replace(/\\s/g, '').includes(total.replace(/\\s/g, '')), 'Analytics keeps its own expense figure');
        """)

    # MA-10
    def test_net_worth_tile_names_its_cash_flow_part_not_the_lead_difference(self):
        self.assert_script("""
            run("S.screen='overview'; render()");
            const diff = run('fmt(D.diff, "EUR", { sign: true })');
            const parts = q('.tile-parts').textContent;
            assert.ok(parts.startsWith('Cash flow ≈\u00a0' + diff + ' · valuation '), parts); /* the month holds the converted record (BL-1) */
            assert.ok(!parts.includes('Difference'), 'OT-05 (2026-10-14): the tile does not rename the lead Difference; it names the cash flow part');
            run("S.lang='ru'; render()");
            assert.ok(q('.tile-parts').textContent.startsWith('Движение денег '), q('.tile-parts').textContent);
            run("S.lang='en'; render()");
        """)

    # MA-11
    def test_new_mark_is_visible_text_not_a_dot(self):
        self.assert_script("""
            for (const screen of ['overview', 'analytics']) {
              run("S.screen='" + screen + "'; render()");
              assert.equal(qa('.ndot').length, 0, screen + ': no bare dot');
              const marks = qa('#scroll .nmark');
              assert.ok(marks.length > 0, screen + ': the New mark shows');
              assert.ok(marks.every((m) => m.textContent === 'New' && m.getAttribute('aria-hidden') !== 'true'), screen + ': the mark is visible text');
            }
            assert.ok(q('.fcard .fhead .nmark'), 'the fact card header names New');
            run("S.lang='ru'; render()");
            assert.ok(qa('#scroll .nmark').every((m) => m.textContent === run("tr('New')")));
            run("S.lang='en'; render()");
        """)

    # MA-12
    def test_sync_conflict_avatar_shows_a_symbol_badge(self):
        self.assert_script("""
            run("ST.icloud = true; ST.sync = 'conflict'; S.screen='overview'; render()");
            const badge = q('.tb.avatar .badge');
            assert.ok(badge, 'the conflict has a badge');
            assert.ok(badge.querySelector('svg'), 'the badge is a symbol');
            assert.equal(badge.getAttribute('aria-hidden'), 'true', 'the accessible name of the avatar names the conflict');
            assert.ok(!q('.tb.avatar .dot'), 'no bare dot');
            run("ST.sync = 'synced'; render()");
            assert.ok(!q('.tb.avatar .badge'));
        """)
        source = MOCKUP.read_text()
        self.assertNotIn('.tb.avatar .dot{', source)
        self.assertIn('var(--warn)', css_rule(source, '.tb.avatar .badge'))

    # MA-14
    def test_tile_footers_have_no_decorative_calendar_glyph(self):
        self.assert_script("""
            run("S.screen='overview'; render()");
            const feet = qa('.tile .tile-foot').filter((f) => /Next/.test(f.textContent));
            assert.equal(feet.length, 2, 'the goal and the liabilities tiles name the next step');
            assert.ok(feet.every((f) => !f.innerHTML.includes('<svg')), 'no decorative glyph');
            assert.ok(q('.tile-change svg'), 'the direction arrow of the liabilities change stays');
        """)
        self.assertNotIn("<p class=\"tile-foot\">${sf('calendar')}", MOCKUP.read_text())

    # MA-18
    def test_one_add_label_in_the_empty_period_and_the_other_artifacts(self):
        self.assert_script("""
            page.document.querySelector('[data-act="scenario:empty"]').click();
            run("S.screen='overview'; render()");
            assert.ok(q('.sent-state').textContent.includes('No records for September yet. Add a record or import a statement.'), q('.sent-state').textContent);
            assert.ok(scroll().querySelector('[data-action="add"]').textContent.includes('Add a record'));
            run("S.lang='ru'; render()");
            assert.ok(q('.sent-state').textContent.includes('Добавьте операцию'));
            assert.ok(scroll().querySelector('[data-action="add"]').textContent.includes('Добавить операцию'));
            run("S.lang='en'; render()");
            page.document.querySelector('[data-act="scenario:normal"]').click();
        """)
        for path in (MOCKUP, DIFFERENCE, CALENDAR):
            source = path.read_text()
            self.assertNotRegex(source, r"Add a transaction|Add transaction|'Add record'|>Add record<|\"Add record\"", path.name)
        self.assertIn("'Add a record': 'Добавить операцию'", DIFFERENCE.read_text())
        self.assert_script("""
            // the record sheet is Amount first (WC-21): the amount-fit pass reads CSSOM values
            Object.defineProperty(Object.getPrototypeOf(page.document), 'style', { get() { return this._style ||= {}; } });
            run("globalThis.getComputedStyle = () => ({ fontSize: '48px' });");
            run("S.view='recorded'; render()");
            const add = q('.addbar [data-record="open"]');
            assert.equal(add.textContent, 'Add a record');
            add.click();
            assert.equal(q('.sheet[role="dialog"]').getAttribute('aria-label'), 'Add a record');
        """, CALENDAR)

    # PR-1
    def test_compact_tile_figures_use_the_system_font(self):
        source = MOCKUP.read_text()
        tile = css_rule(source, '.app .tile .hero')
        for part in ('font-family:var(--font-content)', 'font-weight:600', 'font-variant-numeric:tabular-nums', 'letter-spacing:0'):
            self.assertIn(part, tile)
        self.assertIn('font-family:var(--font-content)', css_rule(source, '.app .tile .hero .cur'))
        ring = css_rule(source, '.tile-ring .ring b')
        self.assertIn('600 16px var(--font-content)', ring)
        self.assertIn('tabular-nums', ring)
        self.assertNotIn('font-display', ring)
        self.assertIn('var(--font-display)', css_rule(source, '.hero'), 'the lead hero keeps Geist')

    # MI-1: not changed; DESIGN.md section 7 (owner decision of 2026-10-04) fixes the label form and the qualifier
    def test_fact_card_keeps_the_label_and_qualifier_of_design_section_7(self):
        self.assert_script("""
            run("S.screen='overview'; render()");
            const card = q('.fcard').textContent;
            assert.ok(card.includes('About 0.5 of a monthly net pay'), card);
            assert.ok(card.includes('Shown in money terms'), 'the card keeps the owner qualifier');
            run("S.lang='ru'; render()");
            const ru = q('.fcard').textContent;
            assert.ok(ru.includes('Около 0,5 месячного дохода после налогов') && ru.includes('Показано в денежном выражении'), ru);
            run("S.lang='en'; render()");
            click('insight-page:laptop');
            assert.ok(scroll().textContent.includes('Shown in money terms'), 'the insight page keeps the qualifier');
        """)

    # MI-3
    def test_app_layer_has_no_reviewer_style_text_in_the_chooser_and_record_detail(self):
        self.assert_script("""
            click('add');
            const dialog = q('[role="dialog"]').textContent;
            assert.ok(dialog.includes('Repeat recent'));
            assert.ok(!dialog.includes('Opens an unsaved draft'), 'no footer under Repeat recent');
            run("UI.sheet=null; render()");
            act('record:market');
            const page_ = scroll();
            assert.ok(!page_.textContent.includes('Changes with Edit'));
            assert.ok(page_.querySelector('.grp[aria-label="Amount, account, and date"]'), 'the locked group is named by its content');
            run("S.lang='ru'; render()");
            assert.ok(scroll().textContent.includes('Сумма, счёт и дата'));
        """)
        self.assertNotIn("Opens an unsaved draft", MOCKUP.read_text())


if __name__ == "__main__":
    unittest.main()
