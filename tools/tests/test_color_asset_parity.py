"""Each app color set has a source token in the design index, and its light and dark values equal that token.

The design index stylesheet holds the shared tokens; test_design_index_palette.py keeps it equal to the root
mockup and DESIGN.md section 9. This test closes the chain to Colors.xcassets, so a native color cannot drift
from the design. A new color set needs a row in SOURCES; a value with no token is an owner question.
"""
import json
import pathlib
import re
import tempfile
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
INDEX = ROOT / "docs/design/index.html"
ASSETS = ROOT / "Sources/VeyrandiUI/Resources/Colors.xcassets"

# Color set name: (token, palette). A palette token reads `.spec[data-pal=P]` and `.spec.dark[data-pal=P]`;
# other tokens read `.spec` and `.spec.dark`. Harbor is the default palette (DESIGN.md section 9).
SOURCES = {
    "ShellTint": ("--tint", "harbor"),
    "ShellTintInk": ("--on-tint", "harbor"),
    "ShellLagoonTint": ("--tint", "lagoon"),
    "ShellVerdantTint": ("--tint", "verdant"),
    "ShellTwilightTint": ("--tint", "twilight"),
    "ShellCopperTint": ("--tint", "copper"),
    "ShellLagoonTintInk": ("--on-tint", "lagoon"),
    "ShellVerdantTintInk": ("--on-tint", "verdant"),
    "ShellTwilightTintInk": ("--on-tint", "twilight"),
    "ShellCopperTintInk": ("--on-tint", "copper"),
}


def rules(stylesheet):
    """Map each single selector to its declarations, in source order."""
    text = re.sub(r"/\*.*?\*/", "", stylesheet, flags=re.DOTALL)
    out = {}
    for selectors, body in re.findall(r"([^{}]+)\{([^{}]*)\}", text):
        declarations = {k: v.strip() for k, v in re.findall(r"(--[\w-]+)\s*:\s*([^;}]+)", body)}
        for selector in selectors.split(","):
            out.setdefault(selector.strip(), {}).update(declarations)
    return out


def token_hex(value):
    """A token value as #RRGGBB plus alpha in 0...1."""
    value = value.strip()
    rgba = re.fullmatch(r"rgba\((\d+),\s*(\d+),\s*(\d+),\s*([\d.]+)\)", value)
    if rgba:
        r, g, b = (int(x) for x in rgba.groups()[:3])
        return f"#{r:02X}{g:02X}{b:02X}", round(float(rgba.group(4)), 3)
    short = re.fullmatch(r"#([0-9A-Fa-f])([0-9A-Fa-f])([0-9A-Fa-f])", value)
    if short:
        return "#" + "".join(c * 2 for c in short.groups()).upper(), 1.0
    if re.fullmatch(r"#[0-9A-Fa-f]{6}", value):
        return value.upper(), 1.0
    raise ValueError(f"unsupported token value {value!r}")


def channel(text):
    """A color set component: a 0x hex byte or a 0...1 fraction."""
    return int(text, 16) if text.startswith("0x") else round(float(text) * 255)


def asset_hex(path):
    """The (light, dark) values of a color set as #RRGGBB plus alpha."""
    entries = json.loads(path.read_text())["colors"]
    found = {}
    for entry in entries:
        dark = any(a.get("value") == "dark" for a in entry.get("appearances", []))
        if any(a.get("value") != "dark" for a in entry.get("appearances", [])):
            raise ValueError(f"{path}: only the dark luminosity appearance is supported")
        color = entry["color"]
        if color.get("color-space") != "srgb":
            raise ValueError(f"{path}: the color space must be srgb")
        components = color["components"]
        red, green, blue = (channel(components[name]) for name in ("red", "green", "blue"))
        found["dark" if dark else "light"] = (f"#{red:02X}{green:02X}{blue:02X}", round(float(components["alpha"]), 3))
    if set(found) != {"light", "dark"}:
        raise ValueError(f"{path}: a color set needs a light and a dark value")
    return found["light"], found["dark"]


def source_hex(table, token, palette):
    pal = f"[data-pal={palette}]" if palette else ""
    values = []
    for selector in (f".spec{pal}", f".spec.dark{pal}"):
        # Dark palette rules inherit the light palette's unchanged tokens in the real stylesheet.
        declared = dict(table.get(".spec", {}))
        if ".dark" in selector:
            declared.update(table.get(".spec.dark", {}))
        declared.update(table.get(f".spec{pal}", {}))
        declared.update(table.get(selector, {}))
        if token not in declared:
            raise KeyError(f"{selector} declares no {token}")
        values.append(token_hex(declared[token]))
    return tuple(values)


def mismatches(assets, index, sources):
    stylesheet = index.read_text()
    table = rules(stylesheet[stylesheet.index("<style>"):stylesheet.index("</style>")])
    problems = []
    names = sorted(p.name.removesuffix(".colorset") for p in assets.glob("*.colorset"))
    for name in names:
        if name not in sources:
            problems.append(f"{name}: no source token in SOURCES")
            continue
        try:
            expected = source_hex(table, *sources[name])
            actual = asset_hex(assets / f"{name}.colorset/Contents.json")
        except (KeyError, ValueError) as error:
            problems.append(f"{name}: {error}")
            continue
        for appearance, want, got in zip(("light", "dark"), expected, actual):
            if want != got:
                problems.append(f"{name} {appearance}: asset {got}, token {sources[name][0]} {want}")
    problems += [f"{name}: listed in SOURCES but has no color set" for name in sorted(set(sources) - set(names))]
    return problems


def colorset(directory, name, light, dark):
    def entry(value, appearance):
        components = {"red": f"0x{value[1:3]}", "green": f"0x{value[3:5]}", "blue": f"0x{value[5:7]}", "alpha": "1.000"}
        out = {"color": {"color-space": "srgb", "components": components}, "idiom": "universal"}
        if appearance:
            out["appearances"] = [{"appearance": "luminosity", "value": "dark"}]
        return out
    folder = directory / f"{name}.colorset"
    folder.mkdir()
    (folder / "Contents.json").write_text(json.dumps({"colors": [entry(light, False), entry(dark, True)]}))


class ColorAssetParityTests(unittest.TestCase):
    def test_every_color_set_equals_its_design_token(self):
        self.assertEqual(mismatches(ASSETS, INDEX, SOURCES), [])

    def test_drift_unknown_sets_and_stale_rows_are_reported(self):
        with tempfile.TemporaryDirectory() as directory:
            folder = pathlib.Path(directory)
            colorset(folder, "ShellTint", "#1F6F7F", "#4FB0C0")
            colorset(folder, "Unlisted", "#000000", "#FFFFFF")
            problems = mismatches(folder, INDEX, SOURCES)
        self.assertIn("ShellTint dark: asset ('#4FB0C0', 1.0), token --tint ('#4FB0BF', 1.0)", problems)
        self.assertIn("Unlisted: no source token in SOURCES", problems)
        self.assertIn("ShellTintInk: listed in SOURCES but has no color set", problems)

    def test_status_and_category_tokens_resolve_for_future_sets(self):
        stylesheet = INDEX.read_text()
        table = rules(stylesheet[stylesheet.index("<style>"):stylesheet.index("</style>")])
        self.assertEqual(source_hex(table, "--neg", None), (("#D41329", 1.0), ("#FF5B5D", 1.0)))
        self.assertEqual(source_hex(table, "--c-housing", None), (("#7D5B43", 1.0), ("#B78A66", 1.0)))
        self.assertEqual(source_hex(table, "--label2", None)[0], ("#3C3C43", 0.6))


if __name__ == "__main__":
    unittest.main()
