#!/usr/bin/env python3
"""Find screen text that explains the layout (EN) or reads as generated copy (EN and RU).

DESIGN.md section 1 and taste review section C own the rules.

Usage: screen_text_lint.py [--check] [PATH ...]
Without paths, the lint reads every app mockup in docs/design/mockups and every String Catalog in the
checkout. It reads the app-layer copy only: both sides of a translated pair or entry, the Russian forms of a
plural array, the argument of a copy call such as tr('…'), and the English and Russian values of a catalog
(plural and device variations included). Review notes have no translation, so the
lint does not read them. The layout rules are English; the copy rules use the EN and RU word lists in
tools/screen-text-rules.json. Each list is script-specific, so every rule reads both languages.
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
# A dictionary entry: 'English': 'Русский' or English: 'Русский', as in RU_COPY.
ENTRY = re.compile(r"(?:(?<![\w$.])(?P<k1>[A-Za-z_]\w*)|" + QUOTED.format(n=1) + r")\s*:\s*" + QUOTED.format(n=2))
# The Russian forms of a plural: ['списание', 'списания', 'списаний'].
PLURAL = re.compile(r"\[\s*" + r"\s*,\s*".join(QUOTED.format(n=n) for n in (3, 4, 5)) + r"\s*\]")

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
# Copy rules (taste review A11, C1, C2, C5; DESIGN.md section 5). A word starts and ends at a non-letter.
WORDS = json.loads(RULES_PATH.read_text(encoding="utf-8"))


def phrase(text: str) -> str:
    """An English phrase also takes -s, -ed, or -ing, and a final e can drop, as in render-audit.js.
    A Russian phrase matches as written; a Russian stem(a|b) matches with each ending in its list."""
    stem = re.fullmatch(r"([^()]+)\(([^()]+)\)", text)
    if CYRILLIC.search(text):
        return (re.escape(stem.group(1)) + "(?:" + "|".join(map(re.escape, stem.group(2).split("|"))) + ")"
                if stem else re.escape(text))
    return re.escape(text[:-1]) + "(?:e|es|ed|ing)" if text.endswith("e") else re.escape(text) + "(?:s|ed|ing)?"


def words(items: Iterable[str], start: str = r"(?<![^\W_])") -> "re.Pattern":
    return re.compile(start + "(?:" + "|".join(items) + r")(?![^\W_])", re.I)


RULES += (
    ("slop-phrase", "is a marketing, praise, placeholder, or fake-data phrase (taste review C1, C2, C5)",
     words(phrase(p) for p in WORDS["slop"])),
    ("greeting", "greets the person; name the screen, the period, or the fact (taste review A11)",
     words((re.escape(p) for lang in WORDS["greeting"].values() for p in lang), start="^")),
)
# A signed percent is a delta: it names its comparison period (DESIGN.md section 5). An amount is not a delta.
DELTA = re.compile(r"(?<![^\W_])[+\u2212-]\s?\d+(?:[.,]\d+)?\s?%")
COMPARATOR = words(re.escape(p) for lang in WORDS["comparator"].values() for p in lang)
# One command uses one label (taste review B2): a later label of an intent group maps to the first one.
SYNONYM = {label.lower(): labels[0] for group in WORDS["intent"].values()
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
    if any(not COMPARATOR.search(" ".join(text[:m.start()].split()[-4:] + text[m.end():].split()[:4]))
           for m in DELTA.finditer(text)):
        found.append(("delta-no-comparator", "is a signed percent with no comparison period; write "
                                             "\"+12% vs August\" (DESIGN.md section 5)"))
    label = SYNONYM.get(text.strip().lower())
    if label:
        found.append(("label-synonym", f"is a second label for one command; use \"{label}\" (taste review B2)"))
    return found


def html_copy(source: str) -> Iterable[tuple]:
    """Yield (offset, text) for the app-layer copy of a mockup: English, then Russian."""
    seen = set()
    for match in COPY_CALL.finditer(source):
        yield match.start("s1"), match.group("s1")
    for pattern in (PAIR, ENTRY):
        for match in pattern.finditer(source):
            key = "k1" if "k1" in pattern.groupindex and match.group("k1") else "s1"
            english, russian = match.group(key), match.group("s2")
            if CYRILLIC.search(russian) and not CYRILLIC.search(english) and (match.start(key), english) not in seen:
                seen.add((match.start(key), english))
                yield match.start(key), english
                yield match.start("s2"), russian
    for match in PLURAL.finditer(source):
        for group in ("s3", "s4", "s5"):
            if CYRILLIC.search(match.group(group)):
                yield match.start(group), match.group(group)


def units(node) -> Iterable[str]:
    """Each stringUnit value in a localization, plural and device variations included."""
    if isinstance(node, dict):
        if isinstance(node.get("stringUnit"), dict) and node["stringUnit"].get("value"):
            yield node["stringUnit"]["value"]
        for key, value in node.items():
            if key != "stringUnit":
                yield from units(value)


def catalog_copy(source: str) -> Iterable[tuple]:
    """Yield (offset, text) for each key of a String Catalog: each English value (else the key), then each Russian value."""
    data = json.loads(source)
    for key, entry in (data.get("strings") or {}).items():
        localizations = (entry or {}).get("localizations") or {}
        offset = max(source.find(json.dumps(key, ensure_ascii=False)), 0)
        english = list(units(localizations.get("en") or {}))
        for text in english or [key]:
            yield offset, text
        for text in units(localizations.get("ru") or {}):
            yield offset, text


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
