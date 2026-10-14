"""Design audit of 2026-10-14, lane Overview and Transactions: template checks of the fixes; this does not render a browser."""
import json
import pathlib
import subprocess
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
MOCKUP = ROOT / "docs/design/mockups/root-screens.html"
RUNTIME = ROOT / "tools/tests/mockup_runtime.cjs"
PRELUDE = """
const q = (s) => page.document.querySelector(s), qa = (s) => page.document.querySelectorAll(s);
const run = (s) => page.run(s), act = (a) => page.run('handleAction(' + JSON.stringify(a) + ', null)');
const click = (a) => { const el = q('[data-action="' + a + '"]'); assert.ok(el, 'no control for ' + a); el.click(); };
const panel = (a) => { const el = q('[data-act="' + a + '"]'); assert.ok(el, 'no review option ' + a); el.click(); };
const text = (s) => { const el = q(s); assert.ok(el, 'no element for ' + s); return el.textContent; };
"""


def run_script(script, boot="page.run('render()'); "):
    return subprocess.run(
        ["node", "-e", "const assert = require('node:assert/strict'); "
         f"const {{loadMockup}} = require({json.dumps(str(RUNTIME))}); "
         f"const page = loadMockup({json.dumps(str(MOCKUP))}); " + boot + PRELUDE + script],
        cwd=ROOT, capture_output=True, text=True, check=False, timeout=90,
    )


class AuditOct14OvertimeTests(unittest.TestCase):
    def assert_script(self, script, boot="page.run('render()'); "):
        result = run_script(script, boot)
        self.assertEqual(result.returncode, 0, result.stderr + result.stdout)
        return result.stdout

    # OT-01 / AS-1
    def test_ru_category_health_is_not_the_run_status(self):
        self.assert_script("""
            run("S.lang='ru'; render()");
            assert.equal(run("tr('Health')"), 'Здоровье', 'the category keeps its RU name');
            assert.ok(run("Object.hasOwn(RU_COPY, 'Run status')"), 'the run status has its own key');
            assert.equal(run("tr('Run status')"), 'Состояние работы');
            assert.ok(!run("auProfileBody.toString()").includes("auPair('Health'"), 'the profile page does not label the run status Health');
        """)


if __name__ == "__main__":
    unittest.main()
