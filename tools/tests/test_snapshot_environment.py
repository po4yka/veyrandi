"""Snapshot selection is exact, including OS build, SDK, and physical render profile."""
import json
import pathlib
import sys
import tempfile
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools"))
from snapshot_environment import require_baselines, select_profile


class SnapshotEnvironmentTests(unittest.TestCase):
    def setUp(self):
        self.profiles = json.loads((ROOT / "config/snapshot-environments.json").read_text())

    def test_known_environment_selects_its_own_baselines(self):
        environment = {
            "xcode_build": "27A266a", "sdk": "27.0", "runtime": "26.5",
            "runtime_build": "23F77",
            "device_type": "com.apple.CoreSimulator.SimDeviceType.iPhone-17-Pro",
            "architecture": "arm64",
        }
        self.assertEqual(select_profile(environment, self.profiles), "xcode27-ios26.5")

    def test_duo_toolchain_selects_distinct_reviewed_profile(self):
        environment = {
            "xcode_build": "27B52", "sdk": "27.2", "runtime": "27.0",
            "runtime_build": "24A434",
            "device_type": "com.apple.CoreSimulator.SimDeviceType.iPhone-17",
            "architecture": "arm64",
        }
        self.assertEqual(select_profile(environment, self.profiles), "xcode27.1-ios27.0")

    def test_hosted_runtime_selects_the_current_profile(self):
        environment = {
            "xcode_build": "27B52", "sdk": "27.2", "runtime": "27.2",
            "runtime_build": "24B8117",
            "device_type": "com.apple.CoreSimulator.SimDeviceType.iPhone-17",
            "architecture": "arm64",
        }
        self.assertEqual(select_profile(environment, self.profiles), "xcode27.2-ios27.2")

    def test_rendering_environment_changes_fail_instead_of_falling_back(self):
        for profile in self.profiles.values():
            for field, changed in {
                "xcode_build": "unknown", "sdk": "99.0", "runtime": "99.0",
                "runtime_build": "different", "device_type": "iPad", "architecture": "x86_64",
            }.items():
                with self.subTest(profile=profile, field=field):
                    environment = dict(profile, **{field: changed})
                    with self.assertRaisesRegex(ValueError, "Unsupported snapshot environment"):
                        select_profile(environment, self.profiles)

    def test_retired_xcode_27_1_tuple_is_rejected(self):
        environment = {
            "xcode_build": "27A9275", "sdk": "27.1", "runtime": "27.0",
            "runtime_build": "24A434",
            "device_type": "com.apple.CoreSimulator.SimDeviceType.iPhone-17",
            "architecture": "arm64",
        }
        with self.assertRaisesRegex(ValueError, "Unsupported snapshot environment"):
            select_profile(environment, self.profiles)

    def test_duo_runtime_cannot_replace_reference_phone_profile(self):
        environment = {
            "xcode_build": "27B52", "sdk": "27.2", "runtime": "27.1",
            "runtime_build": "24A94425",
            "device_type": "com.apple.CoreSimulator.SimDeviceType.iPhone-Duo",
            "architecture": "arm64",
        }
        with self.assertRaisesRegex(ValueError, "Unsupported snapshot environment"):
            select_profile(environment, self.profiles)

    def test_retired_toolchain_is_rejected(self):
        environment = {
            "xcode_build": "17F113", "sdk": "26.5", "runtime": "26.5",
            "runtime_build": "23F77",
            "device_type": "com.apple.CoreSimulator.SimDeviceType.iPhone-17-Pro",
            "architecture": "arm64",
        }
        with self.assertRaisesRegex(ValueError, "Unsupported snapshot environment"):
            select_profile(environment, self.profiles)

    def test_missing_references_fail_before_xcode(self):
        with tempfile.TemporaryDirectory() as directory:
            with self.assertRaisesRegex(ValueError, "Missing snapshot baselines"):
                require_baselines("xcode27-ios26.5", pathlib.Path(directory))


if __name__ == "__main__":
    unittest.main()
