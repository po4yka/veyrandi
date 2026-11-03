#!/usr/bin/env python3
"""Find visual tells of generated UI in the app layer of the design pages (taste review, Measured tells).

Usage: visual_tell_gate.py [--check] [PATH ...]
Without paths, the gate reads docs/design/index.html and every mockup in docs/design/mockups. It skips
comments and the review layer: a CSS or script region whose banner title starts with "review" or
"page chrome". The region ends at the next banner or at the end of its style sheet or script. T1 reads the whole app layer; the other tells read its style sheets and scripts.

  T1  gradient            A CSS gradient or an SVG gradient element (DESIGN.md section 9: no gradient).
  T2  glow                A shadow layer with a blur at or above config.blur_px, or with a blur and a
                          chromatic color: an HSL saturation above config.saturation, a named color that
                          is not neutral, or an oklch(), lch(), oklab(), or lab() color with chroma.
  T5  infinite-animation  A CSS animation or a Web Animation that repeats forever (DESIGN.md section 10:
                          a loop runs only while its workflow is active).
  T7  off-scale-spacing   A padding, margin, or gap literal that is not in config.spacing_steps (the
                          DESIGN.md section 9 scale) and not a nudge of config.nudge_px or less.
  T18 zero-reduced-motion A rule for every element that sets a duration below config.zero_ms. DESIGN.md section 10
                          keeps the Reduced 0.1 s crossfade; the owner decides (recorded as debt).

tools/visual-tell-allow.json holds the thresholds and the allow entries. An entry names the tell and can
name the page, the place (a CSS selector or a script function), the property that the declaration names
(exact), or a value that it holds.
kind accepted: the use follows a DESIGN.md decision. kind debt: fix it, or ask the owner. An entry with a
count accepts that many findings of its tell on its page: more fail, and fewer ask you to lower the count.
The full run (no paths) also reports an entry whose page it does not read.
--check exits 1 when it finds a problem. The script uses only the standard library and runs on Python 3.9.
"""
import bisect
import colorsys
import json
import re
import sys
from pathlib import Path
from typing import Iterable, List, NamedTuple, Optional

ROOT = Path(__file__).resolve().parents[1]
ALLOW_PATH = ROOT / "tools/visual-tell-allow.json"
NAMES = {"T1": "gradient", "T2": "glow", "T5": "infinite-animation", "T7": "off-scale-spacing",
         "T18": "zero-reduced-motion"}
BANNER = re.compile(r"/\*\s*(?:=====|---)\s*([^\n]*)")
COMMENT = re.compile(r"/\*.*?\*/|<!--.*?-->", re.S)
STYLE = re.compile(r"<style[^>]*>(.*?)</style>", re.S | re.I)
GRADIENT = re.compile(r"(?:repeating-)?(?:linear|radial|conic)-gradient\(|<(?:linear|radial)Gradient\b")
DECLARATION = re.compile(r"([-\w]+)\s*:\s*([^;{}]*)")
RULE = re.compile(r"([^{}]*)\{([^{}]*)\}")
# A top-level script function: a declaration at the start of a line.
FUNCTION = re.compile(r"(?m)^(?:async\s+)?function\s+(\w+)|^(?:const|let|var)\s+(\w+)\s*=")
SPACING = re.compile(r"(?:padding|margin)(?:-(?:top|right|bottom|left|inline|block)(?:-start|-end)?)?|(?:row-|column-)?gap")
DURATION = re.compile(r"(?:transition|animation)-duration\s*:\s*(\d*\.?\d+)(s|ms)?\s*(?:!important)?\s*(?:;|$)")
REGION_END = re.compile(r"</(?:style|script)\b", re.I)
NEUTRAL = {"black", "white", "gray", "grey", "silver", "transparent", "currentcolor"}
COLOR = re.compile(r"#[0-9a-fA-F]{3,8}\b|(?:rgba?|hsla?|oklch|oklab|lch|lab)\([^)]*\)|color-mix\(|var\(--[-\w]+\)"
                   r"|(?<![-\w])(?!inset\b)[a-zA-Z]+(?![-\w(])")


class Finding(NamedTuple):
    path: str
    line: int
    tell: str
    where: str
    detail: str
    prop: str = ""

    def __str__(self):
        return f"{self.path}:{self.line}: {self.tell} {NAMES.get(self.tell, '')}: {self.where}: {self.detail}"


def blank(text: str) -> str:
    return re.sub(r"[^\n]", " ", text)


def app_layer(source: str) -> str:
    """The source with comments and review-layer regions blanked; line numbers stay."""
    marks = [(m.start(), m.group(1).strip().lower()) for m in BANNER.finditer(source)]
    ends = [m.start() for m in REGION_END.finditer(source)]
    spans = [(start, min([marks[i + 1][0] if i + 1 < len(marks) else len(source)]
                         + ends[bisect.bisect_left(ends, start):][:1]))
             for i, (start, title) in enumerate(marks) if title.startswith(("review", "page chrome"))]
    for start, end in reversed(spans):
        source = source[:start] + blank(source[start:end]) + source[end:]
    return COMMENT.sub(lambda m: blank(m.group(0)), source)


def place(text: str, offset: int, styles: List[tuple]) -> str:
    """The CSS selector of the rule at offset, or the script function that holds it."""
    for first, end in styles:
        if first <= offset < end:
            opening = text.rfind("{", first, offset)
            if opening > text.rfind("}", first, offset):
                start = max(text.rfind(c, first, opening) + 1 for c in "{};")
                return " ".join(text[max(start, first):opening].split())
            return "style"
    names = [m.group(1) or m.group(2) for m in FUNCTION.finditer(text, 0, offset)]
    return names[-1] if names else "script"


def layers(value: str, tokens: dict, depth: int = 4) -> List[str]:
    """The comma-separated layers of a shadow value; a var() layer resolves to its token or its fallback."""
    out, level, start = [], 0, 0
    for i, char in enumerate(value + ","):
        level += (char == "(") - (char == ")")
        if char == "," and level == 0:
            layer, start = value[start:i].strip(), i + 1
            token = re.fullmatch(r"var\((--[-\w]+)(?:,(.*))?\)", layer, re.S)
            if token and depth:
                out += layers(tokens.get(token.group(1)) or token.group(2) or "", tokens, depth - 1)
            elif layer:
                out.append(layer)
    return out


def blur(layer: str, em_px: float) -> float:
    """The third length of a shadow layer (x, y, blur), in px."""
    while re.search(r"\([^()]*\)", layer):
        layer = re.sub(r"\([^()]*\)", " ", layer)
    lengths = [float(n) * (em_px if unit == "em" else 1)
               for n, unit in (re.fullmatch(r"(-?\d*\.?\d+)(px|em)?", t).groups()
                               for t in layer.split() if re.fullmatch(r"-?\d*\.?\d+(?:px|em)?", t))]
    return abs(lengths[2]) if len(lengths) > 2 else 0.0


def chromatic(layer: str, tokens: dict, saturation: float) -> bool:
    """The layer color is chromatic (HSL saturation above the threshold, or chroma); a token resolves first."""
    color = COLOR.search(layer)
    value = color.group(0) if color else ""
    for _ in range(4):
        token = re.fullmatch(r"var\((--[-\w]+)\)", value)
        value = (tokens.get(token.group(1), "").strip() if token else value).lower()
    numbers = [float(n) for n in re.findall(r"-?\d*\.?\d+", value)]
    hexa = re.fullmatch(r"#([0-9a-f]{3,4}|[0-9a-f]{6}|[0-9a-f]{8})", value)
    if hexa:
        digits = hexa.group(1) if len(hexa.group(1)) > 4 else "".join(c * 2 for c in hexa.group(1))
        red, green, blue = (int(digits[i:i + 2], 16) / 255 for i in (0, 2, 4))
    elif value.startswith("rgb"):
        red, green, blue = (n / 255 for n in numbers[:3])
    elif value.startswith("hsl"):
        return len(numbers) > 2 and numbers[1] / 100 > saturation and 0 < numbers[2] < 100
    elif value.startswith(("oklch", "lch")):
        return len(numbers) > 1 and numbers[1] > 0
    elif value.startswith(("oklab", "lab")):
        return len(numbers) > 2 and (numbers[1] != 0 or numbers[2] != 0)
    else:
        return value.startswith("color-mix") or (value.isalpha() and value not in NEUTRAL)
    _, light, sat = colorsys.rgb_to_hls(red, green, blue)
    return sat > saturation and 0 < light < 1


def check_source(relative: str, source: str, config: dict) -> List[Finding]:
    """Every tell in one page, before the allow entries apply."""
    text = app_layer(source)
    styles = [m.span(1) for m in STYLE.finditer(text)]
    in_style = lambda offset: any(start <= offset < end for start, end in styles)  # noqa: E731
    breaks = [m.start() for m in re.finditer("\n", text)]
    line = lambda offset: bisect.bisect_left(breaks, offset) + 1  # noqa: E731
    found = []
    for match in GRADIENT.finditer(text):
        start = max(text.rfind(c, 0, match.start()) for c in ";{}\n") + 1
        prop = re.split(r"[:=]", text[start:match.start()])[0].strip()
        found.append(Finding(relative, line(match.start()), "T1", place(text, match.start(), styles),
                             match.group(0).rstrip("("), prop))
    for match in re.finditer(r"iterations\s*:\s*Infinity\b", text):
        if not in_style(match.start()):
            found.append(Finding(relative, line(match.start()), "T5", place(text, match.start(), styles),
                                 "iterations: Infinity", "iterations"))
    tokens = {m.group(1): m.group(2).strip() for start, end in styles
              for m in re.finditer(r"(--[-\w]+)\s*:\s*([^;{}]+)", text[start:end])}
    for rule in (r for start, end in styles for r in RULE.finditer(text, start, end)):
        selector = " ".join(rule.group(1).split())
        for decl in DECLARATION.finditer(rule.group(2)):
            prop, value = decl.group(1).lower(), decl.group(2).strip()
            at = line(rule.start(2) + decl.start())
            shadows = (layers(value, tokens) if prop in ("box-shadow", "text-shadow") else
                       re.findall(r"drop-shadow\(((?:[^()]|\([^()]*\))*)\)", value))
            for layer in shadows:
                size = blur(layer, config["em_px"])
                if size >= config["blur_px"] or (size > 0 and chromatic(layer, tokens, config["saturation"])):
                    found.append(Finding(relative, at, "T2", selector, f"{prop}: {layer}", prop))
            if (prop == "animation" and re.search(r"\binfinite\b", value)) or (
                    prop == "animation-iteration-count" and value.startswith("infinite")):
                found.append(Finding(relative, at, "T5", selector, f"{prop}: {value}", prop))
            if SPACING.fullmatch(prop) and any(
                    abs(float(n)) > config["nudge_px"] and abs(float(n)) not in config["spacing_steps"]
                    for n in re.findall(r"(-?\d*\.?\d+)px\b", value)):
                found.append(Finding(relative, at, "T7", selector, f"{prop}: {value}", prop))
        if "*" in selector and any(float(n) * (1000 if unit == "s" else 1) < config["zero_ms"]
                                   for n, unit in DURATION.findall(rule.group(2))):
            found.append(Finding(relative, line(rule.start(2)), "T18", selector,
                                 f"duration below {config['zero_ms']} ms", ""))
    return found


def load_allow(path: Optional[Path] = None) -> dict:
    return json.loads((path or ALLOW_PATH).read_text(encoding="utf-8"))


def matches(entry: dict, finding: Finding) -> bool:
    return (entry["tell"] == finding.tell and entry.get("page", finding.path) == finding.path
            and entry.get("where", finding.where) == finding.where and entry.get("property", finding.prop) == finding.prop
            and entry.get("value", "") in finding.detail)


def apply_allow(findings: List[Finding], allow: dict, pages: Iterable[str], stale: bool) -> List[Finding]:
    """The findings that no entry accepts, then (with stale) the entries that match nothing, count too high,
    or name a page that the run does not read."""
    relative = ALLOW_PATH.relative_to(ROOT).as_posix() if ALLOW_PATH.is_relative_to(ROOT) else str(ALLOW_PATH)
    pages = set(pages)
    entries = [e for e in allow["allow"] if e.get("page") is None or e["page"] in pages]
    named = [e for e in entries if "count" not in e]
    left = [f for f in findings if not any(matches(e, f) for e in named)]
    problems, used = [], {id(e) for e in named if any(matches(e, f) for f in findings)}
    for entry in (e for e in entries if "count" in e):
        hits = [f for f in left if matches(entry, f)]
        left = [f for f in left if f not in hits]
        if len(hits) > entry["count"]:
            problems.extend(hits)
            problems.append(Finding(relative, 1, entry["tell"], entry["page"], f"{len(hits)} findings, the debt allows "
                                    f"{entry['count']}: fix the new ones (listed above)"))
        elif stale and len(hits) < entry["count"]:
            problems.append(Finding(relative, 1, entry["tell"], entry["page"], f"{len(hits)} findings, the debt allows "
                                    f"{entry['count']}: lower the count to {len(hits)}"))
        used.add(id(entry))
    if stale:
        problems.extend(Finding(relative, 1, e["tell"], e.get("where") or e.get("property") or e.get("page", ""),
                                "stale-allow: matches no finding; remove the entry")
                        for e in named if id(e) not in used)
        problems.extend(Finding(relative, 1, e["tell"], e["page"], "stale-allow: the gate reads no such page; "
                                "remove the entry") for e in allow["allow"] if e.get("page", "") not in pages | {""})
    return left + problems


def default_paths(root: Path = ROOT) -> List[Path]:
    return [root / "docs/design/index.html"] + sorted((root / "docs/design/mockups").glob("*.html"))


def lint_paths(paths: Iterable[Path], root: Path = ROOT, stale: bool = False,
               allow: Optional[dict] = None) -> List[Finding]:
    allow = load_allow() if allow is None else allow
    findings, pages = [], []
    for path in paths:
        try:
            relative = path.resolve().relative_to(root).as_posix()
        except ValueError:
            relative = str(path)
        pages.append(relative)
        findings.extend(check_source(relative, path.read_text(errors="replace"), allow["config"]))
    return apply_allow(findings, allow, pages, stale)


def main(argv: List[str]) -> int:
    check = "--check" in argv
    paths = [Path(a) for a in argv if a != "--check"]
    findings = lint_paths(paths) if paths else lint_paths(default_paths(), stale=True)
    for finding in findings:
        print(finding)
    if findings:
        print(f"{len(findings)} visual tell problem(s). Fix the page, or add an entry with a reason to "
              f"{ALLOW_PATH.relative_to(ROOT)}.", file=sys.stderr)
    return 1 if check and findings else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
