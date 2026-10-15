"""UI/UX audit of 2026-10-07 (P3): template checks of the applied repairs; this does not render a browser."""
import pathlib
import subprocess
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
MOCKUP = ROOT / "docs/design/mockups/root-screens.html"
WIDGETS = ROOT / "docs/design/mockups/widgets.html"
CALENDAR = ROOT / "docs/design/mockups/upcoming-calendar.html"


def run_script(mockup, script, boot="page.run('render()'); "):
    result = subprocess.run(
        ["node", "-e", "const assert = require('node:assert/strict'); "
         "const {loadMockup} = require('./tools/tests/mockup_runtime.cjs'); "
         "const page = loadMockup(process.argv[1]); " + boot + script, str(mockup)],
        cwd=ROOT, capture_output=True, text=True, check=False, timeout=60,
    )
    return result


class RootMockupAuditP3Tests(unittest.TestCase):
    def assert_script(self, mockup, script, boot="page.run('render()'); "):
        result = run_script(mockup, script, boot)
        self.assertEqual(result.returncode, 0, result.stderr + result.stdout)
        return result.stdout

    def test_hidden_overview_keeps_structure_without_values(self):
        self.assert_script(MOCKUP, """
            page.document.querySelector('[data-act="scenario:hidden"]').click();
            page.run("S.screen='overview'; render()");
            const scroll = page.document.getElementById('scroll');
            const text = scroll.textContent.replaceAll('\\u00a0', ' '); /* a caption part carries its separator after a no-break space */
            assert.ok(text.includes('Difference · 1–24 Sep · in progress'), 'the hero keeps its caption');
            assert.ok(scroll.querySelector('.sent-hidden').textContent.includes('Amounts are hidden, so the cash flow for 1–24 Sep is not shown.'));
            assert.equal(scroll.querySelector('.sent'), null, 'no summary control in hidden mode');
            for (const title of ['Accounts', 'Upcoming', 'Trips and events']) assert.ok(scroll.querySelector(`section[aria-label="${title}"]`), title + ' keeps its header');
            assert.ok(text.includes('Sat 26 Sep · Groceries'), 'planned names and dates stay');
            const hiddenTrip = scroll.querySelector('section[aria-label="Trips and events"]').textContent.replaceAll('\\u00a0', ' ');
            for (const part of ['Tbilisi trip', '3–9 Oct', '7 days', 'Amounts are hidden']) assert.ok(hiddenTrip.includes(part), 'the trip keeps ' + part);
            assert.ok(scroll.querySelectorAll('section[aria-label="Accounts"] .row .g .lc').length >= 4, 'account glyphs stay');
            assert.ok(!/€[\\d]|\\d+(?:[.,]\\d+)?%/.test(text), 'no amount or share leaks');
            assert.equal(scroll.querySelectorAll('section[aria-label="Categories"]').length, 0, 'the ranked categories stay hidden');
            assert.ok(scroll.querySelector('[data-action="customize"]'), 'Customize stays in hidden mode');
            page.run("S.lang='ru'; render()");
            const ru = page.document.getElementById('scroll').textContent;
            assert.ok(ru.includes('Суммы скрыты, поэтому движение денег за 1–24 сент. не показано.'), ru.slice(0, 200));
            assert.ok(!ru.includes('..'), 'no double period in Russian');
            page.run("S.lang='en'; UI.hiddenBlocks=['cashflow']; UI.dashboard=['context','upcoming','cashflow','accounts']; render()");
            const arranged = page.document.getElementById('scroll');
            assert.equal(arranged.querySelector('.sent-hidden'), null, 'a hidden cash flow block shows no lead sentence');
            assert.equal(arranged.querySelector('.lead section').getAttribute('aria-label'), 'Trips and events', 'the first visible block takes the lead');
            assert.deepEqual(arranged.querySelectorAll('.page section').map((s) => s.getAttribute('aria-label')), ['Upcoming', 'Accounts']);
            page.run("UI.hiddenBlocks=[]; UI.dashboard=['cashflow','accounts','upcoming','categories','context','insight','subscriptions'];");
        """)

    def test_empty_period_sentence_keeps_independent_blocks(self):
        self.assert_script(MOCKUP, """
            page.document.querySelector('[data-act="scenario:empty"]').click();
            page.run("S.screen='overview'; render()");
            const scroll = page.document.getElementById('scroll');
            const text = scroll.textContent;
            assert.ok(scroll.querySelector('.hero.hero-state').textContent.includes('No records'));
            assert.ok(scroll.querySelector('.sent-state').textContent.includes('No records for September yet. Add a record or import a statement.'));
            assert.equal(scroll.querySelector('.sent'), null, 'the empty sentence is not a control');
            assert.ok(!/synthetic|illustration/i.test(text), 'no review jargon in app copy');
            for (const title of ['Accounts', 'Upcoming', 'Trips and events']) assert.ok(scroll.querySelector(`section[aria-label="${title}"]`), title + ' stays on an empty period');
            assert.equal(scroll.querySelector('section[aria-label="Categories"]'), null);
            assert.ok(text.includes('€11,855.00'), 'balances do not depend on the period');
            page.run("S.screen='transactions'; render()");
            assert.equal(page.document.getElementById('scroll').querySelectorAll('section').length, 0, 'other screens keep the lead only');
            page.run("S.screen='overview'; S.lang='ru'; render()");
            const ru = page.document.getElementById('scroll').textContent;
            assert.ok(ru.includes('За сентябрь пока нет операций'), ru.slice(0, 200));
            assert.ok(!/September/.test(ru), 'no English month in Russian');
            page.run("S.lang='en'; UI.dashboard=['context','upcoming','cashflow','accounts']; render()");
            assert.deepEqual(page.document.getElementById('scroll').querySelectorAll('.page section').map((s) => s.getAttribute('aria-label')), ['Upcoming', 'Cash flow', 'Accounts'], 'the empty state follows the Customize order and keeps Cash flow as a section');
            assert.ok(page.document.querySelector('[data-action="customize"]'));
            page.run("UI.dashboard=['cashflow','accounts','upcoming','categories','context','insight','subscriptions'];");
        """)

    def test_agenda_rows_omit_the_repeated_date_but_keep_it_in_the_detail(self):
        self.assert_script(MOCKUP, """
            page.run("S.screen='planning'; render()");
            const agenda = page.document.getElementById('planning-agenda');
            const headers = agenda.querySelectorAll('.gh b').map((b) => b.textContent);
            assert.ok(headers.includes('Sat 26 Sep'), headers.join(' | '));
            assert.ok(headers.every((h) => !/2026/.test(h)), 'day headers carry no year');
            const row = agenda.querySelector('[data-detail-key="occurrence:seed-groceries:2026-09-26"]'); /* the seeded plan row opens the occurrence sheet (occurrences lane) */
            assert.equal(row.querySelector('.s').textContent.replace(/\s+/g, ' ').trim(), 'Groceries', 'a planned row shows the category only (owner decision 13 of 2026-10-15)');
            assert.equal(row.getAttribute('data-description'), 'Sat 26 Sep · Groceries · Planned, not paid');
            assert.ok(/^Weekly groceries, Sat 26 Sep · Groceries · Planned, not paid, .*45\.00$/.test(row.getAttribute('aria-label')), 'the accessible label still says planned and not paid: ' + row.getAttribute('aria-label'));
            const captions = page.document.querySelectorAll('.list-cap').filter((c) => c.textContent === 'Planned payments are not paid yet');
            assert.equal(captions.length, 1, 'one caption above the planned list, not one for each day');
            row.click();
            assert.ok(page.document.querySelector('[role="dialog"]').textContent.includes('Sat 26 Sep'));
            page.run("S.screen='overview'; UI.sheet=null; render()");
            const overviewRow = page.document.querySelector('[data-detail-key="occurrence:seed-groceries:2026-09-26"]');
            assert.equal(overviewRow.querySelector('.s').textContent.replace(/\s+/g, ' ').trim(), 'Sat 26 Sep · Groceries', 'outside a day group the row keeps its date and the category only');
        """)

    def test_copy_and_controls_follow_the_block_rules(self):
        self.assert_script(MOCKUP, """
            page.run("S.screen='transactions'; render()");
            const search = page.document.querySelector('.record-search button');
            assert.equal(search.dataset.action, 'search');
            assert.ok(search.querySelector('.sf'), 'the search field shows the magnifier');
            assert.ok(page.document.getElementById('scroll').textContent.includes('23 transactions · 1–24 Sep · all accounts'));
            page.run("S.screen='analytics'; render()");
            const header = page.document.querySelector('.analysis-change .sh h2 [data-action="analysis-comparison"]');
            assert.ok(header, 'the comparison block header opens the detail');
            assert.equal(page.document.querySelectorAll('.analysis-change [data-action="analysis-comparison"]').length, 1, 'no second route on the block');
            const root = page.document.getElementById('scroll').textContent;
            assert.ok(!root.includes('fixture'), 'no review jargon in insights');
            assert.ok(!root.includes('No August records to compare'), 'AS-14: the coverage status is not an insight');
            page.run("S.screen='overview'; render()");
            const overview = page.document.getElementById('scroll');
            assert.ok(overview.textContent.includes('About 0.5 of a monthly net pay'));
            assert.ok(overview.textContent.includes('Shown in money terms'), 'the fact card keeps the owner qualifier of DESIGN.md section 7');
            const caption = overview.querySelector('#category-values-overview p.vh');
            assert.ok(caption && caption.textContent.includes('rounded to two decimals'), 'the category scope stays as the accessible description');
            page.run("S.screen='planning'; render()");
            assert.ok(page.document.getElementById('scroll').textContent.includes('60% of €5,000.00'));
        """)

    def test_russian_sentence_and_tab_labels(self):
        self.assert_script(MOCKUP, """
            page.run("S.lang='ru'; S.screen='overview'; render()");
            const sentence = page.document.querySelector('.sent');
            assert.ok(sentence.textContent.includes('Больше всего\u00a0—'), 'a no-break space keeps the dash on the line: ' + sentence.textContent);
            assert.ok(sentence.querySelector('.nb .chip'), 'the chip and its colon stay together');
            assert.ok(!sentence.textContent.includes('пришлось на'));
            assert.equal(page.document.querySelector('.app').getAttribute('lang'), 'ru');
        """)
        css = MOCKUP.read_text()
        self.assertNotIn('.app[lang=ru] .tabbar .tab-item{font-size:9px', css, 'tab labels keep the native size')
        self.assertIn('.tabbar .tab-item span{max-width:100%;white-space:nowrap}', css)
        self.assertEqual(css.count('text-overflow:ellipsis'), 2, 'only the inline toolbar title and its space subtitle may end in an ellipsis')
        # The sticker tile sits on its own line box (no overlap with the line above); dark and ink keylines use the sheet color.
        self.assertRegex(css, r"\.chip\.sticker \.stk\{[^\n]*top:50%;[^\n]*margin-top:-\.59em")
        self.assertIn('--stk-key:var(--lead);--stk-sh:0 0 #0000', css)
        self.assertNotIn('--stk-sh:none', css, 'a none item makes the box-shadow list invalid')
        self.assertRegex(css, r'\.lead \.sh h2 \.hlink\{[^\n]*min-height:44px')

    def test_calendar_amount_locale_and_repayment_row(self):
        source = CALENDAR.read_text()
        self.assertIn("d.raw = '0.00';", source)
        self.assert_script(CALENDAR, """
            page.run("S.view='planned'; render()");
            const text = page.document.getElementById('scroll').textContent;
            assert.ok(text.includes('Repayment · Handled'), 'no doubled word on the repayment row');
            assert.ok(!text.includes('repayment · repayment'));
            // English keeps the decimal point; Russian (owner decision 2026-10-12, audit P2 C6) uses the comma.
            // the record sheet is Amount first now (WC-21): the amount-fit pass reads CSSOM values
            Object.defineProperty(Object.getPrototypeOf(page.document), 'style', { get() { return this._style ||= {}; } });
            page.run("globalThis.getComputedStyle = () => ({ fontSize: '48px' });");
            page.run("S.view='recorded'; recordAction('open')");
            const placeholder = () => page.document.querySelector('[data-record-field="amount"]').getAttribute('placeholder');
            assert.equal(placeholder(), '0.00');
            page.run("S.lang='ru'; render()");
            assert.equal(placeholder(), '0,00');
        """)

    def test_widgets_keep_a_compact_space_token_and_one_freshness_note(self):
        self.assert_script(WIDGETS, """
            const all = () => page.run("Object.values(WIDGETS).flatMap((w) => ['s','m','l'].filter((k) => w[k]).map((k) => w[k]())).join('')");
            page.run("S.stale=true; S.hidden=false;");
            page.nodes.stage.innerHTML = all();
            const stage = page.nodes.stage;
            const smalls = stage.querySelectorAll('.w.w-s');
            assert.ok(smalls.length >= 4);
            let tokens = 0;
            for (const w of smalls) {
              const token = w.querySelector('.spc');
              if (!token) continue;
              tokens += 1;
              assert.equal(token.querySelector('.vh').textContent, 'Personal');
              assert.equal(token.querySelector('[aria-hidden="true"]').textContent, 'P');
            }
            assert.equal(tokens, 5, 'Cash flow, Budget, Accounts, Net worth, and Trip small widgets carry the token');
            for (const w of stage.querySelectorAll('.w')) { const caps = w.querySelectorAll('.wc'); if (!caps.length) continue; const notes = caps.map((c) => c.textContent.split('Updated 08:12').length - 1); assert.equal(notes.reduce((a, b) => a + b, 0), 1, 'exactly one freshness note per stale widget: ' + w.textContent.slice(0, 30)); assert.ok(caps.some((c) => /Updated 08:12$/.test(c.textContent)), 'the freshness note closes a caption'); }  // text, not markup: a small widget shows the clock symbol and the time, and keeps the word for VoiceOver (DESIGN.md §16, audit P2 W3)
            const netWorth = stage.querySelectorAll('.w.w-m').find((w) => w.textContent.includes('Net worth'));
            assert.equal(netWorth.innerHTML.split('Updated 08:12').length - 1, 1, 'the medium Net worth widget states freshness once');
            page.run("S.hidden=true;");
            page.nodes.stage.innerHTML = all();
            assert.ok(page.nodes.stage.textContent.includes('€••••'), 'the hidden mask matches the app');
        """, boot="")
        css = WIDGETS.read_text()
        self.assertIn('-webkit-line-clamp:2', css)
        self.assertNotIn('text-overflow:ellipsis;min-width:0}', css)


if __name__ == "__main__":
    unittest.main()
