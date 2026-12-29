#!/usr/bin/env python3
"""Write an SF Symbols template (v4.0) from a stroked 24-unit SVG, such as a Lucide icon.

Usage:
    tools/lucide_symbol.py [--thread] icon.svg name > name.svg

The drawing becomes filled outlines. An element keeps its own `stroke-width`; `fill="currentColor"` makes it solid.
With --thread the line is a glass rod (docs/iconography.md, "Glass thread"): the body is the primary layer, and the
strip of light inside the line is the secondary layer. Monochrome rendering shows one plain line.
The 24-unit box becomes 86.4 units (scale 3.6) with its center on the middle of the cap height. One outline serves
the Ultralight, Regular, and Black variants.
"""
import itertools
import math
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
ARITY = {"M": 2, "L": 2, "H": 1, "V": 1, "C": 6, "S": 4, "Q": 4, "A": 7}
LINE = "fill:none;stroke:#27AAE1;opacity:1;stroke-width:0.5;"
TEXT = "stroke:none;fill:black;font-family:sans-serif;font-size:13;text-anchor:end;"

THREAD_WIDTH = 2.2
LIGHT_FROM = (-0.498, -0.867)
STRIP_CENTER, STRIP_HALF = 0.27, 0.21
RIM = 0.86
SHORT = 3
STRAIGHT, LEAST_TURN = 1.5, math.radians(10)

STEP, MARGIN = 0.05, 2
SIDE = round((24 + 2 * MARGIN) / STEP) + 1
TOLERANCE = 0.02


def steady(value):
    """The value without its last digits, because sin, cos, and atan2 differ there between macOS and Linux."""
    return round(value, 6)


def arc(start, rx, ry, turn, large, sweep, end):
    """Points of an SVG elliptical arc, without the start."""
    if start == end or not rx or not ry:
        return [end]
    cos, sin = math.cos(math.radians(turn)), math.sin(math.radians(turn))
    dx, dy = (start[0] - end[0]) / 2, (start[1] - end[1]) / 2
    x, y = cos * dx + sin * dy, cos * dy - sin * dx
    grow = max(1, math.sqrt((x / rx) ** 2 + (y / ry) ** 2))
    rx, ry = rx * grow, ry * grow
    down = (rx * y) ** 2 + (ry * x) ** 2
    k = math.sqrt(max(0, ((rx * ry) ** 2 - down) / down)) * (-1 if bool(large) == bool(sweep) else 1)
    cx, cy = k * rx * y / ry, -k * ry * x / rx
    first = math.atan2((y - cy) / ry, (x - cx) / rx)
    span = math.atan2((-y - cy) / ry, (-x - cx) / rx) - first
    if sweep and span < 0:
        span += 2 * math.pi
    if not sweep and span > 0:
        span -= 2 * math.pi
    count = max(2, math.ceil(abs(span) / 0.1))
    mx, my = (start[0] + end[0]) / 2, (start[1] + end[1]) / 2
    points = []
    for i in range(1, count + 1):
        px, py = cx + rx * math.cos(first + span * i / count), cy + ry * math.sin(first + span * i / count)
        points.append((steady(cos * px - sin * py + mx), steady(sin * px + cos * py + my)))
    return points


def flatten(path):
    """Polylines of an SVG path."""
    if TOKEN.sub("", path).strip(" ,\t\r\n"):
        raise ValueError(f"unsupported path {path}")
    tokens, lines, at, control, command = TOKEN.findall(path), [], (0.0, 0.0), None, ""
    i = 0
    while i < len(tokens):
        if tokens[i].isalpha():
            command, i = tokens[i], i + 1
            if command in "Zz":
                lines[-1].append(lines[-1][0])
                at = lines[-1][0]
                continue
        kind = command.upper()
        if kind not in ARITY:
            raise ValueError(f"unsupported path command {command}")
        # An arc can write its two flags with no space after them, as in "a2 2 0 012 2".
        for flag in (i + 3, i + 4) if kind == "A" else ():
            token = "".join(tokens[flag:flag + 1])
            if token[:1] not in ("0", "1"):
                raise ValueError(f"unsupported arc flag in {path}")
            tokens[flag:flag + 1] = [part for part in (token[0], token[1:]) if part]
        values, i = [float(token) for token in tokens[i:i + ARITY[kind]]], i + ARITY[kind]
        if len(values) < ARITY[kind]:
            raise ValueError(f"incomplete path {path}")
        ox, oy = at if command.islower() else (0.0, 0.0)
        if kind == "H":
            end = (values[0] + ox, at[1])
        elif kind == "V":
            end = (at[0], values[0] + oy)
        else:
            end = (values[-2] + ox, values[-1] + oy)
        if kind == "M":
            lines.append([end])
            command = "l" if command == "m" else "L"
        elif kind == "A":
            lines[-1] += arc(at, *values[:5], end)
        elif kind in "CSQ":
            pairs = [(values[k] + ox, values[k + 1] + oy) for k in range(0, len(values), 2)]
            if kind == "S":
                pairs.insert(0, (2 * at[0] - control[0], 2 * at[1] - control[1]) if control else at)
            elif kind == "Q":
                pairs = [tuple((side[n] + 2 * pairs[0][n]) / 3 for n in (0, 1)) for side in (at, end)]
            for k in range(1, 17):
                t, u = k / 16, 1 - k / 16
                lines[-1].append(tuple(
                    u ** 3 * at[n] + 3 * u * u * t * pairs[0][n] + 3 * u * t * t * pairs[1][n] + t ** 3 * end[n]
                    for n in (0, 1)))
        else:
            lines[-1].append(end)
        control = pairs[1] if kind in "CS" else None
        at = end
    return lines


def elements(svg):
    """(polylines, stroke width, solid) of each path, line, polyline, circle, and rectangle."""
    # The input is a pinned Lucide file or a drawing of this repository; expat loads no external entities.
    root = ET.fromstring(svg)
    if root.get("viewBox", "0 0 24 24") != "0 0 24 24":
        raise ValueError("the box is not 0 0 24 24")
    found = []
    for node in root.iter():
        tag = node.tag.rsplit("}", 1)[-1]
        plain = node.get("fill", "none") in ("none", "currentColor") and node.get("stroke", "") in ("", "currentColor")
        if not plain or node.get("transform") or node.get("style") or (tag == "g" and node.attrib):
            raise ValueError(f"unsupported attribute of {tag}")
        if tag == "circle":
            x, y, r = (float(node.get(key)) for key in ("cx", "cy", "r"))
            path = f"M{x - r} {y}A{r} {r} 0 1 1 {x + r} {y}A{r} {r} 0 1 1 {x - r} {y}Z"
        elif tag == "rect":
            x, y, w, h, r = (float(node.get(key, 0)) for key in ("x", "y", "width", "height", "rx"))
            if float(node.get("ry", r)) != r:
                raise ValueError("unsupported corner of rect")
            path = (f"M{x + r} {y}H{x + w - r}A{r} {r} 0 0 1 {x + w} {y + r}V{y + h - r}A{r} {r} 0 0 1 {x + w - r} {y + h}"
                    f"H{x + r}A{r} {r} 0 0 1 {x} {y + h - r}V{y + r}A{r} {r} 0 0 1 {x + r} {y}Z")
        elif tag == "line":
            path = "M{} {}L{} {}".format(*(float(node.get(key, 0)) for key in ("x1", "y1", "x2", "y2")))
        elif tag == "polyline":
            path = "M" + node.get("points", "")
        elif tag == "path":
            path = node.get("d", "")
        elif tag in ("svg", "g", "title"):
            continue
        else:
            raise ValueError(f"unsupported element {tag}")
        width = float(node.get("stroke-width", root.get("stroke-width", 2)))
        found.append((flatten(path), width, node.get("fill") == "currentColor"))
    if not found:
        raise ValueError("no path")
    return found


def cells(points, reach):
    """Grid indexes and positions in the box of the points, grown by the reach."""
    ranges = []
    for axis in (0, 1):
        low = min(point[axis] for point in points) - reach + MARGIN
        high = max(point[axis] for point in points) + reach + MARGIN
        ranges.append(range(max(0, math.floor(low / STEP)), min(SIDE - 1, math.ceil(high / STEP)) + 1))
    for row in ranges[1]:
        for column in ranges[0]:
            yield row * SIDE + column, column * STEP - MARGIN, row * STEP - MARGIN


def light(ex, ey):
    """The direction of the light for one segment. A straight line almost parallel to the light would show no strip."""
    off = steady((math.atan2(LIGHT_FROM[1], LIGHT_FROM[0]) - math.atan2(ey, ex) + math.pi / 2) % math.pi - math.pi / 2)
    if math.hypot(ex, ey) < STRAIGHT or abs(off) >= LEAST_TURN:
        return LIGHT_FROM
    turn = math.copysign(LEAST_TURN, off) - off
    return (steady(LIGHT_FROM[0] * math.cos(turn) - LIGHT_FROM[1] * math.sin(turn)),
            steady(LIGHT_FROM[0] * math.sin(turn) + LIGHT_FROM[1] * math.cos(turn)))


def fields(drawing, thread):
    """Signed distance to the edge of the drawing, and to the edge of the strip of light; inside is positive."""
    body, near = [-9.0] * (SIDE * SIDE), {}
    radius = THREAD_WIDTH / 2
    for lines, width, solid in drawing:
        half = radius if thread else width / 2
        reach = 1.8 if thread else half + 0.2
        own = {}
        for line in lines:
            # On a dot or a short dash the strip of light looks like dust.
            lit = max(max(axis) - min(axis) for axis in zip(*line, strict=True)) >= SHORT
            for a, b in itertools.pairwise(line) if len(line) > 1 else [(line[0], line[0])]:
                ex, ey = b[0] - a[0], b[1] - a[1]
                length = ex * ex + ey * ey
                lx, ly = light(ex, ey)
                for cell, x, y in cells((a, b), reach):
                    t = min(1, max(0, ((x - a[0]) * ex + (y - a[1]) * ey) / length)) if length else 0
                    vx, vy = x - a[0] - ex * t, y - a[1] - ey * t
                    distance = math.hypot(vx, vy)
                    if cell not in own or distance < own[cell][0]:
                        own[cell] = (distance, vx, vy, vx * lx + vy * ly, lit)
        filled = set()
        if solid:
            edges = [edge for line in lines for edge in itertools.pairwise(line + line[:1])]
            for cell, x, y in cells([point for line in lines for point in line], 0):
                crossings = sum(
                    (a[1] > y) != (b[1] > y) and x < (b[0] - a[0]) * (y - a[1]) / (b[1] - a[1]) + a[0]
                    for a, b in edges)
                if crossings % 2:
                    filled.add(cell)
        for cell in own.keys() | filled:
            hit = own.get(cell, (reach, 0, 0, 0, True))
            value = half + hit[0] if cell in filled else half - hit[0]
            if value > body[cell]:
                body[cell] = value
                near[cell] = hit
    if not thread:
        return body, None
    strip = [-9.0] * (SIDE * SIDE)
    for cell, (distance, vx, vy, toward, lit) in near.items():
        rho = distance / radius
        if rho >= 1 or not lit:
            continue
        value = min(STRIP_HALF - abs(toward / radius + STRIP_CENTER), RIM - rho)
        if rho > 0.42:
            # A neighbor line shows in the rim and takes the light away.
            look = (radius * 0.9 + 3.2 * rho * rho) / distance
            column = round((cell % SIDE) + vx * look / STEP)
            row = round((cell // SIDE) + vy * look / STEP)
            if 0 <= column < SIDE and 0 <= row < SIDE:
                value = min(value, near.get(row * SIDE + column, (9,))[0] / radius - 1.1)
        strip[cell] = value
    return body, strip


def outline(field):
    """Closed loops where the field is zero, with a hole in the opposite direction to its outer loop."""
    following, places = {}, {}
    for row in range(SIDE - 1):
        base = row * SIDE
        for column in range(SIDE - 1):
            corners = (base + column, base + column + 1, base + SIDE + column + 1, base + SIDE + column)
            values = [field[corner] for corner in corners]
            inside = [value > 0 for value in values]
            if all(inside) or not any(inside):
                continue
            crossed = []
            for k in range(4):
                n = (k + 1) % 4
                if inside[k] == inside[n]:
                    continue
                low, high = sorted((corners[k], corners[n]))
                t = field[low] / (field[low] - field[high])
                x, y = low % SIDE, low // SIDE
                x, y = (x + t, y) if high == low + 1 else (x, y + t)
                places[low, high] = (x * STEP - MARGIN, y * STEP - MARGIN)
                crossed.append(((low, high), inside[k]))
            for k, (edge, leaves) in enumerate(crossed):
                if leaves:
                    following[edge] = crossed[(k + 1) % len(crossed)][0]
    loops = []
    while following:
        edge, loop = next(iter(following)), []
        while edge in following:
            loop.append(places[edge])
            edge = following.pop(edge)
        loops.append(loop)
    return [loop for loop in map(simplified, loops) if len(loop) > 2 and abs(area(loop)) > 0.02]


def area(loop):
    return sum(a[0] * b[1] - b[0] * a[1] for a, b in itertools.pairwise(loop + loop[:1])) / 2


def simplified(loop):
    """The loop without the points that are nearer than the tolerance to the line between their neighbors."""
    far = max(range(len(loop)), key=lambda i: math.dist(loop[0], loop[i]))
    ring, keep, stack = loop + loop[:1], {0, far}, [(0, far), (far, len(loop))]
    while stack:
        first, last = stack.pop()
        a, b = ring[first], ring[last]
        length = math.dist(a, b) or 1
        gaps = [
            abs((b[0] - a[0]) * (a[1] - p[1]) - (a[0] - p[0]) * (b[1] - a[1])) / length for p in ring[first + 1:last]
        ]
        if gaps and max(gaps) > TOLERANCE:
            middle = first + 1 + gaps.index(max(gaps))
            keep.add(middle)
            stack += [(first, middle), (middle, last)]
    return [loop[i] for i in sorted(keep)]


def path_data(loops):
    return " ".join(
        "M" + " L".join(f"{x * SCALE:.2f} {(y - 12) * SCALE - CAP_HEIGHT / 2:.2f}" for x, y in loop) + " Z"
        for loop in loops)


def layers(svg, thread):
    """(layer name, path data) from back to front."""
    if not thread:
        body, _ = fields(elements(svg), thread)
        return [("primary", path_data(outline(body)))]
    body, strip = thread_outlines(svg)
    return [("primary", path_data(body)), ("secondary", path_data(strip))]


def thread_outlines(svg):
    """The loops of the body of the glass thread, and the loops of its strip of light."""
    body, strip = fields(elements(svg), True)
    # The strip overlaps the edge of the body, so that one ink shows no seam. The hole in the body sets its width.
    dark = [min(b, -s) for b, s in zip(body, strip, strict=True)]
    light = [min(b, s + 0.16) if s > -9 else -9.0 for b, s in zip(body, strip, strict=True)]
    return outline(dark), outline(light)


def template(svg, name, thread=False):
    guides = "\n".join(
        f'  <line id="{key}" style="{LINE}" x1="263" x2="3036" y1="{y}" y2="{y}"/>' for key, y in GUIDES.items()
    )
    margins = "\n".join(
        f'  <line id="{side}-margin-{variant}" style="{LINE}" x1="{x}" x2="{x}" y1="600.785" y2="720.121"/>'
        for variant, left in VARIANTS.items()
        for side, x in (("left", left), ("right", round(left + WIDTH, 3)))
    )
    shapes = "\n".join(
        f'   <path class="monochrome-{i} multicolor-{i}:tintColor hierarchical-{i}:{layer}" d="{data}"/>'
        for i, (layer, data) in enumerate(layers(svg, thread)))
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
  <text id="descriptive-name" style="{TEXT}" transform="matrix(1 0 0 1 3036 1969)">{name}</text>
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
    arguments = [argument for argument in sys.argv[1:] if argument != "--thread"]
    if len(arguments) != 2:
        sys.exit("Usage: tools/lucide_symbol.py [--thread] icon.svg name")
    with open(arguments[0], encoding="utf-8") as source:
        sys.stdout.write(template(source.read(), arguments[1], thread="--thread" in sys.argv))
