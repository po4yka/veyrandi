#!/usr/bin/env python3
"""Reject empty or incomplete normal Simulator results from the current SDK."""
import argparse
import json
import pathlib
import sys

IPAD_CASES = {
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
}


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
        ):
            raise ValueError("The ipad tree contains a failed, skipped, or expected-failure execution.")
        owner = node.get("name") if node.get("nodeType") in ("UI test bundle", "Unit test bundle") else bundle
        if node.get("nodeType") == "Test Case":
            cases.append((owner, node.get("nodeIdentifier"), node.get("result")))
        cases.extend(test_cases(node.get("children", []), owner))
    return cases


def verify(lane, summary, tests=None):
    if not isinstance(summary, dict):
        raise ValueError("SDK summary must be an object.")
    for key in ("totalTestCount", "passedTests", "failedTests", "skippedTests", "expectedFailures"):
        if type(summary.get(key)) is not int or summary[key] < 0:
            raise ValueError(f"SDK summary has an invalid or missing {key}.")
    total = summary["totalTestCount"]
    if total == 0:
        raise ValueError("The normal lane executed zero tests.")
    if summary["result"] != "Passed" or summary["passedTests"] != total or any(
        summary[key] != 0 for key in ("failedTests", "skippedTests", "expectedFailures")
    ) or summary.get("testFailures") != []:
        raise ValueError("Normal lanes require all tests passed, with no failures, skips, or expected failures.")
    if lane == "ipad":
        if total != len(IPAD_CASES):
            raise ValueError("The ipad lane must execute exactly ten known cases.")
        if not isinstance(tests, dict):
            raise ValueError("The ipad lane requires its SDK tests tree.")
        cases = test_cases(tests.get("testNodes"))
        expected = {("VeyrandiUITests", identifier, "Passed") for identifier in IPAD_CASES}
        if len(cases) != len(expected) or set(cases) != expected:
            raise ValueError("The ipad lane must contain the ten distinct known passed VeyrandiUITests cases.")
    return total


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("lane", choices=("all", "unit", "ui", "ipad", "e2e", "snapshot"))
    parser.add_argument("summary", type=pathlib.Path)
    parser.add_argument("tests", type=pathlib.Path, nargs="?")
    arguments = parser.parse_args()
    summary = None
    try:
        summary = json.loads(arguments.summary.read_text())
        tests = json.loads(arguments.tests.read_text()) if arguments.tests else None
        total = verify(arguments.lane, summary, tests)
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
