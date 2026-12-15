#!/usr/bin/env python3
"""Select the first-party Swift files for semantic analysis and split them into groups."""
import argparse
import pathlib
import subprocess
import sys
import unicodedata

SOURCE_DIRECTORIES = ("App", "Sources", "Tests", "UITests", "E2ETests", "SnapshotTests", "Widgets", "Share", "Mac", "MacUITests")
MAXIMUM_GROUPS = 64
# A change to one of these can produce findings in any file, so it selects every file.
# The workflow pins Xcode and the SDK; build settings can change which imports are used.
ANALYSIS_INPUTS = ("config/swiftlint-tests.yml", "project.yml", "Package.swift", ".mise.toml",
                   ".github/workflows/ci.yml", "tools/analyze.sh", "tools/analysis_scope.py",
                   "tools/run-analysis-groups.sh", "tools/verify-analysis.py",
                   "tools/analysis_platforms.py", "tools/analysis_compiler.py")
ANALYSIS_INPUT_NAMES = (".swiftlint.yml", "Package.resolved")
ANALYSIS_INPUT_SUFFIXES = (".xcconfig",)
ANALYSIS_INPUT_PREFIXES = ("Veyrandi.xcodeproj/",)


def inventory(root):
    return {path.resolve() for name in SOURCE_DIRECTORIES for path in (root / name).rglob("*.swift")}


# The iOS build has no compiler invocation for these Mac targets.
HOST_ONLY_PATHS = ("Sources/VeyrandiCLI", "Tests/VeyrandiCLITests", "Tests/VeyrandiMacTests",
                   "Mac", "MacUITests", "App/NativeMacLifeTimeComposition.swift")


def host_only(root, path):
    return any(path.is_relative_to((root / name).resolve()) for name in HOST_ONLY_PATHS)


def normalized(path):
    """APFS keeps the form a name was created in; git can report the composed form."""
    return unicodedata.normalize("NFC", str(path))


def git(root, *arguments):
    """Run git with NUL-separated output, so it does not quote unusual file names."""
    result = subprocess.run(["git", *arguments], cwd=root, capture_output=True, text=True, check=False)
    if result.returncode != 0:
        raise SystemExit(f"git {' '.join(arguments)} failed: {result.stderr.strip()}")
    return [name for name in result.stdout.split("\0") if name]


def changed_paths(root, revision):
    """Added, copied, modified, and renamed files after the merge base, including the work tree."""
    base = git(root, "merge-base", "--end-of-options", revision, "HEAD")[0].strip()
    tracked = git(root, "diff", "-z", "--name-only", "--diff-filter=ACMR", base, "--")
    untracked = git(root, "ls-files", "-z", "--others", "--exclude-standard")
    return sorted(set(tracked + untracked))


def is_analysis_input(name):
    return (name in ANALYSIS_INPUTS or pathlib.PurePosixPath(name).name in ANALYSIS_INPUT_NAMES
            or name.endswith(ANALYSIS_INPUT_SUFFIXES) or name.startswith(ANALYSIS_INPUT_PREFIXES))


def select(root, revision):
    files = inventory(root)
    if revision is None:
        return files, "full inventory"
    changed = changed_paths(root, revision)
    inputs = [name for name in changed if is_analysis_input(name)]
    if inputs:
        return files, f"analysis inputs changed since {revision}: {', '.join(inputs)}"
    by_name = {normalized(path): path for path in files}
    selected = {by_name[key] for key in (normalized((root / name).resolve()) for name in changed)
                if key in by_name}
    return selected, f"changed since {revision}"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=pathlib.Path, default=pathlib.Path(__file__).resolve().parents[1])
    parser.add_argument("--output", type=pathlib.Path, required=True)
    parser.add_argument("--groups", type=int, required=True)
    parser.add_argument("--changed-since", metavar="REVISION")
    arguments = parser.parse_args()
    if not 1 <= arguments.groups <= MAXIMUM_GROUPS:
        parser.error(f"--groups must be from 1 to {MAXIMUM_GROUPS}")
    root = arguments.root.resolve()
    selected, reason = select(root, arguments.changed_since)
    files = sorted(selected)
    arguments.output.mkdir(parents=True, exist_ok=True)
    (arguments.output / "expected.txt").write_text("".join(f"{path}\n" for path in files))
    count = min(arguments.groups, len(files))
    for index in range(count):
        group = files[index::count]
        (arguments.output / f"group-{index}.txt").write_text("".join(f"{path}\n" for path in group))
    print(f"Semantic analysis scope: {len(files)} of {len(inventory(root))} first-party Swift files "
          f"({reason}) in {count} groups.")


if __name__ == "__main__":
    sys.exit(main())
