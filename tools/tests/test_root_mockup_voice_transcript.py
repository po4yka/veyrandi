"""The transcript phase of the Voice sheet: a header row, one data-path caption (refine-voice-transcript-layout, audit AV-19)."""
import pathlib
import unittest

from test_root_mockup_p1 import AI_PRE
from test_root_mockup_records import AI_DEVICE, MOCKUP, browser

OPEN = "run('REC.sync = false; REC.panel.mic = \"ok\"'); click('add'); click('rec-method:voice'); click('rec-voice-start'); run('recVoiceAdvance(4)'); click('rec-voice-stop');"
# Document order of the parts of the transcript phase; the harness has no child combinator, so the order is read from one query.
PARTS = """
const parts = () => qa('.rec-fhead, #rec-text, .rec-path, .rec-ctx, #rec-analyze').map((x) => x.id || (x.getAttribute('class') || '').split(' ')[0]);
const header = () => { const h = q('.rec-fhead'); const b = q('.rec-fhead [data-action="rec-voice-again"]'); return h ? {tag: h.tagName, label: q('.rec-fhead .rec-fhead-label')?.textContent, again: b?.textContent, action: b?.dataset.action, type: b?.getAttribute('type'), buttons: qa('.rec-fhead button').length} : null; };
const caption = () => ({paths: qa('.rec-path').length, text: q('.rec-path')?.textContent.trim(), glyph: !!q('.rec-path svg.sf path'), route: !!q('[data-action="rec-fix:route"]'), changeRoute: qa('.rec-link').filter((b) => /Change route|Сменить|Изменить/.test(b.textContent)).length});
"""
LOCK = """const lock = () => { const p = q('.rec-path svg.sf path'); return !!p && p.getAttribute('d') === run("SF['lock.fill'][5]"); };"""


class VoiceTranscriptTests(unittest.TestCase):
    def test_entry_mode_has_a_header_row_one_caption_and_saves_to_last(self):
        data = browser(AI_DEVICE + PARTS + LOCK + OPEN + """
console.log(JSON.stringify({title: q('[role="dialog"] h2').textContent, header: header(), caption: caption(), lock: lock(), parts: parts(), dock: q('#rec-analyze')?.textContent.replace(/\\s+/g, ' ').trim(), saves: q('.rec-ctx')?.textContent, value: run('REC.ai.text')}));
""")
        self.assertEqual(data['title'], 'Voice')
        self.assertEqual(data['header'], {'tag': 'DIV', 'label': 'Transcript', 'again': 'Record again', 'action': 'rec-voice-again', 'type': 'button', 'buttons': 1})
        self.assertEqual(data['parts'], ['rec-fhead', 'rec-text', 'rec-path', 'rec-ctx', 'rec-analyze'], 'header row, field, the one caption, Saves to, then the dock')
        self.assertEqual(data['caption']['paths'], 1)
        self.assertEqual(data['caption']['text'], 'Speech is turned into text and analyzed on this iPhone. Nothing is sent and audio is not kept.')
        self.assertTrue(data['caption']['glyph'] and data['lock'], 'the lock glyph of the device route stays with the sentence')
        self.assertFalse(data['caption']['route'], 'Change route is not under the field in the transcript phase')
        self.assertEqual(data['caption']['changeRoute'], 0)
        self.assertTrue(data['saves'].startswith('Saves to'))
        self.assertEqual(data['dock'], 'Analyze · 1 heard', 'the Analyze count is unchanged')
        self.assertEqual(data['value'], 'Coffee 4.00 today, lunch')

    def test_record_again_still_returns_to_the_idle_stage_and_the_idle_stage_keeps_change_route(self):
        data = browser(AI_DEVICE + PARTS + OPEN + """
click('rec-voice-again');
console.log(JSON.stringify({start: !!q('[data-action="rec-voice-start"]'), header: header(), route: !!q('[data-action="rec-fix:route"]'), paths: qa('.rec-path').length, text: run('REC.ai.text')}));
""")
        self.assertEqual(data, {'start': True, 'header': None, 'route': True, 'paths': 1, 'text': ''})

    def test_a_cloud_route_caption_has_the_arrow_glyph_and_no_change_route(self):
        data = browser("run(\"ST.ai.route = 'openai'; ST.ai.keys.openai = 'sk-1'; ST.ai.ask = false\");" + PARTS + OPEN + """
const p = q('.rec-path svg.sf path');
console.log(JSON.stringify({header: header(), caption: caption(), arrow: !!p && p.getAttribute('d') === run("SF['arrow.up.right'][5]"), parts: parts()}));
""")
        self.assertEqual(data['header']['label'], 'Transcript')
        self.assertEqual(data['caption']['paths'], 1)
        self.assertIn('OpenAI', data['caption']['text'])
        self.assertTrue(data['arrow'])
        self.assertFalse(data['caption']['route'])
        self.assertEqual(data['parts'], ['rec-fhead', 'rec-text', 'rec-path', 'rec-ctx', 'rec-analyze'])

    def test_question_mode_has_the_header_one_caption_and_no_saves_to(self):
        data = browser(AI_PRE + PARTS + LOCK + """
aiGo('device'); run('REC.sync = false; REC.panel.mic = "ok"');
click('ai-voice'); click('rec-voice-start'); run('recVoiceAdvance(4)'); click('rec-voice-stop');
console.log(JSON.stringify({title: q('[role="dialog"] h2').textContent, ask: run('REC.ai.ask'), header: header(), caption: caption(), lock: lock(), parts: parts(), dock: q('#rec-analyze')?.textContent.trim(), action: q('#rec-analyze')?.dataset.action}));
""")
        self.assertEqual((data['title'], data['ask']), ('Ask by voice', True))
        self.assertEqual(data['header'], {'tag': 'DIV', 'label': 'Transcript', 'again': 'Record again', 'action': 'rec-voice-again', 'type': 'button', 'buttons': 1})
        self.assertEqual(data['parts'], ['rec-fhead', 'rec-text', 'rec-path', 'rec-analyze'], 'no Saves to line in the question mode')
        self.assertEqual(data['caption']['paths'], 1)
        self.assertTrue(data['caption']['glyph'] and data['lock'])
        self.assertFalse(data['caption']['route'])
        self.assertEqual((data['dock'], data['action']), ('Ask', 'rec-ask'))

    def test_the_text_card_keeps_try_an_example_and_change_route(self):
        data = browser(AI_DEVICE + PARTS + """
run('REC.sync = false'); click('add'); click('rec-method:text');
console.log(JSON.stringify({header: header(), example: !!q('[data-action="rec-text-example"]'), route: !!q('[data-action="rec-fix:route"]'), again: !!q('[data-action="rec-voice-again"]'), paths: qa('.rec-path').length, parts: parts(), label: q('.rec-fhead')?.textContent}));
""")
        self.assertIsNone(data['header'])
        self.assertTrue(data['example'] and data['route'])
        self.assertFalse(data['again'])
        self.assertEqual(data['paths'], 1)
        self.assertEqual(data['parts'], ['rec-text', 'rec-path', 'rec-ctx', 'rec-analyze'])

    def test_hidden_amounts_keep_the_header_the_caption_and_the_count(self):
        data = browser(AI_DEVICE + PARTS + "run('hiddenAmounts = true; render()');" + OPEN + """
console.log(JSON.stringify({header: header(), paths: qa('.rec-path').length, route: !!q('[data-action="rec-fix:route"]'), dock: q('#rec-analyze')?.textContent.replace(/\\s+/g, ' ').trim(), hid: !!q('.rec-text.hid')}));
""")
        self.assertEqual(data['header']['label'], 'Transcript')
        self.assertEqual((data['paths'], data['route'], data['hid']), (1, False, True))
        self.assertEqual(data['dock'], 'Analyze · 1 heard')

    def test_russian_names_the_header_and_keeps_the_caption(self):
        data = browser(AI_DEVICE + PARTS + OPEN + """
console.log(JSON.stringify({header: header(), caption: caption(), dock: q('#rec-analyze')?.textContent.replace(/\\s+/g, ' ').trim()}));
""", lang='ru')
        self.assertEqual(data['header']['label'], 'Расшифровка')
        self.assertEqual(data['header']['again'], 'Записать снова')
        self.assertEqual(data['caption']['paths'], 1)
        self.assertFalse(data['caption']['route'])
        self.assertRegex(data['dock'], r'^Разобрать · распознано: \d$', 'the Analyze count is unchanged')

    def test_the_stylesheet_gives_the_header_row_a_44_point_trailing_text_button(self):
        lines = pathlib.Path(MOCKUP).read_text().splitlines()
        row = [x for x in lines if '.preview-sheet .rec-fhead{' in x]
        self.assertEqual(len(row), 1, 'one rule for the header row')
        self.assertIn('justify-content:space-between', row[0])
        again = [x for x in lines if '.rec-fhead button.rec-link[data-action="rec-voice-again"]' in x]
        self.assertEqual(len(again), 1, 'one rule for the trailing control')
        for part in ('min-height:44px', 'background:none', 'color:var(--tint)'):
            self.assertIn(part, again[0])


if __name__ == '__main__':
    unittest.main()
