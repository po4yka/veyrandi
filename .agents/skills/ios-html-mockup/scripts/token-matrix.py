#!/usr/bin/env python3
"""Contrast and separation matrix for the color tokens of a Veyrandi HTML mockup or the design index.

The script reads the CSS custom properties declared on the app contexts of a mockup (`.app`) or on the
specimens of the design index (`.spec`, `.stage`): the plain context, `.dark`, `.ink:not(.dark)` (the Ink
lead), and `.ic` (Increase Contrast, design index only), each optionally with `[data-pal=...]`, and the same
contexts followed by ` .lead` (overrides inside the lead sheet). Rules inside
`@media (prefers-contrast: more)` are Increase Contrast values. Other nested selectors are component
overrides and do not count. It resolves the tokens for each column (light, dark, light with the Ink lead,
and light and dark with Increase Contrast) and palette. Then it prints:

1. Contrast ratios against the floors of the color token source (docs/design/color-tokens.json): text and
   graphics, with the Increase Contrast floors in the IC columns, and IC values that are lower than their
   normal value.
2. Category separation: OKLab distance from status colors and chromatic palette tints, the hue gap between
   categories, and the worst distance under simulated color-vision deficiency.
3. Flags: equal literal values in different roles and tokens that no source uses.

Usage:
  token-matrix.py <page.html> [--tokens color-tokens.json] [--gate] [--fail-only] [--src FILE ...]

Without --gate, every finding is an advisory warning and the exit code is 0. With --gate, contrast and
separation findings fail (exit 1); equal literals and unused tokens stay warnings. Exit 2: bad input.
Python 3 standard library only.
"""
import argparse
import itertools
import json
import math
import pathlib
import re
import sys

COLUMNS = (('light', 'paper', False), ('dark', 'paper', False), ('light', 'ink', False),
           ('light', 'paper', True), ('dark', 'paper', True))
TOKENS = pathlib.Path(__file__).resolve().parents[4] / 'docs/design/color-tokens.json'
ELEVATED = '#2C2C2E'  # dark elevated surface (sheet cells); checked in dark columns only

# ---------------------------------------------------------------------------------------------
# CSS reading
# ---------------------------------------------------------------------------------------------


def css_from(path):
    text = path.read_text(encoding='utf-8')
    if path.suffix in ('.html', '.htm'):
        blocks = re.findall(r'<style[^>]*>([\s\S]*?)</style>', text)
        if not blocks:
            raise ValueError(f'token-matrix: no <style> block in {path}')
        text = '\n'.join(blocks)
    return re.sub(r'/\*[\s\S]*?\*/', '', text)


def split_top(s, sep):
    """Split s at sep characters that are outside parentheses and brackets."""
    out, depth, cur = [], 0, ''
    for ch in s:
        if ch in '([':
            depth += 1
        elif ch in ')]':
            depth -= 1
        if ch == sep and depth == 0:
            out.append(cur)
            cur = ''
        else:
            cur += ch
    out.append(cur)
    return [x.strip() for x in out if x.strip()]


def css_rules(css, ic=False):
    """Style rules as (selector, body, ic). Rules inside @media (prefers-contrast: more) are Increase
    Contrast values; other at-rules (@media, @supports, ...) are skipped."""
    rules, i, n = [], 0, len(css)
    while i < n:
        j = css.find('{', i)
        if j < 0:
            break
        head = css[i:j].strip()
        depth, k = 1, j + 1
        while k < n and depth:
            if css[k] == '{':
                depth += 1
            elif css[k] == '}':
                depth -= 1
            k += 1
        body = css[j + 1:k - 1]
        if head.startswith('@media') and re.search(r'prefers-contrast\s*:\s*more', head):
            rules += css_rules(body, True)
        elif not head.startswith('@'):
            rules.append((head, body, ic))
        i = k
    return rules


SEL = re.compile(r'^\.(?:app|spec|stage)(\.ic)?(\.dark|\.ink:not\(\.dark\))?(?:\[data-pal="?([\w-]+)"?\])?(\s+\.lead)?$')


def token_rules(css):
    """Custom properties on app contexts: (context, in_lead, specificity, order, name, value)."""
    out, order = [], 0
    for head, body, ic in css_rules(css):
        decls = []
        for d in split_top(body, ';'):
            if d.startswith('--') and ':' in d:
                name, value = d.split(':', 1)
                decls.append((name.strip(), value.strip()))
        if not decls:
            continue
        for sel in split_top(head, ','):
            m = SEL.match(sel.strip())
            if not m:
                continue
            ctx, spec = {}, 1
            if ic or m.group(1):  # a media query adds no specificity; the .ic class adds one class
                ctx['contrast'], spec = 'more', spec + (1 if m.group(1) else 0)
            if m.group(2) == '.dark':
                ctx['appearance'], spec = 'dark', spec + 1
            elif m.group(2):
                ctx.update(appearance='light', lead='ink')
                spec += 2
            if m.group(3):
                ctx['palette'], spec = m.group(3), spec + 1
            in_lead = bool(m.group(4))
            for name, value in decls:
                order += 1
                out.append((ctx, in_lead, spec + in_lead, order, name, value))
    return out


def declared(rules, ctx, in_lead):
    """The winning raw value of each property declared on the app element (or the lead sheet) in this context."""
    hits = [r for r in rules if r[1] == in_lead and all(ctx.get(k) == v for k, v in r[0].items())]
    hits.sort(key=lambda r: (r[2], r[3]))
    return {r[4]: r[5] for r in hits}


def find_call(s, fname):
    """Yield (start, end, args) for each fname( ... ) with balanced parentheses."""
    i = 0
    while True:
        i = s.find(fname + '(', i)
        if i < 0:
            return
        depth, k = 0, i + len(fname)
        while k < len(s):
            if s[k] == '(':
                depth += 1
            elif s[k] == ')':
                depth -= 1
                if depth == 0:
                    break
            k += 1
        yield i, k + 1, s[i + len(fname) + 1:k]
        i = k + 1


def substitute(raw, local, inherited, seen):
    """Replace var(--x[, fallback]) the way a browser computes a custom property on one element."""
    for _ in range(64):
        call = next(find_call(raw, 'var'), None)
        if not call:
            return raw
        start, end, args = call
        parts = split_top(args, ',')
        name, fallback = parts[0], (','.join(parts[1:]) if len(parts) > 1 else None)
        if name in local and name not in seen:
            val = substitute(local[name], local, inherited, seen | {name})
        elif name in inherited:
            val = inherited[name]
        elif fallback is not None:
            val = substitute(fallback, local, inherited, seen)
        else:
            val = None
        if val is None:
            return None
        raw = raw[:start] + val + raw[end:]
    return raw


def computed(local, inherited):
    out = dict(inherited)
    for name in local:
        out[name] = substitute(local[name], local, inherited, {name})
    return out


# ---------------------------------------------------------------------------------------------
# Color math
# ---------------------------------------------------------------------------------------------

NAMED = {'transparent': (0, 0, 0, 0), 'white': (1, 1, 1, 1), 'black': (0, 0, 0, 1)}


def num(s):
    s = s.strip()
    m = re.fullmatch(r'calc\((.*)\)', s)
    if m:
        s = m.group(1)
    if not re.fullmatch(r'[\d.\s*/+()%-]+', s):
        raise ValueError(s)
    pct = '%' in s
    v = eval(s.replace('%', ''), {'__builtins__': {}})  # digits and operators only (checked above)
    return v, pct


def parse_color(s):
    """RGBA in 0..1 (not premultiplied) or None when the value is not a plain color."""
    if s is None:
        return None
    s = s.strip()
    low = s.lower()
    if low in NAMED:
        return NAMED[low]
    m = re.fullmatch(r'#([0-9a-fA-F]{3,8})', s)
    if m:
        h = m.group(1)
        if len(h) in (3, 4):
            h = ''.join(c * 2 for c in h)
        if len(h) not in (6, 8):
            return None
        vals = [int(h[i:i + 2], 16) / 255 for i in range(0, len(h), 2)]
        return tuple(vals + [1.0]) if len(vals) == 3 else tuple(vals)
    m = re.fullmatch(r'rgba?\((.*)\)', s, re.DOTALL)
    if m:
        body = m.group(1).replace('/', ',')
        parts = [p for p in re.split(r'[\s,]+', body.strip()) if p]
        try:
            rgb = [num(p)[0] / (100 if p.endswith('%') else 255) for p in parts[:3]]
            a = 1.0
            if len(parts) > 3:
                v, pct = num(parts[3])
                a = v / 100 if pct else v
        except (ValueError, SyntaxError):
            return None
        return (*rgb, a)
    if low.startswith('color-mix('):
        call = next(find_call(s, 'color-mix'), None)
        if not call or call[1] != len(s):
            return None
        parts = split_top(call[2], ',')
        if len(parts) != 3 or parts[0].replace(' ', '') != 'insrgb':
            return None
        cols, pcts = [], []
        for p in parts[1:]:
            m2 = re.fullmatch(r'(.*?)(?:\s+((?:calc\(.*\))|[\d.]+%))?', p.strip(), re.DOTALL)
            if m2 is None:
                return None
            cols.append(parse_color(m2.group(1)))
            pcts.append(num(m2.group(2))[0] if m2.group(2) else None)
        if None in cols:
            return None
        p1, p2 = pcts
        if p1 is None and p2 is None:
            p1 = p2 = 50.0
        elif p1 is None:
            p1 = 100 - p2
        elif p2 is None:
            p2 = 100 - p1
        total = p1 + p2
        mult = min(total, 100) / 100
        w1, w2 = p1 / total, p2 / total
        (r1, g1, b1, a1), (r2, g2, b2, a2) = cols
        a = a1 * w1 + a2 * w2
        if a == 0:
            return (0, 0, 0, 0)
        rgb = [(c1 * a1 * w1 + c2 * a2 * w2) / a for c1, c2 in ((r1, r2), (g1, g2), (b1, b2))]
        return (*rgb, a * mult)
    return None


def over(fg, bg):
    """Composite fg over bg (sRGB values, as the browser blends)."""
    a = fg[3] + bg[3] * (1 - fg[3])
    if a == 0:
        return (0, 0, 0, 0)
    rgb = [(f * fg[3] + b * bg[3] * (1 - fg[3])) / a for f, b in zip(fg[:3], bg[:3])]
    return (*rgb, a)


def quantize(c):
    """Round a composited color to 8-bit channels, as a browser and tools/color_tokens.py blend it."""
    return (*(round(x * 255) / 255 for x in c[:3]), c[3])


def lin(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def luminance(c):
    r, g, b = (lin(x) for x in c[:3])
    return 0.2126 * r + 0.7152 * g + 0.0722 * b


def ratio(a, b):
    la, lb = sorted((luminance(a), luminance(b)), reverse=True)
    return (la + 0.05) / (lb + 0.05)


def oklch(c):
    r, g, b = (lin(x) for x in c[:3])
    l_ = 0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b
    m_ = 0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b
    s_ = 0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b
    l_, m_, s_ = (math.copysign(abs(v) ** (1 / 3), v) for v in (l_, m_, s_))
    L = 0.2104542553 * l_ + 0.7936177850 * m_ - 0.0040720468 * s_
    A = 1.9779984951 * l_ - 2.4285922050 * m_ + 0.4505937099 * s_
    B = 0.0259040371 * l_ + 0.7827717662 * m_ - 0.8086757660 * s_
    return L, math.hypot(A, B), math.degrees(math.atan2(B, A)) % 360


def hue_gap(h1, h2):
    d = abs(h1 - h2) % 360
    return min(d, 360 - d)


CVD = {  # Machado 2009, severity 1.0, linear RGB
    'protanopia': ((0.152286, 1.052583, -0.204868), (0.114503, 0.786281, 0.099216), (-0.003882, -0.048116, 1.051998)),
    'deuteranopia': ((0.367322, 0.860646, -0.227968), (0.280085, 0.672501, 0.047413), (-0.011820, 0.042940, 0.968881)),
    'tritanopia': ((1.255528, -0.076749, -0.178779), (-0.078411, 0.930809, 0.147602), (0.004733, 0.691367, 0.303900)),
}


def oklab(c, kind=None):
    v = [lin(x) for x in c[:3]]
    if kind:
        v = [max(0.0, min(1.0, sum(m * x for m, x in zip(row, v)))) for row in CVD[kind]]
    l_ = 0.4122214708 * v[0] + 0.5363325363 * v[1] + 0.0514459929 * v[2]
    m_ = 0.2119034982 * v[0] + 0.6806995451 * v[1] + 0.1073969566 * v[2]
    s_ = 0.0883024619 * v[0] + 0.2817188376 * v[1] + 0.6299787005 * v[2]
    l_, m_, s_ = (math.copysign(abs(x) ** (1 / 3), x) for x in (l_, m_, s_))
    return (0.2104542553 * l_ + 0.7936177850 * m_ - 0.0040720468 * s_,
            1.9779984951 * l_ - 2.4285922050 * m_ + 0.4505937099 * s_,
            0.0259040371 * l_ + 0.7827717662 * m_ - 0.8086757660 * s_)


def worst_cvd(a, b):
    """The smallest OKLab distance over normal vision and the three simulated deficiencies."""
    return min((math.dist(oklab(a, k), oklab(b, k)), k or 'normal vision') for k in (None, *CVD))


# ---------------------------------------------------------------------------------------------
# Contexts
# ---------------------------------------------------------------------------------------------


class Ctx:
    def __init__(self, rules, ap, lead, ic, palette):
        self.ap, self.lead, self.ic, self.palette = ap, lead, ic, palette
        c = {'appearance': ap, 'lead': lead, 'palette': palette}
        if ic:
            c['contrast'] = 'more'
        self.raw = declared(rules, c, False)
        self.vars = computed(self.raw, {})
        self.lead_vars = computed(declared(rules, c, True), self.vars)

    def color(self, expr, in_lead=False):
        """A token name (--x) or a CSS color expression with var() references, on the page or in the lead sheet."""
        if expr.startswith('--'):
            expr = f'var({expr})'
        return parse_color(substitute(expr, {}, self.lead_vars if in_lead else self.vars, set()))


def colname(ap, lead, ic=False):
    return ('L' if ap == 'light' else 'D') + ('/ink' if lead == 'ink' else '') + ('+IC' if ic else '')


def tile(cat, surface):
    mix = 'var(--tile-mix, var(--lead-mix))' if surface == '--bg' else 'var(--lead-mix)'
    return f'color-mix(in srgb, var({cat}) {mix}, var({surface}))'


def checks(tokens):
    """(group, label, fg expression, bg expression, base surface, kind). kind is 'text', 'graphic', or
    'quiet' (report only). bg is composited on the base surface first. Page checks skip the Ink column,
    which changes only the lead sheet; elevated-surface checks run in dark columns only."""
    cats = sorted(t for t in tokens if t.startswith('--c-'))
    page, lead = '--bg', '--lead'
    status = ['--pos', '--warn', '--neg']
    out = []
    for fg in ['--label', '--label2', '--cap', *status, '--tint']:
        out.append(('text', f'{fg} on --bg', fg, page, page, 'text'))
        out.append(('text', f'{fg} on the elevated surface', fg, ELEVATED, ELEVATED, 'text'))
    for fg in ['--label', '--label2', '--cap', '--tint']:
        out.append(('text', f'{fg} on --fill (button, chip)', fg, '--fill', page, 'text'))
        out.append(('text', f'{fg} on --fill2', fg, '--fill2', page, 'text'))
    for fg in ['--label', '--label2', '--cap', '--tint']:
        out.append(('text', f'{fg} on --fill over the elevated surface', fg, '--fill', ELEVATED, 'text'))
        out.append(('text', f'{fg} on --fill2 over the elevated surface', fg, '--fill2', ELEVATED, 'text'))
    out += [('text', '--on-tint on --tint (primary action)', '--on-tint', '--tint', page, 'text'),
            ('text', 'white on --cv-deep (cover text)', '#FFFFFF', '--cv-deep', page, 'text'),
            ('text', '--seg-on on --seg-thumb (selected segment)', '--seg-on', '--seg-thumb', page, 'text', ('--fill2',))]
    for fg in ['--lead-ink', '--lead-ink2', '--lead-cap', '--lead-pos', '--lead-warn', '--lead-neg']:
        out.append(('text (lead)', f'{fg} on --lead', fg, lead, lead, 'text'))
    out.append(('text (lead)', '--tint on --lead (Ink lead control)', '--tint', lead, lead, 'text'))
    for fg in ['--label', '--label2', '--cap', '--tint']:  # the lead sheet is darker than --bg in light, so a fill gives less contrast
        out.append(('text (lead)', f'{fg} on --fill over the lead sheet', fg, '--fill', lead, 'text'))
        out.append(('text (lead)', f'{fg} on --fill2 over the lead sheet', fg, '--fill2', lead, 'text'))
    out.append(('text (lead)', '--seg-on on --seg-thumb (lead segment)', '--seg-on', '--seg-thumb', lead, 'text', ('--fill',)))
    out += [('graphic', '--neutral on --bg', '--neutral', page, page, 'graphic'),
            ('graphic', '--neutral on --fill (neutral status chip)', '--neutral', '--fill', page, 'graphic'),
            ('graphic', '--ink on --bg (chart column)', '--ink', page, page, 'graphic'),
            ('graphic', '--ink on --track', '--ink', '--track', page, 'graphic')]
    for fg in status:
        out.append(('graphic', f'{fg} glyph on --fill', fg, '--fill', page, 'graphic'))
    for c in cats:
        out += [('category', f'{c} on --bg (ring, strip, bar)', c, page, page, 'graphic'),
                ('category', f'{c} on the elevated surface', c, ELEVATED, ELEVATED, 'graphic'),
                ('category', f'{c} on its tile', c, tile(c, page), page, 'graphic'),
                ('category', f'{c} on --track', c, '--track', page, 'graphic'),
                ('category', f'--on-identity on {c}', '--on-identity', c, page, 'graphic'),
                ('category (lead)', f'{c} on its lead tile', c, tile(c, lead), lead, 'graphic')]
    out.append(('quiet', '--track on --bg (track visible)', '--track', page, page, 'quiet'))
    return out


def need(kind, floors, ic):
    if kind == 'quiet':
        return 1.1
    return floors[kind][1 if ic else 0]


def evaluate(ctx, chk):
    _, _, fg, bg, base, kind, *rest = chk
    if base == '--bg' and ctx.lead == 'ink':
        return None
    if base == ELEVATED and ctx.ap != 'dark':
        return None
    in_lead = base == '--lead'
    s, b, f = ctx.color(base, in_lead), ctx.color(bg, in_lead), ctx.color(fg, in_lead)
    if s is None or b is None or f is None:
        return None
    s = over(s, (1, 1, 1, 1) if ctx.ap == 'light' else (0, 0, 0, 1))
    for under in (rest[0] if rest else ()):  # a token drawn on the surface before bg, such as the segment track
        u = ctx.color(under, in_lead)
        if u is None:
            return None
        s = quantize(over(u, s))
    b = quantize(over(b, s))
    return ratio(over(f, b), b)


# ---------------------------------------------------------------------------------------------
# Report
# ---------------------------------------------------------------------------------------------


def load_floors(path):
    try:
        floors = json.loads(pathlib.Path(path).read_text())['floors']
        for key in ('text', 'graphic', 'categoryCvd', 'statusSeparation', 'tintSeparation', 'categoryHueGap',
                    'achromaticChroma'):
            floors[key]
    except (OSError, ValueError, KeyError, TypeError) as error:
        raise ValueError(f'token-matrix: cannot read the floors of {path} ({error})')
    return floors


def main():
    ap = argparse.ArgumentParser(description=(__doc__ or '').split('\n')[0])
    ap.add_argument('input', type=pathlib.Path)
    ap.add_argument('--tokens', type=pathlib.Path, default=TOKENS, help='color token source with the floors')
    ap.add_argument('--gate', action='store_true', help='fail (exit 1) on contrast and separation findings')
    ap.add_argument('--fail-only', action='store_true', help='show only findings')
    ap.add_argument('--src', type=pathlib.Path, nargs='*', default=[], help='more files to scan for token uses')
    args = ap.parse_args()
    if not args.input.exists():
        print(f'token-matrix: {args.input} not found', file=sys.stderr)
        return 2
    try:
        css = css_from(args.input)
        floors = load_floors(args.tokens)
    except (OSError, UnicodeError, ValueError) as error:
        print(str(error), file=sys.stderr)
        return 2
    rules = token_rules(css)
    if not rules:
        print('token-matrix: no .app, .spec, or .stage custom properties found', file=sys.stderr)
        return 2
    palettes = sorted({r[0]['palette'] for r in rules if 'palette' in r[0]})
    if not palettes:
        print('token-matrix: no [data-pal] palette found', file=sys.stderr)
        return 2
    tokens = sorted({r[4] for r in rules})
    ctxs = {(a, l, ic, p): Ctx(rules, a, l, ic, p) for (a, l, ic), p in itertools.product(COLUMNS, palettes)}
    findings, warnings = [], []

    # 1. Contrast matrix -----------------------------------------------------------------------
    print('Veyrandi token matrix:', args.input)
    print('Columns: L light, D dark, /ink light with the Ink lead (lead checks only), +IC Increase Contrast. '
          'Values are contrast ratios; "!" marks a finding; "-" means not applicable.')
    head = f'{"check":58} {"palette":9} ' + ' '.join(f'{colname(*c):>10}' for c in COLUMNS)
    normal_of = {i: COLUMNS.index((a, l, False)) for i, (a, l, ic) in enumerate(COLUMNS) if ic}
    group_now = None
    for chk in checks(tokens):
        group, label, kind = chk[0], chk[1], chk[5]
        rows = {p: [evaluate(ctxs[(*c, p)], chk) for c in COLUMNS] for p in palettes}
        same = all(rows[p] == rows[palettes[0]] for p in palettes)
        for p in ([palettes[0]] if same else palettes):
            vals = rows[p]
            if all(v is None for v in vals):
                continue
            where = 'all palettes' if same else p
            bad = [i for i, v in enumerate(vals) if v is not None and v < need(kind, floors, COLUMNS[i][2]) - 1e-9]
            for i in bad:
                line = f'{label} [{where}] {colname(*COLUMNS[i])} {vals[i]:.2f}:1 < {need(kind, floors, COLUMNS[i][2]):g}'
                (warnings if kind == 'quiet' else findings).append(line)
            if kind == 'graphic':  # custom graphic values only, as in tools/color_tokens.py
                for i, j in normal_of.items():
                    if vals[i] is not None and vals[j] is not None and vals[i] < vals[j] - 1e-9:
                        bad.append(i)
                        findings.append(f'{label} [{where}] {colname(*COLUMNS[i])} {vals[i]:.2f}:1 is lower than '
                                        f'its normal value {vals[j]:.2f}:1')
            if args.fail_only and not bad:
                continue
            if group != group_now:
                print(f'\n== {group}')
                print(head)
                group_now = group
            cells = ' '.join(f'{("-" if v is None else f"{v:.2f}" + ("!" if i in bad else " ")):>10}'
                             for i, v in enumerate(vals))
            print(f'{label[:58]:58} {"all" if same else p:9} {cells}')

    # 2. Category separation -------------------------------------------------------------------
    sep_cols = [c for c in COLUMNS if c[1] == 'paper']
    ident = [t for t in tokens if t.startswith('--c-') and t != '--c-uncat']
    cats = [t for t in tokens if t.startswith('--c-')]
    status = ['--pos', '--warn', '--neg']
    achromatic = floors['achromaticChroma']

    def chroma_hue(col):
        _, a, b = oklab(col)
        return math.hypot(a, b), math.degrees(math.atan2(b, a)) % 360

    print('\n== Category separation (OKLab; floors from the token source)')
    for a, l, ic in sep_cols:
        col = colname(a, l, ic)
        for p in palettes:
            ctx = ctxs[(a, l, ic, p)]
            colors = {t: ctx.color(t) for t in cats + status + ['--tint']}
            hued = [t for t in ident if colors[t] is not None and chroma_hue(colors[t])[0] > achromatic]
            if p == palettes[0]:
                for c in hued:
                    for st in status:
                        if colors[st] is None:
                            continue
                        dist = math.dist(oklab(colors[c]), oklab(colors[st]))
                        if dist < floors['statusSeparation']:
                            findings.append(f'separation {c} vs {st} {col}: {dist:.3f} < {floors["statusSeparation"]:g}')
                for c1, c2 in itertools.combinations(hued, 2):
                    gap = hue_gap(chroma_hue(colors[c1])[1], chroma_hue(colors[c2])[1])
                    if gap < floors['categoryHueGap']:
                        findings.append(f'hue gap {c1} vs {c2} {col}: {gap:.1f} < {floors["categoryHueGap"]:g} deg')
                for c1, c2 in itertools.combinations([t for t in cats if colors[t] is not None], 2):
                    dist, kind = worst_cvd(colors[c1], colors[c2])
                    if dist < floors['categoryCvd']:
                        findings.append(f'color-blindness {c1} vs {c2} {col}: {dist:.3f} < {floors["categoryCvd"]:g} ({kind})')
            tint = colors['--tint']
            if tint is None or chroma_hue(tint)[0] <= achromatic:
                continue
            for c in hued:
                dist = math.dist(oklab(colors[c]), oklab(tint))
                if dist < floors['tintSeparation']:
                    findings.append(f'separation {c} vs {p} tint {col}: {dist:.3f} < {floors["tintSeparation"]:g}')

    # 3. Flags ---------------------------------------------------------------------------------
    print('\n== Equal literal values in different roles (review; intended aliases are listed too)')
    for a, l, ic in [c for c in COLUMNS if c[1] == 'paper' and not c[2]]:
        ctx = ctxs[(a, l, ic, palettes[0])]
        by = {}
        for t in tokens:
            raw = ctx.raw.get(t)
            if not raw or 'var(' in raw or 'color-mix' in raw:
                continue
            col = parse_color(ctx.vars.get(t))
            if col is not None:
                by.setdefault(tuple(round(x, 3) for x in col), []).append(t)
        for g in by.values():
            if len(g) > 1:
                print(f'{colname(a, l):5} {" = ".join(g)}')

    used, prefixes = set(), set()
    for s in [args.input] + list(args.src):
        text = s.read_text(encoding='utf-8')
        used |= set(re.findall(r'var\((--[\w-]+)', text))
        # A token name built in a template literal, for example var(--c-${id}), uses every token with that prefix.
        prefixes |= set(re.findall(r'var\((--[\w-]*)\$\{', text))
    used |= {t for t in tokens if any(len(p) > 2 and t.startswith(p) for p in prefixes)}
    unused = [t for t in tokens if t not in used]
    print('\n== Tokens with no var() use in the scanned sources')
    print(', '.join(unused) if unused else 'none')
    if unused:
        warnings.append('unused tokens: ' + ', '.join(unused))

    print('\n== Summary')
    for f in findings:
        print(('FAIL ' if args.gate else 'WARN ') + f)
    for w in warnings:
        print('WARN', w)
    if args.gate:
        print(f'Gate: {len(findings)} failure(s), {len(warnings)} warning(s).')
        return 1 if findings else 0
    print(f'Advisory report: {len(findings) + len(warnings)} warning(s); no acceptance verdict.')
    return 0


if __name__ == '__main__':
    sys.exit(main())
