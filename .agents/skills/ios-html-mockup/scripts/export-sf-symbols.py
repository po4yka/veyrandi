#!/usr/bin/env python3
"""Export SF Symbol outlines from the SF Symbols app font for an HTML mock-up.

Each PNG key (from render-symbol-keys.swift) is matched to a base glyph of the app font by
silhouette overlap. The output uses the app-font outline, sized in em like text.

Requires fontTools and Pillow in a scratch environment. The owner must have installed the
SF Symbols app and accepted its license. Keep the output in ignored local output.

Usage:
  export-sf-symbols.py --keys DIR --out symbols.json --sheet check.html [--override name=glyph ...]
"""
import argparse
import base64
import json
import pathlib

from fontTools.pens.boundsPen import ControlBoundsPen
from fontTools.pens.recordingPen import RecordingPen
from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen
from fontTools.ttLib import TTFont
from PIL import Image, ImageChops, ImageDraw

FONT = "/Applications/SF Symbols.app/Contents/Resources/Fonts/SFSymbolsFallback.otf"
GRID = 64
MIN_SCORE = 0.83
MIN_MARGIN = 0.04
THRESHOLD = [255 if v > 127 else 0 for v in range(256)]


def key_image(path):
    alpha = Image.open(path).convert("RGBA").split()[-1]
    mask = alpha.point([255 if a > 110 else 0 for a in range(256)]).convert("1")
    mask = mask.crop(mask.getbbox())
    width, height = mask.size
    side = max(width, height)
    canvas = Image.new("1", (side, side), 0)
    canvas.paste(mask, (0, 0))
    small = canvas.resize((GRID, GRID), Image.Resampling.BOX).convert("L").point(THRESHOLD).convert("1")
    return small, width / side, height / side


def glyph_image(glyphs, name):
    recording = RecordingPen()
    glyphs[name].draw(recording)
    contours, current = [], (0.0, 0.0)
    for operator, points in recording.value:
        points = [(x, -y) for x, y in points]
        if operator == "moveTo":
            contours.append([points[0]])
            current = points[0]
        elif operator == "lineTo":
            contours[-1].append(points[0])
            current = points[0]
        elif operator == "curveTo":
            (x1, y1), (x2, y2), (x3, y3) = points
            x0, y0 = current
            for step in range(1, 9):
                t = step / 8
                u = 1 - t
                contours[-1].append((u**3 * x0 + 3 * u * u * t * x1 + 3 * u * t * t * x2 + t**3 * x3,
                                     u**3 * y0 + 3 * u * u * t * y1 + 3 * u * t * t * y2 + t**3 * y3))
            current = (x3, y3)
    xs = [p[0] for c in contours for p in c]
    ys = [p[1] for c in contours for p in c]
    left, top = min(xs), min(ys)
    side = max(max(xs) - left, max(ys) - top) or 1
    big = GRID * 4
    image = Image.new("1", (big, big), 0)
    for contour in contours:
        if len(contour) < 3:
            continue
        layer = Image.new("1", (big, big), 0)
        ImageDraw.Draw(layer).polygon([((x - left) / side * (big - 1), (y - top) / side * (big - 1)) for x, y in contour], fill=1)
        image = ImageChops.logical_xor(image, layer)
    return image.resize((GRID, GRID), Image.Resampling.BOX).convert("L").point(THRESHOLD).convert("1")


def overlap(a, b):
    both = ImageChops.logical_and(a, b).histogram()[-1]
    either = ImageChops.logical_or(a, b).histogram()[-1]
    return both / either if either else 0


def base_glyphs(font, glyphs):
    found = {}
    for name in font.getGlyphOrder():
        if not (name.startswith("uni10") and name.endswith(".medium")):
            continue
        pen = ControlBoundsPen(glyphs)
        glyphs[name].draw(pen)
        if pen.bounds:
            found[name] = pen.bounds
    return found


def export(glyphs, name, units):
    pen = ControlBoundsPen(glyphs)
    glyphs[name].draw(pen)
    x0, y0, x1, y1 = pen.bounds
    svg = SVGPathPen(glyphs, ntos=lambda v: f"{v:.1f}".rstrip("0").rstrip(".") or "0")
    glyphs[name].draw(TransformPen(svg, (1, 0, 0, -1, -x0, y1)))
    return [round((x1 - x0) / units, 4), round((y1 - y0) / units, 4), round(-y0 / units, 4),
            round(x1 - x0), round(y1 - y0), svg.getCommands()]


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--keys", required=True, type=pathlib.Path)
    parser.add_argument("--out", required=True, type=pathlib.Path)
    parser.add_argument("--sheet", required=True, type=pathlib.Path)
    parser.add_argument("--font", default=FONT)
    parser.add_argument("--override", action="append", default=[], help="name=glyph, for example person.crop.circle=uni10026D.medium")
    args = parser.parse_args()
    overrides = dict(item.split("=", 1) for item in args.override)
    font = TTFont(args.font)
    glyphs = font.getGlyphSet()
    units = font["head"].unitsPerEm
    candidates = base_glyphs(font, glyphs)
    cache, symbols, rows = {}, {}, []
    for png in sorted(args.keys.glob("*.png")):
        name = png.stem
        key, width, height = key_image(png)
        scores = []
        for glyph, (x0, y0, x1, y1) in candidates.items():
            side = max(x1 - x0, y1 - y0) or 1
            if abs((x1 - x0) / side - width) > 0.06 or abs((y1 - y0) / side - height) > 0.06:
                continue
            if glyph not in cache:
                cache[glyph] = glyph_image(glyphs, glyph)
            scores.append((overlap(key, cache[glyph]), glyph))
        scores.sort(reverse=True)
        if name in overrides:
            chosen, review = overrides[name], False
        elif scores and (scores[0][0] >= MIN_SCORE or (scores[0][0] >= 0.5 and scores[0][0] - (scores[1][0] if len(scores) > 1 else 0) >= 0.1)):
            chosen = scores[0][1]
            review = scores[0][0] < MIN_SCORE or (len(scores) > 1 and scores[0][0] - scores[1][0] < MIN_MARGIN)
        else:
            print(f"NO MATCH {name}: {scores[:3]}")
            continue
        symbols[name] = export(glyphs, chosen, units)
        key_data = base64.b64encode(png.read_bytes()).decode()
        others = " ".join(g for _, g in scores[1:4])
        _, _, _, vw, vh, path = symbols[name]
        rows.append(f'<tr><td><img src="data:image/png;base64,{key_data}" height="40"></td>'
                    f'<td><svg viewBox="0 0 {vw} {vh}" width="40" height="40"><path d="{path}"/></svg></td>'
                    f'<td>{name}<br>{chosen}{" <b>REVIEW</b>" if review else ""}<br><small>next: {others}</small></td></tr>')
    args.out.write_text(json.dumps(symbols, separators=(",", ":"), sort_keys=True))
    args.sheet.write_text("<!doctype html><meta charset=utf-8><title>SF Symbols check</title><table>" + "".join(rows) + "</table>")
    print(f"{len(symbols)} symbols exported; inspect {args.sheet}")


if __name__ == "__main__":
    main()
