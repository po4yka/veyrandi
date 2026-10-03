#!/usr/bin/env python3
"""Accept only the complete, expected recording failure inventory."""
import json
import pathlib
import sys

CASES = {"testIPhoneLight", "testIPhoneDark", "testIPhoneAccessibility5",
         "testIPadPortrait", "testIPadLandscape"}


def verify_summary(summary):
    expected_counts = {"totalTestCount": 6, "failedTests": 5, "passedTests": 1,
                       "skippedTests": 0, "expectedFailures": 0, "result": "Failed"}
    if any(summary.get(key) != value for key, value in expected_counts.items()):
        raise ValueError("Unexpected recording result counts; inspect the result bundle.")
    failures = summary.get("testFailures", [])
    names = {failure.get("testName", "").removesuffix("()") for failure in failures}
    if len(failures) != 5 or names != CASES or any(
        failure.get("targetName") != "CostOfLifeSnapshotTests"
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
    print("Five recording candidates verified; the readability test passed. Image review is required.")
