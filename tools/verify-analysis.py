#!/usr/bin/env python3
"""Reject incomplete Swift compiler evidence before semantic analysis."""
import argparse
import pathlib
import re
import sys

from analysis_scope import host_only, inventory
from analysis_compiler import invocations


def compiler_inputs(log, root):
    return set().union(*(sources for _, sources in invocations(log, root)))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("compiler_log", type=pathlib.Path)
    parser.add_argument("--host", action="store_true", help="Use the verified Mac compiler context.")
    parser.add_argument("--root", type=pathlib.Path, default=pathlib.Path(__file__).resolve().parents[1])
    parser.add_argument("--analyzer-log", type=pathlib.Path, action="append", default=[],
                        help="One log for each analyzer group; their file counts are added.")
    parser.add_argument("--expected-files", type=pathlib.Path,
                        help="Files the analyzer must cover; the default is every first-party file.")
    arguments = parser.parse_args()
    root = arguments.root.resolve()
    expected = inventory(root)
    try:
        log = arguments.compiler_log.read_text()
        compiled = compiler_inputs(log, root)
    except (OSError, ValueError) as error:
        parser.exit(1, f"Invalid compiler evidence: {error}\n")
    missing = {path for path in expected - compiled if not arguments.host and not host_only(root, path)}
    if not expected or missing:
        for path in sorted(missing):
            print(f"Missing compiler invocation: {path.relative_to(root)}", file=sys.stderr)
        parser.exit(1, "Semantic analysis requires complete first-party Swift compiler coverage.\n")
    # SPM packages have independent settings. Reject their first-party warnings too.
    for line in log.splitlines():
        diagnostic = re.match(r"^(.*\.swift)(?::\d+){0,2}: warning:", line)
        if diagnostic and pathlib.Path(diagnostic.group(1)).resolve() in expected:
            parser.exit(1, f"First-party compiler warning: {line.strip()}\n")
    analyzed = expected
    if arguments.expected_files:
        try:
            analyzed = {pathlib.Path(line).resolve()
                        for line in arguments.expected_files.read_text().splitlines() if line}
        except OSError as error:
            parser.exit(1, f"Invalid analysis scope: {error}\n")
        if arguments.host and analyzed - compiled:
            parser.exit(1, "The Mac analysis selection lacks compiler evidence.\n")
        if analyzed - expected:
            parser.exit(1, "Analysis scope names a file outside the first-party inventory.\n")
    if arguments.analyzer_log or arguments.expected_files:
        try:
            analysis = "".join(path.read_text() for path in arguments.analyzer_log)
        except OSError as error:
            parser.exit(1, f"Invalid analyzer evidence: {error}\n")
        # xargs can split one group into several analyzer runs, so add every summary.
        covered = sum(int(count) for count in re.findall(r"Done analyzing!.*? in (\d+) files?\.", analysis))
        if covered != len(analyzed) or (analyzed and not arguments.analyzer_log):
            parser.exit(1, f"Semantic analyzer covered {covered} files; the scope has {len(analyzed)}. "
                           "It did not cover the selected first-party source files.\n")
        if re.search(r"Skipping|error:|warning:", analysis):
            parser.exit(1, "Semantic analyzer evidence contains skipped files or diagnostics.\n")
        if not analyzed:
            print("No first-party Swift file needs semantic analysis in this scope.")
    scope = "selected" if arguments.expected_files else "all"
    print(f"Compiler evidence covers {scope} {len(analyzed)} first-party Swift files.")


if __name__ == "__main__":
    main()
