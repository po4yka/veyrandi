"""The Review drafts summary is a sentence, and the From quote takes the tint (sentence-review-drafts-summary, audit AV-21)."""
import re
import unittest

from test_root_mockup_records import AI_DEVICE, MOCKUP, browser

OPEN_TEXT = "click('add'); click('rec-method:text');"
SUMMARY = "const flat = (s) => s.replace(/\\s+/g, ' ').trim(); const summary = () => ({text: flat(q('#rec-sum').textContent), chips: qa('#rec-sum .chip').map((c) => flat(c.textContent)), figures: qa('#rec-sum .v').map((v) => flat(v.textContent)), klass: q('#rec-sum').getAttribute('class')});"


def review(text, after='', lang='en', before=''):
    """Types the text on the Text card, analyzes it, and returns the summary and the cards."""
    script = AI_DEVICE + before + OPEN_TEXT + SUMMARY + f"""
type('rec-text', {text!r}); run('REC.sync = true'); click('rec-analyze');
{after}
console.log(JSON.stringify({{summary: summary(), selected: flat(q('#rec-selected').textContent), legend: flat(q('.rec-legend').textContent)}}));
"""
    return browser(script, lang=lang)


class ReviewSummarySentenceTests(unittest.TestCase):
    def test_two_expenses_in_one_category_read_as_a_sentence_with_one_chip(self):
        data = review('coffee 4.50, lunch 12')
        self.assertEqual(data['summary']['text'], 'Two expenses: coffee €4.50 and lunch €12.00, both Eating out.')
        self.assertEqual(data['summary']['chips'], ['Eating out'])
        self.assertEqual(data['summary']['figures'], ['€4.50', '€12.00'])
        self.assertIn('sent', data['summary']['klass'].split())
        self.assertNotIn('Found', data['summary']['text'])

    def test_the_legend_and_the_selected_row_keep_their_place(self):
        data = review('coffee 4.50, lunch 12')
        self.assertEqual(data['legend'], 'A mark asks you to check a value. Nothing is saved until you choose Save selected.')
        self.assertEqual(data['selected'], 'Selected 2 of 2')

    def test_three_items_name_each_with_its_amount_and_share_a_chip_only_when_the_category_is_shared(self):
        data = review('coffee 4.50, lunch 12, dinner 20')
        self.assertEqual(data['summary']['text'], 'Three expenses: coffee €4.50, lunch €12.00, and dinner €20.00, all Eating out.')
        self.assertEqual(data['summary']['chips'], ['Eating out'])
        self.assertEqual(len(data['summary']['figures']), 3)

    def test_the_voice_sample_has_mixed_categories_and_names_no_chip(self):
        data = browser(AI_DEVICE + "run('REC.sync = false; REC.panel.mic = \"ok\"'); click('add'); click('rec-method:voice');" + SUMMARY + """
click('rec-voice-start'); run('recVoiceAdvance(99)'); run('REC.sync = true'); click('rec-analyze');
console.log(JSON.stringify({summary: summary()}));
""")
        self.assertEqual(data['summary']['text'], 'Three items: Coffee €4.00, lunch €12.00, and internet €30.00.')
        self.assertEqual(data['summary']['chips'], [])

    def test_more_than_three_items_state_the_count_two_names_and_the_rest(self):
        data = review('coffee 4.50, taxi 12, lunch 9, bread 3, salary 2400')
        self.assertEqual(data['summary']['text'], '5 items: coffee, taxi, and 3 more.')
        self.assertEqual(data['summary']['chips'], [])
        self.assertLessEqual(len(data['summary']['figures']), 3, 'DESIGN.md section 4: at most three amounts or counts')
        shared = review('coffee 4.50, taxi 12, lunch 9, bread 3, salary 2400',
                        after="run(\"REC.ai.cards.forEach((c) => { c.d.cat = 'eating'; c.d.kind = 'Expense'; })\"); run('recReviewRedraw()');")
        self.assertEqual(shared['summary']['text'], '5 items: coffee, taxi, and 3 more, all Eating out.')
        self.assertEqual(shared['summary']['chips'], ['Eating out'])

    def test_mixed_categories_name_no_chip(self):
        data = review('coffee 4.50, taxi 12')
        self.assertEqual(data['summary']['text'], 'Two expenses: coffee €4.50 and taxi €12.00.')
        self.assertEqual(data['summary']['chips'], [])

    def test_an_income_item_says_income_and_needs_no_category_chip(self):
        data = review('salary 2400')
        self.assertEqual(data['summary']['text'], 'One income: salary €2,400.00.')
        self.assertEqual(data['summary']['chips'], [])
        one = review('coffee 4.50')
        self.assertEqual(one['summary']['text'], 'One expense: coffee €4.50 in Eating out.')

    def test_a_card_that_needs_a_decision_is_counted_but_shows_no_amount(self):
        missing = review('coffee 4.50, dinner')
        self.assertEqual(missing['summary']['text'], 'Two expenses: coffee €4.50 and dinner, both Eating out.')
        self.assertEqual(missing['summary']['figures'], ['€4.50'])
        unchecked = review('coffee 4.50, lunch 12', after="click('rec-card-pick:0');")
        self.assertEqual(unchecked['summary']['text'], 'Two expenses: coffee and lunch €12.00, both Eating out.')
        self.assertEqual(unchecked['selected'], 'Selected 1 of 2')

    def test_a_span_that_was_not_understood_follows_as_a_second_sentence(self):
        data = review('coffee 4.50, call the bank, taxi 12')
        self.assertEqual(data['summary']['text'], 'Two expenses: coffee €4.50 and taxi €12.00. 1 not understood.')

    def test_removing_every_card_leaves_a_plain_sentence(self):
        data = review('coffee 4.50', after="click('rec-remove:0');")
        self.assertEqual(data['summary']['text'], 'No drafts left.')

    def test_hidden_mode_uses_the_figure_free_form(self):
        data = review('coffee 4.50, lunch 12', before="run('hiddenAmounts = true; render()');")
        self.assertEqual(data['summary']['text'], 'Two expenses: coffee and lunch, both Eating out.')
        self.assertEqual(data['summary']['figures'], [])
        self.assertNotRegex(data['summary']['text'], r'[\d•€]')

    def test_russian_sentence_uses_the_russian_nouns_and_the_category_name(self):
        data = review('coffee 4.50, lunch 12', lang='ru')
        self.assertEqual(data['summary']['text'], 'Два расхода: coffee 4,50 € и lunch 12,00 €, оба в Кафе и рестораны.')
        self.assertEqual(data['summary']['chips'], ['Кафе и рестораны'])
        three = review('coffee 4.50, lunch 12, dinner 20', lang='ru')
        self.assertEqual(three['summary']['text'], 'Три расхода: coffee 4,50 €, lunch 12,00 € и dinner 20,00 €, все в Кафе и рестораны.')
        income = review('salary 2400', lang='ru')
        self.assertEqual(income['summary']['text'], 'Один доход: salary 2 400,00 €.')
        many = review('coffee 4.50, taxi 12, lunch 9, bread 3, salary 2400', lang='ru')
        self.assertEqual(many['summary']['text'], '5 элементов: coffee, taxi и ещё 3.')
        unparsed = review('coffee 4.50, call the bank, taxi 12', lang='ru')
        self.assertEqual(unparsed['summary']['text'], 'Два расхода: coffee 4,50 € и taxi 12,00 €. Не распознано: 1.')


class ReviewFromQuoteTests(unittest.TestCase):
    def rule(self, selector):
        css = MOCKUP.read_text(encoding='utf-8')
        found = re.findall(re.escape(selector) + r'\{([^}]*)\}', css)
        return found

    def test_the_from_quote_highlight_uses_the_selected_ring_tint(self):
        rules = self.rule('.preview-sheet .rec-span')
        self.assertEqual(len(rules), 1)
        self.assertIn('background:color-mix(in srgb,var(--tint) 14%,transparent)', rules[0])
        self.assertIn('color:var(--label)', rules[0], 'text on the tint fill keeps the label color for the 4.5:1 floor')
        self.assertNotIn('var(--fill)', rules[0])

    def test_the_cards_have_no_stagger_and_no_reveal(self):
        css = MOCKUP.read_text(encoding='utf-8')
        for selector in ('.preview-sheet .rec-card', '.preview-sheet .rec-card.on', '.preview-sheet .rec-src', '.preview-sheet .rec-span'):
            for body in re.findall(re.escape(selector) + r'\{([^}]*)\}', css):
                self.assertNotRegex(body, r'animation|transition|animation-delay', selector)

    def test_the_quote_still_sits_under_each_text_card(self):
        data = browser(AI_DEVICE + OPEN_TEXT + SUMMARY + """
type('rec-text', 'coffee 4.50, lunch 12'); run('REC.sync = true'); click('rec-analyze');
console.log(JSON.stringify({quotes: qa('.rec-src').map((x) => flat(x.textContent)), marks: qa('.rec-src mark.rec-span').map((m) => m.textContent)}));
""")
        self.assertEqual(data['quotes'], ['From: \u201ccoffee 4.50\u201d', 'From: \u201clunch 12\u201d'])
        self.assertEqual(data['marks'], ['coffee 4.50', 'lunch 12'])


if __name__ == '__main__':
    unittest.main()
