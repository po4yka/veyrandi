"""Check generated widget content and labels; this does not render native widgets."""
import pathlib
import subprocess
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
MOCKUP = ROOT / "docs/design/mockups/widgets.html"


class WidgetMockupPrivacyTests(unittest.TestCase):
    def run_script(self, script):
        result = subprocess.run(
            ["node", "-e", "const assert = require('node:assert/strict'); "
             "const {loadMockup} = require('./tools/tests/mockup_runtime.cjs'); "
             "const app = loadMockup(process.argv[1]); " + script, str(MOCKUP)],
            cwd=ROOT, capture_output=True, text=True, check=False, timeout=20,
        )
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_account_original_and_reporting_amounts_follow_hidden_mode(self):
        self.run_script("""
            for (const hidden of [false, true, false]) {
              app.run(`S.hidden=${hidden};`);
              app.nodes.stage.innerHTML = app.run('WIDGETS.accounts.m()');
              const widget = app.document.querySelector('.w');
              const text = widget.textContent;
              const accessible = widget.getAttribute('aria-label');
              assert.ok(text.includes('Lari account'));
              assert.ok(text.includes('Bank'));
              if (hidden) {
                for (const amount of ['2,350.00', '2350.00', '822.50', '11,855.00']) {
                  assert.ok(!widget.innerHTML.includes(amount), `Hidden content exposes ${amount}`);
                  assert.ok(!accessible.includes(amount), `Hidden label exposes ${amount}`);
                }
                assert.ok(accessible.includes('amounts hidden'));
              } else {
                assert.ok(text.includes('₾2,350.00 · Bank'));
                assert.ok(text.includes('€822.50') && text.includes('≈'));
                assert.ok(accessible.includes('Lari account about €822.50'));
              }
            }
        """)

    def test_lock_screen_financial_cues_require_permission_and_visible_amounts(self):
        self.run_script("""
            for (const hidden of [false, true]) for (const allowed of [false, true]) {
              app.run(`S.hidden=${hidden}; S.lockAmounts=${allowed};`);
              const markup = app.run('lockBoard()');
              app.nodes.stage.innerHTML = markup;
              const board = app.document.querySelector('.lockboard');
              const text = board.textContent;
              assert.ok(text.includes('Thu 24 Sep'));
              if (allowed && !hidden) {
                assert.ok(text.includes('Over budget'));
                assert.ok(text.includes('€108'));
                assert.ok(text.includes('Weekly groceries'));
                assert.ok(board.querySelector('.bar'));
              } else {
                for (const sensitive of ['Over budget', 'Ahead of pace', '€108', '€28', '€45', 'Weekly groceries', 'Music streaming']) {
                  assert.ok(!markup.includes(sensitive), `Generic Lock Screen exposes ${sensitive}`);
                }
                assert.ok(text.replace(/\\u00a0/g, ' ').includes('6 days left'));
                assert.ok(text.includes('1 planned this week'));
                assert.ok(text.includes('Next: Sat 26 Sep'));
                assert.equal(board.querySelector('.bar'), null);
                // Safe date progress must not change with financial progress.
                app.run('globalThis.savedBudget = {...D.budget}; D.budget.spent=100; D.budget.pace=.2;');
                assert.equal(app.run('lockBoard()'), markup);
                app.run('Object.assign(D.budget, savedBudget);');
              }
            }
        """)

    def test_standby_day_and_night_require_surface_permission(self):
        self.run_script("""
            for (const hidden of [false, true]) for (const allowed of [true, false, true]) {
              app.run(`S.hidden=${hidden}; S.lockAmounts=${allowed};`);
              const markup = app.run('standbyBoard()');
              app.nodes.stage.innerHTML = markup;
              const variants = app.document.querySelectorAll('.sb');
              assert.equal(variants.length, 2);
              assert.ok(variants[1].classList.contains('night'));
              for (const variant of variants) {
                const text = variant.textContent;
                if (allowed && !hidden) {
                  assert.ok(text.includes('2,032'));
                  assert.ok(/Over ≈\\s€108/.test(text));
                  assert.ok(variant.querySelector('.bar'));
                  assert.ok(variant.querySelector('.w').getAttribute('aria-label').includes('2,031.78'));
                } else {
                  for (const sensitive of ['€', '2,032', '2,031.78', 'Ahead of pace', 'Over €108',
                                            'Personal', 'Income', 'Expense', 'Difference']) {
                    assert.ok(!variant.innerHTML.includes(sensitive), `Generic StandBy exposes ${sensitive}`);
                  }
                  assert.ok(text.includes('24 Sep'));
                  assert.ok(text.replace(/\\u00a0/g, ' ').includes('6 days'));
                  assert.equal(variant.querySelector('.bar'), null);
                  assert.equal(variant.querySelector('svg.chart'), null);
                  for (const widget of variant.querySelectorAll('.w')) {
                    assert.ok(widget.getAttribute('aria-label'));
                  }
                }
              }
              // Lock Screen permission must not hide Home Screen amounts.
              if (!hidden) {
                const home = app.run('WIDGETS.cash.s()');
                assert.ok(home.includes('2,031.78'));
              }
            }
        """)


if __name__ == "__main__":
    unittest.main()
