#!/usr/bin/env python3
"""Find screen text that explains the layout instead of carrying content (DESIGN.md section 1, Simplicity standard).

Usage: screen_text_lint.py [--check] [PATH ...]
Without paths, the lint reads every app mockup in docs/design/mockups and every String Catalog in the
checkout. It reads the app-layer copy only: the English text of a translated pair, and the argument of a
copy call such as tr('…'). Review notes have no translation, so the lint does not read them.
The label-synonym rule reads the intent groups of tools/screen-text-rules.json.
--check exits 1 when it finds a problem. tools/screen-text-allow.json lists accepted strings with a reason.
The script uses only the standard library and runs on Python 3.9, because the edit hook imports it.
"""
import json
import re
import subprocess
import sys
from pathlib import Path
from typing import Iterable, List, NamedTuple, Optional

ROOT = Path(__file__).resolve().parents[1]
ALLOW_PATH = ROOT / "tools/screen-text-allow.json"
RULES_PATH = ROOT / "tools/screen-text-rules.json"
MOCKUPS = "docs/design/mockups"
CYRILLIC = re.compile(r"[А-Яа-яЁё]")
QUOTED = r"""(?P<q{n}>['"])(?P<s{n}>(?:\\.|(?!(?P=q{n})).)*?)(?P=q{n})"""
# A copy call: tr('…'), T('…'), L2('…'), saTr('…'), auT('…'), srT('…').
COPY_CALL = re.compile(r"\b(?:tr|T|L2|saTr|auT|srT)\(\s*" + QUOTED.format(n=1) + r"\s*\)")
# A translated pair: ['English', 'Русский'], as in msg tables and catalog fixtures.
PAIR = re.compile(r"\[\s*" + QUOTED.format(n=1) + r"\s*,\s*" + QUOTED.format(n=2) + r"\s*\]")
# A dictionary entry: 'English': 'Русский', as in RU_COPY.
ENTRY = re.compile(QUOTED.format(n=1) + r"\s*:\s*" + QUOTED.format(n=2))

RULES = (
    ("layout-pointer", "points at another part of the layout",
     re.compile(r"\b(?:rows?|list|chart|figures?|items?|buttons?|fields?|section|card)\s+(?:below|above)\b"
                r"|\b(?:shown|listed|see)\s+(?:below|above)\b|\b(?:below|above)\s+(?:shows?|lists?)\b", re.I)),
    ("control-pointer", "tells the person where a control is",
     re.compile(r"\beye button\b|\b(?:with|in|from|use|using|via)\s+the\s+"
                r"(?:toolbar|tab bar|sidebar|space picker|menu button|plus button)\b", re.I)),
    ("purpose-clause", "explains why to act instead of naming the state or the action",
     re.compile(r"\bto see\b", re.I)),
    ("tagline", "describes the screen instead of showing it",
     re.compile(r"\b(?:this|the)\s+(?:guide|screen|page|card|block|section|sheet)\s+"
                r"(?:shows|explains|lets|helps)\b|\b(?:lets|helps)\s+you\b", re.I)),
    ("key-sentence", "is a chart key; label the marks directly",
     re.compile(r"^(?:Solid|Dashed|Striped|Dotted)\b[^.]*:|\b[Aa]\s+(?:dot|bar|line|arrow|ring|column)\s+"
                r"(?:is|runs|means|shows)\b")),
    ("gesture-instruction", "teaches a gesture instead of showing the control",
     re.compile(r"^(?:Tap|Swipe|Drag|Scroll)\s+(?:to|the|a|on|here)\b")),
)
# One command uses one label (taste review B2): a later label of an intent group maps to the first one.
SYNONYM = {label.lower(): labels[0] for group in json.loads(RULES_PATH.read_text(encoding="utf-8"))["intent"].values()
           for labels in group.values() for label in labels[1:]}


class Finding(NamedTuple):
    path: str
    line: int
    text: str
    rule: str
    message: str

    def __str__(self):
        return f"{self.path}:{self.line}: {self.rule}: \"{self.text}\" {self.message}"


def check_text(text: str) -> List[tuple]:
    """Return (rule, message) for each rule that the text breaks."""
    found = [(name, message) for name, message, pattern in RULES if pattern.search(text)]
    label = SYNONYM.get(text.strip().lower())
    if label:
        found.append(("label-synonym", f"is a second label for one command; use \"{label}\" (taste review B2)"))
    return found


def html_copy(source: str) -> Iterable[tuple]:
    """Yield (offset, English text) for the app-layer copy of a mockup."""
    seen = set()
    for match in COPY_CALL.finditer(source):
        yield match.start("s1"), match.group("s1")
    for pattern in (PAIR, ENTRY):
        for match in pattern.finditer(source):
            english, russian = match.group("s1"), match.group("s2")
            if CYRILLIC.search(russian) and not CYRILLIC.search(english) and (match.start("s1"), english) not in seen:
                seen.add((match.start("s1"), english))
                yield match.start("s1"), english


def catalog_copy(source: str) -> Iterable[tuple]:
    """Yield (offset, English text) for each key of a String Catalog."""
    data = json.loads(source)
    for key, entry in (data.get("strings") or {}).items():
        unit = (((entry or {}).get("localizations") or {}).get("en") or {}).get("stringUnit") or {}
        text = unit.get("value") or key
        offset = source.find(json.dumps(key, ensure_ascii=False))
        yield max(offset, 0), text


def load_allow(path: Optional[Path] = None) -> set:
    try:
        return {item["text"] for item in json.loads((path or ALLOW_PATH).read_text())["allow"]}
    except (OSError, ValueError, KeyError, TypeError):
        return set()


def lint_source(relative: str, source: str, allow: Optional[set] = None) -> List[Finding]:
    allow = load_allow() if allow is None else allow
    copy = catalog_copy(source) if relative.endswith(".xcstrings") else html_copy(source)
    findings, reported = [], set()
    for offset, raw in copy:
        text = raw.replace("\\'", "'").replace('\\"', '"')
        if text in allow:
            continue
        for rule, message in check_text(text):
            key = (text, rule)
            if key not in reported:
                reported.add(key)
                findings.append(Finding(relative, source.count("\n", 0, offset) + 1, text, rule, message))
    return findings


def default_paths(root: Path = ROOT) -> List[Path]:
    pages = sorted((root / MOCKUPS).glob("*.html"))
    listed = subprocess.run(["git", "ls-files", "*.xcstrings"], cwd=root, capture_output=True, text=True, check=False)
    return pages + [root / line for line in sorted(listed.stdout.splitlines()) if line]


def lint_paths(paths: Iterable[Path], root: Path = ROOT, stale: bool = False) -> List[Finding]:
    """Lint the paths; with stale, also report allow entries that match no copy in them."""
    allow = load_allow()
    findings, copy = [], set()
    for path in paths:
        try:
            relative = path.resolve().relative_to(root).as_posix()
        except ValueError:
            relative = str(path)
        source = path.read_text(errors="replace")
        findings.extend(lint_source(relative, source, allow))
        if stale:
            reader = catalog_copy if relative.endswith(".xcstrings") else html_copy
            copy.update(text.replace("\\'", "'").replace('\\"', '"') for _, text in reader(source))
    if stale:
        relative = ALLOW_PATH.relative_to(ROOT).as_posix()
        findings.extend(Finding(relative, 1, text, "stale-allow", "matches no screen text; remove the entry")
                        for text in sorted(allow - copy))
    return findings


def main(argv: List[str]) -> int:
    check = "--check" in argv
    paths = [Path(a) for a in argv if a != "--check"]
    findings = lint_paths(paths) if paths else lint_paths(default_paths(), stale=True)
    for finding in findings:
        print(finding)
    if findings:
        print(f"{len(findings)} screen text problem(s). Fix the layout, or add the string with a reason to "
              f"{ALLOW_PATH.relative_to(ROOT)}.", file=sys.stderr)
    return 1 if check and findings else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
