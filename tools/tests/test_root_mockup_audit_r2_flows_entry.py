"""Regressions for the R2F findings of the 2026-10-15 design audit round 2: the AI change preview, import and export, voice and receipt, and short sheets. Template and event checks only."""
import json
import unittest

from test_root_mockup_p1 import browser
from test_mockup_design_audit_p1 import AI_PREVIEW
from test_root_mockup_records import S8_PRELUDE

SENT = "const sent = () => (q('.an-pv-sent')?.textContent || '').replace(/\\s+/g, ' ').trim();\n"
AI = AI_PREVIEW + SENT
TWO_CHANGES = SENT + """run("AN.ai = { changes: [{ id: 'market', source: 'groceries', target: 'travel', included: true }, { id: 'supermarket', source: 'groceries', target: 'eating', included: true }], result: null }; S.screen = 'analytics'; UI.page = 'ai'; UI.aiState = 'preview'; render(); anAiSheet()");"""


class AiPreviewSentenceTests(unittest.TestCase):
    """R2F-12, R2F-17, R2F-18: the period stays outside the chip, the sentence follows the state, and the Russian sentence reads naturally."""

    def test_a_period_after_a_chip_sits_outside_it_and_a_colon_keeps_hanging_into_it(self):
        data = browser("""console.log(JSON.stringify({dot: run("pn('.')"), colon: run("pn(':')"), sent: q('.an-pv-sent')?.innerHTML || null}));""")
        self.assertIn('pn-out', data['dot'])
        self.assertNotIn('pn-out', data['colon'])
        data = browser(AI +"console.log(JSON.stringify({sent: q('.an-pv-sent').innerHTML, text: q('.an-pv-sent').textContent}));")
        self.assertIn('<span class="pn pn-out">.</span>', data['sent'])
        self.assertEqual(data['text'].strip(), 'Move €52.75 from Groceries to Travel.')

    def test_the_sentence_is_past_tense_after_apply_and_absent_when_nothing_applies(self):
        data = browser(AI +"""
const before = sent();
click('an-ai-toggle:market');
const none = {sentence: !!q('.an-pv-sent'), apply: q('.an-pv-dock [data-action="an-ai-apply"]').textContent.trim(), disabled: q('.an-pv-dock [data-action="an-ai-apply"]').disabled};
click('an-ai-toggle:market'); click('an-ai-apply');
console.log(JSON.stringify({before, none, after: sent()}));
""")
        self.assertEqual(data['before'], 'Move €52.75 from Groceries to Travel.')
        self.assertEqual(data['none'], {'sentence': False, 'apply': 'Apply', 'disabled': True})
        self.assertEqual(data['after'], 'Moved €52.75 from Groceries to Travel.')

    def test_the_sentence_counts_only_the_included_changes_and_names_one_target_only_when_it_is_shared(self):
        data = browser(TWO_CHANGES + """
const both = sent();
click('an-ai-toggle:supermarket');
const one = sent();
console.log(JSON.stringify({both, one}));
""")
        self.assertEqual(data['both'], 'Move 2 records (€90.95) to other categories.')
        self.assertEqual(data['one'], 'Move €52.75 from Groceries to Travel.')

    def test_every_write_failing_shows_no_sentence(self):
        data = browser(AI +"run('REC.panel.fail = true'); click('an-ai-apply'); console.log(JSON.stringify({sentence: !!q('.an-pv-sent')}));")
        self.assertFalse(data['sentence'])

    def test_russian_sentence_keeps_the_names_in_one_pattern_and_ends_with_the_chip_and_a_period(self):
        data = browser(AI +"""
const before = sent(); click('an-ai-apply');
console.log(JSON.stringify({before, after: sent(), apply: 0}));
""", lang='ru')
        self.assertEqual(data['before'], 'Перенести 52,75 € из «Продукты» в Путешествия.')
        self.assertEqual(data['after'], 'Перенесено 52,75 € из «Продукты» в Путешествия.')
        self.assertNotIn('Куда', data['before'])

    def test_russian_disabled_apply_reads_apply(self):
        data = browser(AI +"click('an-ai-toggle:market'); console.log(JSON.stringify(q('.an-pv-dock [data-action=\"an-ai-apply\"]').textContent.trim()));", lang='ru')
        self.assertEqual(data, 'Применить')


class AiPreviewEditTests(unittest.TestCase):
    """R2F-05, R2F-06: a row edits its target category (DESIGN.md section 7 item 4), and the Result totals are labeled."""

    def test_the_after_row_opens_a_category_choice_and_the_choice_updates_the_preview(self):
        data = browser(AI +"""
const edit = q('[data-action="an-ai-cat:market"]');
const label = edit.getAttribute('aria-label');
edit.click();
const level = {title: q('[role="dialog"] h2').textContent, back: !!q('[role="dialog"] [data-action="sheet-back"]'),
  choices: qa('[role="dialog"] [data-action^="an-ai-cat-set:"]').map((x) => x.dataset.action.split(':')[1]),
  checked: qa('[role="dialog"] [role="radio"][aria-checked="true"]').map((x) => x.dataset.action.split(':')[1])};
click('an-ai-cat-set:eating');
const after = {title: q('[role="dialog"] h2').textContent, sheet: run('UI.sheet.key'), target: run('AN.ai.changes[0].target'), text: dialog(), sent: sent(), focus: focused()};
click('an-ai-apply');
console.log(JSON.stringify({label, level, after, category: run("recordView('market').category"), locked: !!q('[data-action^="an-ai-cat:"]')}));
""")
        self.assertIn('Kalia', data['label'])
        self.assertEqual(data['level']['title'], 'Category')
        self.assertTrue(data['level']['back'])
        self.assertNotIn('groceries', data['level']['choices'])  # the record is already there: that is a conflict, not a choice
        self.assertIn('eating', data['level']['choices'])
        self.assertEqual(data['level']['checked'], ['travel'])
        self.assertEqual(data['after']['title'], 'Change preview')
        self.assertEqual(data['after']['sheet'], 'an-ai')
        self.assertEqual(data['after']['target'], 'eating')
        self.assertIn('Eating out', data['after']['text'])
        self.assertEqual(data['after']['sent'], 'Move €52.75 from Groceries to Eating out.')
        self.assertEqual(data['category'], 'eating')
        self.assertFalse(data['locked'])  # after Apply the row is no longer a control

    def test_the_choice_is_not_offered_in_a_read_only_space(self):
        data = browser(AI +"run(\"S.detail = 'ro'\"); run('render(); anAiSheet()'); console.log(JSON.stringify({edit: !!q('[data-action^=\"an-ai-cat:\"]'), ro: run('isReadOnly()')}));")
        self.assertTrue(data['ro'])
        self.assertFalse(data['edit'])

    def test_the_result_names_the_period_once_and_labels_each_total(self):
        data = browser(AI +"""
const bars = () => qa('.an-pv-bar').map((x) => x.textContent.replace(/\\s+/g, ' ').trim());
const lines = () => qa('.an-pv-ln').map((x) => x.textContent.replace(/\\s+/g, ' ').trim());
const before = {bars: bars(), lines: lines()};
click('an-ai-apply');
console.log(JSON.stringify({before, after: {bars: bars(), lines: lines()}}));
""")
        for state in (data['before'], data['after']):
            result = [b for b in state['bars'] if b.startswith('Result')]
            self.assertEqual(len(result), 1)
            self.assertEqual(result[0].count('September totals'), 1)
            self.assertEqual(len(state['lines']), 2)
        self.assertEqual(data['before']['lines'], ['Groceries total €190.35', 'Travel total €52.75'])
        self.assertEqual(data['after']['lines'], ['Groceries total €190.35', 'Travel total €52.75'])

    def test_russian_result_stacks_the_totals_as_labeled_lines(self):
        data = browser(AI +"console.log(JSON.stringify(qa('.an-pv-ln').map((x) => x.textContent.replace(/\\s+/g, ' ').trim()))); ", lang='ru')
        self.assertEqual(data, ['Продукты, итого 190,35 €', 'Путешествия, итого 52,75 €'])


class ExportResultTests(unittest.TestCase):
    """R2F-10: the export result says File ready with Share and Done; the system share sheet is not described in the app layer."""

    def test_the_records_export_result_offers_share_and_done_and_names_no_prototype_step(self):
        data = browser(S8_PRELUDE + """
run('REC.sync = false'); home(); click('more'); click('rec-export-open'); click('rec-exp-create'); page.run("ACTION_HANDLERS['rec-exp-finish']()");
const done = {text: dialog(), acts: qa('[role="dialog"] [data-action]').map((x) => x.dataset.action), primary: q('[data-action="rec-exp-share"]')?.getAttribute('class')};
click('rec-exp-share'); const stay = !!q('#rec-exp-res');
click('rec-exp-done');
console.log(JSON.stringify({done, stay, closed: !q('[role="dialog"]')}));
""")
        self.assertIn('File ready', data['done']['text'])
        for text in ('share sheet', 'in the app', 'File prepared'):
            self.assertNotIn(text, data['done']['text'])
        self.assertEqual(data['done']['acts'][-2:], ['rec-exp-share', 'rec-exp-done'])
        self.assertNotIn('rec-exp-closeshare', data['done']['acts'])
        self.assertEqual(data['done']['primary'], 'primary')
        self.assertTrue(data['stay'])  # the native share sheet opens over the result; the result stays
        self.assertTrue(data['closed'])

    def test_the_russian_export_result_has_no_prototype_step(self):
        data = browser(S8_PRELUDE + """
run('REC.sync = false'); home(); click('more'); click('rec-export-open'); click('rec-exp-create'); page.run("ACTION_HANDLERS['rec-exp-finish']()");
console.log(JSON.stringify(dialog()));
""", lang='ru')
        self.assertIn('Файл готов', data)
        self.assertIn('Поделиться', data)
        self.assertNotIn('В приложении', data)

    def test_the_settings_export_page_result_has_no_prototype_step(self):
        data = browser("""
run("ST.exp = { format: 'csv', period: 'month', done: true }; render()"); const html = run("stExportPage()");
console.log(JSON.stringify({html}));
""")
        self.assertIn('File ready', data['html'])
        self.assertIn('data-action="st-export-share"', data['html'])
        self.assertIn('data-action="st-export-done"', data['html'])
        self.assertNotIn('share sheet', data['html'])

    def test_a_pdf_ready_to_share_says_so_without_naming_the_system_sheet(self):
        data = browser(S8_PRELUDE + """
run("REC.pdf = { kind: 'record', id: 'market', inc: {}, phase: 'done', how: 'share', sheet: null }"); const html = run('recPdfBody()');
console.log(JSON.stringify({html}));
""")
        self.assertIn('Ready to share.', data['html'])
        self.assertNotIn('share sheet', data['html'])
