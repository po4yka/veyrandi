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
                assert.ok(text.includes('€822.50'));
                assert.ok(accessible.includes('Lari account €822.50'));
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
                assert.ok(text.includes('Ahead of pace'));
                assert.ok(text.includes('€28'));
                assert.ok(text.includes('Rent'));
                assert.ok(board.querySelector('.bar'));
              } else {
                for (const sensitive of ['Ahead of pace', '€28', '€702', 'Rent', 'Internet']) {
                  assert.ok(!markup.includes(sensitive), `Generic Lock Screen exposes ${sensitive}`);
                }
                assert.ok(text.includes('6 days left'));
                assert.ok(text.includes('2 planned this week'));
                assert.ok(text.includes('Next: Thu 1 Oct'));
                assert.equal(board.querySelector('.bar'), null);
                // Safe date progress must not change with financial progress.
                app.run('globalThis.savedBudget = {...D.budget}; D.budget.spent=100; D.budget.pace=.2;');
                assert.equal(app.run('lockBoard()'), markup);
                app.run('Object.assign(D.budget, savedBudget);');
              }
            }
        """)


if __name__ == "__main__":
    unittest.main()
