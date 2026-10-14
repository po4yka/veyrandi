"""Design audit of 2026-10-14, upcoming calendar (WC-03 to WC-30): generated content and labels, not layout."""
import pathlib
import subprocess
import unittest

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


if __name__ == "__main__":
    unittest.main()
