"""Subscription setup and costs in root-screens.html: the service picker before the form, the review of subscriptions found in records, the list search, the page details, and the cost page. Template and event checks only."""
import unittest

from test_root_mockup_p1 import SUB_HELPERS, browser, lane_block, no_english, MOCKUP


def sb(script, lang='en'):
    return browser(SUB_HELPERS + script, lang)


class PickerTests(unittest.TestCase):
    def test_add_opens_the_picker_with_sources_and_common_services(self):
        data = sb("""
planning(); click('more'); click('sub-add');
const out = {title: q('[role="dialog"] h2').textContent, acts: acts(), search: !!q('#ss-q'), tiles: qa('[role="dialog"] .ss-tile').length,
  added: q('[role="dialog"] [data-action="subscription:Internet"]').textContent, found: q('[data-action="ss-found"]').textContent};
click('sub-custom'); out.form = q('[role="dialog"] h2').textContent; out.name = page.document.getElementById('sub-name').value;
click('sub-form-cancel'); out.closed = !q('[role="dialog"]');
console.log(JSON.stringify(out));
""")
        self.assertEqual(data['title'], 'Add subscription')
        self.assertTrue(data['search'])
        self.assertEqual(data['tiles'], 13)
        self.assertIn('Added', data['added'])
        self.assertIn('3 repeating charges to review', data['found'])
        self.assertIn('ss-pick:gym', data['acts'])
        self.assertNotIn('ss-pick:internet', data['acts'])
        self.assertEqual(data['form'], 'Add subscription')
        self.assertEqual(data['name'], '')
        self.assertTrue(data['closed'])

    def test_a_service_fills_name_category_icon_and_repeat_and_saves(self):
        data = sb("""
planning(); click('more'); click('sub-add'); click('ss-pick:software');
const form = {name: page.document.getElementById('sub-name').value, text: dialog(), focus: focused()};
click('sub-form-cancel'); const quiet = !q('[role="alertdialog"]') && !q('[role="dialog"]');
planning(); click('more'); click('sub-add'); click('ss-pick:software');
fillSub({'sub-amount': '99', 'sub-next': '2026-11-15'}); click('sub-save');
console.log(JSON.stringify({form, quiet, sub: sub('Software suite'), page: UI_PAGE()}));
""".replace('UI_PAGE()', "run('UI.page')"))
        self.assertEqual(data['form']['name'], 'Software suite')
        self.assertIn('Yearly', data['form']['text'])
        self.assertEqual(data['form']['focus'], 'sub-amount')
        self.assertTrue(data['quiet'], 'a preset is not a change, so Cancel does not ask')
        s = data['sub']
        self.assertEqual([s['icon'], s['cat'], s['terms'][0]['minor'], s['terms'][0]['interval']['type'], s['terms'][0]['anchor']], ['laptop', 'subs', 9900, 'yearly', '2026-11-15'])
        self.assertEqual(data['page'], 'subscription:Software suite')

    def test_search_filters_the_services_and_a_miss_offers_a_custom_subscription(self):
        data = sb("""
planning(); click('more'); click('sub-add');
type('ss-q', 'INSUR'); const hits = qa('#ss-res .ss-tile').map((x) => x.dataset.action); const noSources = !q('#ss-res [data-action="ss-found"]');
type('ss-q', 'Pet care'); const miss = q('#ss-res').textContent;
click('ss-custom-q'); const name = page.document.getElementById('sub-name').value;
console.log(JSON.stringify({hits, noSources, miss, name}));
""")
        self.assertEqual(data['hits'], ['ss-pick:home', 'ss-pick:travel'])
        self.assertTrue(data['noSources'])
        self.assertIn('No service matches.', data['miss'])
        self.assertIn('Add “Pet care” as a custom subscription', data['miss'])
        self.assertEqual(data['name'], 'Pet care')

    def test_read_only_opens_no_picker(self):
        data = sb("""
run("S.detail = 'ro'; render()"); planning(); go('sub-add');
console.log(JSON.stringify({open: !!q('[role="dialog"]')}));
""")
        self.assertFalse(data['open'])


class FoundTests(unittest.TestCase):
    def test_found_charges_start_unchosen_and_the_dock_names_the_count(self):
        data = sb("""
planning(); click('more'); click('sub-add'); click('ss-found');
const rows = qa('[role="dialog"] .ss-main').map((x) => [x.dataset.action, x.getAttribute('aria-checked')]), text = dialog();
const off = [q('#ss-add-go').textContent, q('#ss-add-go').getAttribute('aria-disabled')];
click('ss-add-go'); const still = !!q('[role="dialog"] .ss-main') && money().n === 5;
click('ss-toggle:utilities'); click('ss-toggle:bus-pass');
const on = [q('#ss-add-go').textContent, q('#ss-add-go').getAttribute('aria-disabled')];
click('ss-toggle:bus-pass'); const one = q('#ss-add-go').textContent;
console.log(JSON.stringify({rows, text, off, still, on, one}));
""")
        self.assertEqual(data['rows'], [['ss-toggle:utilities', 'false'], ['ss-toggle:bank-fees', 'false'], ['ss-toggle:bus-pass', 'false']])
        self.assertIn('€46.20 to €50.50', data['text'], 'a variable price shows its observed range')
        self.assertIn('seen 19 Jul, 19 Aug, 19 Sep', data['text'])
        self.assertEqual(data['off'], ['Add subscriptions', 'true'])
        self.assertTrue(data['still'])
        self.assertEqual(data['on'], ['Add 2 subscriptions', None])
        self.assertEqual(data['one'], 'Add 1 subscription')

    def test_adding_writes_once_and_undo_restores_the_list(self):
        data = sb("""
planning(); click('more'); click('sub-add'); click('ss-found');
click('ss-toggle:utilities'); click('ss-toggle:bus-pass'); click('ss-add-go');
const after = {open: !!q('[role="dialog"]'), notice: q('.notice')?.textContent || '', money: money(), util: sub('Utilities'), bus: sub('Bus pass')};
click('more'); click('sub-add'); click('ss-found'); const left = qa('[role="dialog"] .ss-main').map((x) => x.dataset.action); click('close');
click('sub-undo'); const undone = {money: money(), util: sub('Utilities')};
console.log(JSON.stringify({after, left, undone}));
""")
        a = data['after']
        self.assertFalse(a['open'])
        self.assertIn('Added 2 subscriptions', a['notice'])
        self.assertAlmostEqual(a['money']['m'], 143.37, places=2)  # 62.87 + 50.50 + 30.00
        self.assertEqual(a['money']['n'], 7)
        u = a['util']
        self.assertEqual([u['varies'], u['low'], u['high'], u['terms'][0]['minor'], u['terms'][0]['anchor'], u['started'], u['cat']], [True, 4620, 5050, 5050, '2026-10-10', '2026-07-10', 'housing'])
        self.assertEqual([a['bus']['varies'], a['bus']['terms'][0]['minor'], a['bus']['terms'][0]['anchor']], [False, 3000, '2026-10-19'])
        self.assertEqual(data['left'], ['ss-toggle:bank-fees'])
        self.assertAlmostEqual(data['undone']['money']['m'], 62.87, places=2)
        self.assertIsNone(data['undone']['util'])

    def test_a_dismissed_pattern_leaves_the_review_until_it_is_reviewed_again(self):
        data = sb("""
planning(); click('more'); click('sub-add'); click('ss-found');
click('ss-toggle:bank-fees'); click('ss-dismiss:bank-fees');
const left = qa('[role="dialog"] .ss-main').map((x) => x.dataset.action), again = q('[data-action="ss-restore"]').textContent, label = q('#ss-add-go').textContent;
click('ss-restore'); const back = qa('[role="dialog"] .ss-main').map((x) => x.dataset.action);
console.log(JSON.stringify({left, again, label, back}));
""")
        self.assertEqual(data['left'], ['ss-toggle:utilities', 'ss-toggle:bus-pass'])
        self.assertIn('Review dismissed charges', data['again'])
        self.assertIn('1', data['again'])
        self.assertEqual(data['label'], 'Add subscriptions', 'a dismissed charge is no longer chosen')
        self.assertEqual(len(data['back']), 3)

    def test_another_space_has_no_candidates(self):
        data = sb("""
page.run("stSetSpaces('persisted'); render()"); /* the test uses the persisted-space fixture (review scenario) */
click('st-open'); click('st-switch:home'); planning(); click('more'); click('sub-add'); const cell = q('[data-action="ss-found"]').textContent;
click('ss-found'); const text = dialog();
console.log(JSON.stringify({cell, text, dock: !!q('#ss-add-go')}))
""")
        self.assertIn('Nothing new found', data['cell'])
        self.assertIn('No repeating charges found.', data['text'])
        self.assertFalse(data['dock'])


class CostTests(unittest.TestCase):
    def test_the_cost_page_plans_twelve_months_from_the_terms(self):
        data = sb("""
planning(); const cell = q('[data-action="sub-costs"]').textContent; click('sub-costs');
const text = screenText(), cols = qa('.sc-chart .rd-lbl').map((x) => x.getAttribute('aria-label')), ticks = qa('.sc-chart .rd-tick').map((x) => x.textContent), curve = q('.sc-chart .rd-edge').getAttribute('d').includes('C');
const rows = qa('[aria-label="By subscription"] .row-main').map((x) => [x.dataset.title, x.dataset.value]);
click('sc-pick:2026-10'); const readout = q('#sc-readout').textContent, pressed = qa('.sc-chart .rd-lbl[aria-pressed="true"]').length, dot = qa('.sc-chart .rd-dot.on').length;
const charges = qa('[aria-label="Charges in October"] .row-main').map((x) => [x.dataset.title, x.dataset.description, x.dataset.value]);
click('sc-pick:2026-10'); const cleared = !q('[aria-label="Charges in October"]') && !q('.sc-chart .rd.has-sel'), rest = q('#sc-readout').textContent;
click('sc-view:sub'); const spokes = qa('.sc-chart .rd-lbl').map((x) => x.getAttribute('aria-label')), straight = !q('.sc-chart .rd-edge').getAttribute('d').includes('C'), subRead = q('.sc-readout').textContent;
click('sc-sub:music-streaming'); const subCard = q('#sc-readout').textContent; click('sc-view:month'); const back = qa('.sc-chart .rd-lbl').length, noCard = !q('.sc-chart .rd.has-sel');
console.log(JSON.stringify({cell, text, cols, ticks, curve, rows, readout, rest, pressed, dot, charges, cleared, spokes, straight, subRead, subCard, back, noCard}));
""")
        self.assertNotIn('€', data['cell'])  # the block header states the 12-month total once (taste audit 2026-10-12, MA-5)
        # 787.44 = 754.44 at the current prices + 11 x 3.00 after the video price rise on 22 Nov
        self.assertIn('€787.44', data['text'])
        self.assertIn('October 2026 to September 2027', data['text'])
        self.assertIn('€65.62', data['text'])  # average a month: 787.44 / 12
        self.assertEqual(len(data['cols']), 12)
        self.assertEqual(data['cols'][0], 'October 2026, planned €62.87, 5 charges')
        self.assertEqual(data['cols'][11], 'September 2027, planned €65.87, 5 charges')
        # independent: 24.90, 12.99, 12.00, 9.99 and 2.99 a month, twelve times each
        self.assertEqual(data['rows'], [['Internet', '€298.80'], ['Video streaming', '€188.88'], ['Mobile plan', '€144.00'], ['Music streaming', '€119.88'], ['Cloud storage', '€35.88']])
        self.assertEqual(data['ticks'], ['€30', '€60', '€90'])  # three round rings above the largest month
        self.assertTrue(data['curve'])
        self.assertEqual(data['rest'], 'Average a month€65.62Next 12 months11 months share the largest amount: €65.87')  # equal months have no single largest one (audit PC-14)
        self.assertEqual(data['readout'], 'Planned amount€62.87October 2026 · 5 chargesLargest charge: Internet, €24.90')
        self.assertEqual(data['pressed'], 1)
        self.assertEqual(data['dot'], 1)
        self.assertEqual([x.split(',')[0] for x in data['spokes']], ['Internet', 'Video streaming', 'Mobile plan', 'Music streaming', 'Cloud storage'])
        self.assertEqual(data['spokes'][0], 'Internet, planned €298.80 in 12 months, 12 charges')
        self.assertTrue(data['straight'])
        self.assertEqual(data['subRead'], 'Largest€298.80Internet · 12 charges38% of the 12-month total37.95% of the 12-month total')  # 298.80 / 787.44; the hidden text keeps the exact share (taste audit 2026-10-12, OQ-2)
        self.assertEqual(data['subCard'], 'Planned amount€119.88Music streaming · 12 charges15% of the 12-month total15.22% of the 12-month total')
        self.assertEqual(data['back'], 12)
        self.assertTrue(data['noCard'])
        self.assertEqual([c[0] for c in data['charges']], ['Internet', 'Mobile plan', 'Cloud storage', 'Video streaming', 'Music streaming'])
        self.assertEqual(data['charges'][0][1], 'Fri 2 Oct')
        self.assertTrue(data['cleared'])

    def test_a_yearly_charge_and_a_new_category_change_the_plan(self):
        data = sb("""
addSub({name: 'Software suite', amount: '99', next: '2026-11-15', extra: () => { click('sub-repeat'); click('sub-repeat-set:yearly'); click('sub-repeat-done'); click('sub-cat'); click('sub-cat-set:health'); }});
planning(); click('sub-costs');
const text = screenText(), read = q('.sc-readout').textContent, nov = q('[data-action="sc-pick:2026-11"]').getAttribute('aria-label'), cats = qa('[aria-label="By category"] .cell').map((x) => x.textContent);
console.log(JSON.stringify({text, read, nov, cats}));
""")
        self.assertIn('€886.44', data['text'])  # 787.44 + 99.00
        self.assertIn('Largest in November: €164.87', data['text'])  # 65.87 + 99.00
        self.assertEqual(data['nov'], 'November 2026, planned €164.87, 6 charges')
        self.assertEqual(data['read'], 'Average a month€73.87Next 12 monthsLargest in November: €164.87')  # 886.44 / 12
        self.assertEqual(len(data['cats']), 2)
        self.assertIn('€787.44 · 89%', data['cats'][0])

    def test_hidden_amounts_keep_names_and_drop_values_and_the_chart(self):
        data = sb("""
planning(); click('sub-costs'); run('hiddenAmounts = true; render()');
console.log(JSON.stringify({text: screenText(), chart: !!q('.sc-chart'), tracks: qa('.page .shr').length}));
""")
        self.assertNotRegex(data['text'], r'€\d')
        self.assertFalse(data['chart'])
        self.assertEqual(data['tracks'], 0)
        self.assertIn('Internet', data['text'])

    def test_the_list_sheet_links_the_cost_page_and_searches_by_name(self):
        data = sb("""
planning(); click('section:Subscriptions'); const link = !!q('#scroll [data-action="sub-costs"]');  /* the list is a pushed page (owner decision 2026-10-12) */
type('sub-list-q', 'stream'); const hits = qa('#sub-list-res .row-main').map((x) => x.dataset.title);
type('sub-list-q', 'zzz'); const miss = q('#sub-list-res').textContent;
console.log(JSON.stringify({link, hits, miss}));
""")
        self.assertTrue(data['link'])
        self.assertEqual(sorted(data['hits']), ['Music streaming', 'Video streaming'])
        self.assertIn('No subscription matches.', data['miss'])

    def test_the_subscription_page_shows_its_details(self):
        data = sb("""
openPage('Internet'); const details = q('[aria-label="Details"]').textContent;
console.log(JSON.stringify({details}));
""")
        for part in ('Category', 'Subscriptions', 'Account', 'Everyday', 'Remind me', 'Next 12 months', '€298.80'):
            self.assertIn(part, data['details'])


class CopyTests(unittest.TestCase):
    def test_the_new_views_are_russian_in_russian(self):
        data = sb("""
planning(); click('more'); click('sub-add'); const picker = dialog(); click('ss-found'); const found = dialog(); click('close');
planning(); click('sub-costs'); click('sc-pick:2026-12'); const costs = screenText() + qa('.sc-chart .rd-lbl').map((x) => x.getAttribute('aria-label')).join(' ');
click('sc-view:sub'); click('sc-sub:internet'); const bySub = screenText() + qa('.sc-chart .rd-lbl').map((x) => x.getAttribute('aria-label')).join(' ');
console.log(JSON.stringify({picker, found, costs, bySub}));
""", lang='ru')
        self.assertEqual(no_english(data['picker'], ('Internet', 'Music', 'streaming', 'Video', 'Cloud', 'storage', 'Mobile', 'plan')), [])
        self.assertEqual(no_english(data['found'], ('Utilities', 'Bank', 'fees', 'pass')), [])
        self.assertEqual(no_english(data['costs'], ('Internet', 'Music', 'streaming', 'Video', 'Cloud', 'storage', 'Mobile', 'plan')), [])
        self.assertEqual(no_english(data['bySub'], ('Internet', 'Music', 'streaming', 'Video', 'Cloud', 'storage', 'Mobile', 'plan')), [])
        self.assertIn('По подпискам', data['bySub'])
        self.assertIn('Плановая сумма', data['costs'])

    def test_the_lane_keeps_its_markers_and_draws_no_gradient(self):
        source = MOCKUP.read_text(encoding='utf-8')
        self.assertNotRegex(lane_block(source, 'sub-setup') + lane_block(source, 'sub-setup', 'CSS'), r'gradient')


if __name__ == '__main__':
    unittest.main()
