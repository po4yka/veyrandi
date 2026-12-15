"""Find the living specs that a commit touches; the commit-msg hook and tools/check-specs.py share it."""

from __future__ import annotations

import re
from pathlib import Path

SPECS = "docs/specs"
FRONT_MATTER = re.compile(r"\A---\npaths:\n((?:  - .+\n)+)---\n")
NO_IMPACT = re.compile(r"^Spec-Impact:[ \t]*none[ \t]*$", re.IGNORECASE | re.MULTILINE)
TEST_PART = re.compile(r"(?:^|/)(?:[A-Za-z]*Tests|tests)(?:/|$)")


def spec_paths(text: str) -> list[str] | None:
    """Return the code paths in the front matter of a spec, or None when it has no valid front matter."""
    found = FRONT_MATTER.match(text)
    if not found:
        return None
    return [line.removeprefix("  - ").strip() for line in found.group(1).splitlines()]


def path_problem(path: str) -> str | None:
    """Return why a covered path can never match a repository path, or None when it is usable."""
    parts = path.split("/")
    if not path or path.startswith("/") or path.endswith("/") or any(part in ("", ".", "..") for part in parts):
        return "write a repository-relative path without '.', '..', empty parts, or a leading or trailing '/'"
    return None


def covers(prefix: str, path: str) -> bool:
    return path == prefix or path.startswith(prefix + "/")


def specs(root: Path) -> dict[str, list[str]]:
    return {f"{SPECS}/{path.name}": spec_paths(path.read_text(encoding="utf-8", errors="replace")) or []
            for path in sorted((root / SPECS).glob("*.md")) if path.is_file()}


def notes(message: str, files: list[str], owners: dict[str, list[str]]) -> list[str]:
    """Return one warning for each spec whose code changes without it, and one note for each self-checked change."""
    found: list[str] = []
    changed = set(files)
    tests = [path for path in files if TEST_PART.search(path)]
    for spec, prefixes in owners.items():
        code = [path for path in files if path not in tests and not path.startswith(SPECS + "/")
                and any(covers(prefix, path) for prefix in prefixes)]
        if not code:
            continue
        if spec not in changed and not NO_IMPACT.search(message):
            found.append(f"{spec} covers {code[0]}, but this commit does not change it. Update the spec, "
                         "or add the trailer 'Spec-Impact: none' when the behavior stays the same.")
        if spec in changed and tests:
            found.append(f"This commit changes the code, the tests and {spec} together. "
                         "Review the spec diff first: the spec must not follow the code.")
    return found
