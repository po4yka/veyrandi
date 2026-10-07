"""Check generated widget content and labels; this does not render native widgets."""
import pathlib
import subprocess
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
MOCKUP = ROOT / "docs/design/mockups/widgets.html"


class WidgetMockupContextTests(unittest.TestCase):
    def run_script(self, script):
        result = subprocess.run(
            ["node", "-e", "const assert = require('node:assert/strict'); "
             "const {loadMockup} = require('./tools/tests/mockup_runtime.cjs'); "
             "const app = loadMockup(process.argv[1]); " + script, str(MOCKUP)],
            cwd=ROOT, capture_output=True, text=True, check=False, timeout=20,
        )
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_small_widgets_retain_scope_period_and_freshness(self):
        self.run_script("""
            for (const size of ['L', 'xxL']) for (const stale of [false, true])
            for (const hidden of [false, true]) {
              app.run(`S.size='${size}'; S.stale=${stale}; S.hidden=${hidden};`);
              for (const [name, period] of [['cash', 'Sep'], ['budget', 'Sep'],
                                           ['accounts', 'Today'], ['networth', 'Today'], ['trip', '3–9 Oct']]) {
                app.nodes.stage.innerHTML = app.run(`WIDGETS.${name}.s()`);
                const text = app.document.querySelector('.w').textContent;
                assert.ok(text.includes('Personal'), `${name} must identify its space`);
                assert.ok(text.includes(period), `${name} must retain its period or as-of date`);
                assert.equal(text.includes('Updated 08:12'), stale);
              }
              app.nodes.stage.innerHTML = app.run('WIDGETS.upcoming.m()');
              assert.ok(app.document.querySelector('.w').textContent.includes('Next 14 days'));
              assert.ok(app.document.querySelector('.w').textContent.includes('Personal'));
            }
        """)
