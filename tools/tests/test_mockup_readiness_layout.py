"""Browser regressions for the native-readiness mockup audit."""
import unittest

from test_root_mockup_signature import chrome_cases


class OverviewTileGeometryTests(unittest.TestCase):
    def test_ipad_tile_values_fit_their_cards_at_both_text_sizes_and_languages(self):
        fragments = [f'profile={profile}&screen=overview&size={size}&lang={lang}&mode={mode}'
                     for profile in ('ipad11p', 'ipad11l', 'ipad13l')
                     for size, lang, mode in (('L', 'en', 'light'), ('L', 'ru', 'dark'), ('xxL', 'ru', 'dark'))]
        measure = """
const cards = [...document.querySelectorAll('.tiles .tile')];
return cards.map(card => { const box = card.getBoundingClientRect();
  return {name: card.getAttribute('aria-label'), width: box.width,
    overflow: [...card.querySelectorAll('.hero,.tile-left,.tile-ring,.tile-cats')].map(el => {
      const r = el.getBoundingClientRect();
      return Math.max(0, el.scrollWidth - el.clientWidth, r.right - box.right, box.left - r.left);
    })}; });
"""
        for fragment, cards in zip(fragments, chrome_cases([(f, '', measure) for f in fragments]), strict=True):
            self.assertEqual(len(cards), 6, fragment)
            for card in cards:
                self.assertLessEqual(max(card['overflow'], default=0), 2, (fragment, card))


if __name__ == '__main__':
    unittest.main()
