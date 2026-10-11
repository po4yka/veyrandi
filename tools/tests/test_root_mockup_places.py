"""The Places report shows the scoped expense by place on a map and in an equivalent list, with exact totals."""
import decimal
import json
import os
import pathlib
import subprocess
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
MOCKUP = pathlib.Path(os.environ.get('MOCKUP_PATH', ROOT / 'docs/design/mockups/root-screens.html'))
RUNTIME = ROOT / 'tools/tests/mockup_runtime.cjs'


def browser(script):
    source = f"""const {{loadMockup}} = require({json.dumps(str(RUNTIME))}); const page = loadMockup({json.dumps(str(MOCKUP))}); page.run('render()');
const q = (s) => page.document.querySelector(s), qa = (s) => page.document.querySelectorAll(s);
const open = () => {{ page.run("S.screen = 'analytics'; render()"); q('[data-action="places-page"]').click(); }};
const pin = (key) => q(`.spm-pin[data-key="${{key}}"]`);
{script}"""
    result = subprocess.run(['node', '-e', source], capture_output=True, text=True, timeout=20)
    if result.returncode:
        raise AssertionError(result.stderr + result.stdout)
    return json.loads(result.stdout)


def money(value):
    return f"€{value:,.2f}"


def records(n):
    return f"{n} {'record' if n == 1 else 'records'}"


class RootMockupPlacesTests(unittest.TestCase):
    def test_map_and_list_show_exact_place_totals_that_add_up_to_the_expense(self):
        data = browser("""
page.run("S.screen = 'analytics'; render()");
const reportRow = q('[data-action="places-page"]').textContent;
open();
const pins = qa('.spm-pin').map((x) => [x.dataset.key, x.getAttribute('aria-label')]);
const summary = q('.spm-card').textContent, subtitle = q('.toolbar .ttl small').textContent;
q('[data-action="spm-view"]').click();
const rows = qa('#scroll .row-main').map((x) => ({action: x.dataset.action, text: x.textContent}));
const lead = q('#scroll .lead').textContent;
console.log(JSON.stringify({reportRow, pins, summary, subtitle, rows, lead, ledger: page.run('D.monthActual'), places: page.run('AN_PLACES'), cats: page.run('CAT')}));
""")
        ledger = {r['id']: r for r in data['ledger']}
        expected = []
        for key, place in enumerate(data['places']):
            rs = [ledger[i] for i in place['ids'] if i in ledger and decimal.Decimal(ledger[i]['amount']) < 0]
            if rs:
                by_cat = {}
                for r in rs:
                    by_cat[r['category']] = by_cat.get(r['category'], 0) - decimal.Decimal(r['amount'])
                category = data['cats'][max(by_cat, key=by_cat.get)][0]
                expected.append((key, place['name'], category, -sum(decimal.Decimal(r['amount']) for r in rs), len(rs)))
        expected.sort(key=lambda x: -x[3])
        placed = {i for p in data['places'] for i in p['ids']}
        off = [r for r in data['ledger'] if decimal.Decimal(r['amount']) < 0 and r['id'] not in placed]
        on_total = sum(x[3] for x in expected)
        off_total = -sum(decimal.Decimal(r['amount']) for r in off)
        self.assertEqual(on_total + off_total, decimal.Decimal('1378.22'))
        self.assertEqual(len(expected), 7)
        # the row, the summary, and the list name the period and say that the figure is the part spent at places
        self.assertIn(f"1–24 Sep · {money(on_total)} spent at 7 places", data['reportRow'])
        self.assertIn(f"{money(on_total)} spent at 7 places", data['summary'])
        self.assertIn('1–24 Sep · in progress', data['summary'])
        self.assertIn(f"Not on the map: {records(len(off))} · {money(off_total)}", data['summary'])
        self.assertIn('Includes amounts converted at the rate of each record.', data['summary'])
        self.assertEqual(data['subtitle'], '1–24 Sep')
        self.assertIn('1–24 Sep · spent at 7 places', data['lead'])
        self.assertIn('Includes amounts converted at the rate of each record.', data['lead'])
        # one pin per place, largest total first, keyed by the place, with the name, the category, the total, and the records in the label
        self.assertEqual(data['pins'], [[str(key), f"{name}, {category}, {money(total)}, {records(n)}"] for key, name, category, total, n in expected])
        # the list is the same places with the same totals, then the records that are not on the map
        self.assertEqual([r['action'] for r in data['rows']], [f"spm-records:{key}" for key, *_ in expected] + ['spm-off'])
        for row, (_key, name, _category, total, n) in zip(data['rows'], expected):
            self.assertIn(name, row['text'])
            self.assertIn(money(total), row['text'])
            self.assertIn(records(n), row['text'])
        self.assertIn(money(off_total), data['rows'][-1]['text'])

    def test_a_pin_opens_the_place_card_and_its_records_and_close_returns_focus(self):
        data = browser("""
open();
pin(4).click();
const card = q('.spm-card').textContent, focus = page.document.activeElement.id, pressed = qa('.spm-pin').map((x) => [x.dataset.key, x.getAttribute('aria-pressed')]);
q('[data-action="spm-records:4"]').click();
const sheet = q('[role="dialog"]').textContent, rows = q('[role="dialog"]').querySelectorAll('[data-action^="record:"]').map((x) => x.dataset.action);
page.run('closeSheet()');
q('.spm-x').click();
console.log(JSON.stringify({card, focus, pressed, sheet, rows, after: q('.spm-card').textContent, sel: page.run('SPM.sel'), back: page.document.activeElement.dataset.key}));
""")
        self.assertIn('Central Market', data['card'])
        self.assertIn('Groceries · 2 Tsinamdzghvrishvili St, Tbilisi', data['card'])
        self.assertIn('Total spent€84.20', data['card'])
        self.assertIn('Records2', data['card'])
        self.assertIn('Latest record22\xa0Sep', data['card'])
        # the period of the figures, and the conversion basis: the market record was paid in GEL
        self.assertIn('1–24 Sep · in progress', data['card'])
        self.assertIn('Includes amounts converted at the rate of each record.', data['card'])
        self.assertEqual(data['focus'], 'spm-name', 'VoiceOver reads the place name first')
        self.assertEqual([k for k, v in data['pressed'] if v == 'true'], ['4'])
        self.assertIn('2 records · €84.20', data['sheet'])
        self.assertEqual(data['rows'], ['record:market', 'record:groceries-6'])
        self.assertEqual(data['sel'], -1)
        self.assertEqual(data['back'], '4', 'a closed card returns focus to its pin')
        self.assertIn('spent at 7 places', data['after'])

    def test_the_selection_follows_the_place_when_the_order_changes(self):
        data = browser("""
open();
pin(5).click();
const before = qa('.spm-pin').map((x) => x.dataset.key);
page.run("recInPlace('coffee', { location: 'City Pharmacy' }, true); render()");
console.log(JSON.stringify({before, after: qa('.spm-pin').map((x) => x.dataset.key), name: q('#spm-name').textContent, card: q('.spm-card').textContent}));
""")
        self.assertNotEqual(data['before'], data['after'], 'the edit re-sorts the places')
        self.assertEqual(data['name'], 'City Pharmacy')
        self.assertIn('€21.63', data['card'])
        self.assertIn('Records2', data['card'])

    def test_a_location_edit_moves_the_record_to_the_new_place(self):
        data = browser("""
page.run("S.screen = 'analytics'; UI.page = 'record:coffee'; render()");
q('[data-action="rec-loc-open"]').click();
page.run("REC.loc.place = 'Tbilisi, city centre'");
q('[data-action="rec-loc-done"]').click();
page.run('UI.page = null; UI.sheet = null; render()');
open();
console.log(JSON.stringify(qa('.spm-pin').map((x) => x.getAttribute('aria-label'))));
""")
        self.assertIn('Tbilisi, city centre, Eating out, €3.60, 1 record', data)
        self.assertFalse(any(label.startswith('Morning Coffee') for label in data))

    def test_escape_a_map_tap_and_back_close_with_focus_where_the_person_was(self):
        data = browser("""
open();
pin(1).click(); page.document.dispatchEvent({type: 'keydown', key: 'Escape', preventDefault() {}});
const esc = {sel: page.run('SPM.sel'), focus: page.document.activeElement.dataset.key};
pin(1).click(); q('.spm-map').dispatchEvent({type: 'click', bubbles: true});
const tap = page.run('SPM.sel');
q('[data-action="page-close"]').click();
console.log(JSON.stringify({esc, tap, page: page.run('UI.page'), back: page.document.activeElement.dataset.action}));
""")
        self.assertEqual(data['esc'], {'sel': -1, 'focus': '1'})
        self.assertEqual(data['tap'], -1)
        self.assertIsNone(data['page'])
        self.assertEqual(data['back'], 'places-page')

    def test_the_analytics_more_menu_and_the_reports_order_reach_places(self):
        data = browser("""
page.run("S.screen = 'analytics'; UI.menu = 'more'; render()");
const menu = qa('[role="menu"] [data-action]').map((x) => x.dataset.action);
page.run('UI.menu = null; render()');
console.log(JSON.stringify({menu, reports: qa('section[aria-label="Reports"] .row-main').map((x) => x.dataset.detailKey)}));
""")
        self.assertIn('places-page', data['menu'])
        self.assertLess(data['reports'].index('places-page'), data['reports'].index('report:trips-events'), 'the working report comes before the inert row')

    def test_hidden_amounts_location_states_and_empty_scope(self):
        data = browser("""
open();
page.run('hiddenAmounts = true; render()');
const hidden = {labels: qa('.spm-pin').map((x) => x.getAttribute('aria-label')), amounts: qa('.spm-amt').length, card: q('.spm-card').textContent};
page.run('hiddenAmounts = false');
const state = {};
for (const loc of ['ask', 'allowed', 'denied']) {
  page.run(`REC.panel.location = '${loc}'; render()`);
  state[loc] = {me: !!q('.spm-me'), card: q('.spm-card').textContent};
}
page.run("REC.panel.location = 'ask'; UI.period.analytics = -1; render()");
console.log(JSON.stringify({hidden, state, emptyCard: q('.spm-card').textContent, pins: qa('.spm-pin').length}));
""")
        self.assertEqual(data['hidden']['amounts'], 0)
        for label in data['hidden']['labels']:
            self.assertNotRegex(label, r'\d+\.\d\d')
        self.assertIn('€••••', data['hidden']['card'])
        self.assertFalse(data['state']['ask']['me'])
        self.assertTrue(data['state']['allowed']['me'])
        self.assertFalse(data['state']['denied']['me'])
        self.assertNotIn('Location is off', data['state']['ask']['card'])
        self.assertIn('Location is off. Saved places are shown.', data['state']['denied']['card'])
        self.assertIn('No expense in this period has a place.', data['emptyCard'])
        self.assertIn('Add a place in the Location field of a record.', data['emptyCard'])
        self.assertEqual(data['pins'], 0)

    def test_russian_copy_and_the_location_consent_names_the_kept_position(self):
        data = browser("""
page.run("S.lang = 'ru'"); open();
const card = q('.spm-card').textContent, toolbar = q('.toolbar').textContent, view = q('[data-action="spm-view"]').getAttribute('aria-label');
pin(0).click();
console.log(JSON.stringify({card, toolbar, view, place: q('.spm-card').textContent}));
""")
        self.assertIn('потрачено в 7 местах', data['card'])
        self.assertIn('Не на карте: 8 операций', data['card'])
        self.assertIn('Места', data['toolbar'])
        self.assertEqual(data['view'], 'Показать списком')
        self.assertIn('Потрачено', data['place'])
        self.assertIn('Последняя операция24\xa0сен', data['place'])
        source = MOCKUP.read_text()
        self.assertNotIn('Coordinates are not kept', source)
        self.assertIn('Veyrandi saves the place and its map position with the record. Both stay on your devices.', source)


if __name__ == '__main__':
    unittest.main()
