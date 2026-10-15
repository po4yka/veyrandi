"""Design audit of 2026-10-14, lane Analytics, Ask AI, and system surfaces: template checks of the fixes; this does not render a browser."""
import json
import os
import pathlib
import re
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
const type = (id, v) => { const i = page.document.getElementById(id); if (!i) throw new Error('missing field ' + id); i.value = v; i.dispatchEvent({type: 'input'}); };
"""

# Words that name the prototype, not the product (AS-5, OT-03). The app layer reads every string through tr() and msg(), so the translation tables list all of its text.
PROTOTYPE_EN = re.compile(r"\b(?:demo|fixtures?|synthetic|mock-?up|prototype|samples?|simulated|simulation|stand-in|previews?|browsers?)\b|(?<!for )(?<!For )\bexamples?\b", re.I)
PROTOTYPE_RU = re.compile(r"превью|(?<![а-яё])пример(?:а|у|е|ом|ы|ов|ам|ами|ах)?(?![а-яё])|макет|синтетич|синтетик|искусственн\w+ данн|фикстур|образ[её]ц|образц|имитац|прототип|браузер", re.I)

# Product concepts that use one of the words: a preview of a change, a file, or a share before it happens (Russian: предпросмотр), the system browser that a link opens in, and a placeholder that shows a site name. Each entry is a whole source string.
PRODUCT_USES = {
    "Budget limit preview", "Change preview", "Open the preview", "Preview", "Restore preview", "Preview of the attachment", "PDF preview",
    "Preview of the file", "Period preview", "Preview check", "Preview fact sharing", "Fact sharing preview", "Preview reminder notification",
    "Reminder notification preview", "preview-only", "Preparing the change preview\u2026",
    "Turn on the automation in Shortcuts. Dismissing the preview creates nothing.",
    "The privacy policy opens in your browser.", "Opened in your browser.", "It opens in your browser. Veyrandi sends nothing.",
    "Complete the source verification in its secure browser.", "Enter a website such as example.org.", "Try an example",
}
PRODUCT_MESSAGES = {"ruleBody", "coverIntro", "anPvConflict", "anPvMissing", "stAskOff"}

DUMP = "JSON.stringify({ru: Object.entries(RU_COPY), msgs: Object.entries(MESSAGES), orb: Object.values(ORB_STATES)})"


def run_script(script, boot="page.run('render()'); "):
    return subprocess.run(
        ["node", "-e", "const assert = require('node:assert/strict'); "
         f"const {{loadMockup}} = require({json.dumps(str(RUNTIME))}); "
         f"const page = loadMockup({json.dumps(str(MOCKUP))}); " + boot + PRELUDE + script],
        cwd=ROOT, capture_output=True, text=True, check=False, timeout=90,
    )


class AuditOct14AnalyticsSystemTests(unittest.TestCase):
    def assert_script(self, script, boot="page.run('render()'); "):
        result = run_script(script, boot)
        self.assertEqual(result.returncode, 0, result.stderr + result.stdout)
        return result.stdout

    # AS-5, OT-03
    def test_no_app_text_names_the_prototype(self):
        out = self.assert_script("console.log(run(" + json.dumps(DUMP) + "));")
        tables = json.loads(out)
        hits = []
        for key, ru in tables["ru"]:
            if key in PRODUCT_USES:
                continue
            if PROTOTYPE_EN.search(key) or PROTOTYPE_RU.search(ru) or PROTOTYPE_EN.search(ru):
                hits.append(f"{key} => {ru}")
        for ident, (en, ru) in tables["msgs"]:
            if ident in PRODUCT_MESSAGES:
                continue
            if PROTOTYPE_EN.search(en) or PROTOTYPE_RU.search(ru):
                hits.append(f"{ident}: {en} => {ru}")
        for en, ru in tables["orb"]:
            if en in PRODUCT_USES:
                continue
            if PROTOTYPE_EN.search(en) or PROTOTYPE_RU.search(ru):
                hits.append(f"orb: {en} => {ru}")
        self.assertEqual([], hits)

    def test_prototype_inputs_sit_in_the_review_panel_not_in_the_app(self):
        self.assert_script("""
            const panelText = text('#panel');
            for (const w of ['Voice sample', 'Receipt image', 'The recovery kit words are a sample', 'Join links', 'The passcode still unlocks']) assert.ok(panelText.includes(w), 'the review panel holds: ' + w);
            for (const lang of ['en', 'ru']) {
              run("S.lang='" + lang + "'; S.screen='overview'; render()");
              const app = text('#stage');
              assert.ok(!/passcode: \\d|Preview passcode|Код-пароль в этом/.test(app), 'the app never prints the prototype passcode');
            }
        """)


if __name__ == "__main__":
    unittest.main()
