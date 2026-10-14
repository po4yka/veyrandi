"""Design audit of 2026-10-14, lane Planning and Capital: template checks of the fixes; this does not render a browser."""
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
const run = (s) => page.run(s), act = (a) => page.run('handleAction(' + JSON.stringify(a) + ', null)');
const click = (a) => { const el = q('[data-action="' + a + '"]'); assert.ok(el, 'no control for ' + a); el.click(); };
const panel = (a) => { const el = q('[data-act="' + a + '"]'); assert.ok(el, 'no review option ' + a); el.click(); };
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


class AuditOct14PlanningCapitalTests(unittest.TestCase):
    def assert_script(self, script, boot="page.run('render()'); "):
        result = run_script(script, boot)
        self.assertEqual(result.returncode, 0, result.stderr + result.stdout)
        return result.stdout

    # PC-01
    def test_record_payment_for_an_undated_stage_has_no_date_clause(self):
        self.assert_script("""
            for (const lang of ['en', 'ru']) {
              run("S.lang='" + lang + "'; S.screen='planning'; render(); plnOpenPlan('ps-2')");
              click('pln-pay:ps-2');
              const d = dialog();
              assert.ok(!/undefined|NaN|\\b0 undefined/.test(d), lang + ': no broken date: ' + d.slice(0, 160));
              assert.ok(/Tbilisi trip|Поездка в Тбилиси/.test(d.slice(0, 200)) && !/due|срок/.test(d.slice(0, 200)), lang + ': the settle line names the plan and no due date: ' + d.slice(0, 200));
              run("closeSheet(true)");
            }
        """)


if __name__ == "__main__":
    unittest.main()
