"""Regressions for the P2 findings of the 2026-10-12 mockup design audit (shared tokens and root screens)."""
import pathlib
import re
import unittest

from test_mockup_design_audit_p1 import chrome_page
from test_root_mockup_p1 import browser
from test_root_mockup_signature import chrome_cases

ROOT = pathlib.Path(__file__).resolve().parents[2]
MOCKUPS = ROOT / 'docs/design/mockups'
ARTIFACTS = ['root-screens', 'upcoming-calendar', 'difference-card', 'card-use-cases', 'widgets']


def token_block(name, selector):
    css = '\n'.join(re.findall(r'<style[^>]*>(.*?)</style>', (MOCKUPS / f'{name}.html').read_text(), re.S))
    body = re.search(r'(?:^|\n|\})\s*' + re.escape(selector) + r'\s*\{([^}]*)\}', css).group(1)
    return {k: ' '.join(v.split()) for k, v in re.findall(r'(--[\w-]+)\s*:\s*([^;]+);?', body)}


class SharedTextTokenTests(unittest.TestCase):
    """visual-system.md and the index token table: secondary label .60; financial captions on the caption token."""

    SPEC = {'.app': {'--label2': 'rgba(60,60,67,.60)', '--lead-ink2': 'rgba(60,60,67,.60)', '--cap': 'rgba(60,60,67,.80)', '--lead-cap': 'rgba(60,60,67,.80)'},
            '.app.dark': {'--label2': 'rgba(235,235,245,.60)', '--lead-ink2': 'rgba(235,235,245,.60)', '--cap': 'rgba(235,235,245,.60)', '--lead-cap': 'rgba(235,235,245,.60)'}}

    def test_every_artifact_declares_the_same_text_tokens(self):
        for name in ARTIFACTS:
            for selector, expected in self.SPEC.items():
                with self.subTest(name=name, selector=selector):
                    block = token_block(name, selector)
                    self.assertEqual({k: block.get(k) for k in expected}, expected)

    def test_lead_caption_and_hero_currency_use_the_caption_color_in_every_lead_artifact(self):
        measure = """const out = {};
for (const sel of ['.lead .cap', '.lead .hero .cur']) { const el = document.querySelector(sel); out[sel] = el ? getComputedStyle(el).color : null; }
return out;"""
        for name, fragment in (('difference-card.html', 'mode=light&pal=harbor&lang=en'), ('card-use-cases.html', 'mode=light&pal=harbor&lang=en'),
                               ('upcoming-calendar.html', 'mode=light&pal=harbor')):
            with self.subTest(name=name):
                colors = chrome_page(name, fragment, measure)
                self.assertEqual(colors, {'.lead .cap': 'rgba(60, 60, 67, 0.8)', '.lead .hero .cur': 'rgba(60, 60, 67, 0.8)'})
        root = chrome_cases([('screen=planning&mode=light&pal=harbor', '', measure)])[0]
        self.assertEqual(root, {'.lead .cap': 'rgba(60, 60, 67, 0.8)', '.lead .hero .cur': 'rgba(60, 60, 67, 0.8)'})



class FeesOliveTests(unittest.TestCase):
    """Owner decision 2026-10-12 (DESIGN.md §9 retune rule): Fees moves from teal, 5–7° from the Harbor tint, to olive."""

    def test_every_artifact_and_reference_uses_the_olive_fees_color(self):
        for name in ARTIFACTS:
            with self.subTest(name=name):
                self.assertEqual(token_block(name, '.app')['--c-fees'], '#6A7B27')
                self.assertEqual(token_block(name, '.app.dark')['--c-fees'], '#BCD155')
        index = (ROOT / 'docs/design/index.html').read_text()
        self.assertIn("fees: ['#6A7B27', '#BCD155']", index)
        reference = (ROOT / '.agents/skills/ios-html-mockup/references/visual-system.md').read_text()
        self.assertIn('| Fees | #6A7B27 | #BCD155 | #57651A | #CFE56A |', reference)
        for path in [*(MOCKUPS / f'{n}.html' for n in ARTIFACTS), ROOT / 'docs/design/index.html']:
            self.assertNotRegex(path.read_text(), r'(?i)#02828F|#02D2E1', path.name)

    def test_token_matrix_reports_no_fees_hue_warning(self):
        import subprocess
        result = subprocess.run(['python3', str(ROOT / '.agents/skills/ios-html-mockup/scripts/token-matrix.py'), str(MOCKUPS / 'root-screens.html'), '--fail-only'],
                                capture_output=True, text=True, timeout=60)
        self.assertNotIn('--c-fees vs', result.stdout)


if __name__ == '__main__':
    unittest.main()
