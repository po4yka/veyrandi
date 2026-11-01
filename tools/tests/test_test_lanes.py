"""The test lane command: argument errors stop before tools or device actions, and it selects the build directory."""
import json
import os
import pathlib
import re
import shutil
import subprocess
import sys
import tempfile
import unittest
from concurrent.futures import ThreadPoolExecutor

ROOT = pathlib.Path(__file__).resolve().parents[2]

IPAD_CASES = [
    "ShellIPadTests/testEveryNativeDestinationAndItsChromeSurviveRotation()",
    "ShellIPadTests/testAnalyticsStackSurvivesNativeNavigationRotationAndSheets()",
    "ShellIPadTests/testNativeChromeAndSheetsAtLargestRussianTextSize()",
    "ShellAddInkTests/testAddInkInLightAppearance()",
    "ShellAddInkTests/testAddInkInDarkAppearance()",
    "ShellEmptyStateTests/testEnglishNoMatchingRecordsIsFullyRendered()",
    "ShellEmptyStateTests/testRussianNoBudgetRecordsIsFullyRendered()",
    "ShellSheetTests/testManualChooserTextStaysInsideTheSheetAtTheLargestTextSize()",
    "ShellSheetTests/testRussianManualChooserTextStaysInsideTheSheetAtTheLargestTextSize()",
    "ShellOrientationTests/testRotationFixturesReturnToPortraitAfterEverySupportedPose()",
]


def normal_summary(**updates):
    summary = {"totalTestCount": 10, "passedTests": 10, "failedTests": 0, "skippedTests": 0,
               "expectedFailures": 0, "result": "Passed", "testFailures": []}
    summary.update(updates)
    return summary


def ipad_tree(identifiers=IPAD_CASES):
    return {"testNodes": [{"nodeType": "UI test bundle", "name": "VeyrandiUITests", "children": [
        {"nodeType": "Test Case", "name": identifier.split("/")[1],
         "nodeIdentifier": identifier, "result": "Passed"} for identifier in identifiers
    ]}]}


class IpadInventoryDeclarationTests(unittest.TestCase):
    def test_every_required_ipad_case_is_declared_in_its_ui_source(self):
        for identifier in IPAD_CASES:
            with self.subTest(identifier=identifier):
                owner, method = identifier.removesuffix("()").split("/")
                source = (ROOT / "UITests" / f"{owner}.swift").read_text(encoding="utf-8")
                self.assertIsNotNone(re.search(rf"\bfunc\s+{re.escape(method)}\s*\(", source),
                                     f"Missing required iPad case {identifier} in {owner}.swift")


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
        verifier = ROOT / "tools/verify-test-results.py"
        if verifier.exists():
            shutil.copy(verifier, self.root / "tools/verify-test-results.py")
        (self.root / "tools/verify-project.py").write_text(
            "from pathlib import Path\nPath('.verification-ran').touch()\n", encoding="utf-8",
        )
        (self.root / "tools/snapshot_environment.py").write_text(
            "print('xcode27-ios27')\n", encoding="utf-8",
        )
        self.command("xcrun", '''
printf "%s\\n" "$@" >> "$LANE_XCRUN_ARGUMENTS_PATH"
if [ "$1" = simctl ]; then
    printf "%s" "$LANE_SIMULATORS_JSON"
elif [ "$1" = xcresulttool ] && [ "$2" = get ] && [ "$3" = test-results ]; then
    case "$4" in
        summary) printf "%s" "$LANE_SUMMARY_JSON" ;;
        tests) printf "%s" "$LANE_TESTS_JSON" ;;
        *) exit 73 ;;
    esac
else
    exit 73
fi
''')
        self.command("xcodebuild", '''printf "%s\\n" "$@" > "$LANE_ARGUMENTS_PATH"
printf 'snapshot-artifacts=%s\\n' "$SNAPSHOT_ARTIFACTS"
printf 'record-snapshots=%s\\n' "$VEYRANDI_RECORD_SNAPSHOTS"
exit "${LANE_XCODE_STATUS:-0}"
''')
        self.arguments = self.root / "arguments.txt"
        self.xcrun_arguments = self.root / "xcrun-arguments.txt"
        self.environment = os.environ.copy()
        self.environment.pop("VEYRANDI_TEST_OUTPUT_ROOT", None)
        self.environment.update({
            "PATH": str(self.root / "bin") + os.pathsep + self.environment["PATH"],
            "VEYRANDI_SIMULATOR_ID": "dedicated-device",
            "LANE_ARGUMENTS_PATH": str(self.arguments),
            "LANE_XCRUN_ARGUMENTS_PATH": str(self.xcrun_arguments),
        })

    def command(self, name, body):
        path = self.root / "bin" / name
        path.write_text("#!/bin/bash\nset -euo pipefail\n" + body, encoding="utf-8")
        path.chmod(0o755)

    def run_lane(self, lane, device_type="iPad-Pro-13-inch-M5-12GB", available=True, summary=None, tests=None,
                 environment=None, filters=()):
        environment = dict(self.environment if environment is None else environment)
        environment["LANE_SUMMARY_JSON"] = json.dumps(normal_summary() if summary is None else summary)
        environment["LANE_TESTS_JSON"] = json.dumps(ipad_tree() if tests is None else tests)
        environment["LANE_SIMULATORS_JSON"] = json.dumps({"devices": {"iOS-27": [{
            "udid": "dedicated-device", "isAvailable": available,
            "deviceTypeIdentifier": "com.apple.CoreSimulator.SimDeviceType." + device_type,
        }]}})
        return subprocess.run(
            ["bash", str(self.root / "tools/test-ios.sh"), lane, *filters],
            env=environment, capture_output=True, text=True, check=False,
        )

    def test_external_output_root_routes_all_artifacts_with_spaces(self):
        output = self.root / "external artifact volume" / "native results"
        self.environment.pop("VEYRANDI_DERIVED_DATA", None)
        self.environment["VEYRANDI_TEST_OUTPUT_ROOT"] = str(output)
        result = self.run_lane("ipad")
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        arguments = self.arguments.read_text().splitlines()
        bundle = pathlib.Path(arguments[arguments.index("-resultBundlePath") + 1])
        self.assertEqual(bundle.parent, output)
        self.assertTrue(pathlib.Path(str(bundle).removesuffix(".xcresult") + "-summary.json").exists())
        self.assertTrue(pathlib.Path(str(bundle).removesuffix(".xcresult") + "-tests.json").exists())
        logs = list(output.glob("*.log"))
        self.assertEqual(len(logs), 1)
        self.assertIn(str(logs[0]), result.stdout)
        snapshot_line = next(line for line in logs[0].read_text().splitlines()
                             if line.startswith("snapshot-artifacts="))
        self.assertEqual(pathlib.Path(snapshot_line.removeprefix("snapshot-artifacts=")).parent, output)
        self.assertIn("record-snapshots=0", logs[0].read_text())
        self.assertEqual(arguments[arguments.index("-derivedDataPath") + 1], ".local-output/DerivedData")
        self.assertFalse((self.root / ".local-output").exists())

    def test_default_output_root_has_one_unique_command_log(self):
        self.environment.pop("VEYRANDI_TEST_OUTPUT_ROOT", None)
        result = self.run_lane("unit")
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        arguments = self.arguments.read_text().splitlines()
        self.assertEqual(pathlib.Path(arguments[arguments.index("-resultBundlePath") + 1]).parent,
                         self.root / ".local-output")
        logs = list((self.root / ".local-output").glob("*.log"))
        self.assertEqual(len(logs), 1)
        self.assertNotEqual(logs[0].name, "test-ios.log")
        self.assertIn(str(logs[0]), result.stdout)

    def test_concurrent_runs_keep_distinct_logs_and_results_in_one_root(self):
        output = self.root / "shared external artifacts"
        environments = []
        for index in range(2):
            environments.append(self.environment | {
                "VEYRANDI_TEST_OUTPUT_ROOT": str(output),
                "LANE_ARGUMENTS_PATH": str(self.root / f"arguments-{index}.txt"),
                "LANE_XCRUN_ARGUMENTS_PATH": str(self.root / f"xcrun-{index}.txt"),
            })
        with ThreadPoolExecutor(max_workers=2) as workers:
            results = list(workers.map(lambda env: self.run_lane("ipad", environment=env), environments))
        for result in results:
            self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        bundles = []
        for index in range(2):
            arguments = (self.root / f"arguments-{index}.txt").read_text().splitlines()
            bundles.append(arguments[arguments.index("-resultBundlePath") + 1])
        self.assertEqual(len(set(bundles)), 2)
        self.assertTrue(all(pathlib.Path(bundle).parent == output for bundle in bundles))
        logs = list(output.glob("*.log"))
        self.assertEqual(len(logs), 2)
        self.assertTrue(all("record-snapshots=0" in log.read_text() for log in logs))
        self.assertEqual(len(list(output.glob("*-summary.json"))), 2)
        self.assertEqual(len(list(output.glob("*-tests.json"))), 2)

    def test_unusable_output_root_fails_before_xcodebuild(self):
        output = self.root / "not a directory"
        output.write_text("existing file")
        self.environment["VEYRANDI_TEST_OUTPUT_ROOT"] = str(output)
        result = self.run_lane("unit")
        self.assertNotEqual(result.returncode, 0)
        self.assertFalse(self.arguments.exists(), "An unusable artifact volume must fail before native execution.")

    def test_the_build_directory_is_the_given_one_or_the_local_default(self):
        explicit = str(self.root / "analysis" / "DerivedData")
        for given, expected in ((None, ".local-output/DerivedData"), (explicit, explicit)):
            with self.subTest(given=given):
                self.environment.pop("VEYRANDI_DERIVED_DATA", None)
                if given:
                    self.environment["VEYRANDI_DERIVED_DATA"] = given
                result = self.run_lane("unit")
                self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
                arguments = self.arguments.read_text(encoding="utf-8").splitlines()
                self.assertEqual(arguments[arguments.index("-derivedDataPath") + 1], expected)

    def test_ipad_lane_selects_adaptive_and_rendered_add_regressions(self):
        result = self.run_lane("ipad")
        self.assertEqual(result.returncode, 0, result.stderr)
        arguments = self.arguments.read_text(encoding="utf-8").splitlines()
        selections = [argument for argument in arguments if argument.startswith("-only-testing:")]
        self.assertEqual(selections, [
            "-only-testing:VeyrandiUITests/ShellIPadTests",
            "-only-testing:VeyrandiUITests/ShellAddInkTests",
            "-only-testing:VeyrandiUITests/ShellEmptyStateTests",
            "-only-testing:VeyrandiUITests/ShellOrientationTests/testRotationFixturesReturnToPortraitAfterEverySupportedPose",
            "-only-testing:VeyrandiUITests/ShellSheetTests/testManualChooserTextStaysInsideTheSheetAtTheLargestTextSize",
            "-only-testing:VeyrandiUITests/ShellSheetTests/testRussianManualChooserTextStaysInsideTheSheetAtTheLargestTextSize",
        ])
        self.assertIn("platform=iOS Simulator,id=dedicated-device", arguments)

    def test_every_normal_lane_rejects_zero_executed_tests(self):
        for lane in ("all", "unit", "ui", "e2e", "snapshot", "ipad"):
            with self.subTest(lane=lane):
                result = self.run_lane(lane, summary=normal_summary(totalTestCount=0, passedTests=0))
                self.assertNotEqual(result.returncode, 0, "Zero executed tests must not earn a lane pass")
                self.assertNotIn("tests passed. Results:", result.stdout)

    def test_ipad_lane_rejects_nine_passed_cases(self):
        result = self.run_lane("ipad", summary=normal_summary(totalTestCount=9, passedTests=9))
        self.assertNotEqual(result.returncode, 0)

    def test_normal_lane_rejects_successful_xcode_with_skips_or_expected_failures(self):
        for count in ("skippedTests", "expectedFailures", "failedTests"):
            with self.subTest(count=count):
                result = self.run_lane("ui", summary=normal_summary(passedTests=9, **{count: 1}))
                self.assertNotEqual(result.returncode, 0)

    def test_ipad_lane_rejects_a_wrong_or_duplicate_case_inventory(self):
        for identifiers in (IPAD_CASES[:-1] + ["UnknownTests/testOther()"], IPAD_CASES[:-1] + [IPAD_CASES[0]]):
            result = self.run_lane("ipad", tests=ipad_tree(identifiers))
            self.assertNotEqual(result.returncode, 0)

    def test_xcode_failure_cannot_earn_pass_from_a_successful_summary(self):
        self.environment["LANE_XCODE_STATUS"] = "65"
        result = self.run_lane("ipad")
        self.assertNotEqual(result.returncode, 0)
        self.assertEqual(len(list((self.root / ".local-output").glob("tests-ipad-*-summary.json"))), 1)

    def test_ipad_verifies_the_created_result_path_and_retains_both_sidecars(self):
        result = self.run_lane("ipad")
        self.assertEqual(result.returncode, 0, result.stderr)
        arguments = self.arguments.read_text().splitlines()
        result_path = arguments[arguments.index("-resultBundlePath") + 1]
        routed = self.xcrun_arguments.read_text().splitlines()
        self.assertEqual(routed[-12:], [
            "xcresulttool", "get", "test-results", "summary", "--path", result_path,
            "xcresulttool", "get", "test-results", "tests", "--path", result_path,
        ])
        stem = result_path.removesuffix(".xcresult")
        self.assertEqual(json.loads((self.root / (stem + "-summary.json")).read_text()), normal_summary())
        self.assertEqual(json.loads((self.root / (stem + "-tests.json")).read_text()), ipad_tree())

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

    def test_filters_replace_the_lane_selection(self):
        result = self.run_lane("ui", "iPhone-17", filters=(
            "VeyrandiUITests/NativeTransactionsTests", "VeyrandiUITests/ShellPrivacyTests/testHidden"))
        self.assertEqual(result.returncode, 0, result.stderr)
        selections = [line for line in self.arguments.read_text().splitlines() if line.startswith("-only-testing:")]
        self.assertEqual(selections, ["-only-testing:VeyrandiUITests/NativeTransactionsTests",
                                      "-only-testing:VeyrandiUITests/ShellPrivacyTests/testHidden"])

    def test_unit_filters_accept_swift_testing_names_in_nested_suites(self):
        result = self.run_lane("unit", "iPhone-17", filters=(
            "VeyrandiShellTests/ShellRootPanGeometryTests/startTargetAvoidsControls()",
            "VeyrandiCoreTests/MoneyTests/Rounding/halfEven()"))
        self.assertEqual(result.returncode, 0, result.stderr)
        selections = [line for line in self.arguments.read_text().splitlines() if line.startswith("-only-testing:")]
        self.assertEqual(selections, [
            "-only-testing:VeyrandiShellTests/ShellRootPanGeometryTests/startTargetAvoidsControls()",
            "-only-testing:VeyrandiCoreTests/MoneyTests/Rounding/halfEven()"])

    def test_filters_are_rejected_for_exact_inventory_lanes_and_bad_names(self):
        for lane, filters in (("ipad", ("VeyrandiUITests/ShellIPadTests",)), ("all", ("VeyrandiUITests",)),
                              ("ui", ("VeyrandiUITests/Bad Name",)), ("ui", ("-only-testing:X",)),
                              ("unit", ("VeyrandiSnapshotTests/ThinkingOrbSnapshotTests",)),
                              ("ui", ("VeyrandiShellTests/ShellRootPanGeometryTests",))):
            result = self.run_lane(lane, "iPhone-17", filters=filters)
            self.assertEqual(result.returncode, 2, (lane, filters, result.stderr))
            self.assertFalse(self.arguments.exists(), (lane, filters))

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

    def test_token_failure_runs_once_and_stops_before_swift(self):
        self.assert_check_command(token_status=1)

    def test_ci_always_retains_the_exact_combined_coverage_report(self):
        workflow = (ROOT / ".github/actions/retain-ios-results/action.yml").read_text(encoding="utf-8")
        retention = workflow.split("    - name: Retain test results and diagnostics\n", 1)[1]
        self.assertIn("always()", retention)
        self.assertIn("      uses: actions/upload-artifact@", retention)
        self.assertIn("          .local-output/package-coverage.json\n", retention)
        self.assertIn("          .local-output/tests-*-summary.json\n", retention)
        self.assertIn("          .local-output/tests-*-tests.json\n", retention)

    def assert_check_command(self, coverage_status=0, token_status=0):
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
                "if name == 'python3' and any(argument.endswith('/token-matrix.py') for argument in sys.argv):\n"
                "    if int(os.environ['CHECK_TOKEN_STATUS']):\n"
                "        print('FAIL controlled token contrast')\n"
                "        print('Gate: 1 failure(s), 0 warning(s).')\n"
                "        print('controlled token stderr', file=sys.stderr)\n"
                "    sys.exit(int(os.environ['CHECK_TOKEN_STATUS']))\n"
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
                "CHECK_TOKEN_STATUS": str(token_status),
            })
            result = subprocess.run(
                ["bash", str(root / "tools/check.sh")], env=environment,
                capture_output=True, text=True, check=False,
            )
            self.assertEqual(result.returncode, token_status or coverage_status, result.stderr)
            invocations = [json.loads(line) for line in calls.read_text().splitlines()]
            swift_calls = [call for call in invocations if call[0] == "swift"]
            if token_status:
                token_calls = [call for call in invocations if any(
                    argument.endswith("/token-matrix.py") for argument in call)]
                self.assertEqual(len(token_calls), 1, token_calls)
                self.assertEqual(invocations[-1], token_calls[0], invocations)
                self.assertEqual(swift_calls, [])
                self.assertIn("FAIL controlled token contrast", result.stderr)
                self.assertIn("Gate: 1 failure(s), 0 warning(s).", result.stderr)
                self.assertIn("controlled token stderr", result.stderr)
                return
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
