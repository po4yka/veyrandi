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


WORDS = """
const words = (root) => {
  const broken = [];
  const walker = document.createTreeWalker(root, NodeFilter.SHOW_TEXT);
  for (let t = walker.nextNode(); t; t = walker.nextNode()) {
    for (const m of t.textContent.matchAll(/\\S+/g)) {
      const r = document.createRange(); r.setStart(t, m.index); r.setEnd(t, m.index + m[0].length);
      if (r.getClientRects().length > 1) broken.push(m[0]);
    }
  }
  return broken;
};"""


class SheetTitleTests(unittest.TestCase):
    """DESIGN.md section 11: a sheet title wraps between words and never inside a word; one word that does not fit shrinks to 0.7."""

    def test_sheet_title_never_breaks_a_word_and_fits_its_line(self):
        combos = [(size, lang, profile) for size in ('xxL', 'ax3', 'ax5') for lang in ('en', 'ru') for profile in ('large', 'compact')]
        results = chrome_cases([(f'screen=overview&size={size}&lang={lang}&profile={profile}&motion=reduced&frame=1', "document.querySelector('[data-action=\"add\"]').click();", WORDS + """
const h2 = document.querySelector('[role="dialog"] .nav h2'), cs = getComputedStyle(h2);
return {text: h2.textContent.trim(), hyphens: cs.hyphens, wrap: cs.overflowWrap, broken: words(h2), fits: h2.scrollWidth <= h2.clientWidth + 1,
  ratio: parseFloat(cs.fontSize) / parseFloat(h2.dataset.size || cs.fontSize)};""") for size, lang, profile in combos])
        for combo, data in zip(combos, results):
            with self.subTest(case=combo):
                self.assertIn(data['hyphens'], ('none', 'manual'))
                self.assertEqual(data['wrap'], 'normal')
                self.assertEqual(data['broken'], [])
                self.assertTrue(data['fits'], 'a title wider than its line shrinks to fit')
                self.assertGreaterEqual(data['ratio'], 0.69)


if __name__ == '__main__':
    unittest.main()
