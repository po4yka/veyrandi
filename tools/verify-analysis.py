#!/usr/bin/env python3
"""Reject incomplete Swift compiler evidence before semantic analysis."""
import argparse
import pathlib
import re
import shlex
import sys

SOURCE_DIRECTORIES = ("App", "Sources", "Tests", "UITests", "E2ETests", "SnapshotTests")


def compiler_inputs(log, root):
    inputs = set()
    for line in log.splitlines():
        if "/swiftc " not in line and "/swift-frontend " not in line:
            continue
        arguments = shlex.split(line)
        responses = set()
        for argument in arguments:
            if argument.startswith("@"):
                response = pathlib.Path(argument[1:])
                if response.is_file() and response.resolve() not in responses:
                    responses.add(response.resolve())
                    arguments += shlex.split(response.read_text())
        for index, argument in enumerate(arguments):
            if argument == "-filelist" and index + 1 < len(arguments):
                filelist = pathlib.Path(arguments[index + 1])
                if filelist.is_file():
                    arguments += shlex.split(filelist.read_text())
            if argument.endswith(".swift"):
                path = pathlib.Path(argument)
                inputs.add((path if path.is_absolute() else root / path).resolve())
    return inputs


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("compiler_log", type=pathlib.Path)
    parser.add_argument("--root", type=pathlib.Path, default=pathlib.Path(__file__).resolve().parents[1])
    parser.add_argument("--analyzer-log", type=pathlib.Path)
    arguments = parser.parse_args()
    root = arguments.root.resolve()
    expected = {path.resolve() for name in SOURCE_DIRECTORIES for path in (root / name).rglob("*.swift")}
    try:
        log = arguments.compiler_log.read_text()
        compiled = compiler_inputs(log, root)
    except (OSError, ValueError) as error:
        parser.exit(1, f"Invalid compiler evidence: {error}\n")
    missing = expected - compiled
    if not expected or missing:
        for path in sorted(missing):
            print(f"Missing compiler invocation: {path.relative_to(root)}", file=sys.stderr)
        parser.exit(1, "Semantic analysis requires complete first-party Swift compiler coverage.\n")
    # SPM packages have independent settings. Reject their first-party warnings too.
    for line in log.splitlines():
        diagnostic = re.match(r"^(.*\.swift)(?::\d+){0,2}: warning:", line)
        if diagnostic and pathlib.Path(diagnostic.group(1)).resolve() in expected:
            parser.exit(1, f"First-party compiler warning: {line.strip()}\n")
    if arguments.analyzer_log:
        try:
            analysis = arguments.analyzer_log.read_text()
        except OSError as error:
            parser.exit(1, f"Invalid analyzer evidence: {error}\n")
        summary = re.search(r"Done analyzing!.*? in (\d+) files\.", analysis)
        if not summary or int(summary.group(1)) != len(expected):
            parser.exit(1, "Semantic analyzer did not cover the complete first-party source inventory.\n")
        if re.search(r"Skipping|error:|warning:", analysis):
            parser.exit(1, "Semantic analyzer evidence contains skipped files or diagnostics.\n")
    print(f"Compiler evidence covers all {len(expected)} first-party Swift files.")


if __name__ == "__main__":
    main()
