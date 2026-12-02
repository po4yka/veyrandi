"""Recording assertions cannot hide an additional readability failure."""
import copy
import pathlib
import sys
import unittest

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[1]))
from verify_recording import (CASES, CARD_CASES, DAY_LINE_CASES, ELEMENT_CASES, GOAL_CASES, HEM_CASES, ORB_CASES,
                              RECORD_CASES, RESERVE_CASES, SPECTRUM_CASES, verify_summary)

SHELL_NAMES = {"testShellPhoneLight", "testShellPhoneDark", "testShellPhoneAccessibility5", "testShellPhoneRussian",
               "testShellPhoneRightToLeft", "testShellPadPortrait", "testShellPadLandscape", "testPrivacyCover"}
PASSING_NAMES = {"testLargestTextTitleIsReadable", "testRecognizedTextReadsTopToBottomWhateverTheObservationOrder",
                 "testRecognizedTextReadsOneVisualLineLeftToRight"}


def recording_summary():
    """The real shape of a recording: every image case fails by design and three other tests pass."""
    return {
        "totalTestCount": len(CASES) + 3, "failedTests": len(CASES), "passedTests": 3,
        "skippedTests": 0, "expectedFailures": 0, "result": "Failed",
        "testFailures": [
            {"testName": name + "()", "targetName": "VeyrandiSnapshotTests",
             "failureText": "failed - Record mode is on. Automatically recorded snapshot"}
            for name in sorted(CASES)
        ],
    }


class RecordingResultTests(unittest.TestCase):
    def test_expected_recording_failures_are_candidates_only(self):
        verify_summary(recording_summary())

    def test_card_cases_are_part_of_the_inventory(self):
        self.assertEqual(len(CARD_CASES), 19)
        self.assertTrue(CARD_CASES <= CASES)

    def test_shell_cases_complete_the_inventory(self):
        self.assertEqual(CASES - CARD_CASES - ORB_CASES - ELEMENT_CASES - RECORD_CASES, SHELL_NAMES)
        self.assertEqual(len(SPECTRUM_CASES), 14)
        self.assertEqual(len(HEM_CASES), 6)
        self.assertEqual(len(GOAL_CASES), 11)
        self.assertEqual(len(DAY_LINE_CASES), 5)
        self.assertEqual(len(RESERVE_CASES), 5)
        self.assertEqual(len(RECORD_CASES), 5)
        self.assertEqual(len(CASES), 84)

    def test_retired_hosted_sheet_cover_is_rejected(self):
        summary = recording_summary()
        summary["testFailures"] = [
            failure for failure in summary["testFailures"]
            if failure["testName"] != "testPrivacyCoverSheet()"
        ]
        summary["testFailures"].append({
            "testName": "testPrivacyCoverSheet()", "targetName": "VeyrandiSnapshotTests",
            "failureText": "failed - Record mode is on. Automatically recorded snapshot",
        })
        summary.update(totalTestCount=len(summary["testFailures"]) + 3,
                       failedTests=len(summary["testFailures"]))
        with self.assertRaises(ValueError):
            verify_summary(summary)

    def test_orb_sequences_require_both_appearances_and_contrasts(self):
        self.assertTrue({"testOrbSequencesLight", "testOrbSequencesDark",
                         "testOrbSequencesIncreasedContrastLight",
                         "testOrbSequencesIncreasedContrastDark"} <= ORB_CASES)
        self.assertEqual(len(ORB_CASES), 11)

    def test_recording_without_a_sequence_is_rejected(self):
        summary = recording_summary()
        summary["testFailures"] = [
            failure for failure in summary["testFailures"]
            if failure["testName"] != "testOrbSequencesDark()"
        ]
        with self.assertRaises(ValueError):
            verify_summary(summary)

    def test_recording_cannot_hide_an_extra_failure(self):
        for name in sorted(PASSING_NAMES):
            with self.subTest(test=name):
                summary = recording_summary()
                summary.update(failedTests=len(CASES) + 1, passedTests=2)
                summary["testFailures"].append({"testName": name + "()", "failureText": "XCTAssertTrue failed"})
                with self.assertRaisesRegex(ValueError, "counts"):
                    verify_summary(summary)

    def test_a_passing_test_cannot_replace_an_image_failure(self):
        for name in sorted(PASSING_NAMES):
            with self.subTest(test=name):
                summary = recording_summary()
                summary["testFailures"][0]["testName"] = name + "()"
                with self.assertRaisesRegex(ValueError, "failures"):
                    verify_summary(summary)

    def test_an_unexpected_failure_in_an_image_case_is_rejected(self):
        summary = copy.deepcopy(recording_summary())
        summary["testFailures"][0]["failureText"] = "Rendering timed out"
        with self.assertRaisesRegex(ValueError, "failures"):
            verify_summary(summary)


if __name__ == "__main__":
    unittest.main()
