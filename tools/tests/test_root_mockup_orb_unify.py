"""One Thinking Orb for every text and voice run in the root mockup (unify-ai-processing-indicator; document runs show the scan sweep since adopt-document-scan-sweep). Markup and events only; the lifecycle is in orb_player_runtime.cjs."""
import pathlib
import re
import unittest

from test_root_mockup_records import AI_DEVICE, browser

SOURCE = pathlib.Path(__file__).resolve().parents[2] / 'docs/design/mockups/root-screens.html'


class OrbUnifyTests(unittest.TestCase):
    def test_text_card_and_file_runs_show_the_orb_and_no_bar(self):
        data = browser(AI_DEVICE + """
run('REC.sync = false');
click('add'); click('rec-method:text'); type('rec-text', 'coffee 4.50, taxi 12'); click('rec-analyze');
const grab = () => { const c = q('.rec-run canvas[data-thinking-orb]'); return {state: c?.dataset.thinkingOrb, size: c?.dataset.orbSize, hidden: c?.getAttribute('aria-hidden'), bar: !!q('.rec-bar'), role: q('.rec-run')?.getAttribute('role'), text: dialog(), stop: !!q('[data-action="rec-stop"]')}; };
const text = grab();
click('rec-stop'); click('close'); click('discard-entry');
click('add'); click('rec-method:file'); click('rec-file:invoice');
const file = grab();
console.log(JSON.stringify({text, file}));
""")
        run = data['text']
        self.assertEqual((run['state'], run['size'], run['hidden'], run['bar'], run['role']), ('breathing', '64', 'true', False, 'status'))
        self.assertIn('Reading your text', run['text'])
        self.assertTrue(run['stop'])
        # owner decision 2026-10-17 (DESIGN.md section 10): a document run shows the scan sweep on the document, not the orb (adopt-document-scan-sweep)
        file = data['file']
        self.assertEqual((file.get('state'), file['bar'], file['role']), (None, False, 'status'))  # JSON drops an undefined dataset value
        self.assertIn('Reading the file', file['text'])
        self.assertTrue(file['stop'])

    def test_voice_listening_shows_the_listening_orb_and_follows_the_words(self):
        data = browser(AI_DEVICE + """
run('REC.sync = false');
click('add'); click('rec-method:voice');
const idle = {canvas: !!q('.rec-disc canvas'), disc: q('.rec-disc')?.getAttribute('aria-hidden'), level: run('recVoiceLevel()')};
click('rec-voice-start'); click('rec-mic-allow');
const c = q('.rec-disc.live canvas[data-thinking-orb]');
const rest = run('recVoiceLevel()');
run('recVoiceAdvance(1)');
const heard = run('recVoiceLevel()');
run('REC.voice.heardAt -= 5000');
const faded = run('recVoiceLevel()');
const live = {state: c?.dataset.thinkingOrb, size: c?.dataset.orbSize, hidden: q('.rec-disc.live')?.getAttribute('aria-hidden'), timer: q('[role="timer"]')?.textContent, transcript: q('#rec-live')?.getAttribute('aria-live'), stop: !!q('[data-action="rec-voice-stop"]'), rest, heard, faded};
click('rec-voice-stop');
const after = {canvas: !!q('[data-thinking-orb]'), level: run('recVoiceLevel()')};
console.log(JSON.stringify({idle, live, after}));
""")
        self.assertEqual((data['idle']['canvas'], data['idle']['disc'], data['idle']['level']), (False, 'true', 0))
        self.assertEqual((data['live']['state'], data['live']['size'], data['live']['hidden']), ('listening', '64', 'true'))
        self.assertEqual((data['live']['transcript'], data['live']['stop']), ('polite', True))
        self.assertRegex(data['live']['timer'], r'^\d:\d\d$')
        self.assertEqual(data['live']['rest'], 0)
        self.assertGreater(data['live']['heard'], 0.5)
        self.assertEqual(data['live']['faded'], 0)
        self.assertEqual((data['after']['canvas'], data['after']['level']), (False, 0))

    def test_the_open_sheet_owns_the_one_active_indicator(self):
        data = browser(AI_DEVICE + """
run("S.screen = 'analytics'; render(); orbStart()");
const before = run("(() => { const t = orbTarget(); return {inDialog: !!t.canvas?.closest('[role=\\"dialog\\"]'), active: t.active}; })()");
run("REC.sync = false; handleAction('add')"); click('rec-method:text'); type('rec-text', 'coffee 4.50'); click('rec-analyze');
const sheet = run("(() => { const t = orbTarget(); return {inDialog: !!t.canvas?.closest('[role=\\"dialog\\"]'), active: t.active, pageCanvas: !!page.document.querySelector('.ai-page [data-thinking-orb]')}; })()".replace('page.document', 'document'));
click('rec-stop'); click('close'); click('discard-entry');
const back = run("(() => { const t = orbTarget(); return {inDialog: !!t.canvas?.closest('[role=\\"dialog\\"]'), active: t.active}; })()");
console.log(JSON.stringify({before, sheet, back}));
""")
        self.assertEqual(data['before'], {'inDialog': False, 'active': True})
        self.assertEqual(data['sheet'], {'inDialog': True, 'active': True, 'pageCanvas': True})
        self.assertEqual(data['back'], {'inDialog': False, 'active': True})

    def test_source_has_one_indicator_and_the_surface_ink(self):
        source = SOURCE.read_text()
        for gone in ['rec-pulse', "recGlyph('waveform')", 'role="progressbar" aria-busy']:
            self.assertNotIn(gone, source, gone)
        self.assertRegex(source, r'data-thinking-orb\][^{]*\{[^}]*color:var\(--ink\)', 'run canvases draw in the surface ink')
        self.assertIn('getComputedStyle(canvas).color', source, 'the adapter reads the canvas ink')
