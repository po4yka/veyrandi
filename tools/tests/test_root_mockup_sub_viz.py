"""Subscription cost views in root-screens.html: the renewal calendar, the charge stream, the months by type, the comparison with the last 12 months, the share of the month, the month or year amounts, and the what-if savings. Template and event checks only."""
import unittest

from test_root_mockup_p1 import SUB_HELPERS, browser, lane_block, no_english, MOCKUP


def sb(script, lang='en'):
    return browser(SUB_HELPERS + SEC + script, lang)


SEC = """const sec = (label) => q('[aria-label="' + label + '"]')?.textContent || '';
const costs = () => { planning(); click('sub-costs'); };
"""


class ViewTests(unittest.TestCase):
    def test_the_renewal_calendar_has_twelve_tiles_and_selects_a_month(self):
        data = sb("""
costs(); const tiles = qa('.sv-tile').map((x) => x.getAttribute('aria-label')), dots = qa('[data-action="sv-month:2026-11"] .d i').length, big = qa('[data-action="sv-month:2026-11"] .d i.lg').length;
click('sv-month:2026-11'); const sel = !!q('[aria-label="Charges in November"]'), pressed = q('[data-action="sv-month:2026-11"]').getAttribute('aria-pressed'), focus = focused();
console.log(JSON.stringify({tiles, dots, big, sel, pressed, focus}));
""")
        self.assertEqual(len(data['tiles']), 12)
        self.assertEqual(data['tiles'][1], 'November 2026, planned €65.87, 5 charges')
        self.assertEqual(data['dots'], 5)
        self.assertEqual(data['big'], 1)  # Internet, €24.90
        self.assertTrue(data['sel'])
        self.assertEqual(data['pressed'], 'true')
        self.assertEqual(data['focus'], 'sv-month:2026-11')

    def test_the_stream_has_a_row_per_subscription_and_marks_the_price_change(self):
        data = sb("""
costs(); const rows = qa('.sv-row').map((x) => x.getAttribute('aria-label')), change = qa('.sv-chg').length, ticks = qa('.sv-tick').length;
console.log(JSON.stringify({rows, change, ticks}));
""")
        self.assertEqual(data['rows'][0], 'Internet: 12 charges, 2 Oct to 2 Sep')
        self.assertEqual(len(data['rows']), 5)
        self.assertEqual(data['change'], 1)  # Video streaming from 22 Nov
        self.assertEqual(data['ticks'], 60)

    def test_months_by_type_and_the_rows_as_legend(self):
        data = sb("""
costs(); const legend = sec('By type'), label = q('.sv-stack').getAttribute('aria-label'), segs = qa('.sv-seg').length;
console.log(JSON.stringify({legend, label, segs}));
""")
        self.assertIn('Internet€298.80 · 38%', data['legend'])
        self.assertIn('Video€188.88 · 24%', data['legend'])
        self.assertTrue(data['label'].startswith('Planned cost by month and type.'))
        self.assertEqual(data['segs'], 60)

    def test_the_comparison_uses_the_history_and_the_plan(self):
        data = sb("""
costs(); const text = sec('Compared with the last 12 months'), past = !!q('.sv-past'), next = !!q('.sv-next');
console.log(JSON.stringify({text, past, next}));
""")
        # history 630.62 to August + 43.47 recorded in September = 674.09; plan 787.44
        self.assertIn('€113.35 more than the last 12 months, 17%', data['text'])
        self.assertIn('Last 12 months, recorded so far: €674.09', data['text'])
        self.assertNotIn('September 2026 counts the payments', data['text'], 'the partial month is a state on the legend row')
        self.assertIn('Next 12 months, planned: €787.44', data['text'])
        self.assertTrue(data['past'] and data['next'])

    def test_the_share_of_the_month(self):
        data = sb("""
costs(); console.log(JSON.stringify({text: sec('Share of the month')}));
""")
        self.assertIn('Of September 2026 spending€65.62 of €1,378.225%', data['text'])
        self.assertIn('Of September 2026 income€65.62 of €3,410.002%', data['text'])

    def test_the_month_or_year_switch_changes_the_rows(self):
        data = sb("""
costs(); const year = qa('[aria-label="By subscription"] .row-main').map((x) => x.dataset.value);
click('sv-per:month'); const month = qa('[aria-label="By subscription"] .row-main').map((x) => x.dataset.value), focus = focused();
console.log(JSON.stringify({year, month, focus}));
""")
        self.assertEqual(data['year'][:2], ['€298.80', '€188.88'])
        self.assertEqual(data['month'][:2], ['€24.90', '€15.74'])  # 188.88 / 12, half-even
        self.assertEqual(data['focus'], 'sv-per:month')

    def test_the_what_if_saves_nothing(self):
        data = sb("""
costs(); const before = sec('What if'); click('sv-what:internet'); click('sv-what:music-streaming');
const after = sec('What if'), store = sub('Internet').pause, switches = qa('[aria-label="What if"] [role="switch"][aria-checked="true"]').length, total = sec('Subscription costs');
click('sv-what:internet'); const one = sec('What if');
console.log(JSON.stringify({before, after, store, switches, one}));
""")
        self.assertNotIn('Turn on a subscription', data['before'])
        self.assertIn('Save €418.68 in 12 months, about €34.89 a month', data['after'])  # 298.80 + 119.88
        self.assertIn('What if€368.76', data['after'])
        self.assertIsNone(data['store'])
        self.assertEqual(data['switches'], 2)
        self.assertIn('Save €119.88', data['one'])

    def test_hidden_amounts_drop_the_views(self):
        data = sb("""
costs(); run('hiddenAmounts = true; render()'); console.log(JSON.stringify({text: screenText(), views: qa('.sv-card').length, seg: !!q('.sv-per')}));
""")
        self.assertNotRegex(data['text'], r'€\d')
        self.assertEqual(data['views'], 0)
        self.assertFalse(data['seg'])


class CopyTests(unittest.TestCase):
    def test_the_views_are_russian_in_russian(self):
        data = sb("""
costs(); click('sv-what:internet'); const text = screenText() + qa('.sv-tile, .sv-row').map((x) => x.getAttribute('aria-label')).join(' ');
console.log(JSON.stringify({text}));
""", lang='ru')
        text = data['text']
        for name in ('Internet', 'Music streaming', 'Video streaming', 'Cloud storage', 'Mobile plan'):  # names a person gave
            text = text.replace(name, ' ')
        self.assertEqual(no_english(text), [])

    def test_the_lane_draws_no_gradient_or_dash(self):
        source = MOCKUP.read_text(encoding='utf-8')
        self.assertNotRegex(lane_block(source, 'sub-viz') + lane_block(source, 'sub-viz', 'CSS'), r'gradient|[\u2013\u2014]')


if __name__ == '__main__':
    unittest.main()
