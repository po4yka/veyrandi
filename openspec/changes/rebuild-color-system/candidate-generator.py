"""Candidate Veyrandi color tokens: OKLCH recipe, full pair gate, and category search.

Provenance script for the rebuild-color-system change. It derives candidate values,
checks every gated pair of design.md D7 in all four modes, and searches category hue
offsets and lightness levels for the best color-vision-deficiency separation.
Run: python3 -I candidate-generator.py [--json]
"""
import itertools, json, math, sys

# ---------- color math ----------
def lin(c): return c/12.92 if c <= 0.04045 else ((c+0.055)/1.055)**2.4
def enc(c): c = max(0.0, min(1.0, c)); return 12.92*c if c <= 0.0031308 else 1.055*c**(1/2.4)-0.055
def hex2rgb(h): h = h.lstrip('#'); return [int(h[i:i+2], 16)/255 for i in (0, 2, 4)]
def oklab2lin(L, a, b):
    l = (L+0.3963377774*a+0.2158037573*b)**3; m = (L-0.1055613458*a-0.0638541728*b)**3; s = (L-0.0894841775*a-1.2914855480*b)**3
    return [4.0767416621*l-3.3077115913*m+0.2309699292*s, -1.2684380046*l+2.6097574011*m-0.3413193965*s, -0.0041960863*l-0.7034186147*m+1.7076147010*s]
def lin2oklab(r, g, b):
    l = (0.4122214708*r+0.5363325363*g+0.0514459929*b)**(1/3); m = (0.2119034982*r+0.6806995451*g+0.1073969566*b)**(1/3); s = (0.0883024619*r+0.2817188376*g+0.6299787005*b)**(1/3)
    return [0.2104542553*l+0.7936177850*m-0.0040720468*s, 1.9779984951*l-2.4285922050*m+0.4505937099*s, 0.0259040371*l+0.7827717662*m-0.8086757660*s]
def oklch(L, C, H):
    while True:  # reduce chroma into the sRGB gamut
        rgb = oklab2lin(L, C*math.cos(math.radians(H)), C*math.sin(math.radians(H)))
        if all(-1e-4 <= x <= 1+1e-4 for x in rgb) or C <= 0:
            return '#%02X%02X%02X' % tuple(round(enc(x)*255) for x in rgb)
        C -= 0.002
def lch(h):
    L, a, b = lin2oklab(*map(lin, hex2rgb(h))); return L, math.hypot(a, b), math.degrees(math.atan2(b, a)) % 360
def Y(h): r, g, b = map(lin, hex2rgb(h)); return 0.2126*r+0.7152*g+0.0722*b
def cr(a, b): x, y = sorted([Y(a), Y(b)]); return (y+0.05)/(x+0.05)
def over(fg, bg, alpha):  # fg at alpha over an opaque bg, in sRGB like CSS
    F, B = hex2rgb(fg), hex2rgb(bg); return '#%02X%02X%02X' % tuple(round((alpha*f+(1-alpha)*b)*255) for f, b in zip(F, B))
CVD = {  # Machado 2009, severity 1.0, linear RGB
 'protan': [[0.152286, 1.052583, -0.204868], [0.114503, 0.786281, 0.099216], [-0.003882, -0.048116, 1.051998]],
 'deutan': [[0.367322, 0.860646, -0.227968], [0.280085, 0.672501, 0.047413], [-0.011820, 0.042940, 0.968881]],
 'tritan': [[1.255528, -0.076749, -0.178779], [-0.078411, 0.930809, 0.147602], [0.004733, 0.691367, 0.303900]],
}
from functools import lru_cache
@lru_cache(maxsize=None)
def lab(h, kind=None):
    v = list(map(lin, hex2rgb(h)))
    if kind: M = CVD[kind]; v = [max(0, min(1, sum(M[i][j]*v[j] for j in range(3)))) for i in range(3)]
    return tuple(lin2oklab(*v))
def cvd_min(h1, h2): return min(math.dist(lab(h1, k), lab(h2, k)) for k in (None, 'protan', 'deutan', 'tritan'))
def hd(a, b): d = abs(a-b) % 360; return min(d, 360-d)

# ---------- recipe ----------
MODES = ('light', 'dark', 'icl', 'icd')
IC = {'light': False, 'dark': False, 'icl': True, 'icd': True}
SURF = {  # opaque surfaces each token can sit on; the Ink lead uses dark-mode values in the light appearance
    'light': ['#FFFFFF', '#F2F2F7'], 'icl': ['#FFFFFF', '#F2F2F7'],
    'dark': ['#000000', '#1C1C1E', '#2C2C2E', '#131315'], 'icd': ['#000000', '#1C1C1E', '#2C2C2E', '#131315'],
}
MIX = {'light': 0.14, 'icl': 0.14, 'dark': 0.22, 'icd': 0.22}       # category tile mix
FILLS = {'light': [('#787880', 0.16), ('#767680', 0.12)], 'icl': [('#787880', 0.16), ('#767680', 0.12)],
         'dark': [('#787880', 0.32), ('#767680', 0.22)], 'icd': [('#787880', 0.32), ('#767680', 0.22)]}  # --fill, --fill2 (Apple)
def text_grounds(m):  # every opaque ground text can sit on: surfaces and fills over each surface
    return SURF[m] + [over(f, s, a) for s in SURF[m] for f, a in FILLS[m]]
TRACK_A = {'light': 0.08, 'icl': 0.08, 'dark': 0.14, 'icd': 0.14}   # track = ink at alpha
FLOOR = {'text': (4.5, 7.0), 'graphic': (3.0, 3.0), 'bold-label': (3.0, 3.0)}  # (normal, IC); WCAG 1.4.3/1.4.6/1.4.11
IC_OF = {'icl': 'light', 'icd': 'dark'}  # an IC value never has less contrast than its normal value
# System labels (owner decision 2026-10-13: tuned). Alpha over the Apple label base colors.
LABEL_BASE = {'light': '#3C3C43', 'icl': '#3C3C43', 'dark': '#EBEBF5', 'icd': '#EBEBF5'}
PALETTES = {'slate': (245, 0.060), 'sage': (185, 0.045), 'stone': (65, 0.030), 'graphite': (0, 0.000)}
PAL_L = {'tint': (0.47, 0.76, 0.38, 0.90), 'ink': (0.24, 0.95, 0.18, 0.98), 'neutral': (0.60, 0.62, 0.52, 0.70)}
COVER_L = {'deep': 0.30, 'mid': 0.55, 'pale': 0.88}
STATUS = {'pos': (150, 0.150), 'warn': (65, 0.150), 'neg': (25, 0.190)}
STATUS_L = (0.50, 0.77, 0.42, 0.84)
CATS = {'housing': (45, 0.070), 'eating': (85, 0.120), 'fees': (115, 0.100), 'groceries': (175, 0.100),
        'transport': (225, 0.110), 'travel': (280, 0.120), 'subs': (320, 0.130), 'health': (355, 0.130)}
UNCAT = {'light': '#6C6C70', 'dark': '#A1A1A6', 'icl': '#48484A', 'icd': '#BCBCC0'}  # Apple systemGray family; dark steps pass the track floor
LEVELS = {'light': (0.44, 0.50, 0.56), 'dark': (0.68, 0.76, 0.84), 'icl': (0.38, 0.43, 0.48), 'icd': (0.76, 0.82, 0.88)}
HUE_OFFSETS = tuple(range(-40, 45, 5))
CHROMA_STEPS = (-0.03, -0.015, 0.0, 0.015, 0.03, 0.045)
CVD_MIN = 0.035  # category vs category, OKLab, worst of normal and three CVD simulations; best reachable is about 0.038
SEP_STATUS = 0.07  # category vs status color, OKLab, normal vision
SEP_TINT = 0.04    # category vs chromatic palette tint, OKLab, normal vision
CAT_HUE_GAP = 25   # degrees between any two category hues (measured, every mode), so the set reads as hues, not lightness steps
# Owner decision 2026-10-13: categories may sit near meaning colors (no hue gap from --pos, --neg, or the tint);
# the category color-blindness gate stays. Status keeps its symbol and word; controls keep their non-color cues.

def gate(fails, name, fg, bg, kind, mode):
    need = FLOOR[kind][1 if IC[mode] else 0]; v = cr(fg, bg)
    if v < need - 1e-9: fails.append(f'{name} [{mode}] {fg} on {bg} = {v:.2f} < {need}')
    return v

def label_alpha(mode, need):  # smallest alpha that meets the text floor on every surface and fill of the mode
    for a in [x/100 for x in range(30, 101)]:
        if all(cr(over(LABEL_BASE[mode], g, a), g) >= need for g in text_grounds(mode)): return a
    return None

def build():
    fails, tok = [], {'system': {}, 'palettes': {}, 'status': {}, 'cats': {}}
    for m in MODES:
        a2 = label_alpha(m, FLOOR['text'][1 if IC[m] else 0])
        if a2 is None: fails.append(f'--label2 [{m}] cannot meet the text floor on every ground'); a2 = 1.0
        tok['system'][m] = {'label2_alpha': a2, 'cap_alpha': min(1.0, round(a2+0.12, 2)), 'label3': 'exempt: disabled and decorative only'}
    for p, (H, C) in PALETTES.items():
        nc = min(C*0.25, 0.012) if C else 0
        r = {k: dict(zip(MODES, (oklch(L, C if k == 'tint' else nc, H) for L in Ls))) for k, Ls in PAL_L.items()}
        r['onTint'] = {'light': '#FFFFFF', 'icl': '#FFFFFF', 'dark': oklch(0.20, min(C, 0.03), H), 'icd': oklch(0.16, min(C, 0.03), H)}
        r['cover'] = {k: oklch(L, C*f, H) for (k, L), f in zip(COVER_L.items(), (0.8, 1.0, 0.5))}
        r['track'] = {m: f"{r['ink'][m]} @ {TRACK_A[m]}" for m in MODES}
        for m in MODES:
            for g_ in text_grounds(m): gate(fails, f'{p} tint', r['tint'][m], g_, 'text', m)
            for s in SURF[m]:
                gate(fails, f'{p} ink', r['ink'][m], s, 'graphic', m)
                gate(fails, f'{p} neutral', r['neutral'][m], s, 'graphic', m)
            gate(fails, f'{p} on-tint', r['onTint'][m], r['tint'][m], 'text', m)
            if m == 'light': gate(fails, f'{p} system white on tint', '#FFFFFF', r['tint'][m], 'bold-label', m)
            if lch(r['tint'][m])[0] - lch(r['neutral'][m])[0] == 0: fails.append(f'{p} tint equals neutral')
        gate(fails, f'{p} cover text on deep', '#FFFFFF', r['cover']['deep'], 'text', 'icl')
        tok['palettes'][p] = r
    for k, (H, C) in STATUS.items():
        tok['status'][k] = dict(zip(MODES, (oklch(L, C, H) for L in STATUS_L)))
        for m in MODES:
            for s in SURF[m]: gate(fails, k, tok['status'][k][m], s, 'text', m)
            for g_ in text_grounds(m)[len(SURF[m]):]: gate(fails, f'{k} glyph on fill', tok['status'][k][m], g_, 'graphic', m)  # no status text on fills (D7)
    return fails, tok

def cat_option_ok(color_by_mode, tok):
    """All single-category gates in all modes: surfaces, own tile on each surface, track, hue rule."""
    for m in MODES:
        c = color_by_mode[m]; need = FLOOR['graphic'][1 if IC[m] else 0]
        for s in SURF[m]:
            if cr(c, s) < need or cr(c, over(c, s, MIX[m])) < need: return False
            if m in IC_OF and s in SURF[IC_OF[m]] and cr(c, s) < cr(color_by_mode[IC_OF[m]], s): return False
            for p in tok['palettes'].values():
                if cr(c, over(p['ink'][m], s, TRACK_A[m])) < need: return False
        if any(math.dist(lab(c), lab(tok['status'][k][m])) < SEP_STATUS for k in STATUS): return False
        if any(math.dist(lab(c), lab(p['tint'][m])) < SEP_TINT for p in tok['palettes'].values() if lch(p['tint'][m])[1] > 0.02): return False
    return True

def search(tok, restarts=120, seed=11):
    """Maximize the worst category pair distance; tie-break on the five worst pairs. Random-restart hill climb."""
    import random
    rnd = random.Random(seed); names = list(CATS); opts = {}
    for n in names:
        H, C = CATS[n]
        cand = [((dh, lv, dc), {m: oklch(LEVELS[m][lv], C+dc, (H+dh) % 360) for m in MODES})
                for dh in HUE_OFFSETS for lv in range(3) for dc in CHROMA_STEPS]
        opts[n] = [o for o in cand if cat_option_ok(o[1], tok)]
        if not opts[n]: raise SystemExit(f'no valid option for {n}')
    @lru_cache(maxsize=None)
    def pair(a, ia, b, ib):
        A = opts[a][ia][1] if a != 'uncat' else UNCAT; B = opts[b][ib][1] if b != 'uncat' else UNCAT
        if a != 'uncat' and b != 'uncat' and any(hd(lch(A[m])[2], lch(B[m])[2]) < CAT_HUE_GAP for m in MODES): return 0.0
        return min(cvd_min(A[m], B[m]) for m in MODES)
    keys = names + ['uncat']
    def score(sel):
        ds = sorted(pair(a, sel.get(a, 0), b, sel.get(b, 0)) for a, b in itertools.combinations(keys, 2))
        return tuple(ds[:5])
    best, best_sc = None, None
    for _ in range(restarts):
        sel = {n: rnd.randrange(len(opts[n])) for n in names}; sc = score(sel); improved = True
        while improved:
            improved = False
            for n in names:
                for i in range(len(opts[n])):
                    t = dict(sel); t[n] = i; st = score(t)
                    if st > sc: sel, sc, improved = t, st, True
        if best_sc is None or sc > best_sc: best, best_sc = sel, sc
    worst = min(((pair(a, best.get(a, 0), b, best.get(b, 0)), a, b) for a, b in itertools.combinations(keys, 2)))
    return {n: opts[n][best[n]] for n in names}, best_sc[0], worst

def main():
    fails, tok = build()
    best, score, worst = search(tok)
    tok['cats'] = {n: {'hue': (CATS[n][0]+o[0][0]) % 360, 'chroma': round(CATS[n][1]+o[0][2], 3), 'level': o[0][1], **o[1]} for n, o in best.items()}
    tok['cats']['uncat'] = UNCAT
    if score < CVD_MIN: fails.append(f'category CVD min {score:.3f} < {CVD_MIN}')
    for m in MODES:
        need = FLOOR['graphic'][0]
        for s_ in SURF[m]:
            gate(fails, 'uncat', UNCAT[m], s_, 'graphic', m); gate(fails, 'uncat on tile', UNCAT[m], over(UNCAT[m], s_, MIX[m]), 'graphic', m)
            for pn, p in tok['palettes'].items(): gate(fails, f'uncat on {pn} track', UNCAT[m], over(p['ink'][m], s_, TRACK_A[m]), 'graphic', m)
    # --on-identity: glyph ink on a category disc (N6)
    on_id = {'light': '#FFFFFF', 'icl': '#FFFFFF', 'dark': '#1C1C1E', 'icd': '#000000'}
    tok['onIdentity'] = on_id
    for n, c in tok['cats'].items():
        for m in MODES: gate(fails, f'on-identity on {n}', on_id[m], c[m], 'graphic', m)
    if '--json' in sys.argv: print(json.dumps(tok, indent=1)); return
    print('system label alphas:', tok['system'])
    for p, r in tok['palettes'].items():
        print(p, {k: r[k] for k in ('tint', 'onTint', 'ink', 'neutral', 'cover')})
    for k, v in tok['status'].items(): print(k, v)
    for k, v in tok['cats'].items(): print(k, v)
    print(f'category CVD min (all modes, uncat included): {score:.3f}, worst pair {worst[1]}/{worst[2]}')
    print('FAILS:', len(fails)); [print(' ', f) for f in fails]

if __name__ == '__main__': main()
