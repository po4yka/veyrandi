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
            "xcode_build": "27A9275", "sdk": "27.1", "runtime": "26.5",
            "runtime_build": "23F77",
            "device_type": "com.apple.CoreSimulator.SimDeviceType.iPhone-17-Pro",
            "architecture": "arm64",
        }
        self.assertEqual(select_profile(environment, self.profiles), "xcode27-ios26.5")

    def test_rendering_environment_changes_fail_instead_of_falling_back(self):
        for field, changed in {
            "xcode_build": "unknown", "sdk": "27.0", "runtime": "26.6",
            "runtime_build": "different", "device_type": "iPad", "architecture": "x86_64",
        }.items():
            with self.subTest(field=field):
                environment = dict(self.profiles["xcode27-ios26.5"], **{field: changed})
                with self.assertRaisesRegex(ValueError, "Unsupported snapshot environment"):
                    select_profile(environment, self.profiles)

    def test_retired_toolchain_is_rejected(self):
        for build, sdk in (("17F113", "26.5"), ("27A266a", "27.0")):
            with self.subTest(build=build, sdk=sdk):
                environment = {
                    "xcode_build": build, "sdk": sdk, "runtime": "26.5",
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
