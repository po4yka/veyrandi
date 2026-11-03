"""Design audit of 2026-10-14, widgets (WC-01 to WC-30): generated content and labels, not layout."""
import pathlib
import subprocess
import unittest
from decimal import Decimal

ROOT = pathlib.Path(__file__).resolve().parents[2]
MOCKUP = ROOT / "docs/design/mockups/widgets.html"


class WidgetsAuditOct14(unittest.TestCase):
    def run_script(self, script):
        result = subprocess.run(
            ["node", "-e", "const assert = require('node:assert/strict'); "
             "const {loadMockup} = require('./tools/tests/mockup_runtime.cjs'); "
             "const app = loadMockup(process.argv[1]); "
             "const html = (code) => { app.nodes.stage.innerHTML = app.run(code); return app.nodes.stage; }; "
             "const text = (code) => html(code).textContent; " + script, str(MOCKUP)],
            cwd=ROOT, capture_output=True, text=True, check=False, timeout=30,
        )
        self.assertEqual(result.returncode, 0, result.stderr)

    # WC-02: the Budget widget uses the root ledger values that the Cash flow widget already shows.
    def test_wc02_budget_envelopes_equal_the_ledger_categories(self):
        spent = {"groceries": Decimal("243.10"), "eating": Decimal("168.40"), "transport": Decimal("96.22")}
        total = sum(spent.values())
        self.assertEqual(total, Decimal("507.72"))
        self.run_script(f"""
            const expected = {{groceries: '243.10', eating: '168.40', transport: '96.22'}};
            for (const e of app.run('D.envelopes')) assert.equal(e.spent.toFixed(2), expected[e.c], e.c);
            const cats = Object.fromEntries(app.run('D.cats'));
            for (const e of app.run('D.envelopes')) assert.equal(e.spent, cats[e.c], 'envelope equals the Cash flow category ' + e.c);
            const b = app.run('D.budget');
            assert.equal(b.spent.toFixed(2), '{total}');
            assert.equal(b.remaining.toFixed(2), '-107.72');
            const last = b.cum.at(-1);
            assert.equal(last[0], 24); assert.equal(last[1].toFixed(2), '{total}');
        """)

    def test_wc02_budget_small_shows_the_over_state_with_the_negative_symbol(self):
        self.run_script("""
            const t = text('WIDGETS.budget.s()');
            assert.ok(t.includes('108'), 'whole units on a small widget');
            assert.ok(t.includes('−'), 'the remaining figure is negative');
            assert.ok(/Over/.test(t), 'the status says Over');
            assert.ok(!/Ahead of/.test(t), 'no pace status while over');
            const d = html('WIDGETS.budget.s()');
            assert.ok(d.querySelector('.bar i.over'), 'the bar is in the over color');
            assert.ok(!d.querySelector('.bar b'), 'an over bar has no even-pace tick');
            const label = d.querySelector('.w').getAttribute('aria-label');
            assert.ok(/over by about €107\\.72/.test(label), label);
            assert.ok(!/ahead of/i.test(label), label);
        """)

    def test_wc02_budget_medium_and_large_agree(self):
        self.run_script("""
            for (const size of ['m', 'l']) {
              const t = text(`WIDGETS.budget.${size}()`);
              assert.ok(t.includes('107.72'), size);
              assert.ok(/Over ≈\\s€107\\.72/.test(t), size + ' status: ' + t);
              assert.ok(!/Ahead of/.test(t), size);
            }
            const rows = html('WIDGETS.budget.l()').querySelectorAll('.row');
            assert.equal(rows.length, 3);
            const joined = rows.map((r) => r.textContent).join('|');
            assert.ok(/Groceries.*≈\\s€6\\.90 left/.test(joined), joined);
            assert.ok(/Eating out.*Over €48\\.40/.test(joined), joined);
            assert.ok(/Transport.*Over €66\\.22/.test(joined), joined);
        """)

    # WC-06: the circular gauge fills with the remaining share, the same quantity as its value.
    def test_wc06_circular_gauge_fills_with_the_remaining_share(self):
        self.run_script("""
            app.run('S.lockAmounts = true; S.hidden = false;');
            const dash = (markup) => Number(markup.match(/stroke-dasharray="([\\d.]+) /)[1]);
            const c = 2 * Math.PI * 34;
            const over = html('lockBoard()');
            const ring = over.querySelector('.circ').innerHTML;
            assert.ok(!ring.includes('stroke-dasharray'), 'over budget: nothing remains, the ring draws no arc');
            assert.ok(over.querySelector('.circ').textContent.includes('−€108') || over.querySelector('.circ').textContent.includes('−'), 'the value is negative');
            app.run('D.budget.spent = 372; D.budget.remaining = 28;');
            const ok = html('lockBoard()').querySelector('.circ').innerHTML;
            assert.ok(Math.abs(dash(ok) - (28 / 400) * c) < 0.1, 'the fill equals remaining / limit');
        """)

    # WC-01, WC-28: the rectangular Lock Screen widgets keep three lines; the amount sits in a fixed trailing cell; freshness trails the last line.
    def test_wc01_upcoming_rectangular_has_title_fact_and_status_with_a_fixed_amount(self):
        self.run_script("""
            for (const stale of [false, true]) {
              app.run(`S.lockAmounts = true; S.hidden = false; S.stale = ${stale};`);
              const board = html('lockBoard()');
              const rect = board.querySelectorAll('.rect').at(-1);
              const lines = rect.querySelectorAll('.rt, .rs');
              assert.equal(lines.length, 3, `title, fact, status (stale ${stale}): ` + rect.textContent);
              const fact = lines[1];
              assert.ok(fact.querySelector('.n'), 'the name cell');
              assert.equal(fact.querySelector('.t').textContent, '€45', 'the amount cell is whole units');
              assert.ok(lines[2].textContent.includes('Sat 26 Sep'), 'the date is the status line');
              assert.equal(lines[2].textContent.includes('08:12'), stale, 'freshness trails the status line');
            }
        """)

    def test_wc28_stale_budget_rectangular_keeps_the_days(self):
        self.run_script("""
            for (const amounts of [true, false]) {
              app.run(`S.lockAmounts = ${amounts}; S.hidden = false; S.stale = true;`);
              const rect = html('lockBoard()').querySelectorAll('.rect')[0];
              const lines = rect.querySelectorAll('.rt, .rs');
              const text = rect.textContent;
              assert.ok(/6\\sdays/.test(text), 'the days left stay when stale: ' + text);
              assert.ok(lines.at(-1).textContent.includes('08:12'), 'the update time trails the last line');
              assert.ok(!lines.slice(0, -1).some((l) => l.textContent.includes('08:12')), 'the time is not in the fact line');
            }
        """)

    # WC-07: hidden Budget medium and large draw no pace chart, keep the track and the days left.
    def test_wc07_hidden_budget_has_no_chart_and_keeps_the_days_left(self):
        self.run_script("""
            app.run('S.hidden = true;');
            for (const size of ['m', 'l']) {
              const d = html(`WIDGETS.budget.${size}()`);
              assert.equal(d.querySelector('svg.chart'), null, size + ': no pace chart or even-pace line');
              assert.ok(d.querySelector('.bar'), size + ': the track stays');
              assert.ok(/6\\sdays\\sleft/.test(d.textContent), size + ': the days left stay: ' + d.textContent);
            }
        """)

    # WC-29: the dots say it; the visible captions keep their facts and drop the words. The spoken label keeps them.
    def test_wc29_hidden_captions_do_not_repeat_amounts_hidden(self):
        self.run_script("""
            app.run('S.hidden = true;');
            const all = [['cash', 'sml'], ['budget', 'sml'], ['accounts', 'sm'], ['upcoming', 'ml'], ['networth', 'sm'], ['trip', 'sm']];
            for (const [name, sizes] of all) for (const size of sizes) {
              const d = html(`WIDGETS.${name}.${size}()`);
              assert.ok(!/Amounts hidden/i.test(d.textContent), `${name}.${size}: ${d.textContent}`);
              assert.ok(/amounts hidden/.test(d.querySelector('.w').getAttribute('aria-label')), `${name}.${size} keeps the spoken words`);
            }
            assert.ok(/Sep · Difference/.test(text('WIDGETS.cash.s()')), 'the caption still names the figure');
        """)

    # WC-08: the generic StandBy Cash flow states its period and the data date in plain words.
    def test_wc08_generic_standby_cash_flow_names_period_and_date(self):
        self.run_script("""
            app.run('S.lockAmounts = false; S.hidden = false;');
            const d = html('standbyBoard()');
            const cash = d.querySelectorAll('.sb')[0].querySelectorAll('.w')[0];
            assert.ok(/Sep/.test(cash.querySelector('.wc').textContent), 'the period sits in the caption');
            assert.ok(cash.querySelector('.bigdays').textContent === 'As of 24 Sep', cash.querySelector('.bigdays').textContent);
            assert.ok(!/Data date/.test(cash.textContent), cash.textContent);
            assert.ok(/Open to view/.test(cash.textContent));
            assert.ok(/September, as of 24 September|as of 24 Sep/.test(cash.getAttribute('aria-label')), cash.getAttribute('aria-label'));
        """)

    # WC-10: the period belongs to the caption; the header trailing slot holds the space, never the period.
    def test_wc10_the_period_is_not_in_the_header_slot(self):
        self.run_script("""
            for (const lock of [false, true]) {
              app.run(`S.lockAmounts = ${lock}; S.hidden = false;`);
              for (const markup of [html('statesBoard()'), html('standbyBoard()')]) {
                for (const w of markup.querySelectorAll('.w')) {
                  const slot = w.querySelector('.wh small');
                  assert.ok(!slot || !/^(Sep|Today)$/.test(slot.textContent.trim()), 'the header slot holds the period: ' + w.textContent);
                }
              }
            }
            app.run('S.lockAmounts = false;');
            const budget = html('standbyBoard()').querySelectorAll('.w')[1];
            assert.ok(/Sep/.test(budget.querySelector('.wc').textContent), 'generic StandBy Budget keeps its period in the caption');
        """)

    # WC-14: the header of a medium widget spans the whole widget, so the space sits at the trailing edge, not in the first column.
    def test_wc14_medium_header_spans_the_widget(self):
        self.run_script("""
            for (const name of ['cash', 'budget', 'networth', 'trip']) {
              const w = html(`WIDGETS.${name}.m()`).querySelector('.w');
              const header = w.children.find((c) => c.classList.contains('wh'));
              assert.ok(header, `${name}.m: the header is a direct child of the widget`);
              assert.ok(header.textContent.includes('Personal'), `${name}.m header holds the space`);
            }
        """)

    # WC-18: one caption per period and figure on every size of a widget.
    def test_wc18_captions_match_across_sizes(self):
        self.run_script("""
            const cap = (code) => html(code).querySelector('.wc').textContent.replace(/ · \\d+ of .*$/, '');  // the list count shows only when rows are left out
            assert.equal(cap('WIDGETS.cash.l()'), cap('WIDGETS.cash.m()'));
            assert.ok(cap('WIDGETS.budget.l()').startsWith('Sep · Remaining'), cap('WIDGETS.budget.l()'));
            assert.ok(!/in progress/.test(text('WIDGETS.cash.l()') + text('WIDGETS.budget.l()')));
        """)

    # WC-19: the trip glyph is the luggage of the root context, on the Live Activity too.
    def test_wc19_trip_glyph_is_luggage_everywhere(self):
        self.run_script("""
            const plane = app.run('LUCIDE.plane'), luggage = app.run('LUCIDE.luggage');
            for (const code of ['syLiveBoard()', 'WIDGETS.trip.s()', 'WIDGETS.trip.m()']) {
              const markup = app.run(code);
              assert.ok(!markup.includes(plane), code + ' draws the plane');
              assert.ok(markup.includes(luggage), code + ' draws the luggage');
            }
        """)

    # WC-11: before the trip nothing is spent, so the medium widget has no empty spent-of-planned bar; during the trip it shows spent.
    def test_wc11_trip_medium_shows_spent_only_when_there_is_spend(self):
        self.run_script("""
            const before = html('WIDGETS.trip.m()');
            assert.equal(before.querySelector('.bar'), null, 'no empty bar before the trip');
            assert.ok(!/Spent of planned|Nothing recorded yet/.test(before.textContent), before.textContent);
            assert.ok(/Planned/.test(before.textContent) && /€900\\.00/.test(before.textContent));
            app.run('D.trip.spent = 412;');
            const during = html('WIDGETS.trip.m()');
            assert.ok(during.querySelector('.bar'), 'the bar shows during the trip');
            assert.ok(/Spent of planned/.test(during.textContent) && /€412\\.00/.test(during.textContent), during.textContent);
        """)

    # WC-13: a list that is shorter than its widget ends at the bottom edge.
    def test_wc13_upcoming_large_list_ends_at_the_bottom_edge(self):
        self.run_script("""
            assert.ok(html('WIDGETS.upcoming.l()').querySelector('.rows').classList.contains('end'));
        """)

    # WC-15: a number stays with its noun, "since" with "Aug", and the separator before the time never leads a line.
    def test_wc15_breaks_keep_units_together(self):
        self.run_script("""
            assert.equal(app.run("count(6, 'days')"), '6\u00a0days');
            assert.ok(app.run("M('sinceAug', { v: 'x' })").includes('since\u00a0Aug'));
            app.run('S.stale = true;');
            const caption = html("sc('Sep', 'Difference')").querySelector('.wc');
            assert.ok(/class="dot">\\u00a0·<\\/span> <span class="nw">/.test(caption.innerHTML), 'the separator is its own span before the time: ' + caption.innerHTML);
            assert.equal(app.run('typeof fitCaptions'), 'function');
        """)

    # WC-17: one Russian name per block, the names of the root screens.
    def test_wc17_one_russian_name_per_block(self):
        self.run_script("""
            app.run("S.lang = 'ru';");
            const names = {};
            for (const [name, sizes] of [['cash', 'sml'], ['networth', 'sm'], ['upcoming', 'ml']]) {
              names[name] = new Set();
              for (const size of sizes) names[name].add(html(`WIDGETS.${name}.${size}()`).querySelector('.wh .nm').textContent);
            }
            assert.deepEqual([...names.cash], ['Движение денег']);
            assert.deepEqual([...names.networth], ['Чистый капитал']);
            assert.deepEqual([...names.upcoming], ['Предстоящие платежи']);
            app.run('S.lockAmounts = true; S.stale = false;');
            assert.ok(html('lockBoard()').textContent.includes('Предстоящие платежи'));
        """)

    # WC-20: the notification body does not repeat the title; the icon placeholder is not a broken image; the stack caption names nothing that is not drawn.
    def test_wc20_notifications(self):
        self.run_script("""
            app.run("S.hidden = false; S.lockAmounts = false;");
            const board = html('syNotificationBoard()');
            const banners = board.querySelectorAll('.sy-nt');
            const generic = banners[0];
            assert.equal(generic.querySelector('.sy-ntti').textContent, 'Planned payment');
            assert.equal(generic.querySelector('.sy-ntb').textContent, 'Due tomorrow.');
            assert.ok(!/planned payment/i.test(generic.querySelector('.sy-ntb').textContent), 'the body repeats no title words');
            assert.ok(!board.innerHTML.includes(app.run('LUCIDE.vault')), 'the vault glyph reads as a broken image');
            const notes = board.querySelectorAll('.sy-note').map((n) => n.textContent).join('|');
            assert.ok(!/Eating out|envelope/.test(notes), notes);
        """)

    # WC-27: DESIGN.md section 16 defines the Accounts large widget (up to six accounts); the board draws it.
    def test_wc27_accounts_large_widget(self):
        self.run_script("""
            for (const hidden of [false, true]) for (const stale of [false, true]) {
              app.run(`S.hidden = ${hidden}; S.stale = ${stale};`);
              const d = html('WIDGETS.accounts.l()');
              const w = d.querySelector('.w');
              assert.ok(w.classList.contains('w-l'));
              assert.equal(d.querySelectorAll('.row').length, 4, 'every account of the set');
              const label = w.getAttribute('aria-label');
              assert.ok(label.includes('Personal'));
              assert.equal(label.includes('Updated 08:12'), stale);
              if (hidden) assert.ok(!/€|₾|822/.test(label), label);
              else { assert.ok(w.textContent.includes('€11,855.00')); assert.ok(label.includes('Lari account')); }
            }
            app.run('S.hidden = false; S.stale = false;');
            assert.ok(app.run('render.toString()').includes('w.accounts.l()'), 'the Accounts board draws the large widget');
        """)

    # Owner decision 4: an estimated or converted figure carries "≈"; the word Estimate appears once; hidden mode shows no mark.
    def test_decision4_converted_figures_carry_the_approx_mark(self):
        self.run_script("""
            const approx = (el) => !!el.querySelector('.hero .approx');
            for (const size of ['s', 'm', 'l']) {
              assert.ok(approx(html(`WIDGETS.cash.${size}()`)), `cash.${size} hero: the month holds a converted record`);
              assert.ok(approx(html(`WIDGETS.budget.${size}()`)), `budget.${size} hero`);
            }
            for (const [name, size] of [['accounts', 's'], ['accounts', 'l'], ['networth', 's'], ['networth', 'm']]) assert.ok(approx(html(`WIDGETS.${name}.${size}()`)), `${name}.${size} hero`);
            const cashM = html('WIDGETS.cash.m()').querySelectorAll('.f').map((f) => f.textContent);
            assert.ok(cashM[0].includes('Income') && !cashM[0].includes('≈'), 'Income has no converted record: ' + cashM[0]);
            assert.ok(cashM[1].includes('≈ €1,378.22'.replace(' ', '\u00a0')) || /≈.1,378\.22/.test(cashM[1]), 'Expense includes the converted record: ' + cashM[1]);
            const rows = html('WIDGETS.cash.l()').querySelectorAll('.row').map((r) => r.textContent);
            assert.ok(/Housing[^≈]*€752\.50$/.test(rows[0]) && /Groceries.*≈.*243\.10/.test(rows[1]), rows.join('|'));
            const acc = html('WIDGETS.accounts.l()').querySelectorAll('.row').map((r) => r.textContent);
            assert.ok(!acc[0].includes('≈') && !acc[1].includes('≈'), 'Everyday and Savings are EUR: ' + acc.join('|'));
            assert.ok(/≈.*822\.50/.test(acc[2]) && /≈.*157\.50/.test(acc[3]), acc.join('|'));
            for (const code of ['WIDGETS.networth.s()', 'WIDGETS.networth.m()', 'WIDGETS.accounts.m()']) {
              const t = text(code);
              assert.ok((t.match(/Estimate/g) || []).length <= 1, code + ' repeats the word: ' + t);
              const label = html(code).querySelector('.w').getAttribute('aria-label');
              assert.ok(/about/.test(label) && !/estimate.*estimate/i.test(label), label);
            }
            app.run('S.hidden = true;');
            for (const code of ['WIDGETS.cash.m()', 'WIDGETS.budget.l()', 'WIDGETS.accounts.l()', 'WIDGETS.networth.s()']) {
              assert.ok(!/≈/.test(html(code).querySelector('.w').innerHTML.replace(/aria-label="[^"]*"/, '')), code + ' hidden mode shows no mark');
              assert.ok(!/about/.test(html(code).querySelector('.w').getAttribute('aria-label')));
            }
        """)

    def test_decision4_siri_groceries_sentence_carries_the_mark(self):
        self.run_script("""
            app.run('S.hidden = false;');
            const sentence = html('sySiriBoard()').querySelector('.sy-sent');
            assert.ok(/≈\\s?€243\\.10/.test(sentence.textContent), sentence.textContent);
        """)

    # DESIGN.md section 2 (2026-11-03): the 34 and 36 pt widget heroes track -0.02 em, not the -0.03 em of the 48 pt hero.
    def test_widget_heroes_track_like_the_card_hero(self):
        source = MOCKUP.read_text()
        for selector in (".w .hero{", ".sy-sys .hero{"):
            rule = source[source.index(selector):].split("}", 1)[0]
            self.assertIn("letter-spacing:-.02em", rule, selector)


if __name__ == "__main__":
    unittest.main()
