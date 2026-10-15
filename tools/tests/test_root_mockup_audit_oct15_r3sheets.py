"""Design audit round 3 of 2026-10-15, sheets (R3B): template checks of the fixes; this does not render a browser."""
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
const flat = (s) => text(s).replace(/\\u00a0|\\u202f/g, ' ');
const dialog = () => flat('[role="dialog"]');
const scroll = () => flat('#scroll');
"""


def run_script(script, boot="page.run('render()'); "):
    return subprocess.run(
        ["node", "-e", "const assert = require('node:assert/strict'); "
         f"const {{loadMockup}} = require({json.dumps(str(RUNTIME))}); "
         f"const page = loadMockup({json.dumps(str(MOCKUP))}); " + boot + PRELUDE + script],
        cwd=ROOT, capture_output=True, text=True, check=False, timeout=90,
    )


class AuditOct15SheetTests(unittest.TestCase):
    def assert_script(self, script, boot="page.run('render()'); "):
        result = run_script(script, boot)
        self.assertEqual(result.returncode, 0, result.stderr + result.stdout)
        return result.stdout

    # R3B-09: a help line that opens a sheet is not pulled under the title
    def test_a_first_help_line_has_no_negative_top_margin(self):
        source = MOCKUP.read_text(encoding="utf-8")
        self.assertIn(".preview-sheet .body > .st-foot:first-child{margin-top:0}", source)

    # R3B-13: while Voice listens, the route cannot change under the recording
    def test_voice_hides_the_route_while_it_listens(self):
        self.assert_script("""
            run("ST.ai.route='device'; REC.panel.mic='allowed'; REC.sync = false");
            click('add'); click('rec-method:voice');
            assert.ok(q('#rec-path') && q('[data-action="rec-fix:route"]'), 'idle Voice shows the route');
            click('rec-voice-start'); run('clearTimeout(REC.voice.timer)');
            assert.ok(!q('#rec-path') && !q('[data-action="rec-fix:route"]'), 'listening Voice hides the route and its link');
            assert.ok(q('[data-action="rec-voice-stop"]'), 'Stop stays in the dock');
            run('recVoiceFinish()');
            run('REC.voice.timer && clearTimeout(REC.voice.timer)');
        """)

    # R3B-14: short Voice and Receipt sheets keep their content height; the review and the form stay large
    def test_short_voice_and_receipt_sheets_are_fitted(self):
        self.assert_script("""
            for (const key of ['rec:voice', 'rec:receipt', 'rec:crop', 'rec:run']) assert.equal(run("recFitted({key:'" + key + "'})"), true, key);
            for (const key of ['rec:review', 'rec:form', 'rec:text']) assert.ok(!run("recFitted({key:'" + key + "'})"), key + ' stays large');
            run("ST.ai.route='device'");
            click('add'); click('rec-method:voice');
            assert.equal(q('[role="dialog"]').getAttribute('data-stack'), null, 'Voice is not the large stack');
        """)



if __name__ == "__main__":
    unittest.main()
