"""Capture public Xcode command routing without compilation or device actions."""
import os
import pathlib
import shutil
import subprocess
import tempfile
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]


class XcodeWorkerCommandTests(unittest.TestCase):
    def assert_worker_limit(self, script, action, configuration, arguments=()):
        with tempfile.TemporaryDirectory() as temporary:
            root = pathlib.Path(temporary)
            (root / "tools").mkdir()
            (root / "bin").mkdir()
            shutil.copy(ROOT / "tools" / script, root / "tools" / script)
            prerequisites = {
                "verify-project.py": "",
                "stage-ui-fixtures.py": "",
                "verify-test-results.py": "print('SampleTests/testLargest')\n",
                "snapshot_environment.py": "print('xcode27-ios27')\n",
                "analysis_scope.py": "",
                "install-xcode-build-server.py": (
                    "from pathlib import Path\n"
                    "Path('.local-output/swift-lsp').mkdir(parents=True)\n"
                ),
                # Recording accepts only verified expected image failures; stop
                # before that verifier can credit the sentinel compiler failure.
                "verify_recording.py": "raise SystemExit(41)\n",
            }
            for name, content in prerequisites.items():
                (root / "tools" / name).write_text(content, encoding="utf-8")
            commands = {
                "xcodebuild": 'printf "%s\\n" "$@" > "$XCODE_ARGUMENTS"\nexit 41\n',
                "swiftlint": "printf '0.65.1\\n'\n",
                "xcrun": "exit 41\n",
            }
            for name, content in commands.items():
                command = root / "bin" / name
                command.write_text("#!/bin/bash\nset -euo pipefail\n" + content, encoding="utf-8")
                command.chmod(0o755)
            captured = root / "arguments.txt"
            environment = os.environ.copy()
            environment.update({
                "PATH": str(root / "bin") + os.pathsep + environment["PATH"],
                "VEYRANDI_SIMULATOR_ID": "dedicated-device",
                "VEYRANDI_TEST_WORKERS": "1",
                "XCODE_ARGUMENTS": str(captured),
            })
            result = subprocess.run(
                ["bash", str(root / "tools" / script), *arguments],
                env=environment, capture_output=True, text=True, check=False,
            )
            self.assertNotEqual(result.returncode, 0, "Sentinel compilation must not earn a pass")
            self.assertTrue(captured.exists(), result.stdout + result.stderr)
            routed = captured.read_text(encoding="utf-8").splitlines()
            self.assertEqual(routed.count("-jobs"), 1, routed)
            self.assertEqual(routed[routed.index("-jobs") + 1], "4")
            self.assertEqual(routed[-1], action)
            self.assertEqual(routed[routed.index("-configuration") + 1], configuration)
            # The Simulator build and the test hosts are signed ad hoc, so entitlements such as iCloud load.
            if script in ("test-ios.sh", "build.sh"):
                self.assertIn("CODE_SIGNING_ALLOWED=YES", routed)
                self.assertIn("CODE_SIGN_IDENTITY=-", routed)
                self.assertIn("DEVELOPMENT_TEAM=", routed)
                self.assertNotIn("CODE_SIGNING_ALLOWED=NO", routed)
            else:
                self.assertIn("CODE_SIGNING_ALLOWED=NO", routed)
            self.assertIn("-disableAutomaticPackageResolution", routed)
            self.assertIn("-onlyUsePackageVersionsFromResolvedFile", routed)
            if action == "test":
                self.assertEqual(routed[routed.index("-destination") + 1],
                                 "platform=iOS Simulator,id=dedicated-device")
                self.assertEqual(routed[routed.index("-parallel-testing-enabled") + 1], "NO")
                target = "VeyrandiSnapshotTests" if script == "record-snapshots.sh" else "VeyrandiUITests"
                self.assertIn("-only-testing:" + target, routed)
            else:
                self.assertEqual(routed[routed.index("-destination") + 1],
                                 "generic/platform=iOS Simulator")
                if script == "verify-release.sh":
                    self.assertIn("ARCHS=arm64", routed)
                    self.assertIn("ONLY_ACTIVE_ARCH=YES", routed)

    def test_build_limits_workers(self):
        self.assert_worker_limit("build.sh", "build", "Debug")

    def test_analysis_limits_workers(self):
        self.assert_worker_limit("analyze.sh", "build-for-testing", "Debug")

    def test_ios_tests_limit_workers(self):
        self.assert_worker_limit("test-ios.sh", "test", "Debug", ("--full", "ui"))

    def test_recording_limits_workers(self):
        self.assert_worker_limit("record-snapshots.sh", "test", "Debug")

    def test_release_limits_workers(self):
        self.assert_worker_limit("verify-release.sh", "build", "Release")

    def test_lsp_preparation_limits_workers(self):
        self.assert_worker_limit("prepare-swift-lsp.sh", "build-for-testing", "Debug")


if __name__ == "__main__":
    unittest.main()
