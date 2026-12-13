"""Read Swift files once and preserve source positions when masking comments and literals."""
import re

import swift_comments

SCOPE = ("Sources", "App", "Mac", "Widgets", "Share")
TESTS = ("Tests", "UITests", "E2ETests", "SnapshotTests", "MacUITests")
IMPORT = re.compile(
    r"(?:^|;)[ \t]*(?:@\w+(?:\([^)\n]*\))?\s+)*(?:(?:public|package|internal|fileprivate|private)\s+)?"
    r"import\s+(?:(?:typealias|struct|class|enum|protocol|let|var|func)\s+)?`?(\w+)",
    re.MULTILINE,
)


def blank(source: str, spans: list[tuple[int, int]]) -> str:
    chars = list(source)
    for start, end in spans:
        chars[start:end] = re.sub(r"[^\n]", " ", source[start:end])
    return "".join(chars)


def views(source: str) -> tuple[str, str]:
    strings: list[tuple[int, int]] = []
    comments = [(c.start, c.end) for c in swift_comments.scan(source, strings) if not c.directive]
    return blank(source, comments + strings), blank(source, comments)


def code(source: str, keep_strings: bool = False) -> str:
    return views(source)[1 if keep_strings else 0]


def both_sources() -> tuple[dict[str, str], dict[str, str]]:
    found = {swift_comments.rel(p): p for p in swift_comments.files()}
    pairs = {
        path: views(file.read_text(encoding="utf-8"))
        for path, file in sorted(found.items())
        if path.split("/")[0] in SCOPE + TESTS
    }
    return {path: pair[0] for path, pair in pairs.items()}, {path: pair[1] for path, pair in pairs.items()}


def sources(keep_strings: bool = False) -> dict[str, str]:
    return both_sources()[1 if keep_strings else 0]
