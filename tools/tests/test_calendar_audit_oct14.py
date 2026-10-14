"""Design audit of 2026-10-14, upcoming calendar (WC-03 to WC-30): generated content and labels, not layout."""
import json
import pathlib
import re
import subprocess
import unittest
from decimal import Decimal, ROUND_FLOOR

ROOT = pathlib.Path(__file__).resolve().parents[2]
MOCKUP = ROOT / "docs/design/mockups/upcoming-calendar.html"

# CSSOM values let the existing font-fit pass run; no geometry is asserted.
RUNTIME = """
Object.defineProperty(Object.getPrototypeOf(app.document), 'style', {
  get() { return this._style ||= {}; }
});
app.run("globalThis.getComputedStyle=()=>({fontSize:'48px'}); globalThis.matchMedia=()=>({matches:true});");
Object.getPrototypeOf(app.document).scrollTo = () => {};
const q = (selector) => app.document.querySelector(selector);
const qa = (selector) => app.document.querySelectorAll(selector);
const openCosts = () => app.run("RV.open = 'costs'; DETAIL = null; render();");
const openReview = () => app.run("RV.open = 'review'; DETAIL = null; render();");
"""


def largest_remainder(values, places=2):
    """Independent expectation: shares of the total in percent at 10**-places, largest remainder, summing to exactly 100."""
    total = sum(values)
    unit = Decimal(1).scaleb(-places)
    raw = [v * 100 / total for v in values]
    floors = [r.quantize(unit, rounding=ROUND_FLOOR) for r in raw]
    missing = int(((Decimal(100) - sum(floors)) / unit).to_integral_value())
    order = sorted(range(len(values)), key=lambda i: raw[i] - floors[i], reverse=True)
    for i in order[:missing]:
        floors[i] += unit
    return floors


class CalendarAuditOct14(unittest.TestCase):
    def run_script(self, script):
        result = subprocess.run(
            ["node", "-e", "const assert = require('node:assert/strict'); "
             "const {loadMockup} = require('./tools/tests/mockup_runtime.cjs'); "
             "const app = loadMockup(process.argv[1]); " + RUNTIME + script, str(MOCKUP)],
            cwd=ROOT, capture_output=True, text=True, check=False, timeout=30,
        )
        self.assertEqual(result.returncode, 0, result.stderr)
        return result.stdout

    # WC-03: marks are drawn in a space that does not stretch; a stretched circle is a flat ellipse.
    def test_wc03_charge_stream_marks_are_not_stretched(self):
        self.run_script("""
            openCosts();
            const html = q('.sv-stream').innerHTML;
            for (const svg of html.match(/<svg[^>]*preserveAspectRatio="none"[\\s\\S]*?<\\/svg>/g) || []) {
              assert.ok(!/<circle|<path/.test(svg), 'a stretched svg draws only lines and rectangles: ' + svg.slice(0, 120));
            }
            const rows = qa('.sv-stream .sv-row');
            assert.equal(rows.length, 9, 'one row per subscription');
            const charges = rows.map((r) => r.querySelectorAll('.sv-dot').length);
            assert.deepEqual(charges, [12, 12, 12, 12, 12, 12, 1, 12, 1], 'a dot per planned charge, the yearly ones once: ' + charges);
            assert.equal(qa('.sv-chg').length, 1, 'one price change (Netflix)');
            assert.equal(q('.sv-chg').tagName, 'SPAN', 'the triangle is not drawn in the stretched space');
        """)

    # WC-12: the count under a day is 11 pt or more and the Today pill leaves it room (layout is checked in a render; this guards the sizes).
    def test_wc12_day_counts_are_readable_and_the_today_pill_is_compact(self):
        css = MOCKUP.read_text(encoding="utf-8")
        count = re.search(r"\.cal \.c \.cnt\{[^}]*font:\d+ (\d+)px", css)
        self.assertIsNotNone(count)
        self.assertGreaterEqual(int(count.group(1)), 11, "the count is not under 11 pt")
        xl = re.search(r"\.app\.xl \.cal \.c \.cnt\{font-size:(\d+)px", css)
        self.assertGreaterEqual(int(xl.group(1)), 13)
        pill = re.search(r"\.cal \.c\.today \.n\{[^}]*padding:(\d+)px (\d+)px;right:(\d+)px", css)
        self.assertIsNotNone(pill)
        self.assertLessEqual(int(pill.group(2)), 4, "a compact pill: at most 4 pt of horizontal padding")
        self.assertLessEqual(int(pill.group(3)), 3)

    # WC-30: the Recorded list opens at the selected day, not at 1 Sep.
    def test_wc30_recorded_list_opens_at_the_selected_day(self):
        self.run_script("""
            const proto = Object.getPrototypeOf(app.document);
            const calls = [];
            Object.defineProperty(proto, 'offsetTop', { get() { const m = /^day-(\\d+)$/.exec(this.id || ''); return m ? Number(m[1]) * 100 : 0; } });
            proto.scrollTo = (o) => calls.push(o.top);
            app.run("S.view = 'recorded'; S.day = 24; render();");
            assert.deepEqual(calls, [24 * 100 - 118], 'the Recorded list scrolls to the selected day group: ' + calls);
            calls.length = 0;
            app.run("S.day = 1; render();");
            assert.deepEqual(calls, [], 'the first group needs no scroll');
            app.run("S.view = 'planned'; S.day = 24; render();");
            assert.deepEqual(calls, [], 'the Planned page opens on its lead');
        """)

    # WC-09: Add subscription never suggests a service that the space already tracks.
    def test_wc09_add_picker_does_not_suggest_tracked_services(self):
        self.run_script("""
            app.run("S.view = 'planned'; render();");
            q('.addbar button').click();
            const tracked = app.run("rvSubs().map((x) => x.n.toLowerCase())");
            for (const c of Object.values(app.run('CANDIDATES'))) assert.ok(!tracked.includes(c.name.toLowerCase()), c.name + ' is already tracked');
            const tiles = qa('#pick-results .svc button');
            const brands = tiles.filter((t) => t.dataset.brand);
            assert.equal(brands.length, 5);
            for (const t of brands) {
              assert.ok(t.dataset.sub, t.dataset.brand + ' opens the tracked subscription');
              assert.equal(t.dataset.add, undefined, t.dataset.brand + ' starts no new draft');
              assert.ok(/Added/.test(t.textContent), t.textContent);
            }
            assert.ok(tiles.some((t) => t.dataset.brand === '' && t.dataset.add === 'custom'), 'Custom stays');
            brands.find((t) => t.dataset.brand === 'spotify').click();
            assert.equal(app.run('DETAIL'), 'spotify');
        """)

    # WC-21: the record sheet has the shape of the subscription form: the amount first, the name in caption style under it, then the grouped rows.
    def test_wc21_record_sheet_is_amount_first(self):
        self.run_script("""
            app.run("S.view = 'recorded'; render();");
            q('.addbar button').click();
            const sheet = q('.sheet');
            assert.equal(sheet.getAttribute('aria-label'), 'Add a record');
            const entry = sheet.querySelector('.amt-entry');
            assert.ok(entry, 'the amount-first block');
            const fields = entry.querySelectorAll('[data-record-field]');
            assert.deepEqual(fields.map((f) => f.dataset.recordField), ['amount', 'name'], 'the amount first, the name under it');
            assert.ok(entry.querySelector('.cur'), 'the currency is a control');
            assert.ok(!/Amount · EUR/.test(sheet.textContent), 'no amount row');
            assert.deepEqual(sheet.querySelectorAll('.grp .cell .k').map((k) => k.textContent), ['Date', 'Saves to', 'Pays from', 'Category']);
            const type = (el, v) => { el.value = v; el.dispatchEvent({ type: 'input' }); };
            type(fields[0], '12.50'); type(fields[1], 'Lunch');
            assert.ok(/Save €12\\.50/.test(q('[data-record="save"]').textContent), q('[data-record="save"]').textContent);
        """)

    # WC-22: a pushed page has its own title.
    def test_wc22_pushed_pages_have_their_own_titles(self):
        self.run_script("""
            app.run("subscriptionPreset('repeat'); render();");
            assert.equal(q('.sheet .ttl').textContent, 'Repeats');
            app.run("subscriptionPreset('found'); render();");
            assert.equal(q('.sheet .ttl').textContent, 'Found in your records');
            app.run("subscriptionPreset('filled'); render();");
            assert.equal(q('.sheet .ttl').textContent, 'Add subscription');
            app.run("subscriptionPreset('pick'); render();");
            assert.equal(q('.sheet .ttl').textContent, 'Add subscription');
        """)

    # WC-25: the review says a match once, lists no matched row, and the what-if names what to do.
    def test_wc25_review_does_not_repeat_matches(self):
        self.run_script("""
            openReview();
            const sheetText = q('.rv-sheet').textContent;
            assert.equal((sheetText.match(/Matching record found/g) || []).length, 0, 'no row repeats the match');
            const check = q('.rv-sheet [aria-label="Checked against records"]');
            assert.ok(/Matching records found/.test(check.textContent), 'one statement for the section');
            assert.equal(check.querySelectorAll('.rv-row').length, 0, 'a matched subscription has no row');
            openCosts();
            assert.ok(!/Turn on a subscription to see the plan without it/.test(q('.rv-sheet').textContent));
            assert.ok(/Choose subscriptions to leave out and see the plan without them\\./.test(q('.rv-sheet').textContent));
        """)

    # Owner decision 3: full views show two decimals (largest remainder at 0.01, sum 100.00); the spoken value equals the shown value.
    def test_decision3_cost_views_show_two_decimal_shares_that_sum_to_100(self):
        renewals = [Decimal(v) for v in ("24.90", "12.99", "12.99", "12.00", "9.99", "6.99", "2.99")]  # Internet, YouTube, Netflix, Mobile plan, Spotify, Duolingo, iCloud+
        expected = largest_remainder(renewals)
        self.assertEqual(sum(expected), Decimal("100.00"))
        shown = ["%s%%" % v for v in expected]
        output = self.run_script("""
            openCosts();
            const sept = q('.rv-sheet [aria-label="Subscriptions in September"]');
            console.log(JSON.stringify({ pcs: sept.querySelectorAll('.pc').map((p) => p.textContent), strip: sept.querySelector('.substrip').getAttribute('aria-label') }));
        """)
        data = json.loads(output)
        self.assertEqual(data["pcs"], shown)
        for text in shown:
            self.assertIn(text, data["strip"], "the spoken value equals the shown value")
        # By type: the legend shares sum to 100.00 and the month share is one two-decimal ratio
        output = self.run_script("""
            openCosts();
            const legend = q('.rv-sheet [aria-label="By type"]').querySelectorAll('.cell .v').map((v) => v.textContent);
            const share = q('.rv-sheet [aria-label="Share of the month"]').textContent;
            console.log(JSON.stringify({ legend, share }));
        """)
        data = json.loads(output)
        total = sum(Decimal(re.search(r"([\d.]+)%$", v).group(1)) for v in data["legend"])
        self.assertEqual(total, Decimal("100.00"), data["legend"])
        for v in data["legend"]:
            self.assertRegex(v, r"\d\.\d\d%$")
        month_ratio = (Decimal(8827) / Decimal(137822) * 100).quantize(Decimal("0.01"))
        self.assertIn("%s%%" % month_ratio, data["share"])
        self.assertIn("€88.27 of €1,378.22", data["share"], "the detail shows the exact ratio")

    def test_decision3_radial_readout_and_russian_format(self):
        years = [Decimal(v) for v in ("298.80", "166.88", "155.88", "144.00", "119.88", "83.88", "39.99", "35.88", "14.00")]  # the nine subscriptions over 12 months, largest first
        expected = largest_remainder(years)
        self.assertEqual(sum(expected), Decimal("100.00"))
        output = self.run_script("""
            openCosts();
            q('[data-rv="sub"]').click();
            const first = q('#sub-forecast .fc-read').textContent;
            console.log(JSON.stringify({ first }));
        """)
        self.assertIn("%s%% of the 12-month total" % expected[0], json.loads(output)["first"])
        output = self.run_script("""
            app.run("S.lang = 'ru'; render();");
            openCosts();
            console.log(JSON.stringify({ pcs: q('.rv-sheet [aria-label="Сентябрь"], .rv-sheet').textContent.match(/\\d+,\\d\\d\\s%/g) }));
        """)
        self.assertTrue(json.loads(output)["pcs"], "Russian shares use a comma and a space before the sign")

    # WC-23: the radial labels are 44 pt targets and the tick text follows larger text. "Largest in November" is declined: November is the unique maximum.
    def test_wc23_radial_targets_and_tick_text(self):
        css = MOCKUP.read_text(encoding="utf-8")
        label = re.search(r"\.rd-lbl\{[^}]*min-width:(\d+)px;min-height:(\d+)px", css)
        self.assertGreaterEqual(int(label.group(1)), 44)
        self.assertGreaterEqual(int(label.group(2)), 44)
        tick = re.search(r"\.rd-tick\{font:\d+ (\d+)px", css)
        self.assertGreaterEqual(int(tick.group(1)), 11)
        self.assertRegex(css, r"\.app\.xl \.rd-tick\{font-size:1[3-9]px")
        self.run_script("""
            openCosts();
            const months = app.run('fcMonths()').map((m) => m.c100);
            const max = Math.max(...months);
            assert.equal(months.filter((c) => c === max).length, 1, 'one largest month: the claim is true');
            assert.ok(/Largest in November: €123\\.84/.test(q('#sub-forecast .fc-read').textContent));
        """)

    # WC-24: "By type" groups beyond four types as Other.
    def test_wc24_by_type_has_at_most_five_ink_levels(self):
        output = self.run_script("""
            openCosts();
            const sec = q('.rv-sheet [aria-label="By type"]');
            const names = sec.querySelectorAll('.cell .k').map((k) => k.textContent);
            const levels = new Set(sec.querySelectorAll('.sv-seg').map((r) => r.getAttribute('style')));
            console.log(JSON.stringify({ names, levels: [...levels] }));
        """)
        data = json.loads(output)
        self.assertEqual(len(data["names"]), 5, data)
        self.assertEqual(data["names"][-1], "Other")
        self.assertLessEqual(len(data["levels"]), 5, data)

    # WC-26 (DESIGN.md section 12 applies hidden mode to every surface that shows amounts): the calendar has a hidden mode.
    def test_wc26_hidden_mode_masks_every_amount_and_share(self):
        output = self.run_script("""
            app.location.hash = '#hidden=1'; app.run('readHash(); render();');
            assert.equal(app.run('S.hidden'), true);
            assert.ok(app.location.hash.includes('hidden=1'), 'the key round-trips');
            const money = /[€₾]\\s?[\\d][\\d.,]*|[\\d][\\d.,]*\\s?€/;
            const bad = [];
            const scan = (name) => { const t = q('#stage').innerHTML.replace(/aria-hidden="true"/g, ''); const m = money.exec(t.replace(/<[^>]*>/g, ' ')); const label = /aria-label="[^"]*(?:[€₾]\\s?\\d|\\d\\s?€|\\d+(?:[.,]\\d+)?\\s?(?:euros|%))[^"]*"/.exec(t); if (m || label) bad.push(name + ': ' + (m ? m[0] : label[0])); };
            for (const view of ['planned', 'recorded']) { app.run(`S.view = '${view}'; DETAIL = null; RV.open = ''; render();`); scan(view); }
            app.run("S.view = 'planned'; RV.open = 'costs'; render();"); scan('costs');
            app.run("RV.open = 'review'; render();"); scan('review');
            app.run("RV.open = ''; DETAIL = 'netflix'; render();"); scan('detail');
            app.run("DETAIL = null; subscriptionPreset('pick'); render();"); scan('pick');
            app.run("subscriptionPreset('found'); render();"); scan('found');
            console.log(JSON.stringify({ bad, cost: (app.run("RV.open = 'costs'; DETAIL = null; subscriptionPreset(''); render();"), q('.rv-sheet').textContent) }));
        """)
        data = json.loads(output)
        self.assertEqual(data["bad"], [])
        self.assertIn("Amounts are hidden", data["cost"])
        self.assertIn("€••••", data["cost"])
        self.assertNotIn("Largest in", data["cost"], "the plan names stay; its marks and readout do not")

    # Owner decision 4: a projected figure carries the approximate sign and no sentence says "about" or "estimated"; hidden mode shows no mark.
    def test_decision4_yearly_projection_carries_the_approx_sign(self):
        self.run_script("""
            app.run("subscriptionPreset('filled'); render();");
            const help = q('.amt-entry .help').textContent;
            assert.ok(/≈\\s€155\\.88 a year/.test(help), help);
            assert.ok(!/about|estimat/i.test(q('.sheet').textContent), 'no word repeats the sign');
            app.run("subscriptionPreset('saved'); render();");
            assert.ok(/≈\\s€[\\d.]+ a year/.test(q('.saved').textContent), q('.saved').textContent);
            openCosts();
            app.run("RV.off = ['Internet']; render();");
            assert.ok(/Save €298\\.80 in 12 months, ≈\\s€24\\.90 a month/.test(q('.rv-sheet').textContent), q('.rv-sheet').textContent.slice(0, 300));
            app.run("S.hidden = true; subscriptionPreset('filled'); render();");
            assert.ok(!/≈/.test(q('.amt-entry .help').textContent), 'hidden mode shows no mark');
        """)


if __name__ == "__main__":
    unittest.main()
