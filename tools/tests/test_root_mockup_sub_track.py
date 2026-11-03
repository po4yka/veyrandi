"""Subscription tracking in root-screens.html: the review page (decisions and charges of the next 60 days, the check against records, the usage check, overlaps, and the paying accounts), the price history, and the type of a subscription. Template and event checks only."""
import unittest

from test_root_mockup_p1 import SUB_HELPERS, browser, lane_block, no_english, MOCKUP


def sb(script, lang='en'):
    return browser(SUB_HELPERS + script, lang)


SEC = """const sec = (label) => q('[aria-label="' + label + '"]')?.textContent || '';
const review = () => { planning(); click('sub-review'); };
"""


class ReviewTests(unittest.TestCase):
    def test_planning_links_the_review_and_it_lists_the_next_60_days(self):
        data = sb(SEC + """
planning(); const cell = sec('Subscription review'); review();
const rise = qa('[aria-label="Needs a decision"] .row-main').find((x) => x.dataset.description.includes('price rises'));
const out = {cell, text: screenText(), decide: sec('Needs a decision'), rise: [rise.querySelector('.s [aria-hidden="true"]').textContent, rise.dataset.description], charges: qa('[aria-label="Charges in the next 60 days"] .row-main').map((x) => [x.dataset.title, x.dataset.description, x.dataset.value]), paid: sec('Paid from')};
console.log(JSON.stringify(out));
""")
        self.assertIn('7 to review', data['cell'])  # 2 decisions, 3 payments not found, 2 usage questions
        self.assertIn('€128.74', data['text'])
        self.assertIn('24 Sep to 22 Nov', data['text'])
        self.assertIn('10 charges', data['text'])
        # taste audit 2026-10-12 (OQ-2): the line shows a whole percent and the accessible description keeps the exact value (DESIGN.md section 4)
        self.assertEqual(data['rise'], ['23%', 'The price rises from €12.99 to €15.99, 23.09% more.'])
        self.assertIn('The price rises from €12.99 to €15.99, 23%', data['decide'])
        self.assertIn('Decide by 21 Nov', data['decide'])
        self.assertIn('Credit card expires on 31 Oct. Give the service the new card details.Decide by 31 Oct', data['decide'])
        self.assertEqual(len(data['charges']), 10)
        self.assertEqual(data['charges'][0], ['Music streaming', 'Mon 28 Sep', '€9.99'])
        self.assertEqual(data['charges'][-1], ['Video streaming', 'Sun 22 Nov', '€15.99'])  # the new price applies from 22 Nov
        self.assertIn('Everyday4 subscriptions€49.88 a month', data['paid'])
        self.assertIn('Credit card1 subscription · expires 31 Oct€12.99 a month', data['paid'])

    def test_a_trial_and_a_yearly_renewal_need_a_decision(self):
        data = sb(SEC + """
addSub({name: 'Trial box', amount: '10', next: '2026-10-02', extra: () => { click('sub-trial-toggle'); fillSub({'sub-trial-end': '2026-10-01', 'sub-first': '2026-10-02'}); }});
addSub({name: 'Software suite', amount: '99', next: '2026-11-15', extra: () => { click('sub-repeat'); click('sub-repeat-set:yearly'); click('sub-repeat-done'); }});
review(); const rows = qa('[aria-label="Needs a decision"] .row-main').map((x) => [x.dataset.title, x.dataset.description, x.dataset.value]);
console.log(JSON.stringify({rows}));
""")
        self.assertEqual([r[0] for r in data['rows']], ['Trial box', 'Video streaming', 'Software suite', 'Video streaming'])  # by the decide-by date: the card on 31 Oct, the price change on 21 Nov
        self.assertIn('The first charge is €10.00', data['rows'][0][1])
        self.assertEqual(data['rows'][2][1], 'Renews for €99.00. Cancel before then to stop it.')
        self.assertEqual(data['rows'][2][2], 'Decide by 14 Nov')

    def test_the_check_matches_payments_by_payee_and_date(self):
        data = sb(SEC + """
review(); const normal = qa('[aria-label="Checked against records"] .row-main').map((x) => [x.dataset.title, x.dataset.description]);
run("selectReviewScenario('sub-issues')"); review(); const issues = qa('[aria-label="Checked against records"] .row-main').map((x) => [x.dataset.title, x.dataset.description]), head = sec('Checked against records');
console.log(JSON.stringify({normal, issues, head}));
""")
        self.assertEqual(data['normal'], [['Internet', 'Planned 2 Sep · No matching record found'], ['Mobile plan', 'Planned 7 Sep · No matching record found'],
                                          ['Cloud storage', 'Planned 12 Sep · No matching record found'], ['Video streaming', 'Planned 22 Sep · Matching record found']])
        self.assertEqual(data['issues'], [['Internet', 'Planned 2 Sep · Possible match €27.90, €3.00 more than planned'], ['Mobile plan', 'Planned 7 Sep · Matching record found'],
                                          ['Cloud storage', 'Planned 12 Sep · No matching record found'], ['Video streaming', 'Planned 22 Sep · 2 possible records: 22 Sep, 23 Sep']])
        self.assertIn('3 to check', data['head'])
        self.assertNotIn('within 3 days of the plan', data['head'])

    def test_the_usage_answer_moves_a_subscription_to_could_save_with_undo(self):
        data = sb(SEC + """
review(); const before = sec('Still using these?'); click('sw-use-no:video-streaming');
const save = sec('Could save'), saveActs = qa('[aria-label="Could save"] [data-action]').map((x) => x.dataset.action), after = sec('Still using these?'), focus = focused();
click('sub-undo'); const undone = !q('[aria-label="Could save"]');
click('sw-use-yes:music-streaming'); const left = sec('Still using these?');
console.log(JSON.stringify({before, save, acts: saveActs, after, focus, undone, left, use: sub('Music streaming').usage}));
""")
        self.assertIn('Music streaming', data['before'])
        self.assertIn('Video streaming', data['before'])
        self.assertIn('€188.88 next 12 months', data['save'])
        self.assertIn('Could save€188.88 next 12 months', data['save'])
        self.assertNotIn('Cancel what you do not use', data['save'])
        self.assertIn('sub-pause:video-streaming', data['acts'])
        self.assertIn('sub-cancel:video-streaming', data['acts'])
        self.assertNotIn('Video streaming', data['after'])
        self.assertEqual(data['focus'], 'sw-use-yes:music-streaming')
        self.assertTrue(data['undone'])
        self.assertNotIn('Music streaming', data['left'])
        self.assertEqual(data['use'], {'answer': 'yes', 'at': '2026-09-24'})

    def test_the_type_is_stored_from_the_seed_the_service_or_other(self):
        data = sb(SEC + """
planning(); click('more'); click('sub-add'); click('ss-pick:software'); fillSub({'sub-amount': '99', 'sub-next': '2026-11-15'}); click('sub-save');
addSub({name: 'Cinema club', amount: '9.99', next: '2026-10-02'});
console.log(JSON.stringify({seed: sub('Internet').kind, service: sub('Software suite').kind, custom: sub('Cinema club').kind}));
""")
        self.assertEqual(data, {'seed': 'internet', 'service': 'software', 'custom': 'other'})

    def test_a_type_change_shows_an_overlap(self):
        data = sb(SEC + """
review(); const none = !q('[aria-label="Overlaps"]');
openPage('Music streaming'); const details = sec('Details'); click('sw-type:music-streaming'); const radios = qa('[role="dialog"] [role="radio"]').length;
click('sw-type-set:music-streaming:video'); const focus = focused(); review();
console.log(JSON.stringify({none, type: details, radios, focus, over: sec('Overlaps'), kind: sub('Music streaming').kind}));
""")
        self.assertTrue(data['none'])
        self.assertIn('TypeMusic', data['type'])
        self.assertEqual(data['radios'], 12)
        self.assertEqual(data['focus'], 'sw-type:music-streaming')
        self.assertEqual(data['kind'], 'video')
        self.assertIn('2 subscriptions of type video', data['over'])
        self.assertIn('Music streaming€9.99 a month', data['over'])

    def test_another_currency_shows_its_converted_amount_or_no_rate(self):
        data = sb(SEC + """
openAdd(); fillSub({'sub-name': 'Lari plan', 'sub-amount': '30', 'sub-next': '2026-10-02'}); click('sub-cur'); click('sub-cur-set:GEL'); click('sub-save');
review(); const ok = sec('Paid from'); run("selectReviewScenario('missing-rate')");
openAdd(); fillSub({'sub-name': 'Lari plan', 'sub-amount': '30', 'sub-next': '2026-10-02'}); click('sub-cur'); click('sub-cur-set:GEL'); click('sub-save');
review(); const off = sec('Paid from');
console.log(JSON.stringify({ok, off}));
""")
        self.assertIn('In another currency', data['ok'])
        self.assertRegex(data['ok'], r'Lari plan.*about €\d+\.\d\d a month')
        self.assertIn('No current rate', data['off'])
        self.assertIn('1 without a current rate', data['off'])

    def test_hidden_amounts_keep_names_and_drop_values(self):
        data = sb(SEC + """
run("selectReviewScenario('sub-issues')"); run('hiddenAmounts = true'); review();
console.log(JSON.stringify({text: screenText()}));
""")
        self.assertNotRegex(data['text'], r'€\d')
        self.assertIn('The price changes.', data['text'])
        self.assertIn('Candidate amount differs', data['text'])
        self.assertIn('Credit card expires on 31 Oct.', data['text'])  # a date and an account name are not amounts
        self.assertIn('Video streaming', data['text'])


class PageTests(unittest.TestCase):
    def test_the_price_change_shows_in_the_row_coming_up_and_the_terms(self):
        data = sb(SEC + """
planning(); const row = q('[data-action="subscription:Video streaming"]').dataset.description;
openPage('Video streaming'); const coming = sec('Coming up'), terms = sec('Terms'), chart = q('.sw-price'), plan = qa('.sw-price .sw-line').length;
openPage('Internet'); const plain = !q('.sw-price') && !sec('Coming up').includes('Price changes');
console.log(JSON.stringify({row, coming, terms, label: chart.getAttribute('aria-label'), plan, plain}));
""")
        self.assertIn('price changes 22 Nov (+23.09%)', data['row'])  # the accessible description keeps the exact value; the line shows +23% (taste audit 2026-10-12, OQ-2)
        self.assertIn('Price changes€12.99 → €15.99Sun 22 Nov', data['coming'])
        self.assertIn('From 22 Nov · €15.99 monthly', data['terms'])
        self.assertIn('€15.99 monthly', data['label'])
        self.assertEqual(data['plan'], 2)  # recorded part and dashed planned part
        self.assertTrue(data['plain'])

    def test_the_page_asks_about_usage_and_hides_the_question_after_an_answer(self):
        data = sb(SEC + """
openPage('Video streaming'); const question = sec('Still using this?'); click('sw-use-yes:video-streaming'); const gone = !q('[aria-label="Still using this?"]');
openPage('Internet'); const quiet = !q('[aria-label="Still using this?"]');
console.log(JSON.stringify({ask: question, gone, quiet}));
""")
        self.assertIn('Yes, I use it', data['ask'])
        self.assertTrue(data['gone'])
        self.assertTrue(data['quiet'])  # confirmed in July, within 90 days


class CopyTests(unittest.TestCase):
    def test_the_review_is_russian_in_russian(self):
        data = sb(SEC + """
run("selectReviewScenario('sub-issues')"); review(); const text = screenText(); openPage('Video streaming'); const subPage = screenText();
console.log(JSON.stringify({text, page: subPage}));
""", lang='ru')
        names = ('Internet', 'Music', 'streaming', 'Video', 'Cloud', 'storage', 'Mobile', 'plan', 'Everyday', 'Credit', 'card')  # names a person gave
        self.assertEqual(no_english(data['text'], names), [])
        self.assertEqual(no_english(data['page'], names), [])
        self.assertIn('Проверка подписок', data['text'])

    def test_the_lane_keeps_its_markers_and_draws_no_gradient(self):
        source = MOCKUP.read_text(encoding='utf-8')
        self.assertNotRegex(lane_block(source, 'sub-track') + lane_block(source, 'sub-track', 'CSS'), r'gradient|[–—]')


if __name__ == '__main__':
    unittest.main()
