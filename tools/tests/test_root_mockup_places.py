"""The Places report shows the scoped expense by place on a map and in an equivalent list, with exact totals."""
import decimal
import json
import os
import re
import pathlib
import subprocess
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
MOCKUP = pathlib.Path(os.environ.get('MOCKUP_PATH', ROOT / 'docs/design/mockups/root-screens.html'))
RUNTIME = ROOT / 'tools/tests/mockup_runtime.cjs'


def browser(script):
    source = f"""const {{loadMockup}} = require({json.dumps(str(RUNTIME))}); const page = loadMockup({json.dumps(str(MOCKUP))}); page.run('render()');
const q = (s) => page.document.querySelector(s), qa = (s) => page.document.querySelectorAll(s);
const open = () => {{ page.run("UI.page = null; UI.sheet = null; UI.menu = null; S.screen = 'analytics'; render()"); q('[data-action="places-page"]').click(); }};
const pin = (key) => q(`.spm-pin[data-key="${{key}}"]`);
const click = (action) => {{ const el = q(`[data-action="${{action}}"]`); if (!el) throw new Error('missing ' + action); el.click(); }};
const type = (id, v) => {{ const i = page.document.getElementById(id); if (!i) throw new Error('missing field ' + id); i.value = v; i.dispatchEvent({{type: 'input'}}); }};
const record = (id) => {{ page.run("UI.page = null; UI.sheet = null; UI.menu = null; S.screen = 'transactions'; render()"); click('record:' + id); }};
const label = (key) => pin(key)?.getAttribute('aria-label') ?? null;
const panel = (act) => {{ const el = q(`#panel [data-act="${{act}}"]`); if (!el) throw new Error('missing panel ' + act); el.click(); }};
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
                expected.append((key, f"{place['name']}, {place['address']}" if place['address'] else place['name'], category, -sum(decimal.Decimal(r['amount']) for r in rs), len(rs)))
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
        self.assertIn('1–24 Sep · spent at 7 places', data['lead'].replace('\xa0', ' '))
        self.assertIn('Includes amounts converted at the rate of each record.', data['lead'])
        # one pin per place, largest total first, keyed by the place, with the name, the address, the category, the total, and the records in the label
        self.assertEqual(data['pins'], [[str(key), f"{name}, {category}, {money(total)}, {records(n)}"] for key, name, category, total, n in expected])
        # the list is the same places with the same totals, then the records that are not on the map; a row opens its place on the map
        self.assertEqual([r['action'] for r in data['rows']], [f"spm-show:{key}" for key, *_ in expected] + ['spm-off'])
        for row, (key, name, _category, total, n) in zip(data['rows'], expected):
            self.assertIn(data['places'][key]['name'], row['text'])
            self.assertIn(data['places'][key]['address'], row['text'], 'the address tells two places with one name apart')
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
        self.assertIn('Central Market2 Tsinamdzghvrishvili St, TbilisiGroceries', data['card'], 'the address has its own line, then the category')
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
page.run("recInPlace('coffee', { location: 'City Pharmacy', placeKey: 5 }, true); render()");
console.log(JSON.stringify({before, after: qa('.spm-pin').map((x) => x.dataset.key), name: q('#spm-name').textContent, card: q('.spm-card').textContent}));
""")
        self.assertNotEqual(data['before'], data['after'], 'the edit re-sorts the places')
        self.assertEqual(data['name'], 'City Pharmacy')
        self.assertIn('€21.63', data['card'])
        self.assertIn('Records2', data['card'])

    def test_a_location_edit_moves_the_record_to_the_new_place(self):
        data = browser("""
page.run("REC.panel.location = 'allowed'"); record('coffee');
click('rec-loc-open'); click('rec-loc-here'); click('rec-loc-done');
open();
console.log(JSON.stringify(qa('.spm-pin').map((x) => x.getAttribute('aria-label'))));
""")
        self.assertIn('Tbilisi, city centre, Eating out, €3.60, 1 record', data)
        self.assertFalse(any(label.startswith('Morning Coffee') for label in data))

    def test_a_refund_lowers_the_total_of_its_place_and_the_parts_still_add_up_to_the_expense(self):
        data = browser("""
open(); const before = {pin: label(0), card: q('.spm-card').textContent};
record('supermarket'); click('record-menu'); click('rec-refund'); type('entry-amount', '10'); click('entry-save'); click('rec-done');
open();
console.log(JSON.stringify({before, pin: label(0), card: q('.spm-card').textContent, expense: page.run('D.expense'), on: page.run('anPlaces().minor'), off: page.run('actualSum(anPlaces().off, -1)'), refund: page.run('REC.ledger[0]')}));
""")
        self.assertEqual(data['refund']['kind'], 'refund')
        self.assertEqual(data['refund']['placeKey'], 0, 'a linked refund keeps the place of the purchase')
        self.assertIn('€158.90, 4 records', data['before']['pin'])
        self.assertEqual(data['pin'], 'Corner Supermarket, 14 Chavchavadze Ave, Tbilisi, Groceries, €148.90, 5 records')
        self.assertIn('€449.53 spent at 7 places', data['card'])
        self.assertEqual(data['expense'], 1368.22)
        self.assertEqual(data['on'] + data['off'], 136822, 'the places and the records not on the map add up to the expense')

    def test_an_excluded_record_counts_nowhere_on_the_map(self):
        data = browser("""
const amount = page.run("-D.monthActual.find((r) => r.id === 'groceries-6').amountMinor");
record('groceries-6'); click('rec-excl');
open(); pin(4).click();
console.log(JSON.stringify({amount, pin: label(4), card: q('.spm-card').textContent, expense: page.run('D.expense'), on: page.run('anPlaces().minor'), off: page.run('actualSum(anPlaces().off, -1)')}));
""")
        rest = decimal.Decimal(8420 - data['amount']) / 100
        self.assertEqual(data['pin'], f"Central Market, 2 Tsinamdzghvrishvili St, Tbilisi, Groceries, {money(rest)}, 1 record")
        self.assertIn('Records1', data['card'])
        self.assertIn(f"Total spent{money(rest)}", data['card'])
        self.assertEqual(data['on'] + data['off'], round(decimal.Decimal(str(data['expense'])) * 100))

    def test_search_keeps_the_position_of_a_chosen_place_and_two_places_with_one_name_stay_apart(self):
        data = browser("""
record('lunch'); click('rec-loc-open'); type('rec-place', 'corner');
const sug = q('#rec-loc-sug').textContent;
click('rec-loc-result:0'); const chosen = q('[data-action="rec-loc-result:0"]')?.getAttribute('aria-checked'); click('rec-loc-done');
const view = page.run("recordView('lunch')");
open(); const labels = qa('.spm-pin').map((x) => x.getAttribute('aria-label'));
click('spm-view'); const rows = qa('#scroll .row-main').map((x) => x.textContent);
console.log(JSON.stringify({sug, chosen, view, labels, rows, place: page.run(`AN_PLACES[${view.placeKey}]`)}));
""")
        self.assertIn('Saved places', data['sug'])
        self.assertIn('14 Chavchavadze Ave, Tbilisi', data['sug'])
        self.assertIn('Apple Maps', data['sug'])
        self.assertIn('5 Pekini Ave, Tbilisi', data['sug'])
        self.assertEqual(data['chosen'], 'true')
        self.assertEqual(data['view']['location'], 'Corner Supermarket')
        self.assertEqual((data['place']['address'], data['place']['x'], data['place']['y']), ('5 Pekini Ave, Tbilisi', 88, 36), 'the chosen result keeps its address and position')
        corners = [x for x in data['labels'] if x.startswith('Corner Supermarket')]
        self.assertEqual(len(corners), 2, 'two places with one name are two pins')
        self.assertIn('Corner Supermarket, 5 Pekini Ave, Tbilisi, Eating out, €12.40, 1 record', corners)
        self.assertFalse(any(x.startswith('Old Town Bistro') for x in data['labels']))
        self.assertEqual(sum('Corner Supermarket' in r for r in data['rows']), 2)
        self.assertTrue(any('5 Pekini Ave, Tbilisi' in r for r in data['rows']))

    def test_a_typed_name_without_a_result_is_a_place_without_a_map_position(self):
        data = browser("""
open(); const before = q('.spm-card').textContent;
record('coffee'); click('rec-loc-open'); type('rec-place', 'Grandma'); const none = q('#rec-loc-sug').textContent; click('rec-loc-done');
record('lunch'); click('rec-loc-open'); type('rec-place', 'Grand'); const saved = q('#rec-loc-sug').textContent; click('rec-loc-cancel');
open(); click('spm-off');
console.log(JSON.stringify({before, none, saved, card: q('.spm-card').textContent, view: page.run("recordView('coffee')"), sheet: q('[role="dialog"]').querySelectorAll('[data-action^="record:"]').map((x) => x.dataset.action)}));
""")
        self.assertIn('No results. Done saves the name without a map position.', data['none'])
        self.assertIn('Grandma', data['saved'])
        self.assertIn('No map position', data['saved'])
        self.assertEqual(data['view']['location'], 'Grandma')
        self.assertIn('Not on the map: 8 records', data['before'])
        self.assertIn('€455.93 spent at 6 places', data['card'])
        self.assertIn('Not on the map: 9 records', data['card'])
        self.assertIn('record:coffee', data['sheet'])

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
        self.assertLess(data['reports'].index('places-page'), data['reports'].index('context:tbilisi-trip'), 'Places comes before the Trips and events row, which now opens the trip page (P2 R10c)')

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

    def test_russian_copy_and_no_device_only_privacy_claim(self):
        data = browser("""
page.run("S.lang = 'ru'"); open();
const card = q('.spm-card').textContent, toolbar = q('.toolbar').textContent, view = q('[data-action="spm-view"]').getAttribute('aria-label');
pin(0).click(); const place = q('.spm-card').textContent;
record('lunch'); click('rec-loc-open'); type('rec-place', 'corner'); const sug = q('#rec-loc-sug').textContent, foot = q('#rec-loc-foot').textContent;
type('rec-place', 'zzz'); const none = q('#rec-loc-sug').textContent; click('rec-loc-here'); const ask = q('[role="alertdialog"]')?.textContent || '';
console.log(JSON.stringify({card, toolbar, view, place, sug, foot, none, ask}));
""")
        self.assertIn('потрачено в 7 местах', data['card'])
        self.assertIn('Не на карте: 8 операций', data['card'])
        self.assertIn('Места', data['toolbar'])
        self.assertEqual(data['view'], 'Показать списком')
        self.assertIn('Потрачено', data['place'])
        self.assertIn('Последняя операция24\xa0сент.', data['place'], 'the short month of the app, as in 1–24 сент.')
        self.assertIn('Сохранённые места', data['sug'])
        self.assertIn('Карты Apple', data['sug'])
        self.assertIn('Выберите результат, чтобы сохранить его положение на карте.', data['sug'])
        self.assertIn('Ничего не найдено.', data['none'])
        self.assertEqual(data['foot'], 'Поиск места и карта работают через Карты Apple: они получают текст поиска или область карты. Место не отправляется на разбор.')
        self.assertIn('Чтобы назвать место, Карты Apple получают ваше местоположение.', data['ask'])
        for text in (data['sug'], data['foot'], data['none'], data['ask']):
            # place names and addresses stay as typed; everything else is Russian
            rest = re.sub(r'Corner Supermarket|Chavchavadze Ave|Pekini Ave|Tbilisi|Apple|Veyrandi', '', text)
            self.assertEqual(re.findall(r'[A-Za-z]{3,}', rest), [], text)
        source = MOCKUP.read_text()
        self.assertNotIn('Coordinates are not kept', source)
        self.assertNotIn('Both stay on your devices', source)
        self.assertNotIn('Location stays on your devices', source)

    def test_a_saved_place_a_retyped_name_and_an_exact_name_keep_the_place_and_a_failed_save_adds_none(self):
        data = browser("""
const count = () => page.run('AN_PLACES.length'), key = (id) => page.run(`recordView('${id}').placeKey`);
const start = count();
record('lunch'); click('rec-loc-open'); type('rec-place', 'market'); click('rec-loc-pick:4'); const picked = q('[data-action="rec-loc-pick:4"]').getAttribute('aria-checked'); click('rec-loc-done');
const pick = key('lunch');
record('supermarket'); click('rec-loc-open'); type('rec-place', 'pekini'); click('rec-loc-result:0'); click('rec-loc-done');
const pekini = key('supermarket'); /* now two saved places are named Corner Supermarket */
record('supermarket'); click('rec-loc-open'); type('rec-place', 'Corner Supermarke'); type('rec-place', 'Corner Supermarket'); click('rec-loc-done');
const retyped = key('supermarket') === pekini;
record('coffee'); click('rec-loc-open'); type('rec-place', 'vake clinic'); click('rec-loc-done');
const exact = key('coffee');
record('fees'); click('rec-loc-open'); type('rec-place', 'Kiosk'); panel('rec:save-fail'); click('rec-loc-done');
const failed = {count: count(), alert: q('[role="dialog"] [role="alert"]')?.textContent || ''}; click('rec-loc-cancel'); panel('rec:save-ok');
const afterCancel = count();
record('fees'); click('rec-loc-open'); type('rec-place', 'Kiosk'); panel('rec:save-fail'); click('rec-loc-done'); click('rec-loc-retry'); panel('rec:save-ok'); click('rec-loc-retry');
console.log(JSON.stringify({start, picked, pick, retyped, exact, failed, afterCancel, retried: count(), fees: page.run("recordView('fees')")}));
""")
        self.assertEqual(data['picked'], 'true')
        self.assertEqual(data['pick'], 4, 'a chosen saved place is the place of the record')
        self.assertTrue(data['retyped'], 'retyping the name of the current place keeps the place, even when another place has that name')
        self.assertEqual(data['exact'], 6, 'the full name of one saved place picks it')
        self.assertIn('Could not save', data['failed']['alert'])
        self.assertEqual(data['failed']['count'], data['start'] + 1, 'a failed save adds no place')
        self.assertEqual(data['afterCancel'], data['start'] + 1)
        self.assertEqual(data['retried'], data['start'] + 2, 'the Pekini result and Kiosk; Retry adds Kiosk once')
        self.assertEqual((data['fees']['location'], data['fees']['placeKey']), ('Kiosk', data['start'] + 1))

    def test_a_draft_adds_its_new_place_on_save_and_a_linked_refund_keeps_the_purchase_place(self):
        data = browser("""
const start = page.run('AN_PLACES.length');
page.run("UI.page = null; S.screen = 'transactions'; render()"); click('add'); click('entry:Expense'); click('rec-loc-open:draft'); type('rec-place', 'dry bridge'); click('rec-loc-result:3'); click('rec-loc-done');
const pending = page.run('AN_PLACES.length');
type('entry-amount', '9.00'); click('entry-save'); click('rec-done');
const saved = page.run('REC.ledger[0]'), place = page.run('AN_PLACES[AN_PLACES.length - 1]');
page.run("UI.page = null; UI.entry = null; S.screen = 'transactions'; render()"); click('add'); click('entry:Expense'); click('rec-loc-open:draft'); type('rec-place', 'Airport'); click('rec-loc-done'); click('close'); click('discard-entry');
const discarded = page.run('AN_PLACES.length');
page.run("UI.page = null; UI.sheet = null; UI.entry = null; S.screen = 'transactions'; render()"); click('add'); page.run("recOpenEntry({ kind: 'Refund' }); handleAction('entry-link-pick:supermarket')");
console.log(JSON.stringify({start, pending, saved, place, discarded, link: page.run('({ location: UI.entry.location, placeKey: UI.entry.placeKey })')}));
""")
        self.assertEqual(data['pending'], data['start'], 'Done on a draft adds no place yet')
        self.assertEqual(data['saved']['location'], 'Dry Bridge Market')
        self.assertEqual(data['saved']['placeKey'], data['start'])
        self.assertEqual((data['place']['address'], data['place']['x'], data['place']['y']), ('Dry Bridge, Tbilisi', 64, 70))
        self.assertEqual(data['discarded'], data['start'] + 1, 'a discarded draft adds no place')
        self.assertEqual(data['link'], {'location': 'Corner Supermarket', 'placeKey': 0})

    def test_suggestions_match_the_address_escape_a_typed_name_and_typing_adds_no_listeners(self):
        data = browser("""
record('lunch'); click('rec-loc-open');
const dialog = q('[role="dialog"]'), before = (dialog.listeners.keydown || []).length;
type('rec-place', 'Pekini'); const address = q('#rec-loc-sug').textContent;
type('rec-place', 'P'); type('rec-place', 'Pe'); type('rec-place', 'Pek');
const after = (dialog.listeners.keydown || []).length;
type('rec-place', '<b>x</b>'); const html = q('#rec-loc-sug').innerHTML;
console.log(JSON.stringify({address, before, after, html}));
""")
        self.assertIn('Corner Supermarket', data['address'])
        self.assertIn('5 Pekini Ave, Tbilisi', data['address'])
        self.assertEqual(data['after'], data['before'], 'a redraw of the suggestions binds clicks only')
        self.assertNotIn('<b>', data['html'])

    def test_a_mixed_place_names_its_largest_category_and_a_tap_on_the_selected_pin_keeps_it(self):
        data = browser("""
page.run("recInPlace('coffee', { location: 'Corner Supermarket', placeKey: 0 }, true)"); open();
const label0 = label(0); pin(0).click(); pin(0).click();
console.log(JSON.stringify({label0, sel: page.run('SPM.sel'), card: q('.spm-card').textContent, focus: page.document.activeElement.id}));
""")
        self.assertIn('Corner Supermarket, 14 Chavchavadze Ave, Tbilisi, Mostly Groceries, €162.50, 5 records', data['label0'])
        self.assertIn('Mostly Groceries', data['card'])
        self.assertEqual(data['sel'], 0, 'a tap on the selected pin keeps the card, as in MapKit')
        self.assertEqual(data['focus'], 'spm-name')

    def test_a_list_row_opens_its_place_on_the_map_and_both_views_share_the_header(self):
        data = browser("""
open(); click('spm-view');
const lead = q('#scroll .lead').textContent, title = q('.toolbar .ttl').textContent, cls = page.run('PAGES.places.cls');
click('spm-show:4');
console.log(JSON.stringify({lead, title, cls, view: page.run('SPM.view'), sel: page.run('SPM.sel'), focus: page.document.activeElement.id, mapTitle: q('.toolbar .ttl').textContent}));
""")
        self.assertNotIn('Personal', data['lead'], 'the list has no space menu; the space stays the one of Analytics')
        self.assertEqual(data['title'], data['mapTitle'])
        self.assertEqual(data['title'], 'Places1–24 Sep')
        self.assertEqual((data['view'], data['sel'], data['focus']), ('map', 4, 'spm-name'))

    def test_filters_narrow_the_places_to_a_category_an_account_or_a_period(self):
        data = browser("""
open(); click('spm-filters'); const sheet = q('[role="dialog"]').textContent;
click('spm-filter:category:eating');
const eating = {pins: qa('.spm-pin').map((x) => x.dataset.key), card: q('.spm-card').textContent, button: q('[data-action="spm-filters"]').getAttribute('aria-label'), minor: page.run('anPlaces().minor'), check: page.run("actualSum(analyticsScope().records.filter((r) => recIsSpend(r) && r.category === 'eating' && AN_PLACES[recordView(r.id).placeKey]?.x != null), -1)")};
page.run('closeSheet()'); click('spm-filter:category:');
const cleared = qa('.spm-pin').length;
click('spm-filters'); click('spm-filter:account:Cash'); const cash = {minor: page.run('anPlaces().minor'), check: page.run("actualSum(analyticsScope().records.filter((r) => recIsSpend(r) && r.account === 'Cash' && AN_PLACES[recordView(r.id).placeKey]?.x != null), -1)"), chip: q('.spm-card .spm-chips')?.textContent || ''};
click('spm-filter:account:'); click('segment:Period:Week'); page.run('closeSheet()');
console.log(JSON.stringify({sheet, eating, cleared, cash, week: {sub: q('.toolbar .ttl small').textContent, card: q('.spm-card').textContent}}));
""")
        for group in ('Period', 'Week', 'Month', 'Year', 'Account', 'All accounts', 'Category', 'All categories', 'Eating out'):
            self.assertIn(group, data['sheet'])
        self.assertEqual(sorted(data['eating']['pins']), ['1', '2', '3'])
        self.assertEqual(data['eating']['minor'], data['eating']['check'])
        self.assertIn('Eating out', data['eating']['card'])
        self.assertIn('spent at 3 places', data['eating']['card'])
        self.assertEqual(data['eating']['button'], 'Filters, 1')
        self.assertEqual(data['cleared'], 7)
        self.assertEqual(data['cash']['minor'], data['cash']['check'])
        self.assertIn('Cash', data['cash']['chip'])
        self.assertEqual(data['week']['sub'], '21–24 Sep')
        self.assertIn('spent at 5 places', data['week']['card'])

    def test_not_on_the_map_names_its_two_causes_and_the_location_button_keeps_the_person_position(self):
        data = browser("""
record('coffee'); click('rec-loc-open'); type('rec-place', 'Grandma'); click('rec-loc-done');
open(); click('spm-off'); const sheet = q('[role="dialog"]').textContent; page.run('closeSheet()');
page.run("REC.panel.location = 'allowed'"); record('lunch'); click('rec-loc-open'); type('rec-place', 'fabrika'); click('rec-loc-result:2'); click('rec-loc-done');
open(); const me = q('.spm-me').getAttribute('style'); pin(0).click(); click('spm-locate');
const after = {sel: page.run('SPM.sel'), focus: page.document.activeElement.dataset.action};
page.run("REC.panel.location = 'ask'; render()");
console.log(JSON.stringify({sheet, me, after, button: !!q('[data-action="spm-locate"]')}));
""")
        self.assertIn('No place · 8 records', data['sheet'])
        self.assertIn('Add a place in the Location field of a record.', data['sheet'])
        self.assertIn('No map position · 1 record', data['sheet'])
        self.assertIn('Search for the place in the Location field of a record to keep its map position.', data['sheet'])
        self.assertIn('left:38%;top:54%', data['me'], 'the person position stays the current place, also after a new place')
        self.assertEqual(data['after'], {'sel': -1, 'focus': 'spm-locate'})
        self.assertFalse(data['button'], 'no location button without location access')

    def test_a_partial_scope_names_the_data_not_the_fixture(self):
        data = browser("""
page.run("UI.range = 'Year'"); open();
console.log(JSON.stringify({card: q('.spm-card').textContent}));
""")
        self.assertIn('partial data', data['card'])
        self.assertNotIn('partial fixture', MOCKUP.read_text())

    def test_the_privacy_text_names_apple_maps_and_the_members_of_a_shared_space(self):
        data = browser("""
record('groceries-2'); click('rec-loc-open'); click('rec-loc-here'); const ask = q('[role="alertdialog"]')?.textContent || ''; click('rec-loc-cancel');
record('groceries-2'); click('rec-loc-open'); const own = q('#rec-loc-foot').textContent; click('rec-loc-cancel');
page.run("ST.spaces.find((s) => s.id === 'personal').shared = true"); record('groceries-2'); click('rec-loc-open'); const shared = q('#rec-loc-foot').textContent;
console.log(JSON.stringify({ask, own, shared}));
""")
        self.assertIn('Veyrandi saves the place and its map position with the record. To name the place, Apple Maps receives your position.', data['ask'])
        self.assertNotIn('devices', data['ask'])
        self.assertEqual(data['own'], 'Place search and the map use Apple Maps, which receives the search text or the map area. Location is not sent for analysis.')
        self.assertEqual(data['shared'], 'Place search and the map use Apple Maps, which receives the search text or the map area. Members of this space see the place. Location is not sent for analysis.')


if __name__ == '__main__':
    unittest.main()
