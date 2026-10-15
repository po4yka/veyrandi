"""Follow-ups of the round 2 design audit lanes (2026-10-15): accessibility size overflow, sheet titles, life form builder, and screen names."""
import unittest

from test_root_mockup_signature import chrome_cases

SCREENS = ('overview', 'transactions', 'planning', 'capital', 'analytics')

# Text and controls that reach past the right edge of the scroll area make the page scroll sideways. A text node is measured by its range, because a long word overflows its own box.
OVERFLOW = """
const sc = document.getElementById('scroll'), box = sc.getBoundingClientRect();
const bad = [];
const chain = (el) => { const a = []; let p = el; while (p && p !== sc && a.length < 4) { a.push(p.tagName + '.' + (p.className.baseVal ?? p.className)); p = p.parentElement; } return a.join(' < '); };
const walker = document.createTreeWalker(sc, NodeFilter.SHOW_TEXT);
let node;
while ((node = walker.nextNode())) {
  if (!node.textContent.trim() || node.parentElement.closest('.vh')) continue;
  const range = document.createRange(); range.selectNodeContents(node);
  const r = range.getBoundingClientRect();
  if (r.width && r.right > box.right + 1) bad.push(Math.round(r.right - box.right) + ' ' + node.textContent.trim().slice(0, 30) + ' @ ' + chain(node.parentElement));
}
sc.querySelectorAll('svg, img, input, button, canvas').forEach((el) => { const r = el.getBoundingClientRect(); if (r.width && r.right > box.right + 1 && !el.closest('.vh')) bad.push(Math.round(r.right - box.right) + ' ' + el.tagName + ' @ ' + chain(el)); });
const chevrons = [...document.querySelectorAll('.stepper button')].map((b) => b.getBoundingClientRect());
return {over: sc.scrollWidth - sc.clientWidth, bad, chevrons: chevrons.map((r) => [Math.round(r.width * 10) / 10, Math.round(r.height * 10) / 10])};
"""


class AccessibilitySizeOverflowTests(unittest.TestCase):
    """R2S follow-up: no screen scrolls sideways at AX3 and AX5, and the period chevrons keep a 44 pt target."""

    def test_root_screens_do_not_scroll_sideways_at_accessibility_sizes(self):
        combos = [(screen, size, lang, profile) for screen in SCREENS for size in ('ax3', 'ax5') for lang in ('en', 'ru') for profile in ('large', 'compact')]
        results = chrome_cases([(f'screen={screen}&size={size}&lang={lang}&profile={profile}&frame=1', '', OVERFLOW) for screen, size, lang, profile in combos])
        for combo, data in zip(combos, results):
            with self.subTest(case=combo):
                self.assertEqual(data['bad'], [])
                self.assertLessEqual(data['over'], 1, 'the scroll area scrolls sideways')
                for width, height in data['chevrons']:
                    self.assertGreaterEqual(width, 44)
                    self.assertGreaterEqual(height, 44)


if __name__ == '__main__':
    unittest.main()
