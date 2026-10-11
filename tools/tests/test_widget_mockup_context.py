"""Check generated widget content and labels; this does not render native widgets."""
import json
import pathlib
import subprocess
import unittest
from decimal import Decimal

ROOT = pathlib.Path(__file__).resolve().parents[2]
MOCKUP = ROOT / "docs/design/mockups/widgets.html"


class WidgetMockupContextTests(unittest.TestCase):
    def run_script(self, script):
        result = subprocess.run(
            ["node", "-e", "const assert = require('node:assert/strict'); "
             "const {loadMockup} = require('./tools/tests/mockup_runtime.cjs'); "
             "const app = loadMockup(process.argv[1]); " + script, str(MOCKUP)],
            cwd=ROOT, capture_output=True, text=True, check=False, timeout=20,
        )
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_small_widgets_retain_scope_period_and_freshness(self):
        self.run_script("""
            for (const size of ['L', 'xxL']) for (const stale of [false, true])
            for (const hidden of [false, true]) {
              app.run(`S.size='${size}'; S.stale=${stale}; S.hidden=${hidden};`);
              for (const [name, period] of [['cash', 'Sep'], ['budget', 'Sep'],
                                           ['accounts', 'Today'], ['networth', 'Today'], ['trip', '3–9 Oct']]) {
                app.nodes.stage.innerHTML = app.run(`WIDGETS.${name}.s()`);
                const text = app.document.querySelector('.w').textContent;
                assert.ok(text.includes('Personal'), `${name} must identify its space`);
                assert.ok(text.includes(period), `${name} must retain its period or as-of date`);
                assert.equal(text.includes('Updated 08:12'), stale);
              }
              app.nodes.stage.innerHTML = app.run('WIDGETS.upcoming.m()');
              assert.ok(app.document.querySelector('.w').textContent.includes('Next 14 days'));
              assert.ok(app.document.querySelector('.w').textContent.includes('Personal'));
            }
        """)

    def test_accessible_widget_labels_keep_freshness_scope_and_private_periods(self):
        self.run_script("""
            const widgets = [['cash', 's', 'September'], ['cash', 'm', 'September'],
              ['cash', 'l', 'September'], ['budget', 's', 'September'],
              ['budget', 'm', 'September'], ['budget', 'l', 'September'],
              ['accounts', 's', 'today'], ['accounts', 'm', '24 September'],
              ['upcoming', 'm', 'next 14 days'], ['upcoming', 'l', '7 October'],
              ['networth', 's', 'today'], ['networth', 'm', 'today'],
              ['trip', 's', '3 to 9 October'], ['trip', 'm', '3 to 9 October']];
            for (const stale of [true, false]) for (const hidden of [false, true]) {
              app.run(`S.stale=${stale}; S.hidden=${hidden};`);
              for (const [name, size, period] of widgets) {
                app.nodes.stage.innerHTML = app.run(`WIDGETS.${name}.${size}()`);
                const widget = app.document.querySelector('.w');
                const label = widget.getAttribute('aria-label');
                assert.equal(label.includes('Updated 08:12'), stale, `${name}.${size} freshness`);
                assert.equal(widget.textContent.includes('Updated 08:12'), stale);
                assert.ok(label.includes('Personal'), `${name}.${size} scope`);
                assert.ok(label.includes(period), `${name}.${size} period`);
                if (hidden) {
                  assert.ok(label.includes('amounts hidden'));
                  assert.ok(!/€|₾|ahead|over by|largest|rising|2,031|372\\.00|822\\.50/i.test(label));
                }
              }
            }
            for (const hidden of [false, true]) for (const allowed of [false, true]) {
              app.run(`S.stale=true; S.hidden=${hidden}; S.lockAmounts=${allowed};`);
              app.nodes.stage.innerHTML = app.run('standbyBoard()');
              for (const widget of app.document.querySelectorAll('.w')) {
                const label = widget.getAttribute('aria-label');
                if (allowed && !hidden) {
                  assert.ok(label.includes('Updated 08:12'));
                  assert.ok(label.includes('Personal'));
                } else {
                  assert.ok(!/Personal|€|amounts|ahead|difference/i.test(label));
                }
              }
            }
        """)

    def test_weekly_totals_equal_the_root_ledger_sums_and_say_what_they_are(self):
        root = subprocess.run(
            ["node", "-e", "const {loadMockup} = require('./tools/tests/mockup_runtime.cjs'); "
             "const p = loadMockup(process.argv[1]); p.run('render()'); console.log(JSON.stringify(p.run('D.ledger')))",
             str(ROOT / "docs/design/mockups/root-screens.html")],
            cwd=ROOT, capture_output=True, text=True, check=False, timeout=60,
        )
        self.assertEqual(root.returncode, 0, root.stderr)
        ledger = json.loads(root.stdout)
        probe = subprocess.run(
            ["node", "-e", "const {loadMockup} = require('./tools/tests/mockup_runtime.cjs'); "
             "const app = loadMockup(process.argv[1]); app.run('S.hidden=false; S.stale=false;'); "
             "app.nodes.stage.innerHTML = app.run('WIDGETS.cash.m()'); "
             "const w = app.document.querySelector('.w'); "
             "console.log(JSON.stringify({weeks: app.run('D.weeks'), expense: app.run('D.expense'), legend: app.document.querySelector('.legend').textContent, label: w.getAttribute('aria-label')}))",
             str(MOCKUP)],
            cwd=ROOT, capture_output=True, text=True, check=False, timeout=60,
        )
        self.assertEqual(probe.returncode, 0, probe.stderr)
        widget = json.loads(probe.stdout)
        counted = 0
        for week in widget["weeks"]:
            if week.get("future"):
                self.assertEqual(week["exp"], 0)
                continue
            first, last = (int(part) for part in week["l"].split("–"))
            spent = sum((-Decimal(r["amount"]) for r in ledger
                         if first <= int(r["date"][8:]) <= last and r["date"].startswith("2026-09") and Decimal(r["amount"]) < 0), Decimal(0))
            income = sum((Decimal(r["amount"]) for r in ledger
                          if first <= int(r["date"][8:]) <= last and r["date"].startswith("2026-09") and Decimal(r["amount"]) > 0), Decimal(0))
            self.assertEqual(Decimal(str(week["exp"])), spent, f"expense of {week['l']} Sep")
            self.assertEqual(Decimal(str(week["inc"])), income, f"income of {week['l']} Sep")
            counted += 1
        self.assertEqual(counted, 4)
        total = sum((-Decimal(r["amount"]) for r in ledger if Decimal(r["amount"]) < 0), Decimal(0))
        self.assertEqual(Decimal(str(widget["expense"])), total)
        self.assertEqual(sum((Decimal(str(w["exp"])) for w in widget["weeks"]), Decimal(0)), total, "the weeks add up to the Expense figure")
        self.assertIn("Weekly expense totals", widget["legend"])
        self.assertIn("weekly totals of recorded expense", widget["label"])

    def test_upcoming_medium_names_partial_list_and_keeps_full_total(self):
        self.run_script("""
            app.run('S.hidden=false;');
            app.nodes.stage.innerHTML = app.run('WIDGETS.upcoming.m()');
            const widget = app.document.querySelector('.w');
            assert.ok(widget.textContent.includes('3 of 6 items'));
            assert.ok(widget.textContent.includes('€828.89'));
            assert.equal(widget.querySelectorAll('.row').length, 3);
        """)

    def test_fit_rows_updates_counts_and_restores_them_without_private_values(self):
        self.run_script("""
            // Controlled CSSOM values exercise the fit policy, not browser geometry.
            app.run('globalThis.getComputedStyle = () => ({paddingBottom: "0"});');
            for (const hidden of [false, true]) {
              app.run(`S.hidden=${hidden}; S.stale=true;`);
              for (const [name, size, total, unit, full] of [
                ['upcoming', 'm', 6, 'items', 3], ['upcoming', 'l', 6, 'items', 6],
                ['accounts', 'm', 4, 'accounts', 3], ['budget', 'l', 3, 'envelopes', 3],
                ['cash', 'l', 4, 'category groups', 4]]) {
                app.nodes.stage.innerHTML = app.run(`WIDGETS.${name}.${size}()`);
                const widget = app.document.querySelector('.w');
                const rows = widget.querySelectorAll('.row');
                let bottom = 70;
                widget.getBoundingClientRect = () => ({bottom});
                rows.forEach((row, i) => {
                  row.style = {};
                  row.getBoundingClientRect = () => ({bottom: (i + 1) * 34});
                });
                for (const [height, shown] of [[70, 2], [0, 0], [1000, full], [70, 2]]) {
                  bottom = height;
                  app.run('fitRows();');
                  const expected = `${shown} of ${total} ${unit}`;
                  assert.equal(rows.filter(row => row.style.display !== 'none').length, shown);
                  assert.equal(widget.querySelector('[data-row-count]').textContent, expected);
                  const label = widget.getAttribute('aria-label');
                  assert.ok(label.includes(expected), `${name} spoken count`);
                  assert.equal((label.match(/\\d+ of \\d+ /g) || []).length, 1);
                  assert.ok(label.includes('Personal'));
                  assert.ok(label.includes('Updated 08:12'));
                  if (name === 'upcoming' && !hidden) {
                    assert.ok(label.includes('€828.89'));
                    assert.ok(widget.textContent.includes('€828.89'));
                  }
                  if (hidden) assert.ok(!/€|₾|ahead|over by|largest|rising/i.test(label));
                }
              }
            }
        """)
