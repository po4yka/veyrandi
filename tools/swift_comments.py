#!/usr/bin/env python3
"""Find, count, ratchet, and strip comments in the Swift sources.

The repository bans comments in Swift code (docs/adr/0001-no-code-comments.md).
Tool directives stay allowed. The baseline file records the comment lines that
remain in each file; a count can go down, never up.
"""

from __future__ import annotations

import argparse
import json
import re
import subprocess
import sys
from dataclasses import dataclass
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
BASELINE = ROOT / "tools" / "comment-baseline.json"
ADR = ROOT / "docs" / "adr"
ISSUES = ROOT / "docs" / "comment-issues.md"
SCOPE = ("App", "Sources", "Tests", "UITests", "E2ETests", "SnapshotTests", "Widgets", "Share", "Mac", "MacUITests", "Package.swift")
DIRECTIVE = re.compile(r"^\s*(//|/\*)\s*(swiftlint:|swift-tools-version|swift-format-ignore)")


@dataclass
class Comment:
    start: int
    end: int
    start_line: int
    end_line: int
    text: str

    @property
    def directive(self) -> bool:
        return bool(DIRECTIVE.match(self.text))


def scan(source: str, strings: list[tuple[int, int]] | None = None) -> list[Comment]:
    """Return the comments; append to strings the (start, end) span of each literal text segment.

    The code of an interpolation is not part of a segment.
    """
    comments: list[Comment] = []
    stack: list[tuple[str, int]] = [("code", 0)]
    opened: list[int] = []
    i, n, line = 0, len(source), 1

    def add(start: int, end: int, start_line: int) -> None:
        text = source[start:end]
        comments.append(Comment(start, end, start_line, start_line + text.count("\n"), text))

    while i < n:
        mode, depth = stack[-1]
        ch = source[i]
        if mode == "code":
            if source.startswith("//", i):
                end = source.find("\n", i)
                end = n if end < 0 else end
                add(i, end, line)
                i = end
                continue
            if source.startswith("/*", i):
                start, start_line, level = i, line, 0
                while i < n:
                    if source.startswith("/*", i):
                        level += 1
                        i += 2
                    elif source.startswith("*/", i):
                        level -= 1
                        i += 2
                        if level == 0:
                            break
                    else:
                        line += source[i] == "\n"
                        i += 1
                add(start, i, start_line)
                continue
            regex = re.compile(r"(#+)/").match(source, i)
            if regex:
                close = source.find("/" + regex.group(1), regex.end())
                close = n if close < 0 else close + len(regex.group(0))
                line += source.count("\n", i, close)
                i = close
                continue
            match = re.compile(r'(#*)("""|")').match(source, i)
            if match and (match.group(1) or ch == '"'):
                hashes, quote = match.group(1), match.group(2)
                stack.append(("s" + quote + hashes, 0))
                opened.append(i)
                i = match.end()
                continue
            if ch == "(":
                stack[-1] = (mode, depth + 1)
            elif ch == ")" and len(stack) > 1:
                if depth == 0:
                    stack.pop()
                    opened[-1] = i
                else:
                    stack[-1] = (mode, depth - 1)
            line += ch == "\n"
            i += 1
            continue
        quote_hashes = mode[1:]
        quote = '"""' if quote_hashes.startswith('"""') else '"'
        hashes = quote_hashes[len(quote):]
        if source.startswith("\\" + hashes, i):
            after = i + 1 + len(hashes)
            if after < n and source[after] == "(":
                if strings is not None:
                    strings.append((opened[-1], i))
                stack.append(("code", 0))
                i = after + 1
                continue
            line += after < n and source[after] == "\n"
            i = after + 1
            continue
        if source.startswith(quote + hashes, i):
            stack.pop()
            i += len(quote + hashes)
            start = opened.pop()
            if strings is not None:
                strings.append((start, i))
            continue
        line += ch == "\n"
        i += 1
    return comments


def files(paths: list[str] | None = None) -> list[Path]:
    if paths:
        found: list[Path] = []
        for p in map(Path, paths):
            found += sorted(p.resolve().rglob("*.swift")) if p.is_dir() else [p.resolve()]
        return [p for p in found if p.suffix == ".swift"]
    out = subprocess.run(
        ["git", "ls-files", "-z", "--cached", "--others", "--exclude-standard", "--", *SCOPE],
        cwd=ROOT, check=True, capture_output=True, text=True,
    ).stdout.split("\0")
    return [ROOT / p for p in out if p.endswith(".swift") and (ROOT / p).exists()]


def rel(path: Path) -> str:
    return path.relative_to(ROOT).as_posix()


def counted_lines(comments: list[Comment]) -> int:
    lines: set[int] = set()
    for c in comments:
        if not c.directive:
            lines.update(range(c.start_line, c.end_line + 1))
    return len(lines)


def counts() -> dict[str, int]:
    result = {}
    for path in files():
        count = counted_lines(scan(path.read_text(encoding="utf-8")))
        if count:
            result[rel(path)] = count
    return result


def strip(source: str) -> str:
    comments = [c for c in scan(source) if not c.directive]
    if not comments:
        return source
    removed = bytearray(len(source))
    for c in comments:
        removed[c.start:c.end] = b"\x01" * (c.end - c.start)
    touched = {line for c in comments for line in range(c.start_line, c.end_line + 1)}
    out: list[str | None] = []
    offset = 0
    for number, original in enumerate(source.split("\n"), start=1):
        start, offset = offset, offset + len(original) + 1
        if number not in touched:
            out.append(original)
            continue
        text = join_line(original, removed[start:start + len(original)])
        if text.strip():
            out.append(text)
        elif not out or out[-1] is not None:
            out.append(None)
    return "\n".join(tidy(out))


def join_line(original: str, mask: bytes) -> str:
    kept, index = [], 0
    while index < len(original):
        if not mask[index]:
            kept.append(original[index])
            index += 1
            continue
        while index < len(original) and mask[index]:
            index += 1
        before = "".join(kept)
        after = original[index:]
        if before.endswith(" ") and after.startswith(" "):
            while index < len(original) and original[index] == " " and not mask[index]:
                index += 1
        elif before[-1:].isalnum() and after[:1].isalnum():
            kept.append(" ")
        after = original[index:]
        closes = after[:1] in (")", "]", ",") or (after[:1] == "}" and before.rstrip().endswith("{"))
        if before.endswith(" ") and closes:
            while kept and kept[-1] == " ":
                kept.pop()
    return "".join(kept).rstrip()


def tidy(lines: list[str | None]) -> list[str]:
    out: list[str] = []
    skip_blank = False
    for index, text in enumerate(lines):
        if text is None:
            before = out[-1] if out else None
            following = next((t for t in lines[index + 1:] if t is not None), None)
            closing = following is None or following.lstrip().startswith(("}", ")", "]"))
            if before is not None and before.strip() == "" and closing:
                out.pop()
            skip_blank = before is None or before.strip() == "" or before.rstrip().endswith(("{", "(", "["))
            continue
        if skip_blank and text.strip() == "":
            skip_blank = False
            continue
        skip_blank = False
        out.append(text)
    return out


def command_check(_: argparse.Namespace) -> int:
    baseline = json.loads(BASELINE.read_text()) if BASELINE.exists() else {}
    actual = counts()
    grew = {f: (baseline.get(f, 0), n) for f, n in actual.items() if n > baseline.get(f, 0)}
    shrank = {f: (b, actual.get(f, 0)) for f, b in baseline.items() if actual.get(f, 0) < b}
    for f, (b, n) in sorted(grew.items()):
        print(f"{f}: {n} comment lines, baseline {b}. Remove the comment; see docs/adr/0001-no-code-comments.md.")
    for f, (b, n) in sorted(shrank.items()):
        print(f"{f}: {n} comment lines, baseline {b}. Run python3 tools/swift_comments.py update.")
    return 1 if grew or shrank else 0


def command_update(args: argparse.Namespace) -> int:
    if not BASELINE.exists() and not args.init:
        print(f"{BASELINE.name} is missing. Use --init only to start a new baseline.")
        return 1
    baseline = json.loads(BASELINE.read_text()) if BASELINE.exists() else {}
    actual = counts()
    grew = [f for f, n in actual.items() if n > baseline.get(f, 0)]
    if grew and BASELINE.exists():
        print("The baseline cannot grow. Remove the new comments in:", *sorted(grew), sep="\n  ")
        return 1
    BASELINE.write_text(json.dumps(dict(sorted(actual.items())), indent=2) + "\n")
    print(f"{len(actual)} files, {sum(actual.values())} comment lines")
    return 0


def command_count(args: argparse.Namespace) -> int:
    total_lines = total_blocks = 0
    for path in files(args.paths):
        comments = [c for c in scan(path.read_text(encoding="utf-8")) if not c.directive]
        total_lines += counted_lines(comments)
        total_blocks += len(blocks(comments, path.read_text(encoding="utf-8")))
    print(json.dumps({"comment_lines": total_lines, "comment_blocks": total_blocks}))
    return 0


def blocks(comments: list[Comment], source: str) -> list[list[Comment]]:
    groups: list[list[Comment]] = []
    for c in comments:
        if groups and source[groups[-1][-1].end:c.start].strip() == "" and source[groups[-1][-1].end:c.start].count("\n") <= 1:
            groups[-1].append(c)
        else:
            groups.append([c])
    return groups


def command_extract(args: argparse.Namespace) -> int:
    for path in files(args.paths):
        source = path.read_text(encoding="utf-8")
        lines = source.split("\n")
        comments = [c for c in scan(source) if not c.directive]
        for index, group in enumerate(blocks(comments, source)):
            first, last = group[0].start_line, group[-1].end_line
            context = [l for l in lines[last:last + args.context]]
            print(json.dumps({
                "id": f"{rel(path)}#{index}",
                "file": rel(path),
                "lines": [first, last],
                "comment": "\n".join(c.text for c in group),
                "next": "\n".join(context),
            }, ensure_ascii=False))
    return 0


def command_strip(args: argparse.Namespace) -> int:
    changed = 0
    for path in files(args.paths):
        source = path.read_text(encoding="utf-8")
        result = strip(source)
        if result != source:
            path.write_text(result, encoding="utf-8")
            changed += 1
    print(f"{changed} files changed")
    return 0


def area(file: str) -> tuple[str, str]:
    parts = file.split("/")
    if parts[0] == "Sources" and len(parts) > 3:
        feature = parts[3] if parts[2] == "Domain" and len(parts) > 4 else parts[2]
        return feature, parts[1]
    if parts[0] in ("Sources", "Tests") and len(parts) > 2:
        return parts[1], parts[1]
    name = parts[0].removesuffix(".swift")
    return name, name


def slug(text: str) -> str:
    return re.sub(r"[^a-z0-9]+", "-", re.sub(r"([a-z])([A-Z])", r"\1-\2", text).lower()).strip("-")


def adr_path(name: str) -> Path:
    existing = sorted(ADR.glob(f"[0-9][0-9][0-9][0-9]-{slug(name)}.md"))
    if existing:
        return existing[0]
    numbers = [int(p.name[:4]) for p in ADR.glob("[0-9][0-9][0-9][0-9]-*.md")]
    path = ADR / f"{max(numbers, default=0) + 1:04}-{slug(name)}.md"
    path.write_text(
        f"# {path.name[:4]}. Decisions in {name}\n\n"
        "Status: Accepted\n\n"
        "## Context\n\n"
        "These decisions were code comments. ADR 0001 removed the comments and moved\n"
        "the decisions here. Each entry names the file that holds the code.\n\n"
        "## Decisions\n",
        encoding="utf-8",
    )
    return path


def command_record(args: argparse.Namespace) -> int:
    decisions: dict[str, dict[str, list[str]]] = {}
    issues: list[str] = []
    for tsv in args.tsv:
        for row in Path(tsv).read_text(encoding="utf-8").splitlines():
            if not row.strip():
                continue
            fields = row.split("\t")
            if len(fields) < 2 or fields[1].strip() not in ("T", "S", "E", "D"):
                print(f"{tsv}: bad row: {row}")
                return 1
            ident, kind = fields[0].lstrip("@"), fields[1].strip()
            note = fields[2].strip() if len(fields) > 2 else ""
            if kind in ("D", "E") and not note:
                print(f"{tsv}: {kind} row without a note: {ident}")
                return 1
            file = ident.split("#")[0]
            head, _, body = note.partition(" — ")
            if kind == "D":
                topic, text = (head.strip(), body) if body else ("general", head)
                feature, module = area(file)
                heading = f"{module}: {topic[:1].upper()}{topic[1:]}" if module != feature else topic[:1].upper() + topic[1:]
                decisions.setdefault(feature, {}).setdefault(heading, []).append(f"- {text.strip()} (`{file}`)")
            elif kind == "E":
                issues.append(f"- [ ] **{head.strip()}** (`{file}`). {body.strip()}")
    ADR.mkdir(parents=True, exist_ok=True)
    for name in sorted(decisions):
        path = adr_path(name)
        text = path.read_text(encoding="utf-8")
        for topic in sorted(decisions[name]):
            heading = f"\n### {topic}\n\n"
            fresh = [e for e in dict.fromkeys(decisions[name][topic]) if e not in text]
            if not fresh:
                continue
            entries = "\n".join(fresh) + "\n"
            if heading in text:
                start = text.index(heading) + len(heading)
                end = text.find("\n### ", start)
                end = len(text) if end < 0 else end
                text = text[:end].rstrip("\n") + "\n" + entries + text[end:]
            else:
                text = text.rstrip("\n") + "\n" + heading + entries
        path.write_text(text, encoding="utf-8")
    if issues:
        if not ISSUES.exists():
            ISSUES.write_text(
                "# Issues from removed comments\n\n"
                "Each comment below excused a shortcut. ADR 0001 removed the comment. File\n"
                "each item as an issue, then remove it from this list.\n\n",
                encoding="utf-8",
            )
        known = ISSUES.read_text(encoding="utf-8")
        fresh = [i for i in dict.fromkeys(issues) if i not in known]
        with ISSUES.open("a", encoding="utf-8") as out:
            out.write("".join(i + "\n" for i in fresh))
    count = sum(len(v) for t in decisions.values() for v in t.values())
    print(f"{count} decisions in {len(decisions)} ADRs, {len(issues)} issues")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest="command", required=True)
    sub.add_parser("check", help="fail when a file has more comment lines than the baseline").set_defaults(run=command_check)
    update = sub.add_parser("update", help="shrink the baseline to the current counts")
    update.add_argument("--init", action="store_true", help="create a missing baseline from the current counts")
    update.set_defaults(run=command_update)
    for name, run in (("count", command_count), ("extract", command_extract), ("strip", command_strip)):
        p = sub.add_parser(name)
        p.add_argument("paths", nargs="*")
        if name == "extract":
            p.add_argument("--context", type=int, default=3)
        p.set_defaults(run=run)
    record = sub.add_parser("record", help="append classified decisions to ADRs and excuses to the issue list")
    record.add_argument("tsv", nargs="+")
    record.set_defaults(run=command_record)
    args = parser.parse_args()
    return args.run(args)


if __name__ == "__main__":
    sys.exit(main())
