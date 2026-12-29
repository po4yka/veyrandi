"""The symbol generator draws stroked 24-unit icons into the SF Symbols template."""
import importlib.util
import pathlib
import subprocess
import tempfile
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
SPEC = importlib.util.spec_from_file_location("lucide_symbol", ROOT / "tools/lucide_symbol.py")
lucide_symbol = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(lucide_symbol)


def icon(content):
    return f'<svg xmlns="http://www.w3.org/2000/svg" stroke-width="2">{content}</svg>'


class LucideSymbolTests(unittest.TestCase):
    def test_documented_command_writes_a_symbol_template(self):
        with tempfile.TemporaryDirectory() as directory:
            source = pathlib.Path(directory) / "icon.svg"
            source.write_text(icon('<path d="M4 7h16"/>'))
            result = subprocess.run(
                [str(ROOT / "tools/lucide_symbol.py"), "--thread", str(source), "Lucide test"],
                capture_output=True, text=True, check=True, timeout=10,
            )
        self.assertIn("Template v.4.0", result.stdout)
        self.assertIn(">Lucide test<", result.stdout)

    def test_box_maps_to_the_cap_height_middle(self):
        self.assertEqual(lucide_symbol.path_data([[(0, 12), (24, 0)]]), "M0.00 -35.23 L86.40 -78.43 Z")

    def test_unsupported_drawings_are_rejected(self):
        for content in (
            "", '<rect width="4" height="4" rx="1" ry="2"/>', '<g fill="none"><path d="M4 7h16"/></g>',
            '<path transform="scale(2)" d="M4 7h16"/>', '<path fill="red" d="M4 7h16"/>',
            '<path stroke="none" d="M4 7h16"/>', '<path d="M0 0 T2 2"/>', '<path d="M0 0 C1 1 2 2"/>',
            '<path d="M0 0 #4 4"/>', '<path d="M0 0 A2 2 0 0 7 4 4"/>',
        ):
            with self.subTest(content), self.assertRaises(ValueError):
                lucide_symbol.template(icon(content), "test")

    def test_packed_arc_flags_are_separate_values(self):
        spaced = lucide_symbol.flatten("M3 12a9 9 0 0 1 9-9h2")
        for packed in ("M3 12a9 9 0 019-9h2", "M3 12a9 9 0 0 19-9h2"):
            self.assertEqual(lucide_symbol.flatten(packed), spaced)

    def test_short_line_has_no_strip_of_light(self):
        for path, lit in (("M4 12h2.9", False), ("M4 12h.01", False), ("M4 12h3.1", True)):
            with self.subTest(path):
                _, strip = lucide_symbol.fields(lucide_symbol.elements(icon(f'<path d="{path}"/>')), True)
                self.assertEqual(max(strip) > 0, lit)

    def test_rectangle_is_a_closed_path_with_round_corners(self):
        (lines, _, _), = lucide_symbol.elements(icon('<rect x="3" y="7" width="18" height="4" rx="1"/>'))
        (same, _, _), = lucide_symbol.elements(icon(
            '<path d="M4 7H20A1 1 0 0 1 21 8V10A1 1 0 0 1 20 11H4A1 1 0 0 1 3 10V8A1 1 0 0 1 4 7Z"/>'))
        self.assertEqual(lines, same)

    def test_line_and_polyline_are_open_paths(self):
        for shape, path in (
            ('<line x1="4" x2="20" y1="7" y2="9"/>', "M4 7L20 9"),
            ('<polyline points="3.29 7 12 12 20.71 7"/>', "M3.29 7L12 12L20.71 7"),
        ):
            with self.subTest(shape):
                (lines, _, _), = lucide_symbol.elements(icon(shape))
                self.assertEqual(lines, lucide_symbol.flatten(path))

    def test_quadratic_curve_passes_through_its_middle(self):
        line, = lucide_symbol.flatten("M0 0Q4 8 8 0")
        self.assertAlmostEqual(line[8][0], 4)
        self.assertAlmostEqual(line[8][1], 4)

    def test_template_has_three_variants_with_margins(self):
        text = lucide_symbol.template(icon('<path d="M4 7h16"/>'), "test")
        for variant in ("Ultralight-S", "Regular-S", "Black-S"):
            self.assertIn(f'<g id="{variant}"', text)
            self.assertIn(f'id="left-margin-{variant}"', text)
            self.assertIn(f'id="right-margin-{variant}"', text)
        self.assertNotIn("secondary", text)

    def test_a_thread_has_a_strip_of_light_inside_the_line(self):
        text = lucide_symbol.template(icon('<path d="M4 7h16"/>'), "test", thread=True)
        self.assertEqual(text.count("hierarchical-0:primary"), 3)
        self.assertEqual(text.count("hierarchical-1:secondary"), 3)
        self.assertNotIn('d=""', text)

    def test_a_line_parallel_to_the_light_keeps_its_strip(self):
        drawing = lucide_symbol.elements(icon('<path d="m14 16-4-7"/>'))
        _, strip = lucide_symbol.fields(drawing, True)
        row = round((12.5 + lucide_symbol.MARGIN) / lucide_symbol.STEP) * lucide_symbol.SIDE
        self.assertGreater(max(strip[row:row + lucide_symbol.SIDE]), 0)

    def test_a_solid_shape_without_a_stroke_is_filled(self):
        shape = '<path fill="currentColor" stroke-width="0" d="M8 8H16V16H8Z"/>'
        body, _ = lucide_symbol.fields(lucide_symbol.elements(icon(shape)), False)
        self.assertAlmostEqual(abs(sum(map(lucide_symbol.area, lucide_symbol.outline(body)))), 64, delta=0.5)

    def test_the_flat_symbols_match_their_drawings(self):
        symbols = ROOT / "Sources/VeyrandiPresentation/Resources/Symbols.xcassets"
        drawings = [drawing for kind in ("tab", "surface")
                    for drawing in sorted((ROOT / f"docs/design/{kind}-symbols").glob("*.svg"))]
        self.assertEqual({drawing.stem for drawing in drawings}, {
            symbol.stem for kind in ("tab", "surface") for symbol in symbols.glob(f"{kind}-*.symbolset")})
        for drawing in drawings:
            with self.subTest(drawing.stem):
                symbol = symbols / f"{drawing.stem}.symbolset/{drawing.name}"
                expected = lucide_symbol.template(drawing.read_text(), f"Veyrandi {drawing.stem}")
                self.assertEqual(symbol.read_text(), expected)

    def test_the_category_symbols_match_their_drawings(self):
        for drawing in sorted((ROOT / "docs/design/category-symbols").glob("*.svg")):
            with self.subTest(drawing.stem):
                symbol = ROOT / "Sources/VeyrandiPresentation/Resources/Symbols.xcassets" / (
                    f"{drawing.stem}.symbolset/{drawing.name}")
                expected = lucide_symbol.template(drawing.read_text(), f"Veyrandi {drawing.stem}", thread=True)
                self.assertEqual(symbol.read_text(), expected)

    def test_the_row_symbols_match_their_drawings(self):
        symbols = ROOT / "Sources/VeyrandiPresentation/Resources/Symbols.xcassets"
        drawings = [drawing for kind in ("settings", "row")
                    for drawing in sorted((ROOT / f"docs/design/{kind}-symbols").glob("*.svg"))]
        self.assertEqual({drawing.stem for drawing in drawings}, {
            symbol.stem for kind in ("settings", "row") for symbol in symbols.glob(f"{kind}-*.symbolset")})
        for drawing in drawings:
            with self.subTest(drawing.stem):
                symbol = symbols / f"{drawing.stem}.symbolset/{drawing.name}"
                expected = lucide_symbol.template(drawing.read_text(), f"Veyrandi {drawing.stem}", thread=True)
                self.assertEqual(symbol.read_text(), expected)


if __name__ == "__main__":
    unittest.main()
