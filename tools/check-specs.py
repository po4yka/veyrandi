#!/usr/bin/env python3
"""Check the structure of each living spec in docs/specs (docs/development-workflow.md#specs)."""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools/git-hooks"))
sys.dont_write_bytecode = True
from spec_impact import SPECS, path_problem, spec_paths  # noqa: E402

REQUIREMENT = re.compile(r"^### Requirement: (.+)$", re.M)
SCENARIO = re.compile(r"^#### Scenario: .+$", re.M)
SECTION = re.compile(r"^## ", re.M)


def problems(name, text, root):
    found = []
    paths = spec_paths(text)
    if not paths:
        found.append("start with front matter that lists the covered code: ---, paths:, '  - <path>' lines, ---")
    for path in paths or []:
        problem = path_problem(path)
        if problem:
            found.append(f"covered path {path!r}: {problem}")
        elif not (root / path).exists():
            found.append(f"covered path does not exist: {path}")
    if not re.search(r"^## Purpose\n+\S", text, re.M):
        found.append("add a '## Purpose' section with one sentence")
    section = re.search(r"^## Requirements$", text, re.M)
    if not section:
        found.append("add a '## Requirements' section")
    starts = list(REQUIREMENT.finditer(text))
    if section and not starts:
        found.append("add at least one '### Requirement:' block")
    for match in starts:
        heading = list(SECTION.finditer(text, 0, match.start()))
        if not heading or heading[-1].start() != (section.start() if section else -1):
            found.append(f"{match.group(1)}: put the requirement under '## Requirements'")
    names = [match.group(1) for match in starts]
    for duplicate in sorted({title for title in names if names.count(title) > 1}):
        found.append(f"duplicate requirement: {duplicate}")
    for index, match in enumerate(starts):
        end = starts[index + 1].start() if index + 1 < len(starts) else len(text)
        cut = SECTION.search(text, match.end(), end)
        block = text[match.end():cut.start() if cut else end]
        head = SCENARIO.split(block)[0]
        if not re.search(r"\b(SHALL|MUST)\b", head):
            found.append(f"{match.group(1)}: state the requirement with SHALL or MUST")
        scenarios = SCENARIO.split(block)[1:]
        if not scenarios:
            found.append(f"{match.group(1)}: add at least one scenario")
        for scenario in scenarios:
            if "**WHEN**" not in scenario or "**THEN**" not in scenario:
                found.append(f"{match.group(1)}: each scenario needs a **WHEN** line and a **THEN** line")
                break
    return [f"{SPECS}/{name}: {reason}" for reason in found]


def main(root=ROOT):
    files = sorted((root / SPECS).glob("*.md"))
    found = [problem for path in files for problem in problems(path.name, path.read_text(encoding="utf-8"), root)]
    if not files:
        found.append(f"{SPECS} has no spec")
    if found:
        print("\n".join(found), file=sys.stderr)
    return 1 if found else 0


if __name__ == "__main__":
    sys.exit(main())
