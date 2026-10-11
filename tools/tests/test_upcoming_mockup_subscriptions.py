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
            assert.equal(q('[data-day="22"]').getAttribute('aria-selected'), 'true');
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
            assert.ok(box('mobile').textContent.includes('3 similar charges · last 7 Sep'));
            assert.ok(box('internet').textContent.includes('Monthly'));
            box('internet').click();
            assert.equal(box('internet').getAttribute('aria-checked'), 'true');
            assert.equal(dock().textContent, 'Add 1 subscription');
            assert.ok(!dock().disabled);
            box('electricity').click();
            assert.equal(dock().textContent, 'Add 2 subscriptions');
            box('internet').click();
            assert.equal(dock().textContent, 'Add 1 subscription');
            box('internet').click();
            assert.equal(dock().textContent, 'Add 2 subscriptions');
            // Not a subscription removes the row for the session; Show restores it.
            q('[data-found-dismiss="mobile"]').click();
            assert.equal(boxes().length, 2);
            assert.equal(box('mobile'), null);
            assert.ok(sheet().textContent.includes('1 dismissed · Show'));
            assert.equal(dock().textContent, 'Add 2 subscriptions');
            q('.sheet .nav [aria-label="Back"]').click();
            assert.equal(q('[data-add="found"]').textContent.trim(), 'Review all (2)');
            assert.equal(q('[data-cand="mobile"]'), null);
            q('[data-add="found"]').click();
            q('[data-found-restore]').click();
            assert.equal(boxes().length, 3);
            assert.equal(box('mobile').getAttribute('aria-checked'), 'false');
            assert.ok(!sheet().textContent.includes('dismissed'));
            dock().click();
            const saved = q('.saved').textContent;
            assert.ok(saved.includes('2 subscriptions saved'), saved);
            for (const part of ['Internet', 'Next charge Fri 2 Oct', 'Electricity', 'Next charge Wed 14 Oct'])
              assert.ok(saved.includes(part), part);
            assert.ok(!saved.includes('Mobile plan'));
            assert.equal(app.run('JSON.stringify(PLANNED)'), planned, 'the save is simulated');
            q('.saved [data-add="pick"]').click();
            assert.equal(q('[data-add="found"]').textContent.trim(), 'Review all (1)');
            assert.equal(q('[data-cand="internet"]'), null, 'added candidates leave the list');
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
            assert.ok(results().querySelector('[data-cand="internet"]'));
            assert.equal(results().querySelector('[data-cand="mobile"]'), null);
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

    def test_cost_card_totals_order_and_forecast(self):
        self.run_script("""
            app.run("S.view='planned'; render();");
            const card = q('#subcost');
            assert.ok(card, 'the cost card is in the Planned view');
            const page = q('.page');
            assert.equal(page.children[0], card, 'the card comes before the day list');
            const text = card.textContent;
            for (const part of ['Subscriptions in September', '€82.85', '€994.20', '7 subscriptions']) assert.ok(text.includes(part), part);
            const order = card.querySelectorAll('.rows [data-sub]').map((r) => r.dataset.sub);
            assert.deepEqual(order, ['internet', 'youtube', 'netflix', 'mobile', 'spotify', 'duolingo', 'icloud']);
            const pcs = card.querySelectorAll('.rows .pc').map((p) => p.textContent);
            assert.deepEqual(pcs, ['30%', '16%', '16%', '14%', '12%', '8%', '4%']);
            assert.ok(card.querySelectorAll('.rows [data-sub]')[0].textContent.includes('Monthly · on the 2nd'));
            assert.equal(card.querySelectorAll('.substrip i').length, 7);
            const cols = () => qa('#sub-forecast .fcol');
            assert.equal(cols().length, 12);
            assert.equal(cols()[0].getAttribute('aria-label'), 'October 2026, planned 82.85 euros');
            assert.equal(cols()[3].getAttribute('aria-label'), 'January 2027, planned 82.85 euros');
            assert.equal(cols()[11].getAttribute('aria-label'), 'September 2027, planned 82.85 euros');
            assert.ok(cols().every((c) => c.tagName === 'BUTTON' && c.getAttribute('aria-pressed') === 'false'));
            const readout = () => q('#sub-forecast .fc-read').textContent;
            assert.ok(text.includes('Next 12 months€994.20'), 'the 12-month total sits in the forecast header');
            assert.ok(text.includes('Oct 2026 to Sep 2027 · planned · 84 charges'));
            assert.equal(text.split('€994.20').length - 1, 1, 'the yearly total shows once');
            assert.equal(readout(), 'The same every month:€82.85');
            const segs = card.querySelectorAll('.substrip i').map((i) => i.getAttribute('style'));
            assert.ok(segs[1].includes('--sc:#'), 'a merchant segment takes the color of its disc');
            assert.ok(segs[0].includes('--sc:var(--c-subs)'), 'a segment without a merchant takes the category color');
            assert.equal(qa('#sub-forecast .fc-grid span').map((x) => x.textContent).join('|'), '€100|€50|€0');
            assert.ok(cols()[3].textContent.includes('Jan2027'), 'January carries the new year');
            const scroll = q('#scroll');
            cols()[3].click();
            assert.equal(q('#scroll'), scroll, 'selection patches the chart only');
            assert.equal(cols()[3].getAttribute('aria-pressed'), 'true');
            for (const part of ['January 2027', '€82.85', '7 planned charges']) assert.ok(readout().includes(part), part);
            cols()[3].click();
            assert.equal(cols()[3].getAttribute('aria-pressed'), 'false');
            assert.equal(readout(), 'The same every month:€82.85');
            card.querySelectorAll('.rows [data-sub]')[1].click();
            assert.ok(sheet().textContent.includes('YouTube Premium'));
            app.run("DETAIL = null; S.view='recorded'; render();");
            assert.equal(q('#subcost'), null, 'Recorded has no cost card');
            assert.equal(q('.fcol'), null);
        """)


if __name__ == "__main__":
    unittest.main()
