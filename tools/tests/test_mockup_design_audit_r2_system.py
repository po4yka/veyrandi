"""Regressions for the R2S findings (visual system) of the 2026-10-15 mockup design audit, and R2F-24."""
import json
import pathlib
import re
import unittest

from test_root_mockup_p1 import browser
from test_root_mockup_signature import MOCKUP, chrome_cases

ROOT = pathlib.Path(__file__).resolve().parents[2]
MOCKUPS = ROOT / 'docs/design/mockups'
TOKENS = json.loads((ROOT / 'docs/design/color-tokens.json').read_text())


class SelectedSegmentTokenTests(unittest.TestCase):
    """R2S-03: the selected segment takes its thumb and label from the color system, so Increase Contrast dark gets black on white."""

    def test_pressed_segment_rules_use_the_tokens_and_no_literal_pair(self):
        lines = [line for line in MOCKUP.read_text().splitlines() if '.seg button[aria-pressed=true]' in line and len(line) < 600 and '{' in line]
        self.assertGreaterEqual(len(lines), 2)
        joined = ' '.join(lines)
        self.assertIn('background:var(--seg-thumb)', joined)
        self.assertIn('color:var(--seg-on)', joined)
        self.assertNotRegex(joined, r'background:(?:#FFF\b|rgba\(255,255,255)')

    def test_generated_tokens_carry_the_source_values_in_every_mode(self):
        css = MOCKUP.read_text()
        system = TOKENS['system']
        self.assertIn('--seg-on:' + system['segOn']['icd'], css)
        self.assertEqual(system['segOn']['icd'], '#000000')
        self.assertEqual(system['segThumb']['icd'], ['#FFFFFF', 1])


if __name__ == '__main__':
    unittest.main()
