"""Processing examples use real rendered controls without financial effects."""
import unittest

from test_root_mockup_actions import browser


class RootMockupOrbTests(unittest.TestCase):
    def test_processing_cancel_and_outcomes(self):
        result = browser("""
page.run("S.screen = 'analytics'; render()");
page.document.querySelector('[data-action="ai"]').click();
const start = page.document.querySelector('#panel [data-act="orb:start"]');
require('node:assert').ok(start, 'the review panel offers the processing example (P2 R12: no review control in the app layer)');
start.click();
const active = page.document.querySelector('.orb-status').textContent;
const canvas = page.document.querySelector('[data-thinking-orb]');
const hidden = canvas.getAttribute('aria-hidden');
page.document.querySelector('[data-action="orb-cancel"]').click();
const canceled = page.document.getElementById('scroll').textContent;
const removed = !page.document.querySelector('[data-thinking-orb]');
page.document.querySelector('#panel [data-act="orb:start"]').click();
page.document.querySelector('[data-act="orb:complete"]').click();
const completed = page.document.getElementById('scroll').textContent;
page.document.querySelector('#panel [data-act="orb:start"]').click();
page.document.querySelector('[data-act="orb:fail"]').click();
console.log(JSON.stringify({active, hidden, canceled, removed, completed,
 failed: page.document.getElementById('scroll').textContent}));
""")
        self.assertIn('Processing example', result['active'])
        self.assertEqual(result['hidden'], 'true')
        self.assertIn('Canceled. Nothing changed.', result['canceled'])
        self.assertTrue(result['removed'])
        self.assertIn('Fixture response', result['completed'])
        self.assertIn('Example failed. Nothing changed.', result['failed'])

    def test_all_states_sizes_locales_and_invalid_input(self):
        result = browser("""
page.run('orbStart()');
const states = ['working','searching','solving','listening','connecting','weaving','composing','breathing','shaping'];
const observed = [];
for (const lang of ['en','ru']) for (const state of states) for (const size of [20,64]) {
 page.run(`S.lang = '${lang}'; render()`);
 page.document.querySelector('[data-act="orb:' + state + '"]').click();
 page.document.querySelector('[data-act="orb:' + size + '"]').click();
 const canvas = page.document.querySelector('[data-thinking-orb]');
 observed.push({state:canvas.dataset.thinkingOrb, size:canvas.getAttribute('width'),
  text:page.document.querySelector('.orb-status').textContent});
}
page.run("orbReview('invalid'); orbReview('999'); render()");
console.log(JSON.stringify({observed, last:page.document.querySelector('[data-thinking-orb]').dataset.thinkingOrb}));
""")
        self.assertEqual(len(result['observed']), 36)
        self.assertEqual(result['last'], 'shaping')
        for item in result['observed']:
            self.assertIn(item['size'], ['20', '64'])
            self.assertNotRegex(item['text'], r'undefined|NaN')
        self.assertIn('Подготовка', result['observed'][-1]['text'])
        self.assertIn('Отмена', result['observed'][-1]['text'])

    def test_library_integrity_embedding_and_lifecycle(self):
        import hashlib
        import pathlib
        import subprocess
        root = pathlib.Path(__file__).resolve().parents[2]
        vendor = root / 'docs/design/vendor/thinking-orbs/engine.cjs'
        digest = (vendor.parent / 'engine.sha256').read_text().split()[0]
        self.assertEqual(hashlib.sha256(vendor.read_bytes()).hexdigest(), digest)
        for command in [['python3', 'tools/embed-thinking-orbs.py'],
                        ['node', 'tools/tests/orb_player_runtime.cjs']]:
            result = subprocess.run(command, cwd=root, capture_output=True, text=True, timeout=20)
            self.assertEqual(result.returncode, 0, result.stdout + result.stderr)

    def test_upstream_frames_are_finite_and_distinct(self):
        import pathlib
        import subprocess
        root = pathlib.Path(__file__).resolve().parents[2]
        script = r"""
const assert=require('node:assert/strict');
const engine=require('./docs/design/vendor/thinking-orbs/engine.cjs');
for(const size of [20,64]) {
 const patterns=new Set();
 for(const state of ['working','searching','solving','listening','connecting','weaving','composing','breathing','shaping']) {
  const {mode,speed,opts}=engine.resolvePreset(state,size);
  const a=engine.MODE_FRAMES[mode](size,0.8*speed,opts), b=engine.MODE_FRAMES[mode](size,1.6*speed,opts);
  assert.notDeepEqual(a,b,state+' must move');patterns.add(JSON.stringify(a));
  for(const frame of [a,b]) for(const dot of frame.dots) {
   for(const key of ['x','y','z','r','white']) assert.ok(Number.isFinite(dot[key]));
   assert.ok(dot.r>0 && dot.x-dot.r>=0 && dot.y-dot.r>=0 && dot.x+dot.r<=size && dot.y+dot.r<=size);
  }
 }
 assert.equal(patterns.size,9);
}
"""
        result = subprocess.run(['node', '-e', script], cwd=root, capture_output=True, text=True, timeout=20)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
