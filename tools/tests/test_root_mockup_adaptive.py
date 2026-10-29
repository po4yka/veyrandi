"""Adaptive review controls and fit policy; no browser layout is simulated."""
import json
import os
import pathlib
import subprocess
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
MOCKUP = pathlib.Path(os.environ.get('MOCKUP_PATH', ROOT / 'docs/design/mockups/root-screens.html'))
RUNTIME = ROOT / 'tools/tests/mockup_runtime.cjs'


def run_script(script):
    code = f"const {{loadMockup}} = require({json.dumps(str(RUNTIME))}); const p = loadMockup({json.dumps(str(MOCKUP))}); p.run('render()'); {script}"
    result = subprocess.run(['node', '-e', code], capture_output=True, text=True, timeout=20)
    if result.returncode:
        raise AssertionError(result.stderr + result.stdout)
    return json.loads(result.stdout)


class RootMockupAdaptiveTests(unittest.TestCase):
    def test_compact_is_a_real_content_width_and_keeps_scroll(self):
        result = run_script("""
p.document.getElementById('scroll').scrollTop = 240;
p.document.querySelector('[data-act="profile:compact"]').click();
const device = p.document.querySelector('.device');
const compact = {profile:device.dataset.profile, style:device.getAttribute('style'), scroll:p.document.getElementById('scroll').scrollTop, hash:p.location.hash};
p.document.querySelector('[data-act="profile:large"]').click();
console.log(JSON.stringify({compact, large:p.document.querySelector('.device').getAttribute('style'), hash:p.location.hash}));
""")
        self.assertEqual(result['compact']['profile'], 'compact')
        self.assertIn('--screen-w:375px', result['compact']['style'])
        self.assertIn('--screen-h:812px', result['compact']['style'])
        self.assertEqual(result['compact']['scroll'], 240)
        self.assertIn('profile=compact', result['compact']['hash'])
        self.assertIn('--screen-w:440px', result['large'])
        self.assertNotIn('profile=', result['hash'])

    def test_supported_profile_hash_and_invalid_values(self):
        result = run_script("""
const output = [];
for (const profile of ['compact', 'large', '__proto__', '<img data-injected="yes">']) {
  p.run("S.profile='large'");
  p.location.hash = '#' + new URLSearchParams({profile, screen:'planning', lang:'ru', size:'xxL'});
  p.run('readHash(); render()');
  output.push({profile:p.document.querySelector('.device').dataset.profile, title:p.document.querySelector('.trow h1').textContent, hash:p.location.hash, injected:!!p.document.querySelector('[data-injected]')});
}
console.log(JSON.stringify(output));
""")
        self.assertEqual([x['profile'] for x in result], ['compact', 'large', 'large', 'large'])
        self.assertTrue(all(x['title'] == 'Планирование' and not x['injected'] for x in result))
        self.assertNotIn('__proto__', result[2]['hash'])
        self.assertNotIn('img', result[3]['hash'])

    def test_chip_fit_includes_punctuation_and_keeps_exact_boundary(self):
        result = run_script("""
console.log(JSON.stringify(p.run('[chipFitsLine(200, 196, 4), chipFitsLine(200, 197, 4), chipFitsLine(0, 196, 4), chipFitsLine(200, NaN, 4)]')));
""")
        self.assertEqual(result, [True, False, False, False])

    def test_adaptive_rules_do_not_truncate_names_and_grow_controls(self):
        source = MOCKUP.read_text()
        css = source.split('<style>')[1].split('</style>')[0]
        self.assertEqual([line[:20] for line in css.splitlines() if 'text-overflow:ellipsis' in line], ['.toolbar .ttl b{font', '.toolbar .ttl small{'], 'critical text must wrap; only the inline toolbar title and its one-line space subtitle may end in an ellipsis, as a native inline title does')
        self.assertIn('width:var(--screen-w)', css)
        self.assertIn('grid-template-columns:260px minmax(0,1fr) 330px', css)
        self.assertIn('@media(max-width:1100px)', css)
        self.assertIn('.chip.plain', css)
        self.assertIn('ResizeObserver', source)
        self.assertIn('document.fonts.ready', source)
        self.assertIn('.app.xl .trow .tt{flex-basis:100%}', css)
        self.assertIn('.seg{height:auto;min-height:32px', css)  # the track grows with the text; visual-system.md track 32 pt
        self.assertIn('.seg button::after{content:"";position:absolute;left:0;right:0;top:-8px;bottom:-8px}', css)  # 28 + 16 = 44 pt hit area
        self.assertIn('.app.xl .ftoken,.app.xl .ftoken button{min-height:44px', css)


    def test_chip_refit_keeps_the_sentence_without_resize_delivery_errors(self):
        from test_root_mockup_signature import chrome_cases

        data = chrome_cases([(
            'profile=compact&screen=overview&lang=en&size=ax5&motion=reduced&frame=1',
            """
const click = action => document.querySelector(`button[data-action="${action}"]`).click();
click('st-open'); click('st-page:privacy'); click('sheet-back'); click('close');
""",
            """
const sentence = document.querySelector('.sent'), chip = sentence.querySelector('.chip');
return {errors: window.__errors, text: sentence.textContent.replace(/\s+/g, ' ').trim(),
  chip: chip.textContent.trim(), capsule: !chip.classList.contains('plain'),
  width: chip.getBoundingClientRect().width, room: sentence.clientWidth};
""",
        )], keep_errors=True)[0]
        self.assertEqual(data['errors'], [])
        self.assertEqual(data['text'], 'You earned €3,410.00 and spent ≈ €1,378.22. The largest share went to Housing: €752.50.')
        self.assertEqual(data['chip'], 'Housing')
        self.assertTrue(data['capsule'])
        self.assertGreater(data['width'], 0)
        self.assertLessEqual(data['width'], data['room'])


if __name__ == '__main__':
    unittest.main()
