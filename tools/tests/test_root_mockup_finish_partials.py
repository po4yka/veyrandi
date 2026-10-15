"""Design audit of 2026-10-14, round 2: the findings that round 1 left partly fixed (change finish-design-audit-partials)."""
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


class FinishPartialsTests(unittest.TestCase):
    def assert_script(self, script, boot="page.run('render()'); "):
        result = run_script(script, boot)
        self.assertEqual(result.returncode, 0, result.stderr + result.stdout)
        return result.stdout

    # PC-26
    def test_planning_add_has_a_budget_route_named_by_state(self):
        self.assert_script("""
            run("S.screen='planning'; render()"); click('add');
            let d = dialog();
            assert.ok(d.indexOf('Plan ahead') >= 0 && d.indexOf('Edit budget') > d.indexOf('Plan ahead') && d.indexOf('Edit budget') < d.indexOf('Drafts'), 'a budget exists: Edit budget sits in Plan ahead: ' + d.slice(0, 500));
            assert.ok(!/Set a budget/.test(d), 'only one budget entry: ' + d.slice(0, 500));
            click('bud-open');
            d = dialog();
            assert.ok(/Edit budget/.test(d) && /Groceries/.test(d), 'it opens the budget edit sheet: ' + d.slice(0, 300));
            run("closeSheet(true)");
            run("BUD.by.personal = null; render()"); click('add');
            d = dialog();
            assert.ok(d.indexOf('Set a budget') > d.indexOf('Plan ahead') && d.indexOf('Set a budget') < d.indexOf('Drafts') && !/Edit budget/.test(d), 'no budget: Set a budget sits in Plan ahead: ' + d.slice(0, 500));
            click('bud-open');
            d = dialog();
            assert.ok(/Set a budget/.test(d) && /Add an envelope/.test(d), 'it opens the budget create sheet: ' + d.slice(0, 300));
            run("closeSheet(true)");
            run("S.lang='ru'; render()"); click('add');
            d = dialog();
            assert.ok(/Задать бюджет/.test(d) && !/Set a budget/.test(d), 'RU: ' + d.slice(0, 400));
        """)

    def test_other_screens_offer_no_budget_route(self):
        self.assert_script("""
            run("S.screen='overview'; render()"); click('add');
            assert.ok(!/budget/i.test(dialog()), 'Overview Add has no budget entry: ' + dialog().slice(0, 400));
        """)


if __name__ == "__main__":
    unittest.main()
