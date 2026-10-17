"""The authorized native List header is simulated separately from root navigation titles."""
import unittest

from test_root_mockup_records import browser


class RootSpaceHeaderTests(unittest.TestCase):
    def test_all_root_variants_keep_one_header_after_the_title(self):
        for lang in ('en', 'ru'):
            with self.subTest(lang=lang):
                result = browser("""
const rows = [];
for (const scenario of ['default', 'hidden', 'empty', 'long', 'shared']) {
  if (scenario === 'shared') run("stSetSpaces('records');ST.space='family'");
  else run(`ST.space='personal';selectReviewScenario(${JSON.stringify(scenario === 'default' ? 'normal' : scenario)})`);
  for (const screen of run('Object.keys(SCREENS)')) {
    run(`UI.page=null;UI.sheet=null;S.screen=${JSON.stringify(screen)};render()`);
    const header = q('.root-space-header'), title = q('.trow');
    rows.push({scenario, screen, count:qa('.root-space-header').length,
      nested:!!q('.trow .spacebtn'), toolbar:!!q('.toolbar .spacebtn'),
      after:!!header && header.parentElement === title.parentElement &&
        [...header.parentElement.children].indexOf(header) === [...title.parentElement.children].indexOf(title)+1,
      action:header?.querySelector('button')?.dataset.action,
      label:header?.querySelector('button')?.getAttribute('aria-label'), expected:run('tr("Space") + ": " + T("space")')});
  }
}
console.log(JSON.stringify(rows));
""", lang)
                self.assertEqual(len(result), 25)
                for item in result:
                    with self.subTest(state=item):
                        self.assertEqual(item['count'], 1)
                        self.assertTrue(item['after'])
                        self.assertFalse(item['nested'])
                        self.assertFalse(item['toolbar'])
                        self.assertEqual(item['action'], 'space')
                        self.assertEqual(item['label'], item['expected'])

    def test_search_sheet_hides_header_and_close_restores_it(self):
        for lang in ('en', 'ru'):
            result = browser("""
run("S.screen='transactions';render()");click('search');
const during = {header:qa('.root-space-header').length, search:!!q('#search-query')};
click('close');const after = {header:qa('.root-space-header').length, label:q('.root-space-header button')?.getAttribute('aria-label')};
console.log(JSON.stringify({during,after,expected:run('tr("Space") + ": " + T("space")')}));
""", lang)
            self.assertEqual(result['during'], {'header': 0, 'search': True})
            self.assertEqual(result['after'], {'header': 1, 'label': result['expected']})

    def test_long_name_menu_keeps_checked_space_and_settings_command(self):
        for lang in ('en', 'ru'):
            result = browser("""
const name='A very long typed space name — Семейные расходы и накопления';
run(`stSpace().name=${JSON.stringify(name)};stSpace().seed=false;render()`);
const title=q('.root-space-header button')?.textContent;click('space');
const checked=q('[role="menuitemradio"][aria-checked="true"]');
const menu={count:qa('[role="menu"] button').length,checked:checked?.textContent,name};
click('st-open');const settings=!!q('[role="dialog"]');console.log(JSON.stringify({title,menu,settings}));
""", lang)
            self.assertIn(result['menu']['name'], result.get('title') or '')
            self.assertEqual(result['menu']['count'], 2)
            self.assertIn(result['menu']['name'], result['menu']['checked'])
            self.assertTrue(result['settings'])

    def test_root_action_uses_the_authorized_text_capsule_and_preserves_detail_indicator(self):
        result = browser("""
const root = q('.root-space-header .spacebtn');
const plain = !!root && !root.querySelector('.sf');
run("S.screen='planning';UI.page='sub-list';render()");
console.log(JSON.stringify({plain, detailIndicator:!!q('.trow .spacebtn .sf')}));
""")
        self.assertEqual(result, {'plain': True, 'detailIndicator': True})

    def test_pushed_page_retains_its_existing_context_menu(self):
        result = browser("""
run("S.screen='planning';UI.page='sub-list';render()");
console.log(JSON.stringify({header:qa('.root-space-header').length,context:qa('.trow .spacebtn').length}));
""")
        self.assertEqual(result, {'header': 0, 'context': 1})


if __name__ == '__main__':
    unittest.main()
