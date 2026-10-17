"""The data envelope at the top of the Review request sheet (redesign-review-request-envelope, audit AV-11)."""
import unittest

from test_root_mockup_p1 import AI_PRE, browser

OPEN = "aiGo('openai'); aiAsk(SPEND);"
GRAB = """const env = () => { const e = q('[role="dialog"] .ait-env'); if (!e) return null;
  const col = (n) => [...e.querySelector('.ait-ledger').children][n]; const items = (n) => [...col(n).querySelectorAll('li')].map((li) => li.textContent.replace(/\\s+/g, ' ').trim());
  const fill = e.querySelector('.ftrk i');
  return {sentence: e.querySelector('p').textContent.replace(/\\s+/g, ' ').trim(), heads: [...e.querySelectorAll('.ait-ledger h3')].map((h) => h.textContent), sent: items(0), kept: items(1), fill: fill ? fill.getAttribute('style') : null, label: e.querySelector('.ftrk')?.getAttribute('aria-label'), before: q('[role="dialog"]').innerHTML.indexOf('ait-env') < q('[role="dialog"]').innerHTML.indexOf('Where it goes')}; };"""


class ReviewEnvelopeTests(unittest.TestCase):
    def test_the_review_opens_with_the_envelope(self):
        data = browser(AI_PRE + OPEN + GRAB + """
const shown = env();
run('hiddenAmounts = true; render()');
const hidden = env();
console.log(JSON.stringify({sheet: run('UI.sheet && UI.sheet.key'), shown, hidden}));
""")
        self.assertEqual(data['sheet'], 'ait:review')
        e = data['shown']
        self.assertEqual(e['sentence'], '23 records with their amounts, dates, and categories go to OpenAI. Everything else stays on this iPhone.')
        self.assertEqual(e['heads'], ['Sent', 'Not sent'])
        self.assertTrue(e['before'], 'the envelope sits before the first detail group')
        self.assertIn('Category totals for the period', e['sent'])
        self.assertIn('Your question', e['sent'])
        self.assertTrue(any(s.startswith('23 records') for s in e['sent']))
        self.assertIn('Notes on records · 1', e['kept'])
        self.assertIn('Location · 13', e['kept'])
        self.assertIn('Account numbers and the recovery kit', e['kept'])
        self.assertGreaterEqual(len(e['kept']), 11)
        share = len(e['sent']) / (len(e['sent']) + len(e['kept']))
        self.assertIn('width:%.1f%%' % (share * 100), e['fill'])
        self.assertEqual(e['label'], '%d of %d kinds of data are sent' % (len(e['sent']), len(e['sent']) + len(e['kept'])))
        self.assertEqual(data['hidden']['kept'], e['kept'], 'hidden mode keeps names and counts')
        self.assertIn('23 records', data['hidden']['sentence'])

    def test_russian(self):
        data = browser(AI_PRE + OPEN + GRAB + "console.log(JSON.stringify(env()));", lang='ru')
        self.assertIn('остаётся на этом iPhone', data['sentence'])
        self.assertEqual(data['heads'], ['Что отправляется', 'Что не отправляется'])
