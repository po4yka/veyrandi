"""Check the design hub chart gallery and compare its key facts with the root mockup; this does not render a browser."""
import pathlib
import re
import subprocess
import unittest

from tools.visual_tell_gate import lint_paths

ROOT = pathlib.Path(__file__).resolve().parents[2]
INDEX = ROOT / "docs/design/index.html"
MOCKUP = ROOT / "docs/design/mockups/root-screens.html"
TILES = ["over", "flow", "planned", "share", "budget", "pace", "ring", "trend"]
HEAD = """
    const index = loadMockup(process.argv[1]);
    const root = loadMockup(process.argv[2]);
    const squash = (x) => x.replace(/>\\s+</g, '><').replace(/\\s+/g, ' ').replace(/ class=""/g, '').trim();
"""


def run_node(script, *args):
    return subprocess.run(
        ["node", "-e", "const assert = require('node:assert/strict'); "
         "const {loadMockup} = require('./tools/tests/mockup_runtime.cjs'); " + HEAD + script, str(INDEX), str(MOCKUP), *args],
        cwd=ROOT, capture_output=True, text=True, check=False, timeout=90,
    )


def stylesheet(path):
    source = path.read_text()
    return source[source.index("<style>"):source.index("</style>")]


def declarations(sheet, selector):
    """The declarations of the first rule that has exactly this selector list."""
    sheet = re.sub(r"/\*.*?\*/", "", sheet, flags=re.S)
    wanted = [part.strip() for part in selector.split(",")]
    for match in re.finditer(r"([^{}@]+)\{([^}]*)\}", sheet):
        if [part.strip() for part in match.group(1).split(",")] == wanted:
            return dict(re.findall(r"([\w-]+):([^;]+)", match.group(2)))
    raise AssertionError(f"no rule for {selector}")


class ChartGalleryTests(unittest.TestCase):
    def assert_node(self, script, *args):
        result = run_node(script, *args)
        self.assertEqual(result.returncode, 0, result.stderr)
        return result.stdout

    def test_control_order_matches_the_root_mockup_everywhere_it_is_drawn(self):
        source = MOCKUP.read_text()
        order = re.search(r"seg\(\[([^\]]*)\], UI\.flow", source).group(1)
        self.assertEqual(re.findall(r"'([^']+)'", order), ["Over time", "Flow"], "section 5 puts Over time first")
        script = """
            assert.equal(index.run('CASH_MODES').join(), 'Over time,Flow');
            const buttons = (html) => [...html.matchAll(/data-gal="view:(\\w+):([^"]+)"/g)].map((m) => m.slice(1).join(':'));
            assert.deepEqual(buttons(index.run('galCashBlock("over")')), ['over:Over time', 'over:Flow']);
            assert.deepEqual(buttons(index.run('galCashBlock("flow")')), ['flow:Over time', 'flow:Flow']);
            assert.ok(index.run('galCashBlock("over")').includes('data-gal="view:over:Over time" aria-pressed="true"'));
            assert.ok(index.run('galCashBlock("flow")').includes('data-gal="view:flow:Flow" aria-pressed="true"'));
            const seg = (html) => [...html.matchAll(/<span( class="on")?>([^<]+)<\\/span>/g)].filter((m) => ['Over time', 'Flow'].includes(m[2])).map((m) => (m[1] ? '*' : '') + m[2]);
            assert.deepEqual(seg(index.run('SPECIMENS.palettes()')).slice(0, 2), ['*Over time', 'Flow'], 'palette board selected segment');
            assert.deepEqual(seg(index.run('SPECIMENS.shape()')), ['*Over time', 'Flow'], 'shape specimen control');
            assert.equal(root.run('UI.flow'), 'Over time', 'the root opens on Over time');
        """
        self.assert_node(script)

    def test_daily_columns_and_labels_match_the_root_mockup(self):
        script = """
            index.run('GAL.width = 400');
            const hub = index.run('galOverTime()'), rootHtml = root.run('cashChart()');
            const marks = (html) => [...html.matchAll(/<(rect class="(?:cash-col|cash-break|future|cash-pill)"[^>]*|circle class="cash-inc"[^>]*|line class="(?:grid[^"]*|cash-avg)"[^>]*)>/g)].map((m) => m[1]);
            assert.equal(marks(hub).length, 33, '18 columns, 1 break, 6 stubs, 2 dots, 4 gridlines, 1 average rule, 1 average capsule');
            assert.deepEqual(marks(hub), marks(rootHtml), 'the same columns, break, stubs, income dots, gridlines, and average rule at the same width');
            const texts = (html) => [...html.matchAll(/<text[^>]*>([^<]*)</g)].map((m) => m[1]);
            assert.deepEqual(texts(hub), texts(rootHtml), 'the same tick, clip, average, and day labels');
            assert.deepEqual(texts(hub).slice(-6), ['1', '7', '14', '21', '24', '28']);
            assert.ok(texts(hub).includes('€702'), 'rent is clipped and labelled');
            const value = (html) => html.match(/aria-valuetext="([^"]*)"/)[1].replace(/⁠/g, '');
            assert.equal(value(hub), value(rootHtml), 'the VoiceOver value of the slider');
            assert.equal(value(hub), 'Thu 24 Sep: Expense €41.80 (Groceries €38.20, Eating out €3.60), Income €0.00, records: 2');
        """
        self.assert_node(script)

    def test_daily_fixture_is_the_root_ledger(self):
        script = """
            const rootDays = root.run('Array.from({length: 24}, (_, i) => cashDay(i + 1)).filter((t) => t.records.length).map((t) => [t.day, t.expMinor / 100, t.incMinor / 100, t.records.length, cashParts(t).map(([c, v]) => [c, v / 100])])');
            assert.deepEqual(JSON.parse(JSON.stringify(index.run('GAL_FIXTURE.daily'))), JSON.parse(JSON.stringify(rootDays)));
            assert.equal(index.run('galAverageMinor()'), root.run('cashAverageMinor()'));
        """
        self.assert_node(script)

    def test_plot_geometry_tokens_match_the_root_stylesheet(self):
        root_css, hub_css = stylesheet(MOCKUP), stylesheet(INDEX)
        pairs = [
            ("svg.cash-svg", "svg.cash-svg", ["width", "height"]),
            (".cash-svg .cash-col", ".cash-svg .cash-col", ["fill"]),
            (".cash-svg .cash-avg", ".cash-svg .cash-avg", ["stroke", "stroke-dasharray"]),
            (".cash-svg .future", ".cash-svg .future", ["fill"]),
            (".cash-svg .cash-guide", ".cash-svg .cash-guide", ["stroke", "stroke-width"]),
            (".cash-svg .cash-pill", ".cash-svg .cash-pill", ["fill"]),
            (".cash-readout .cash-big", ".cash-readout .cash-big", ["font-size", "font-weight"]),
            (".cash-readout .cash-key", ".cash-readout .cash-key", ["width", "height", "border-radius"]),
            (".cash-scrub", ".cash-scrub", ["position", "opacity", "touch-action"]),
            (".mini", ".mini", ["height", "border-radius"]),
            (".mini b", ".mini b", ["width", "top", "bottom"]),
            (".strip", ".strip", ["gap", "height", "border-radius"]),
            (".flow-svg", ".flow-svg", ["position"]),
            (".flow-band,.flow-track", ".flow-band,.flow-track", ["fill"]),
        ]
        for root_selector, hub_selector, props in pairs:
            root_rule, hub_rule = declarations(root_css, root_selector), declarations(hub_css, hub_selector)
            for prop in props:
                with self.subTest(selector=hub_selector, prop=prop):
                    self.assertEqual(hub_rule[prop].strip(), root_rule[prop].strip())
        self.assertRegex(root_css, r"\.xl \.cash-readout\{font-size:18px")
        self.assertIn(".spec.xl .cash-readout{font-size:18px", hub_css)
        tile = re.search(r"\.g\.tile\{border-radius:(\d+px)", root_css).group(1)
        self.assertRegex(hub_css, r"\.ctile \.g\.tile\{[^}]*width:40px;height:40px[^}]*border-radius:" + tile)

    def test_fixture_values_match_the_root_mockup(self):
        script = """
            const pick = (value) => JSON.parse(JSON.stringify(value));
            const rootWeeks = pick(root.run('D.weeks.map(({ start, end, inc, exp, cur, future }) => ({ start, end, inc, exp, cur, future }))'));
            assert.deepEqual(pick(index.run('GAL_FIXTURE.weeks')), rootWeeks);
            assert.deepEqual(pick(index.run('GAL_FIXTURE.cats')), pick(root.run('D.cats')));
            assert.equal(index.run('GAL_FIXTURE.income'), root.run('D.income'));
            assert.equal(index.run('GAL_FIXTURE.expense'), root.run('D.expense'));
            assert.equal(index.run('GAL_FIXTURE.today'), root.run('TODAY.d'));
            assert.equal(index.run('GAL_FIXTURE.days'), root.run('D.budget.days'));
            assert.deepEqual(pick(index.run('GAL_FIXTURE.envelopes')), pick(root.run('D.envelopes')));
            assert.equal(index.run('GAL_FIXTURE.budget.limit'), root.run('D.budget.limit'));
            assert.equal(index.run('GAL_FIXTURE.budget.spent'), root.run('D.budget.spent'));
            assert.deepEqual(pick(index.run('GAL_FIXTURE.cum')), pick(root.run('D.budgetCum')));
            assert.deepEqual(pick(index.run('GAL_FIXTURE.upcoming')), pick(root.run('D.upcoming.map(({ n, c, v, d, mo }) => ({ n, c, v, d, mo }))')));
            const series = root.run('capitalSeries()');
            assert.deepEqual(pick(index.run('GAL_FIXTURE.trend.map(([date, label, value]) => [date, label, value])')), pick(series.points.map((p) => [p.date, p.label, p.value])));
            assert.deepEqual(pick(index.run('GAL_FIXTURE.trendTicks')), pick(series.ticks));
            const health = root.run('D.cats').find(([id]) => id === 'health');
            assert.equal(index.run('GAL_FIXTURE.specimenEnvelope.spent'), health[1], 'the specimen row uses the root Health spending');
            assert.ok(!root.run('D.envelopes').some((e) => e.c === 'health'), 'the root fixture has no Health envelope');
        """
        self.assert_node(script)
        source = MOCKUP.read_text()
        self.assertIn("amt: m(3000)", source)
        self.assertIn("target:fmt(5000)", source)
        self.assertIn("(0.6 * 106.8).toFixed(1)", source, "the root goal ring is 60 % of a 106.8 circumference")

    def test_root_drawings_and_gallery_drawings_are_the_same_markup(self):
        script = """
            const sizes = [['L', 'compact', 335], ['L', 'large', 400], ['xxL', 'compact', 335], ['xxL', 'large', 400]];
            const svg = (x) => x.match(/<svg class="flow-svg"[\\s\\S]*?<\\/svg>/)[0];
            const tops = (x) => [...x.matchAll(/<li style="([^"]*)"/g)].map((m) => m[1]);
            for (const [size, profile, width] of sizes) {
              root.run(`S.size = '${size}'; S.profile = '${profile}';`);
              index.run(`S.size = '${size}'; GAL.width = ${width}; GAL.hidden = false;`);
              assert.equal(JSON.stringify(index.run('galFlowGeometry()')), JSON.stringify(root.run('flowGeometry()')), `flow geometry ${size} ${width}`);
              const rootFlow = root.run('flowChart()'), hubFlow = index.run('galFlow("flow")');
              assert.equal(svg(hubFlow), svg(rootFlow), `flow bands, leaders, and nodes ${size} ${width}`);
              assert.deepEqual(tops(hubFlow), tops(rootFlow), `flow label slots ${size} ${width}`);
              root.run('hiddenAmounts = true');
              index.run('GAL.hidden = true');
              assert.equal(svg(index.run('galFlow("flow")')), svg(root.run('hiddenFlowChart()')), `hidden flow tracks ${size} ${width}`);
              root.run('hiddenAmounts = false');
            }
            index.run("S.size = 'L'; GAL.hidden = false; GAL.width = 400;");
            root.run("S.size = 'L'; S.profile = 'large';");
            const same = (a, b, what) => assert.equal(squash(a).replace(/gal-pace-clip/g, 'pace-over-clip'), squash(b), what);
            same(index.run('galPace()'), root.run('paceChart(D.budget)'), 'pace chart');
            for (const e of root.run('D.envelopes')) {
              const over = e.spent > e.limit;
              const hub = index.run(`galMini(${e.spent / e.limit}, { over: ${over}, limitShare: ${over ? e.limit / e.spent : 'undefined'}, pace: 0.8, c: '${e.c}' })`);
              const real = root.run(`mini(${e.spent / e.limit}, { over: ${over}, limitShare: ${over ? e.limit / e.spent : 'undefined'}, pace: ${over ? 'undefined' : 0.8}, cc: cc('${e.c}') })`);
              assert.equal(squash(hub), squash(real), `envelope bar ${e.c}`);
            }
            const strip = (x) => x.match(/<div class="strip"[^>]*>[\\s\\S]*?<\\/div>/)[0];
            root.run("S.profile = 'compact';"); index.run('GAL.width = 335;');
            assert.equal(strip(index.run('galShare()')), strip(root.run("categoryBreakdown(D.cats, D.expense, categoryScope('overview'), 'overview')")), 'share strip segments and the named leading segment');
            root.run("S.profile = 'large';"); index.run('GAL.width = 400;');
            const circles = (x) => [...x.matchAll(/<circle [^>]*?cx="([\\d.]+)" cy="([\\d.]+)" r="(\\d)"/g)].map((m) => m.slice(1).join(',')).filter((s) => !s.endsWith(',14'));
            assert.deepEqual(circles(index.run('galTrend()')), circles(root.run('netWorthChart()')), 'trend marks');
            const gridY = (x) => [...x.matchAll(/<line x1="6" y1="([\\d.]+)"/g)].map((m) => m[1]);
            assert.deepEqual(gridY(index.run('galTrend()')), gridY(root.run('netWorthChart()')), 'trend gridlines');
            const paths = (x, stroke) => [...x.matchAll(new RegExp(`<path[^>]*d="([^"]*)"[^>]*stroke="${stroke}"`, 'g'))].map((m) => m[1]);
            assert.equal(paths(index.run('galTrend()'), 'var\\\\(--lead-ink2\\\\)')[0], paths(root.run('netWorthChart()'), 'var\\\\(--lead-ink2\\\\)')[0], 'earlier periods');
            assert.equal(paths(index.run('galTrend()'), 'var\\\\(--tint\\\\)')[0], paths(root.run('netWorthChart()'), 'var\\\\(--tint\\\\)')[0], 'current period');
        """
        self.assert_node(script)

    def test_flow_and_stripe_constants_are_the_root_constants(self):
        source = MOCKUP.read_text()
        node = re.search(r"const FLOW_NODE = (\d+), FLOW_GAP = (\d+), FLOW_MIN = (\d+), FLOW_LEAD = (\d+);", source).groups()
        self.assertEqual(re.search(r"const FLOW_GROW = ([\d.]+);", source).group(1), re.search(r"const GAL_FLOW_GROW = ([\d.]+);", INDEX.read_text()).group(1), 'the hub rows grow like the root rows')
        hatch = re.search(r"const BB_HATCH = '([^']+)';", source).group(1)
        self.assertIn("rotate(45)", hatch)
        script = """
            const [node, gap, min, lead] = JSON.parse(process.argv[3]);
            assert.equal(JSON.stringify(index.run('GAL_FLOW')), JSON.stringify({ node, gap, min, lead }));
            assert.equal(index.run('GAL_HATCH').replace('gal-hatch', 'bb-hatch'), process.argv[4], 'one stripe pattern for planned and estimated parts');
        """
        self.assert_node(script, "[" + ",".join(node) + "]", hatch)

    def test_gallery_has_eight_tiles_each_with_a_rule_a_chart_and_a_text_equivalent(self):
        script = """
            index.document.innerHTML = '<div class="stage" data-stage="charts"><div class="spec" data-spec="charts"></div></div>';
            index.run("Object.assign(S, { mode: 'light', pal: 'slate', size: 'L' }); renderGallery();");
            const tiles = index.document.querySelectorAll('.ctile');
            assert.deepEqual(tiles.map((t) => t.getAttribute('data-tile')), JSON.parse(process.argv[3]));
            for (const tile of tiles) {
              const id = tile.getAttribute('data-tile');
              const heading = tile.querySelector('h4');
              assert.equal(tile.getAttribute('aria-labelledby'), heading.id, id);
              assert.ok(tile.querySelector('.rulet').textContent.length > 40, `${id} rule`);
              assert.ok(tile.querySelector('.cbody').innerHTML.length > 200, `${id} chart`);
              const equivalent = tile.querySelector('.ceq');
              assert.ok(equivalent.textContent.length > 40 && equivalent.id === `gal-${id}-eq`, `${id} text equivalent`);
              assert.ok(!/undefined|NaN|\\[object/.test(tile.innerHTML), `${id} has a gap`);
              assert.ok(!/[\\u2014]/.test(tile.querySelector('.rulet').textContent + equivalent.textContent), `${id} prose has an em dash`);
            }
            const html = index.document.querySelector('.spec').innerHTML;
            assert.ok(!/gradient/i.test(html), 'no gradient element in any tile');
            assert.ok(!/https?:/.test(html), 'no network resource');
            assert.equal((html.match(/<pattern /g) || []).length, 1, 'one stripe pattern for the chart; direct labels replace the key');
            assert.ok(!html.includes('Solid: recorded') && /class="lbl"[^>]*>Planned/.test(html), 'the planned part has a direct label');
        """
        self.assert_node(script, str(TILES).replace("'", '"'))

    def test_over_time_reads_the_month_at_rest_and_the_day_when_selected(self):
        script = """
            index.document.innerHTML = '<div class="spec" data-spec="charts"></div>';
            index.run('renderGallery();');
            const tile = () => index.document.querySelector('[data-tile="over"]');
            const slot = () => tile().querySelector('.cash-readout');
            assert.ok(slot().textContent.includes('Daily average') && slot().textContent.includes('1–24 Sep 2026') && slot().textContent.includes('€57.43'), 'the month at rest');
            assert.equal(tile().querySelectorAll('.cash-guide').length, 0);
            const before = index.run('galOverTime()').match(/<rect class="cash-col"[^>]*>/g);
            index.run('galAct("day:17")');
            assert.ok(slot().textContent.includes('Thu 17 Sep 2026') && slot().textContent.includes('€107.50') && slot().textContent.includes('Eating out'));
            assert.equal(tile().querySelectorAll('.cash-guide').length, 1);
            assert.deepEqual(tile().querySelectorAll('.cash-seg').map((s) => s.dataset.category), ['eating'], 'the selected day unfolds into its category');
            assert.ok(tile().querySelector('.cash-svg').classList.contains('picking'), 'the other days dim');
            assert.deepEqual(index.run('galOverTime()').match(/<rect class="cash-col"[^>]*>/g), before, 'a selection changes no column');
            index.run('galAct("day:27")');
            assert.equal(index.run('GAL.day'), 17, 'a future day cannot be selected');
            index.run('galAct("clear")');
            assert.ok(slot().textContent.includes('Daily average') && index.run('GAL.day') === null);
            assert.equal(tile().querySelector('.cash-scrub').getAttribute('max'), '24');
        """
        self.assert_node(script)

    def test_clicks_reach_the_gallery_and_the_review_state_is_unchanged(self):
        script = """
            index.document.innerHTML = '<div id="artifacts"></div><div class="spec" data-spec="charts"></div>';
            index.run('renderGallery(); bind();');
            const button = (spec) => index.document.querySelector(`[data-gal="${spec}"]`);
            button('amounts:hidden').click();
            assert.equal(index.run('GAL.hidden'), true);
            assert.equal(button('amounts:hidden').getAttribute('aria-pressed'), 'true');
            button('amounts:shown').click();
            assert.equal(index.run('GAL.hidden'), false);
            button('view:flow:Over time').click();
            assert.equal(index.run('GAL.view.flow'), 'Over time');
            assert.ok(index.document.querySelector('[data-tile="flow"] .cash-readout'), 'the Flow tile now draws Over time');
            button('view:flow:Flow').click();
            assert.ok(index.document.querySelector('[data-tile="flow"] .flow-svg'));
            index.run('galAct("view:over:Bogus"); galAct("view:nope:Flow"); galAct("day:6"); galAct("unknown")');
            assert.equal(index.run('GAL.view.over'), 'Over time');
            assert.equal(index.run('Object.keys(S)').join(), 'mode,pal,size,lang,weekStart,motion,glass', 'the shared review state has no amounts key');
            assert.equal(index.run('Object.keys(REVIEW)').join(), 'mode,pal,size,lang,weekStart,motion,glass');
        """
        self.assert_node(script)

    def test_hidden_amounts_keep_the_tracks_and_hide_marks_and_amounts_in_every_tile(self):
        script = """
            index.document.innerHTML = '<div class="spec" data-spec="charts"></div>';
            index.run('GAL.hidden = true; GAL.day = 6; renderGallery();');
            const tile = (id) => index.document.querySelector(`[data-tile="${id}"]`);
            const text = index.document.querySelector('.spec').innerHTML;
            assert.ok(!/€\\d/.test(text), 'no amount shows in hidden mode');
            assert.equal(tile('over').querySelectorAll('.cash-svg .future').length, 6, 'the future stubs stay');
            assert.equal(tile('over').querySelectorAll('.cash-svg .grid').length, 3, 'the gridlines stay');
            assert.equal(tile('over').querySelectorAll('.cash-col, .cash-inc, .cash-avg, .cash-scrub').length, 0, 'the marks and the slider hide');
            assert.equal(tile('over').querySelectorAll('.cash-readout').length, 0);
            assert.ok(tile('flow').querySelectorAll('.flow-track').length >= 3 && !tile('flow').innerHTML.includes('flow-band'));
            assert.ok(tile('planned').querySelectorAll('rect').length > 0 && !tile('planned').innerHTML.includes('gal-hatch)'), 'planned stripes hide with the marks');
            assert.ok(tile('share').innerHTML.includes('strip off') && tile('share').textContent.includes('Amounts are hidden.'));
            assert.equal(tile('budget').querySelectorAll('.mini b').length, 0, 'no even-pace tick');
            assert.equal(tile('budget').querySelectorAll('.mini i').length, 0, 'no fill');
            assert.equal(tile('budget').querySelectorAll('.mini').length, 4, 'the tracks stay');
            assert.ok(!/Ahead|Over ·|over<|left</.test(tile('budget').innerHTML), 'the words about pace hide');
            assert.ok(!tile('pace').innerHTML.includes('<path'), 'no series');
            assert.ok(!tile('ring').innerHTML.includes('data-arc'), 'no arc');
            assert.equal(tile('ring').querySelectorAll('.ringrow').length, 3, 'the ring tracks stay');
            assert.ok(!tile('trend').innerHTML.includes('<path') && tile('trend').innerHTML.includes('<line'));
            index.run('GAL.hidden = false; renderGallery();');
            assert.ok(index.document.querySelector('.spec').innerHTML.includes('€3,410.00'));
        """
        self.assert_node(script)

    def test_budget_bars_show_the_tick_ahead_and_over_states(self):
        script = """
            index.document.innerHTML = '<div class="spec" data-spec="charts"></div>';
            index.run('renderGallery();');
            const rows = index.document.querySelectorAll('[data-tile="budget"] .row');
            assert.equal(rows.length, 4);
            const byName = Object.fromEntries(rows.map((r) => [r.querySelector('.t').textContent, r]));
            assert.deepEqual(rows.map((r) => r.querySelector('.t').textContent), ['Transport', 'Eating out', 'Groceries', 'Health'], 'over, over, ahead, on pace');
            for (const name of ['Transport', 'Eating out']) {
              assert.ok(byName[name].querySelector('.pl-st.neg path'), `${name} negative symbol`);
              assert.ok(byName[name].textContent.includes('Over'), `${name} Over`);
              assert.equal(byName[name].querySelectorAll('.mini b').length, 0, `${name} has no tick`);
              assert.equal(byName[name].querySelectorAll('.mini i.over').length, 1, `${name} negative overflow after the limit`);
            }
            assert.ok(byName.Groceries.querySelector('.pl-st.warn path') && byName.Groceries.textContent.includes('Ahead'));
            assert.equal(byName.Groceries.querySelector('.mini b').getAttribute('style'), 'left:80%');
            assert.equal(byName.Health.querySelector('.mini b').getAttribute('style'), 'left:80%', 'on pace shows the tick only');
            assert.ok(!byName.Health.querySelector('.s').textContent.match(/Ahead|Over/) && !byName.Health.querySelector('.pl-st'));
        """
        self.assert_node(script)

    def test_ring_keeps_a_gap_below_target_and_closes_only_when_reached(self):
        script = """
            const circ = 2 * Math.PI * 17;
            const rootArc = Number((0.6 * 106.8).toFixed(1));
            assert.ok(Math.abs(index.run('galArc(0.6).arc') - rootArc) < 0.1, 'the 60 % ring is the root ring');
            for (const p of [0.9, 0.96, 0.99, 0.999]) {
              const { arc, closed } = index.run(`galArc(${p})`);
              assert.ok(!closed && circ - arc >= 2 * 3 - 1e-9, `${p} keeps a gap of two stroke widths`);
            }
            assert.equal(index.run('galArc(1).closed'), true);
            assert.equal(index.run('galArc(1.2).closed'), true);
            assert.equal(index.run('galArc(0.01).arc'), 0, 'a part smaller than its cap stays hidden');
            index.document.innerHTML = '<div class="spec" data-spec="charts"></div>';
            index.run('renderGallery();');
            const rows = index.document.querySelectorAll('[data-tile="ring"] .row');
            assert.equal(rows.length, 3);
            const closed = rows[2];
            assert.ok(closed.textContent.includes('Reached') && closed.querySelector('.s path'), 'the reached row keeps its symbol and word');
            assert.ok(!closed.innerHTML.includes('stroke-dasharray'), 'a reached ring closes: no dash, no caps');
            for (const row of rows.slice(0, 2)) assert.ok(row.innerHTML.includes('stroke-linecap="round"') && row.innerHTML.includes('stroke-dasharray'));
        """
        self.assert_node(script)

    def test_planned_parts_use_stripes_and_a_dashed_line_with_the_word_planned(self):
        script = """
            index.document.innerHTML = '<div class="spec" data-spec="charts"></div>';
            index.run('renderGallery();');
            const tile = index.document.querySelector('[data-tile="planned"]');
            const html = tile.innerHTML;
            assert.ok(html.includes('patternTransform="rotate(45)"') && html.includes('fill="url(#gal-hatch)"'));
            const labels = [...html.matchAll(/>Planned<\\/text><text[^>]*>(€[\\d,.]+)</g)].map((m) => m[1]);
            assert.deepEqual(labels, ['€45.00', '€736.89', '€47.00'], 'each planned value keeps the word Planned');
            assert.ok(html.includes('stroke-dasharray="5 4"'), 'a dashed line after today');
            assert.ok(html.includes('Planned +€45.00'));
            const total = index.run('galPlannedWeeks().reduce((s, w) => s + w.planned, 0)');
            assert.equal(Math.round(total * 100), Math.round(root.run('D.upTotal') * 100), 'the planned weeks hold the whole 14-day upcoming total');
        """
        self.assert_node(script)

    def test_gallery_follows_the_text_size_and_the_tile_width(self):
        script = """
            index.document.innerHTML = '<div class="spec" data-spec="charts"></div>';
            for (const [size, width] of [['L', 240], ['L', 335], ['xxL', 240], ['xxL', 400]]) {
              index.run(`S.size = '${size}'; GAL.width = ${width}; renderGallery();`);
              const html = index.document.querySelector('.spec').innerHTML;
              assert.ok(!/undefined|NaN|Infinity/.test(html), `${size} ${width}`);
              const flow = html.match(/<svg class="flow-svg" viewBox="0 0 (\\d+) /);
              assert.equal(Number(flow[1]), width, 'the flow diagram draws at the tile width');
            }
            assert.equal(index.run('galFlowGeometry().plot'), 360);
            index.run("S.size = 'L'; GAL.width = 335;");
            assert.equal(index.run('galFlowGeometry().plot'), 284);
        """
        self.assert_node(script)

    def test_pair_is_wide_and_the_gallery_has_no_gradient_or_network_resource(self):
        source = INDEX.read_text()
        sheet = stylesheet(INDEX)
        self.assertIn('<article class="pair wide" id="charts"', source)
        self.assertIn(".pair.wide .pair-grid{grid-template-columns:minmax(0,1fr)}", sheet)
        self.assertIn(".pair.wide .stage{position:static}", sheet, "a stage taller than the screen must not stick")
        self.assertRegex(sheet, r"\.ctile\{[^}]*border-radius:var\(--r3\)")
        self.assertRegex(sheet, r"\.spec\[data-spec=charts\]\{padding:var\(--inset\)\}")
        self.assertEqual([f for f in lint_paths([INDEX]) if f.tell == "T1"], [])
        self.assertNotRegex(source, r"https?://")
        self.assertIn(".gseg button::after", sheet, "a 32 pt control keeps a 44 pt target")

    def test_the_change_is_recorded_as_applied_in_the_open_decisions_and_the_evidence(self):
        script = """
            const d = index.run("DECISIONS.find((d) => d.item.includes('IX-4'))");
            assert.equal(d.state, 'applied');
            assert.equal(d.area, 'Design hub');
            assert.ok(d.item.includes('2026-10-08') && d.item.includes('OV-18') && d.item.includes('IX-15'));
            assert.equal(d.source, 'index.html');
            assert.ok(!/[\\u2013\\u2014]/.test(d.item), 'no en or em dash in the new prose');
        """
        self.assert_node(script)
        self.assertIn("tools/tests/test_design_index_charts.py", INDEX.read_text())
        self.assertIn("test_design_index_charts.py", (ROOT / "docs/design/README.md").read_text())


if __name__ == "__main__":
    unittest.main()
