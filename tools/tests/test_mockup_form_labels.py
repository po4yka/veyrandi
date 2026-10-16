"""Form and settings labels of the root mockup (DESIGN.md section 11, 2026-10-15): a label wraps between words and never inside a word, and one word wider than its row shrinks instead of breaking or overflowing."""
import re
import unittest

from test_root_mockup_signature import MOCKUP, chrome_cases

SIZES = ('xxL', 'ax3', 'ax5')
LANGS = ('ru', 'en')

# One page of Chrome opens every grouped form and page in turn and measures each label: a word whose line boxes sit on two lines, and a label whose text reaches past the content box of its row.
MEASURE = r"""
function measureLabels() {
  const out = {broken: [], overflow: [], n: 0, labels: []};
  document.querySelectorAll('.app .grp .cell .k').forEach((k) => {
    if (!k.getClientRects().length) return;
    out.n++; out.labels.push(k.textContent.trim());
    const walker = document.createTreeWalker(k, NodeFilter.SHOW_TEXT);
    let node;
    while ((node = walker.nextNode())) {
      for (const m of node.textContent.matchAll(/[\p{L}\p{N}]{2,}/gu)) {
        const r = document.createRange(); r.setStart(node, m.index); r.setEnd(node, m.index + m[0].length);
        const rects = [...r.getClientRects()].filter((q) => q.width > 0);
        if (rects.some((p) => rects.some((q) => Math.abs((p.top + p.bottom) / 2 - (q.top + q.bottom) / 2) > 0.5 * Math.min(p.height, q.height)))) out.broken.push(m[0] + ' | ' + k.textContent.trim());
      }
    }
    const cell = k.closest('.cell'), c = cell.getBoundingClientRect(), cs = getComputedStyle(cell);
    const right = c.right - parseFloat(cs.paddingRight), left = c.left + parseFloat(cs.paddingLeft);
    const range = document.createRange(); range.selectNodeContents(k);
    const rects = [...range.getClientRects()];
    if (Math.max(...rects.map((q) => q.right), 0) > right + 0.5 || Math.min(...rects.map((q) => q.left), 1e9) < left - 0.5) out.overflow.push(k.textContent.trim());
  });
  return out;
}
const res = {};
const tryOpen = (name, fn) => {
  try { fn(); } catch (e) { res[name] = 'ERR ' + e.message; return; }
  const m = measureLabels();
  if (m.n) res[name] = m;
  try { closeSheet(true); } catch (e) {}
  UI.page = null; UI.sheet = null; render();
};
"""


def life_actions(html):
    """Every action name of the life and capital forms (a==='name' in the LF block)."""
    start = html.index('const LF={by:{}')
    return sorted(set(re.findall(r"\ba==='([a-z-]+)'", html[start:start + 200000])))


def open_all_forms(html):
    lines = []
    for kind in ('goal', 'debt', 'position', 'asset', 'job', 'business', 'list', 'habit', 'item'):
        lines.append(f"tryOpen('lf:{kind}:new', () => lfOpen('{kind}'));")
        lines.append(f"{{ const rec = lfRows('{kind}')[0]; if (rec) {{ tryOpen('lf:{kind}:edit', () => lfOpen('{kind}', rec.id));")
        lines += [f"tryOpen('lf:{kind}:{a}', () => lfOpen('{kind}', rec.id, '{a}'));" for a in life_actions(html)]
        lines.append('} }')
    for mode in ('apply-scenario', 'choose', 'compare', 'cost', 'milestone', 'option', 'scenario', 'status'):
        lines.append(f"for (const p of plnList().slice(0, 6)) tryOpen('px:{mode}:' + p.type, () => pxOpen('{mode}', p.id));")
    for mode in ('basis', 'buy', 'challenge', 'check', 'decide', 'extend', 'return', 'review', 'rule', 'share', 'snippet', 'tiers', 'wallet'):
        lines.append(f"tryOpen('pd:{mode}', () => pdOpen('{mode}'));")
    lines.append("tryOpen('wb', () => wbOpen(null));")
    lines.append("tryOpen('st:root', () => ACTION_HANDLERS['st-open']('', null));")
    lines.append("for (const key of Object.keys(ST_PAGES)) { if (['root', 'role', 'invite', 'notifLead', 'notifTime'].includes(key)) continue; tryOpen('st:' + key, () => { ACTION_HANDLERS['st-open']('', null); ACTION_HANDLERS['st-page'](key, null); }); }")
    pages = ['lf-hub', 'lf-capital', 'lf-allocation', 'lf-wishlist', 'lf-list:goal', 'lf-list:job', 'pd-hub', 'pd-waiting', 'pd-rules', 'pd-system', 'pd-recipe', 'pd-patterns', 'pd-reviews', 'pd-challenges', 'pd-records',
             'sa-hub', 'sa-facts', 'sa-sources', 'sa-profiles', 'sa-privacy', 'sa-context', 'cn-hub', 'cn-catalog', 'cn-schema', 'cn-api', 'pax-hub', 'pax-cards', 'pax-mandates', 'pax-outcomes', 'pax-disputes', 'ai', 'au-funding']
    lines.append("for (const key of %r) tryOpen('pg:' + key, () => { UI.sheet = null; UI.page = key; render(); });" % pages)
    return '\n'.join(lines)


class FormLabelWrapTests(unittest.TestCase):
    def test_label_rules_never_break_inside_a_word(self):
        css = MOCKUP.read_text(encoding='utf-8')
        key = next(line for line in css.splitlines() if line.startswith('.grp .cell .k{'))
        self.assertIn('overflow-wrap:normal', key)
        self.assertIn('hyphens:none', key)
        self.assertIn('min-width:min-content', key)
        self.assertNotIn('break-word', key)
        self.assertNotIn('hyphens:auto', key)
        self.assertNotRegex(css, r"\.cell \.k\{[^}]*overflow-wrap:anywhere", 'no section may override the label rule')
        self.assertIn('function fitLabels()', css)

    def test_every_grouped_form_and_settings_page_keeps_each_word_whole_and_inside_its_row(self):
        html = MOCKUP.read_text(encoding='utf-8')
        script = MEASURE + open_all_forms(html) + '\nreturn res;'
        cases = [(f'screen=capital&lang={lang}&size={size}&frame=1&motion=reduced', '', script) for size in SIZES for lang in LANGS]
        results = chrome_cases(cases, wait=800, budget=30000)
        for (size, lang), result in zip([(s, l) for s in SIZES for l in LANGS], results):
            with self.subTest(size=size, lang=lang):
                self.assertIsInstance(result, dict, result)
                forms = {name: v for name, v in result.items() if isinstance(v, dict)}
                self.assertGreaterEqual(len(forms), 120, 'the sweep must reach the forms')
                self.assertGreaterEqual(sum(v['n'] for v in forms.values()), 800)
                labels = {label for v in forms.values() for label in v['labels']}
                self.assertIn('Сумма основного долга' if lang == 'ru' else 'Principal amount', labels)
                self.assertEqual({name: v['broken'] for name, v in forms.items() if v['broken']}, {}, 'a word is broken inside the word')
                self.assertEqual({name: v['overflow'] for name, v in forms.items() if v['overflow']}, {}, 'a label reaches past its row')


# R3B-20: at xxL the label and the value of a form row share the row by content; at AX sizes the value goes under the label. The label may use the whole row width.
ROW = r"""
const rows = [...document.querySelectorAll('.app .preview-sheet .grp .cell.fcell')].filter((c) => c.getClientRects().length).map((c) => {
  const k = c.querySelector('.k').getBoundingClientRect(), v = c.querySelector('.v').getBoundingClientRect(), r = c.getBoundingClientRect(), cs = getComputedStyle(c);
  const room = r.width - parseFloat(cs.paddingLeft) - parseFloat(cs.paddingRight);
  return {label: c.querySelector('.k').textContent.trim(), labelShare: k.width / room, valueWidth: v.width, sameLine: v.top < k.bottom - 1, overlap: v.left < k.right - 0.5 && v.top < k.bottom - 1};
});
return rows;
"""


class FormLabelRowShareTests(unittest.TestCase):
    def rows(self, size, lang):
        return chrome_cases([(f'screen=capital&lang={lang}&size={size}&frame=1&motion=reduced', "lfOpen('job', lfRows('job')[0].id, 'shift')", ROW)], wait=800)[0]

    def test_at_xxl_a_long_label_may_use_the_whole_row_and_a_short_label_shares_the_row_with_its_value(self):
        rows = {r['label']: r for r in self.rows('xxL', 'ru')}
        long = rows['Неоплачиваемый перерыв · минут']
        self.assertGreater(long['labelShare'], 0.52, 'the label is not held to half of the row')
        self.assertFalse(long['sameLine'], 'no room beside a long label, so the value goes under it')
        self.assertFalse(any(r['overlap'] for r in rows.values()))
        short = rows['Начало']
        self.assertTrue(short['sameLine'], 'a short label shares its row with the value')
        self.assertGreater(short['valueWidth'], 60)

    def test_at_ax5_the_value_goes_under_the_label_and_the_label_has_the_whole_row(self):
        rows = self.rows('ax5', 'ru')
        self.assertTrue(rows)
        self.assertFalse(any(r['sameLine'] for r in rows), 'the value goes under the label at an accessibility size')
        self.assertGreater(max(r['labelShare'] for r in rows), 0.52)


if __name__ == '__main__':
    unittest.main()
