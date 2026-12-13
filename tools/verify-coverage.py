#!/usr/bin/env python3
"""Fail when production line coverage falls below the tracked floor."""
import argparse
import json
import os
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parents[1]


def fail(message):
    print(f"Coverage check failed: {message}", file=sys.stderr)
    return 1


def production_lines(report, sources, excluded):
    count = covered = 0
    measured = set()
    prefix = f"{sources}/"
    for export in report["data"]:
        for file in export["files"]:
            name = os.path.realpath(file["filename"])
            if not name.startswith(prefix):
                continue
            measured.add(name[len(prefix):])
            if name[len(prefix):] in excluded:
                continue
            lines = file["summary"]["lines"]
            count += lines["count"]
            covered += lines["covered"]
    return count, covered, measured


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("report", type=pathlib.Path, help="SwiftPM code coverage JSON file")
    parser.add_argument("--floor-file", type=pathlib.Path, default=ROOT / "config/coverage-floor.json")
    parser.add_argument("--sources", type=pathlib.Path, default=ROOT / "Sources", help="each subdirectory with Swift files is a module")
    arguments = parser.parse_args()
    try:
        report = json.loads(arguments.report.read_text())
    except OSError as error:
        return fail(f"cannot read the coverage report: {error}")
    except json.JSONDecodeError as error:
        return fail(f"the coverage report is not valid JSON: {error}")
    try:
        policy = json.loads(arguments.floor_file.read_text())
        floor = float(policy["lines"])
        excluded = set(policy.get("excludedFiles", []))
        sources = arguments.sources.resolve()
        absent = sorted(name for name in excluded if not (sources / name).is_file())
        if absent:
            return fail(f"the floor file excludes files that do not exist: {', '.join(absent)}")
        count, covered, files = production_lines(report, sources, excluded)
        measured_modules = {path.split("/", 1)[0] for path in files}
        modules = {path.relative_to(sources).parts[0] for path in sources.rglob("*.swift")}
        missing = sorted(modules - measured_modules)
    except (OSError, KeyError, TypeError, ValueError) as error:
        return fail(f"unusable floor file, sources directory, or report structure: {error!r}")
    if count == 0:
        return fail("the report has no executable lines under Sources")
    if missing:
        return fail(f"the report has no file from these modules under Sources: {', '.join(missing)}")
    absent = []
    for path in sources.rglob("*.swift"):
        relative = str(path.relative_to(sources))
        if relative in files or relative in excluded:
            continue
        # The host compiler omits iOS bodies and files that only declare types or constants.
        source = path.read_text()
        host = re.split(r"(?m)^\s*#if (?:DEBUG && )?os\(iOS\)", source)[0]
        if re.search(r"\b(?:func\s+\w+|init[?!]?)\s*\([^{}]*?\)[^{}]*?\{", host):
            absent.append(relative)
    if absent:
        return fail("missing host implementations: " + ", ".join(sorted(absent)))
    measured = 100 * covered / count
    if measured < floor:
        return fail(f"production line coverage {measured:.2f}% ({covered}/{count} lines) is below the floor {floor:.2f}%")
    print(f"Production line coverage {measured:.2f}% ({covered}/{count} lines) meets the floor {floor:.2f}%.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
