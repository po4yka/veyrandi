"""Check audited root interactions through generated content and control events."""
import pathlib
import subprocess
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
MOCKUP = ROOT / "docs/design/mockups/root-screens-v2.html"


class RootMockupAuditP2Tests(unittest.TestCase):
    def run_script(self, script):
        result = subprocess.run(
            ["node", "-e", "const assert = require('node:assert/strict'); "
             "const {loadMockup} = require('./tools/tests/mockup_runtime.cjs'); "
             "const page = loadMockup(process.argv[1]); page.run('render()'); "
             "const click = action => page.document.querySelector('[data-action=\"' + action + '\"]').click(); "
             + script, str(MOCKUP)],
            cwd=ROOT, capture_output=True, text=True, check=False, timeout=20,
        )
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_review_settings_preserve_live_task_fields(self):
        self.run_script("""
            page.run('window.addEventListener = (type, handler) => { window[type] = handler; }');
            const script = page.source.match(/<script>([\\s\\S]*?)<\\/script>/)[1];
            page.run(script.slice(script.lastIndexOf('\\nreadHash();')));
            const variants = ['mode:dark', 'pal:lagoon', 'size:xxL', 'lead:ink',
                              'chips:flat', 'profile:compact', 'lang:ru', 'hash'];
            const fields = {
              entry: {'entry-title':'Draft lunch', 'entry-amount':'12.34', 'entry-date':'2026-09-19'},
              cover: {'cover-source':'groceries', 'cover-amount':'5.00'},
              search: {'search-query':'Market'},
              ai: {'ai-query':'What changed this month?'},
            };
            for (const [task, values] of Object.entries(fields)) {
              page.document.querySelector('[data-act="scenario:normal"]').click();
              if (task === 'entry') { click('add'); click('entry:Expense'); }
              if (task === 'cover') { page.document.querySelector('[data-go="planning"]').click(); click('cover:eating'); }
              if (task === 'search') { page.document.querySelector('[data-go="transactions"]').click(); click('search'); }
              if (task === 'ai') { page.document.querySelector('[data-go="analytics"]').click(); click('ai'); }
              for (const variant of variants) {
                for (const [id, value] of Object.entries(values)) page.nodes[id].value = value;
                if (variant === 'hash') {
                  page.location.hash = '#mode=light&profile=large';
                  page.run('window.hashchange()');
                } else page.document.querySelector('[data-act="' + variant + '"]').click();
                for (const [id, value] of Object.entries(values)) {
                  // Inspect generated textarea/option content; the harness has no browser value initialization.
                  const field = page.nodes[id];
                  const retained = field.tagName === 'TEXTAREA' ? field.textContent
                    : field.tagName === 'SELECT' ? field.querySelector('option[selected]').getAttribute('value') : field.value;
                  assert.equal(retained, value, task + ' loses ' + id + ' after ' + variant);
                }
              }
            }
        """)


if __name__ == "__main__":
    unittest.main()
