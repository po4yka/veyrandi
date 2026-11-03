"""Browser geometry keeps subscription chart captions outside their plotted content."""
import pathlib
import unittest
from unittest.mock import patch

import test_root_mockup_signature as chrome

MOCKUP = pathlib.Path(__file__).resolve().parents[2] / 'docs/design/mockups/upcoming-calendar.html'


class SubscriptionCaptionSpacingTests(unittest.TestCase):
    def test_cost_captions_follow_content_at_normal_and_large_type(self):
        setup = "S.view='planned'; RV.open='costs'; render();"
        measure = """
return {errors:window.__errors, captions:[...document.querySelectorAll('.rv-sheet .sv-key')].map(c=>{
  const before=c.previousElementSibling.getBoundingClientRect(), caption=c.getBoundingClientRect(), card=c.parentElement.getBoundingClientRect();
  return {section:c.closest('section').getAttribute('aria-label'), gap:caption.top-before.bottom,
    insetBottom:card.bottom-caption.bottom, insetLeft:caption.left-card.left, insetRight:card.right-caption.right,
    overflow:c.scrollWidth>c.clientWidth, margin:getComputedStyle(c).marginTop};
})};
"""
        variants = [(size, mode) for size in ('L', 'xxL') for mode in ('light', 'dark')]
        with patch.object(chrome, 'MOCKUP', MOCKUP):
            results = chrome.chrome_cases([(f'size={size}&mode={mode}', setup, measure) for size, mode in variants], keep_errors=True)
        for variant, data in zip(variants, results):
            with self.subTest(variant=variant):
                self.assertEqual(data['errors'], [])
                self.assertEqual(len(data['captions']), 1, 'only the comparison keeps a content caption; the marks carry direct labels')
                for caption in data['captions']:
                    self.assertGreaterEqual(caption['gap'], 8, caption)
                    self.assertGreaterEqual(caption['insetBottom'], 12, caption)
                    self.assertGreaterEqual(caption['insetLeft'], 16, caption)
                    self.assertGreaterEqual(caption['insetRight'], 16, caption)
                    self.assertFalse(caption['overflow'], caption)
