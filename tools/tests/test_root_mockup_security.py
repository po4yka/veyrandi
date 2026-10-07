"""Check hash inputs and output markup; the harness does not render browser layout."""
import os
import pathlib
import subprocess
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
MOCKUP = os.environ.get(
    "MOCKUP_PATH", str(ROOT / "docs/design/mockups/root-screens-v2.html")
)


class RootMockupSecurityTests(unittest.TestCase):
    def run_script(self, script):
        result = subprocess.run(
            ["node", "-e", "const assert = require('node:assert/strict'); "
             "const {loadMockup} = require('./tools/tests/mockup_runtime.cjs'); "
             "const mockup = process.argv[1]; " + script, MOCKUP],
            cwd=ROOT, capture_output=True, text=True, check=False, timeout=20,
        )
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_hash_markup_cannot_create_elements_or_survive_canonical_url(self):
        self.run_script("""
            const payload = '<img data-injected="yes" src="x" onerror="alert(1)">';
            for (const field of ['screen', 'mode', 'pal', 'size', 'lead', 'lang', 'chips', 'detail']) {
              const runtime = loadMockup(mockup);
              runtime.location.hash = '#' + new URLSearchParams({[field]: payload});
              runtime.run('readHash(); render();');
              assert.ok(runtime.document.querySelector('[data-injected]') === null, field);
              assert.ok(!decodeURIComponent(runtime.location.hash).includes(payload), field);
            }
        """)

    def test_inherited_screen_and_language_names_fall_back_without_error(self):
        self.run_script("""
            for (const field of ['screen', 'lang']) {
              for (const value of ['constructor', 'toString', '__proto__']) {
                const runtime = loadMockup(mockup);
                runtime.location.hash = '#' + new URLSearchParams({[field]: value});
                runtime.run('readHash(); render();');
                const params = new URLSearchParams(runtime.location.hash.slice(1));
                assert.equal(params.get(field), field === 'screen' ? 'overview' : 'en');
                assert.ok(runtime.nodes.stage.textContent.includes('Overview'));
              }
            }
        """)

    def test_supported_hash_values_round_trip_and_invalid_mode_keeps_current_view(self):
        self.run_script("""
            const runtime = loadMockup(mockup);
            const expected = {screen: 'capital', mode: 'dark', pal: 'copper',
              size: 'xxL', lead: 'ink', lang: 'ru', chips: 'flat', detail: 'ro'};
            runtime.location.hash = '#' + new URLSearchParams(expected);
            runtime.run('readHash(); render();');
            assert.deepEqual(Object.fromEntries(new URLSearchParams(runtime.location.hash.slice(1))), expected);
            runtime.location.hash = '#mode=unsupported';
            runtime.run('readHash(); render();');
            assert.equal(new URLSearchParams(runtime.location.hash.slice(1)).get('mode'), 'dark');
            assert.ok(runtime.document.querySelector('.app').classList.contains('dark'));
        """)

    def test_review_metadata_escapes_dynamic_text(self):
        self.run_script("""
            const runtime = loadMockup(mockup);
            runtime.run(`S.size = '<img data-injected="metadata">'; render();`);
            assert.ok(runtime.document.querySelector('[data-injected]') === null);
            assert.ok(runtime.nodes.stage.innerHTML.includes('&lt;img data-injected=&quot;metadata&quot;&gt;'));
        """)


if __name__ == "__main__":
    unittest.main()
