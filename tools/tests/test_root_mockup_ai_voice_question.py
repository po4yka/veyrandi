"""A spoken question from the Ask AI composer through the Voice sheet (add-ask-ai-voice-question, audit AV-09)."""
import unittest

from test_root_mockup_p1 import AI_PRE, browser

OPEN = AI_PRE + """
const open = (route = 'device') => { aiGo(route); run('REC.sync = false; REC.panel.mic = "ok"'); };
const title = () => q('[role="dialog"] h2')?.textContent;
const speak = (words = 4) => { click('ai-voice'); click('rec-voice-start'); run(`recVoiceAdvance(${words})`); click('rec-voice-stop'); };
"""


class AiVoiceQuestionTests(unittest.TestCase):
    def test_the_microphone_sits_before_the_send_arrow_with_its_name(self):
        data = browser(OPEN + """
open();
const mic = q('[data-action="ai-voice"]');
console.log(JSON.stringify({tag: mic?.tagName, type: mic?.getAttribute('type'), name: mic?.getAttribute('aria-label'), order: qa('.aicomp button').map((b) => b.dataset.action), send: q('[data-action="ai-submit"]')?.getAttribute('aria-label')}));
""")
        self.assertEqual((data['tag'], data['type'], data['name']), ('BUTTON', 'button', 'Ask by voice'))
        self.assertEqual(data['order'], ['ai-voice', 'ai-submit'])
        self.assertEqual(data['send'], 'Send')

    def test_the_sheet_is_a_question_stage_and_ask_starts_the_typed_entry_on_the_device_route(self):
        data = browser(OPEN + """
open(); click('ai-voice');
const idle = {key: run('UI.sheet.key'), title: title(), ask: run('REC.ai.ask'), source: run('REC.ai.source'), dock: q('#rec-voice-go')?.textContent, saves: dialog().includes('Saves to'), ctx: qa('.rec-ctx').length};
click('rec-voice-start'); run('recVoiceAdvance(4)');
const live = {marks: qa('#rec-live mark.rec-heard').map((m) => m.textContent), text: q('#rec-live')?.textContent, title: title()};
click('rec-voice-stop');
const text = {key: run('UI.sheet.key'), title: title(), dock: q('#rec-analyze')?.textContent.replace(/\\s+/g, ' ').trim(), action: q('#rec-analyze')?.dataset.action, saves: dialog().includes('Saves to'), ctx: qa('.rec-ctx').length, again: !!q('[data-action="rec-voice-again"]'), analyze: !!q('[data-action="rec-analyze"]'), field: q('#rec-text')?.textContent, max: q('#rec-text')?.getAttribute('maxlength')};
const drafts = run('REC.drafts.length'), ledger = run('REC.ledger.length');
click('rec-ask');
console.log(JSON.stringify({idle, live, text, after: {dialog: !!q('[role="dialog"]'), rec: run('REC.ai === null'), voice: run('REC.voice === null'), runSheet: !!q('.rec-run'), st: aiSt(), bubble: q('.aiq p')?.textContent, field: q('#ai-query')?.value, trace: aiTrace(), sent: sentCount(), answer: !!q('.aians'), drafts: run('REC.drafts.length') - drafts, ledger: run('REC.ledger.length') - ledger, focus: focused()}}));
""")
        self.assertEqual(data['idle'], {'key': 'rec:voice', 'title': 'Ask by voice', 'ask': True, 'source': 'voice', 'dock': 'Start', 'saves': False, 'ctx': 0})
        self.assertEqual(data['live']['marks'], ['4.00', 'today'], 'the heard marks of the device route stay')
        self.assertEqual(data['live']['title'], 'Ask by voice')
        self.assertEqual(data['text']['key'], 'rec:text')
        self.assertEqual((data['text']['title'], data['text']['dock'], data['text']['action']), ('Ask by voice', 'Ask', 'rec-ask'))
        self.assertEqual((data['text']['saves'], data['text']['ctx'], data['text']['analyze']), (False, 0, False))
        self.assertTrue(data['text']['again'], 'Record again stays')
        self.assertEqual((data['text']['field'], data['text']['max']), ('Coffee 4.00 today, lunch', '200'))
        after = data['after']
        self.assertEqual((after['dialog'], after['rec'], after['voice'], after['runSheet']), (False, True, True, False))
        self.assertEqual((after['bubble'], after['field']), ('Coffee 4.00 today, lunch', ''), 'the composer empties as it does after a typed question')
        self.assertEqual((after['st'], after['answer'], after['sent']), ('example', True, 0))
        self.assertEqual(after['trace'], ['preparing', 'generating', 'validating'])
        self.assertEqual((after['drafts'], after['ledger']), (0, 0), 'a question creates no draft and no record')

    def test_ask_on_a_cloud_route_opens_the_review_request_with_the_spoken_question(self):
        data = browser(OPEN + """
open('openai'); speak();
click('rec-ask');
const review = {key: run('UI.sheet.key'), q: run('AIR.review.q'), state: aiSt(), sent: sentCount(), trace: aiTrace(), rec: run('REC.ai === null')};
click('ait-send');
console.log(JSON.stringify({review, trace: aiTrace(), st: aiSt(), sent: sentCount(), bubble: q('.aiq p')?.textContent, closed: !q('[role="dialog"]')}));
""")
        self.assertEqual(data['review'], {'key': 'ait:review', 'q': 'Coffee 4.00 today, lunch', 'state': 'idle', 'sent': 0, 'trace': [], 'rec': True})
        self.assertEqual(data['trace'], ['preparing', 'sending', 'generating', 'validating'])
        self.assertEqual((data['st'], data['sent'], data['bubble'], data['closed']), ('example', 1, 'Coffee 4.00 today, lunch', True))

    def test_a_cloud_route_shows_no_heard_marks_while_speaking(self):
        data = browser(OPEN + """
open('openai'); click('ai-voice'); click('rec-voice-start'); run('recVoiceAdvance(4)');
console.log(JSON.stringify({marks: qa('#rec-live mark').length, text: q('#rec-live')?.textContent}));
""")
        self.assertEqual((data['marks'], data['text']), (0, 'Coffee 4.00 today, lunch'))

    def test_closing_with_a_transcript_asks_the_usual_discard_question(self):
        data = browser(OPEN + """
open(); click('ai-voice'); click('close');
const idle = {dialog: !!q('[role="dialog"]')};
speak(); click('close');
const asked = {text: dialog(), keep: !!q('[data-action="keep-entry"]')};
click('discard-entry');
console.log(JSON.stringify({idle, asked, dialog: !!q('[role="dialog"]'), rec: run('REC.ai === null'), st: aiSt(), asked_q: run('UI.aiAsked || ""'), focus: focused()}));
""")
        self.assertEqual(data['idle'], {'dialog': False}, 'a sheet with no transcript closes without a question')
        self.assertIn('Discard this text?', data['asked']['text'])
        self.assertTrue(data['asked']['keep'])
        self.assertEqual((data['dialog'], data['rec'], data['st'], data['asked_q']), (False, True, 'idle', ''))

    def test_ask_with_an_empty_transcript_keeps_the_sheet_and_starts_nothing(self):
        data = browser(OPEN + """
open(); click('ai-voice'); click('rec-voice-start'); click('rec-voice-stop');
const grey = q('#rec-analyze')?.getAttribute('aria-disabled');
click('rec-ask');
console.log(JSON.stringify({grey, key: run('UI.sheet && UI.sheet.key'), ask: run('REC.ai && REC.ai.ask'), st: aiSt(), run: run('AIR.run === null')}));
""")
        self.assertEqual(data, {'grey': 'true', 'key': 'rec:text', 'ask': True, 'st': 'idle', 'run': True})

    def test_unavailable_voice_shows_the_explanation_with_question_fixes(self):
        data = browser(OPEN + """
open(); run('REC.panel.mic = "denied"'); click('ai-voice');
const denied = {key: run('UI.sheet.key'), title: title(), text: dialog(), actions: qa('[role="dialog"] [data-action]').map((x) => x.dataset.action), rec: run('REC.ai === null')};
click('rec-ask-type');
const typed = {dialog: !!q('[role="dialog"]'), focus: focused(), st: aiSt()};
run('REC.panel.mic = "ok"; REC.panel.speech = "unavailable"'); click('ai-voice');
const speech = {text: dialog(), actions: qa('[role="dialog"] [data-action]').map((x) => x.dataset.action)};
console.log(JSON.stringify({denied, typed, speech}));
""")
        self.assertEqual((data['denied']['key'], data['denied']['title'], data['denied']['rec']), ('rec:why', 'Ask by voice', True))
        self.assertIn('Microphone access is off for Veyrandi', data['denied']['text'])
        self.assertIn('st-na:Open Settings', data['denied']['actions'])
        self.assertIn('rec-ask-type', data['denied']['actions'])
        self.assertNotIn('Other ways to add', data['denied']['text'])
        self.assertNotIn('entry:Expense', data['denied']['actions'])
        self.assertEqual(data['typed'], {'dialog': False, 'focus': 'ai-query', 'st': 'idle'})
        self.assertIn('Speech recognition is not available', data['speech']['text'])
        self.assertEqual(data['speech']['actions'].count('rec-ask-type'), 1)

    def test_denying_the_microphone_prompt_keeps_the_question_explanation(self):
        data = browser(OPEN + """
open(); run('REC.panel.mic = "ask"'); click('ai-voice'); click('rec-voice-start');
const prompt = !!q('[data-action="rec-mic-deny"]');
click('rec-mic-deny');
console.log(JSON.stringify({prompt, key: run('UI.sheet.key'), title: title(), actions: qa('[role="dialog"] [data-action]').map((x) => x.dataset.action)}));
""")
        self.assertTrue(data['prompt'])
        self.assertEqual((data['key'], data['title']), ('rec:why', 'Ask by voice'))
        self.assertIn('rec-ask-type', data['actions'])
        self.assertNotIn('entry:Expense', data['actions'])

    def test_the_off_route_hides_the_microphone_with_the_composer(self):
        data = browser(OPEN + """
open('off');
console.log(JSON.stringify({mic: !!q('[data-action="ai-voice"]'), composer: !!q('.aicomp'), input: !!q('#ai-query')}));
""")
        self.assertEqual(data, {'mic': False, 'composer': False, 'input': False})

    def test_hidden_amounts_mask_the_transcript_and_the_question_bubble(self):
        data = browser(OPEN + """
open(); run('hiddenAmounts = true; render()'); click('ai-voice'); click('rec-voice-start'); run('recVoiceAdvance(4)');
const live = {marks: qa('#rec-live mark').length, text: q('#rec-live')?.textContent};
click('rec-voice-stop');
const dock = q('#rec-analyze')?.textContent.trim();
click('rec-ask');
const hidden = {bubble: q('.aiq p')?.textContent, run: run('AIR.run.q'), st: aiSt()};
run('hiddenAmounts = false; render()'); open(); speak(); click('rec-ask'); run("handleAction('privacy')");
console.log(JSON.stringify({live, dock, hidden, shown: {run: run('AIR.run.q'), bubble: q('.aiq p')?.textContent}}));
""")
        self.assertEqual(data['live']['marks'], 0)
        self.assertNotRegex(data['live']['text'], r'\d')
        self.assertEqual(data['dock'], 'Ask')
        self.assertEqual((data['hidden']['run'], data['hidden']['st']), ('Coffee 4.00 today, lunch', 'example'), 'the run receives the question')
        self.assertNotRegex(data['hidden']['bubble'], r'\d', 'a spoken amount does not stay on screen while amounts are hidden (aitKeep)')
        self.assertNotRegex(data['shown']['bubble'], r'\d', 'hiding amounts after the answer removes the spoken amount from the bubble')

    def test_russian_names_title_and_dock(self):
        data = browser(OPEN + """
open(); const name = q('[data-action="ai-voice"]')?.getAttribute('aria-label');
click('ai-voice'); const idle = title();
click('rec-voice-start'); run('recVoiceAdvance(4)'); click('rec-voice-stop');
const text = {title: title(), dock: q('#rec-analyze')?.textContent.trim(), saves: dialog().includes('Сохранится')};
console.log(JSON.stringify({name, idle, text}));
""", lang='ru')
        self.assertEqual(data['name'], 'Спросить голосом')
        self.assertEqual(data['idle'], 'Спросить голосом')
        self.assertEqual(data['text'], {'title': 'Спросить голосом', 'dock': 'Спросить', 'saves': False})


if __name__ == '__main__':
    unittest.main()
