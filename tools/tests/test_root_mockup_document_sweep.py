"""Document runs show the scan sweep (adopt-document-scan-sweep): a receipt or a file run draws the document with one band and no orb; text keeps the orb.

Markup and events in the Node harness (tools/tests/mockup_runtime.cjs); the band motion itself is browser-only and recorded in the change evidence.
"""
import pathlib
import unittest

from test_root_mockup_records import AI_DEVICE, browser

SOURCE = pathlib.Path(__file__).resolve().parents[2] / 'docs/design/mockups/root-screens.html'
RESET = "run(\"UI.page = null; UI.sheet = null; UI.menu = null; S.screen = 'transactions'; render()\");"
GRAB = """
const grab = () => ({
  band: !!q('[role="dialog"] .rec-scan .rec-sweep'), still: !!q('[role="dialog"] .rec-sweep.still'),
  doc: q('[role="dialog"] .rec-scan .rec-receipt') ? 'receipt' : q('[role="dialog"] .rec-scan .rec-doc') ? 'doc' : null,
  decorative: q('[role="dialog"] .rec-scan')?.getAttribute('aria-hidden'),
  orb: !!q('[role="dialog"] canvas[data-thinking-orb]'), status: q('[role="dialog"] .rec-run')?.textContent.trim() || null,
  role: q('[role="dialog"] .rec-run')?.getAttribute('role'), stop: !!q('[role="dialog"] [data-action="rec-stop"]'),
});
"""


class DocumentSweepTests(unittest.TestCase):
    def test_a_file_run_shows_the_band_on_a_document_card_and_no_orb(self):
        data = browser(AI_DEVICE + GRAB + """
run('REC.sync = false');
click('add'); click('rec-method:file'); click('rec-file:invoice');
const running = grab();
click('rec-stop');
const stopped = grab();
console.log(JSON.stringify({running, stopped}));
""")
        self.assertEqual(data['running'], {'band': True, 'still': False, 'doc': 'doc', 'decorative': 'true', 'orb': False, 'status': 'Reading the file', 'role': 'status', 'stop': True})
        self.assertFalse(data['stopped']['band']); self.assertFalse(data['stopped']['stop'])

    def test_a_receipt_run_shows_the_band_on_the_receipt_sketch(self):
        data = browser(AI_DEVICE + GRAB + RESET + """
run('REC.sync = false');
click('add'); click('rec-method:receipt'); run("recPanel('rcp-clear')"); click('rec-rcp-photo:library'); click('rec-rcp-use');
console.log(JSON.stringify(grab()));
""")
        self.assertEqual(data, {'band': True, 'still': False, 'doc': 'receipt', 'decorative': 'true', 'orb': False, 'status': 'Reading the receipt', 'role': 'status', 'stop': True})

    def test_reduce_motion_keeps_the_band_still_at_forty_percent(self):
        data = browser(AI_DEVICE + GRAB + """
run("REC.sync = false; S.motion = 'reduced'");
click('add'); click('rec-method:file'); click('rec-file:invoice');
console.log(JSON.stringify(grab()));
""")
        self.assertEqual((data['band'], data['still'], data['orb']), (True, True, False))
        self.assertIn('.rec-sweep.still{top:calc(40% - 12px)}', SOURCE.read_text())

    def test_the_text_card_keeps_the_orb_and_has_no_band(self):
        data = browser(AI_DEVICE + GRAB + """
run('REC.sync = false');
click('add'); click('rec-method:text'); type('rec-text', 'coffee 4.50'); click('rec-analyze');
console.log(JSON.stringify(grab()));
""")
        self.assertEqual((data['band'], data['orb'], data['status']), (False, True, 'Reading your text'))

    def test_russian_status_names_the_file(self):
        data = browser(AI_DEVICE + GRAB + """
run('REC.sync = false');
click('add'); click('rec-method:file'); click('rec-file:invoice');
console.log(JSON.stringify(grab()));
""", lang='ru')
        self.assertEqual((data['band'], data['status']), (True, 'Читаю файл'))

    def test_source_mounts_the_band_through_the_motion_module(self):
        source = SOURCE.read_text()
        self.assertIn('function recSweepMount()', source)
        self.assertRegex(source, r'recSweepMount\(\);', 'render mounts the band next to the orb player')
        self.assertIn("iterations: Infinity", source)
        self.assertRegex(source, r'MO\.running\.add\(run\)', 'the next render cancels the band with moCancel')
        self.assertNotRegex(source, r'rec-sweep[^}]*gradient', 'a hard-edged band (DESIGN.md section 9)')


if __name__ == '__main__':
    unittest.main()
