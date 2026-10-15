"""Design audit round 3 of 2026-10-15, data-filled flows (R3B): purchase decisions and jobs. Template checks of the fixes; this does not render a browser."""
import json
import os
import pathlib
import subprocess
import unittest
from decimal import Decimal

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


class R3BTestCase(unittest.TestCase):
    def assert_script(self, script, boot="page.run('render()'); "):
        result = run_script(script, boot)
        self.assertEqual(result.returncode, 0, result.stderr + result.stdout)
        return result.stdout


class SeededRecordKindTests(R3BTestCase):
    """The seeded personal records carry their kind, so the source pickers list them."""

    def test_seeded_records_have_a_kind(self):
        self.assert_script("""
            const kinds = run("lfRecords().map(r => [r.id, r.kind, r.amountMinor])");
            assert.ok(kinds.length > 20);
            for (const [id, kind, minor] of kinds) assert.equal(kind, minor > 0 ? 'income' : 'expense', id);
        """)

    def test_business_and_purchase_pickers_list_matching_records(self):
        self.assert_script("""
            assert.equal(run("lfBizCompatible(lfRecords().find(r => r.id === 'rent'), 'expense')"), true);
            assert.equal(run("lfBizCompatible(lfRecords().find(r => r.id === 'salary'), 'income')"), true);
            assert.equal(run("lfBizCompatible(lfRecords().find(r => r.id === 'salary'), 'expense')"), false);
            run("lfOpen('business'); LF.draft.form.name = 'Acme'; LF.draft.form.taxRate = '10'; lfReview(); lfApply()");
            const id = run("lfRows('business')[0].id");
            run("lfOpen('business', '" + id + "', 'link'); Object.assign(LF.draft.form, {actual: 'rent', kind: 'expense', amount: '100.00'})");
            assert.equal(run("lfPlan().error || ''"), '', 'an expense allocation links the seeded rent record');
            run("LF.draft.form.kind = 'income'; LF.draft.form.actual = 'salary'");
            assert.equal(run("lfPlan().error || ''"), '', 'an income allocation links the seeded salary record');
            const owned = run("LF_OWNED_FIELDS.find(f => f[0] === 'actual')[3]().map(o => o[0])");
            assert.ok(owned.includes('rent') && owned.includes('lunch') && !owned.includes('salary'), owned.join());
        """)
