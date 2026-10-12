"""Regressions for the widget findings (W1 to W6) of the P2 design audit of 2026-10-12."""
import pathlib
import re
import unittest

from test_mockup_design_audit_p1 import chrome_page

ROOT = pathlib.Path(__file__).resolve().parents[2]
MOCKUPS = ROOT / 'docs/design/mockups'
WIDGETS = MOCKUPS / 'widgets.html'
PALETTES = ('harbor', 'lagoon', 'verdant', 'twilight', 'copper')


def dark_tint_text(name):
    """The dark-palette --tint-text values that an artifact declares."""
    return dict(re.findall(r'\.app\.dark\[data-pal=(\w+)\]\{--tint-text:(#[0-9A-Fa-f]{6})\}', (MOCKUPS / name).read_text()))


class TintTextTokenTests(unittest.TestCase):
    """W1: the root mockup gives text in the tint a lighter dark-appearance step (--tint-text); widgets keep the same tokens."""

    MEASURE = """const app = document.querySelector('.app'), cs = getComputedStyle(app);
const tint = cs.getPropertyValue('--tint').trim(), tintText = cs.getPropertyValue('--tint-text').trim();
const probe = document.createElement('i'); probe.style.color = tint; app.appendChild(probe); const tintRGB = getComputedStyle(probe).color; probe.remove();
const offenders = [...app.querySelectorAll('*')].filter((el) => [...el.childNodes].some((n) => n.nodeType === 3 && n.textContent.trim())
  && el.closest('.look-color') && getComputedStyle(el).color === tintRGB).map((el) => el.className + ': ' + el.textContent.trim().slice(0, 30));
return {tintText, offenders};"""

    def test_widgets_declare_the_root_dark_tint_text_tokens(self):
        root = dark_tint_text('root-screens.html')
        self.assertEqual(set(root), set(PALETTES), 'the root mockup defines one value per palette')
        self.assertEqual(dark_tint_text('widgets.html'), root)

    def test_no_widget_text_uses_the_bare_dark_tint(self):
        root = dark_tint_text('root-screens.html')
        for pal in PALETTES:
            with self.subTest(pal=pal):
                data = chrome_page('widgets.html', f'mode=dark&pal={pal}&look=color&lock=amounts', self.MEASURE)
                self.assertEqual(data['tintText'].upper(), root[pal].upper())
                self.assertEqual(data['offenders'], [])


if __name__ == '__main__':
    unittest.main()
