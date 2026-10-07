#!/usr/bin/env python3
"""Fail when production line coverage falls below the tracked floor."""
import argparse
import json
import pathlib
import sys

ROOT = pathlib.Path(__file__).resolve().parents[1]


def fail(message):
    print(f"Coverage check failed: {message}", file=sys.stderr)
    return 1


def production_lines(report):
    count = covered = 0
    for export in report["data"]:
        for file in export["files"]:
            if "/Sources/" not in file["filename"]:
                continue
            lines = file["summary"]["lines"]
            count += lines["count"]
            covered += lines["covered"]
    return count, covered


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("report", type=pathlib.Path, help="SwiftPM code coverage JSON file")
    parser.add_argument("--floor-file", type=pathlib.Path, default=ROOT / "config/coverage-floor.json")
    arguments = parser.parse_args()
    try:
        report = json.loads(arguments.report.read_text())
    except OSError as error:
        return fail(f"cannot read the coverage report: {error}")
    except json.JSONDecodeError as error:
        return fail(f"the coverage report is not valid JSON: {error}")
    try:
        floor = float(json.loads(arguments.floor_file.read_text())["lines"])
        count, covered = production_lines(report)
    except (OSError, KeyError, TypeError, ValueError) as error:
        return fail(f"unusable floor file or report structure: {error!r}")
    if count == 0:
        return fail("the report has no executable lines under Sources")
    measured = 100 * covered / count
    if measured < floor:
        return fail(f"production line coverage {measured:.2f}% is below the floor {floor:.2f}%")
    print(f"Production line coverage {measured:.2f}% meets the floor {floor:.2f}%.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
