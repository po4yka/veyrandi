#!/usr/bin/env python3
"""Fail when production line coverage falls below the tracked floor."""
import argparse
import json
import os
import pathlib
import re
import sys

from analysis_platforms import host_condition
from swift_sources import code

ROOT = pathlib.Path(__file__).resolve().parents[1]


PARAMETERS = r"\s*(?:<[^{}]*?>\s*)?\([^{}]*?\)[^{}]*?"
# An accessor requirement such as `{ get set }` has no executable body.
ACCESSOR_BODY = r"\{(?!\s*get\s*(?:async\s*)?(?:throws\s*)?(?:set\s*)?\})"
PROPERTY = r"(?:var|let)\s+`?\w+`?[^{}=;\n]*="
# Swift emits coverage for instance initialization. Static constants and @Entry defaults can have no counters.
INSTANCE_INITIALIZER = (
    r"(?:^|[;{}])\s*(?:(?:public|private|fileprivate|internal|package|open|final|lazy|nonisolated|weak|unowned)\s+)*"
    + PROPERTY + r"\s*(?:try[?!]?\s+)?[\w.]+(?:<[^{};\n]+>)?\s*\("
)
HOST_IMPLEMENTATION = re.compile(
    r"\b(?:"
    rf"(?:func\s+(?:`?\w+`?|[-+*/%=<>!&|^~?.]+)|init[?!]?){PARAMETERS}\{{"
    r"|deinit\s*\{"
    rf"|subscript{PARAMETERS}{ACCESSOR_BODY}"
    rf"|var\s+`?\w+`?\s*:[^{{}}=;\n]*\s*{ACCESSOR_BODY}"
    rf"|{PROPERTY}[^{{}};\n]*\s*\{{"
    r")|" + INSTANCE_INITIALIZER,
    re.MULTILINE,
)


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
            relative = name[len(prefix):]
            if relative in measured:
                raise ValueError(f"duplicate coverage for {relative}")
            measured.add(relative)
            if relative in excluded:
                continue
            lines = file["summary"]["lines"]
            total, hits = lines["count"], lines["covered"]
            if type(total) is not int or type(hits) is not int or total <= 0 or not 0 <= hits <= total:
                raise ValueError(f"invalid line totals for {relative}")
            count += total
            covered += hits
    return count, covered, measured


def host_source(source):
    """Keep each branch that can compile for the macOS host."""
    active = True
    branches = []
    lines = []
    for line in code(source).splitlines():
        directive = re.match(r"\s*#(if|elseif|else|endif)\b(.*)", line)
        if not directive:
            if active:
                lines.append(line)
            continue
        kind, expression = directive.groups()
        if kind == "if":
            branches.append((active, active))
        if not branches:
            raise ValueError(f"unexpected #{kind}")
        parent, remaining = branches[-1]
        if kind == "endif":
            branches.pop()
            active = parent
        elif kind == "else":
            active = remaining
        else:
            active = remaining and host_condition(expression)
            branches[-1] = (parent, remaining and host_condition(f"!({expression})"))
    if branches:
        raise ValueError("missing #endif")
    return "\n".join(lines)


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
        if not 0 <= floor <= 100:
            raise ValueError("invalid coverage floor")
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
        try:
            host = host_source(path.read_text())
        except (OSError, ValueError) as error:
            return fail(f"cannot check {relative}: {error}")
        if HOST_IMPLEMENTATION.search(host):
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
