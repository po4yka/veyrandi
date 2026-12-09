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
    "ShellAddInkTests/testEntryMethodInkInLightAppearance()",
    "ShellAddInkTests/testEntryMethodInkInDarkAppearance()",
    "ShellEmptyStateTests/testEnglishNoMatchingRecordsIsFullyRendered()",
    "ShellEmptyStateTests/testRussianNoBudgetIsFullyRendered()",
    "ShellSheetTests/testManualChooserTextStaysInsideTheSheetAtTheLargestTextSize()",
    "ShellSheetTests/testRussianManualChooserTextStaysInsideTheSheetAtTheLargestTextSize()",
    "ShellOrientationTests/testRotationFixturesReturnToPortraitAfterEverySupportedPose()",
    "ShellIPadWorkspaceTests/testRecordPanesOpenOnTheNewestRecordAndKeepTheChoiceAcrossWidthsAndHiddenAmounts()",
    "ShellIPadWorkspaceTests/testMovingTheOpenRecordToTrashOpensTheNextNewestRecord()",
    "ShellIPadWorkspaceTests/testPushedPagesKeepTheirReadableColumn()",
    "ShellIPadWorkspaceTests/testOverviewBlocksFlowInColumnsAndLargestTextKeepsOneColumn()",
]


def normal_summary(**updates):
    summary = {"totalTestCount": len(IPAD_CASES), "passedTests": len(IPAD_CASES), "failedTests": 0, "skippedTests": 0,
               "expectedFailures": 0, "result": "Passed", "testFailures": []}
    summary.update(updates)
    return summary


def ipad_tree(identifiers=IPAD_CASES):
    return {"testNodes": [{"nodeType": "UI test bundle", "name": "VeyrandiUITests", "children": [
        {"nodeType": "Test Case", "name": identifier.split("/")[1],
         "nodeIdentifier": identifier, "result": "Passed"} for identifier in identifiers
    ]}]}


PACKAGE_FLAGS = ["--jobs", "4", "--enable-code-coverage", "-Xswiftc", "-Xllvm", "-Xswiftc",
                 "-instrprof-atomic-counter-update-all", "-Xswiftc", "-warnings-as-errors"]
BUILD_CALL = ["swift", "build", "--build-tests", *PACKAGE_FLAGS]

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
        self.assertEqual(result.returncode, 2)
        self.assertIn("Unknown test lane", result.stderr)
        self.assertNotIn("VEYRANDI_SIMULATOR_ID", result.stderr)

    def test_complete_lane_needs_the_full_flag_before_device_selection(self):
        environment = os.environ.copy()
        environment.pop("VEYRANDI_SIMULATOR_ID", None)
        for arguments, message in (
            ((), "Usage"),
            (("ui",), "needs --full"),
            (("ipad",), "needs --full"),
            (("all",), "needs --full"),
            (("ui", "VeyrandiUITests"), "Test filters need"),
            (("--full", "ui", "VeyrandiUITests/SampleTests"), "takes no test filters"),
            (("ui", "VeyrandiUITests/SampleTests", "--full"), "takes no test filters"),
        ):
            with self.subTest(arguments=arguments):
                result = subprocess.run(
                    ["bash", str(ROOT / "tools/test-ios.sh"), *arguments],
                    env=environment, capture_output=True, text=True, check=False,
                )
                self.assertEqual(result.returncode, 2, result.stderr)
                self.assertIn(message, result.stderr)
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
        (self.root / "UITests").mkdir()
        (self.root / "UITests/SampleTests.swift").write_text(
            "final class SampleTests: XCTestCase {\n"
            "    func testNormal() async {\n        launch(ShellLaunch.english)\n    }\n\n"
            "    func testLargest() async {\n        launch(ShellLaunch.english + ShellLaunch.largestText)\n    }\n}\n",
            encoding="utf-8",
        )
        (self.root / "UITests/OtherTests.swift").write_text(
            "final class OtherTests: XCTestCase {}\n\n"
            "extension SampleTests {\n"
            "    func testLargestInExtension() async {\n        launch(ShellLaunch.largestText)\n    }\n}\n",
            encoding="utf-8",
        )
        (self.root / "tools/stage-ui-fixtures.py").write_text(
            "import sys\nfrom pathlib import Path\nPath('.fixtures-staged').write_text(sys.argv[1])\n",
            encoding="utf-8",
        )
        self.command("xcrun", '''
printf "%s\\n" "$@" >> "$LANE_XCRUN_ARGUMENTS_PATH"
if [ "$1" = simctl ]; then
    printf "%s" "$LANE_SIMULATORS_JSON"
elif [ "$1" = xcresulttool ] && [ "$2" = get ] && [ "$3" = test-results ]; then
    if [ "${LANE_REQUIRE_NATIVE_EXIT:-0}" = 1 ]; then
        test "$(cat "${6%.xcresult}-native-exit.txt")" = "${LANE_XCODE_STATUS:-0}"
    fi
    if [ "${LANE_EXPORT_STATUS:-0}" -ne 0 ]; then exit "$LANE_EXPORT_STATUS"; fi
    case "$4" in
        summary) printf "%s" "$LANE_SUMMARY_JSON" ;;
        tests) printf "%s" "$LANE_TESTS_JSON" ;;
        *) exit 73 ;;
    esac
else
    exit 73
fi
''')
        self.command("xcodebuild", '\n'.join([
            'printf "%s\\n" "$@" > "$LANE_ARGUMENTS_PATH"',
            'printf "%s\\n" "$SNAPSHOT_ARTIFACTS" "$VEYRANDI_RECORD_SNAPSHOTS" "$TZ" > "$LANE_ENVIRONMENT_PATH"',
            'while [ "$#" -gt 0 ]; do',
            '    if [ "$1" = -resultBundlePath ]; then',
            '        test ! -e "$2"; mkdir -p "$2"; printf original > "$2/raw-marker"; break',
            '    fi',
            '    shift',
            'done',
            'printf "native output\\n"',
            'printf "snapshot-artifacts=%s\\n" "$SNAPSHOT_ARTIFACTS"',
            'printf "record-snapshots=%s\\n" "$VEYRANDI_RECORD_SNAPSHOTS"',
            'exit "${LANE_XCODE_STATUS:-0}"',
        ]))
        self.arguments = self.root / "arguments.txt"
        self.xcrun_arguments = self.root / "xcrun-arguments.txt"
        self.environment = os.environ.copy()
        self.environment.pop("VEYRANDI_TEST_OUTPUT_ROOT", None)
        self.environment.update({
            "PATH": str(self.root / "bin") + os.pathsep + self.environment["PATH"],
            "VEYRANDI_SIMULATOR_ID": "dedicated-device",
            "LANE_ARGUMENTS_PATH": str(self.arguments),
            "LANE_ENVIRONMENT_PATH": str(self.root / "environment.txt"),
            "LANE_XCRUN_ARGUMENTS_PATH": str(self.xcrun_arguments),
        })

    def command(self, name, body):
        path = self.root / "bin" / name
        path.write_text("#!/bin/bash\nset -euo pipefail\n" + body, encoding="utf-8")
        path.chmod(0o755)

    def assert_whole_lane_selected(self, arguments):
        self.assertEqual([argument for argument in arguments if argument.startswith("-only-testing:")], [])
        self.assertEqual([argument for argument in arguments if argument.startswith("-skip-testing:")], [])

    def run_lane(self, lane, device_type="iPad-Pro-13-inch-M5-12GB", available=True, summary=None, tests=None,
                 environment=None, filters=()):
        environment = dict(self.environment if environment is None else environment)
        environment["LANE_SUMMARY_JSON"] = json.dumps(normal_summary() if summary is None else summary)
        environment["LANE_TESTS_JSON"] = json.dumps(ipad_tree() if tests is None else tests)
        environment["LANE_SIMULATORS_JSON"] = json.dumps({"devices": {"iOS-27": [{
            "udid": "dedicated-device", "isAvailable": available,
            "deviceTypeIdentifier": "com.apple.CoreSimulator.SimDeviceType." + device_type,
        }]}})
        selection = [lane, *filters] if filters else [lane, "--full"]
        return subprocess.run(
            ["bash", str(self.root / "tools/test-ios.sh"), *selection],
            env=environment, capture_output=True, text=True, check=False,
        )

    def test_artifacts_use_the_default_or_explicit_root_including_spaces(self):
        with tempfile.TemporaryDirectory(prefix="external artifacts ") as external:
            for given in (None, external):
                with self.subTest(output_root=given):
                    self.environment.pop("VEYRANDI_TEST_OUTPUT_ROOT", None)
                    if given is not None:
                        self.environment["VEYRANDI_TEST_OUTPUT_ROOT"] = given
                    self.environment["LANE_REQUIRE_NATIVE_EXIT"] = "1"
                    result = self.run_lane("ipad")
                    self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
                    output = pathlib.Path(given) if given is not None else self.root / ".local-output"
                    arguments = self.arguments.read_text().splitlines()
                    bundle = self.root / arguments[arguments.index("-resultBundlePath") + 1]
                    self.assertEqual(bundle.parent, output)
                    self.assertEqual((bundle / "raw-marker").read_text(), "original")
                    stem = bundle.with_suffix("")
                    self.assertEqual(pathlib.Path(str(stem) + "-native-exit.txt").read_text(), "0\n")
                    self.assertEqual(json.loads(pathlib.Path(str(stem) + "-summary.json").read_text()), normal_summary())
                    self.assertEqual(json.loads(pathlib.Path(str(stem) + "-tests.json").read_text()), ipad_tree())
                    self.assertEqual(next(output.glob("tests-*.log")).read_text().splitlines()[0], "native output")
                    environment = (self.root / "environment.txt").read_text().splitlines()
                    differences = bundle.name.replace("tests-ipad-", "snapshot-diffs-").removesuffix(".xcresult")
                    self.assertEqual(pathlib.Path(environment[0]), output / differences)
                    self.assertEqual(environment[1:], ["0", "UTC"])

    def test_repeated_external_runs_preserve_the_previous_raw_result_and_sidecars(self):
        output = self.root / "external artifacts"
        self.environment["VEYRANDI_TEST_OUTPUT_ROOT"] = str(output)
        first = self.run_lane("ipad")
        self.assertEqual(first.returncode, 0, first.stderr)
        retained = {path: path.read_bytes() for path in output.rglob("*")
                    if path.is_file() and path.name != "test-ios.log"}
        second = self.run_lane("ipad")
        self.assertEqual(second.returncode, 0, second.stderr)
        self.assertEqual(len(list(output.glob("*.xcresult"))), 2)
        self.assertTrue(retained)
        for path, original in retained.items():
            self.assertEqual(path.read_bytes(), original, str(path))

    def test_native_exit_is_retained_before_an_sdk_export_failure(self):
        output = self.root / "external artifacts"
        self.environment.update(VEYRANDI_TEST_OUTPUT_ROOT=str(output),
                                LANE_REQUIRE_NATIVE_EXIT="1", LANE_EXPORT_STATUS="73")
        for native_exit in ("65", "0"):
            with self.subTest(native_exit=native_exit):
                self.environment["LANE_XCODE_STATUS"] = native_exit
                result = self.run_lane("ui")
                self.assertEqual(result.returncode, 73, result.stdout + result.stderr)
                arguments = self.arguments.read_text().splitlines()
                bundle = pathlib.Path(arguments[arguments.index("-resultBundlePath") + 1])
                self.assertEqual(bundle.parent, output)
                native_exit_path = pathlib.Path(str(bundle.with_suffix("")) + "-native-exit.txt")
                self.assertEqual(native_exit_path.read_text(), native_exit + "\n")
                self.assertEqual((bundle / "raw-marker").read_text(), "original")
                self.assertEqual(next(output.glob("tests-*.log")).read_text().splitlines()[0], "native output")
                self.assertNotIn("tests passed. Results:", result.stdout)

    def test_log_open_failure_does_not_invent_a_native_exit(self):
        output = self.root / "external artifacts"
        output.mkdir(parents=True)
        self.command("date", 'printf "fixed\\n"')
        self.command("mkdir", '''if [ "$1" = -p ]; then /bin/mkdir "$@"; else exit 71; fi
for path in "$@"; do
    if [ "$path" != -p ]; then /bin/mkdir -p "$path/tests-ui-fixed-$PPID.log"; fi
done
''')
        self.environment["VEYRANDI_TEST_OUTPUT_ROOT"] = str(output)
        result = self.run_lane("ui")
        self.assertNotEqual(result.returncode, 0)
        self.assertFalse(self.arguments.exists(), "The native command must not have started")
        self.assertEqual(list(output.glob("*-native-exit.txt")), [])
        self.assertFalse(self.xcrun_arguments.exists(), "No SDK export can run without native execution")

    def test_external_all_keeps_full_selection_and_native_execution_settings(self):
        self.environment.update(VEYRANDI_TEST_OUTPUT_ROOT=str(self.root / "external artifacts"),
                                VEYRANDI_RECORD_SNAPSHOTS="1")
        result = self.run_lane("all", "iPhone-17")
        self.assertEqual(result.returncode, 0, result.stderr)
        arguments = self.arguments.read_text().splitlines()
        self.assert_whole_lane_selected(arguments)
        for option, value in (("-jobs", "4"), ("-parallel-testing-enabled", "NO"),
                              ("-destination", "platform=iOS Simulator,id=dedicated-device"),
                              ("-derivedDataPath", ".local-output/DerivedData")):
            self.assertEqual(arguments[arguments.index(option) + 1], value)
        for setting in ("CODE_SIGNING_ALLOWED=YES", "CODE_SIGN_IDENTITY=-", "DEVELOPMENT_TEAM=", "test",
                        "-disableAutomaticPackageResolution", "-onlyUsePackageVersionsFromResolvedFile"):
            self.assertIn(setting, arguments)
        self.assertEqual((self.root / "environment.txt").read_text().splitlines()[1:], ["0", "UTC"])
        self.assertFalse((self.root / ".local-output/test-ios.log").exists())

    def test_external_root_preserves_the_other_complete_lane_selections(self):
        self.environment["VEYRANDI_TEST_OUTPUT_ROOT"] = str(self.root / "external artifacts")
        selections = {
            "unit": ["VeyrandiCoreTests", "VeyrandiMotionTests", "VeyrandiTypographyTests", "VeyrandiCardTests",
                     "VeyrandiShellTests", "VeyrandiApplicationTests", "VeyrandiIntegrationsTests", "VeyrandiPersistenceTests",
                     "VeyrandiAppTests", "VeyrandiWidgetTests"],
            "ui": ["VeyrandiUITests"], "e2e": ["VeyrandiE2ETests"], "snapshot": ["VeyrandiSnapshotTests"],
        }
        for lane, bundles in selections.items():
            with self.subTest(lane=lane):
                result = self.run_lane(lane)
                self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
                arguments = self.arguments.read_text().splitlines()
                self.assertEqual([argument for argument in arguments if argument.startswith("-only-testing:")],
                                 ["-only-testing:" + bundle for bundle in bundles])
                skips = [argument for argument in arguments if argument.startswith("-skip-testing:")]
                self.assertEqual(skips, ["-skip-testing:VeyrandiUITests/SampleTests/testLargestInExtension",
                                         "-skip-testing:VeyrandiUITests/SampleTests/testLargest"] if lane == "ui" else [])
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
        self.assertEqual(len(IPAD_CASES), 16)
        self.assertEqual(selections, ["-only-testing:VeyrandiUITests/" + identifier.removesuffix("()")
                                     for identifier in sorted(IPAD_CASES)])
        self.assertIn("platform=iOS Simulator,id=dedicated-device", arguments)

    def test_ipad_selection_generation_failure_cannot_start_native_execution(self):
        (self.root / "tools/verify-test-results.py").write_text(
            "print('-only-testing:VeyrandiUITests/ShellIPadTests/testOther')\nraise SystemExit(73)\n",
            encoding="utf-8",
        )
        result = self.run_lane("ipad")
        self.assertEqual(result.returncode, 73, result.stdout + result.stderr)
        self.assertFalse(self.arguments.exists())
        self.assertNotIn("xcresulttool", self.xcrun_arguments.read_text())

    def test_empty_or_class_only_ipad_selection_cannot_start_native_execution(self):
        for output in ("", "-only-testing:VeyrandiUITests/ShellIPadTests"):
            with self.subTest(output=output):
                (self.root / "tools/verify-test-results.py").write_text(
                    "print(" + repr(output) + ")\n", encoding="utf-8",
                )
                result = self.run_lane("ipad")
                self.assertNotEqual(result.returncode, 0, result.stdout + result.stderr)
                self.assertFalse(self.arguments.exists())
                self.assertNotIn("xcresulttool", self.xcrun_arguments.read_text())

    def test_every_normal_lane_rejects_zero_executed_tests(self):
        for lane in ("all", "unit", "ui", "e2e", "snapshot", "ipad"):
            with self.subTest(lane=lane):
                result = self.run_lane(lane, summary=normal_summary(totalTestCount=0, passedTests=0))
                self.assertNotEqual(result.returncode, 0, "Zero executed tests must not earn a lane pass")
                self.assertNotIn("tests passed. Results:", result.stdout)

    def test_ipad_lane_rejects_missing_or_extra_passed_cases(self):
        original = [identifier for identifier in IPAD_CASES if "/testEntryMethodInk" not in identifier]
        self.assertEqual(len(original), 14)
        for identifiers in (original, IPAD_CASES[:-1], IPAD_CASES + ["UnknownTests/testOther()"]):
            with self.subTest(identifiers=identifiers):
                result = self.run_lane(
                    "ipad", summary=normal_summary(totalTestCount=len(identifiers), passedTests=len(identifiers)),
                    tests=ipad_tree(identifiers),
                )
                self.assertNotEqual(result.returncode, 0, result.stdout + result.stderr)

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

    def test_ui_lane_keeps_the_ui_bundle_without_the_largest_text_tests(self):
        result = self.run_lane("ui", "iPhone-17")
        self.assertEqual(result.returncode, 0, result.stderr)
        selections = [line for line in self.arguments.read_text().splitlines() if line.startswith(("-only-testing:", "-skip-testing:"))]
        self.assertEqual(selections, ["-only-testing:VeyrandiUITests",
                                      "-skip-testing:VeyrandiUITests/SampleTests/testLargestInExtension",
                                      "-skip-testing:VeyrandiUITests/SampleTests/testLargest"])

    def test_large_text_lane_selects_only_the_largest_text_tests_on_four_clones(self):
        result = self.run_lane("large-text", "iPhone-17")
        self.assertEqual(result.returncode, 0, result.stderr)
        arguments = self.arguments.read_text().splitlines()
        self.assertEqual([line for line in arguments if line.startswith(("-only-testing:", "-skip-testing:"))],
                         ["-only-testing:VeyrandiUITests/SampleTests/testLargestInExtension",
                          "-only-testing:VeyrandiUITests/SampleTests/testLargest"])
        self.assertIn("-parallel-testing-worker-count", arguments)
        self.assertTrue((self.root / ".fixtures-staged").exists())

    def test_large_text_lane_without_cases_cannot_start_native_execution(self):
        (self.root / "UITests/SampleTests.swift").unlink()
        (self.root / "UITests/OtherTests.swift").unlink()
        result = self.run_lane("large-text", "iPhone-17")
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("must select its test methods", result.stderr)
        self.assertFalse(self.arguments.exists())

    def test_complete_ui_lane_uses_four_clones_and_a_filtered_run_uses_one_device(self):
        cases = [((), None, ["-parallel-testing-enabled", "YES", "-parallel-testing-worker-count", "4"]),
                 (("VeyrandiUITests/LaunchTests",), None, ["-parallel-testing-enabled", "NO"]),
                 ((), "1", ["-parallel-testing-enabled", "NO"]),
                 (("VeyrandiUITests/LaunchTests",), "3",
                  ["-parallel-testing-enabled", "YES", "-parallel-testing-worker-count", "3"])]
        for filters, workers, expected in cases:
            with self.subTest(filters=filters, workers=workers):
                environment = dict(self.environment)
                environment.pop("VEYRANDI_TEST_WORKERS", None)
                if workers is not None:
                    environment["VEYRANDI_TEST_WORKERS"] = workers
                result = self.run_lane("ui", "iPhone-17", environment=environment, filters=filters)
                self.assertEqual(result.returncode, 0, result.stderr)
                arguments = self.arguments.read_text().splitlines()
                parallel = [argument for index, argument in enumerate(arguments)
                            if argument.startswith("-parallel-testing")
                            or arguments[index - 1].startswith("-parallel-testing")]
                self.assertEqual(parallel, expected)

    def test_filters_replace_the_lane_selection(self):
        result = self.run_lane("ui", "iPhone-17", filters=(
            "VeyrandiUITests/NativeTransactionsTests", "VeyrandiUITests/ShellPrivacyTests/testHidden"))
        self.assertEqual(result.returncode, 0, result.stderr)
        selections = [line for line in self.arguments.read_text().splitlines() if line.startswith("-only-testing:")]
        self.assertEqual(selections, ["-only-testing:VeyrandiUITests/NativeTransactionsTests",
                                      "-only-testing:VeyrandiUITests/ShellPrivacyTests/testHidden"])

    def test_the_shell_device_wins_and_an_unset_one_comes_from_the_mise_environment(self):
        self.command("mise", 'test "$*" = "env --json"\nprintf \'{"VEYRANDI_SIMULATOR_ID": "mise-device"}\'\n')
        without = dict(self.environment)
        without.pop("VEYRANDI_SIMULATOR_ID")
        for environment, expected in ((self.environment, "dedicated-device"), (without, "mise-device")):
            with self.subTest(expected=expected):
                result = self.run_lane("unit", environment=environment, filters=("VeyrandiCoreTests/MoneyTests",))
                self.assertEqual(result.returncode, 0, result.stderr)
                self.assertIn(f"platform=iOS Simulator,id={expected}", self.arguments.read_text().splitlines())
        self.command("mise", "exit 1\n")
        result = self.run_lane("unit", environment=without, filters=("VeyrandiCoreTests/MoneyTests",))
        self.assertEqual(result.returncode, 1)
        self.assertIn(".mise.local.toml", result.stderr)

    def test_only_the_lanes_with_capture_tests_stage_their_fixtures(self):
        staged = self.root / ".fixtures-staged"
        for lane, expected in (("unit", False), ("e2e", False), ("ui", True), ("all", True)):
            with self.subTest(lane=lane):
                staged.unlink(missing_ok=True)
                result = self.run_lane(lane, "iPhone-17")
                self.assertEqual(result.returncode, 0, result.stderr)
                self.assertEqual(staged.exists(), expected)
                if expected:
                    self.assertEqual(staged.read_text(), "dedicated-device")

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
        self.assert_whole_lane_selected(arguments)


class PackageCheckCommandTests(unittest.TestCase):
    """Verify the public check command without compiling or accepting coverage."""

    def test_check_bounds_execution_and_exports_every_bundle(self):
        self.assert_check_command(coverage_status=0)

    def test_coverage_failure_preserves_the_combined_report_before_verification(self):
        self.assert_check_command(coverage_status=9)

    def test_failed_checks_are_reported_apart_and_stop_before_package_tests(self):
        self.assert_check_command(probe_status=1)

    def test_one_failed_check_is_named_and_stops_before_package_tests(self):
        self.assert_check_command(probe_status=1, failing_probes=["project"])

    def test_a_failed_package_build_is_named_and_stops_before_package_tests(self):
        self.assert_check_command(build_status=1)

    def test_an_exact_cache_hit_runs_the_restored_tests_without_a_build(self):
        self.assert_check_command(mode="host", cache_hit=True)

    def test_a_different_tool_version_stops_before_any_source_check(self):
        self.assert_check_command(xcodegen_version="Version: 2.45.0")

    def test_ci_always_retains_the_exact_combined_coverage_report(self):
        workflow = (ROOT / ".github/actions/retain-ios-results/action.yml").read_text(encoding="utf-8")
        retention = workflow.split("    - name: Retain test results and diagnostics\n", 1)[1]
        self.assertIn("always()", retention)
        self.assertIn("      uses: actions/upload-artifact@", retention)
        self.assertIn("          .local-output/package-coverage.json\n", retention)
        self.assertIn("          .local-output/tests-*-summary.json\n", retention)
        self.assertIn("          .local-output/tests-*-tests.json\n", retention)

    def assert_check_command(self, coverage_status=0, probe_status=0, failing_probes=None,
                             xcodegen_version="Version: 2.49.0", build_status=0, mode=None, cache_hit=False):
        probes = {"screen-text": "tools/screen_text_lint.py", "project": "tools/verify-project.py",
                  "color-tokens": "tools/color_tokens.py"}
        failing_probes = failing_probes or (list(probes) if probe_status else [])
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
            restored_counters = root / ".build/out/Products/Debug/codecov"
            restored_counters.mkdir(parents=True)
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
                "if name == 'xcodegen': print(os.environ['CHECK_XCODEGEN_VERSION'])\n"
                # actionlint starts before the probe checks and waits for one, so a sequential script fails here.
                "if name == 'actionlint':\n"
                "    import time\n"
                "    deadline = time.monotonic() + 10\n"
                "    while 'color_tokens.py' not in pathlib.Path(os.environ['CHECK_CALLS']).read_text():\n"
                "        if time.monotonic() > deadline: sys.exit(3)\n"
                "        time.sleep(0.01)\n"
                "if name == 'swift' and sys.argv[1] == 'build':\n"
                "    print('controlled build failure')\n"
                "    sys.exit(int(os.environ['CHECK_BUILD_STATUS']))\n"
                "if name == 'swift' and '--show-codecov-path' in sys.argv:\n"
                "    print(os.environ['CHECK_REPORT'])\n"
                "if name == 'xcrun': print('{}')\n"
                "probes = json.loads(os.environ['CHECK_PROBES'])\n"
                "if name == 'python3' and len(sys.argv) > 1 and sys.argv[1] in probes.values():\n"
                "    probe = next(key for key, path in probes.items() if path == sys.argv[1])\n"
                "    if probe in os.environ['CHECK_FAILING_PROBES'].split(','):\n"
                "        print('FAIL controlled check ' + probe)\n"
                "        print('Gate: 1 failure(s), 0 warning(s).')\n"
                "        print('controlled check stderr ' + probe, file=sys.stderr)\n"
                "        sys.exit(int(os.environ['CHECK_PROBE_STATUS']))\n"
                "    sys.exit(0)\n"
                "if name == 'python3' and 'tools/verify-coverage.py' in sys.argv:\n"
                "    retained = pathlib.Path('.local-output/package-coverage.json')\n"
                "    if retained.exists():\n"
                "        pathlib.Path(os.environ['CHECK_SEEN_REPORT']).write_bytes(retained.read_bytes())\n"
                "    sys.exit(int(os.environ['CHECK_COVERAGE_STATUS']))\n", encoding="utf-8",
            )
            stub.chmod(0o755)
            for name in ("xcodegen", "actionlint", "zizmor", "gitleaks", "ruff", "shellcheck", "python3", "plutil", "swift", "xcrun"):
                (root / "bin" / name).symlink_to(stub)
            environment = os.environ.copy()
            # A CI phase sets this for the real check; the test asserts the plain command.
            environment.pop("VEYRANDI_PACKAGE_EVENTS", None)
            environment.pop("VEYRANDI_PACKAGE_CACHE_HIT", None)
            if cache_hit:
                environment.update({"GITHUB_ACTIONS": "true", "VEYRANDI_PACKAGE_CACHE_HIT": "true"})
            environment.update({
                "PATH": str(root / "bin") + os.pathsep + environment["PATH"],
                "CHECK_CALLS": str(calls),
                "CHECK_REPORT": str(codecov / "Module6Tests.json"),
                "CHECK_SEEN_REPORT": str(root / "seen-report.json"),
                "CHECK_COVERAGE_STATUS": str(coverage_status),
                "CHECK_PROBES": json.dumps(probes),
                "CHECK_PROBE_STATUS": str(probe_status),
                "CHECK_FAILING_PROBES": ",".join(failing_probes),
                "CHECK_XCODEGEN_VERSION": xcodegen_version,
                "CHECK_BUILD_STATUS": str(build_status),
            })
            result = subprocess.run(
                ["bash", str(root / "tools/check.sh"), *([mode] if mode else [])], env=environment,
                capture_output=True, text=True, check=False,
            )
            invocations = [json.loads(line) for line in calls.read_text().splitlines()]
            if xcodegen_version != "Version: 2.49.0":
                self.assertEqual(result.returncode, 1, result.stderr)
                self.assertIn("Use XcodeGen 2.49.0.", result.stderr)
                self.assertEqual(invocations, [["xcodegen", "--version"]])
                return
            self.assertEqual(result.returncode, probe_status or coverage_status or build_status, result.stderr)
            swift_calls = [call for call in invocations if call[0] == "swift"]
            if build_status:
                self.assertEqual(result.returncode, build_status, result.stderr)
                self.assertIn("package-build failed:\ncontrolled build failure\n", result.stderr)
                self.assertEqual(swift_calls, [BUILD_CALL])
                return
            if probe_status:
                probe_calls = [call for call in invocations
                               if call[0] == "python3" and len(call) > 1 and call[1] in probes.values()]
                # Concurrent checks start in any order.
                self.assertEqual(sorted(call[1] for call in probe_calls), sorted(probes.values()), probe_calls)
                # The package build runs with the source checks; the tests wait for them.
                self.assertEqual(swift_calls, [BUILD_CALL])
                self.assertIn(["plutil", "-lint", "App/PrivacyInfo.xcprivacy", "Widgets/PrivacyInfo.xcprivacy",
                               "Share/PrivacyInfo.xcprivacy", "Mac/PrivacyInfo.xcprivacy"], invocations, "checks after the failed ones still run")
                # Each failed check prints its own log in one block, apart from the other checks.
                blocks = re.split(r"^(" + "|".join(probes) + r") failed:\n", result.stderr, flags=re.M)[1:]
                reported = dict(zip(blocks[::2], blocks[1::2], strict=True))
                self.assertEqual(sorted(reported), sorted(failing_probes))
                for probe in failing_probes:
                    self.assertEqual(sorted(reported[probe].splitlines()), sorted([
                        f"FAIL controlled check {probe}", "Gate: 1 failure(s), 0 warning(s).",
                        f"controlled check stderr {probe}"]))
                return
            # Only an exact cache hit skips the build; its products bring no coverage counters.
            self.assertEqual(restored_counters.exists(), not cache_hit)
            self.assertEqual(swift_calls, [
                *([] if cache_hit else [BUILD_CALL]),
                ["swift", "test", "--experimental-maximum-parallelization-width", "4", *PACKAGE_FLAGS, "--skip-build"],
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
