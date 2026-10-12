"""Each native symbol in the component crosswalk of ios-mockup-implementation exists in the named file."""
import pathlib
import re
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
CROSSWALK = ROOT / ".agents/skills/ios-mockup-implementation/references/component-crosswalk.md"
ROW = re.compile(r"^\|[^|]+\|\s*`(\w+)`\s*\|\s*`([^`]+\.swift)`\s*\|", re.MULTILINE)


class ComponentCrosswalkTests(unittest.TestCase):
    def test_every_row_names_a_declared_symbol(self):
        rows = ROW.findall(CROSSWALK.read_text())
        self.assertGreater(len(rows), 10)
        for name, path in rows:
            with self.subTest(name=name):
                source = ROOT / path
                self.assertTrue(source.is_file(), f"{path} does not exist")
                declaration = re.compile(r"\b(?:struct|enum|class|actor|var)\s+" + re.escape(name) + r"\b")
                self.assertRegex(source.read_text(), declaration, f"{path} declares no {name}")


if __name__ == "__main__":
    unittest.main()
