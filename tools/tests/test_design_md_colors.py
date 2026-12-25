"""DESIGN.md section 9 (docs/design/spec/09-visual-system.md) states the same color values as the token source."""
import json
import pathlib
import re
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
DESIGN = ROOT / "docs/design/spec/09-visual-system.md"
DESIGN_FILES = [ROOT / "DESIGN.md", *sorted((ROOT / "docs/design/spec").glob("*.md"))]
SOURCE = ROOT / "docs/design/color-tokens.json"
MODES = ("light", "dark", "icl", "icd")
MODE_COLUMNS = ["Light", "Dark", "IC light", "IC dark"]
BASE = {"light": "light", "dark": "dark", "icl": "light", "icd": "dark"}
ROLES = {"--tint": "tint", "--on-tint": "onTint", "--mark": "mark", "--solid": "solid", "--ink": "ink", "--neutral": "neutral"}
REMOVED = re.compile(r"harbor|lagoon|verdant|twilight|copper|--tint-text|--tint-lead|--cv-ink|dark tint", re.I)


def tokens():
    return json.loads(SOURCE.read_text())


def section(text, heading):
    """Returns the lines of the subsection that starts at heading."""
    lines = text.splitlines()
    start = lines.index(heading)
    end = next((i for i in range(start + 1, len(lines)) if lines[i].startswith(("## ", "### "))), len(lines))
    return lines[start + 1:end]


def cell(value):
    return value.strip().replace("`", "").replace("**", "").strip()


def tables(lines):
    """Returns each Markdown table as (header cells, row cells)."""
    found, rows = [], []
    for line in lines + [""]:
        if line.startswith("|"):
            rows.append([cell(c) for c in line.strip().strip("|").split("|")])
        elif rows:
            found.append((rows[0], [r for r in rows[2:]]))
            rows = []
    return found


def table(header):
    """Returns the rows of the section 9 table whose header starts with header."""
    match = [rows for head, rows in tables(section(DESIGN.read_text(), "### Palette and appearance")) if head[:len(header)] == header]
    if len(match) != 1:
        raise AssertionError(f"DESIGN.md section 9 must have one table with header {header}; found {len(match)}")
    return match[0]


def modes(row):
    return dict(zip(MODES, row[-4:], strict=True))


class DesignColorTableTests(unittest.TestCase):
    def setUp(self):
        self.data = tokens()

    def test_palette_table_matches_token_source(self):
        seen, palette = {}, None
        for row in table(["Palette", "Role"] + MODE_COLUMNS):
            if row[0]:
                palette = row[0].split()[0].lower()
            seen[(palette, row[1])] = modes(row)
        expected = {(pid, token): {m: pal[key][m] for m in MODES} for pid, pal in self.data["palettes"].items() for token, key in ROLES.items()}
        self.assertEqual({k: {m: v.upper() for m, v in vals.items()} for k, vals in seen.items()}, expected)

    def test_palette_table_names_and_default(self):
        names = [row[0] for row in table(["Palette", "Role"] + MODE_COLUMNS) if row[0]]
        self.assertEqual([n.split()[0] for n in names], [p["name"] for p in self.data["palettes"].values()])
        default = [n.split()[0] for n in names if "default" in n.lower()]
        self.assertEqual(default, [self.data["palettes"][self.data["defaultPalette"]]["name"]])

    def test_cover_table_matches_token_source(self):
        rows = table(["Palette", "Deep (--cv-deep)", "Mid (--cv-mid)", "Pale (--cv-pale)"])
        seen = {r[0].split()[0].lower(): {"deep": r[1].upper(), "mid": r[2].upper(), "pale": r[3].upper()} for r in rows}
        self.assertEqual(seen, {pid: pal["cover"] for pid, pal in self.data["palettes"].items()})

    def test_status_table_matches_token_source(self):
        seen = {r[1]: {m: v.upper() for m, v in modes(r).items()} for r in table(["Status", "Token"] + MODE_COLUMNS)}
        self.assertEqual(seen, {f"--{k}": v for k, v in self.data["status"].items()})

    def test_category_table_matches_token_source(self):
        seen = {r[1]: {m: v.upper() for m, v in modes(r).items()} for r in table(["Category", "Token"] + MODE_COLUMNS)}
        expected = {f"--c-{k}": v for k, v in self.data["categories"].items()}
        expected["--on-identity"] = self.data["onIdentity"]
        self.assertEqual(seen, expected)

    def test_system_alpha_table_matches_token_source(self):
        s = self.data["system"]
        expected = {
            "--label2": {m: s["label2Alpha"][m] for m in MODES},
            "--cap": {m: s["capAlpha"][m] for m in MODES},
            "--label3": {m: s["label3Alpha"][BASE[m]] for m in MODES},
            "--track": {m: self.data["trackAlpha"][m] for m in MODES},
            "--tile-mix": {m: self.data["tileMix"][BASE[m]] for m in MODES},
        }
        seen = {r[0].split()[0]: {m: float(v) for m, v in modes(r).items()} for r in table(["Alpha"] + MODE_COLUMNS)}
        self.assertEqual(seen, expected)

    def test_floor_table_matches_token_source(self):
        floors = self.data["floors"]
        rows = {re.match(r"[A-Za-z]+", r[0]).group(): (float(r[1].removesuffix(":1")), float(r[2].removesuffix(":1"))) for r in table(["Pair", "Floor", "IC floor"])}
        self.assertEqual(rows, {"Text": tuple(floors["text"]), "Large": (floors["boldLabel"], floors["boldLabel"]), "Graphics": tuple(floors["graphic"])})

    def test_removed_palette_names_and_tokens_are_absent(self):
        hits = [f"{path.name}:{n}: {line}" for path in DESIGN_FILES
                for n, line in enumerate(path.read_text().splitlines(), 1) if REMOVED.search(line)]
        self.assertEqual(hits, [])


if __name__ == "__main__":
    unittest.main()
