"""Regressions for the widget findings (W1 to W6) of the P2 design audit of 2026-10-12."""
import json
import pathlib
import re
import subprocess
import unittest

from test_mockup_design_audit_p1 import chrome_page

ROOT = pathlib.Path(__file__).resolve().parents[2]
MOCKUPS = ROOT / 'docs/design/mockups'
WIDGETS = MOCKUPS / 'widgets.html'
TOKENS = json.loads((ROOT / 'docs/design/color-tokens.json').read_text())


def alpha_color(base, alpha):
    """A token color at an alpha, in the form tools/color_tokens.py writes."""
    return 'rgba(%d,%d,%d,%s)' % (*(int(base[i:i + 2], 16) for i in (1, 3, 5)), f'{alpha:g}'.replace('0.', '.', 1) if alpha < 1 else f'{alpha:g}')


class ColorTokenSourceTests(unittest.TestCase):
    """rebuild-color-system 8.1-8.2: the widgets take their palettes and tokens from docs/design/color-tokens.json."""

    def test_removed_palette_selects_the_default_and_rewrites_the_address(self):
        out = run_widgets("""
            app.run('fitHeroes = () => {}; fitRows = () => {};');
            const out = { initial: app.run('S.pal') };
            app.location.hash = '#mode=light&pal=harbor'; app.run('readHash(); update();');  // the page start and the hashchange listener
            Object.assign(out, { pal: app.run('S.pal'), hash: app.location.hash, attr: app.document.querySelector('.app').getAttribute('data-pal') });
            app.location.hash = '#pal=graphite'; app.run('readHash();'); out.graphite = app.run('S.pal');
            console.log(JSON.stringify(out));
        """)
        data = json.loads(out.strip().splitlines()[-1])
        self.assertEqual(TOKENS['defaultPalette'], 'slate')
        self.assertEqual(data['initial'], 'slate')
        self.assertEqual(data['pal'], 'slate')
        self.assertIn('pal=slate', data['hash'])
        self.assertNotIn('harbor', data['hash'])
        self.assertEqual(data['attr'], 'slate')
        self.assertEqual(data['graphite'], 'graphite')

    def test_palette_list_follows_the_token_source(self):
        out = run_widgets("""
            app.run('renderPanel();');
            console.log(JSON.stringify({ pals: app.run('PALS'), acts: app.nodes.panel.querySelectorAll('[data-act^="pal:"]').map((b) => b.getAttribute('data-act')) }));
        """)
        data = json.loads(out.strip().splitlines()[-1])
        self.assertEqual(data['pals'], [[pid, p['name'], p['tint']['light']] for pid, p in TOKENS['palettes'].items()])
        self.assertEqual(data['acts'], ['pal:' + pid for pid in TOKENS['palettes']])

    def test_generated_region_matches_the_token_source(self):
        result = subprocess.run(['python3', str(ROOT / 'tools/color_tokens.py'), '--check', '--target', str(WIDGETS)], capture_output=True, text=True, check=False, timeout=60)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)

    def test_removed_tokens_and_palettes_are_gone(self):
        text = WIDGETS.read_text()
        for pattern in (r'--tint-text', r'--tint-lead', r'(?<![\w-])--deep\b', r'--cv-ink', r'86%,\s*#000', r'\b(?:harbor|lagoon|verdant|twilight|copper)\b', r'\.ink\b', r'--lead\b'):
            with self.subTest(pattern=pattern):
                self.assertIsNone(re.search(pattern, text, re.I), pattern)

    def test_standby_uses_the_dark_tokens_in_both_appearances(self):
        measure = """const w = document.querySelector('.sb:not(.night) .w'), cs = getComputedStyle(w);
return {label2: cs.getPropertyValue('--label2').trim(), pos: cs.getPropertyValue('--pos').trim(), tint: cs.getPropertyValue('--tint').trim()};"""
        expected = {'label2': alpha_color(TOKENS['system']['labelBase']['dark'], TOKENS['system']['label2Alpha']['dark']),
                    'pos': TOKENS['status']['pos']['dark'], 'tint': TOKENS['palettes']['graphite']['tint']['dark']}
        for mode in ('light', 'dark'):
            with self.subTest(mode=mode):
                self.assertEqual(chrome_page('widgets.html', f'mode={mode}&pal=graphite', measure), expected)


class TrendCueTests(unittest.TestCase):
    """rebuild-color-system D9 and DESIGN.md section 5: earlier periods in the neutral color; the current period in the tint keeps a heavier stroke and an end dot."""

    def test_current_period_keeps_a_heavier_stroke_and_an_end_dot(self):
        svg = run_widgets("console.log(app.run('trend(160, 60)'));")
        strokes = {color: float(width) for color, width in re.findall(r'<path d="M[^"]*" fill="none" stroke="var\((--[\w-]+)\)" stroke-width="([\d.]+)"', svg)}
        self.assertEqual(set(strokes), {'--neutral', '--tint'}, svg)
        self.assertGreater(strokes['--tint'], strokes['--neutral'])
        self.assertRegex(svg, r'<circle [^>]*fill="var\(--tint\)"')


class ListRowCountTests(unittest.TestCase):
    """W2: DESIGN.md §16 row counts at size L; the "N of M" count shares the caption line instead of a row of its own."""

    MEASURE = """return [...document.querySelectorAll('.w')].filter((w) => w.querySelector('.rows')).map((w) => {
  const box = w.getBoundingClientRect(), limit = box.bottom - parseFloat(getComputedStyle(w).paddingBottom);
  const rows = [...w.querySelectorAll('.row')].filter((r) => getComputedStyle(r).display !== 'none');
  const count = w.querySelector('[data-row-count]');
  const countBox = count && count.getBoundingClientRect();
  return {name: w.getAttribute('aria-label').split(',')[0], size: w.className.match(/w-([sml])/)[1],
    rows: rows.map((r) => r.querySelector('.t').textContent), inside: rows.every((r) => r.getBoundingClientRect().bottom <= limit + 0.5),
    count: count ? count.textContent : null, countVisible: !!(countBox && countBox.height > 0), countInCaption: !!(count && count.closest('.wc') && !count.closest('.wc').hasAttribute('data-row-count')),
    captions: w.querySelectorAll('.wc').length, label: w.getAttribute('aria-label')};
});"""

    def test_documented_rows_fit_at_size_l_in_both_appearances(self):
        for mode in ('light', 'dark'):
            with self.subTest(mode=mode):
                lists = {(x['name'], x['size']): x for x in chrome_page('widgets.html', f'mode={mode}&pal=slate&size=L', self.MEASURE)}
                upcoming, accounts, cash = lists[('Upcoming', 'm')], lists[('Accounts', 'm')], lists[('Cash flow', 'l')]
                self.assertEqual(upcoming['rows'], ['Weekly groceries', 'Music streaming', 'Rent'])
                self.assertEqual(accounts['rows'], ['Everyday', 'Savings', 'Lari account'])
                self.assertEqual(cash['rows'], ['Housing', 'Groceries', 'Eating out', 'Other'])
                for item, count in ((upcoming, '3 of 6 items'), (accounts, '3 of 4 accounts')):
                    self.assertEqual(item['count'], count)
                    self.assertTrue(item['countVisible'], f'{count} is visible')
                    self.assertTrue(item['countInCaption'], f'{count} shares the caption line')
                    self.assertIn(f'{count} shown', item['label'])
                    self.assertEqual(len(re.findall(r'\d+ of \d+ ', item['label'])), 1, 'one spoken count')
                for item in lists.values():
                    self.assertTrue(item['inside'], f"{item['name']} {item['size']}: rows inside the widget")
                self.assertIn('4 of 4 category groups shown', cash['label'])
                self.assertFalse(cash['countVisible'], 'a list that shows every item needs no count (§16)')


class StaleSmallBudgetBarTests(unittest.TestCase):
    """W3: DESIGN.md §16 drops the small Budget bar only at larger text; a stale caption must not squeeze it."""

    MEASURE = """const w = [...document.querySelectorAll('.home .w-s')].find((x) => x.getAttribute('aria-label').startsWith('Budget, '));
const box = w.getBoundingClientRect(), limit = box.bottom - parseFloat(getComputedStyle(w).paddingBottom);
const wc = w.querySelector('.wc'), bar = w.querySelector('.bar'), st = w.querySelector('.status');
return {bar: bar.getBoundingClientRect().height, caption: wc.getBoundingClientRect().height, line: parseFloat(getComputedStyle(wc).lineHeight),
  statusInside: st.getBoundingClientRect().bottom <= limit + 0.5, text: w.textContent};"""

    def test_bar_keeps_its_height_and_caption_keeps_two_lines(self):
        for mode in ('light', 'dark'):
            for look in ('color', 'tinted', 'clear'):
                for stale in (1, 0):
                    with self.subTest(mode=mode, look=look, stale=stale):
                        data = chrome_page('widgets.html', f'mode={mode}&pal=slate&look={look}&stale={stale}&size=L', self.MEASURE)
                        self.assertEqual(data['bar'], 8)
                        self.assertLessEqual(data['caption'], 2 * data['line'] + 0.5, 'caption within two lines')
                        self.assertTrue(data['statusInside'], 'the status line stays inside the widget')
                        self.assertEqual('Updated 08:12' in data['text'], bool(stale))


class TripHeroFigureTests(unittest.TestCase):
    """W5: DESIGN.md §16: the widget figure is the hero style (Geist Bold, tabular; 34 small, 36 medium) with the unit at about 0.6 in the caption color."""

    MEASURE = """return [...document.querySelectorAll('.home .w')].filter((w) => w.getAttribute('aria-label').startsWith('Trip, ')).map((w) => {
  const h = w.querySelector('.hero'); if (!h) return {size: w.className, hero: null, bigdays: !!w.querySelector('.bigdays')};
  const scaled = parseFloat(getComputedStyle(h).fontSize), last = h.lastElementChild.getBoundingClientRect().right;
  const fits = last <= w.getBoundingClientRect().right - parseFloat(getComputedStyle(w).paddingRight) + 0.5; h.style.fontSize = ''; const cs = getComputedStyle(h), base = parseFloat(cs.fontSize);
  const unit = h.querySelector('.unit'), us = unit && getComputedStyle(unit);
  const probe = document.createElement('i'); probe.style.color = 'var(--cap)'; w.appendChild(probe); const cap = getComputedStyle(probe).color; probe.remove();
  return {size: w.className.match(/w-([sml])/)[1], hero: h.textContent.replace(/\\s+/g, ' ').trim(), family: cs.fontFamily, weight: cs.fontWeight, numeric: cs.fontVariantNumeric,
    base, scale: scaled / base, fits, unitRatio: us ? parseFloat(us.fontSize) / base : null, unitColor: us ? us.color : null, cap, bigdays: !!w.querySelector('.bigdays')};
});"""

    def test_trip_figure_uses_the_hero_style_with_a_unit(self):
        for mode in ('light', 'dark'):
            with self.subTest(mode=mode):
                trips = {x['size']: x for x in chrome_page('widgets.html', f'mode={mode}&pal=slate&size=L', self.MEASURE)}
                self.assertEqual(set(trips), {'s', 'm'})
                for size, expected in (('s', 34), ('m', 36)):
                    t = trips[size]
                    self.assertIsNotNone(t['hero'], f'{size}: the trip figure is a hero')
                    self.assertFalse(t['bigdays'], f'{size}: no Title 2 figure')
                    self.assertEqual(t['hero'], '9 days to start')
                    self.assertTrue(t['family'].startswith('Geist'), t['family'])
                    self.assertEqual(t['weight'], '700')
                    self.assertIn('tabular-nums', t['numeric'])
                    self.assertEqual(t['base'], expected)
                    self.assertGreaterEqual(t['scale'], 0.7 - 1e-6, 'scales as one unit to at most 0.7')
                    self.assertTrue(t['fits'], f'{size}: the unit stays inside the content width')
                    self.assertAlmostEqual(t['unitRatio'], 0.58, places=2)
                    self.assertEqual(t['unitColor'], t['cap'])


def run_widgets(script):
    """Run a check against the real widget script in the minimal DOM; return stdout."""
    result = subprocess.run(['node', '-e', "const assert = require('node:assert/strict'); const {loadMockup} = require('./tools/tests/mockup_runtime.cjs'); "
                             "const app = loadMockup(process.argv[1]); " + script, str(WIDGETS)],
                            cwd=ROOT, capture_output=True, text=True, check=False, timeout=30)
    assert result.returncode == 0, result.stderr[-1500:]
    return result.stdout


class LockScreenAccessoryLabelTests(unittest.TestCase):
    """W4: DESIGN.md §16: each widget is one VoiceOver element with a full string; Lock Screen output follows the permission."""

    def test_each_accessory_is_one_element_with_a_full_string(self):
        run_widgets("""
            for (const stale of [false, true]) for (const hidden of [false, true]) for (const allowed of [false, true]) {
              app.run(`S.stale=${stale}; S.hidden=${hidden}; S.lockAmounts=${allowed};`);
              app.nodes.stage.innerHTML = app.run('lockBoard()');
              const amounts = allowed && !hidden, where = `stale=${stale} hidden=${hidden} allowed=${allowed}`;
              const parts = [...app.document.querySelectorAll('.inline'), ...app.document.querySelectorAll('.circ'), ...app.document.querySelectorAll('.rect')];
              assert.equal(parts.length, 5, where);
              const labels = parts.map((el) => {
                assert.equal(el.getAttribute('role'), 'img', `${el.attributes.class} has one accessible element (${where})`);
                const label = el.getAttribute('aria-label');
                assert.ok(label && label.length > 12, `${el.attributes.class} label: ${label}`);
                assert.ok(/^(Budget|Upcoming)\\b/.test(label), label);
                for (const child of el.children) assert.equal(child.getAttribute('aria-hidden'), 'true', `${el.attributes.class} hides its drawn parts (${where})`);
                return label.replace(/\\u00a0/g, ' ');  // a number keeps its noun on one line (WC-15)
              });
              const [inline, circBudget, circUpcoming, rect, rect2] = labels;
              assert.ok(circUpcoming.includes('1 planned this week'), circUpcoming);  // the drawn count: Sat 26 Sep is the one item left in the week of Thu 24 Sep
              for (const l of [inline, circBudget, rect]) assert.ok(l.includes('6 days left'), l);
              if (amounts) {
                for (const l of [inline, circBudget, rect]) assert.ok(l.includes('€107.72'), l);
                assert.ok(/over by about €107\\.72/i.test(rect), rect);
                assert.ok(rect2.includes('Weekly groceries') && rect2.includes('€45.00') && rect2.includes('Saturday 26 September'), rect2);
              } else {
                for (const l of labels) assert.ok(!/€|₾|Weekly groceries|Music streaming|ahead|over|Personal/i.test(l), `generic output exposes: ${l}`);
                assert.ok(rect2.includes('Saturday 26 September'), rect2);
              }
              for (const l of [rect, rect2]) assert.equal(l.includes('Updated 08:12'), stale, l);
            }
        """)


# Typed names stay as typed (docs/design/AGENTS.md): accounts and planned items of the fixture, the app name, and currency codes.
TYPED = ('Everyday', 'Savings', 'Lari', 'account', 'Cash', 'Weekly', 'groceries', 'Music', 'streaming', 'Rent', 'Internet', 'Mobile', 'plan')


def no_english(text, allow_extra=()):
    allow = {'EUR', 'GEL', 'Veyrandi', *TYPED, *allow_extra}
    return [w for w in re.findall(r'[A-Za-z]{4,}', text) if w not in allow]


class RussianWidgetsTests(unittest.TestCase):
    """W6 (owner decision 2026-10-12): widgets read the shared lang key and keep EN and RU for every visible string and label."""

    APP_TEXT = r"""
        const appHTML = () => {
          const html = app.nodes.stage.innerHTML;
          const start = html.indexOf('<div class="app');
          return html.slice(start).replace(/<h3>[\s\S]*?<\/h3>/g, '').replace(/<span class="[^"]*\brv\b[^"]*">[^<]*<\/span>/g, '');
        };
        const decode = (s) => s.replace(/&quot;/g, '"').replace(/&lt;/g, '<').replace(/&gt;/g, '>').replace(/&amp;/g, '&');
        const visible = (html) => decode(html.replace(/<[^>]*>/g, ' ')).replace(/[ \t\n]+/g, ' ');
        const attrs = (html) => [...html.matchAll(/(?:aria-label|title)="([^"]*)"/g)].map((m) => decode(m[1])).join(' | ');
        app.run('fitHeroes = () => {}; fitRows = () => {};');
    """

    def test_lang_key_round_trips_and_has_a_panel_control(self):
        run_widgets("""
            app.location.hash = '#mode=dark&lang=ru&pal=sage';
            app.run('readHash();');
            assert.equal(app.run('S.lang'), 'ru');
            app.run('writeHash();');
            assert.equal(new URLSearchParams(app.location.hash.split('#')[1]).get('lang'), 'ru');
            app.location.hash = '#lang=fr'; app.run('readHash();');
            assert.equal(app.run('S.lang'), 'en', 'an unknown language falls back to English');
            app.run('renderPanel();');
            const acts = app.nodes.panel.querySelectorAll('[data-act]').map((b) => b.getAttribute('data-act'));
            assert.ok(acts.includes('lang:en') && acts.includes('lang:ru'), acts.join(','));
        """)

    def test_no_english_remains_in_the_russian_app_layer(self):
        out = run_widgets(self.APP_TEXT + """
            const texts = [];
            for (const hidden of [false, true]) for (const lock of [false, true]) for (const stale of [false, true]) for (const size of ['L', 'xxL']) for (const look of ['color', 'tinted']) {
              app.run(`S.lang='ru'; S.hidden=${hidden}; S.lockAmounts=${lock}; S.stale=${stale}; S.size='${size}'; S.look='${look}'; render();`);
              const html = appHTML();
              assert.ok(/<div class="app[^>]*lang="ru"/.test(html), 'the app layer declares its language');
              texts.push({key: `hidden=${hidden} lock=${lock} stale=${stale}`, text: visible(html) + ' | ' + attrs(html)});
            }
            console.log(JSON.stringify(texts));
        """)
        for item in json.loads(out):
            with self.subTest(state=item['key']):
                self.assertEqual(no_english(item['text']), [], item['text'][:400])

    def test_russian_formats_money_dates_plurals_and_caption_order(self):
        out = run_widgets(self.APP_TEXT + """
            app.run(`S.lang='ru'; S.hidden=false; S.lockAmounts=true; S.stale=false; S.size='L'; render();`);
            const shown = visible(appHTML()), labels = attrs(appHTML());
            app.run(`S.hidden=true; render();`);
            const hidden = visible(appHTML());
            const plural = app.run("[1, 2, 5, 11, 21].map((n) => plural(n, 'days')).join(',')");
            console.log(JSON.stringify({shown, labels, hidden, plural}));
        """)
        data = json.loads(out)
        nb = '\u00a0'
        shown, labels = data['shown'], data['labels']
        for fragment in (f'3{nb}410,00{nb}€', f'≈{nb}+2{nb}076{nb}€ с{nb}авг.', f'11{nb}855,00{nb}€', f'2{nb}350,00{nb}₾ · Банк'):  # RU money: digits, comma, then the symbol
            self.assertIn(fragment, shown)
        self.assertIn(f'разница плюс около 2{nb}031,78{nb}€ за сентябрь', labels)
        # A Russian number keeps its noun on the same line (no-break space); compare the words with plain spaces.
        shown, labels = shown.replace(nb, ' '), labels.replace(nb, ' ')
        for fragment in ('сб, 26 сент. · запланировано', 'чт, 24 сент.', '3–9 окт.',  # Intl ru-RU dates
                         '9 дней до начала', 'Остальные 4 категории', '4 счёта', '3 подписки', 'ещё 6 дн.',  # plural forms
                         'сент. · Разница', 'Ближайшие 14 дней · Личное · 3 из 6 платежей', 'Курсы на 24 сент. · Личное · 3 из 4 счетов',  # §16: period, then space, then count
                         'Weekly groceries', 'Everyday', 'Lari account'):  # typed names stay
            self.assertIn(fragment, shown)
        for fragment in ('Предстоящие платежи, Личное', 'суббота, 26 сентября', 'Предстоящие платежи, 1 платёж на этой неделе', 'осталось 6 дней'):
            self.assertIn(fragment, labels)
        self.assertRegex(data['hidden'], f'••••[ {nb}]€')
        self.assertNotIn('€••••', data['hidden'])
        self.assertEqual(data['plural'], 'день,дня,дней,дней,день')

    def test_design_index_passes_the_language_to_widgets(self):
        script = ("const {loadMockup} = require('./tools/tests/mockup_runtime.cjs'); const index = loadMockup('docs/design/index.html'); "
                  "index.run(\"S.lang = 'ru'\"); console.log(index.run(\"mockupHash('widgets')\"));")
        out = subprocess.run(['node', '-e', script],
                             cwd=ROOT, capture_output=True, text=True, check=True, timeout=30).stdout
        self.assertEqual(re.search(r'lang=(\w+)', out).group(1), 'ru')


if __name__ == '__main__':
    unittest.main()
