#!/usr/bin/env python3
"""Write an SF Symbols template (v4.0) from a Lucide icon whose strokes are already outlines.

Usage:
    picosvg icon.svg > outlined.svg
    tools/lucide_symbol.py outlined.svg name > name.svg

Lucide draws 2-unit strokes in a 24-unit box; an SF Symbols template needs filled outlines, which picosvg
produces. The 24-unit box becomes 86.4 units (scale 3.6) with its center on the middle of the cap height.
Lucide has one weight, so one outline serves the Ultralight, Regular, and Black variants.
"""
import re
import sys
import xml.etree.ElementTree as ET

SCALE = 3.6
CAP_HEIGHT = 70.459
WIDTH = 24 * SCALE
VARIANTS = {"Ultralight-S": 508.101, "Regular-S": 1396.3, "Black-S": 2877.83}
GUIDES = {
    "Baseline-S": 696, "Capline-S": 625.541, "Baseline-M": 1126,
    "Capline-M": 1055.54, "Baseline-L": 1556, "Capline-L": 1485.54,
}
TOKEN = re.compile(r"[A-Za-z]|[-+]?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?")
LINE = "fill:none;stroke:#27AAE1;opacity:1;stroke-width:0.5;"
TEXT = "stroke:none;fill:black;font-family:sans-serif;font-size:13;text-anchor:end;"


def transform(path):
    """Scale absolute M, L, Q, C, and Z commands from the 24-unit box to template units."""
    out, pending = [], []
    for token in TOKEN.findall(path):
        if token.isalpha():
            if token not in "MLQCZ":
                raise ValueError(f"unsupported path command {token}")
            out.append(token)
            continue
        pending.append(float(token))
        if len(pending) == 2:
            x, y = pending
            out.append(f"{x * SCALE:.3f} {(y - 12) * SCALE - CAP_HEIGHT / 2:.3f}")
            pending = []
    if pending:
        raise ValueError("odd coordinate count")
    return " ".join(out)


def template(outlined_svg, name):
    # The input is picosvg output of a pinned Lucide file; expat loads no external entities.
    root = ET.fromstring(outlined_svg)
    paths = [transform(node.get("d", "")) for node in root.iter() if node.tag.endswith("path")]
    if not paths:
        raise ValueError("no path")
    guides = "\n".join(
        f'  <line id="{key}" style="{LINE}" x1="263" x2="3036" y1="{y}" y2="{y}"/>' for key, y in GUIDES.items()
    )
    margins = "\n".join(
        f'  <line id="{side}-margin-{variant}" style="{LINE}" x1="{x}" x2="{x}" y1="600.785" y2="720.121"/>'
        for variant, left in VARIANTS.items()
        for side, x in (("left", left), ("right", round(left + WIDTH, 3)))
    )
    shapes = "\n".join(f'   <path d="{path}"/>' for path in paths)
    symbols = "\n".join(
        f'  <g id="{variant}" transform="matrix(1 0 0 1 {x} 696)">\n{shapes}\n  </g>' for variant, x in VARIANTS.items()
    )
    return f"""<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE svg PUBLIC "-//W3C//DTD SVG 1.1//EN" "http://www.w3.org/Graphics/SVG/1.1/DTD/svg11.dtd">
<svg version="1.1" xmlns="http://www.w3.org/2000/svg" width="3300" height="2200">
 <!--glyph: "", point size: 100.0, template writer version: "101"-->
 <g id="Notes">
  <rect height="2200" id="artboard" style="fill:white;opacity:1" width="3300" x="0" y="0"/>
  <text id="template-version" style="{TEXT}" transform="matrix(1 0 0 1 3036 1933)">Template v.4.0</text>
  <text id="descriptive-name" style="{TEXT}" transform="matrix(1 0 0 1 3036 1969)">Lucide {name}</text>
 </g>
 <g id="Guides">
{guides}
{margins}
 </g>
 <g id="Symbols">
{symbols}
 </g>
</svg>
"""


if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.exit("Usage: tools/lucide_symbol.py outlined.svg name")
    with open(sys.argv[1], encoding="utf-8") as source:
        sys.stdout.write(template(source.read(), sys.argv[2]))
