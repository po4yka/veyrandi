"""Candidate Veyrandi color tokens from an OKLCH recipe, with WCAG and CVD checks.
ponytail: scratch generator for the plan; promote to tools/ only if the plan is approved.
"""
import math, itertools, json, sys

def lin(c): return c/12.92 if c <= 0.04045 else ((c+0.055)/1.055)**2.4
def enc(c): c = max(0.0, min(1.0, c)); return 12.92*c if c <= 0.0031308 else 1.055*c**(1/2.4)-0.055
def hex2rgb(h): h = h.lstrip('#'); return [int(h[i:i+2], 16)/255 for i in (0, 2, 4)]
def rgb2hex(rgb): return '#%02X%02X%02X' % tuple(round(enc(x)*255) for x in rgb)

def oklab2lin(L, a, b):
    l = (L+0.3963377774*a+0.2158037573*b)**3; m = (L-0.1055613458*a-0.0638541728*b)**3; s = (L-0.0894841775*a-1.2914855480*b)**3
    return [4.0767416621*l-3.3077115913*m+0.2309699292*s, -1.2684380046*l+2.6097574011*m-0.3413193965*s, -0.0041960863*l-0.7034186147*m+1.7076147010*s]
def lin2oklab(r, g, b):
    l = (0.4122214708*r+0.5363325363*g+0.0514459929*b)**(1/3); m = (0.2119034982*r+0.6806995451*g+0.1073969566*b)**(1/3); s = (0.0883024619*r+0.2817188376*g+0.6299787005*b)**(1/3)
    return [0.2104542553*l+0.7936177850*m-0.0040720468*s, 1.9779984951*l-2.4285922050*m+0.4505937099*s, 0.0259040371*l+0.7827717662*m-0.8086757660*s]

def in_gamut(rgb): return all(-1e-4 <= x <= 1+1e-4 for x in rgb)
def oklch(L, C, H):
    # reduce chroma until in sRGB gamut
    while True:
        rgb = oklab2lin(L, C*math.cos(math.radians(H)), C*math.sin(math.radians(H)))
        if in_gamut(rgb) or C <= 0: return rgb2hex(rgb)
        C -= 0.002

def Y(h): r, g, b = map(lin, hex2rgb(h)); return 0.2126*r+0.7152*g+0.0722*b
def cr(a, b): x, y = sorted([Y(a), Y(b)]); return (y+0.05)/(x+0.05)
def mix(a, b, t):  # t share of a, in sRGB like CSS color-mix(in srgb)
    A, B = hex2rgb(a), hex2rgb(b); return '#%02X%02X%02X' % tuple(round((t*x+(1-t)*y)*255) for x, y in zip(A, B))
def lch_of(h):
    L, a, b = lin2oklab(*map(lin, hex2rgb(h))); return L, math.hypot(a, b), math.degrees(math.atan2(b, a)) % 360

# Machado 2009, severity 1.0, linear RGB
CVD = {
 'protan': [[0.152286, 1.052583, -0.204868], [0.114503, 0.786281, 0.099216], [-0.003882, -0.048116, 1.051998]],
 'deutan': [[0.367322, 0.860646, -0.227968], [0.280085, 0.672501, 0.047413], [-0.011820, 0.042940, 0.968881]],
 'tritan': [[1.255528, -0.076749, -0.178779], [-0.078411, 0.930809, 0.147602], [0.004733, 0.691367, 0.303900]],
}
def sim(h, kind):
    v = list(map(lin, hex2rgb(h))); M = CVD[kind]
    return [max(0, min(1, sum(M[i][j]*v[j] for j in range(3)))) for i in range(3)]
def dE(h1, h2, kind=None):
    a = lin2oklab(*(sim(h1, kind) if kind else map(lin, hex2rgb(h1))))
    b = lin2oklab(*(sim(h2, kind) if kind else map(lin, hex2rgb(h2))))
    return math.dist(a, b)

# System surfaces (decision: system colors). Light: grouped bg, card. Dark: grouped bg, card, elevated.
SURF = {'light': ['#F2F2F7', '#FFFFFF'], 'dark': ['#000000', '#1C1C1E', '#2C2C2E']}
CARD = {'light': '#FFFFFF', 'dark': '#1C1C1E'}
MIX = {'light': 0.14, 'dark': 0.22}

# Lightness recipe per role: (light, dark, IC light, IC dark)
TINT_L = (0.47, 0.76, 0.40, 0.84)
PALETTES = {  # hue, chroma for the tint; covers reuse hue
    'slate':    (245, 0.060),
    'sage':     (185, 0.045),
    'stone':    (65,  0.030),
    'graphite': (0,   0.000),
}
STATUS = {  # hue, chroma; L shared with TEXT recipe
    'pos':  (150, 0.150),
    'warn': (65,  0.150),
    'neg':  (25,  0.190),
}
STATUS_L = (0.50, 0.77, 0.42, 0.84)
CATS = {  # hue, chroma. Equal L per appearance gives equal visual weight.
    'housing':    (45,  0.070),
    'eating':     (85,  0.120),
    'fees':       (115, 0.100),
    'groceries':  (175, 0.100),
    'transport':  (225, 0.110),
    'travel':     (280, 0.120),
    'subs':       (320, 0.130),
    'health':     (355, 0.130),
}
CAT_L = (0.56, 0.74, 0.48, 0.82)  # unused: per-category levels below
# Lightness level per category (0 dark, 1 middle, 2 light), searched for the best CVD separation.
CAT_LEVEL = {'housing': 1, 'eating': 2, 'fees': 0, 'groceries': 2, 'transport': 1, 'travel': 2, 'subs': 0, 'health': 0}
LV = {'light': (0.45, 0.53, 0.60), 'dark': (0.66, 0.75, 0.85), 'icl': (0.40, 0.46, 0.52), 'icd': (0.74, 0.81, 0.88)}

def ramp(H, C, Ls): return [oklch(L, C, H) for L in Ls]

out = {'palettes': {}, 'status': {}, 'cats': {}}
fails = []
def gate(name, fg, bg, need):
    v = cr(fg, bg)
    if v < need: fails.append(f'{name}: {fg} on {bg} = {v:.2f} < {need}')
    return round(v, 2)

for p, (H, C) in PALETTES.items():
    lt, dk, icl, icd = ramp(H, C, TINT_L)
    ink_dark = oklch(0.20, min(C, 0.03), H)
    nc = min(C*0.25, 0.012)
    ink = (oklch(0.24, nc, H), oklch(0.95, nc*0.6, H)); neu = (oklch(0.53, nc, H), oklch(0.70, nc, H))
    for s_ in SURF['light']: gate(f'{p} ink light', ink[0], s_, 7); gate(f'{p} neutral light', neu[0], s_, 4.5)
    for s_ in SURF['dark']: gate(f'{p} ink dark', ink[1], s_, 7); gate(f'{p} neutral dark', neu[1], s_, 4.5)
    rec = {'ink': ink, 'neutral': neu, 'tint': (lt, dk), 'tintIC': (icl, icd), 'onTint': ('#FFFFFF', ink_dark),
           'cover': {'deep': oklch(0.30, C*0.8, H), 'mid': oklch(0.55, C, H), 'pale': oklch(0.88, C*0.5, H)}}
    for s in SURF['light']: gate(f'{p} tint light', lt, s, 4.5); gate(f'{p} tintIC light', icl, s, 7)
    for s in SURF['dark']: gate(f'{p} tint dark', dk, s, 4.5); gate(f'{p} tintIC dark', icd, s, 7)
    gate(f'{p} onTint light', '#FFFFFF', lt, 4.5); gate(f'{p} onTint dark', ink_dark, dk, 4.5)
    gate(f'{p} onTint IC light', '#FFFFFF', icl, 7); gate(f'{p} onTint IC dark', ink_dark, icd, 7)
    gate(f'{p} cover ink on deep', '#FFFFFF', rec['cover']['deep'], 7)
    gate(f'{p} cover ink on mid', '#FFFFFF', rec['cover']['mid'], 4.5)
    gate(f'{p} cover deep ink on pale', rec['cover']['deep'], rec['cover']['pale'], 7)
    rec['contrast'] = {'tint/card light': round(cr(lt, '#FFFFFF'), 2), 'tint/F2F2F7': round(cr(lt, '#F2F2F7'), 2),
                       'tint/1C1C1E': round(cr(dk, '#1C1C1E'), 2), 'tint/000': round(cr(dk, '#000000'), 2),
                       'onTint light': round(cr('#FFFFFF', lt), 2), 'onTint dark': round(cr(ink_dark, dk), 2)}
    out['palettes'][p] = rec

for k, (H, C) in STATUS.items():
    lt, dk, icl, icd = ramp(H, C, STATUS_L)
    for s in SURF['light']: gate(f'{k} light', lt, s, 4.5); gate(f'{k} IC light', icl, s, 7)
    for s in SURF['dark']: gate(f'{k} dark', dk, s, 4.5); gate(f'{k} IC dark', icd, s, 7)
    out['status'][k] = (lt, dk, icl, icd)

for k, (H, C) in CATS.items():
    i = CAT_LEVEL[k]; lt, dk, icl, icd = (oklch(LV[m][i], C, H) for m in ('light', 'dark', 'icl', 'icd'))
    for mode, col in (('light', lt), ('dark', dk)):
        for s in SURF[mode]: gate(f'{k} {mode} glyph', col, s, 3)
        tile = mix(col, CARD[mode], MIX[mode]); gate(f'{k} {mode} on tile', col, tile, 3)
    for s in SURF['light']: gate(f'{k} IC light', icl, s, 4.5)
    for s in SURF['dark']: gate(f'{k} IC dark', icd, s, 4.5)
    out['cats'][k] = (lt, dk, icl, icd)
out['cats']['uncat'] = ('#6C6C70', '#8E8E93', '#48484A', '#AEAEB2')  # system gray family

# Category distinctness: normal vision and CVD, per appearance
def pairs_report(idx):
    worst = {}
    names = [k for k in CATS]
    for kind in (None, 'protan', 'deutan', 'tritan'):
        m = min(((dE(out['cats'][a][idx], out['cats'][b][idx], kind), a, b) for a, b in itertools.combinations(names, 2)))
        worst[kind or 'normal'] = (round(m[0], 3), m[1], m[2])
    return worst
cvd = {'light': pairs_report(0), 'dark': pairs_report(1)}

# Hue distance: categories vs status and vs palette tints
hue_issues = []
def hd(a, b): d = abs(a-b) % 360; return min(d, 360-d)
for c, (Hc, Cc) in CATS.items():
    for s, (Hs, Cs) in STATUS.items():
        Lc, Ls_ = lch_of(out['cats'][c][0])[0], lch_of(out['status'][s][0])[0]
        if hd(Hc, Hs) < 20 and not (min(Cc, Cs) < max(Cc, Cs)/2 and abs(Lc-Ls_) >= 0.05): hue_issues.append(f'{c}~{s} {hd(Hc, Hs)}deg')
    for p, (Hp, Cp) in PALETTES.items():
        Lc, Lp = lch_of(out['cats'][c][0])[0], lch_of(out['palettes'][p]['tint'][0])[0]
        if Cp > 0.02 and hd(Hc, Hp) < 20 and not (Cp < Cc/2 and abs(Lc-Lp) >= 0.05): hue_issues.append(f'{c}~tint {p} {hd(Hc, Hp)}deg')

if '--json' in sys.argv: print(json.dumps(out, indent=1)); sys.exit()
for p, r in out['palettes'].items(): print(p, 'tint', r['tint'], 'IC', r['tintIC'], 'onTint', r['onTint'], 'ink', r['ink'], 'neutral', r['neutral'], 'cover', r['cover'], r['contrast'])
for k, v in out['status'].items(): print(k, v)
for k, v in out['cats'].items(): print(k, v, [round(lch_of(x)[1], 3) for x in v[:2]])
print('CVD min dE (OKLab):', cvd)
print('hue issues:', hue_issues or 'none')
print('FAILS:', len(fails)); [print(' ', f) for f in fails]
