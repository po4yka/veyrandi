"""Apple Health access reads sleep analysis only, from one file, and writes nothing."""

import json
import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
READER = Path("Sources/VeyrandiIntegrations/Statistics/NativeHealthSleep.swift")
KEY = "NSHealthShareUsageDescription"


class HealthPrivacyTests(unittest.TestCase):
    def test_only_the_sleep_reader_uses_healthkit(self) -> None:
        users = []
        for folder in ("App", "Sources", "Widgets", "Share", "Mac"):
            for path in (ROOT / folder).rglob("*.swift"):
                if re.search(r"\bimport HealthKit\b|\bHKHealthStore\b", path.read_text(encoding="utf-8")):
                    users.append(path.relative_to(ROOT))
        self.assertEqual(users, [READER])

    def test_the_reader_asks_to_read_sleep_only_and_to_share_nothing(self) -> None:
        text = (ROOT / READER).read_text(encoding="utf-8")
        self.assertEqual(re.findall(r"HK\w*Type\(\.(\w+)\)", text), ["sleepAnalysis"])
        self.assertEqual(re.findall(r"toShare: (\[[^\]]*\])", text), ["[]", "[]"])
        self.assertNotRegex(text, r"\.save\(|\.delete\(")

    def test_the_project_declares_read_access_only(self) -> None:
        project = (ROOT / "project.yml").read_text(encoding="utf-8")
        self.assertIn(f"INFOPLIST_KEY_{KEY}", project)
        self.assertNotIn("NSHealthUpdateUsageDescription", project)
        catalog = json.loads((ROOT / "App/InfoPlist.xcstrings").read_text(encoding="utf-8"))
        localizations = catalog["strings"][KEY]["localizations"]
        english = localizations["en"]["stringUnit"]["value"]
        self.assertIn("sleep", english)
        self.assertIn("ru", localizations)
        declared = re.search(rf"INFOPLIST_KEY_{KEY}: (.+)", project)
        self.assertIsNotNone(declared)
        self.assertEqual(declared.group(1).strip(), english)


if __name__ == "__main__":
    unittest.main()
