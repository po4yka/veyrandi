#!/usr/bin/env python3
"""Accept only the complete, expected recording failure inventory."""
import json
import pathlib
import sys

SHELL_CASES = {"testShellPhoneLight", "testShellPhoneDark", "testShellPhoneAccessibility5", "testShellPhoneRussian",
               "testShellPhoneRightToLeft", "testShellPadPortrait", "testShellPadLandscape", "testPrivacyCover"}
CARD_CASES = {"testCardValuesEnglish", "testCardValuesRussian", "testCardLongNameNarrow", "testCardLongNameWide",
              "testCardAccessibility3", "testCardEstimate", "testCardIncomplete", "testCardError", "testCardHidden",
              "testCardPageDark", "testCardUncategorized", "testSentenceAccountChip", "testHeroOverflowAccessibility3",
              "testCardValuesDark", "testSentenceChipLarge", "testSentenceRightToLeft", "testSentenceIncreaseContrast",
              "testSentenceReduceTransparency", "testSentenceCastMiddle"}
ORB_CASES = {"testOrbsLight", "testOrbsDark", "testOrbsIncreasedContrast", "testOrbStatusEnglish", "testOrbStatusRussian",
             "testOrbStatusEnglishDark", "testOrbStatusRussianDark", "testOrbSequencesLight", "testOrbSequencesDark",
             "testOrbSequencesIncreasedContrastLight", "testOrbSequencesIncreasedContrastDark"}
SPECTRUM_CASES = {"testSpectrumLight", "testSpectrumDark", "testSpectrumIncreasedContrast",
                  "testSpectrumIncreasedContrastDark", "testSpectrumAccessibility3", "testSpectrumOneCategory",
                  "testSpectrumDominantCategory", "testSpectrumSmallTail", "testSpectrumHidden", "testSpectrumHiddenDark",
                  "testSpectrumHiddenAccessibility3", "testSpectrumIncomplete", "testSpectrumNegativeCategory",
                  "testSpectrumEmpty"}
HEM_CASES = {"testHemStatesLight", "testHemStatesDark", "testHemStatesIncreasedContrast",
             "testHemStatesIncreasedContrastDark", "testHemStatesAccessibility3", "testHemStatesRightToLeft"}
GOAL_CASES = {"testGoalTileLight", "testGoalTileDark", "testGoalTileIncreasedContrast", "testGoalTileAccessibility3",
              "testGoalTileRightToLeft", "testGoalTileSage", "testGoalLeadLight", "testGoalLeadDark",
              "testGoalLeadIncreasedContrast", "testGoalLeadAccessibility3", "testGoalLeadRightToLeft"}
DAY_LINE_CASES = {"testStatesLight", "testStatesDark", "testStatesIncreasedContrast", "testStatesAccessibilityText",
                  "testStatesRightToLeft"}
RESERVE_CASES = {"testReserveStatesLight", "testReserveStatesDark", "testReserveStatesIncreasedContrastLight",
                 "testReserveStatesIncreasedContrastDark", "testReserveStatesAccessibilityText"}
ELEMENT_CASES = SPECTRUM_CASES | HEM_CASES | GOAL_CASES | DAY_LINE_CASES | RESERVE_CASES
RECORD_CASES = {"testRecordOriginLight", "testRecordOriginDark", "testRecordOriginRussian",
                "testRecordOriginLongName", "testRecordOriginAccessibility3"}
CASES = SHELL_CASES | CARD_CASES | ORB_CASES | ELEMENT_CASES | RECORD_CASES
# Tests of the bundle that compare no image. They pass in record mode.
PASSING_TESTS = {"testLargestTextTitleIsReadable", "testRecognizedTextReadsTopToBottomWhateverTheObservationOrder",
                 "testRecognizedTextReadsOneVisualLineLeftToRight"}


def verify_summary(summary):
    # Every image case fails in record mode; the readability test and the two text-reading tests must pass.
    expected_counts = {"totalTestCount": len(CASES) + len(PASSING_TESTS), "failedTests": len(CASES),
                       "passedTests": len(PASSING_TESTS), "skippedTests": 0, "expectedFailures": 0,
                       "result": "Failed"}
    if any(summary.get(key) != value for key, value in expected_counts.items()):
        raise ValueError("Unexpected recording result counts; inspect the result bundle.")
    failures = summary.get("testFailures", [])
    names = {failure.get("testName", "").removesuffix("()") for failure in failures}
    if len(failures) != len(CASES) or names != CASES or any(
        failure.get("targetName") != "VeyrandiSnapshotTests"
        or "Record mode is on. Automatically recorded snapshot" not in failure.get("failureText", "")
        for failure in failures
    ):
        raise ValueError("Unexpected recording failures; do not accept these candidates.")


if __name__ == "__main__":
    if len(sys.argv) != 3:
        raise SystemExit("Usage: verify_recording.py <summary.json> <candidate-directory>")
    try:
        summary = json.loads(pathlib.Path(sys.argv[1]).read_text())
        verify_summary(summary)
        directory = pathlib.Path(sys.argv[2])
        expected_files = {f"{name}.1.png" for name in CASES}
        if {p.name for p in directory.glob("*.png")} != expected_files:
            raise ValueError("The candidate set is incomplete or contains unexpected images.")
        for name in expected_files:
            candidate = directory / name
            if not candidate.read_bytes().startswith(b"\x89PNG\r\n\x1a\n"):
                raise ValueError(f"Invalid candidate PNG: {name}")
            if candidate.stat().st_mtime < summary["startTime"]:
                raise ValueError(f"Candidate was not produced by this recording run: {name}")
    except (ValueError, KeyError, OSError) as error:
        raise SystemExit(str(error)) from error
    print(f"{len(CASES)} recording candidates verified; the three readability tests passed. Image review is required.")
