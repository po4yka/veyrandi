"""Regressions for the R2F findings of the 2026-10-15 design audit round 2: the AI change preview, import and export, voice and receipt, and short sheets. Template and event checks only."""
import json
import os
import pathlib
import unittest

from test_root_mockup_p1 import browser
from test_mockup_design_audit_p1 import AI_PREVIEW
from test_root_mockup_records import S7R_PRELUDE, S8_PRELUDE

SENT = "const sent = () => (q('.an-pv-sent')?.textContent || '').replace(/\\s+/g, ' ').trim();\n"
AI = AI_PREVIEW + SENT
ROOT = pathlib.Path(__file__).resolve().parents[2]
MOCKUP = pathlib.Path(os.environ.get('MOCKUP_PATH', ROOT / 'docs/design/mockups/root-screens.html'))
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
        self.assertEqual(data['before'], 'Перенести 52,75 € из категории Продукты в Путешествия.')  # AV-14: the source is a chip, so the pattern names the category instead of quoting it
        self.assertEqual(data['after'], 'Перенесено 52,75 € из категории Продукты в Путешествия.')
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


class ImportEntryTests(unittest.TestCase):
    """R2F-14, R2F-15: one name and one format list for the bank file import, and no failure fixture among the files."""

    def test_every_entry_to_the_import_uses_one_name(self):
        data = browser(S8_PRELUDE + """
const out = {};
home(); click('more'); out.more = qa('.menu [role="menuitem"]').map((x) => x.textContent.trim()); click('rec-import-open'); out.title = head(); click('close');
click('st-open'); click('st-page:data'); out.settings = dialog(); out.settingsActions = qa('[role="dialog"] [data-action]').map((x) => x.dataset.action); click('close');
click('add'); click('rec-method:file'); out.file = dialog();
console.log(JSON.stringify(out));
""")
        self.assertIn('Import a bank file', data['more'])
        self.assertNotIn('Import statement', data['more'])
        self.assertEqual(data['title'], 'Import a bank file')
        self.assertIn('st-na:Import a bank file', data['settingsActions'])
        self.assertIn('Import a bank file', data['settings'])
        self.assertIn('Import a bank file', data['file'])
        for text in (data['settings'], data['file']):
            self.assertNotIn('Import a statement', text)
            self.assertNotIn('Import statement', text)
        source = MOCKUP.read_text()
        self.assertNotIn("'Import a statement'", source)
        self.assertNotIn("'Import statement'", source)

    def test_the_russian_name_is_one_phrase(self):
        data = browser(S8_PRELUDE + """
home(); click('more'); const more = qa('.menu [role="menuitem"]').map((x) => x.textContent.trim()); click('rec-import-open'); const title = head(); click('close');
click('st-open'); click('st-page:data'); const settings = dialog(); click('close'); click('add'); click('rec-method:file');
console.log(JSON.stringify({more, title, settings, file: dialog()}));
""", lang='ru')
        self.assertIn('Импортировать файл банка', data['more'])
        self.assertEqual(data['title'], 'Импортировать файл банка')
        self.assertIn('Импортировать файл банка', data['settings'])
        self.assertIn('Импортировать файл банка', data['file'])
        for text in (data['settings'], data['file']):
            self.assertNotIn('выписк', text)

    def test_the_format_list_appears_once_and_names_no_pdf(self):
        data = browser(S8_PRELUDE + """
const out = {};
click('st-open'); click('st-page:data'); out.settings = dialog().split('Import a bank file')[1].split('Export')[0]; click('close');
openImport(); out.step = dialog();
out.na = run("stNaText('Import a bank file')");
console.log(JSON.stringify(out));
""")
        for text in ('settings', 'na'):
            self.assertNotIn('PDF', data[text], text)
            self.assertNotIn('CSV', data[text], text)
        self.assertEqual(data['step'].count('CSV'), 1)
        self.assertIn('Supported formats: CSV, TSV, TXT, XLS, XLSX, OFX, QFX, and QIF.', data['step'])

    def test_the_add_file_level_lists_readable_files_and_no_format_list(self):
        data = browser(S7R_PRELUDE + """
click('add'); click('rec-method:file'); const text = dialog(), rows = qa('[data-action^="rec-file:"]').map((x) => x.dataset.action.split(':')[1]);
console.log(JSON.stringify({text, rows}));
""")
        self.assertEqual(data['rows'], ['invoice', 'statement', 'notes'])
        self.assertNotIn('CSV', data['text'])

    def test_the_import_files_list_holds_readable_files_and_the_review_panel_opens_each_failure(self):
        data = browser(S8_PRELUDE + """
const out = {};
openImport(); out.impFiles = qa('[data-action^="rec-imp-file:"]').map((x) => x.dataset.action.split(':')[1]);
out.panelRows = qa('#panel [data-act^="rec:bad-imp-"]').map((x) => x.dataset.act);
out.errs = {};
for (const id of ['wrong', 'empty', 'locked']) { panel('rec:bad-imp-' + id); out.errs[id] = {err: q('#rec-imp-err')?.textContent || '', step: q('.rec-steps [aria-current="step"]').textContent}; }
console.log(JSON.stringify(out));
""")
        for bad in ('wrong', 'empty', 'locked'):
            self.assertNotIn(bad, data['impFiles'])
            self.assertTrue(data['errs'][bad]['err'], bad)
        self.assertIn('This workbook is protected by a password', data['errs']['locked']['err'])
        for good in ('bank', 'euro', 'xlsx', 'ofx', 'qif'):
            self.assertIn(good, data['impFiles'])
        self.assertEqual(len(data['panelRows']), 3)

    def test_the_review_panel_opens_each_unreadable_file_of_the_ai_route(self):
        data = browser(S7R_PRELUDE + """
const out = {};
click('add'); click('rec-method:file'); out.panelRows = qa('#panel [data-act^="rec:bad-file-"]').map((x) => x.dataset.act);
panel('rec:bad-file-encrypted'); out.enc = dialog();
click('close'); click('add'); click('rec-method:file'); panel('rec:bad-file-scan'); out.scan = dialog();
click('close'); click('add'); click('rec-method:file'); panel('rec:bad-file-damaged'); out.damaged = dialog();
console.log(JSON.stringify(out));
""")
        self.assertEqual(len(data['panelRows']), 3)
        self.assertIn('This file is encrypted', data['enc'])
        self.assertIn('This file type is not supported for reading.', data['scan'])
        self.assertIn('Part of this file could not be read', data['damaged'])


class ImportBalanceTests(unittest.TestCase):
    """R2F-13: the balance line of the import names the account, the direction, and the two values."""

    def test_the_review_names_the_account_and_says_after_import_and_now(self):
        data = browser(S8_PRELUDE + """
mkAcct('Sample cash', '100'); toReview('bank', 'Sample cash'); const review = q('#rec-imp-bal').textContent;
click('rec-imp-commit'); console.log(JSON.stringify({review, done: dialog()}));
""")
        self.assertEqual(data['review'], 'Sample cash balance after import: €90.00 (now €100.00)')
        self.assertIn('Sample cash balance: €90.00 (was €100.00)', data['done'])
        self.assertNotIn('Balance now', data['review'] + data['done'])

    def test_the_russian_lines_name_the_account_and_the_direction(self):
        data = browser(S8_PRELUDE + """
mkAcct('Sample cash', '100'); toReview('bank', 'Sample cash'); const review = q('#rec-imp-bal').textContent;
click('rec-imp-commit'); console.log(JSON.stringify({review, done: dialog()}));
""", lang='ru')
        self.assertIn('Баланс «Sample cash» после импорта: 90,00', data['review'])
        self.assertIn('(сейчас 100,00', data['review'])
        self.assertIn('Баланс «Sample cash»: 90,00', data['done'])
        self.assertIn('(было 100,00', data['done'])


class ImportMapPageTests(unittest.TestCase):
    """R2F-16, R2F-25: a short Map columns title in Russian, three menu rows for the conventions, and one line for the notes."""

    def test_the_russian_title_of_the_map_step_is_one_short_word(self):
        data = browser(S8_PRELUDE + "toMap('bank', 'Everyday'); console.log(JSON.stringify({title: head(), step: q('.rec-steps [aria-current=\"step\"]').textContent}));", lang='ru')
        self.assertEqual(data['title'], 'Столбцы')
        self.assertNotIn('Сопоставление столбцов', data['title'])

    def test_date_format_decimal_and_sign_are_three_menu_rows_and_a_choice_recomputes_the_rows(self):
        data = browser(S8_PRELUDE + """
toMap('euro', 'Everyday');
const rows = () => qa('.rec-conv').map((x) => [x.querySelector('label').textContent, x.querySelector('select').value]);
const out = {rows: rows(), radios: qa('[data-action^="rec-imp-conv:"]').length, options: qa('#rec-conv-date option').map((x) => x.textContent), groups: qa('.rec-conv').length};
const pick = (id, v) => { const s = page.document.getElementById(id); s.value = v; s.dispatchEvent({type: 'change'}); };
pick('rec-conv-date', 'MM/DD/YYYY'); out.date = run('REC.imp.conv.date'); out.preset = run('REC.imp.preset'); out.focus = page.document.activeElement.id;
pick('rec-conv-dec', 'dot'); out.dec = run('REC.imp.conv.dec');
pick('rec-conv-sign', 'pos'); out.sign = run('REC.imp.conv.sign');
console.log(JSON.stringify(out));
""")
        self.assertEqual([r[0] for r in data['rows']], ['Date format', 'Decimal notation', 'Sign convention'])
        self.assertEqual(data['radios'], 0)
        self.assertEqual(data['options'], ['YYYY-MM-DD', 'DD/MM/YYYY', 'MM/DD/YYYY', 'DD.MM.YYYY'])
        self.assertEqual((data['date'], data['dec'], data['sign']), ('MM/DD/YYYY', 'dot', 'pos'))
        self.assertFalse(data['preset'])
        self.assertEqual(data['focus'], 'rec-conv-date')  # the menu that changed keeps focus

    def test_a_workbook_keeps_only_the_sign_row_and_the_notes_are_one_line(self):
        data = browser(S8_PRELUDE + """
toMap('xlsx', 'Everyday');
console.log(JSON.stringify({rows: qa('.rec-conv').map((x) => x.querySelector('label').textContent), legends: qa('.rec-legend').map((x) => x.textContent)}));
""")
        self.assertEqual(data['rows'], ['Sign convention'])
        notes = [x for x in data['legends'] if 'Header found' in x]
        self.assertEqual(len(notes), 1)
        self.assertIn('Suggested from the column names. Check each one.', notes[0])
        self.assertEqual(sum('Suggested from the column names' in x for x in data['legends']), 1)

    def test_a_csv_with_its_own_mapping_has_one_origin_line(self):
        data = browser(S8_PRELUDE + "toMap('bank', 'Everyday'); console.log(JSON.stringify(qa('.rec-legend').map((x) => x.textContent)));")
        self.assertEqual(sum('Mapping from the file' in x for x in data), 1)


class VoiceReceiptTests(unittest.TestCase):
    """R2F-19: native buttons, movable crop corners, the image beside a single receipt, one several-totals message, and a Settings cell with a settings glyph."""

    def test_standalone_actions_are_button_shaped_not_underlined_links(self):
        source = MOCKUP.read_text()
        for action in ('rec-voice-again', 'rec-fix:route', 'rec-rcp-retake', 'rec-text-example'):
            self.assertIn(f'button.rec-link[data-action="{action}"]', source, action)
        rule = [line for line in source.splitlines() if 'button.rec-link[data-action="rec-voice-again"]' in line][0]
        self.assertIn('text-decoration:none', rule)
        self.assertIn('background:var(--fill2)', rule)

    def test_the_crop_has_four_named_corner_buttons_that_move_with_the_arrow_keys(self):
        data = browser(S7R_PRELUDE + """
sample('clear');
const handles = qa('.rec-crop button.h').map((x) => [x.dataset.crop, x.getAttribute('aria-label')]);
const key = (c, k) => q(`.rec-crop button[data-crop="${c}"]`).dispatchEvent({type: 'keydown', key: k, bubbles: true});
const start = run('JSON.stringify(REC.ai.rcpt.crop)');
key('tl', 'ArrowRight'); key('tl', 'ArrowDown'); key('br', 'ArrowLeft'); key('br', 'ArrowUp');
const moved = run('JSON.stringify(REC.ai.rcpt.crop)'), style = q('.rec-crop').getAttribute('style');
for (let i = 0; i < 30; i++) key('tl', 'ArrowLeft');
const clamp = run('REC.ai.rcpt.crop.l');
const group = q('.rec-crop').getAttribute('role');
console.log(JSON.stringify({handles, start, moved, style, clamp, group}));
""")
        self.assertEqual([h[0] for h in data['handles']], ['tl', 'tr', 'bl', 'br'])
        self.assertEqual(data['handles'][0][1], 'Top left corner')
        self.assertEqual(json.loads(data['start']), {'t': 12, 'l': 12, 'r': 12, 'b': 12})
        self.assertEqual(json.loads(data['moved']), {'t': 16, 'l': 16, 'r': 16, 'b': 16})
        self.assertEqual(data['style'], 'inset:16px 16px 16px 16px')
        self.assertEqual(data['clamp'], 0)
        self.assertEqual(data['group'], 'group')

    def test_the_crop_corner_names_read_in_russian(self):
        data = browser(S7R_PRELUDE + "sample('clear'); console.log(JSON.stringify(qa('.rec-crop button.h').map((x) => x.getAttribute('aria-label'))));", lang='ru')
        self.assertEqual(data, ['Верхний левый угол', 'Верхний правый угол', 'Нижний левый угол', 'Нижний правый угол'])

    def test_a_single_receipt_shows_its_image_beside_the_values(self):
        data = browser(S7R_PRELUDE + """
go('clear'); const open = {ev: q('[data-action="rec-ev:0"]').getAttribute('aria-expanded'), sketch: !!q('.rec-evidence .rec-receipt')};
click('rec-ev:0'); const closed = {ev: q('[data-action="rec-ev:0"]').getAttribute('aria-expanded'), sketch: !!q('.rec-evidence')};
click('rec-ev:0'); const again = q('[data-action="rec-ev:0"]').getAttribute('aria-expanded');
console.log(JSON.stringify({open, closed, again}));
""")
        self.assertEqual(data['open'], {'ev': 'true', 'sketch': True})
        self.assertEqual(data['closed'], {'ev': 'false', 'sketch': False})
        self.assertEqual(data['again'], 'true')

    def test_several_totals_ask_once_in_the_card_or_above_save(self):
        data = browser(S7R_PRELUDE + """
go('poor'); const text = dialog(), chips = qa('[data-action^="rec-total:0:"]').length;
click('rec-total:0:0'); console.log(JSON.stringify({text, chips, after: dialog()}));
""")
        self.assertEqual(data['chips'], 2)
        self.assertEqual(data['text'].count('Several totals found. Choose one.'), 1)
        self.assertEqual(data['after'].count('Several totals found. Choose one.'), 0)

    def test_a_denied_microphone_offers_open_settings_with_a_settings_glyph(self):
        data = browser(S7R_PRELUDE + """
panel('rec:mic-denied'); const body = run("recWhyBody('voice')");
console.log(JSON.stringify({body, gear: run("sf('gearshape')"), info: run("sf('info.circle')")}));
""")
        cell = data['body'].split('data-action="st-na:Open Settings"')[1].split('</button>')[0]
        self.assertIn(data['gear'], cell)
        self.assertNotIn(data['info'], cell)


class ShortSheetTests(unittest.TestCase):
    """R2F-27: a short sheet keeps its content height; a sheet that DESIGN.md names large, and a level of the Settings stack, keep the large detent."""

    def test_the_denied_microphone_explanation_is_fitted_and_a_long_level_stays_large(self):
        data = browser(S7R_PRELUDE + """
const stack = () => q('[role="dialog"]').getAttribute('data-stack');
panel('rec:mic-denied'); click('add'); click('rec-method:voice'); const denied = {head: head(), stack: stack(), text: dialog()};
console.log(JSON.stringify({denied}));
""")
        self.assertIn('Open Settings', data['denied']['text'])
        self.assertIsNone(data['denied']['stack'])

    def test_the_import_result_is_fitted_and_its_steps_are_large(self):
        data = browser(S8_PRELUDE + """
mkAcct('Sample cash', '100'); const stack = () => q('[role="dialog"]').getAttribute('data-stack');
toReview('bank', 'Sample cash'); const review = stack(); click('rec-imp-commit'); const done = stack();
console.log(JSON.stringify({review, done}));
""")
        self.assertEqual(data['review'], 'settings')
        self.assertIsNone(data['done'])

    def test_the_export_result_is_fitted_and_the_form_is_large(self):
        data = browser(S8_PRELUDE + """
run('REC.sync = false'); home(); click('more'); click('rec-export-open'); const stack = () => q('[role="dialog"]').getAttribute('data-stack');
const form = stack(); click('rec-exp-create'); page.run("ACTION_HANDLERS['rec-exp-finish']()"); console.log(JSON.stringify({form, done: stack()}));
""")
        self.assertEqual(data['form'], 'settings')
        self.assertIsNone(data['done'])

    def test_a_level_inside_the_settings_stack_keeps_the_large_detent(self):
        data = browser(S8_PRELUDE + """
click('st-open'); click('st-page:data'); click('st-export'); const stack = () => q('[role="dialog"]').getAttribute('data-stack');
click('rec-exp-create'); page.run("ACTION_HANDLERS['rec-exp-finish']()"); console.log(JSON.stringify({done: stack()}));
""")
        self.assertEqual(data['done'], 'settings')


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
