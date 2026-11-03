"""Check the subscription review and cost views sheets of the calendar mockup without browser layout."""
import subprocess
import unittest
from decimal import Decimal

from test_upcoming_mockup_subscriptions import MOCKUP, ROOT, RUNTIME

# Independent values: January to September 2026 paid by month from the start month and charge count of each subscription.
PAID_2026 = [Decimal(v) for v in ("52.88", "62.87", "75.86", "75.86", "75.86", "82.85", "82.85", "82.85", "72.86")]
PLAN_2027 = 9 * Decimal("83.85") + Decimal("14.00")  # Netflix at 13.99 and the domain in February

OPEN = """
app.run("S.view='planned'; render();");
const open = (which) => { q('[data-rv-open="' + which + '"]').click(); };
const sec = (label) => q('.rv-sheet [aria-label="' + label + '"]')?.textContent || '';
"""


class UpcomingMockupTrackingTests(unittest.TestCase):
    def run_script(self, script):
        result = subprocess.run(
            ["node", "-e", "const assert = require('node:assert/strict'); "
             "const {loadMockup} = require('./tools/tests/mockup_runtime.cjs'); "
             "const app = loadMockup(process.argv[1]); " + RUNTIME + OPEN + script, str(MOCKUP)],
            cwd=ROOT, capture_output=True, text=True, check=False, timeout=20,
        )
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_expected_values_are_exact(self):
        self.assertEqual(sum(PAID_2026), Decimal("664.74"))  # equals the Paid this year values of the fixture
        self.assertEqual(PLAN_2027, Decimal("768.65"))
        self.assertEqual(round((PLAN_2027 - sum(PAID_2026)) * 100 / sum(PAID_2026)), 16)

    def test_the_cost_card_links_both_sheets(self):
        self.run_script("""
            const links = q('.rv-links').textContent;
            assert.ok(links.includes('Subscription review') && links.includes('5 to review'), links);  // 2 decisions, 2 usage questions, 1 overlap
            open('review');
            assert.equal(sheet().getAttribute('aria-label'), 'Subscription review');
            q('.rv-sheet [data-rv-close]').click();
            assert.equal(q('.rv-sheet'), null);
            assert.equal(app.document.activeElement.dataset.rvOpen, 'review', 'focus returns to the link');
            open('costs');
            assert.equal(sheet().getAttribute('aria-label'), 'Subscription costs');
        """)

    def test_the_review_lists_decisions_check_usage_overlaps_and_accounts(self):
        self.run_script("""
            open('review');
            const text = sheet().textContent;
            for (const part of ['€206.69', '24 Sep to 22 Nov', '15 charges']) assert.ok(text.includes(part), part);
            const dec = sec('Needs a decision');
            assert.ok(dec.includes('AntivirusRenews for €39.99. Cancel before then to stop it.Decide by 2 Nov'), dec);
            assert.ok(dec.includes('NetflixThe price rises from €12.99 to €13.99, 7.70% more.Decide by 21 Nov'), dec);
            const check = sec('Checked against records');
            assert.ok(check.includes('Matching records found'));
            assert.equal(check.split('Matching record found').length - 1, 0, 'no row repeats the match (WC-25)');
            assert.equal(sec('Checked against records').includes('Possible matches'), false, 'no rule footer (simplicity standard)');
            const ask = sec('Still using these?');
            assert.ok(ask.includes('Netflix') && ask.includes('Duolingo') && !ask.includes('Internet'), ask);
            assert.ok(sec('Overlaps').includes('2 subscriptions of type video'));
            assert.ok(sec('Paid from').includes('Everyday9 subscriptions€87.35 a month'));
        """)

    def test_a_not_used_answer_fills_could_save_and_changes_nothing_else(self):
        self.run_script("""
            open('review');
            q('[data-rv-use="netflix:no"]').click();
            const save = sec('Could save');
            assert.ok(save.includes('€155.88 a year') && save.includes('Marked as not used on 24 Sep'), save);
            assert.ok(!sec('Still using these?').includes('Netflix'));
            assert.equal(app.document.activeElement.dataset.rvUse, 'duolingo:yes', 'focus moves to the next question');
            q('[data-rv-use="duolingo:yes"]').click();
            assert.equal(q('.rv-sheet [aria-label="Still using these?"]'), null);
            q('.rv-sheet [data-rv-close]').click();
            assert.ok(q('#day-22').textContent.includes('Netflix'), 'the subscription stays');
        """)

    def test_the_cost_views(self):
        self.run_script("""
            open('costs');
            const tiles = qa('.sv-tile').map((x) => x.getAttribute('aria-label'));
            assert.equal(tiles.length, 12);
            assert.equal(tiles[1], 'November 2026, planned 123.84 euros, 8 charges');
            assert.ok(q('.sv-tile.high'), 'November is above the average month');
            const rows = qa('.sv-row').map((x) => x.getAttribute('aria-label'));
            assert.equal(rows[0], 'Internet: 12 charges, 2 Oct to 2 Sep');
            assert.ok(rows.includes('Antivirus: 1 charge, 3 Nov to 3 Nov'));
            assert.equal(qa('.sv-chg').length, 1, 'the Netflix price change');
            const types = sec('By type');
            assert.ok(types.includes('Video€322.76 · 30.47%') && types.includes('Other€173.75 · 16.40%'), types);  // four types and Other (WC-24); two decimals that add up to 100.00 (decision 3)
            const cmp = sec('Compared with the last 12 months');
            assert.ok(cmp.includes('Incomplete') && cmp.includes('Recorded subtotal€664.74Oct 2025 to Sep 2026') && cmp.includes('Planned€1,059.19Oct 2026 to Sep 2027'), cmp);
            assert.ok(cmp.includes('3 months unavailable') && !cmp.includes('%'), cmp);
            assert.ok(sec('Share of the month').includes('€88.27 of €1,378.226.40%'));
        """)

    def test_month_switch_and_what_if(self):
        self.run_script("""
            open('costs');
            q('[data-rv-per="month"]').click();
            const rows = sec('By subscription');
            assert.ok(rows.includes('NetflixAverage a month€13.91'), rows);  // 166.88 / 12, half-even
            assert.equal(app.document.activeElement.dataset.rvPer, 'month');
            q('[data-rv-off="Internet"]').click(); q('[data-rv-off="Netflix"]').click();
            const what = sec('What if');
            assert.ok(what.includes('Save €465.68 in 12 months, ≈\u00a0€38.81 a month'), what);  // 298.80 + 166.88
            assert.ok(what.includes('What if€593.51'), what);
            assert.equal(qa('.rv-sheet [role="switch"][aria-checked="true"]').length, 2);
            assert.ok(!what.includes('Nothing is paused or cancelled') && what.includes('Leave out of the plan'), 'the toggle header names the choice; no reassurance footer');;
        """)

    def test_the_detail_sheet_shows_the_stored_type(self):
        self.run_script("""
            q('#day-22 [data-sub="netflix"]').click();
            assert.ok(sheet().textContent.includes('TypeVideo'));
        """)


if __name__ == "__main__":
    unittest.main()
