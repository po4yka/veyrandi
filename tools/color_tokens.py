#!/usr/bin/env python3
"""Write, check, and gate the Veyrandi color tokens.

The token source (docs/design/color-tokens.json) stores every value. This tool only distributes it:
  --write --target colorsets   write the shell tint color sets of every palette (ShellTint/ShellTintInk for the
                               default, Shell<Name>Tint/Ink for the others), plus the canonical ShellSecondaryLabel
                               system role and the Overview category, status, and scene sets (OVERVIEW_COLORSET_SOURCES)
  --check                      report each drifted color set
  --gate                       check the contrast floors and the category separation of the stored values
Exit codes: 0 success, 1 drift or gate failure, 2 invalid input.
"""
import argparse
import itertools
import json
import math
import re
import sys
from functools import lru_cache
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / 'docs/design/color-tokens.json'
COLORSETS = ROOT / 'Sources/VeyrandiPresentation/Resources/Colors.xcassets'
MODES = ('light', 'dark', 'icl', 'icd')
BASE = {'light': 'light', 'dark': 'dark', 'icl': 'light', 'icd': 'dark'}  # appearance of each mode
IC_OF = {'icl': 'light', 'icd': 'dark'}
REQUIRED = ('modes', 'defaultPalette', 'palettes', 'scene', 'status', 'categories', 'onIdentity', 'system',
            'trackAlpha', 'tileMix', 'chipLight', 'veilAlpha', 'surfaces', 'floors')
COVER_COLORSET_ROLES = ('Deep', 'Mid', 'Pale')
COLORSET_ROLES = {'Tint': 'tint', 'TintInk': 'onTint', 'Mark': 'mark', 'Solid': 'solid', 'ChartInk': 'ink', 'ChartNeutral': 'neutral'}
OVERVIEW_COLORSET_SOURCES = {
    **{'OverviewCategory' + role.title(): ('categories', role) for role in (
        'housing', 'eating', 'fees', 'groceries', 'transport', 'travel', 'subs', 'health', 'uncat')},
    'OverviewPositive': ('status', 'pos'),
    'OverviewNegative': ('status', 'neg'),
    'OverviewWarning': ('status', 'warn'),
    **{'Scene' + role.title(): ('scene', role) for role in ('roof', 'leaf', 'accent')},
    # The Lumen foundation of docs/design/overview-visual-foundation.md.
    **{'Lumen' + role[0].upper() + role[1:]: ('lumen', role) for role in (
        'page', 'card', 'surplusA', 'surplusB', 'surplusC', 'neutralC', 'lifeA', 'lifeB', 'lifeC',
        'deficitA', 'deficitB', 'deficitC',
        'arcSurplusA', 'arcSurplusB', 'arcDeficitA', 'arcDeficitB')},
}
SHELL_SET = re.compile(r'^(?:Shell(?:[A-Za-z]*(?:Tint(?:Ink)?|Mark|Solid|ChartInk|ChartNeutral|Cover(?:Deep|Mid|Pale))|SecondaryLabel)|' + '|'.join((*OVERVIEW_COLORSET_SOURCES, 'OverviewOnIdentity', 'LumenVeil')) + r')\.colorset$')


class InputError(Exception):
    pass


# ---------- color math (WCAG 2.2 contrast, OKLab, Machado 2009 CVD) ----------
def _lin(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def rgb(h):
    h = h.lstrip('#')
    return [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]


def over(fg, bg, alpha):
    """fg at alpha over an opaque bg, in sRGB as CSS composites it."""
    return '#%02X%02X%02X' % tuple(round((alpha * f + (1 - alpha) * b) * 255) for f, b in zip(rgb(fg), rgb(bg), strict=True))


def contrast(a, b):
    ya, yb = (0.2126 * r + 0.7152 * g + 0.0722 * bl for r, g, bl in (map(_lin, rgb(a)), map(_lin, rgb(b))))
    hi, lo = max(ya, yb), min(ya, yb)
    return (hi + 0.05) / (lo + 0.05)


CVD = {
    'protanopia': ((0.152286, 1.052583, -0.204868), (0.114503, 0.786281, 0.099216), (-0.003882, -0.048116, 1.051998)),
    'deuteranopia': ((0.367322, 0.860646, -0.227968), (0.280085, 0.672501, 0.047413), (-0.011820, 0.042940, 0.968881)),
    'tritanopia': ((1.255528, -0.076749, -0.178779), (-0.078411, 0.930809, 0.147602), (0.004733, 0.691367, 0.303900)),
}


@lru_cache(maxsize=None)
def oklab(h, kind=None):
    v = [_lin(c) for c in rgb(h)]
    if kind:
        v = [max(0.0, min(1.0, sum(m * x for m, x in zip(row, v, strict=True)))) for row in CVD[kind]]
    r, g, b = v
    l = (0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b) ** (1 / 3)
    m = (0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b) ** (1 / 3)
    s = (0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b) ** (1 / 3)
    return (0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s,
            1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
            0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s)


def chroma_hue(h):
    _, a, b = oklab(h)
    return math.hypot(a, b), math.degrees(math.atan2(b, a)) % 360


def hue_gap(a, b):
    d = abs(chroma_hue(a)[1] - chroma_hue(b)[1]) % 360
    return min(d, 360 - d)


def worst_cvd(a, b):
    """The smallest OKLab distance over normal vision and the three simulated deficiencies."""
    return min((math.dist(oklab(a, k), oklab(b, k)), k or 'normal vision') for k in (None, *CVD))


# ---------- source ----------
def load(path):
    try:
        data = json.loads(Path(path).read_text())
    except FileNotFoundError:
        raise InputError(f'{path}: token source not found') from None
    except json.JSONDecodeError as error:
        raise InputError(f'{path}: invalid JSON ({error})') from error
    missing = [k for k in REQUIRED if k not in data]
    if missing:
        raise InputError(f'{path}: missing required keys: {", ".join(missing)}')
    if data['defaultPalette'] not in data['palettes']:
        raise InputError(f'{path}: defaultPalette {data["defaultPalette"]!r} is not a palette')
    return data


def by_mode(table, m):
    """A system value for a mode: the IC entry when the source has one, else the value of the appearance."""
    return table[m] if m in table else table[BASE[m]]


# ---------- color sets ----------
def colorset(values, alphas=None):
    def entry(mode, appearances):
        hex_value = values[mode]
        r, g, b = (hex_value[i:i + 2] for i in (1, 3, 5))
        item = {'color': {'color-space': 'srgb', 'components': {
            'alpha': f'{alphas[mode]:.3f}' if alphas else '1.000',
            'blue': f'0x{b}', 'green': f'0x{g}', 'red': f'0x{r}'}}, 'idiom': 'universal'}
        return ({'appearances': appearances} | item) if appearances else item
    lum = {'appearance': 'luminosity', 'value': 'dark'}
    high = {'appearance': 'contrast', 'value': 'high'}
    colors = [entry('light', []), entry('dark', [lum]),
              entry('icl', [high]), entry('icd', [lum, high])]
    return json.dumps({'colors': colors, 'info': {'author': 'xcode', 'version': 1}}, indent=2, separators=(',', ' : ')) + '\n'


def colorset_name(d, palette, suffix):
    """The default palette keeps the plain shell names; another palette adds its name: ShellSageTint."""
    return 'Shell' + ('' if palette == d['defaultPalette'] else d['palettes'][palette]['name']) + suffix


def colorset_files(d, directory):
    files = {Path(directory) / f'{colorset_name(d, p, suffix)}.colorset/Contents.json': colorset(pal[role])
             for p, pal in d['palettes'].items() for suffix, role in COLORSET_ROLES.items()}
    for ident, palette in d['palettes'].items():
        for suffix in COVER_COLORSET_ROLES:
            name = colorset_name(d, ident, 'Cover' + suffix)
            files[Path(directory) / f'{name}.colorset/Contents.json'] = colorset(
                {mode: palette['cover'][suffix.lower()] for mode in MODES})
    files[Path(directory) / 'ShellSecondaryLabel.colorset/Contents.json'] = colorset(
        {mode: d['system']['labelBase'][BASE[mode]] for mode in MODES}, d['system']['label2Alpha'])
    for name, (section, role) in OVERVIEW_COLORSET_SOURCES.items():
        files[Path(directory) / f'{name}.colorset/Contents.json'] = colorset(d[section][role])
    files[Path(directory) / 'OverviewOnIdentity.colorset/Contents.json'] = colorset(d['onIdentity'])
    # The veil of DESIGN.md section 9: the card color at a part of its opacity; opaque with Increase Contrast.
    files[Path(directory) / 'LumenVeil.colorset/Contents.json'] = colorset(d['lumen']['card'], d['veilAlpha'])
    return files


def stale_colorsets(d, directory):
    wanted = {path.parent.name for path in colorset_files(d, directory)}
    folder = Path(directory)
    return sorted(p for p in folder.glob('*.colorset') if SHELL_SET.match(p.name) and p.name not in wanted) if folder.exists() else []


# ---------- drift ----------
def colorset_drift(d, directory):
    out = [f'{p.name}: color set has no palette in the token source' for p in stale_colorsets(d, directory)]
    for path, content in colorset_files(d, directory).items():
        if not path.exists() or path.read_text() != content:
            out.append(f'{path.parent.name}: color set differs from the token source')
    return out


# ---------- gate ----------
def gate(d):
    fails = []
    floors = d['floors']
    text = lambda m: floors['text'][1 if m in IC_OF else 0]
    graphic = lambda m: floors['graphic'][1 if m in IC_OF else 0]
    surfaces = lambda m: by_mode(d['surfaces'], m)
    sysd = d['system']

    def fills(m):
        # A surface in noFill (the Increase Contrast dark sheet row) carries no fill: a capsule there drops its fill (D11.2).
        return [over(by_mode(sysd[f], m)[0], s, by_mode(sysd[f], m)[1])
                for s in surfaces(m) if s not in d.get('noFill', []) for f in ('fill', 'fill2')]

    def check(name, fg, bg, floor, m):
        value = contrast(fg, bg)
        if value < floor - 1e-9:
            fails.append(f'{name} [{m}] {fg} on {bg}: {value:.2f} < {floor:g}')

    for m in MODES:
        base = BASE[m]
        # Every text token is gated on every fill of its mode, Increase Contrast included (R2S-09): the fill is darker
        # there, so the Increase Contrast tints and secondary label are tuned until they hold 7:1 on it.
        text_fills = fills(m)
        for ground in surfaces(m) + text_fills:
            for token, key in (('--label2', 'label2Alpha'), ('--cap', 'capAlpha')):
                check(token, over(sysd['labelBase'][base], ground, sysd[key][m]), ground, text(m), m)
        for ground in surfaces(m) + fills(m):
            check('--label', sysd['label'][base], ground, text(m), m)
        for p, pal in d['palettes'].items():
            for ground in surfaces(m) + text_fills:
                check(f'{p} --tint', pal['tint'][m], ground, text(m), m)
                check(f'{p} --mark', pal['mark'][m], ground, text(m), m)
            for s in surfaces(m):
                check(f'{p} --ink', pal['ink'][m], s, graphic(m), m)
                check(f'{p} --neutral', pal['neutral'][m], s, graphic(m), m)
            check(f'{p} --on-tint', pal['onTint'][m], pal['tint'][m], text(m), m)
            # The system draws a white knob, glyph, or Mac button label on this fill and gives no way to recolor it.
            check(f'{p} system white on --solid', '#FFFFFF', pal['solid'][m], floors['text'][0], m)
            if base == 'light':
                check(f'{p} system white label', '#FFFFFF', pal['tint'][m], floors['boldLabel'], m)
        for s in surfaces(m):
            if s in d.get('noFill', []):
                continue
            for f in ('fill', 'fill2'):  # the selected segment: the thumb sits on the segment track, which is a fill
                track = over(by_mode(sysd[f], m)[0], s, by_mode(sysd[f], m)[1])
                thumb = over(*by_mode(sysd['segThumb'], m)[:1], track, by_mode(sysd['segThumb'], m)[1])
                check(f'--seg-on on --seg-thumb over {f}', by_mode(sysd['segOn'], m), thumb, text(m), m)
        for k, v in d['status'].items():
            for s in surfaces(m):
                check(f'--{k}', v[m], s, text(m), m)
            for f in fills(m):
                check(f'--{k} glyph on fill', v[m], f, graphic(m), m)
            # The capsule of a destructive text action has this label; Increase Contrast draws it with no fill.
            for s in surfaces(m) if k == 'neg' and m == base else []:
                fill, alpha = by_mode(sysd['fill'], m)
                check('--neg label on fill', v[m], over(fill, s, alpha), text(m), m)
        for k, v in d['categories'].items():
            c = v[m]
            for s in surfaces(m):
                check(f'--c-{k}', c, s, graphic(m), m)
                check(f'--c-{k} on tile', c, over(c, s, d['tileMix'][base]), graphic(m), m)
                for p, pal in d['palettes'].items():
                    check(f'--c-{k} on {p} track', c, over(pal['ink'][m], s, d['trackAlpha'][m]), graphic(m), m)
                if m in IC_OF and contrast(c, s) < contrast(v[IC_OF[m]], s) - 1e-9:
                    fails.append(f'--c-{k} [{m}] on {s}: {contrast(c, s):.2f} is lower than its normal value '
                                 f'{contrast(v[IC_OF[m]], s):.2f}')
            check(f'--on-identity on --c-{k}', d['onIdentity'][m], c, graphic(m), m)
            if chroma_hue(c)[0] > floors['achromaticChroma']:
                # The chip of a summary sentence: the name is on the light of its category (DESIGN.md section 4, Chip).
                # The flat chip mixes the dark value in both appearances.
                chip, lit = d['chipLight'], v['icd' if m in IC_OF else 'dark']
                for s in surfaces(m) + [d['lumen'][role][m] for role in ('page', 'card')]:
                    flat = over(lit, s, chip['flat'][base])
                    check(f'--label on the flat chip of --c-{k}', sysd['label'][base], flat, text(m), m)
                if m == 'light' and contrast(v['dark'], '#000000') <= contrast(c, '#000000'):
                    fails.append(f'--c-{k} dark value {v["dark"]} is not lighter than its light value {c}: '
                                 'the chip light needs the lighter value')
        for p, pal in d['palettes'].items():
            check(f'{p} cover text on --cv-deep', '#FFFFFF', pal['cover']['deep'], floors['text'][1], m)

        hued = {k: v[m] for k, v in d['categories'].items() if chroma_hue(v[m])[0] > floors['achromaticChroma']}
        for k, c in hued.items():
            for s, v in d['status'].items():
                dist = math.dist(oklab(c), oklab(v[m]))
                if dist < floors['statusSeparation']:
                    fails.append(f'--c-{k} [{m}] is {dist:.3f} from --{s} < {floors["statusSeparation"]:g} (OKLab)')
            for (p, pal), role in itertools.product(d['palettes'].items(), ('tint', 'mark')):
                if chroma_hue(pal[role][m])[0] <= floors['achromaticChroma']:
                    continue
                dist = math.dist(oklab(c), oklab(pal[role][m]))
                if dist < floors['tintSeparation']:
                    fails.append(f'--c-{k} [{m}] is {dist:.3f} from the {p} {role} < {floors["tintSeparation"]:g} (OKLab)')
        for (k, v), (s, status) in itertools.product(d['scene'].items(), d['status'].items()):
            dist = math.dist(oklab(v[m]), oklab(status[m]))
            if dist < floors['statusSeparation']:
                fails.append(f'scene {k} [{m}] is {dist:.3f} from --{s} < {floors["statusSeparation"]:g} (OKLab)')
        for (a, ca), (b, cb) in itertools.combinations(hued.items(), 2):
            gap = hue_gap(ca, cb)
            if gap < floors['categoryHueGap']:
                fails.append(f'hue gap [{m}] {a} and {b}: {gap:.1f} < {floors["categoryHueGap"]:g} degrees')
        for a, b in itertools.combinations(d['categories'], 2):
            dist, kind = worst_cvd(d['categories'][a][m], d['categories'][b][m])
            if dist < floors['categoryCvd']:
                fails.append(f'color-blindness [{m}] {a} and {b}: {dist:.3f} < {floors["categoryCvd"]:g} ({kind})')
    return fails


# ---------- CLI ----------
def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument('--source', default=SOURCE)
    parser.add_argument('--colorsets-dir', default=COLORSETS)
    parser.add_argument('--target', action='append', help='"colorsets"; the only target')
    parser.add_argument('--write', action='store_true')
    parser.add_argument('--check', action='store_true')
    parser.add_argument('--gate', action='store_true')
    args = parser.parse_args(argv)
    if not (args.write or args.check or args.gate):
        parser.error('choose --write, --check, or --gate')
    try:
        data = load(args.source)
        problems = []
        for target in args.target or []:
            if target != 'colorsets':
                raise InputError(f'{target}: unknown target; the only target is colorsets')
        if args.write:
            if not args.target:
                raise InputError('--write needs --target')
            for stale in stale_colorsets(data, args.colorsets_dir):
                for item in stale.iterdir():
                    item.unlink()
                stale.rmdir()
            for path, content in colorset_files(data, args.colorsets_dir).items():
                path.parent.mkdir(parents=True, exist_ok=True)
                path.write_text(content)
        if args.check:
            problems += colorset_drift(data, args.colorsets_dir)
        if args.gate:
            problems += gate(data)
    except InputError as error:
        print(f'color_tokens: {error}', file=sys.stderr)
        return 2
    for line in problems:
        print(line)
    return 1 if problems else 0


if __name__ == '__main__':
    sys.exit(main())
