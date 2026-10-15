"""Design audit round 2 of 2026-10-15, flows and sheets (R2F): template checks of the fixes; this does not render a browser."""
import json
import os
import pathlib
import subprocess
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
MOCKUP = pathlib.Path(os.environ.get("MOCKUP_PATH", ROOT / "docs/design/mockups/root-screens.html"))
RUNTIME = ROOT / "tools/tests/mockup_runtime.cjs"
PRELUDE = """
const q = (s) => page.document.querySelector(s), qa = (s) => page.document.querySelectorAll(s);
const run = (s) => page.run(s);
const click = (a) => { const el = q('[data-action="' + a + '"]'); assert.ok(el, 'no control for ' + a); el.click(); };
const text = (s) => { const el = q(s); assert.ok(el, 'no element for ' + s); return el.textContent; };
const flat = (s) => text(s).replace(/\\u00a0/g, ' ');
const dialog = () => flat('[role="dialog"]');
"""


def run_script(script, boot="page.run('render()'); "):
    return subprocess.run(
        ["node", "-e", "const assert = require('node:assert/strict'); "
         f"const {{loadMockup}} = require({json.dumps(str(RUNTIME))}); "
         f"const page = loadMockup({json.dumps(str(MOCKUP))}); " + boot + PRELUDE + script],
        cwd=ROOT, capture_output=True, text=True, check=False, timeout=90,
    )


class AuditOct15FlowsTests(unittest.TestCase):
    def assert_script(self, script, boot="page.run('render()'); "):
        result = run_script(script, boot)
        self.assertEqual(result.returncode, 0, result.stderr + result.stdout)
        return result.stdout

    # R2F-01: a read-only space draws no editing control, so no Cover action
    def test_read_only_planning_has_no_cover_action(self):
        self.assert_script("""
            run("S.screen='planning'; S.detail='rw'; render()");
            assert.ok(qa('[data-action^="cover:"]').length >= 2, 'the editable space offers Cover on the over envelopes');
            run("S.detail='ro'; render()");
            assert.equal(qa('[data-action^="cover:"]').length, 0, 'no Cover action in a read-only space');
        """)

    # R2F-07: one status line under the space label says why Add is missing (DESIGN.md section 13)
    def test_read_only_root_screens_state_the_reason(self):
        self.assert_script("""
            for (const screen of ['overview', 'transactions', 'planning', 'capital']) {
              run("S.detail='rw'; S.screen='" + screen + "'; render()");
              assert.equal(qa('.rostat').length, 0, screen + ' editable: no status line');
              run("S.detail='ro'; render()");
              assert.equal(qa('.rostat').length, 1, screen + ' read-only: one status line');
              assert.ok(/Read-only space/.test(flat('.rostat')), flat('.rostat'));
            }
            run("S.lang='ru'; render()");
            assert.ok(/Только для чтения|только для чтения/.test(flat('.rostat')), flat('.rostat'));
        """)
