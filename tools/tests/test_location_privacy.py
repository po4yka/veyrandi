"""Location access is when-in-use only, and its declarations say what the app does."""

import json
import plistlib
import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
KEY = "NSLocationWhenInUseUsageDescription"


class LocationPrivacyTests(unittest.TestCase):
    def setUp(self) -> None:
        self.project = (ROOT / "project.yml").read_text(encoding="utf-8")
        catalog = json.loads((ROOT / "App/InfoPlist.xcstrings").read_text(encoding="utf-8"))
        self.localizations = catalog["strings"][KEY]["localizations"]

    def text(self, language: str) -> str:
        return self.localizations[language]["stringUnit"]["value"]

    def test_the_project_asks_for_when_in_use_access_only(self) -> None:
        self.assertIn(f"INFOPLIST_KEY_{KEY}", self.project)
        for forbidden in ("LocationAlwaysAndWhenInUse", "LocationAlwaysUsage", "UIBackgroundModes: [location"):
            self.assertNotIn(forbidden, self.project)

    def test_the_consent_names_the_saved_position_and_apple_maps(self) -> None:
        english = self.text("en")
        self.assertIn("map position", english)
        self.assertIn("Apple Maps", english)
        self.assertIn("Apple Maps", self.text("ru"))
        declared = re.search(rf"INFOPLIST_KEY_{KEY}: (.+)", self.project)
        self.assertIsNotNone(declared)
        self.assertEqual(declared.group(1).strip(), english)

    def test_the_consent_does_not_claim_that_the_data_stays_on_the_device(self) -> None:
        self.assertNotRegex(self.text("en").lower(), r"stays|on (this|your) device|only on")
        self.assertNotRegex(self.text("ru").lower(), r"остаётся|на этом устройстве|только на")

    def test_the_manifest_declares_precise_location_without_tracking(self) -> None:
        with (ROOT / "App/PrivacyInfo.xcprivacy").open("rb") as file:
            manifest = plistlib.load(file)
        self.assertFalse(manifest["NSPrivacyTracking"])
        entries = [
            entry
            for entry in manifest["NSPrivacyCollectedDataTypes"]
            if entry["NSPrivacyCollectedDataType"] == "NSPrivacyCollectedDataTypePreciseLocation"
        ]
        self.assertEqual(len(entries), 1)
        self.assertFalse(entries[0]["NSPrivacyCollectedDataTypeTracking"])
        self.assertEqual(
            entries[0]["NSPrivacyCollectedDataTypePurposes"], ["NSPrivacyCollectedDataTypePurposeAppFunctionality"]
        )

    def test_location_values_stay_out_of_logs(self) -> None:
        pattern = re.compile(r"(Logger|logger|os_log|print|NSLog)\b.*(latitude|longitude|coordinate|queryFragment)")
        for folder in ("Sources/VeyrandiUI/Places", "Sources/VeyrandiApplication/Places"):
            for path in (ROOT / folder).rglob("*.swift"):
                self.assertIsNone(pattern.search(path.read_text(encoding="utf-8")), path)


if __name__ == "__main__":
    unittest.main()
