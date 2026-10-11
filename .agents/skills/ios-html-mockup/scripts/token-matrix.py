#!/usr/bin/env python3
"""Contrast and OKLCH hue matrix for the color tokens of a Veyrandi HTML mockup.

The script reads the CSS custom properties that the mockup declares on its app contexts:
`.app`, `.app.dark`, `.app.ink:not(.dark)` (the Ink lead), each optionally with `[data-pal=...]`,
and the same contexts followed by ` .lead` (overrides inside the lead sheet). Other nested selectors
(for example `.app.dark .chip`) are component overrides and do not count.
It resolves the tokens for each column (light, dark, light with the Ink lead) and palette. Then it prints:

1. Contrast ratios against reference targets of 4.5:1 for text and 3:1 for graphics, on the page
   surface (`--bg`) and on the lead sheet (`--lead`).
2. OKLCH hue and chroma distances between category identity, status, and palette tint colors.
3. Flags: equal literal values in different roles and tokens that no source uses.

Usage:
  token-matrix.py <mockup.html> [--fail-only] [--src FILE ...]

All color findings are advisory warnings, not acceptance verdicts. Inspect the rendered
screen for readability.
Python 3 standard library only. Exit code 0: report produced, including warnings; 2: bad input.
"""
import argparse
import itertools
import math
import pathlib
import re
import sys

COLUMNS = (('light', 'paper'), ('dark', 'paper'), ('light', 'ink'))
TEXT, GLYPH = 4.5, 3.0
HUE_MIN, LIGHT_MIN = 20.0, 0.05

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


def css_rules(css):
    """Top-level style rules as (selector, body). At-rules (@media, @supports, ...) are skipped,
    so a rule that applies only under a media query does not count."""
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
        if not head.startswith('@'):
            rules.append((head, css[j + 1:k - 1]))
        i = k
    return rules


SEL = re.compile(r'^\.app(\.dark|\.ink:not\(\.dark\))?(?:\[data-pal="?([\w-]+)"?\])?(\s+\.lead)?$')


def token_rules(css):
    """Custom properties on app contexts: (context, in_lead, specificity, order, name, value)."""
    out, order = [], 0
    for head, body in css_rules(css):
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
            if m.group(1) == '.dark':
                ctx['appearance'], spec = 'dark', spec + 1
            elif m.group(1):
                ctx.update(appearance='light', lead='ink')
                spec += 2
            if m.group(2):
                ctx['palette'], spec = m.group(2), spec + 1
            in_lead = bool(m.group(3))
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


# ---------------------------------------------------------------------------------------------
# Contexts
# ---------------------------------------------------------------------------------------------


class Ctx:
    def __init__(self, rules, ap, lead, palette):
        self.ap, self.lead, self.palette = ap, lead, palette
        c = {'appearance': ap, 'lead': lead, 'palette': palette}
        self.raw = declared(rules, c, False)
        self.vars = computed(self.raw, {})
        self.lead_vars = computed(declared(rules, c, True), self.vars)

    def color(self, expr, in_lead=False):
        """A token name (--x) or a CSS color expression with var() references, on the page or in the lead sheet."""
        if expr.startswith('--'):
            expr = f'var({expr})'
        return parse_color(substitute(expr, {}, self.lead_vars if in_lead else self.vars, set()))


def colname(ap, lead):
    return ('L' if ap == 'light' else 'D') + ('/ink' if lead == 'ink' else '')


def tile(cat, surface):
    mix = 'var(--tile-mix, var(--lead-mix))' if surface == '--bg' else 'var(--lead-mix)'
    return f'color-mix(in srgb, var({cat}) {mix}, var({surface}))'


def checks(tokens):
    """(group, label, fg expression, bg expression, base surface, reference target).
    bg is composited on the base surface first. Page checks skip the Ink column, which
    changes only the lead sheet."""
    cats = sorted(t for t in tokens if t.startswith('--c-'))
    page, lead = '--bg', '--lead'
    out = []
    for fg in ['--label', '--label2', '--cap', '--pos', '--warn', '--neg', '--tint', '--tint-text']:
        out.append(('text 4.5', f'{fg} on --bg', fg, page, page, TEXT))
    for fg in ['--label', '--tint']:
        out.append(('text 4.5', f'{fg} on --fill (button, chip)', fg, '--fill', page, TEXT))
    out += [('text 4.5', '--on-tint on --tint (primary action)', '--on-tint', '--tint', page, TEXT),
            ('text 4.5', '--cv-ink on --cv-mid (context cover)', '--cv-ink', '--cv-mid', page, TEXT)]
    for fg in ['--lead-ink', '--lead-ink2', '--lead-cap', '--lead-pos', '--lead-warn', '--lead-neg', '--tint-lead']:
        out.append(('text 4.5 (lead)', f'{fg} on --lead', fg, lead, lead, TEXT))
    out += [('glyph 3', '--neutral on --bg', '--neutral', page, page, GLYPH),
            ('glyph 3', '--neutral on --fill (neutral status chip)', '--neutral', '--fill', page, GLYPH),
            ('glyph 3', '--tint on --bg (control glyph, current period)', '--tint', page, page, GLYPH),
            ('glyph 3', '--ink on --bg (chart column)', '--ink', page, page, GLYPH)]
    out += [('glyph/tile 3', f'{c} on its tile', c, tile(c, page), page, GLYPH) for c in cats]
    out += [('boundary 3', f'{c} on --bg (ring, strip, bar)', c, page, page, GLYPH) for c in cats]
    for fg in ['--ink', '--pos', '--neg'] + cats:
        out.append(('fill/track 3', f'{fg} on --track', fg, '--track', page, GLYPH))
    for c in cats:
        out.append(('glyph/tile 3 (lead)', f'{c} on its lead tile', c, tile(c, lead), lead, GLYPH))
    out += [('glyph 3 (lead)', '--tint-lead on --lead-track', '--tint-lead', '--lead-track', lead, GLYPH),
            ('quiet (report)', '--track on --bg (track visible)', '--track', page, page, 1.1)]
    return out


def evaluate(ctx, chk):
    _, _, fg, bg, base, _ = chk
    if base == '--bg' and ctx.lead == 'ink':
        return None
    in_lead = base == '--lead'
    s, b, f = ctx.color(base, in_lead), ctx.color(bg, in_lead), ctx.color(fg, in_lead)
    if s is None or b is None or f is None:
        return None
    s = over(s, (1, 1, 1, 1) if ctx.ap == 'light' else (0, 0, 0, 1))
    b = over(b, s)
    return ratio(over(f, b), b)


# ---------------------------------------------------------------------------------------------
# Report
# ---------------------------------------------------------------------------------------------


def main():
    ap = argparse.ArgumentParser(description=(__doc__ or '').split('\n')[0])
    ap.add_argument('input', type=pathlib.Path)
    ap.add_argument('--fail-only', action='store_true', help='show only advisory findings')
    ap.add_argument('--src', type=pathlib.Path, nargs='*', default=[], help='more files to scan for token uses')
    args = ap.parse_args()
    if not args.input.exists():
        print(f'token-matrix: {args.input} not found', file=sys.stderr)
        return 2
    try:
        css = css_from(args.input)
    except (OSError, UnicodeError, ValueError) as error:
        print(str(error), file=sys.stderr)
        return 2
    rules = token_rules(css)
    if not rules:
        print('token-matrix: no .app custom properties found', file=sys.stderr)
        return 2
    palettes = sorted({r[0]['palette'] for r in rules if 'palette' in r[0]})
    if not palettes:
        print('token-matrix: no .app[data-pal] palette found', file=sys.stderr)
        return 2
    tokens = sorted({r[4] for r in rules})
    ctxs = {(a, l, p): Ctx(rules, a, l, p) for (a, l), p in itertools.product(COLUMNS, palettes)}
    warnings = []

    # 1. Contrast matrix -----------------------------------------------------------------------
    print('Veyrandi token matrix:', args.input)
    print('Columns: L light, D dark, /ink light with the Ink lead (lead checks only). '
          'Values are contrast ratios; "!" marks an advisory finding; "-" means not applicable.')
    head = f'{"check":58} {"palette":9} ' + ' '.join(f'{colname(a, l):>10}' for a, l in COLUMNS)
    group_now = None
    for chk in checks(tokens):
        group, label, need = chk[0], chk[1], chk[5]
        rows = {p: [evaluate(ctxs[(a, l, p)], chk) for a, l in COLUMNS] for p in palettes}
        same = all(rows[p] == rows[palettes[0]] for p in palettes)
        for p in ([palettes[0]] if same else palettes):
            vals = rows[p]
            if all(v is None for v in vals):
                continue
            bad = [i for i, v in enumerate(vals) if v is not None and v < need - 1e-9]
            for i in bad:
                warnings.append(f'{label} [{"all palettes" if same else p}] {colname(*COLUMNS[i])} {vals[i]:.2f}:1 < {need}')
            if args.fail_only and not bad:
                continue
            if group != group_now:
                print(f'\n== {group}')
                print(head)
                group_now = group
            cells = ' '.join(f'{("-" if v is None else f"{v:.2f}" + ("!" if v < need - 1e-9 else " ")):>10}' for v in vals)
            print(f'{label[:58]:58} {"all" if same else p:9} {cells}')

    # 2. OKLCH distances -----------------------------------------------------------------------
    std = [c for c in COLUMNS if c[1] == 'paper']
    ident = [t for t in tokens if t.startswith('--c-') and t != '--c-uncat']
    status = ['--pos', '--warn', '--neg']

    def lch(ctx, tok):
        col = ctx.color(tok)
        return None if col is None else oklch(col)

    def pair_ok(x, y):
        dh = hue_gap(x[2], y[2])
        low, high = sorted((x, y), key=lambda q: q[1])
        return dh >= HUE_MIN or (low[1] < 0.5 * high[1] and abs(x[0] - y[0]) >= LIGHT_MIN), dh

    print('\n== OKLCH hue distance: identity vs status (reference: >= 20 deg, or chroma < half the status chroma and |dL| >= 0.05)')
    print(f'{"identity":18} {"status":8} ' + ' '.join(f'{colname(a, l):>14}' for a, l in std))
    for idn in ident:
        for st in status:
            cells, bad = [], False
            for a, l in std:
                x, y = lch(ctxs[(a, l, palettes[0])], idn), lch(ctxs[(a, l, palettes[0])], st)
                if x is None or y is None:
                    cells.append('-')
                    continue
                ok, dh = pair_ok(x, y)
                cells.append(f'{dh:5.1f}{"" if ok else "!"} C{x[1]:.2f}/{y[1]:.2f}')
                if not ok:
                    bad = True
                    warnings.append(f'hue {idn} vs {st} {colname(a, l)}: {dh:.1f} deg')
            if args.fail_only and not bad:
                continue
            print(f'{idn[4:]:18} {st[2:]:8} ' + ' '.join(f'{x:>14}' for x in cells))

    print('\n== OKLCH hue distance: identity vs identity (same reference; pairs under 30 deg in any column)')
    for i1, i2 in itertools.combinations(ident, 2):
        cells, bad, near = [], False, False
        for a, l in std:
            x, y = lch(ctxs[(a, l, palettes[0])], i1), lch(ctxs[(a, l, palettes[0])], i2)
            if x is None or y is None:
                cells.append('-')
                continue
            ok, dh = pair_ok(x, y)
            near = near or dh < 30
            cells.append(f'{dh:5.1f}{"" if ok else "!"} dL{abs(x[0] - y[0]):.2f}')
            if not ok:
                bad = True
                warnings.append(f'hue {i1} vs {i2} {colname(a, l)}: {dh:.1f} deg')
        if near and (bad or not args.fail_only):
            print(f'{i1[4:] + " / " + i2[4:]:26} ' + ' '.join(f'{x:>14}' for x in cells))

    print('\n== OKLCH hue distance: identity vs palette tint (report for the owner; "<" marks under 20 deg)')
    print(f'{"identity":12} {"palette":9} ' + ' '.join(f'{colname(a, l):>16}' for a, l in std))
    for idn in ident:
        for p in palettes:
            cells, near = [], False
            for a, l in std:
                x, y = lch(ctxs[(a, l, p)], idn), lch(ctxs[(a, l, p)], '--tint')
                if x is None or y is None:
                    cells.append('-')
                    continue
                dh = hue_gap(x[2], y[2])
                near = near or dh < HUE_MIN
                cells.append(f'{dh:5.1f}{"<" if dh < HUE_MIN else " "} dL{abs(x[0] - y[0]):.2f}')
            if near:
                warnings.append(f'tint {idn} vs {p} tint: ' + ', '.join(f'{colname(a, l)} {cl.split()[0]}' for (a, l), cl in zip(std, cells)))
            if near or not args.fail_only:
                print(f'{idn[4:]:12} {p:9} ' + ' '.join(f'{x:>16}' for x in cells))

    # 3. Flags ---------------------------------------------------------------------------------
    print('\n== Equal literal values in different roles (review; intended aliases are listed too)')
    for a, l in std:
        ctx = ctxs[(a, l, palettes[0])]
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
    for w in warnings:
        print('WARN', w)
    print(f'Advisory report: {len(warnings)} warning(s); no acceptance verdict.')
    return 0


if __name__ == '__main__':
    sys.exit(main())
