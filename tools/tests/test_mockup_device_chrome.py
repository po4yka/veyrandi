"""Regressions for the iPhone 18 Pro Max device chrome audit of 2026-10-13 (iOS 27)."""
import pathlib
import re
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
MOCKUPS = ROOT / 'docs/design/mockups'
FRAMES = ('root-screens.html', 'upcoming-calendar.html', 'widgets.html')


def source(name):
    return (MOCKUPS / name).read_text()


def rule(text, selector):
    """Return the declarations of the first rule whose selector is exactly `selector`."""
    found = re.search(r'(?:^|[}\s])' + re.escape(selector) + r'\{([^}]*)\}', text, re.MULTILINE)
    assert found, selector
    return found.group(1)


def px(declarations, prop):
    found = re.search(r'(?:^|;)' + re.escape(prop) + r':([\d.]+)px', declarations)
    assert found, (prop, declarations)
    return float(found.group(1))


class IslandTests(unittest.TestCase):
    def frame_island(self):
        sizes = {(px(rule(source(n), '.island'), 'width'), px(rule(source(n), '.island'), 'height')) for n in FRAMES}
        self.assertEqual(len(sizes), 1, sizes)
        return sizes.pop()

    def test_live_activity_sensor_gap_matches_the_frame_island(self):
        width, height = self.frame_island()
        for name, selector in (('widgets.html', '.sy-isl-s'), ('card-use-cases.html', '.ucy-isl-s')):
            with self.subTest(name=name):
                gap = rule(source(name), selector)
                self.assertEqual((px(gap, 'width'), px(gap, 'height')), (width, height))

    def test_notes_name_the_island_size_as_an_estimate(self):
        for name in ('widgets.html', 'card-use-cases.html'):
            with self.subTest(name=name):
                text = source(name)
                self.assertEqual(text.count('126 pt'), 0, 'old 126 pt island text')
                self.assertGreater(text.count('94.67 pt sensor gap (estimate)'), 0, 'estimate note')
        reference = (ROOT / '.agents/skills/ios-html-mockup/references/visual-system.md').read_text()
        self.assertRegex(reference, r'\| Dynamic Island \| 94\.67 x 36\.67 at \(172\.67, 14\), radius 18\.33 \(estimate\)')


class HardwareControlTests(unittest.TestCase):
    BUTTONS = (('l', 186, 41.7), ('l', 258.6, 67.6), ('l', 344.3, 67.6), ('r', 281.8, 106.9), ('r cc', 623.4, 103.2))

    def test_every_iphone_frame_draws_the_five_hardware_controls(self):
        for name in FRAMES:
            with self.subTest(name=name):
                text = source(name)
                drawn = re.findall(r'<span class="btn (l|r|r cc)" style="top:([\d.]+)px;height:([\d.]+)px"', text)
                self.assertEqual(sorted((s, float(t), float(h)) for s, t, h in drawn), sorted(self.BUTTONS))
                self.assertIn('right:', rule(text, '.device .btn.cc'))
        self.assertIn('Camera Control', (ROOT / '.agents/skills/ios-html-mockup/references/visual-system.md').read_text())


if __name__ == '__main__':
    unittest.main()
