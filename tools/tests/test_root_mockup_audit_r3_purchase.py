"""Design audit round 3 of 2026-10-15, data-filled flows (R3B): purchase decisions and jobs. Template checks of the fixes; this does not render a browser."""
import json
import os
import pathlib
import subprocess
import unittest
from decimal import Decimal

ROOT = pathlib.Path(__file__).resolve().parents[2]
MOCKUP = pathlib.Path(os.environ.get("MOCKUP_PATH", ROOT / "docs/design/mockups/root-screens.html"))
RUNTIME = ROOT / "tools/tests/mockup_runtime.cjs"
PRELUDE = """
const q = (s) => page.document.querySelector(s), qa = (s) => page.document.querySelectorAll(s);
const run = (s) => page.run(s);
const click = (a) => { const el = q('[data-action="' + a + '"]'); assert.ok(el, 'no control for ' + a); el.click(); };
const text = (s) => { const el = q(s); assert.ok(el, 'no element for ' + s); return el.textContent; };
const flat = (s) => text(s).replace(/\\u00a0/g, ' ');
const dialog = () => flat('[role="dialog"]');
"""


def run_script(script, boot="page.run('render()'); "):
    return subprocess.run(
        ["node", "-e", "const assert = require('node:assert/strict'); "
         f"const {{loadMockup}} = require({json.dumps(str(RUNTIME))}); "
         f"const page = loadMockup({json.dumps(str(MOCKUP))}); " + boot + PRELUDE + script],
        cwd=ROOT, capture_output=True, text=True, check=False, timeout=90,
    )


class R3BTestCase(unittest.TestCase):
    def assert_script(self, script, boot="page.run('render()'); "):
        result = run_script(script, boot)
        self.assertEqual(result.returncode, 0, result.stderr + result.stdout)
        return result.stdout


class SeededRecordKindTests(R3BTestCase):
    """The seeded personal records carry their kind, so the source pickers list them."""

    def test_seeded_records_have_a_kind(self):
        self.assert_script("""
            const kinds = run("lfRecords().map(r => [r.id, r.kind, r.amountMinor])");
            assert.ok(kinds.length > 20);
            for (const [id, kind, minor] of kinds) assert.equal(kind, minor > 0 ? 'income' : 'expense', id);
        """)

    def test_business_and_purchase_pickers_list_matching_records(self):
        self.assert_script("""
            assert.equal(run("lfBizCompatible(lfRecords().find(r => r.id === 'rent'), 'expense')"), true);
            assert.equal(run("lfBizCompatible(lfRecords().find(r => r.id === 'salary'), 'income')"), true);
            assert.equal(run("lfBizCompatible(lfRecords().find(r => r.id === 'salary'), 'expense')"), false);
            run("lfOpen('business'); LF.draft.form.name = 'Acme'; LF.draft.form.taxRate = '10'; lfReview(); lfApply()");
            const id = run("lfRows('business')[0].id");
            run("lfOpen('business', '" + id + "', 'link'); Object.assign(LF.draft.form, {actual: 'rent', kind: 'expense', amount: '100.00'})");
            assert.equal(run("lfPlan().error || ''"), '', 'an expense allocation links the seeded rent record');
            run("LF.draft.form.kind = 'income'; LF.draft.form.actual = 'salary'");
            assert.equal(run("lfPlan().error || ''"), '', 'an income allocation links the seeded salary record');
            const owned = run("LF_OWNED_FIELDS.find(f => f[0] === 'actual')[3]().map(o => o[0])");
            assert.ok(owned.includes('rent') && owned.includes('lunch') && !owned.includes('salary'), owned.join());
        """)


COMPARE = """
run("const p = pxGet('ps-1'), f = pxBlank('compare', p); f.align = 'yes'; (p.comparisons ??= []).push({id: 'px-comparison-t', name: 'Book comparison', created: REC_TODAY, result: pxCompare(p, f)}); UI.page = 'px-comparison:ps-1|px-comparison-t'; render()");
"""


SKIP = """
run("UI.page = 'pd-plan:ps-1'; render(); ACTION_HANDLERS['pd-decide']('ps-1'); PD.draft.form.outcome = 'skip'; pdReview()");
"""


class OptionAndComparisonTests(R3BTestCase):
    # independent expectation: option cost minus expected resale, both in euro
    NET_14 = Decimal("1600.00") - Decimal("600.00")
    NET_16 = Decimal("1900.00") - Decimal("700.00")

    def test_option_page_marks_the_estimate_and_shows_the_signed_basis(self):
        self.assertEqual((self.NET_14, self.NET_16 - self.NET_14), (Decimal("1000.00"), Decimal("200.00")))
        self.assert_script("""
            run("UI.page = 'px-option:ps-1|px-option-seed-1'; render()");
            const body = flat('#scroll');
            assert.ok(q('.hero .approx'), 'the hero carries the estimate mark');
            assert.ok(q('.hero').getAttribute('aria-label').includes('≈'), q('.hero').getAttribute('aria-label'));
            assert.ok(/Estimate · 12 months · After resale/.test(body), 'one hero caption: ' + body);
            assert.equal((body.match(/Estimate/g) || []).length, 1, 'the word Estimate appears once: ' + body);
            assert.ok(/One-time consumption\\s*€1,600\\.00/.test(body) && /Running cost over horizon\\s*€0\\.00/.test(body), body);
            assert.ok(/Expected resale\\s*−€600\\.00/.test(body), 'the resale row is signed: ' + body);
            assert.ok(/Optional costs are not counted\\./.test(body), 'the optional cost is named as left out: ' + body);
            run("S.lang = 'ru'; render()");
            const ru = flat('#scroll');
            assert.ok(/Оценка · 12 месяцев · После продажи/.test(ru) && /Ожидаемая цена продажи\\s*−600,00\\s€/.test(ru) && /Необязательные затраты не учитываются\\./.test(ru), ru);
        """)

    def test_option_without_optional_cost_has_no_footer(self):
        self.assert_script("""
            run("UI.page = 'px-option:ps-1|px-option-seed-2'; render()");
            const body = flat('#scroll');
            assert.ok(/Estimate · 12 months · After resale/.test(body) && /Expected resale\\s*−€700\\.00/.test(body), body);
            assert.ok(!/Optional costs are not counted/.test(body), 'no optional cost, no footer: ' + body);
            assert.ok(!/Refundable exposure/.test(body), 'no deposit, no exposure row: ' + body);
        """)

    def test_comparison_names_the_direction_and_separates_cost_after_resale_from_cash_now(self):
        self.assert_script(COMPARE + """
            const body = flat('#scroll');
            assert.ok(q('.hero .approx') && /€200\\.00/.test(q('.hero').textContent), 'the hero is the absolute difference: ' + body);
            assert.ok(/Kalia Book 16 costs more than Kalia Book 14/.test(body), 'the direction is named: ' + body);
            assert.ok(/Estimate · Retained comparison/.test(body) && (body.match(/Estimate/g) || []).length === 1, body);
            assert.ok(/Cost after resale\\s*≈ €1,000\\.00/.test(body) && /Cash needed now\\s*≈ €1,600\\.00/.test(body), 'Book 14: ' + body);
            assert.ok(/Cost after resale\\s*≈ €1,200\\.00/.test(body) && /Cash needed now\\s*≈ €1,900\\.00/.test(body), 'Book 16: ' + body);
            assert.ok(!/Known cost total|Estimated cash need|Cost difference/.test(body), body);
            assert.equal((body.match(/Earnings basis unavailable/g) || []).length, 1, 'the unavailable basis is stated once: ' + body);
            assert.ok(!/Unavailable/.test(body), 'no per-option Unavailable rows: ' + body);
            run("S.lang = 'ru'; render()");
            const ru = flat('#scroll');
            assert.ok(/Kalia Book 16 дороже, чем Kalia Book 14/.test(ru) && /Стоимость после продажи\\s*≈ 1\\s?200,00\\s€/.test(ru) && /Нужно денег сейчас\\s*≈ 1\\s?900,00\\s€/.test(ru), ru);
        """)

    def test_comparison_equivalent_rows_carry_the_mark(self):
        # independent expectation: 1,000.00 at a net 20.00 an hour is 50 hours, 1,200.00 is 60
        self.assertEqual((Decimal("1000.00") / Decimal("20.00"), Decimal("1200.00") / Decimal("20.00")), (Decimal("50"), Decimal("60")))
        self.assert_script("""
            run("const p = pxGet('ps-1'), f = pxBlank('compare', p); f.align = 'yes'; f.basis = 'hourly'; f.rate = '20.00'; f.source = 'Test'; (p.comparisons ??= []).push({id: 'px-comparison-t', name: 'Book comparison', created: REC_TODAY, result: pxCompare(p, f)}); UI.page = 'px-comparison:ps-1|px-comparison-t'; render()");
            const body = flat('#scroll');
            assert.ok(/Work-hour equivalent\\s*≈ 50/.test(body) && /Work-hour equivalent\\s*≈ 60/.test(body), body);
            assert.ok(!/Monthly-pay or saving equivalent/.test(body), 'only the equivalent that applies: ' + body);
            assert.ok(/shown in money terms/i.test(body), body);
        """)

    # R3B-10: a pushed page names itself in the inline title, and the back button names the page it returns to
    def test_pushed_purchase_pages_name_themselves_and_their_origin(self):
        self.assert_script(COMPARE + """
            const bar = () => [q('.toolbar .ttl b').textContent, q('.toolbar .back span').textContent];
            assert.deepEqual(bar(), ['Book comparison', 'Laptop']);
            run("UI.page = 'px-option:ps-1|px-option-seed-1'; render()");
            assert.deepEqual(bar(), ['Kalia Book 14', 'Laptop']);
            run("UI.page = 'pd-plan:ps-1'; render()");
            assert.deepEqual(bar(), ['Laptop', 'Purchase decisions']);
            run("S.lang = 'ru'; render()");
            assert.deepEqual(bar(), ['Laptop', 'Решения о покупках']);
        """)

    # R3B-18: a wait fact says its unit and its scale
    def test_wait_block_labels_carry_units_and_scale(self):
        self.assert_script("""
            run("UI.page = 'pd-plan:ps-1'; render()");
            const body = flat('#scroll');
            assert.ok(/Waiting period\\s*7 days/.test(body) && /Desire at start\\s*4 of 5/.test(body), body);
            assert.ok(!/Fixed tier|days 7/.test(body), body);
            run("S.lang = 'ru'; render()");
            const ru = flat('#scroll');
            assert.ok(/Срок ожидания\\s*7 дней/.test(ru) && /Желание в начале\\s*4 из 5/.test(ru), ru);
        """)

    # R3B-08: after Skip the plan page shows the outcome, not the waiting state
    def test_skipped_plan_shows_the_outcome_state(self):
        self.assert_script(SKIP + """
            const review = dialog();
            assert.ok(/Not spent\\s*≈ €1,600\\.00/.test(review) && !/estimate/i.test(review), 'the review marks the figure: ' + review);
            run("pdApply()");
            const body = flat('#scroll');
            assert.equal(qa('.lead .cap svg').length, 0, 'no clock glyph after a decision');
            assert.ok(/Skipped/.test(body) && /Estimate · Not spent/.test(body), body);
            assert.ok(/Wait ended/.test(body) && /Planned end\\s*Tue 29 Sep/.test(body) && !/Wait until|Extend wait|Decide now|Check a purchase/.test(body), 'the wait block is ended: ' + body);
            assert.ok(q('[data-action="pd-reopen:ps-1"]') && q('[data-action="pd-buy-plan:ps-1"]') && q('[data-action="pd-goal:ps-1"]'), 'Reopen, Buy now, Move to goal');
            assert.ok(!/Not spent · estimate/.test(body), 'the hero is not repeated in a row: ' + body);
            assert.equal((body.match(/1,600\\.00/g) || []).length, 1, 'the price appears once: ' + body);
            run("S.lang = 'ru'; render()");
            const ru = flat('#scroll');
            assert.ok(/Оценка · Не потрачено/.test(ru) && /Ожидание завершено/.test(ru) && /Плановое окончание/.test(ru), ru);
        """)

    def test_reopening_a_skipped_plan_returns_to_the_waiting_state(self):
        self.assert_script(SKIP + """
            run("pdApply()");
            click('pd-reopen:ps-1');
            const body = flat('#scroll');
            assert.ok(/Waiting/.test(body) && /Wait until\\s*Tue 29 Sep/.test(body) && /Extend wait/.test(body), body);
            assert.equal(qa('.lead .cap svg').length, 1, 'the waiting state has its clock again');
            assert.ok(!q('[data-action="pd-reopen:ps-1"]'));
            assert.equal(run("pdGet('ps-1').decision"), null);
        """)

    def test_bought_plan_offers_no_waiting_action_and_hub_lists_only_outcomes(self):
        self.assert_script("""
            run("UI.page = 'pd-hub'; render()");
            assert.ok(!/Outcomes/.test(flat('#scroll')), 'waiting is not an outcome: ' + flat('#scroll'));
            run("const p = pdGet('ps-1'); p.decision = {outcome: 'buy', actual: '', at: PD.now, price: 160000, cur: 'EUR', origin: 'wait'}; UI.page = 'pd-plan:ps-1'; render()");
            const plan = flat('#scroll');
            assert.ok(/Bought/.test(plan) && !q('[data-action="pd-reopen:ps-1"]') && !q('[data-action="pd-decide:ps-1"]') && !q('[data-action="pd-buy-plan:ps-1"]'), plan);
            run("UI.page = 'pd-hub'; render()");
            assert.ok(/Outcomes\\s*Laptop\\s*Bought/.test(flat('#scroll')), flat('#scroll'));
        """)

    # R3B-11: the records page names its source, returns to it, and each row says its date and category
    def test_records_page_names_its_source_and_rows(self):
        self.assert_script("""
            run("UI.page = 'pd-patterns'; render()");
            click('pd-small-records');
            const bar = () => [q('.toolbar .ttl b').textContent, q('.toolbar .back span').textContent];
            assert.deepEqual(bar(), ['Small purchases', 'Purchase patterns']);
            assert.equal(q('.lead h1').textContent, 'Small purchases');
            const body = flat('#scroll');
            assert.ok(/Little Nook/.test(body) && /Thu 24 Sep · Eating out/.test(body) && /€3\\.60/.test(body), body);
            run("S.lang = 'ru'; render()");
            assert.deepEqual(bar(), ['Небольшие покупки', 'Закономерности покупок']);
            run("S.lang = 'en'; PD.records = []; PD.recordsView = null; UI.page = 'pd-records'; render()");
            assert.ok(/No records to show\\./.test(flat('#scroll')), 'an empty page says so: ' + flat('#scroll'));
            assert.equal(q('.lead h1').textContent, 'Records');
        """)

    def test_comparison_review_states_the_direction(self):
        self.assert_script("""
            run("pxOpen('compare', 'ps-1'); PX.draft.form.align = 'yes'; pxReview()");
            const sheet = dialog();
            assert.ok(/First option\\s*≈ €1,000\\.00/.test(sheet) && /Second option\\s*≈ €1,200\\.00/.test(sheet), sheet);
            assert.ok(/Kalia Book 16 costs ≈ €200\\.00 more/.test(sheet), 'the difference names its direction: ' + sheet);
        """)
