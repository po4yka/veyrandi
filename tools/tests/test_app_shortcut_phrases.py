"""Each App Shortcut phrase has an English and a Russian entry in the shortcut catalog."""

import json
import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
PROVIDER = ROOT / "App/SystemSurfaces/Intents/SubscriptionCountIntent.swift"
CATALOG = ROOT / "App/SystemSurfaces/AppShortcuts.xcstrings"


def phrases(source: str) -> set[str]:
    found = set()
    for block in re.findall(r"phrases:\s*\[(.*?)\]", source, re.S):
        for literal in re.findall(r'"((?:[^"\\]|\\.)*)"', block):
            found.add(re.sub(r"\\\(\\?\.\$?(\w+)\)", r"${\1}", literal))
    return found


class AppShortcutPhraseTests(unittest.TestCase):
    def test_every_phrase_is_in_the_catalog_in_english_and_russian(self) -> None:
        declared = phrases(PROVIDER.read_text(encoding="utf-8"))
        self.assertGreaterEqual(len(declared), 18)
        catalog = json.loads(CATALOG.read_text(encoding="utf-8"))["strings"]
        for phrase in sorted(declared):
            with self.subTest(phrase=phrase):
                self.assertIn(phrase, catalog)
                for language in ("en", "ru"):
                    self.assertTrue(catalog[phrase]["localizations"][language]["stringUnit"]["value"])


if __name__ == "__main__":
    unittest.main()
