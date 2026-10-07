"""Check calendar events and generated content without browser layout."""
import pathlib
import subprocess
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
MOCKUP = ROOT / "docs/design/mockups/upcoming-calendar.html"


class UpcomingMockupAuditP2Tests(unittest.TestCase):
    def run_script(self, script):
        result = subprocess.run(
            ["node", "-e", "const assert = require('node:assert/strict'); "
             "const {loadMockup} = require('./tools/tests/mockup_runtime.cjs'); "
             "const app = loadMockup(process.argv[1]); " + script, str(MOCKUP)],
            cwd=ROOT, capture_output=True, text=True, check=False, timeout=20,
        )
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_recorded_add_saves_an_expense_in_the_selected_day_and_space(self):
        self.run_script("""
            app.run("S.view='recorded'; S.day=9; render();");
            app.document.querySelector('.addbar button').click();
            let sheet = app.document.querySelector('.sheet');
            assert.equal(sheet.getAttribute('aria-label'), 'Add record');
            assert.ok(sheet.textContent.includes('Wed 9 Sep'));
            assert.ok(sheet.textContent.includes('Personal'));
            assert.ok(!sheet.textContent.includes('Repeats'));
            const count = app.run('RECORDED.length');
            const planned = app.run('JSON.stringify(PLANNED)');
            const input = (label, value) => {
              const field = app.document.querySelector(`input[aria-label="${label}"]`);
              field.value = value; field.dispatchEvent({type:'input'});
            };
            input('Amount in EUR', '-3'); input('Record name', 'Lunch at market');
            assert.ok(app.document.querySelector('[data-record="save"]').disabled);
            assert.equal(app.run('RECORDED.length'), count);
            input('Amount in EUR', '12.34');
            app.document.querySelector('[data-record="save"]').click();
            assert.ok(app.document.querySelector('.sheet').textContent.includes('Saved'));
            assert.equal(app.run('RECORDED.length'), count + 1);
            assert.equal(app.run('JSON.stringify(RECORDED.at(-1))'), JSON.stringify({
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
        self.run_script("""
            app.run("S.view='recorded'; S.day=9; render();");
            app.document.querySelector('.addbar button').click();
            assert.equal(app.document.querySelector('.sheet').getAttribute('aria-label'), 'Add record');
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
        self.run_script("""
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


if __name__ == "__main__":
    unittest.main()
