#!/usr/bin/env python3
"""Reject empty or incomplete normal Simulator results from the current SDK."""
import argparse
import json
import pathlib
import re
import sys

LARGE_TEXT_MARKERS = (
    "ShellLaunch.largestText", "UICTContentSizeCategoryAccessibilityXXXL", "largestText: true", "largest: true")
TEST_METHOD = re.compile(r"^\s*func (test\w+)\(\)[^{\n]*\{", re.MULTILINE)
TEST_CLASS = re.compile(r"^(?:final )?class (\w+)\s*:\s*XCTestCase", re.MULTILINE)
TEST_OWNER = re.compile(r"^(?:(?:final )?class|extension) (\w+)", re.MULTILINE)

IPAD_CASES = {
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
    "NativeLongevityTests/testAFutureBirthYearIsNotSaved()",
}


def large_text_cases(source_root):
    """Return Class/method for each UI test whose own body launches the largest text size."""
    sources = [path.read_text(encoding="utf-8") for path in sorted(pathlib.Path(source_root).glob("*.swift"))]
    test_classes = {match.group(1) for source in sources for match in TEST_CLASS.finditer(source)}
    cases = []
    for source in sources:
        classes = [(match.start(), match.group(1)) for match in TEST_OWNER.finditer(source)]
        for match in TEST_METHOD.finditer(source):
            depth, index = 1, match.end()
            while depth and index < len(source):
                depth += {"{": 1, "}": -1}.get(source[index], 0)
                index += 1
            body = source[match.end():index]
            owner = next((name for start, name in reversed(classes) if start < match.start()), None)
            if owner in test_classes and any(marker in body for marker in LARGE_TEXT_MARKERS):
                cases.append(f"{owner}/{match.group(1)}")
    return cases


def test_cases(nodes, bundle=None):
    if not isinstance(nodes, list):
        raise ValueError("SDK testNodes and children must be arrays.")
    cases = []
    for node in nodes:
        if not isinstance(node, dict):
            raise ValueError("SDK test nodes must be objects.")
        if node.get("nodeType") in ("Failure Message", "Skip Message", "Expected Failure") or (
            node.get("nodeType") in ("Test Case Run", "Repetition")
            and node.get("result") not in (None, "Passed")
        ) or (
            node.get("nodeType") == "Arguments" and node.get("result") != "Passed"
        ):
            raise ValueError("The test tree contains a failed, skipped, or expected-failure execution.")
        owner = node.get("name") if node.get("nodeType") in ("UI test bundle", "Unit test bundle") else bundle
        if node.get("nodeType") == "Test Case":
            cases.append((owner, node.get("nodeIdentifier"), node.get("result")))
        cases.extend(test_cases(node.get("children", []), owner))
    return cases


def expected_cases(inventory):
    if not isinstance(inventory, list) or not inventory:
        raise ValueError("The expected inventory must be a nonempty array.")
    expected = []
    for item in inventory:
        if not isinstance(item, dict) or set(item) != {"bundle", "identifier"} or any(
            not isinstance(item[key], str) or not item[key] or any(ord(char) < 32 for char in item[key])
            for key in ("bundle", "identifier")
        ):
            raise ValueError("The expected inventory must contain bundle and identifier strings.")
        expected.append((item["bundle"], item["identifier"], "Passed"))
    if len(set(expected)) != len(expected):
        raise ValueError("The expected inventory must contain distinct leaves.")
    return expected


def verify(lane, summary, tests=None, inventory=None):
    if not isinstance(summary, dict):
        raise ValueError("SDK summary must be an object.")
    for key in ("totalTestCount", "passedTests", "failedTests", "skippedTests", "expectedFailures"):
        if type(summary.get(key)) is not int or summary[key] < 0:
            raise ValueError(f"SDK summary has an invalid or missing {key}.")
    total = summary["totalTestCount"]
    expected = expected_cases(inventory) if inventory is not None else None
    if total == 0:
        raise ValueError("The normal lane executed zero tests.")
    if summary["result"] != "Passed" or summary["passedTests"] != total or any(
        summary[key] != 0 for key in ("failedTests", "skippedTests", "expectedFailures")
    ) or summary.get("testFailures") != []:
        raise ValueError("Normal lanes require all tests passed, with no failures, skips, or expected failures.")
    if expected is not None:
        if not isinstance(tests, dict):
            raise ValueError("The exact expected inventory requires its SDK tests tree.")
        cases = test_cases(tests.get("testNodes"))
        if len(cases) != len(set(cases)):
            raise ValueError("The executed inventory must contain distinct leaves.")
        if total != len(expected) or set(cases) != set(expected):
            raise ValueError("The result must match the exact expected inventory of passed leaves.")
    if lane == "ipad":
        if total != len(IPAD_CASES):
            raise ValueError(f"The ipad lane must execute exactly {len(IPAD_CASES)} known cases.")
        if not isinstance(tests, dict):
            raise ValueError("The ipad lane requires its SDK tests tree.")
        cases = test_cases(tests.get("testNodes"))
        expected = {("VeyrandiUITests", identifier, "Passed") for identifier in IPAD_CASES}
        if len(cases) != len(expected) or set(cases) != expected:
            raise ValueError(
                f"The ipad lane must contain the {len(IPAD_CASES)} distinct known passed VeyrandiUITests cases.")
    return total


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("lane", choices=(
        "all", "unit", "ui", "large-text", "ipad", "e2e", "snapshot", "ipad-selectors", "large-text-cases"))
    parser.add_argument("summary", type=pathlib.Path, nargs="?")
    parser.add_argument("tests", type=pathlib.Path, nargs="?")
    parser.add_argument("--expected-inventory", type=pathlib.Path)
    arguments = parser.parse_args()
    if arguments.lane == "ipad-selectors":
        if any((arguments.summary, arguments.tests, arguments.expected_inventory)):
            parser.error("ipad-selectors does not accept result files.")
        for identifier in sorted(IPAD_CASES):
            print("-only-testing:VeyrandiUITests/" + identifier.removesuffix("()"))
        return 0
    if arguments.lane == "large-text-cases":
        if any((arguments.summary, arguments.tests, arguments.expected_inventory)):
            parser.error("large-text-cases does not accept result files.")
        for case in large_text_cases("UITests"):
            print(case)
        return 0
    if arguments.summary is None:
        parser.error("A normal lane requires its SDK summary file.")
    summary = None
    try:
        summary = json.loads(arguments.summary.read_text())
        tests = json.loads(arguments.tests.read_text()) if arguments.tests else None
        inventory = json.loads(arguments.expected_inventory.read_text()) if arguments.expected_inventory else None
        total = verify(arguments.lane, summary, tests, inventory)
    except (OSError, ValueError, KeyError, TypeError) as error:
        print(f"Simulator result verification failed: {error}", file=sys.stderr)
        if isinstance(summary, dict):
            failures = json.dumps(summary.get("testFailures"), ensure_ascii=True)
            limit = 16384
            if len(failures) > limit:
                # Keep the console record valid JSON even when a message is unusually large.
                failures = json.dumps({"truncated": True, "rawJSONPrefix": failures[:2000]}, ensure_ascii=True)
            print("SDK testFailures: " + failures, file=sys.stderr)
        return 1
    print(f"Verified {arguments.lane} xcresult: {total}/{total} tests passed.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
