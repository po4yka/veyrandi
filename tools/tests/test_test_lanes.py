"""Public command errors must stop before tools or device actions."""
import json
import os
import pathlib
import shutil
import subprocess
import tempfile
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]


class TestLaneCommandTests(unittest.TestCase):
    def test_unknown_lane_fails_before_device_selection(self):
        environment = os.environ.copy()
        environment.pop("VEYRANDI_SIMULATOR_ID", None)
        result = subprocess.run(
            ["bash", str(ROOT / "tools/test-ios.sh"), "unknown"],
            env=environment, capture_output=True, text=True, check=False,
        )
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("Unknown test lane", result.stderr)
        self.assertNotIn("VEYRANDI_SIMULATOR_ID", result.stderr)


class AdaptiveLaneCommandTests(unittest.TestCase):
    """Exercise runner selection without starting a compiler or Simulator."""

    def setUp(self):
        self.temporary = tempfile.TemporaryDirectory()
        self.addCleanup(self.temporary.cleanup)
        self.root = pathlib.Path(self.temporary.name)
        (self.root / "tools").mkdir()
        (self.root / "bin").mkdir()
        shutil.copy(ROOT / "tools/test-ios.sh", self.root / "tools/test-ios.sh")
        (self.root / "tools/verify-project.py").write_text(
            "from pathlib import Path\nPath('.verification-ran').touch()\n", encoding="utf-8",
        )
        (self.root / "tools/snapshot_environment.py").write_text(
            "print('xcode27-ios27')\n", encoding="utf-8",
        )
        self.command("xcrun", 'printf "%s" "$LANE_SIMULATORS_JSON"\n')
        self.command("xcodebuild", 'printf "%s\\n" "$@" > "$LANE_ARGUMENTS_PATH"\n')
        self.arguments = self.root / "arguments.txt"
        self.environment = os.environ.copy()
        self.environment.update({
            "PATH": str(self.root / "bin") + os.pathsep + self.environment["PATH"],
            "VEYRANDI_SIMULATOR_ID": "dedicated-device",
            "LANE_ARGUMENTS_PATH": str(self.arguments),
        })

    def command(self, name, body):
        path = self.root / "bin" / name
        path.write_text("#!/bin/bash\nset -euo pipefail\n" + body, encoding="utf-8")
        path.chmod(0o755)

    def run_lane(self, lane, device_type="iPad-Pro-13-inch-M5-12GB", available=True):
        self.environment["LANE_SIMULATORS_JSON"] = json.dumps({"devices": {"iOS-27": [{
            "udid": "dedicated-device", "isAvailable": available,
            "deviceTypeIdentifier": "com.apple.CoreSimulator.SimDeviceType." + device_type,
        }]}})
        return subprocess.run(
            ["bash", str(self.root / "tools/test-ios.sh"), lane],
            env=self.environment, capture_output=True, text=True, check=False,
        )

    def test_ipad_lane_selects_adaptive_and_rendered_add_regressions(self):
        result = self.run_lane("ipad")
        self.assertEqual(result.returncode, 0, result.stderr)
        arguments = self.arguments.read_text(encoding="utf-8").splitlines()
        selections = [argument for argument in arguments if argument.startswith("-only-testing:")]
        self.assertEqual(selections, [
            "-only-testing:VeyrandiUITests/ShellIPadTests",
            "-only-testing:VeyrandiUITests/ShellAddInkTests",
            "-only-testing:VeyrandiUITests/ShellEmptyStateTests",
            "-only-testing:VeyrandiUITests/ShellSheetTests/testAddMessageStaysInsideTheSheetAtTheLargestTextSize",
            "-only-testing:VeyrandiUITests/ShellSheetTests/testRussianAddMessageStaysInsideTheSheetAtTheLargestTextSize",
        ])
        self.assertIn("platform=iOS Simulator,id=dedicated-device", arguments)

    def test_ipad_lane_rejects_a_phone_before_verification_or_build(self):
        result = self.run_lane("ipad", "iPhone-17")
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("requires a dedicated iPad Simulator", result.stderr)
        self.assertFalse(self.arguments.exists())
        self.assertFalse((self.root / ".verification-ran").exists())

    def test_ipad_lane_rejects_an_unavailable_device_before_build(self):
        result = self.run_lane("ipad", available=False)
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("requires a dedicated iPad Simulator", result.stderr)
        self.assertFalse(self.arguments.exists())

    def test_ui_lane_keeps_the_complete_ui_bundle(self):
        result = self.run_lane("ui", "iPhone-17")
        self.assertEqual(result.returncode, 0, result.stderr)
        selections = [line for line in self.arguments.read_text().splitlines() if line.startswith("-only-testing:")]
        self.assertEqual(selections, ["-only-testing:VeyrandiUITests"])

    def test_all_lane_keeps_every_test_target(self):
        result = self.run_lane("all", "iPhone-17")
        self.assertEqual(result.returncode, 0, result.stderr)
        arguments = self.arguments.read_text().splitlines()
        self.assertFalse(any(argument.startswith(("-only-testing:", "-skip-testing:")) for argument in arguments))


if __name__ == "__main__":
    unittest.main()
