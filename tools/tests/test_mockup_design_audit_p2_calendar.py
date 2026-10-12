"""Regressions for the calendar P2 findings (C1-C6) of the 2026-10-12 mockup design audit."""
import pathlib
import unittest

from test_mockup_design_audit_p1 import chrome_page
from test_mockup_design_audit_p2 import token_block

ROOT = pathlib.Path(__file__).resolve().parents[2]
MOCKUPS = ROOT / 'docs/design/mockups'
NAME = 'upcoming-calendar.html'
TINT_TEXT = {'harbor': '#5FBFCD', 'lagoon': '#8FA3FF', 'verdant': '#8CC7A8', 'twilight': '#B3A6FF', 'copper': '#E09A7E'}


class TintTextTests(unittest.TestCase):
    """C1. Root: dark palettes define --tint-text, and tint-colored text reads it; the dark tints are 3.1-3.9:1 as text."""

    MEASURE = """const color = (sel) => { const el = document.querySelector(sel); return el ? getComputedStyle(el).color : null; };
const out = {};
subscriptionPreset('pick'); render(); out.review = color('.grp .cell.act .k');
subscriptionPreset('found'); render(); out.link = color('.fnd .nsub .link');
subscriptionPreset('saved'); render(); out.another = color('.saved .btn-secondary');
subscriptionPreset(''); RV.open = 'review'; render(); out.use = color('[data-rv-use$=":yes"]'); out.no = color('[data-rv-use$=":no"]');
return out;"""

    def test_every_dark_palette_declares_the_root_tint_text(self):
        for pal, value in TINT_TEXT.items():
            with self.subTest(pal=pal):
                self.assertEqual(token_block(NAME[:-5], f'.app.dark[data-pal={pal}]').get('--tint-text'), value)

    def test_tint_text_uses_the_text_token_in_dark_and_the_tint_in_light(self):
        dark = chrome_page(NAME, 'mode=dark&pal=twilight', self.MEASURE)
        self.assertEqual(set(dark.values()), {'rgb(179, 166, 255)'}, dark)
        light = chrome_page(NAME, 'mode=light&pal=twilight', self.MEASURE)
        self.assertEqual(set(light.values()), {'rgb(101, 84, 192)'}, light)


class PlannedRingTests(unittest.TestCase):
    """C2. Root `.g.ring`: a 40 pt ring with a 22 pt glyph in the 40 pt mark column; a neutral item uses `--neutral`."""

    MEASURE = """const box = (el) => { const r = el.getBoundingClientRect(); return [Math.round(r.width * 100) / 100, Math.round(r.height * 100) / 100]; };
const rows = [...document.querySelectorAll('.dg .row')];
const ring = (name) => rows.find((r) => r.querySelector('.t').textContent === name).querySelector('.g');
return {
  rings: [...new Set(rows.map((r) => box(r.querySelector('.g')).join('x')))],
  glyphs: [...new Set(rows.map((r) => box(r.querySelector('.g svg')).join('x')))],
  textLeft: [...new Set(rows.map((r) => Math.round(r.querySelector('.tx').getBoundingClientRect().left - r.getBoundingClientRect().left)))],
  netflix: getComputedStyle(ring('Netflix')).boxShadow,
  loan: getComputedStyle(ring('Family loan')).boxShadow,
  neutral: getComputedStyle(document.querySelector('.app')).getPropertyValue('--neutral').trim(),
};"""

    def test_planned_rows_draw_the_root_ring_and_align(self):
        for mode, neutral in (('light', 'rgb(108, 108, 112)'), ('dark', 'rgb(152, 152, 157)')):
            with self.subTest(mode=mode):
                data = chrome_page(NAME, f'mode={mode}&pal=harbor&view=planned', self.MEASURE)
                self.assertEqual(data['rings'], ['40x40'], data)
                self.assertEqual(data['glyphs'], ['22x22'], data)
                self.assertEqual(data['textLeft'], [54], data)
                self.assertIn('1.5px', data['netflix'])
                self.assertTrue(data['loan'].startswith(neutral), data['loan'])


if __name__ == '__main__':
    unittest.main()
