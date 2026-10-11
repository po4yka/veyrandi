"""Public command errors must stop before tools or device actions."""
import json
import os
import pathlib
import shutil
import subprocess
import sys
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


class PackageCheckCommandTests(unittest.TestCase):
    """Verify the public check command without compiling or accepting coverage."""

    def test_check_bounds_execution_and_exports_every_bundle(self):
        self.assert_check_command(coverage_status=0)

    def test_coverage_failure_preserves_the_combined_report_before_verification(self):
        self.assert_check_command(coverage_status=9)

    def test_ci_always_retains_the_exact_combined_coverage_report(self):
        workflow = (ROOT / ".github/workflows/ci.yml").read_text(encoding="utf-8")
        retention = workflow.split("      - name: Retain test results and diagnostics\n", 1)[1]
        retention = retention.split("\n      - name:", 1)[0]
        self.assertIn("        if: always()\n", retention)
        self.assertIn("        uses: actions/upload-artifact@", retention)
        self.assertIn("            .local-output/package-coverage.json\n", retention)

    def assert_check_command(self, coverage_status):
        with tempfile.TemporaryDirectory() as temporary:
            root = pathlib.Path(temporary)
            (root / "tools").mkdir()
            (root / "bin").mkdir()
            shutil.copy(ROOT / "tools/check.sh", root / "tools/check.sh")
            for name in ("check-specs.sh", "lint.sh"):
                script = root / "tools" / name
                script.write_text("#!/bin/bash\nexit 0\n", encoding="utf-8")
                script.chmod(0o755)
            codecov = root / ".build/debug/codecov"
            codecov.mkdir(parents=True)
            bundles = [f"Module{index}Tests" for index in range(7)]
            for name in bundles:
                (codecov.parent / f"{name}.xctest/Contents/MacOS").mkdir(parents=True)
            calls = root / "calls.jsonl"
            stub = root / "bin/command-stub"
            stub.write_text(
                f"#!{sys.executable}\n"
                "import json, os, pathlib, sys\n"
                "name = pathlib.Path(sys.argv[0]).name\n"
                "with open(os.environ['CHECK_CALLS'], 'a') as output:\n"
                "    output.write(json.dumps([name, *sys.argv[1:]]) + '\\n')\n"
                "if name == 'xcodegen': print('Version: 2.46.0')\n"
                "if name == 'swift' and '--show-codecov-path' in sys.argv:\n"
                "    print(os.environ['CHECK_REPORT'])\n"
                "if name == 'xcrun': print('{}')\n"
                "if name == 'python3' and 'tools/verify-coverage.py' in sys.argv:\n"
                "    retained = pathlib.Path('.local-output/package-coverage.json')\n"
                "    if retained.exists():\n"
                "        pathlib.Path(os.environ['CHECK_SEEN_REPORT']).write_bytes(retained.read_bytes())\n"
                "    sys.exit(int(os.environ['CHECK_COVERAGE_STATUS']))\n", encoding="utf-8",
            )
            stub.chmod(0o755)
            for name in ("xcodegen", "actionlint", "zizmor", "gitleaks", "python3", "plutil", "swift", "xcrun"):
                (root / "bin" / name).symlink_to(stub)
            environment = os.environ.copy()
            environment.update({
                "PATH": str(root / "bin") + os.pathsep + environment["PATH"],
                "CHECK_CALLS": str(calls),
                "CHECK_REPORT": str(codecov / "Module6Tests.json"),
                "CHECK_SEEN_REPORT": str(root / "seen-report.json"),
                "CHECK_COVERAGE_STATUS": str(coverage_status),
            })
            result = subprocess.run(
                ["bash", str(root / "tools/check.sh")], env=environment,
                capture_output=True, text=True, check=False,
            )
            self.assertEqual(result.returncode, coverage_status, result.stderr)
            invocations = [json.loads(line) for line in calls.read_text().splitlines()]
            swift_calls = [call for call in invocations if call[0] == "swift"]
            self.assertEqual(swift_calls, [
                ["swift", "test", "--jobs", "4", "--experimental-maximum-parallelization-width", "4",
                 "--enable-code-coverage", "-Xswiftc", "-Xllvm", "-Xswiftc",
                 "-instrprof-atomic-counter-update-all", "-Xswiftc", "-warnings-as-errors"],
                ["swift", "test", "--show-codecov-path"],
            ])
            exports = [call for call in invocations if call[0] == "xcrun"]
            expected = ["xcrun", "llvm-cov", "export", "-summary-only", f"-instr-profile={codecov}/default.profdata"]
            for name in bundles:
                expected.extend(["-object", str(codecov.parent / f"{name}.xctest/Contents/MacOS/{name}")])
            self.assertEqual(exports, [expected])
            verification = ["python3", "tools/verify-coverage.py", str(codecov / "all-tests.json")]
            self.assertEqual(invocations[-1], verification)
            self.assertLess(invocations.index(exports[0]), invocations.index(verification))
            retained = root / ".local-output/package-coverage.json"
            seen = root / "seen-report.json"
            self.assertTrue(retained.exists(), "The combined report must survive a failed coverage verifier.")
            self.assertTrue(seen.exists(), "The combined report must already exist when verification starts.")
            self.assertEqual(retained.read_bytes(), (codecov / "all-tests.json").read_bytes())
            self.assertEqual(seen.read_bytes(), retained.read_bytes())


if __name__ == "__main__":
    unittest.main()
