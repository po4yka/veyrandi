"""Regressions for the calendar P2 findings (C1-C6) of the 2026-10-12 mockup design audit."""
import html
import json
import pathlib
import re
import subprocess
import unittest

from test_mockup_design_audit_p1 import chrome_page
from test_mockup_design_audit_p2 import token_block

ROOT = pathlib.Path(__file__).resolve().parents[2]
MOCKUPS = ROOT / 'docs/design/mockups'
NAME = 'upcoming-calendar.html'
TOKENS = json.loads((ROOT / 'docs/design/color-tokens.json').read_text())
SLATE = TOKENS['palettes']['slate']


def rgb(hex_value):
    """A token hex value as the computed color that Chrome reports."""
    return 'rgb(%d, %d, %d)' % tuple(int(hex_value[i:i + 2], 16) for i in (1, 3, 5))


def label2(mode):
    """The computed --label2 color of one appearance, from the token source."""
    base = TOKENS['system']['labelBase'][mode]
    return 'rgba(%d, %d, %d, %g)' % (*(int(base[i:i + 2], 16) for i in (1, 3, 5)), TOKENS['system']['label2Alpha'][mode])


class TintTests(unittest.TestCase):
    """rebuild-color-system D3: one tint per mode; tint-colored text reads --tint, which passes 4.5:1 as text (no --tint-text)."""

    MEASURE = """const color = (sel) => { const el = document.querySelector(sel); return el ? getComputedStyle(el).color : null; };
const out = {};
subscriptionPreset('pick'); render(); out.review = color('.grp .cell.act .k');
subscriptionPreset('found'); render(); out.link = color('.fnd .nsub .link');
subscriptionPreset('saved'); render(); out.another = color('.saved .btn-secondary');
subscriptionPreset(''); RV.open = 'review'; render(); out.use = color('[data-rv-use$=":yes"]'); out.no = color('[data-rv-use$=":no"]');
return out;"""

    def test_tint_text_uses_the_palette_tint_of_the_mode(self):
        for pal in ('slate', 'graphite'):
            for mode in ('light', 'dark'):
                with self.subTest(pal=pal, mode=mode):
                    data = chrome_page(NAME, f'mode={mode}&pal={pal}', self.MEASURE)
                    self.assertEqual(set(data.values()), {rgb(TOKENS['palettes'][pal]['tint'][mode])}, data)


def run_check(*args):
    return subprocess.run(['python3', str(ROOT / 'tools/color_tokens.py'), *args], capture_output=True, text=True, check=False, timeout=60)


class ColorTokenSourceTests(unittest.TestCase):
    """rebuild-color-system 8.1-8.2: the calendar takes its palettes and tokens from docs/design/color-tokens.json."""

    def test_removed_palette_selects_the_default_and_rewrites_the_address(self):
        data = calendar("""
const out = { initial: app.run('S.pal') };
app.location.hash = '#view=planned&pal=harbor'; app.run('readHash(); render();');
Object.assign(out, { pal: app.run('S.pal'), hash: app.location.hash, attr: app.document.querySelector('.app').getAttribute('data-pal') });
app.location.hash = '#view=planned&pal=graphite'; app.run('readHash(); render();'); out.graphite = app.run('S.pal');
console.log(JSON.stringify(out));""")
        self.assertEqual(TOKENS['defaultPalette'], 'slate')
        self.assertEqual(data['initial'], 'slate')
        self.assertEqual(data['pal'], 'slate')
        self.assertIn('pal=slate', data['hash'])
        self.assertNotIn('harbor', data['hash'])
        self.assertEqual(data['attr'], 'slate')
        self.assertEqual(data['graphite'], 'graphite')

    def test_palette_list_follows_the_token_source(self):
        data = calendar("""
app.run('renderPanel();');
console.log(JSON.stringify({ pals: app.run('PALS'), acts: app.document.querySelectorAll('[data-act^="pal:"]').map((b) => b.getAttribute('data-act')) }));""")
        expected = [[pid, p['name'], p['tint']['light']] for pid, p in TOKENS['palettes'].items()]
        self.assertEqual(data['pals'], expected)
        self.assertEqual(data['acts'], ['pal:' + pid for pid in TOKENS['palettes']])

    def test_generated_region_matches_the_token_source(self):
        result = run_check('--check', '--target', str(MOCKUPS / NAME))
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)

    def test_removed_tokens_and_palettes_are_gone(self):
        text = (MOCKUPS / NAME).read_text()
        for pattern in (r'--tint-text', r'--tint-lead', r'(?<![\w-])--deep\b', r'--cv-ink', r'86%,\s*#000', r'\b(?:harbor|lagoon|verdant|twilight|copper)\b', r'\.ink\b'):
            with self.subTest(pattern=pattern):
                self.assertIsNone(re.search(pattern, text, re.I), pattern)


class NonColorCueTests(unittest.TestCase):
    """rebuild-color-system D9: a muted tint is a weak cue, so tint-only interactive text keeps an underline; identity glyphs use --on-identity."""

    MEASURE = """const deco = (sel) => { const el = document.querySelector(sel); return el ? getComputedStyle(el).textDecorationLine : null; };
const color = (sel) => { const el = document.querySelector(sel); return el ? getComputedStyle(el).color : null; };
const out = { disc: color('.cal .c .disc .lc'), brand: color('.cal .c .disc .brand') };
subscriptionPreset('pick'); render(); out.cand = color('.g2:not(.plain) .lc');
subscriptionPreset('found'); render(); out.link = deco('.fnd .nsub .link');
document.querySelector('[data-found-dismiss]').click(); out.inline = deco('.sheet .sub .link');
return out;"""

    def test_links_keep_an_underline_and_identity_glyphs_use_the_on_identity_ink(self):
        for mode in ('light', 'dark'):
            with self.subTest(mode=mode):
                data = chrome_page(NAME, f'mode={mode}&pal=slate&view=planned', self.MEASURE)
                self.assertEqual(data['link'], 'underline', data)
                self.assertEqual(data['inline'], 'underline', data)
                self.assertEqual(data['disc'], rgb(TOKENS['onIdentity'][mode]), data)
                self.assertEqual(data['cand'], rgb(TOKENS['onIdentity'][mode]), data)
                self.assertEqual(data['brand'], 'rgb(255, 255, 255)', 'a merchant logo keeps its white mark')


class PlannedRingTests(unittest.TestCase):
    """C2. Root `.g.ring`: a 40 pt ring with a 22 pt glyph in the 40 pt mark column; a neutral item uses `--neutral`."""

    MEASURE = """const box = (el) => { const r = el.getBoundingClientRect(); return [Math.round(r.width * 100) / 100, Math.round(r.height * 100) / 100]; };
const rows = [...document.querySelectorAll('.dg .row')];
const ring = (name) => rows.find((r) => r.querySelector('.t').textContent === name).querySelector('.g');
return {
  rings: [...new Set(rows.map((r) => box(r.querySelector('.g')).join('x')))],
  glyphs: [...new Set(rows.map((r) => box(r.querySelector('.g svg')).join('x')))],
  textLeft: [...new Set(rows.map((r) => Math.round(r.querySelector('.tx').getBoundingClientRect().left - r.getBoundingClientRect().left)))],
  netflix: getComputedStyle(ring('Netflix')).boxShadow,
  loan: getComputedStyle(ring('Family loan')).boxShadow,
  neutral: getComputedStyle(document.querySelector('.app')).getPropertyValue('--neutral').trim(),
};"""

    def test_planned_rows_draw_the_root_ring_and_align(self):
        for mode in ('light', 'dark'):
            neutral = rgb(SLATE['neutral'][mode])
            with self.subTest(mode=mode):
                data = chrome_page(NAME, f'mode={mode}&pal=slate&view=planned', self.MEASURE)
                self.assertEqual(data['rings'], ['40x40'], data)
                self.assertEqual(data['glyphs'], ['22x22'], data)
                self.assertEqual(data['textLeft'], [54], data)
                self.assertIn('1.5px', data['netflix'])
                self.assertTrue(data['loan'].startswith(neutral), data['loan'])


class RecordedTileTests(unittest.TestCase):
    """C3. Root `.g.tile`: a recorded row draws a 40 pt tile, radius 13, with the identity color mixed into the surface (14 % light, 22 % dark)."""

    MEASURE = """RECORDED.push({ id: 'record-x', space: 'personal', cur: 'EUR', kind: 'expense', accepted: true, d: 4, n: 'Typed name', c: 'uncat', v: 1, a: 'Everyday' }); render();
const rows = [...document.querySelectorAll('.dg .row')];
const mark = (name) => rows.find((r) => r.querySelector('.t').textContent === name).querySelector('.g');
const info = (el) => { const r = el.getBoundingClientRect(), cs = getComputedStyle(el), svg = el.querySelector('svg').getBoundingClientRect();
  return { cls: el.className, box: `${r.width}x${r.height}`, radius: cs.borderTopLeftRadius, bg: cs.backgroundColor, glyph: `${svg.width}x${svg.height}`, color: getComputedStyle(el.querySelector('svg')).color }; };
return { tiles: [...new Set(rows.map((r) => r.querySelector('.g').className))], grocery: info(mark('Supermarket')), netflix: info(mark('Netflix')), uncat: info(mark('Typed name')),
  fill2: getComputedStyle(document.querySelector('.app')).getPropertyValue('--fill2').trim() };"""

    @staticmethod
    def rgb(text):
        return [round(float(x) * (255 if 'srgb' in text else 1)) for x in re.findall(r'[\d.]+', text.split('(', 1)[1])[:3]]

    def test_recorded_rows_draw_the_root_identity_tile(self):
        for mode, surface, label in (('light', 255, 'rgb(0, 0, 0)'), ('dark', 0, 'rgb(255, 255, 255)')):
            mix, hex_value = TOKENS['tileMix'][mode], TOKENS['categories']['groceries'][mode]
            groceries = [int(hex_value[i:i + 2], 16) for i in (1, 3, 5)]
            with self.subTest(mode=mode):
                data = chrome_page(NAME, f'mode={mode}&pal=slate&view=recorded', self.MEASURE)
                self.assertEqual(sorted(data['tiles']), ['g tile', 'g tile logo', 'g tile neutral'])
                for key in ('grocery', 'netflix', 'uncat'):
                    self.assertEqual((data[key]['box'], data[key]['radius'], data[key]['glyph']), ('40x40', '13px', '22x22'), data[key])
                expected = [round(c * mix + surface * (1 - mix)) for c in groceries]
                for got, want in zip(self.rgb(data['grocery']['bg']), expected):
                    self.assertLessEqual(abs(got - want), 1, (data['grocery']['bg'], expected))
                self.assertEqual(data['uncat']['color'], label)


class MonthGridTests(unittest.TestCase):
    """C4. Root `.cal` and the root notes "Calendar tiles": 56 pt tiles (68 at xxL), a 30 pt disc in the item color, the weekday header in --label2,
    a planned day before today with no item is a dimmed inactive tile, and the selected tile is a toggle button with aria-pressed."""

    MEASURE = """const tile = (d) => document.querySelector(`.cal .c[data-day="${d}"]`);
const geo = () => ({ tile: tile(24).getBoundingClientRect().height, disc: tile(22).querySelector('.disc').getBoundingClientRect().width });
const L = geo();
const disc = getComputedStyle(tile(22).querySelector('.disc'));
const out = { L, wd: getComputedStyle(document.querySelector('.cal .wd')).color,
  discBg: disc.backgroundColor,
  past: { cls: tile(3).className, disabled: tile(3).disabled, pressed: tile(3).getAttribute('aria-pressed'), label: tile(3).getAttribute('aria-label'), bg: getComputedStyle(tile(3)).backgroundColor },
  pastWithItem: tile(2).className, future: tile(25).className,
  selected: [...document.querySelectorAll('.cal .c[aria-pressed="true"]')].map((el) => el.dataset.day),
  ariaSelected: document.querySelectorAll('.cal [aria-selected]').length };
tile(28).click(); out.afterClick = [...document.querySelectorAll('.cal .c[aria-pressed="true"]')].map((el) => el.dataset.day);
S.view = 'recorded'; render(); out.recordedPast = tile(4).className;
S.size = 'xxL'; render(); out.xxL = geo();
return out;"""

    def test_month_grid_follows_the_root_tile_rule(self):
        data = chrome_page(NAME, 'mode=light&pal=slate&view=planned&day=24', self.MEASURE)
        self.assertEqual(data['L'], {'tile': 56, 'disc': 30}, data)
        self.assertEqual(data['xxL'], {'tile': 68, 'disc': 34}, data)
        self.assertEqual(data['wd'], label2('light'))
        self.assertIn('color:var(--label2)', re.search(r'\n\.cal \.wd\{([^}]*)\}', (MOCKUPS / NAME).read_text()).group(1), 'the root header token')
        self.assertEqual(data['discBg'], 'rgb(229, 9, 20)', 'the Netflix disc keeps the brand color through --cc')
        self.assertEqual(data['past']['cls'], 'c past')
        self.assertTrue(data['past']['disabled'])
        self.assertIsNone(data['past']['pressed'])
        self.assertIn('past day', data['past']['label'])
        self.assertEqual(data['past']['bg'], 'rgba(0, 0, 0, 0)')
        self.assertNotIn('past', data['pastWithItem'])
        self.assertNotIn('past', data['future'])
        self.assertNotIn('past', data['recordedPast'], 'the past state belongs to the Planned view, as in root')
        self.assertEqual(data['selected'], ['24'])
        self.assertEqual(data['afterClick'], ['28'])
        self.assertEqual(data['ariaSelected'], 0, 'a button has no aria-selected state')


class TargetAndMotionTests(unittest.TestCase):
    """C5. A 44 pt hit area for every small control while the visible metrics follow visual-system.md; transitions read the root --mo-* tokens."""

    PROBE = """const fails = [], seen = {};
const probe = (sel, el) => {
  el.scrollIntoView({ block: 'center' });
  const r = el.getBoundingClientRect(), cx = r.left + r.width / 2, cy = r.top + r.height / 2;
  for (const [dx, dy] of [[0, -21], [0, 21], [-21, 0], [21, 0]]) { const hit = document.elementFromPoint(cx + dx, cy + dy); if (!hit || !el.contains(hit)) fails.push(`${sel} "${el.textContent.trim()}" ${dx},${dy}`); }
  seen[sel] = (seen[sel] || 0) + 1;
};
const all = (sel) => document.querySelectorAll(sel).forEach((el) => probe(sel, el));
const tracks = () => [...document.querySelectorAll('.seg')].map((s) => `${s.getBoundingClientRect().height}/${getComputedStyle(s).borderTopLeftRadius}`);
const out = {};
document.querySelector('.page').insertAdjacentHTML('afterbegin', '<p id="probe"><button type="button" class="btn-mini">Mini</button> <button type="button" class="btnf">Filled</button></p>');
all('.btn-mini'); all('.btnf'); out.btnf = `${Math.round(document.querySelector('.btnf').getBoundingClientRect().height * 100) / 100}/${getComputedStyle(document.querySelector('.btnf')).borderTopLeftRadius}`;
all('.viewseg .seg button'); out.main = tracks();
subscriptionPreset('found'); render(); all('.fnd .nsub .link');
document.querySelector('[data-found-dismiss]').click(); all('.sheet .sub .link');
subscriptionPreset('repeat'); render(); all('.seg.unit button'); out.repeat = tracks();
subscriptionPreset(''); RV.open = 'costs'; render(); all('.sv-per button'); all('.rd-seg button'); out.costs = tracks(); /* the radial plan moved from the page card into the Cost views sheet (WC-05) */
out.fails = fails; out.seen = seen;
return out;"""

    def test_small_controls_have_a_44_pt_hit_area_and_native_visible_metrics(self):
        for size in ('L', 'xxL'):
            with self.subTest(size=size):
                data = chrome_page(NAME, f'mode=light&pal=slate&view=planned&size={size}', self.PROBE)
                self.assertEqual(data['fails'], [], data)
                self.assertEqual(set(data['seen']), {'.btn-mini', '.btnf', '.viewseg .seg button', '.rd-seg button', '.fnd .nsub .link', '.sheet .sub .link', '.seg.unit button', '.sv-per button'})
                self.assertEqual(set(data['main'] + data['repeat'] + data['costs']), {'32/16px'}, data)
                self.assertEqual(data['btnf'], '34.33/17.17px')

    def test_transitions_read_the_root_motion_tokens(self):
        root = token_block('root-screens', ':root')
        mine = token_block(NAME[:-5], ':root')
        motion = {k: v for k, v in root.items() if k.startswith('--mo-')}
        self.assertTrue(motion)
        self.assertEqual({k: mine.get(k) for k in motion}, motion)
        css = '\n'.join(re.findall(r'<style[^>]*>(.*?)</style>', (MOCKUPS / NAME).read_text(), re.DOTALL))
        transitions = re.findall(r'transition(?:-duration)?\s*:\s*([^;}]+)', css)
        self.assertTrue(transitions)
        literal = [t for t in transitions if re.search(r'(?<![\w-])\.?\d+(?:\.\d+)?m?s\b', re.sub(r'var\([^)]*\)', '', t)) and t.strip() not in ('0s!important', 'none')]
        self.assertEqual(literal, [])
        self.assertIn('@media (prefers-reduced-motion:reduce)', css)


RUNTIME = ROOT / 'tools/tests/mockup_runtime.cjs'
# Names that the person typed or that come from a merchant stay as typed in Russian (docs/design/AGENTS.md, Copy).
TYPED = {'Rent', 'Internet', 'Weekly', 'groceries', 'Mobile', 'plan', 'YouTube', 'Premium', 'Duolingo', 'iCloud', 'Family', 'loan', 'Netflix', 'Spotify',
         'pass', 'Bank', 'Supermarket', 'Lunch', 'Taxi', 'Dinner', 'Market', 'Coffee', 'lunch', 'Pharmacy', 'Electricity', 'Account', 'Fuel', 'with',
         'friends', 'Brunch', 'Everyday', 'Cash', 'Antivirus', 'Domain', 'name', 'Typed', 'EUR', 'Cloud', 'backup', 'Parking'}


def calendar(script):
    """Run the calendar script in the Node DOM harness and return the last JSON line it prints."""
    source = (f"const {{loadMockup}} = require({json.dumps(str(RUNTIME))}); const app = loadMockup({json.dumps(str(MOCKUPS / NAME))}); "
              "const html = () => app.document.getElementById('stage').innerHTML; "
              # CSSOM values let the font-fit pass of the amount field run; no geometry is asserted.
              "Object.defineProperty(Object.getPrototypeOf(app.document), 'style', { get() { return this._style ||= {}; } }); "
              "app.run(\"globalThis.getComputedStyle = () => ({ fontSize: '48px' });\"); "
              "Object.getPrototypeOf(app.document).scrollTo = () => {}; " + script)  # the Recorded list scrolls to the selected day; no position is asserted here
    result = subprocess.run(['node', '-e', source], capture_output=True, text=True, timeout=60, check=False)
    if result.returncode:
        raise AssertionError(result.stderr + result.stdout)
    return json.loads(result.stdout.strip().splitlines()[-1])


def visible(markup):
    """The app-layer text and the accessible names and placeholders of one rendered state."""
    app = markup[markup.index('<div class="app'):]
    app = app[:app.rindex('<div class="foot">')] if '<div class="foot">' in app else app
    attrs = re.findall(r'(?:aria-label|placeholder|title)="([^"]*)"', app)
    text = re.sub(r'<svg[\s\S]*?</svg>', ' ', app)
    text = re.sub(r'<[^>]+>', ' ', text)
    return html.unescape(' '.join([text, *attrs]))


def english(text):
    return sorted({w for w in re.findall(r'[A-Za-z]{4,}', text) if w not in TYPED})


class LanguageTests(unittest.TestCase):
    """C6. Owner decision 2026-10-12: the calendar reads the shared `lang` key and shows EN and RU; Russian dates, plurals, and money; typed names stay."""

    STATES = """
const out = {};
const show = (key, setup) => { app.run(setup + '; render();'); out[key] = html(); };
app.run("S.lang = 'ru'");
show('planned', "S.view = 'planned'");
show('recorded', "S.view = 'recorded'");
for (const step of ['pick', 'found', 'form', 'filled', 'empty', 'invalid', 'trial', 'custom', 'repeat', 'failed', 'saved', 'discard']) show('add-' + step, `S.view = 'planned'; subscriptionPreset('${step}')`);
show('add-found-saved', "subscriptionPreset('found'); FOUND.on.add('backup'); FOUND.on.add('parking'); FOUND.saved = ['backup', 'parking']; S.add = 'saved'");
show('add-dismissed', "subscriptionPreset('found'); FOUND.off.add('electricity')");
show('add-search-none', "subscriptionPreset('pick'); PICK_Q = 'Zzz'");
show('detail-netflix', "subscriptionPreset(''); DETAIL = 'netflix'");
show('detail-internet', "DETAIL = 'internet'");
show('review', "DETAIL = null; RV.open = 'review'; RV.use.netflix = { answer: 'no', at: TODAY_ISO }");
show('costs', "RV.open = 'costs'; RV.per = 'month'; RV.off = ['Netflix']");
show('forecast-sub', "RV.open = 'costs'; FC.view = 'sub'; FC.sel = fcSubs().findIndex((x) => x.k === 1)");
show('forecast-month', "FC.view = 'month'; FC.sel = 1");
show('record', "RV.open = ''; FC.sel = -1; S.view = 'recorded'; recordAction('open')");
show('record-discard', "RECORD.amount = '5'; RECORD.state = 'discard'");
show('record-saved', "RECORD.state = 'form'; RECORD.name = 'Typed name'; recordAction('save')");
console.log(JSON.stringify(out));"""

    def test_every_russian_state_has_no_english_but_typed_names(self):
        states = calendar(self.STATES)
        self.assertEqual(len(states), 26)
        for key, markup in states.items():
            with self.subTest(state=key):
                self.assertEqual(english(visible(markup)), [], key)

    def test_russian_dates_plurals_and_money(self):
        data = calendar("""
app.run("S.lang = 'ru'; S.view = 'planned'; render();");
const q = (s) => app.document.querySelector(s);
const out = { hero: q('.hero').getAttribute('aria-label'), cap: q('.lead .cap').textContent, figs: app.document.querySelectorAll('.lead .figs .v').map((e) => e.textContent),
  wd: app.document.querySelectorAll('.cal .wd span').map((e) => e.textContent), day: q('[id="day-22"] .gh').textContent, tile: q('[data-day="22"]').getAttribute('aria-label'),
  title: q('.toolbar .ttl small').textContent, lang: q('.app').getAttribute('lang'), cost: q('.subcost .cap3').textContent };
app.run("RV.open = 'costs'; FC.view = 'sub'; FC.sel = fcSubs().findIndex((x) => x.k === 1); render();"); out.one = q('.fc-read').textContent;
app.run("S.weekStart = 'sunday'; render();"); out.sunday = app.document.querySelectorAll('.cal .wd span').map((e) => e.textContent);
out.offset = app.document.querySelectorAll('.cal .grid .c').findIndex((el) => el.dataset.day === '1');
console.log(JSON.stringify(out));""")
        self.assertEqual(data['hero'], '1 249,85 €')
        self.assertEqual(data['wd'], ['пн', 'вт', 'ср', 'чт', 'пт', 'сб', 'вс'])
        self.assertEqual(data['sunday'], ['вс', 'пн', 'вт', 'ср', 'чт', 'пт', 'сб'])
        self.assertEqual(data['offset'], 2, 'week start still moves 1 September to Tuesday in the Sunday grid')
        self.assertIn('сентябрь', data['cap'])
        self.assertIn('14 платежей', data['cap'], 'many')
        self.assertEqual(data['figs'], ['1 194,86 € · 12 позиций', '54,99 € · 2 позиции'], 'many and few')
        self.assertIn('1 списание', data['one'], 'one')
        self.assertIn('7 подписок', data['cost'])
        self.assertIn('вт, 22 сент.', data['day'])
        self.assertIn('22 сентября', data['tile'])
        self.assertIn('12,99 €', data['tile'])
        self.assertEqual(data['title'], 'сент. 2026')
        self.assertEqual(data['lang'], 'ru')

    def test_lang_key_round_trips_and_the_panel_switches_language(self):
        data = calendar("""
app.location.hash = '#lang=ru&weekStart=sunday'; app.run('readHash(); render();');
const out = { lang: app.run('S.lang'), hash: app.location.hash, ru: app.document.querySelector('[data-act="lang:ru"]').getAttribute('aria-pressed'),
  title: app.document.querySelector('.lead h1').textContent };
app.document.querySelector('[data-act="lang:en"]').click();
out.after = app.location.hash; out.en = app.document.querySelector('.lead h1').textContent;
app.location.hash = '#lang=xx'; app.run('readHash(); render();'); out.bad = app.run('S.lang');
console.log(JSON.stringify(out));""")
        self.assertEqual(data['lang'], 'ru')
        self.assertIn('lang=ru', data['hash'])
        self.assertIn('weekStart=sunday', data['hash'])
        self.assertEqual(data['ru'], 'true')
        self.assertEqual(data['title'], 'Предстоящие')
        self.assertIn('lang=en', data['after'])
        self.assertEqual(data['en'], 'Upcoming')
        self.assertEqual(data['bad'], 'en')

    def test_index_and_key_table_pass_lang_to_the_calendar(self):
        index = (ROOT / 'docs/design/index.html').read_text()
        entry = index[index.index("id: 'calendar'"):]
        self.assertIn('lang: s.lang', entry[:entry.index('\n  },')])
        self.assertIn('| `lang` | `en`, `ru` | root screens, calendar, card catalogs, widgets |', (ROOT / 'docs/design/README.md').read_text())


if __name__ == '__main__':
    unittest.main()
