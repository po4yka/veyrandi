#!/usr/bin/env python3
"""Write the outlines of the service marks from their drawings.

Usage:
    tools/service_marks.py [--write | --check]

Each drawing is `docs/design/service-symbols/<name>.svg`, a stroked 24-unit SVG that `tools/lucide_symbol.py`
accepts. The result is one line for each mark in `ServiceMarks.json`: the body of the glass thread, its strip of
light, and the digest of the drawing. --write draws only the marks whose drawing changed. --check compares the names
and the digests.

An outline is a list of loops with ";" between them. A loop is integers in 1/100 of a unit: the first point, then the
step to each next point.
"""
import hashlib
import itertools
import json
import multiprocessing
import pathlib
import sys

import lucide_symbol

ROOT = pathlib.Path(__file__).resolve().parent.parent
DRAWINGS = ROOT / "docs/design/service-symbols"
MARKS = ROOT / "Sources/VeyrandiPresentation/Resources/ServiceMarks.json"
TOLERANCE = 0.04


def digest(drawing):
    return hashlib.sha256(drawing.encode()).hexdigest()[:12]


def packed(loops):
    texts = []
    for loop in loops:
        points = [(round(x * 100), round(y * 100)) for x, y in loop]
        steps = [points[0]] + [(b[0] - a[0], b[1] - a[1]) for a, b in itertools.pairwise(points)]
        texts.append(" ".join(f"{x} {y}" for x, y in steps if (x, y) != (0, 0)))
    return ";".join(texts)


def mark(drawing):
    lucide_symbol.TOLERANCE = TOLERANCE
    body, strip = lucide_symbol.thread_outlines(drawing)
    return {"body": packed(body), "light": packed(strip), "drawing": digest(drawing)}


def drawings():
    return {path.stem: path.read_text() for path in sorted(DRAWINGS.glob("*.svg"))}


def stored():
    return json.loads(MARKS.read_text()) if MARKS.exists() else {}


def problems(sources, marks):
    changed = [name for name in sources if name in marks and marks[name]["drawing"] != digest(sources[name])]
    return (
        [f"no mark for the drawing {name}" for name in sources if name not in marks]
        + [f"no drawing for the mark {name}" for name in marks if name not in sources]
        + [f"the drawing {name} changed" for name in changed])


def main(arguments):
    sources, marks = drawings(), stored()
    if arguments == ["--check"]:
        found = problems(sources, marks)
        for problem in found:
            print(f"{problem}; run python3 tools/service_marks.py --write", file=sys.stderr)
        return 1 if found else 0
    if arguments != ["--write"]:
        print(__doc__, file=sys.stderr)
        return 2
    stale = [name for name in sources if marks.get(name, {}).get("drawing") != digest(sources[name])]
    with multiprocessing.Pool(min(4, multiprocessing.cpu_count())) as pool:
        marks.update(zip(stale, pool.imap(mark, [sources[name] for name in stale], chunksize=4), strict=True))
    lines = [f"{json.dumps(name)}: {json.dumps(marks[name])}" for name in sorted(sources)]
    MARKS.write_text("{\n" + ",\n".join(lines) + "\n}\n")
    print(f"{len(stale)} drawn, {len(sources)} marks, {MARKS.stat().st_size} bytes")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
