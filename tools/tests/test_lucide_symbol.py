"""The Lucide symbol generator scales outlines into the SF Symbols template."""
import importlib.util
import pathlib
import subprocess
import tempfile
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
SPEC = importlib.util.spec_from_file_location("lucide_symbol", ROOT / "tools/lucide_symbol.py")
lucide_symbol = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(lucide_symbol)


class LucideSymbolTests(unittest.TestCase):
    def test_documented_command_writes_a_symbol_template(self):
        with tempfile.TemporaryDirectory() as directory:
            source = pathlib.Path(directory) / "outlined.svg"
            source.write_text('<svg xmlns="http://www.w3.org/2000/svg"><path d="M0,0 L24,24 Z"/></svg>')
            result = subprocess.run(
                [str(ROOT / "tools/lucide_symbol.py"), str(source), "test"],
                capture_output=True, text=True, check=True, timeout=10,
            )
        self.assertIn("Template v.4.0", result.stdout)
        self.assertIn("Lucide test", result.stdout)
        self.assertIn('id="Regular-S"', result.stdout)

    def test_box_maps_to_the_cap_height_middle(self):
        self.assertEqual(lucide_symbol.transform("M0,12 L24,0 Z"), "M 0.000 -35.230 L 86.400 -78.430 Z")

    def test_relative_commands_are_rejected(self):
        with self.assertRaises(ValueError):
            lucide_symbol.transform("M0,0 l1,1")

    def test_template_has_three_variants_with_margins(self):
        svg = '<svg xmlns="http://www.w3.org/2000/svg"><path d="M0,0 L24,24 Z"/></svg>'
        text = lucide_symbol.template(svg, "test")
        for variant in ("Ultralight-S", "Regular-S", "Black-S"):
            self.assertIn(f'<g id="{variant}"', text)
            self.assertIn(f'id="left-margin-{variant}"', text)
            self.assertIn(f'id="right-margin-{variant}"', text)
        self.assertIn("Template v.4.0", text)


if __name__ == "__main__":
    unittest.main()
