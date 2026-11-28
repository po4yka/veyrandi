#!/usr/bin/env python3
"""Check the module import policy and ratchet unsafe patterns in Swift code.

config/module-imports.json names the modules that each Sources module can import
(docs/architecture/module-contracts.md). tools/swift-rules-baseline.json records how
often each ratcheted pattern occurs in each area; a count can go down, never up.
The checks read code and tool directives: other comments and string literals do not count.
"""

from __future__ import annotations

import argparse
import json
import re
import sys
from collections import Counter, defaultdict
from collections.abc import Callable, Iterator
from dataclasses import dataclass

import swift_comments

ROOT = swift_comments.ROOT
POLICY = ROOT / "config" / "module-imports.json"
BASELINE = ROOT / "tools" / "swift-rules-baseline.json"
SCOPE = ("Sources", "App", "Mac", "Widgets", "Share")
TESTS = ("Tests", "UITests", "E2ETests", "SnapshotTests", "MacUITests")
IMPORT = re.compile(
    r"(?:^|;)[ \t]*(?:@\w+(?:\([^)\n]*\))?\s+)*(?:(?:public|package|internal|fileprivate|private)\s+)?"
    r"import\s+(?:(?:typealias|struct|class|enum|protocol|let|var|func)\s+)?`?(\w+)",
    re.MULTILINE,
)


PRIVATE_DECLARATION = re.compile(
    r"(?<!\w)(?:private|fileprivate)\s+"
    r"(?:(?:static|class|final|override|lazy|nonisolated|mutating|dynamic|weak|unowned|indirect)\s+)*"
    r"(func|var|let|struct|class|enum|actor|protocol|typealias)\s+`?(\w+)"
)
REGISTERING_WRAPPER = re.compile(r"@(?:UI|NS|WK)ApplicationDelegateAdaptor\b")
PROPERTY_WRAPPER = re.compile(
    r"@(?:Environment|EnvironmentObject|State|StateObject|ObservedObject|Binding|Bindable|AppStorage|SceneStorage"
    r"|FocusState|AccessibilityFocusState|GestureState|Namespace|ScaledMetric|FetchRequest|Query)\b"
)
COMPUTED = re.compile(r"\s*:[^=\n]*\{\s*$")
IDENTIFIER = re.compile(r"(?<!\w)[_$]?(\w+)")
DECLARATION_KEYWORD = re.compile(r"\b(?:func|var|let|struct|class|enum|actor|protocol|typealias|case|init)\b")
MONEY_WORDS = {"amount", "amounts", "balance", "balances", "price", "prices", "total", "totals", "cost", "costs",
               "fee", "fees", "spent", "remaining", "money"}
MONEY_DECLARATION = re.compile(r"\b(\w+)\s*:\s*\[?\s*(?:Double|Float|CGFloat)\b")


def attribute_start(text: str, line_start: int) -> int:
    start = line_start
    while start > 0:
        previous = text.rfind("\n", 0, start - 1) + 1
        line = text[previous : start - 1]
        if not line.lstrip().startswith("@") or DECLARATION_KEYWORD.search(line):
            break
        start = previous
    return start


def unused_private(text: str) -> Iterator[re.Match[str]]:
    declarations = list(PRIVATE_DECLARATION.finditer(text))
    if not declarations:
        return
    names = Counter(IDENTIFIER.findall(text))
    for match in declarations:
        kind, name = match.group(1), match.group(2).removeprefix("_")
        line_start = text.rfind("\n", 0, match.start()) + 1
        line_end = text.find("\n", match.end())
        line_end = len(text) if line_end < 0 else line_end
        start = attribute_start(text, line_start)
        attached = text[start : match.start()]
        if name == "CodingKeys" or REGISTERING_WRAPPER.search(attached):
            continue
        if kind in ("var", "let") and not PROPERTY_WRAPPER.search(attached) \
                and not COMPUTED.match(text, match.end(), line_end):
            continue
        if names[name] == Counter(IDENTIFIER.findall(text[start:line_end]))[name]:
            yield match


def money_double(text: str) -> Iterator[re.Match[str]]:
    for match in MONEY_DECLARATION.finditer(text):
        words = re.findall(r"[a-z]+|[A-Z][a-z]*", match.group(1))
        if words and words[-1].lower() in MONEY_WORDS:
            yield match


@dataclass(frozen=True)
class Rule:
    pattern: re.Pattern[str] | None
    advice: str
    paths: tuple[str, ...] = SCOPE
    find: Callable[[str], Iterator[re.Match[str]]] | None = None
    hard: bool = False

    def applies(self, path: str) -> bool:
        return any(path == prefix or path.startswith(prefix + "/") for prefix in self.paths)

    def matches(self, text: str) -> Iterator[re.Match[str]]:
        return self.find(text) if self.find else self.pattern.finditer(text)


RULES: dict[str, Rule] = {
    "task-detached": Rule(
        re.compile(r"\bTask\s*(?:<[^>\n]*>)?\s*\.\s*detached\b|(?<![\w.])\.detached\s*[({]"),
        "Use structured work or an @concurrent function (docs/architecture/module-contracts.md).",
    ),
    "unchecked-sendable": Rule(
        re.compile(r"@unchecked\s+(?:@\w+\s+)*(?:Swift\s*\.\s*)?Sendable\b"),
        "Use an actor, a Mutex, or a Sendable value.",
    ),
    "nonisolated-unsafe": Rule(
        re.compile(r"\bnonisolated\s*\(\s*unsafe\s*\)"),
        "Use an actor, a Mutex, or a Sendable value.",
    ),
    "try-optional": Rule(
        re.compile(r"\btry\?(?!\s*(?:await\s+)?Task\.sleep\b)"),
        "Handle or throw the error; try? discards it. try? Task.sleep does not count.",
    ),
    "decimal-to-double": Rule(
        re.compile(
            r"\.(?:double|float)Value\b|\b(?:Double|Float|CGFloat)\s*\(\s*truncating:"
            r"|\b(?:Double|Float|CGFloat)\s*\([^()\n]*canonicalString"
        ),
        "Keep amounts exact; reuse an existing plotted value for chart geometry (docs/numerical-contracts.md).",
    ),
    "money-double": Rule(
        None,
        "Store an amount as Money or ExactDecimal, never as binary floating point (docs/numerical-contracts.md).",
        tuple(f"Sources/Veyrandi{name}" for name in ("Core", "Application", "Persistence", "Integrations", "CLI")),
        money_double,
    ),
    "unused-private": Rule(
        None,
        "Delete the declaration: no code in its file uses this private or fileprivate name.",
        find=unused_private,
    ),
    "ui-storage": Rule(
        re.compile(r"\bUserDefaults\b|@AppStorage\b"),
        "Read and write device preferences through NativeDevicePreferenceStore (docs/architecture/module-contracts.md).",
        ("Sources/VeyrandiUI",),
        hard=True,
    ),
    "swiftlint-disable": Rule(
        re.compile(r"\bswiftlint:disable\b"),
        "Fix the code inside the budget (docs/code-quality.md, Size and complexity budgets).",
        SCOPE + TESTS,
    ),
}
Counts = dict[str, dict[str, int]]


def code(source: str) -> str:
    strings: list[tuple[int, int]] = []
    comments = [(c.start, c.end) for c in swift_comments.scan(source, strings) if not c.directive]
    spans = comments + strings
    chars = list(source)
    for start, end in spans:
        chars[start:end] = re.sub(r"[^\n]", " ", source[start:end])
    return "".join(chars)


def sources() -> dict[str, str]:
    found = {swift_comments.rel(p): p for p in swift_comments.files()}
    return {
        path: code(file.read_text(encoding="utf-8"))
        for path, file in sorted(found.items())
        if path.split("/")[0] in SCOPE + TESTS
    }


def area(path: str) -> str:
    parts = path.split("/")
    return "/".join(parts[:2]) if parts[0] == "Sources" else parts[0]


def line_of(text: str, index: int) -> int:
    return text.count("\n", 0, index) + 1


def import_errors(code_by_path: dict[str, str], policy: dict) -> list[str]:
    modules: dict[str, list[str]] = policy["modules"]
    exceptions: dict[str, list[str]] = policy.get("files", {})
    errors: list[str] = []
    used: dict[str, set[str]] = defaultdict(set)
    used_exceptions: set[tuple[str, str]] = set()
    seen: set[str] = set()
    for path, text in code_by_path.items():
        parts = path.split("/")
        if parts[0] != "Sources" or len(parts) < 3:
            continue
        module = parts[1]
        seen.add(module)
        if module not in modules:
            errors.append(f"{path}: module {module} has no entry in {POLICY.relative_to(ROOT)}.")
            continue
        for match in IMPORT.finditer(text):
            name = match.group(1)
            if name in modules[module]:
                used[module].add(name)
            elif name in exceptions.get(path, []):
                used_exceptions.add((path, name))
            else:
                errors.append(
                    f"{path}:{line_of(text, match.start())}: {module} cannot import {name}. "
                    "Move the code to a module that owns this framework (docs/architecture/module-contracts.md)."
                )
    for module, allowed in modules.items():
        if module not in seen:
            errors.append(f"{POLICY.relative_to(ROOT)}: module {module} has no source files. Remove its entry.")
            continue
        for name in sorted(set(allowed) - used[module]):
            errors.append(f"{POLICY.relative_to(ROOT)}: {module} allows {name}, but no file imports it. Remove {name}.")
    for path, names in exceptions.items():
        parts = path.split("/")
        module_allowed = modules.get(parts[1], []) if len(parts) > 2 else []
        for name in names:
            if name in module_allowed:
                errors.append(f"{POLICY.relative_to(ROOT)}: the module already allows {name} in {path}. "
                              "Remove the exception.")
            elif (path, name) not in used_exceptions:
                errors.append(f"{POLICY.relative_to(ROOT)}: {path} does not import {name}. Remove the exception.")
    return errors


def occurrences(code_by_path: dict[str, str], rule: str) -> list[tuple[str, int]]:
    selected = RULES[rule]
    return [
        (path, line_of(text, match.start()))
        for path, text in code_by_path.items()
        if selected.applies(path)
        for match in selected.matches(text)
    ]


def counts(code_by_path: dict[str, str]) -> Counts:
    result: Counts = {}
    for rule in RULES:
        per_area: dict[str, int] = defaultdict(int)
        for path, _ in occurrences(code_by_path, rule):
            per_area[area(path)] += 1
        result[rule] = dict(sorted(per_area.items()))
    return result


def compare(baseline: Counts, actual: Counts) -> tuple[list[str], list[str]]:
    grew: list[str] = []
    shrank: list[str] = []
    for rule in sorted(set(baseline) - set(RULES)):
        grew.append(f"{BASELINE.name}: unknown rule {rule}. Remove it.")
    for rule, selected in RULES.items():
        advice = selected.advice
        old, new = baseline.get(rule, {}), actual.get(rule, {})
        if selected.hard:
            if any(old.values()):
                grew.append(f"{BASELINE.name}: {rule} is a hard rule and has no baseline. Remove its counts.")
            for name, after in sorted(new.items()):
                if after:
                    grew.append(f"{name}: {after} {rule}, none allowed. {advice} "
                                f"List them: python3 tools/swift_rules.py list {rule} {name}")
            continue
        for name in sorted(set(old) | set(new)):
            before, after = old.get(name, 0), new.get(name, 0)
            if after > before:
                grew.append(
                    f"{name}: {after} {rule}, baseline {before}. {advice} "
                    f"List them: python3 tools/swift_rules.py list {rule} {name}"
                )
            elif after < before:
                shrank.append(f"{name}: {after} {rule}, baseline {before}. Run python3 tools/swift_rules.py update.")
    return grew, shrank


def read_baseline() -> Counts:
    return json.loads(BASELINE.read_text(encoding="utf-8")) if BASELINE.exists() else {}


def write_baseline(actual: Counts) -> None:
    trimmed = {
        rule: {name: n for name, n in per_area.items() if n}
        for rule, per_area in actual.items()
        if not RULES[rule].hard
    }
    BASELINE.write_text(json.dumps(trimmed, indent=2, sort_keys=True) + "\n", encoding="utf-8")


def command_check(_: argparse.Namespace) -> int:
    code_by_path = sources()
    errors = import_errors(code_by_path, json.loads(POLICY.read_text(encoding="utf-8")))
    grew, shrank = compare(read_baseline(), counts(code_by_path))
    findings = errors + grew + shrank
    for finding in findings:
        print(finding)
    return 1 if findings else 0


def command_update(args: argparse.Namespace) -> int:
    if not BASELINE.exists() and not args.init:
        print(f"{BASELINE.name} is missing. Use --init only to start a new baseline.")
        return 1
    actual = counts(sources())
    known = {rule: per_area for rule, per_area in read_baseline().items() if rule in RULES}
    grew, _ = compare(
        known, {rule: per_area for rule, per_area in actual.items() if rule in known or RULES[rule].hard}
    )
    if grew and BASELINE.exists():
        print("The baseline cannot grow.", *grew, sep="\n  ")
        return 1
    write_baseline(actual)
    return 0


def command_list(args: argparse.Namespace) -> int:
    target = (args.path or "").rstrip("/")
    for path, line in occurrences(sources(), args.rule):
        if not target or path == target or path.startswith(target + "/"):
            print(f"{path}:{line}")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest="command", required=True)
    sub.add_parser("check", help="fail on a forbidden import or a count above the baseline").set_defaults(
        run=command_check
    )
    update = sub.add_parser("update", help="shrink the baseline to the current counts")
    update.add_argument("--init", action="store_true", help="create a missing baseline from the current counts")
    update.set_defaults(run=command_update)
    listing = sub.add_parser("list", help="print each occurrence of a rule")
    listing.add_argument("rule", choices=sorted(RULES))
    listing.add_argument("path", nargs="?", help="a path prefix such as Sources/VeyrandiUI")
    listing.set_defaults(run=command_list)
    args = parser.parse_args()
    return args.run(args)


if __name__ == "__main__":
    sys.exit(main())
