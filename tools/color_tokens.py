#!/usr/bin/env python3
"""Write, check, and gate the Veyrandi color tokens.

The token source (docs/design/color-tokens.json) stores every value. This tool only distributes it:
  --write --target FILE|colorsets   replace the marked regions of a page, or write the shell tint color sets of every
                                    palette (ShellTint/ShellTintInk for the default, Shell<Name>Tint/Ink for the others),
                                    plus the canonical ShellSecondaryLabel system role
                                    and the Overview category and status sets (OVERVIEW_COLORSET_SOURCES)
  --check [--target ...]            report each drifted file and token (default: every registered target)
  --gate                            check the contrast floors and the category separation of the stored values
Exit codes: 0 success, 1 drift or gate failure, 2 invalid input.

Page markers:
  /* color-tokens:begin css scope=".app" [ic-class] [ink-lead="SEL{pal} .lead|..."] [ink-lead-keep="SEL|..."] */ ... /* color-tokens:end css */
  ic-class also writes the IC values under SCOPE.ic (the design index board). ink-lead writes the dark values for a
  dark sheet in the light appearance (the Ink lead, the ink card, dark system surfaces); {pal} is replaced by
  [data-pal=ID] in the palette rules. ink-lead-keep makes every such token inherit inside light content of a dark sheet.
  /* color-tokens:begin js */ ... /* color-tokens:end js */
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
COLORSETS = ROOT / 'Sources/VeyrandiUI/Resources/Colors.xcassets'
TARGETS = [ROOT / 'docs/design/index.html'] + [ROOT / f'docs/design/mockups/{n}.html' for n in (
    'root-screens', 'upcoming-calendar', 'widgets', 'card-use-cases', 'difference-card', 'motion-effects')]
MODES = ('light', 'dark', 'icl', 'icd')
BASE = {'light': 'light', 'dark': 'dark', 'icl': 'light', 'icd': 'dark'}  # appearance of each mode
IC_OF = {'icl': 'light', 'icd': 'dark'}
REQUIRED = ('modes', 'defaultPalette', 'palettes', 'status', 'categories', 'onIdentity', 'system',
            'trackAlpha', 'tileMix', 'surfaces', 'floors')
COVER_COLORSET_ROLES = ('Deep', 'Mid', 'Pale')
COLORSET_ROLES = {'Tint': 'tint', 'TintInk': 'onTint', 'ChartInk': 'ink', 'ChartNeutral': 'neutral'}
OVERVIEW_COLORSET_SOURCES = {
    **{'OverviewCategory' + role.title(): ('categories', role) for role in (
        'housing', 'eating', 'fees', 'groceries', 'transport', 'travel', 'subs', 'health', 'uncat')},
    'OverviewPositive': ('status', 'pos'),
    'OverviewNegative': ('status', 'neg'),
    'OverviewWarning': ('status', 'warn'),
}
SHELL_SET = re.compile(r'^(?:Shell(?:[A-Za-z]*(?:Tint(?:Ink)?|ChartInk|ChartNeutral|Cover(?:Deep|Mid|Pale))|SecondaryLabel)|' + '|'.join((*OVERVIEW_COLORSET_SOURCES, 'OverviewOnIdentity')) + r')\.colorset$')
CSS = re.compile(r'(/\* color-tokens:begin css (?P<args>[^*]*)\*/\n)(?P<body>.*?)(/\* color-tokens:end css \*/)', re.S)
JS = re.compile(r'(/\* color-tokens:begin js \*/\n)(?P<body>.*?)(/\* color-tokens:end js \*/)', re.S)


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
    return '#%02X%02X%02X' % tuple(round((alpha * f + (1 - alpha) * b) * 255) for f, b in zip(rgb(fg), rgb(bg)))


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
        v = [max(0.0, min(1.0, sum(m * x for m, x in zip(row, v)))) for row in CVD[kind]]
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
        raise InputError(f'{path}: token source not found')
    except json.JSONDecodeError as error:
        raise InputError(f'{path}: invalid JSON ({error})')
    missing = [k for k in REQUIRED if k not in data]
    if missing:
        raise InputError(f'{path}: missing required keys: {", ".join(missing)}')
    if data['defaultPalette'] not in data['palettes']:
        raise InputError(f'{path}: defaultPalette {data["defaultPalette"]!r} is not a palette')
    return data


def by_mode(table, m):
    """A system value for a mode: the IC entry when the source has one, else the value of the appearance."""
    return table[m] if m in table else table[BASE[m]]


def alpha_color(base, alpha):
    r, g, b = (round(c * 255) for c in rgb(base))
    return f'rgba({r},{g},{b},{alpha:g})'.replace(',0.', ',.')


# ---------- CSS and JS rendering ----------
def mode_values(d, m):
    """The page tokens of one mode, without the palette."""
    s, base = d['system'], BASE[m]
    out = {'--bg': s['bg'][base], '--label': s['label'][base],
           '--label2': alpha_color(s['labelBase'][base], s['label2Alpha'][m]),
           '--label3': alpha_color(s['labelBase'][base], s['label3Alpha'][base]),
           '--cap': alpha_color(s['labelBase'][base], s['capAlpha'][m]),
           '--sep': alpha_color(*s['sep'][base]), '--fill': alpha_color(*by_mode(s['fill'], m)),
           '--fill2': alpha_color(*by_mode(s['fill2'], m)),
           '--seg-thumb': alpha_color(*by_mode(s['segThumb'], m)), '--seg-on': by_mode(s['segOn'], m)}
    out.update({f'--{k}': v[m] for k, v in d['status'].items()})
    out.update({f'--c-{k}': v[m] for k, v in d['categories'].items()})
    out['--on-identity'] = d['onIdentity'][m]
    out['--tile-mix'] = f"{round(d['tileMix'][base] * 100)}%"
    return out


def palette_values(d, p, m):
    pal = d['palettes'][p]
    ink = pal['ink'][m]
    return {'--tint': pal['tint'][m], '--on-tint': pal['onTint'][m], '--ink': ink, '--neutral': pal['neutral'][m],
            '--track': alpha_color(ink, d['trackAlpha'][m]), '--cv-deep': pal['cover']['deep'],
            '--cv-mid': pal['cover']['mid'], '--cv-pale': pal['cover']['pale']}


def selector(scope, suffix='', pal=None):
    tail = suffix + (f'[data-pal={pal}]' if pal else '')
    return ','.join(s.strip() + tail for s in scope.split(','))


def rule(sel, values):
    return sel + '{' + ';'.join(f'{k}:{v}' for k, v in values.items()) + '}'


def render_css(d, args):
    scope_match = re.search(r'scope="([^"]+)"', args)
    if not scope_match:
        raise InputError('color-tokens:begin css needs scope="..."')
    scope, ic_class = scope_match.group(1), 'ic-class' in args.split()
    lead_match = re.search(r'ink-lead="([^"]+)"', args)
    lead_templates = lead_match.group(1).split('|') if lead_match else []
    keep_match = re.search(r'ink-lead-keep="([^"]+)"', args)

    def block(m, cls):
        dark = '.dark' if BASE[m] == 'dark' else ''
        lines = [rule(selector(scope, cls + dark), mode_values(d, m))]
        lines += [rule(selector(scope, cls + dark, p), palette_values(d, p, m)) for p in d['palettes']]
        return lines

    def ink_lead(m):
        """The Ink lead is a dark sheet in the light appearance: its content takes the dark-mode values."""
        if not lead_templates:
            return []
        values = {k: v for k, v in mode_values(d, m).items() if k != '--bg'}
        lines = [rule(','.join(t.replace('{pal}', '') for t in lead_templates), values)]
        lines += [rule(','.join(t.replace('{pal}', f'[data-pal={p}]') for t in lead_templates), palette_values(d, p, m))
                  for p in d['palettes']]
        return lines

    lines = block('light', '') + block('dark', '') + ink_lead('dark')
    lines += ['@media (prefers-contrast: more){'] + block('icl', '') + block('icd', '') + ink_lead('icd') + ['}']
    if keep_match:
        # Light content inside a dark lead keeps the page values: every token that ink-lead sets inherits.
        names = [k for k in mode_values(d, 'light') if k != '--bg'] + list(palette_values(d, next(iter(d['palettes'])), 'light'))
        lines.append(rule(','.join(keep_match.group(1).split('|')), {k: 'inherit' for k in names}))
    if ic_class:
        lines += block('icl', '.ic') + block('icd', '.ic')
    return '\n'.join(lines) + '\n'


def render_js(d):
    data = {k: d[k] for k in ('modes', 'defaultPalette', 'palettes', 'status', 'categories', 'onIdentity')}
    return 'const COLOR_TOKENS = ' + json.dumps(data, separators=(',', ':')) + ';\n'


def render_page(d, text, path):
    if not CSS.search(text) and not JS.search(text):
        raise InputError(f'{path}: no /* color-tokens:begin css|js */ markers')
    text = CSS.sub(lambda m: m.group(1) + render_css(d, m.group('args')) + m.group(4), text)
    return JS.sub(lambda m: m.group(1) + render_js(d) + m.group(3), text)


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
    return files


def stale_colorsets(d, directory):
    wanted = {path.parent.name for path in colorset_files(d, directory)}
    folder = Path(directory)
    return sorted(p for p in folder.glob('*.colorset') if SHELL_SET.match(p.name) and p.name not in wanted) if folder.exists() else []


# ---------- drift ----------
def declarations(css):
    """Map (at-rule context, selector, token) to its value; nested rules keep their @media context."""
    css = re.sub(r'/\*.*?\*/', '', css, flags=re.S)
    out, stack = {}, []
    for match in re.finditer(r'([^{}]*)\{|([^{}]*)\}', css):
        if match.group(1) is not None:
            stack.append(match.group(1).strip())
            continue
        body = match.group(2)
        if stack:
            sel = stack.pop()
            context = ' '.join(x for x in stack if x.startswith('@'))
            for k, v in re.findall(r'(--[\w-]+)\s*:\s*([^;}]+)', body):
                out[(context, sel, k)] = v.strip()
    return out


def page_drift(d, path):
    text = Path(path).read_text()
    expected = render_page(d, text, path)
    if expected == text:
        return []
    have, want = declarations(text), declarations(expected)
    tokens = sorted({key[2] for key in have.keys() ^ want.keys()} |
                    {key[2] for key in have.keys() & want.keys() if have[key] != want[key]})
    return [f'{path}: drifted tokens: {", ".join(tokens) if tokens else "marked region formatting or JS data"}']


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
            for s in surfaces(m):
                check(f'{p} --ink', pal['ink'][m], s, graphic(m), m)
                check(f'{p} --neutral', pal['neutral'][m], s, graphic(m), m)
            check(f'{p} --on-tint', pal['onTint'][m], pal['tint'][m], text(m), m)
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
        for p, pal in d['palettes'].items():
            check(f'{p} cover text on --cv-deep', '#FFFFFF', pal['cover']['deep'], floors['text'][1], m)

        hued = {k: v[m] for k, v in d['categories'].items() if chroma_hue(v[m])[0] > floors['achromaticChroma']}
        for k, c in hued.items():
            for s, v in d['status'].items():
                dist = math.dist(oklab(c), oklab(v[m]))
                if dist < floors['statusSeparation']:
                    fails.append(f'--c-{k} [{m}] is {dist:.3f} from --{s} < {floors["statusSeparation"]:g} (OKLab)')
            for p, pal in d['palettes'].items():
                if chroma_hue(pal['tint'][m])[0] <= floors['achromaticChroma']:
                    continue
                dist = math.dist(oklab(c), oklab(pal['tint'][m]))
                if dist < floors['tintSeparation']:
                    fails.append(f'--c-{k} [{m}] is {dist:.3f} from the {p} tint < {floors["tintSeparation"]:g} (OKLab)')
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
    parser.add_argument('--target', action='append', help='a page path or "colorsets"; repeatable')
    parser.add_argument('--write', action='store_true')
    parser.add_argument('--check', action='store_true')
    parser.add_argument('--gate', action='store_true')
    args = parser.parse_args(argv)
    if not (args.write or args.check or args.gate):
        parser.error('choose --write, --check, or --gate')
    try:
        data = load(args.source)
        problems = []
        if args.write:
            if not args.target:
                raise InputError('--write needs --target')
            for target in args.target:
                if target == 'colorsets':
                    for stale in stale_colorsets(data, args.colorsets_dir):
                        for item in stale.iterdir():
                            item.unlink()
                        stale.rmdir()
                    for path, content in colorset_files(data, args.colorsets_dir).items():
                        path.parent.mkdir(parents=True, exist_ok=True)
                        path.write_text(content)
                else:
                    path = Path(target)
                    if not path.exists():
                        raise InputError(f'{path}: target not found')
                    path.write_text(render_page(data, path.read_text(), path))
        if args.check:
            for target in args.target or [*TARGETS, 'colorsets']:
                if target == 'colorsets':
                    problems += colorset_drift(data, args.colorsets_dir)
                else:
                    path = Path(target)
                    if not path.exists():
                        raise InputError(f'{path}: target not found')
                    problems += page_drift(data, path)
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
