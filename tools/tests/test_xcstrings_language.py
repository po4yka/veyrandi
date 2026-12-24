"""The String Catalogs are complete for each language that they declare, and the language tool keeps their format."""

import json
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import xcstrings_language as tool


def entry(english, translated, language="de"):
    return {"localizations": {"en": tool.localization(english, "en"),
                              language: tool.localization(translated, language)}}


class CatalogLanguageTests(unittest.TestCase):
    def test_every_declared_language_is_complete(self) -> None:
        self.assertEqual(list(tool.faults()), [])

    def test_a_rewrite_keeps_the_format_of_each_catalog(self) -> None:
        for path in tool.catalogs():
            with self.subTest(path=path):
                text = (tool.ROOT / path).read_text(encoding="utf-8")
                self.assertEqual(tool.render(json.loads(text), text), text)

    def test_a_missing_value_and_a_wrong_placeholder_are_faults(self) -> None:
        self.assertEqual(tool.entry_faults("A", entry("A", "B"), "fr"), ["no value"])
        self.assertTrue(tool.entry_faults("%@ of %lld", entry("%@ of %lld", "%lld von %@"), "de"))
        self.assertEqual(tool.entry_faults("%@ of %lld", entry("%@ of %lld", "%2$lld von %1$@"), "de"), [])
        self.assertEqual(tool.entry_faults("within 10% of", entry("within 10% of", "10 %"), "de"), [])

    def test_an_arrow_in_place_of_words_is_a_fault(self) -> None:
        self.assertTrue(tool.entry_faults("%@ to %@", entry("%@ to %@", "%@ → %@"), "de"))
        self.assertEqual(tool.entry_faults("%@ → %@", entry("%@ → %@", "%1$@ ← %2$@", "ar"), "ar"), [])

    def test_plural_forms_follow_the_language(self) -> None:
        english = {"one": "%lld day", "other": "%lld days"}
        self.assertTrue(tool.entry_faults("%lld days", entry(english, {"other": "%lld Tage"}), "de"))
        self.assertEqual(tool.entry_faults("%lld days", entry(english, {"other": "%lld 日"}, "ja"), "ja"), [])
        self.assertEqual(
            tool.entry_faults("%lld days", entry(english, {"one": "ein Tag", "other": "%lld Tage"}), "de"), [])
        self.assertTrue(tool.entry_faults("%lld days", entry(english, {"one": "%lld Tag", "other": "Tage"}), "de"))
        self.assertEqual(tool.required_plurals("ar"), {"zero", "one", "two", "few", "many", "other"})
        self.assertEqual(tool.required_plurals("pl"), {"one", "few", "many", "other"})
        self.assertEqual(tool.required_plurals("th"), {"other"})
        self.assertEqual(tool.required_plurals("he"), {"one", "two", "other"})


if __name__ == "__main__":
    unittest.main()
