"""Ask AI citations as chips with inline evidence (refine-ask-ai-citations, audit AV-07 and AV-08). Markup and events only; the harness does not check layout."""
import unittest

from test_root_mockup_p1 import EV_PRE, browser

CARD = "const card = () => q('.aians'); const cites = () => qa('.aians .aie-claim .aipill.cite'); const rows = (kind) => qa('.aians .aie-claim[data-claim=\"' + kind + '\"] .aie-cite-rows .row');"


class AiCitationTests(unittest.TestCase):
    def test_the_answer_card_has_no_share_strip_and_the_rank_evidence_leads_with_it(self):
        data = browser(EV_PRE + CARD + """
answer();
const card0 = {strips: qa('.aians .strip').length, caps: qa('.aians .strip-cap').length, text: cardText()};
click('aie-cite:rank'); click('aie-evidence:rank');
const rank = {strips: qa('[role="dialog"] .strip').length, html: q('[role="dialog"]').innerHTML, text: dialog()};
click('close');
click('aie-cite:total'); click('aie-evidence:total');
const total = {strips: qa('[role="dialog"] .strip').length, text: dialog()};
console.log(JSON.stringify({card0, rank: {strips: rank.strips, strip: rank.html.indexOf('class="strip"'), checked: rank.html.indexOf('Checked against your records'), row: rank.html.indexOf('class="row'), text: rank.text}, total}));
""")
        self.assertEqual((data['card0']['strips'], data['card0']['caps']), (0, 0), 'the card no longer repeats the Analytics strip')
        self.assertNotIn('Share of recorded expense', data['card0']['text'])
        self.assertEqual(data['rank']['strips'], 1)
        self.assertIn('Share of recorded expense', data['rank']['text'])
        self.assertIn('Housing', data['rank']['text'])
        self.assertGreaterEqual(data['rank']['strip'], 0)
        self.assertLess(data['rank']['strip'], data['rank']['checked'], 'the strip is at the top of the sheet')
        self.assertLess(data['rank']['strip'], data['rank']['row'], 'the strip sits above the source rows')
        self.assertEqual(data['total']['strips'], 0, 'only the category claim shows the strip')
        self.assertNotIn('Share of recorded expense', data['total']['text'])

    def test_each_citation_is_a_chip_with_its_number_its_tone_and_the_evidence_name(self):
        data = browser(EV_PRE + CARD + """
answer();
const out = cites().map((c) => ({cls: c.getAttribute('class'), action: c.dataset.action, label: c.getAttribute('aria-label'), expanded: c.getAttribute('aria-expanded'), html: c.innerHTML, text: c.textContent.trim()}));
console.log(JSON.stringify({out, claims: qa('.aie-claim .aitxt').map((x) => x.textContent)}));
""")
        self.assertEqual(len(data['out']), 2)
        total, rank = data['out']
        for cite, text in zip(data['out'], data['claims']):
            self.assertIn('aipill', cite['cls'])
            self.assertIn('class="chip sticker"', cite['html'])
            self.assertEqual(cite['label'], 'Evidence: ' + text)
            self.assertEqual(cite['expanded'], 'false')
        self.assertEqual((total['action'], rank['action']), ('aie-cite:total', 'aie-cite:rank'))
        self.assertEqual((total['text'], rank['text']), ('1', '2'), 'the visible text is the citation number')
        self.assertIn('--chipc:var(--c-housing)', rank['html'], 'the category claim takes the identity color of its category')
        self.assertIn('--chipc:var(--c-uncat)', total['html'], 'the total claim takes the neutral tone')
        self.assertNotIn('housing', total['html'])

    def test_a_tap_expands_three_rows_with_show_all_and_a_second_tap_collapses(self):
        data = browser(EV_PRE + CARD + """
answer();
const before = res();
const closed = {rows: rows('total').length, open: qa('.aians .aie-cite-rows').length};
click('aie-cite:total');
const opened = {rows: rows('total').length, other: rows('rank').length, expanded: q('[data-action="aie-cite:total"]').getAttribute('aria-expanded'), all: q('.aie-claim[data-claim="total"] [data-action="aie-evidence:total"]').textContent.trim(), controls: q('[data-action="aie-cite:total"]').getAttribute('aria-controls'), body: !!page.document.getElementById('aie-cite-total'), titles: rows('total').map((r) => r.textContent)};
const after = res();
click('aie-cite:rank');
const rank = {rows: rows('rank').length, all: q('.aie-claim[data-claim="rank"] [data-action="aie-evidence:rank"]').textContent.trim(), text: rows('rank').map((r) => r.textContent).join(' ')};
const both = {total: rows('total').length, rank: rows('rank').length};
run('render()'); const kept = rows('total').length;
click('aie-coverage'); const keptDetails = rows('total').length; click('aie-coverage');
click('aie-evidence:total'); const sheet = {title: q('[role="dialog"] h2').textContent, rows: qa('[role="dialog"] .row').length, still: rows('total').length};
click('close'); const focus = focused();
click('aie-cite:total');
const collapsed = {rows: rows('total').length, expanded: q('[data-action="aie-cite:total"]').getAttribute('aria-expanded'), rankRows: rows('rank').length, focus: focused()};
console.log(JSON.stringify({closed, opened, rank, both, kept, keptDetails, sheet, focus, collapsed, retained: JSON.stringify(before) === JSON.stringify(after), state: run('AIE.cites.size'), keys: Object.keys(res()).includes('cites')}));
""")
        self.assertEqual(data['closed'], {'rows': 0, 'open': 0})
        self.assertEqual((data['opened']['rows'], data['opened']['other'], data['opened']['expanded']), (3, 0, 'true'))
        self.assertEqual(data['opened']['all'], 'Show all 21')
        self.assertTrue(data['opened']['body'])
        self.assertEqual(data['opened']['controls'], 'aie-cite-total')
        self.assertTrue(data['retained'], 'expansion never changes the retained answer')
        self.assertFalse(data['keys'])
        self.assertEqual(data['rank']['rows'], 2)
        self.assertEqual(data['rank']['all'], 'Show all 2')
        self.assertIn('Rent', data['rank']['text'])
        self.assertEqual(data['both'], {'total': 3, 'rank': 2}, 'each claim expands on its own')
        self.assertEqual((data['kept'], data['keptDetails']), (3, 3), 'a render and the Details toggle keep the expansion')
        self.assertEqual(data['sheet']['title'], 'Evidence')
        self.assertEqual(data['sheet']['rows'], 21, 'Show all opens the existing Evidence sheet')
        self.assertEqual(data['focus'], 'aie-evidence:total', 'closing the sheet returns focus to Show all')
        self.assertEqual((data['collapsed']['rows'], data['collapsed']['expanded'], data['collapsed']['rankRows']), (0, 'false', 2))
        self.assertEqual(data['collapsed']['focus'], 'aie-cite:total', 'the chip keeps focus after a toggle')

    def test_a_budget_claim_expands_its_own_source_rows(self):
        data = browser(EV_PRE + CARD + """
answer(); setScope('aie-domain:budgets'); click('aie-ask-again');
click('aie-cite:budget');
const cells = qa('.aie-claim[data-claim="budget"] .aie-cite-rows .cell');
console.log(JSON.stringify({rows: cells.length, text: cells.map((r) => r.textContent).join(' '), all: q('[data-action="aie-evidence:budget"]').textContent.trim()}));
""")
        self.assertEqual(data['rows'], 3)
        for name in ('Groceries', 'Eating out', 'Transport'):
            self.assertIn(name, data['text'])
        self.assertEqual(data['all'], 'Show all 3')

    def test_a_new_answer_resets_the_expansion(self):
        data = browser(EV_PRE + CARD + """
answer();
click('aie-cite:total'); click('aie-cite:rank');
const open = {total: rows('total').length, rank: rows('rank').length, size: run('AIE.cites.size')};
aiAsk(SPEND);
const next = {total: rows('total').length, rank: rows('rank').length, size: run('AIE.cites.size'), expanded: cites().map((c) => c.getAttribute('aria-expanded'))};
click('aie-cite:total');
run("editRecord('video', {amount: '-112.99'}); render()"); click('aie-ask-again'); const again = {total: rows('total').length, size: run('AIE.cites.size')};
console.log(JSON.stringify({open, next, again}));
""")
        self.assertEqual(data['open'], {'total': 3, 'rank': 2, 'size': 2})
        self.assertEqual(data['next'], {'total': 0, 'rank': 0, 'size': 0, 'expanded': ['false', 'false']})
        self.assertEqual(data['again'], {'total': 0, 'size': 0})

    def test_hidden_amounts_show_no_strip_no_chip_and_no_rows(self):
        data = browser(EV_PRE + CARD + """
answer();
click('aie-cite:total');
run('hiddenAmounts = true; render()');
console.log(JSON.stringify({cites: cites().length, chips: qa('.aians .chip').length, strips: qa('.aians .strip').length, off: qa('.aians .strip.off').length, rows: qa('.aians .aie-cite-rows').length, text: cardText()}));
""")
        self.assertEqual((data['cites'], data['chips'], data['strips'], data['off'], data['rows']), (0, 0, 0, 0, 0))
        self.assertIn('Amounts are hidden', data['text'])

    def test_russian_chip_name_and_show_all(self):
        data = browser(EV_PRE + CARD + """
answer(); click('aie-cite:total'); click('aie-cite:rank');
console.log(JSON.stringify({labels: cites().map((c) => c.getAttribute('aria-label')), claims: qa('.aie-claim .aitxt').map((x) => x.textContent), all: [q('[data-action="aie-evidence:total"]').textContent.trim(), q('[data-action="aie-evidence:rank"]').textContent.trim()], text: cardText(), nums: cites().map((c) => c.textContent.trim())}));
""", lang='ru')
        for label, text in zip(data['labels'], data['claims']):
            self.assertEqual(label, 'Основание: ' + text)
        self.assertEqual(data['all'], ['Показать все (21)', 'Показать все (2)'])
        self.assertEqual(data['nums'], ['1', '2'])
        self.assertNotIn('Show all', data['text'])
        self.assertNotIn('Evidence', data['text'])


if __name__ == '__main__':
    unittest.main()
