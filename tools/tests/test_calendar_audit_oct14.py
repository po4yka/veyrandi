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


if __name__ == "__main__":
    unittest.main()
