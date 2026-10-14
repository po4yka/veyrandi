"""Design audit of 2026-10-14, widgets (WC-01 to WC-30): generated content and labels, not layout."""
import pathlib
import subprocess
import unittest
from decimal import Decimal

ROOT = pathlib.Path(__file__).resolve().parents[2]
MOCKUP = ROOT / "docs/design/mockups/widgets.html"


class WidgetsAuditOct14(unittest.TestCase):
    def run_script(self, script):
        result = subprocess.run(
            ["node", "-e", "const assert = require('node:assert/strict'); "
             "const {loadMockup} = require('./tools/tests/mockup_runtime.cjs'); "
             "const app = loadMockup(process.argv[1]); "
             "const html = (code) => { app.nodes.stage.innerHTML = app.run(code); return app.nodes.stage; }; "
             "const text = (code) => html(code).textContent; " + script, str(MOCKUP)],
            cwd=ROOT, capture_output=True, text=True, check=False, timeout=30,
        )
        self.assertEqual(result.returncode, 0, result.stderr)

    # WC-02: the Budget widget uses the root ledger values that the Cash flow widget already shows.
    def test_wc02_budget_envelopes_equal_the_ledger_categories(self):
        spent = {"groceries": Decimal("243.10"), "eating": Decimal("168.40"), "transport": Decimal("96.22")}
        total = sum(spent.values())
        self.assertEqual(total, Decimal("507.72"))
        self.run_script(f"""
            const expected = {{groceries: '243.10', eating: '168.40', transport: '96.22'}};
            for (const e of app.run('D.envelopes')) assert.equal(e.spent.toFixed(2), expected[e.c], e.c);
            const cats = Object.fromEntries(app.run('D.cats'));
            for (const e of app.run('D.envelopes')) assert.equal(e.spent, cats[e.c], 'envelope equals the Cash flow category ' + e.c);
            const b = app.run('D.budget');
            assert.equal(b.spent.toFixed(2), '{total}');
            assert.equal(b.remaining.toFixed(2), '-107.72');
            const last = b.cum.at(-1);
            assert.equal(last[0], 24); assert.equal(last[1].toFixed(2), '{total}');
        """)

    def test_wc02_budget_small_shows_the_over_state_with_the_negative_symbol(self):
        self.run_script("""
            const t = text('WIDGETS.budget.s()');
            assert.ok(t.includes('108'), 'whole units on a small widget');
            assert.ok(t.includes('−'), 'the remaining figure is negative');
            assert.ok(/Over/.test(t), 'the status says Over');
            assert.ok(!/Ahead of/.test(t), 'no pace status while over');
            const d = html('WIDGETS.budget.s()');
            assert.ok(d.querySelector('.bar i.over'), 'the bar is in the over color');
            assert.ok(!d.querySelector('.bar b'), 'an over bar has no even-pace tick');
            const label = d.querySelector('.w').getAttribute('aria-label');
            assert.ok(/over by €107\\.72/.test(label), label);
            assert.ok(!/ahead of/i.test(label), label);
        """)

    def test_wc02_budget_medium_and_large_agree(self):
        self.run_script("""
            for (const size of ['m', 'l']) {
              const t = text(`WIDGETS.budget.${size}()`);
              assert.ok(t.includes('107.72'), size);
              assert.ok(/Over €107\\.72/.test(t), size + ' status: ' + t);
              assert.ok(!/Ahead of/.test(t), size);
            }
            const rows = html('WIDGETS.budget.l()').querySelectorAll('.row');
            assert.equal(rows.length, 3);
            const joined = rows.map((r) => r.textContent).join('|');
            assert.ok(/Groceries.*€6\\.90 left/.test(joined), joined);
            assert.ok(/Eating out.*Over €48\\.40/.test(joined), joined);
            assert.ok(/Transport.*Over €66\\.22/.test(joined), joined);
        """)

    # WC-06: the circular gauge fills with the remaining share, the same quantity as its value.
    def test_wc06_circular_gauge_fills_with_the_remaining_share(self):
        self.run_script("""
            app.run('S.lockAmounts = true; S.hidden = false;');
            const dash = (markup) => Number(markup.match(/stroke-dasharray="([\\d.]+) /)[1]);
            const c = 2 * Math.PI * 34;
            const over = html('lockBoard()');
            const ring = over.querySelector('.circ').innerHTML;
            assert.equal(dash(ring), 0, 'over budget: nothing remains, the ring is empty');
            assert.ok(over.querySelector('.circ').textContent.includes('−€108') || over.querySelector('.circ').textContent.includes('−'), 'the value is negative');
            app.run('D.budget.spent = 372; D.budget.remaining = 28;');
            const ok = html('lockBoard()').querySelector('.circ').innerHTML;
            assert.ok(Math.abs(dash(ok) - (28 / 400) * c) < 0.1, 'the fill equals remaining / limit');
        """)


if __name__ == "__main__":
    unittest.main()
