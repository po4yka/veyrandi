"""Regressions for the calendar P2 findings (C1-C6) of the 2026-10-12 mockup design audit."""
import pathlib
import re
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


class RecordedTileTests(unittest.TestCase):
    """C3. Root `.g.tile`: a recorded row draws a 40 pt tile, radius 13, with the identity color mixed into the surface (14 % light, 22 % dark)."""

    MEASURE = """RECORDED.push({ id: 'record-x', space: 'personal', cur: 'EUR', kind: 'expense', accepted: true, d: 4, n: 'Typed name', c: 'uncat', v: 1, a: 'Everyday' }); render();
const rows = [...document.querySelectorAll('.dg .row')];
const mark = (name) => rows.find((r) => r.querySelector('.t').textContent === name).querySelector('.g');
const info = (el) => { const r = el.getBoundingClientRect(), cs = getComputedStyle(el), svg = el.querySelector('svg').getBoundingClientRect();
  return { cls: el.className, box: `${r.width}x${r.height}`, radius: cs.borderTopLeftRadius, bg: cs.backgroundColor, glyph: `${svg.width}x${svg.height}`, color: getComputedStyle(el.querySelector('svg')).color }; };
return { tiles: [...new Set(rows.map((r) => r.querySelector('.g').className))], grocery: info(mark('Supermarket')), netflix: info(mark('Netflix')), uncat: info(mark('Typed name')),
  fill2: getComputedStyle(document.querySelector('.app')).getPropertyValue('--fill2').trim() };"""

    @staticmethod
    def rgb(text):
        return [round(float(x) * (255 if 'srgb' in text else 1)) for x in re.findall(r'[\d.]+', text.split('(', 1)[1])[:3]]

    def test_recorded_rows_draw_the_root_identity_tile(self):
        for mode, surface, mix, groceries, label in (('light', 255, .14, (0, 133, 117), 'rgb(0, 0, 0)'), ('dark', 0, .22, (0, 218, 195), 'rgb(255, 255, 255)')):
            with self.subTest(mode=mode):
                data = chrome_page(NAME, f'mode={mode}&pal=harbor&view=recorded', self.MEASURE)
                self.assertEqual(sorted(data['tiles']), ['g tile', 'g tile logo', 'g tile neutral'])
                for key in ('grocery', 'netflix', 'uncat'):
                    self.assertEqual((data[key]['box'], data[key]['radius'], data[key]['glyph']), ('40x40', '13px', '22x22'), data[key])
                expected = [round(c * mix + surface * (1 - mix)) for c in groceries]
                for got, want in zip(self.rgb(data['grocery']['bg']), expected):
                    self.assertLessEqual(abs(got - want), 1, (data['grocery']['bg'], expected))
                self.assertEqual(data['uncat']['color'], label)


class MonthGridTests(unittest.TestCase):
    """C4. Root `.cal` and the root notes "Calendar tiles": 56 pt tiles (68 at xxL), a 30 pt disc in the item color, the weekday header in --label2,
    a planned day before today with no item is a dimmed inactive tile, and the selected tile is a toggle button with aria-pressed."""

    MEASURE = """const tile = (d) => document.querySelector(`.cal .c[data-day="${d}"]`);
const geo = () => ({ tile: tile(24).getBoundingClientRect().height, disc: tile(22).querySelector('.disc').getBoundingClientRect().width });
const L = geo();
const disc = getComputedStyle(tile(22).querySelector('.disc'));
const out = { L, wd: getComputedStyle(document.querySelector('.cal .wd')).color,
  discBg: disc.backgroundColor,
  past: { cls: tile(3).className, disabled: tile(3).disabled, pressed: tile(3).getAttribute('aria-pressed'), label: tile(3).getAttribute('aria-label'), bg: getComputedStyle(tile(3)).backgroundColor },
  pastWithItem: tile(2).className, future: tile(25).className,
  selected: [...document.querySelectorAll('.cal .c[aria-pressed="true"]')].map((el) => el.dataset.day),
  ariaSelected: document.querySelectorAll('.cal [aria-selected]').length };
tile(28).click(); out.afterClick = [...document.querySelectorAll('.cal .c[aria-pressed="true"]')].map((el) => el.dataset.day);
S.view = 'recorded'; render(); out.recordedPast = tile(4).className;
S.size = 'xxL'; render(); out.xxL = geo();
return out;"""

    def test_month_grid_follows_the_root_tile_rule(self):
        data = chrome_page(NAME, 'mode=light&pal=harbor&view=planned&day=24', self.MEASURE)
        self.assertEqual(data['L'], {'tile': 56, 'disc': 30}, data)
        self.assertEqual(data['xxL'], {'tile': 68, 'disc': 34}, data)
        self.assertEqual(data['wd'], 'rgba(60, 60, 67, 0.6)')
        self.assertIn('color:var(--label2)', re.search(r'\n\.cal \.wd\{([^}]*)\}', (MOCKUPS / NAME).read_text()).group(1), 'the root header token')
        self.assertEqual(data['discBg'], 'rgb(229, 9, 20)', 'the Netflix disc keeps the brand color through --cc')
        self.assertEqual(data['past']['cls'], 'c past')
        self.assertTrue(data['past']['disabled'])
        self.assertIsNone(data['past']['pressed'])
        self.assertIn('past day', data['past']['label'])
        self.assertEqual(data['past']['bg'], 'rgba(0, 0, 0, 0)')
        self.assertNotIn('past', data['pastWithItem'])
        self.assertNotIn('past', data['future'])
        self.assertNotIn('past', data['recordedPast'], 'the past state belongs to the Planned view, as in root')
        self.assertEqual(data['selected'], ['24'])
        self.assertEqual(data['afterClick'], ['28'])
        self.assertEqual(data['ariaSelected'], 0, 'a button has no aria-selected state')


if __name__ == '__main__':
    unittest.main()
