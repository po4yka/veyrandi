"""The app privacy manifest declares only data that leaves the user's own devices and iCloud."""

import plistlib
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


class PrivacyManifestTests(unittest.TestCase):
    def test_the_app_declares_only_data_that_a_third_party_receives(self) -> None:
        with (ROOT / "App/PrivacyInfo.xcprivacy").open("rb") as file:
            manifest = plistlib.load(file)
        declared = {
            entry["NSPrivacyCollectedDataType"]: entry["NSPrivacyCollectedDataTypeLinked"]
            for entry in manifest["NSPrivacyCollectedDataTypes"]
        }
        self.assertEqual(
            declared,
            {
                "NSPrivacyCollectedDataTypeOtherUserContent": True,
                "NSPrivacyCollectedDataTypeOtherFinancialInfo": True,
                "NSPrivacyCollectedDataTypeDeviceID": True,
                "NSPrivacyCollectedDataTypePreciseLocation": False,
            },
        )


if __name__ == "__main__":
    unittest.main()
