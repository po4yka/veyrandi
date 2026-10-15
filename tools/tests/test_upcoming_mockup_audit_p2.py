"""Check calendar events and generated content without browser layout."""
import pathlib
import subprocess
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
MOCKUP = ROOT / "docs/design/mockups/upcoming-calendar.html"

# CSSOM values let the existing font-fit pass run; no geometry is asserted.
SUBSCRIPTION_RUNTIME = """
Object.defineProperty(Object.getPrototypeOf(app.document), 'style', {
  get() { return this._style ||= {}; }
});
app.run("globalThis.getComputedStyle=()=>({fontSize:'48px'});");
const input = (label,value) => {
  const field=app.document.querySelectorAll('input').find(el=>el.getAttribute('aria-label')===label);
  assert.ok(field, `Missing input ${label}`);
  field.value=value; field.dispatchEvent({type:'input'});
};
"""


class UpcomingMockupAuditP2Tests(unittest.TestCase):
    def run_script(self, script):
        result = subprocess.run(
            ["node", "-e", "const assert = require('node:assert/strict'); "
             "const {loadMockup} = require('./tools/tests/mockup_runtime.cjs'); "
             "const app = loadMockup(process.argv[1]); "
             "Object.getPrototypeOf(app.document).scrollTo = () => {}; " + script, str(MOCKUP)],  # the Recorded list scrolls to the selected day; no position is asserted here
            cwd=ROOT, capture_output=True, text=True, check=False, timeout=20,
        )
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_recorded_add_saves_an_expense_in_the_selected_day_and_space(self):
        self.run_script(SUBSCRIPTION_RUNTIME + """
            app.run("S.view='recorded'; S.day=9; render();");
            app.document.querySelector('.addbar button').click();
            let sheet = app.document.querySelector('.sheet');
            assert.equal(sheet.getAttribute('aria-label'), 'Add a record');
            assert.ok(sheet.textContent.includes('Wed 9 Sep'));
            assert.ok(sheet.textContent.includes('Personal'));
            assert.ok(!sheet.textContent.includes('Repeats'));
            const count = app.run('RECORDED.length');
            const planned = app.run('JSON.stringify(PLANNED)');
            const enter = (label, value) => {
              const field = app.document.querySelector(`input[aria-label="${label}"]`);
              field.value = value; field.dispatchEvent({type:'input'});
            };
            enter('Amount in EUR', '-3'); enter('Record name', 'Lunch at market');
            assert.ok(app.document.querySelector('[data-record="save"]').disabled);
            assert.equal(app.run('RECORDED.length'), count);
            enter('Amount in EUR', '12.34');
            app.document.querySelector('[data-record="save"]').click();
            assert.ok(app.document.querySelector('.sheet').textContent.includes('Saved'));
            assert.equal(app.run('RECORDED.length'), count + 1);
            assert.equal(app.run('JSON.stringify(RECORDED.at(-1))'), JSON.stringify({
                id: `record-${count}`, space: 'personal', cur: 'EUR', kind: 'expense', accepted: true,
              d:9, n:'Lunch at market', c:'uncat', v:12.34, a:'Everyday'
            }));
            app.document.querySelector('[data-record="done"]').click();
            assert.equal(app.document.querySelector('.sheet'), null);
            assert.ok(app.document.querySelector('#day-9').textContent.includes('Lunch at market'));
            assert.ok(app.document.querySelector('.lead').textContent.includes('1,390.56'));
            assert.equal(app.run('JSON.stringify(PLANNED)'), planned);
            app.run("S.view='planned'; render();");
            app.document.querySelector('.addbar button').click();
            assert.equal(app.document.querySelector('.sheet').getAttribute('aria-label'), 'Add subscription');
        """)

    def test_record_cancel_requires_discard_without_creating_a_record(self):
        self.run_script(SUBSCRIPTION_RUNTIME + """
            app.run("S.view='recorded'; S.day=9; render();");
            app.document.querySelector('.addbar button').click();
            assert.equal(app.document.querySelector('.sheet').getAttribute('aria-label'), 'Add a record');
            const count = app.run('RECORDED.length');
            const field = app.document.querySelector('input[aria-label="Record name"]');
            field.value='Draft lunch'; field.dispatchEvent({type:'input'});
            app.document.querySelector('[data-record="close"]').click();
            assert.ok(app.document.querySelector('[aria-label="Discard this record?"]'));
            app.document.querySelector('[data-record="keep"]').click();
            assert.equal(app.document.querySelector('input[aria-label="Record name"]').value, 'Draft lunch');
            app.document.querySelector('[data-record="close"]').click();
            app.document.querySelector('[data-record="discard"]').click();
            assert.equal(app.document.querySelector('.sheet'), null);
            assert.equal(app.run('RECORDED.length'), count);
        """)

    def test_recorded_future_day_keeps_its_date_and_explicit_label(self):
        self.run_script(SUBSCRIPTION_RUNTIME + """
            app.run("S.view='recorded'; S.day=30; render();");
            app.document.querySelector('.addbar button').click();
            for (const [label,value] of [['Amount in EUR','5.00'],['Record name','Future expense']]) {
              const field=app.document.querySelector(`input[aria-label="${label}"]`);
              field.value=value; field.dispatchEvent({type:'input'});
            }
            app.document.querySelector('[data-record="save"]').click();
            app.document.querySelector('[data-record="done"]').click();
            assert.ok(app.document.querySelector('#day-30').textContent.includes('Dated after today'));
            assert.ok(app.document.querySelector('.lead').textContent.includes('1–30 Sep'));
        """)

    def test_subscription_trial_repeat_back_and_save_keep_the_draft(self):
        self.run_script(SUBSCRIPTION_RUNTIME + """
            app.run('render();');
            app.document.querySelector('[data-act="add:trial"]').click();
            input('Note','Keep this note');
            app.document.querySelector('[data-add="repeat"]').click();
            app.document.querySelector('[aria-label="Back"]').click();
            assert.equal(app.document.querySelector('[role="switch"]').getAttribute('aria-checked'), 'true');
            assert.equal(app.document.querySelector('input[aria-label="Note"]').value, 'Keep this note');
            input('Subscription amount in EUR','-4');
            assert.ok(app.document.querySelector('.savebar [data-add="saved"]').disabled);
            assert.ok(app.document.querySelector('.help[role="alert"]'));
            input('Subscription amount in EUR','27.55');
            assert.equal(app.document.querySelector('.help[role="alert"]'), null);
            app.document.querySelector('[data-add="repeat"]').click();
            app.document.querySelector('[data-cycle="yearly"]').click();
            app.document.querySelector('[data-act="mode:dark"]').click();
            assert.equal(app.document.querySelector('input[aria-label="Subscription amount in EUR"]').value, '27.55');
            app.document.querySelector('.savebar [data-add="saved"]').click();
            const saved=app.document.querySelector('.saved').textContent;
            assert.ok(saved.includes('€27.55 a year'));
            assert.ok(saved.includes('Free until Thu 22 Oct'));
        """)

    def test_subscription_service_switch_and_discard_keep_unrelated_input(self):
        self.run_script(SUBSCRIPTION_RUNTIME + """
            app.run('render();');
            app.document.querySelector('[data-act="add:custom"]').click();
            input('Service name, required','Local gym');
            input('Note','Personal note');
            app.document.querySelector('[data-add="repeat"]').click();
            app.document.querySelector('[aria-label="Back"]').click();
            assert.equal(app.document.querySelector('.payee input')?.value, 'Local gym');
            input('Subscription amount in EUR','27.55');
            app.document.querySelector('[role="switch"]').click();
            app.document.querySelector('[aria-label="Back"]').click();
            app.document.querySelector('[data-cand="parking"]').click();
            assert.equal(app.document.querySelector('input[aria-label="Note"]').value, 'Personal note');
            assert.equal(app.document.querySelector('input[aria-label="Subscription amount in EUR"]').value, '27.55');
            assert.ok(app.document.querySelector('.sheet').textContent.includes('Every 2 months'));
            assert.equal(app.document.querySelector('[role="switch"]').getAttribute('aria-checked'), 'true');
            app.document.querySelector('[aria-label="Close"][data-add="discard"]').click();
            app.document.querySelector('.ask [data-add="back"]').click();
            assert.equal(app.document.querySelector('input[aria-label="Note"]').value, 'Personal note');
            app.document.querySelector('[aria-label="Close"][data-add="discard"]').click();
            app.document.querySelector('.ask [data-add=""]').click();
            assert.equal(app.document.querySelector('.sheet'), null);
            app.document.querySelector('.addbar button').click();
            app.document.querySelector('[data-cand="backup"]').click();
            assert.equal(app.document.querySelector('input[aria-label="Note"]').value, '');
            assert.equal(app.document.querySelector('[role="switch"]').getAttribute('aria-checked'), 'false');
        """)

    def test_subscription_clean_form_checks_dirty_state_when_dismissed(self):
        self.run_script(SUBSCRIPTION_RUNTIME + """
            app.run('render();');
            for (const selector of ['.sheet [aria-label="Close"]', '.dim']) {
              app.document.querySelector('[data-act="add:empty"]').click();
              input('Subscription amount in EUR','25.00');
              app.document.querySelector(selector).click();
              assert.ok(app.document.querySelector('[aria-label="Discard this subscription?"]'), selector);
              app.document.querySelector('.ask [data-add="back"]').click();
              assert.equal(app.document.querySelector('input[aria-label="Subscription amount in EUR"]').value, '25.00');
              app.document.querySelector('.sheet [aria-label="Close"]').click();
              app.document.querySelector('.ask [data-add=""]').click();
              assert.equal(app.document.querySelector('.sheet'), null);
            }
        """)

    def test_subscription_repeat_back_ignores_prior_discard_return_target(self):
        self.run_script(SUBSCRIPTION_RUNTIME + """
            app.run('render();');
            app.document.querySelector('[data-act="add:filled"]').click();
            input('Note','Keep across service selection');
            app.document.querySelector('.sheet [aria-label="Back"]').click();
            app.document.querySelector('.sheet [aria-label="Close"]').click();
            app.document.querySelector('.ask [data-add="back"]').click();
            app.document.querySelector('[data-cand="backup"]').click();
            app.document.querySelector('[data-add="repeat"]').click();
            app.document.querySelector('.sheet [aria-label="Back"]').click();
            assert.ok(app.document.querySelector('input[aria-label="Subscription amount in EUR"]'));
            assert.equal(app.document.querySelector('.sheet .svc'), null);
            assert.equal(app.document.querySelector('input[aria-label="Note"]').value, 'Keep across service selection');
            assert.equal(app.document.querySelector('.payee input').value, 'Cloud backup');
        """)

    def test_subscription_first_candidate_defaults_and_later_edits_survive(self):
        self.run_script(SUBSCRIPTION_RUNTIME + """
            app.run('render();');
            for (const entry of ['review', 'hash']) {
              if (entry === 'review') app.document.querySelector('[data-act="add:pick"]').click();
              else { app.location.hash='#add=pick'; app.run('readHash(); render();'); }
              app.document.querySelector('[data-cand="electricity"]').click();
              assert.equal(app.document.querySelector('input[aria-label="Subscription amount in EUR"]').value, '50.50', entry);
              assert.ok(app.document.querySelector('.chip2[aria-pressed="true"]').textContent.includes('Housing'));
              input('Subscription amount in EUR','27.55'); input('Note','Keep candidate edits');
              app.document.querySelector('[role="switch"]').click();
              app.document.querySelector('[data-add="repeat"]').click();
              app.document.querySelector('[data-cycle="yearly"]').click();
              app.document.querySelector('.sheet [aria-label="Back"]').click();
              app.document.querySelector('[data-cand="backup"]').click();
              assert.equal(app.document.querySelector('input[aria-label="Subscription amount in EUR"]').value, '27.55');
              assert.ok(app.document.querySelector('.chip2[aria-pressed="true"]').textContent.includes('Housing'));
              assert.equal(app.document.querySelector('input[aria-label="Note"]').value, 'Keep candidate edits');
              assert.equal(app.document.querySelector('[role="switch"]').getAttribute('aria-checked'),'true');
              assert.ok(app.document.querySelector('.sheet').textContent.includes('Yearly'));
              assert.equal(app.document.querySelector('.payee input').value,'Cloud backup');
            }
        """)

    def test_week_start_changes_grid_order_without_changing_financial_days(self):
        self.run_script("""
            app.run("S.day=24; render();");
            const dates=app.run('JSON.stringify(VIEWS)');
            const selected=app.document.querySelector('[data-day="24"]').getAttribute('aria-label');
            const sunday=app.document.querySelector('[data-act="weekStart:sunday"]');
            assert.ok(sunday, 'Week-start preference is missing');
            const headings=()=>app.document.querySelectorAll('.cal .wd span').map(el=>el.textContent);
            const dayOneOffset=()=>app.document.querySelectorAll('.cal .grid .c').findIndex(el=>el.dataset.day==='1');
            assert.deepEqual(headings(), ['Mon','Tue','Wed','Thu','Fri','Sat','Sun']);
            assert.equal(dayOneOffset(),1);
            sunday.click();
            assert.deepEqual(headings(), ['Sun','Mon','Tue','Wed','Thu','Fri','Sat']);
            assert.equal(dayOneOffset(),2);
            assert.equal(app.document.querySelector('[data-day="24"]').getAttribute('aria-label'),selected);
            assert.equal(app.document.querySelector('[data-day="24"]').getAttribute('aria-pressed'),'true');
            assert.equal(app.run('JSON.stringify(VIEWS)'),dates);
            const saved=app.location.hash;
            assert.equal(new URLSearchParams(saved.slice(1)).get('weekStart'),'sunday');
            app.document.querySelector('[data-act="weekStart:monday"]').click();
            assert.equal(dayOneOffset(),1);
            app.location.hash=saved; app.run('readHash(); render();');
            assert.equal(dayOneOffset(),2);
            assert.equal(app.document.querySelector('[data-day="24"]').getAttribute('aria-pressed'),'true');
            app.location.hash='#weekStart=unsupported'; app.run('readHash(); render();');
            assert.equal(dayOneOffset(),2);
        """)


if __name__ == "__main__":
    unittest.main()
