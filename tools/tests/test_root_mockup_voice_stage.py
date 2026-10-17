"""The Voice sheet as a stage with heard highlights (refine-voice-entry-stage, audit AV-15, AV-17, AV-18)."""
import unittest

from test_root_mockup_records import AI_DEVICE, browser

OPEN = "run('REC.sync = false; REC.panel.mic = \"ok\"'); click('add'); click('rec-method:voice');"
STAGE = "const stage = () => { const d = q('.rec-disc'); return d ? {tag: d.tagName, action: d.dataset.action || null, hidden: d.getAttribute('aria-hidden'), orb: !!d.querySelector('canvas[data-thinking-orb=\"listening\"]')} : null; };"


class VoiceStageTests(unittest.TestCase):
    def test_one_start_control_captions_marks_and_count(self):
        data = browser(AI_DEVICE + OPEN + STAGE + """
const idle = {stage: stage(), caption: q('.rec-time')?.textContent, dock: q('#rec-voice-go')?.textContent, action: q('#rec-voice-go')?.dataset.action, starts: qa('[data-action="rec-voice-start"]').length};
click('rec-voice-start'); run('recVoiceAdvance(4)');
const live = {stage: stage(), timer: q('[role="timer"]')?.textContent, timerClass: q('[role="timer"]')?.getAttribute('class'), marks: qa('#rec-live mark.rec-heard').map((m) => m.textContent), text: q('#rec-live')?.textContent};
click('rec-voice-stop');
const after = {dock: q('#rec-analyze')?.textContent.replace(/\\s+/g, ' ').trim(), value: run('REC.ai.text')};
console.log(JSON.stringify({idle, live, after}));
""")
        self.assertEqual(data['idle']['stage'], {'tag': 'DIV', 'action': None, 'hidden': 'true', 'orb': False})
        self.assertEqual(data['idle']['caption'], 'Say what you paid, when, and how much')
        self.assertEqual((data['idle']['dock'], data['idle']['action'], data['idle']['starts']), ('Start', 'rec-voice-start', 1))
        self.assertEqual(data['live']['stage'], {'tag': 'DIV', 'action': None, 'hidden': 'true', 'orb': True})
        self.assertRegex(data['live']['timer'], r'^\d:\d\d$')
        self.assertIn('cap', data['live']['timerClass'])
        self.assertEqual(data['live']['marks'], ['4.00', 'today'])
        self.assertEqual(data['live']['text'], 'Coffee 4.00 today, lunch')
        self.assertEqual(data['after']['dock'], 'Analyze · 1 heard')

    def test_cloud_route_hidden_amounts_and_russian(self):
        data = browser(OPEN.replace("run('REC.sync", "run(\"ST.ai.route = 'openai'; ST.ai.keys.openai = 'sk-1'; ST.ai.ask = false\"); run('REC.sync") + STAGE + """
click('rec-voice-start'); run('recVoiceAdvance(4)');
const cloud = {marks: qa('#rec-live mark').length, text: q('#rec-live')?.textContent};
click('rec-voice-stop');
const cloudDock = q('#rec-analyze')?.textContent.trim();
click('close'); click('discard-entry');
run("ST.ai.route = 'device'; hiddenAmounts = true; render()");
click('add'); click('rec-method:voice'); click('rec-voice-start'); run('recVoiceAdvance(4)');
const hidden = {marks: qa('#rec-live mark').length, text: q('#rec-live')?.textContent};
click('rec-voice-stop');
const hiddenDock = q('#rec-analyze')?.textContent.replace(/\\s+/g, ' ').trim();
console.log(JSON.stringify({cloud, cloudDock, hidden, hiddenDock}));
""")
        self.assertEqual((data['cloud']['marks'], data['cloudDock']), (0, 'Analyze'))
        self.assertEqual(data['cloud']['text'], 'Coffee 4.00 today, lunch')
        self.assertEqual(data['hidden']['marks'], 0)
        self.assertNotRegex(data['hidden']['text'], r'\d')
        self.assertEqual(data['hiddenDock'], 'Analyze · 1 heard')
        ru = browser(AI_DEVICE + OPEN + "console.log(JSON.stringify({caption: q('.rec-time')?.textContent}));", lang='ru')
        self.assertEqual(ru['caption'], 'Скажите, что вы оплатили, когда и сколько')
