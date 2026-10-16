"""A space shows only its own data on every root screen (DESIGN.md sections 8 and 12). Template and event checks only."""
import unittest

from test_root_mockup_records import browser

LANGS = ('en', 'ru')

# Drives the real setup flow: Personal then holds the created account only (no demo records). It is still the Personal space.
FRESH_PERSONAL = """
run("stPanel('setup');render()"); click('st-setup-cur:EUR'); click('st-setup-next');
type('st-name','Pocket'); click('st-setup-next'); type('st-balance','1000.00'); click('st-setup-next');
run('stSetupFinish()'); click('close');
"""

OPEN = {
    'family': "run(\"stSetSpaces('records');ST.space='family';UI.page=null;UI.sheet=null\");",
    'home': "run(\"stSetSpaces('persisted');ST.space='home';UI.page=null;UI.sheet=null\");",
}

# What the Personal demo space holds: record, plan, and subscription ids, names, and the Personal-only entry points.
PERSONAL = """
const personal = run(`(() => {
  const names = new Set(), ids = new Set();
  const addName = (v) => { if (v) { names.add(v); names.add(tr(v)); } };
  D.ledger.forEach((r) => { ids.add(r.id); addName(r.title); });
  D.accounts.forEach((a) => addName(a.n));
  D.investments.forEach((a) => addName(a.n));
  D.debts.forEach((a) => addName(a.n));
  D.subs.forEach((s) => { ids.add(s.id); ids.add('sub-' + s.id); addName(s.n); });
  D.upcoming.forEach((u) => { ids.add(u.planId); addName(u.n); });
  OCC.seeds.forEach((p) => { ids.add(p.id); addName(p.name); });
  plnList().forEach((p) => { ids.add(p.id); addName(p.name); });
  return JSON.stringify({ names: [...names], ids: [...ids] });
})()`);
const PERSONAL = JSON.parse(personal);
/* The Laptop plan card, its page route, and the Personal facts stay Personal. A shared space owns its work-time comparison (insight-page:worktime) and its purchase decisions (pd-*, owner decisions 2026-10-16); test_root_mockup_space_decisions.py checks that they hold the space's own data. */
const ACTIONS = ['sa-hub', 'insight-page:laptop', 'wb-open'];
const COPY = ['Personal facts', 'Laptop plan'].flatMap((c) => [c, run('tr(' + JSON.stringify(c) + ')')]);
"""

SCAN = """
const own = JSON.parse(run(`(() => { const sp = stSpace(); const names = new Set();
  recSpaceRecords(sp).forEach((r) => { names.add(payeeOf(r)); names.add(r.title); names.add(tr(r.title || '')); });
  (sp.accounts || []).forEach((a) => { names.add(a.name); names.add(tr(a.name)); });
  if (ST.personalSetup) names.add(ST.personalSetup.name);
  return JSON.stringify({ names: [...names].filter(Boolean), ids: recSpaceRecords(sp).map((r) => r.id) }); })()`));
const GENERIC = ['Cash', run('tr("Cash")')]; /* the Personal account name is also a word of shared copy ("Cash flow") */
const personalNames = PERSONAL.names.filter((n) => !own.names.includes(n) && !GENERIC.includes(n));
const personalIds = PERSONAL.ids.filter((i) => !own.ids.includes(i));
const word = (text, name) => { const at = text.indexOf(name); if (at < 0) return false; const before = text[at - 1] || ' ', after = text[at + name.length] || ' ';
  return !/[\\p{L}\\p{N}]/u.test(before) && !/[\\p{L}\\p{N}]/u.test(after) || word(text.slice(at + name.length), name); };
const leaks = [];
for (const [hidden, screen] of [false, true].flatMap((h) => run('Object.keys(SCREENS)').map((s) => [h, s]))) {
  run(`UI.page = null; UI.sheet = null; hiddenAmounts = ${hidden}; S.screen = ${JSON.stringify(screen)}; render()`);
  const where = screen + (hidden ? ' (amounts hidden)' : '');
  const stage = page.document.getElementById('stage');
  const text = stage.textContent, actions = [];
  const visit = (node) => node.children.forEach((c) => { const a = c.getAttribute('data-action'); if (a) actions.push(a); visit(c); });
  visit(stage);
  for (const name of personalNames) if (word(text, name)) leaks.push(where + ': name ' + name);
  for (const c of COPY) if (text.includes(c)) leaks.push(where + ': copy ' + c);
  for (const a of actions) {
    if (ACTIONS.includes(a)) leaks.push(where + ': action ' + a);
    for (const part of a.split(':')) if (personalIds.includes(part)) leaks.push(where + ': id ' + a);
  }
}
console.log(JSON.stringify({ screens: run('Object.keys(SCREENS)'), leaks }));
"""


class SpacePrivacyTests(unittest.TestCase):
    maxDiff = None

    def test_a_non_personal_space_shows_no_personal_data_on_any_root_screen(self):
        for lang in LANGS:
            for space, opener in OPEN.items():
                with self.subTest(lang=lang, space=space):
                    data = browser(opener + PERSONAL + SCAN, lang)
                    self.assertGreaterEqual(len(data['screens']), 5, data['screens'])
                    self.assertEqual(data['leaks'], [], f'{space} ({lang}) shows Personal data')

    def test_family_keeps_its_own_records_and_reports(self):
        data = browser(OPEN['family'] + """
const text = (screen) => { run(`UI.page = null; S.screen = ${JSON.stringify(screen)}; render()`); return page.document.getElementById('scroll').textContent; };
console.log(JSON.stringify({ transactions: text('transactions'), analytics: text('analytics') }));
""")
        self.assertIn('Shared top-up', data['transactions'])
        self.assertIn('Cash flow', data['analytics'])
        self.assertIn('Categories', data['analytics'])

    def test_personal_after_setup_keeps_the_personal_entry_points(self):
        # The gate is the space, not the demo records: the Personal space keeps its facts, comparison, and purchase routes.
        data = browser(FRESH_PERSONAL + """
const actionsOf = (hidden) => { run(`UI.page = null; hiddenAmounts = ${hidden}; S.screen = 'analytics'; render()`);
  const out = []; const visit = (n) => n.children.forEach((c) => { const a = c.getAttribute('data-action'); if (a) out.push(a); visit(c); }); visit(page.document.getElementById('stage')); return out; };
const shown = actionsOf(false), hidden = actionsOf(true);
console.log(JSON.stringify({ facts: shown.includes('sa-hub'), reviews: shown.includes('pd-reviews'), laptop: shown.includes('insight-page:laptop'), hiddenFacts: hidden.includes('sa-hub') }));
""")
        self.assertEqual(data, {'facts': True, 'reviews': True, 'laptop': True, 'hiddenFacts': True})

    def test_personal_with_records_still_offers_its_own_entry_points(self):
        # Guard against a gate that removes the Personal facts for the Personal space itself.
        data = browser("""
run("S.screen = 'analytics'; UI.page = null; render()");
const actions = []; const visit = (n) => n.children.forEach((c) => { const a = c.getAttribute('data-action'); if (a) actions.push(a); visit(c); });
visit(page.document.getElementById('stage'));
console.log(JSON.stringify({ facts: actions.includes('sa-hub'), reviews: actions.includes('pd-reviews'), patterns: actions.includes('pd-patterns') }));
""")
        self.assertEqual(data, {'facts': True, 'reviews': True, 'patterns': True})


if __name__ == '__main__':
    unittest.main()
