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

    def test_dirty_entry_dismissal_keeps_or_explicitly_discards_fields(self):
        self.run_script("""
            for (const dismissal of ['Close', 'Cancel', 'Escape']) {
              click('add'); click('entry:Expense');
              const values = {'entry-title':'Draft lunch', 'entry-amount':'12.34', 'entry-date':'2026-09-19'};
              for (const [id, value] of Object.entries(values)) page.nodes[id].value = value;
              const dismiss = () => {
                const dialog = page.document.querySelector('[role="dialog"]');
                if (dismissal === 'Escape') dialog.dispatchEvent({type:'keydown',key:'Escape'});
                else dialog.querySelectorAll('button').find(button => button.textContent === dismissal).click();
              };
              dismiss();
              const keep = page.document.querySelector('[data-action="keep-entry"]');
              assert.ok(keep, dismissal + ' must ask before discarding');
              keep.click();
              for (const [id, value] of Object.entries(values)) assert.equal(page.nodes[id].value, value);
              dismiss(); click('discard-entry');
              assert.equal(page.document.querySelector('[role="dialog"]'), null);
              click('add'); click('entry:Expense');
              assert.equal(page.nodes['entry-title'].value, '');
              assert.equal(page.nodes['entry-amount'].value, '');
              assert.equal(page.nodes['entry-date'].value, '2026-09-24');
              click('close');
              assert.equal(page.document.querySelector('[role="dialog"]'), null, 'clean form closes directly');
            }
            click('add'); click('entry:Expense');
            page.nodes['entry-date'].value = '2026-09-20';
            click('close');
            assert.ok(page.document.querySelector('[data-action="keep-entry"]'), 'date-only change is dirty');
            click('keep-entry');
            assert.equal(page.nodes['entry-date'].value, '2026-09-20');
            page.nodes['entry-title'].value = 'Reviewed lunch';
            page.nodes['entry-amount'].value = '7.80';
            click('review-entry'); click('close'); click('keep-entry');
            assert.ok(page.document.querySelector('[role="dialog"]').textContent.includes('Reviewed lunch'));
            click('entry:Expense');
            assert.equal(page.nodes['entry-amount'].value, '7.80');
            click('close');
            page.document.querySelector('[data-act="lang:ru"]').click();
            assert.ok(page.document.querySelector('[role="dialog"]').textContent.includes('Продолжить ввод'));
            page.document.querySelector('[role="dialog"]').dispatchEvent({type:'keydown',key:'Escape'});
            assert.equal(page.nodes['entry-title'].value, 'Reviewed lunch');
            assert.equal(page.nodes['entry-amount'].value, '7.80');
            click('close');
            page.document.querySelector('[data-act="scenario:normal"]').click();
            click('add'); click('close');
            assert.equal(page.document.querySelector('[role="dialog"]'), null, 'scenario reset clears the pending decision');
        """)

    def test_record_back_restores_source_scope_scroll_and_focus(self):
        self.run_script("""
            const routes = [
              ['overview', ['category-records:overview:groceries']],
              ['overview', ['cash-week:3', 'cash-operations']],
              ['analytics', ['segment:Period:Week', 'period:previous', 'analytics-flow']],
              ['analytics', ['segment:Period:Month', 'category-records:analytics:eating']],
            ];
            for (const [root, actions] of routes) {
              page.document.querySelector('[data-act="scenario:normal"]').click();
              page.document.querySelector('[data-go="' + root + '"]').click();
              for (const action of actions) click(action);
              const parent = page.document.querySelector('[role="dialog"]');
              const sourceText = parent.textContent;
              const scope = page.document.querySelector('.stepper').textContent;
              const space = page.document.querySelector('.spacebtn').textContent;
              parent.scrollTop = 217;
              const recordAction = parent.querySelector('[data-action^="record:"]').dataset.action;
              click(recordAction);
              const back = page.document.querySelector('[data-action="sheet-back"]');
              assert.ok(back, root + ' record needs Back to its source list');
              back.click();
              const restored = page.document.querySelector('[role="dialog"]');
              assert.equal(restored.textContent, sourceText);
              assert.equal(restored.scrollTop, 217);
              assert.equal(page.document.activeElement.dataset.action, recordAction);
              assert.equal(page.document.querySelector('.stepper').textContent, scope);
              assert.equal(page.document.querySelector('.spacebtn').textContent, space);
              click(recordAction); click('close');
              assert.equal(page.document.querySelector('[role="dialog"]'), null, 'Close exits the whole task');
            }
            page.document.querySelector('[data-go="overview"]').click();
            click('category-records:overview:groceries'); click('record:market');
            page.document.querySelector('[data-act="scenario:hidden"]').click();
            click('private-detail');
            const hidden = page.document.querySelector('[role="dialog"]');
            assert.ok(hidden.textContent.includes('Amounts are hidden'));
            assert.ok(!hidden.textContent.includes('52.75'));
            assert.equal(hidden.querySelector('[data-action="sheet-back"]'), null);
        """)


if __name__ == "__main__":
    unittest.main()
