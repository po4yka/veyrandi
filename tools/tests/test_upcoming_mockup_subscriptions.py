"""Check the subscription detail, review, search, and cost card of the calendar mockup without browser layout."""
import pathlib
import subprocess
import unittest
from decimal import Decimal

ROOT = pathlib.Path(__file__).resolve().parents[2]
MOCKUP = ROOT / "docs/design/mockups/upcoming-calendar.html"

# Independent expected values: the September renewals of the fixture, written out by hand.
RENEWALS = {"Internet": "24.90", "Mobile plan": "12.00", "YouTube Premium": "12.99", "Duolingo": "6.99", "iCloud+": "2.99", "Netflix": "12.99", "Spotify": "9.99"}
MONTH_TOTAL = sum(Decimal(v) for v in RENEWALS.values())
YEAR_TOTAL = MONTH_TOTAL * 12
PLAN_TOTAL = YEAR_TOTAL + Decimal("39.99") + Decimal("14.00") + 11 * Decimal("1.00")  # the two yearly renewals and Netflix at 13.99 from 22 Nov (11 charges)

# CSSOM values let the existing font-fit pass run; no geometry is asserted.
RUNTIME = """
Object.defineProperty(Object.getPrototypeOf(app.document), 'style', {
  get() { return this._style ||= {}; }
});
app.run("globalThis.getComputedStyle=()=>({fontSize:'48px'}); globalThis.matchMedia=()=>({matches:true});");
Object.getPrototypeOf(app.document).scrollTo = () => {}; // A day tap scrolls the list; no position is asserted.
const q = (selector) => app.document.querySelector(selector);
const qa = (selector) => app.document.querySelectorAll(selector);
const sheet = () => q('.sheet');
const type = (el, value) => { el.value = value; el.dispatchEvent({type:'input'}); };
"""


class UpcomingMockupSubscriptionTests(unittest.TestCase):
    def run_script(self, script):
        result = subprocess.run(
            ["node", "-e", "const assert = require('node:assert/strict'); "
             "const {loadMockup} = require('./tools/tests/mockup_runtime.cjs'); "
             "const app = loadMockup(process.argv[1]); " + RUNTIME + script, str(MOCKUP)],
            cwd=ROOT, capture_output=True, text=True, check=False, timeout=20,
        )
        self.assertEqual(result.returncode, 0, result.stderr)
        return result.stdout

    def test_expected_totals_are_exact(self):
        self.assertEqual(MONTH_TOTAL, Decimal("82.85"))
        self.assertEqual(YEAR_TOTAL, Decimal("994.20"))
        self.assertEqual(PLAN_TOTAL, Decimal("1059.19"))
        self.assertEqual(PLAN_TOTAL / 12, Decimal("88.26583333333333333333333333"))  # shown rounded as 88.27

    def test_renewal_row_opens_the_detail_sheet(self):
        self.run_script("""
            app.run("S.view='planned'; S.day=24; render();");
            const renewal = q('#day-22 [data-sub="netflix"]');
            assert.ok(renewal, 'the Netflix renewal row opens a detail');
            assert.equal(renewal.tagName, 'BUTTON');
            renewal.click();
            const text = sheet().textContent;
            assert.equal(sheet().getAttribute('aria-label'), 'Netflix subscription');
            for (const part of ['Netflix', 'Monthly', 'Active', '€12.99', 'Thu 22 Oct · in 28 days', 'Paid this year', '€116.91', '9 charges since January', 'Remind me', 'Subscriptions', 'Personal', 'Everyday · EUR'])
              assert.ok(text.includes(part), part);
            const rows = qa('.sheet a.cell[data-detail="edit"]');
            assert.ok(rows.length >= 5);
            for (const r of rows) assert.ok(r.getAttribute('aria-label')?.startsWith('Edit '), r.getAttribute('aria-label'));
            assert.ok(q('.sheet [data-detail="close"][aria-label="Close"]'));
            q('.sheet [data-detail="close"][aria-label="Close"]').click();
            assert.equal(sheet(), null);
            // Spotify renews after today, in September.
            q('#day-28 [data-sub="spotify"]').click();
            assert.ok(sheet().textContent.includes('Mon 28 Sep · in 4 days'));
            assert.ok(sheet().textContent.includes('€69.93'), '7 charges of 9.99, February to August');
            q('.dim[data-detail="close"]').click();
            assert.equal(sheet(), null);
            // A day tap still selects the day and opens no sheet.
            q('[data-day="22"]').click();
            assert.equal(sheet(), null);
            assert.equal(q('[data-day="22"]').getAttribute('aria-pressed'), 'true');
            // Recorded: a subscription record with a merchant opens the same detail.
            app.run("S.view='recorded'; render();");
            q('#day-9 [data-sub="youtube"]').click();
            assert.ok(sheet().textContent.includes('YouTube Premium'));
            assert.ok(sheet().textContent.includes('Fri 9 Oct · in 15 days'));
            assert.ok(sheet().textContent.includes('€90.93'));
            assert.equal(qa('#day-9 [data-sub]').length, 1, 'the market record stays a plain row');
        """)

    def test_paid_this_year_fixture_matches_its_stated_basis(self):
        self.run_script("""
            const subs = JSON.parse(app.run('JSON.stringify(Object.entries(SUBS).map(([id, s]) => ({id, ...s, v: subInfo(id).v})))'));
            assert.equal(subs.length, 7);
            for (const s of subs) {
              assert.match(s.paid, /^\\d+\\.\\d{2}$/, s.id + ' exact decimal string');
              const [whole, cents] = s.paid.split('.').map(Number);
              assert.equal(whole * 100 + cents, s.charges * Math.round(s.v * 100), s.id);
            }
        """)

    def test_detail_edit_opens_the_prefilled_form(self):
        self.run_script("""
            app.run("S.view='planned'; render();");
            q('#day-22 [data-sub="netflix"]').click();
            q('.sheet .nav [data-detail="edit"]').click();
            assert.equal(sheet().getAttribute('aria-label'), 'Edit subscription');
            assert.equal(q('.sheet .nav .ttl').textContent, 'Edit subscription');
            assert.equal(q('input[aria-label="Subscription amount in EUR"]').value, '12.99');
            assert.ok(q('[aria-label="Service: Netflix"]'));
            assert.ok(sheet().textContent.includes('Thu 22 Oct'));
            assert.ok(sheet().textContent.includes('Monthly'));
            assert.equal(q('.savebar [data-add="saved"]').textContent, 'Save €12.99 a month');
            q('.sheet [aria-label="Close"]').click();
            assert.equal(sheet(), null, 'an unchanged edit closes without a question');
            // Without a merchant, the name is the editable service field.
            q('#day-2 [data-sub="internet"]').click();
            q('.sheet .nav [data-detail="edit"]').click();
            assert.equal(q('.payee input').value, 'Internet');
            assert.equal(q('input[aria-label="Subscription amount in EUR"]').value, '24.90');
            q('.savebar [data-add="saved"]').click();
            assert.ok(q('.saved').textContent.includes('Internet · €24.90 a month'));
            assert.equal(q('.saved [data-add="pick"]'), null, 'an edit offers no Add another');
            q('.saved [data-add=""]').click();
            assert.equal(sheet(), null);
            // A new Add subscription keeps its own title.
            q('.addbar button').click();
            assert.equal(sheet().getAttribute('aria-label'), 'Add subscription');
        """)

    def test_review_found_toggles_dismisses_restores_and_saves(self):
        self.run_script("""
            app.location.hash = '#add=found'; app.run('readHash(); render();');
            assert.equal(qa('.fpick[role="checkbox"]').length, 3, 'the hash opens the review step');
            assert.ok(app.location.hash.includes('add=found'));
            app.run("subscriptionPreset(''); render();");
            const planned = app.run('JSON.stringify(PLANNED)');
            q('.addbar button').click();
            const review = q('[data-add="found"]');
            assert.equal(review.textContent.trim(), 'Review all (3)');
            review.click();
            const boxes = () => qa('.fpick[role="checkbox"]');
            const dock = () => q('.savebar [data-found-add]');
            assert.equal(boxes().length, 3);
            assert.ok(boxes().every((b) => b.getAttribute('aria-checked') === 'false'), 'nothing is preselected');
            assert.ok(dock().disabled);
            assert.equal(dock().textContent, 'Add subscriptions');
            const box = (id) => q(`.fpick[data-found="${id}"]`);
            assert.ok(box('electricity').textContent.includes('€38–55'));
            assert.ok(box('electricity').textContent.includes('5 similar charges · last 14 Sep'));
            assert.ok(box('backup').textContent.includes('3 similar charges · last 7 Sep'));
            assert.ok(box('parking').textContent.includes('Monthly'));
            box('parking').click();
            assert.equal(box('parking').getAttribute('aria-checked'), 'true');
            assert.equal(dock().textContent, 'Add 1 subscription');
            assert.ok(!dock().disabled);
            box('electricity').click();
            assert.equal(dock().textContent, 'Add 2 subscriptions');
            box('parking').click();
            assert.equal(dock().textContent, 'Add 1 subscription');
            box('parking').click();
            assert.equal(dock().textContent, 'Add 2 subscriptions');
            // Not a subscription removes the row for the session; Show restores it.
            q('[data-found-dismiss="backup"]').click();
            assert.equal(boxes().length, 2);
            assert.equal(box('backup'), null);
            assert.ok(sheet().textContent.includes('1 dismissed · Show'));
            assert.equal(dock().textContent, 'Add 2 subscriptions');
            q('.sheet .nav [aria-label="Back"]').click();
            assert.equal(q('[data-add="found"]').textContent.trim(), 'Review all (2)');
            assert.equal(q('[data-cand="backup"]'), null);
            q('[data-add="found"]').click();
            q('[data-found-restore]').click();
            assert.equal(boxes().length, 3);
            assert.equal(box('backup').getAttribute('aria-checked'), 'false');
            assert.ok(!sheet().textContent.includes('dismissed'));
            dock().click();
            const saved = q('.saved').textContent;
            assert.ok(saved.includes('2 subscriptions saved'), saved);
            for (const part of ['Parking', 'Next charge Fri 2 Oct', 'Electricity', 'Next charge Wed 14 Oct'])
              assert.ok(saved.includes(part), part);
            assert.ok(!saved.includes('Cloud backup'));
            assert.equal(app.run('JSON.stringify(PLANNED)'), planned, 'the save is simulated');
            q('.saved [data-add="pick"]').click();
            assert.equal(q('[data-add="found"]').textContent.trim(), 'Review all (1)');
            assert.equal(q('[data-cand="parking"]'), null, 'added candidates leave the list');
        """)

    def test_picker_search_filters_live_and_offers_a_custom_service(self):
        self.run_script("""
            app.run("S.view='planned'; render();");
            q('.addbar button').click();
            const field = q('input[data-pick-search]');
            assert.equal(field.getAttribute('aria-label'), 'Service or merchant');
            type(field, 'NET');
            assert.equal(q('input[data-pick-search]'), field, 'the field is not rebuilt, so the caret stays');
            const results = () => q('#pick-results');
            assert.ok(results().querySelector('[data-brand="netflix"]'));
            assert.equal(results().querySelector('[data-brand="spotify"]'), null);
            assert.equal(results().querySelector('[data-cand]'), null, 'no candidate matches NET');
            assert.ok(results().querySelector('[data-brand="netflix"]').dataset.sub, 'a tracked service opens its subscription');
            assert.equal(results().querySelector('[data-add="found"]'), null);
            type(field, '');
            assert.equal(results().querySelectorAll('[data-brand]').length, 6, 'five services and Custom');
            assert.equal(results().querySelector('[data-add="found"]').textContent.trim(), 'Review all (3)');
            type(field, 'Local gym');
            assert.equal(results().querySelector('.nomatch').textContent, 'No match.');
            assert.equal(results().querySelector('[data-custom-name]').textContent, 'Add “Local gym” as a custom subscription');
            assert.equal(results().querySelectorAll('[data-brand]').filter((el) => el.dataset.customName === undefined).length, 0);
            results().querySelector('[data-custom-name]').click();
            assert.equal(sheet().getAttribute('aria-label'), 'Add subscription');
            assert.equal(q('.payee input').value, 'Local gym');
            assert.ok(q('input[aria-label="Subscription amount in EUR"]'));
        """)

    def test_cost_card_is_collapsed_and_the_cost_views_hold_the_plan(self):
        # WC-05 (design audit 2026-10-14): the card is a summary with two links; the share strip, the ranked rows, and the radial plan live in the Cost views sheet.
        self.run_script("""
            app.run("S.view='planned'; render();");
            const card = q('#subcost');
            assert.ok(card, 'the cost card is in the Planned view');
            const page = q('.page');
            assert.equal(page.children[0], card, 'the card comes before the day list');
            for (const part of ['Subscriptions in September', '€82.85', '7 subscriptions']) assert.ok(card.textContent.includes(part), part);
            assert.equal(card.querySelectorAll('.rows [data-sub]').length, 0, 'no ranked rows in the card');
            assert.equal(card.querySelectorAll('.substrip').length, 0, 'no share strip in the card');
            assert.equal(q('#sub-forecast'), null, 'no radial plan in the card');
            assert.ok(card.querySelector('[data-rv-open="costs"]') && card.querySelector('[data-rv-open="review"]'), 'the two links stay');
            assert.ok(card.querySelectorAll('.row').length <= 2, 'the card holds two link rows at most');
            q('[data-rv-open="costs"]').click();
            const cost = q('.rv-sheet');
            const text = cost.textContent;
            const sept = cost.querySelector('[aria-label="Subscriptions in September"]');
            const order = sept.querySelectorAll('.rv-row').map((r) => r.querySelector('.k').textContent.replace(/Monthly.*$/, ''));
            assert.deepEqual(order, ['Internet', 'YouTube Premium', 'Netflix', 'Mobile plan', 'Spotify', 'Duolingo', 'iCloud+']);
            const pcs = sept.querySelectorAll('.pc').map((p) => p.textContent);
            assert.deepEqual(pcs, ['30.05%', '15.68%', '15.68%', '14.48%', '12.06%', '8.44%', '3.61%'], 'two decimals, largest remainder, 100.00 in all');
            assert.ok(sept.querySelectorAll('.rv-row')[0].textContent.includes('Monthly · on the 2nd'));
            assert.equal(sept.querySelectorAll('.substrip i').length, 7);
            const spokes = () => qa('#sub-forecast .rd-lbl');
            const readout = () => q('#sub-forecast .fc-read').textContent;
            const ticks = () => qa('#sub-forecast .rd-tick').map((x) => x.textContent).join('|');
            assert.ok(text.includes('€1,059.19'), 'the 12-month total counts the yearly renewals');
            assert.ok(text.includes('86 charges · 9 subscriptions') && !text.includes('Sep 2027 · planned ·'), 'the hero holds the scope once');
            assert.equal(spokes().length, 12, 'one spoke per month');
            assert.equal(spokes()[0].getAttribute('aria-label'), 'October 2026, planned 82.85 euros, 7 charges');
            assert.equal(spokes()[1].getAttribute('aria-label'), 'November 2026, planned 123.84 euros, 8 charges');
            assert.equal(spokes()[2].getAttribute('aria-label'), 'December 2026, planned 83.85 euros, 7 charges');
            assert.equal(spokes()[4].getAttribute('aria-label'), 'February 2027, planned 97.85 euros, 8 charges');
            assert.ok(spokes().every((c) => c.tagName === 'BUTTON' && c.getAttribute('aria-pressed') === 'false'));
            assert.equal(readout(), 'Average a month€88.27Largest in November: €123.84');
            assert.equal(ticks(), '€50|€100|€150', 'three round rings above the largest month');
            assert.ok(q('#sub-forecast .rd svg path.rd-edge').getAttribute('d').includes('C'), 'the months draw a smooth closed curve');
            assert.equal(q('#sub-forecast .rd.has-sel'), null, 'nothing is selected at rest');
            const segs = sept.querySelectorAll('.substrip i').map((i) => i.getAttribute('style'));
            assert.ok(segs[1].includes('--sc:#'), 'a merchant segment takes the color of its disc');
            assert.ok(segs[0].includes('--sc:var(--c-subs)'), 'a segment without a merchant takes the category color');
            const scroll = q('#scroll');
            spokes()[1].click();
            assert.equal(q('#scroll'), scroll, 'selection patches the chart only');
            assert.equal(spokes()[1].getAttribute('aria-pressed'), 'true');
            assert.equal(readout(), 'Planned amount€123.84November 2026 · 8 chargesALargest charge: Antivirus, €39.99');
            assert.equal(q('#sub-forecast .fc-read').getAttribute('aria-live'), 'polite');
            assert.equal(qa('#sub-forecast .rd-dot.on').length, 1, 'one point is selected');
            assert.ok(q('#sub-forecast .rd.has-sel'), 'the other points dim');
            spokes()[1].click();
            assert.equal(spokes()[1].getAttribute('aria-pressed'), 'false');
            assert.equal(q('#sub-forecast .rd.has-sel'), null);
            q('[data-rv="sub"]').click();
            assert.equal(q('[data-rv="sub"]').getAttribute('aria-pressed'), 'true');
            assert.equal(spokes().length, 9, 'one spoke per subscription, the yearly ones included');
            assert.deepEqual(spokes().map((x) => x.getAttribute('aria-label').split(',')[0]), ['Internet', 'Netflix', 'YouTube Premium', 'Mobile plan', 'Spotify', 'Duolingo', 'Antivirus', 'iCloud+', 'Domain name']);
            assert.equal(readout(), 'Largest€298.80Internet · Monthly · 12 charges28.21% of the 12-month total');
            assert.equal(ticks(), '€100|€200|€300');
            assert.ok(!q('#sub-forecast .rd svg path.rd-edge').getAttribute('d').includes('C'), 'separate subscriptions draw straight edges');
            spokes()[6].click();
            assert.equal(readout(), 'Planned amount€39.99Antivirus · Yearly · 1 charge3.78% of the 12-month total');
            q('[data-rv="month"]').click();
            assert.equal(spokes().length, 12);
            assert.equal(q('#sub-forecast .rd.has-sel'), null, 'changing the view clears the selection');
            q('.rv-sheet [data-rv-close]').click();
            q('#day-9 [data-sub="youtube"]').click();
            assert.ok(sheet().textContent.includes('YouTube Premium'));
            app.run("DETAIL = null; S.view='recorded'; render();");
            assert.equal(q('#subcost'), null, 'Recorded has no cost card');
            assert.equal(q('.rd-lbl'), null);
        """)


if __name__ == "__main__":
    unittest.main()
