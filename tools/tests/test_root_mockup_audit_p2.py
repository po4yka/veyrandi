"""Check audited root interactions through generated content and control events."""
import pathlib
import subprocess
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
MOCKUP = ROOT / "docs/design/mockups/root-screens.html"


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
            const variants = ['mode:dark', 'pal:sage', 'size:xxL', 'lead:ink',
                              'chips:flat', 'profile:compact', 'lang:ru', 'hash'];
            const fields = {
              entry: {'entry-payee':'Draft lunch', 'entry-amount':'12.34', 'entry-date':'2026-09-19'},
              cover: {'cover-source':'groceries', 'cover-amount':'5.00'},
              search: {'search-query':'Market'},
              ai: {'ai-query':'What changed this month?'},
            };
            for (const [task, values] of Object.entries(fields)) {
              page.document.querySelector('[data-act="scenario:normal"]').click();
              if (task === 'entry') { click('add'); click('entry:Expense'); }
              if (task === 'cover') { page.document.querySelector('[data-go="planning"]').click(); click('cover:eating'); }
              if (task === 'search') { page.document.querySelector('[data-go="transactions"]').click(); click('search'); }
              if (task === 'ai') { page.run("ST.ai.route = 'device'"); page.document.querySelector('[data-go="analytics"]').click(); click('ai'); }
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
            for (const dismissal of ['Close', 'Back', 'Escape']) {
              click('add'); click('entry:Expense');
              const values = {'entry-payee':'Draft lunch', 'entry-amount':'12.34', 'entry-date':'2026-09-19'};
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
              assert.equal(page.nodes['entry-payee'].value, '');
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
            page.nodes['entry-payee'].value = 'Reviewed lunch';
            page.nodes['entry-amount'].value = '7.80';
            click('close'); click('keep-entry');
            assert.equal(page.nodes['entry-payee'].value, 'Reviewed lunch');
            click('entry-type:Expense');
            assert.equal(page.nodes['entry-amount'].value, '7.80');
            click('close');
            page.document.querySelector('[data-act="lang:ru"]').click();
            assert.ok(page.document.querySelector('[role="dialog"]').textContent.includes('Продолжить ввод'));
            page.document.querySelector('[role="dialog"]').dispatchEvent({type:'keydown',key:'Escape'});
            assert.equal(page.nodes['entry-payee'].value, 'Reviewed lunch');
            assert.equal(page.nodes['entry-amount'].value, '7.80');
            click('close');
            page.document.querySelector('[data-act="scenario:normal"]').click();
            click('add'); click('close');
            assert.equal(page.document.querySelector('[role="dialog"]'), null, 'scenario reset clears the pending decision');
        """)

    def test_record_back_restores_source_scope_scroll_and_focus(self):
        self.run_script("""
            const routes = [
              ['overview', ['category-page:groceries', 'category-records:overview:groceries']], /* the category row pushes its page; the page sentence opens the records */
              ['overview', ['cash-list', 'cash-day:24', 'cash-operations']],
              ['analytics', ['segment:Period:Week', 'period:previous', 'analytics-flow', 'cash-op-day:16']], /* AS-2: the report lists its days; a day opens its records */
              ['analytics', ['segment:Period:Month', 'category-page:eating', 'category-records:analytics:eating']],
            ];
            for (const [root, actions] of routes) {
              page.document.querySelector('[data-act="scenario:normal"]').click();
              page.document.querySelector('[data-go="' + root + '"]').click();
              for (const action of actions) click(action);
              const parent = page.document.querySelector('[role="dialog"]');
              const sourceText = parent.textContent;
              const scope = page.document.querySelector('.stepper')?.textContent || '';
              const space = page.document.querySelector('.spacebtn')?.textContent || '';
              parent.querySelector('.body').scrollTop = 217; /* the sheet body is the scroller */
              const recordAction = parent.querySelector('[data-action^="record:"]').dataset.action;
              click(recordAction);
              const back = page.document.querySelector('[data-action="sheet-back"]');
              assert.ok(back, root + ' record needs Back to its source list');
              back.click();
              const restored = page.document.querySelector('[role="dialog"]');
              assert.equal(restored.textContent, sourceText);
              assert.equal(restored.querySelector('.body').scrollTop, 217);
              assert.equal(page.document.activeElement.dataset.action, recordAction);
              assert.equal(page.document.querySelector('.stepper')?.textContent || '', scope);
              assert.equal(page.document.querySelector('.spacebtn')?.textContent || '', space);
              click(recordAction); click('close');
              assert.equal(page.document.querySelector('[role="dialog"]'), null, 'Close exits the whole task');
            }
            page.document.querySelector('[data-go="overview"]').click();
            click('category-page:groceries'); click('category-records:overview:groceries'); click('record:market');
            page.document.querySelector('[data-act="scenario:hidden"]').click();
            click('private-detail');
            const hidden = page.document.querySelector('[role="dialog"]');
            assert.ok(hidden.textContent.includes('Amounts are hidden'));
            assert.ok(!hidden.textContent.includes('52.75'));
            assert.equal(hidden.querySelector('[data-action="sheet-back"]'), null);
        """)

    def test_planning_days_scroll_one_agenda_and_expand_without_changing_scope(self):
        self.run_script("""
            page.document.querySelector('[data-go="planning"]').click();
            assert.ok(page.document.querySelector('#planning-agenda'), 'Planning needs one day-grouped agenda');
            const requests = [];
            page.nodes.scroll.constructor.prototype.scrollIntoView = function () { requests.push(this.id); };
            const records = () => page.document.querySelectorAll('#planning-agenda [data-detail-key]').map(x => x.dataset.detailKey);
            const originalRecords = records();
            const scope = page.document.querySelector('.stepper').textContent;
            const space = page.document.querySelector('.spacebtn').textContent;
            click('agenda-day:2026-09-26');
            assert.equal(page.document.querySelector('[role="dialog"]'), null);
            assert.equal(requests.at(-1), 'agenda-2026-09-26');
            assert.equal(page.document.activeElement.id, 'agenda-2026-09-26');
            assert.equal(page.document.querySelector('[data-action="agenda-day:2026-09-26"]').getAttribute('aria-pressed'), 'true');
            page.nodes.scroll.scrollTop = 444;
            page.nodes.scroll.dispatchEvent({type:'scroll'});
            assert.equal(page.document.querySelector('[data-action="agenda-day:2026-09-26"]').getAttribute('aria-pressed'), 'true');
            click('agenda-expand');
            const sheet = () => page.document.querySelector('[role="dialog"]');
            assert.ok(sheet(), 'Expand opens the month sheet');
            assert.ok(sheet().querySelector('[data-day="2026-09-01"]'), 'the month grid keeps every day of the month, a day before today as an inactive tile');
            assert.equal(sheet().querySelector('[data-weekday]').getAttribute('data-weekday'), '1');
            const firstDayIndex = () => [...sheet().querySelector('#month-grid').children].findIndex(x => x.dataset.day === '2026-09-01');
            assert.equal(firstDayIndex(), 1, 'Tuesday 1 Sep follows one Monday-first gap');
            const selectedDate = '2026-09-30';
            click('agenda-day:' + selectedDate);
            assert.equal(sheet(), null, 'selecting a day closes the month sheet');
            assert.equal(requests.at(-1), 'agenda-' + selectedDate);
            for (const variant of ['weekStart:sunday', 'lang:ru', 'mode:dark', 'profile:compact']) {
              page.document.querySelector('[data-act="' + variant + '"]').click();
              assert.equal(page.document.querySelector('[data-action="agenda-day:' + selectedDate + '"]').getAttribute('aria-pressed'), 'true');
              assert.deepEqual(records(), originalRecords);
            }
            click('agenda-expand');
            assert.equal(sheet().querySelector('[data-weekday]').getAttribute('data-weekday'), '0');
            assert.equal(firstDayIndex(), 2, 'Tuesday 1 Sep follows two Sunday-first gaps');
            assert.equal(page.document.querySelector('[data-action="agenda-expand"]').textContent, 'Развернуть');
            assert.ok(page.location.hash.includes('weekStart=sunday'));
            click('close');
            assert.equal(sheet(), null);
            assert.equal(page.document.querySelectorAll('#planning-calendar [data-action^="agenda-day:"]').length, 7);
            assert.equal(page.document.querySelector('[data-action="agenda-day:' + selectedDate + '"]').getAttribute('aria-pressed'), 'true');
            page.document.querySelector('[data-act="lang:en"]').click();
            assert.equal(page.document.querySelector('.stepper').textContent, scope);
            assert.equal(page.document.querySelector('.spacebtn').textContent, space);
            assert.deepEqual(records(), originalRecords);
            assert.ok(page.document.getElementById('agenda-' + selectedDate).textContent.includes('No planned payment'));
            click('agenda-day:2026-10-01');
            assert.equal(requests.at(-1), 'agenda-2026-10-01');
            assert.ok(page.document.getElementById('agenda-2026-10-01').textContent.includes('Rent'));
            assert.deepEqual(records(), originalRecords);
        """)

    def test_summary_sentences_are_single_controls_with_scoped_details(self):
        self.run_script("""
            const expected = {
              overview: ['Cash flow', '1–24 Sep', '3,410.00', '1,378.22'],
              planning: ['September budget scope', '507.72', '870.50'],
              capital: ['Net worth change', '8,983.22', '11,059.00', '2,075.78'],
            };
            for (const [root, facts] of Object.entries(expected)) {
              page.document.querySelector('[data-go="' + root + '"]').click();
              if (root === 'overview') { click('cash-list'); click('cash-day:24'); }
              const sentence = page.document.querySelector('.sent');
              assert.equal(sentence.tagName, 'BUTTON', root + ' summary needs native keyboard activation');
              assert.equal(sentence.getAttribute('type'), 'button');
              assert.equal(sentence.getAttribute('aria-haspopup'), 'dialog');
              assert.equal(sentence.disabled, false);
              assert.equal(sentence.querySelectorAll('button,a,input').length, 0, 'chip is not a separate control');
              sentence.click();
              const detail = page.document.querySelector('[role="dialog"]');
              for (const fact of facts) assert.ok(detail.textContent.includes(fact), root + ' detail needs ' + fact);
              if (root === 'overview') assert.equal(detail.querySelectorAll('[data-action^="record:"]').length, 23);
              click('close');
              assert.equal(page.document.activeElement.dataset.action, sentence.dataset.action);
            }
            page.document.querySelector('[data-go="overview"]').click();
            const summary = page.document.querySelector('.sent');
            summary.dispatchEvent({type:'keydown',key:'F10',shiftKey:true});
            assert.ok(page.document.querySelector('[role="dialog"]'), 'chip destination has a keyboard context route');
            click('category-records:overview:housing');
            assert.ok(page.document.querySelector('[role="dialog"]').textContent.includes('Housing'));
            click('close');
            for (const root of Object.keys(expected)) {
              page.document.querySelector('[data-act="scenario:hidden"]').click();
              page.document.querySelector('[data-go="' + root + '"]').click();
              assert.equal(page.document.querySelector('.sent'), null, 'hidden state exposes no financial summary');
            }
            page.document.querySelector('[data-act="scenario:empty"]').click();
            page.document.querySelector('[data-go="overview"]').click();
            assert.equal(page.document.querySelector('.sent'), null);
            page.document.querySelector('[data-act="scenario:incomplete"]').click();
            page.document.querySelector('[data-go="capital"]').click();
            const partial = page.document.querySelector('.sent');
            assert.ok(partial && partial.textContent.includes('incomplete'), 'the partial state has its own sentence');
            assert.equal(partial.dataset.action, 'valuation-basis');
            assert.ok(page.document.querySelector('[data-action="valuation-basis"]'));
        """)


if __name__ == "__main__":
    unittest.main()
