"""RU application copy and locale formatting retain canonical demo identities."""
import json
import os
import pathlib
import subprocess
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
MOCKUP = pathlib.Path(os.environ.get('MOCKUP_PATH', ROOT / 'docs/design/mockups/root-screens.html'))
RUNTIME = ROOT / 'tools/tests/mockup_runtime.cjs'


def browser(script):
    source = f"const {{loadMockup}} = require({json.dumps(str(RUNTIME))}); const page = loadMockup({json.dumps(str(MOCKUP))}); page.run(\"S.lang = 'ru'; render()\"); {script}"
    result = subprocess.run(['node', '-e', source], capture_output=True, text=True, timeout=20)
    if result.returncode:
        raise AssertionError(result.stderr + result.stdout)
    return json.loads(result.stdout)


class RootMockupLocalizationTests(unittest.TestCase):
    def test_all_roots_localize_copy_dates_aria_and_currency(self):
        data = browser("""
const screens = {};
for (const name of ['overview','transactions','planning','capital','analytics']) {
 page.run(`S.screen = '${name}'; render()`);
 const app = page.document.querySelector('.app');
 screens[name] = {text:app.textContent, lang:app.getAttribute('lang'), labels:[...app.querySelectorAll('[aria-label]')].map(x => x.getAttribute('aria-label'))};
}
console.log(JSON.stringify({screens, currency:page.run('fmt(-1378.22)'), ledger:page.run('D.ledger[0]')}));
""")
        for name, root in data['screens'].items():
            self.assertEqual(root['lang'], 'ru', name)
            self.assertIn('сент', root['text'].lower(), name)
            for english in ('Difference', 'All accounts', 'Net worth', 'Remaining', 'Search records', 'What changed', 'Income', 'Expense', 'Previous period', 'Select a week'):
                self.assertNotIn(english, root['text'] + ' '.join(root['labels']), name)
        self.assertIn('1\xa0378,22', data['currency'])
        self.assertIn('€', data['currency'])
        self.assertEqual(data['ledger']['title'], 'Salary')
        self.assertEqual(data['ledger']['date'], '2026-09-01')

    def test_search_and_filters_keep_keys_but_use_russian_category_names(self):
        data = browser("""
page.run("S.screen = 'transactions'; render()");
page.document.querySelector('[data-action="filters"]').click();
page.document.querySelector('[role="dialog"] [data-action="filter:Category"]').click();
const filter = page.document.querySelector('[role="dialog"]').textContent;
page.document.querySelector('[data-action="set-filter:Category:Groceries"]').click();
const selected = page.document.querySelector('[data-action="filter:Category"]').textContent;
page.document.querySelector('[data-action="clear-search"]').click();
page.document.querySelector('[data-action="search"]').click();
const search = page.document.querySelector('[role="dialog"]').textContent;
page.document.getElementById('search-query').value = 'продукты';
page.document.querySelector('[data-action="apply-search"]').click();
page.document.querySelector('[data-action="record:groceries-2"]').click();
console.log(JSON.stringify({filter, selected, search, detail:page.document.getElementById('scroll').textContent, ids:page.run('filteredRecords().map(x => x.id)')}));
""")
        self.assertIn('Продукты', data['filter'])
        self.assertIn('Продукты', data['selected'])
        self.assertIn('Поиск', data['search'])
        self.assertEqual(data['ids'], ['groceries-2', 'groceries-6', 'groceries-9', 'groceries-13', 'market', 'supermarket'])
        self.assertIn('2 сент', data['detail'])
        self.assertIn('Supermarket', data['detail'])
        self.assertIn('Продукты', data['detail'])
        self.assertNotIn('Read-only', data['detail'])

    def test_saved_entry_supports_locale_grouping_and_preserves_user_name(self):
        data = browser("""
page.document.querySelector('[data-action="add"]').click();
const chooser = page.document.querySelector('[role="dialog"]').textContent;
page.document.querySelector('[data-action="entry:Expense"]').click();
const form = page.document.querySelector('[role="dialog"]').textContent;
page.document.querySelector('[data-action="entry-save"]').click();
const error = page.document.getElementById('rec-why').textContent;
page.document.getElementById('entry-payee').value = 'Мой кофе <b>';
page.document.getElementById('entry-amount').value = '1\u00a0234,56';
page.document.getElementById('entry-date').value = '2026-09-24';
page.document.querySelector('[data-action="entry-save"]').click();
const dialog = page.document.querySelector('[role="dialog"]');
console.log(JSON.stringify({chooser, form, error, review:dialog.textContent, injected:dialog.querySelector('b') !== null, invalid:page.run("amountMinor('1 2 34,56')"), ledgerCount:page.run('D.ledger.length')}));
""")
        for key in ('chooser', 'form', 'error', 'review'):
            self.assertNotIn('Expense', data[key])
            self.assertNotIn('Enter a', data[key])
        self.assertIn('Получатель', data['form'])
        self.assertIn('Мой кофе <b>', data['review'])
        self.assertIn('1\xa0234,56', data['review'])
        self.assertIn('24 сент', data['review'])
        self.assertIn('Сохранено', data['review'])
        self.assertFalse(data['injected'])
        self.assertIsNone(data['invalid'])
        self.assertEqual(data['ledgerCount'], 24, 'the saved record joins the ledger')

    def test_details_customization_privacy_and_ai_are_localized(self):
        data = browser("""
const views = {};
page.document.querySelector('[data-action="customize"]').click(); views.customize = page.document.querySelector('[role="dialog"]').textContent;
page.document.querySelector('[data-action="close"]').click();
page.run("S.screen = 'planning'; render()");
page.document.querySelector('[data-action="budget-scope"]').click(); views.budget = page.document.querySelector('[role="dialog"]').textContent;
page.document.querySelector('[data-action="close"]').click();
page.document.querySelector('[data-action="cover:transport"]').click(); views.cover = page.document.querySelector('[role="dialog"]').textContent;
page.document.querySelector('[data-action="close"]').click();
page.run("S.screen = 'capital'; render()"); page.document.querySelector('[data-action="capital-snapshots"]').click(); views.snapshots = page.document.querySelector('[role="dialog"]').textContent;
page.document.querySelector('[data-action="close"]').click();
page.run("S.screen = 'analytics'; render()"); page.run("ST.ai.route = 'device'; AIR.sync = true"); page.document.querySelector('[data-action="ai"]').click(); page.document.querySelector('[data-action="ai-example"]').click(); views.ai = page.document.getElementById('scroll').textContent;
page.document.getElementById('ai-query').value = 'Что изменилось?'; page.document.querySelector('[data-action="ai-submit"]').click(); views.unavailable = page.document.getElementById('scroll').textContent;
page.document.querySelector('[data-action="ai-back"]').click(); page.document.querySelector('[data-action="more"]').click(); page.document.querySelector('[data-action="privacy"]').click(); views.private = page.document.getElementById('scroll').textContent;
console.log(JSON.stringify(views));
""")
        expected = {'customize':'Настроить обзор', 'budget':'бюджет', 'cover':'Конверт', 'snapshots':'Снимки', 'ai':'ИИ', 'unavailable':'Ответ', 'private':'Суммы скрыты'}
        for key, fragment in expected.items():
            self.assertIn(fragment.lower(), data[key].lower(), key)
            for word in ('Offline demo', 'All accounts', 'Select a source envelope', 'Answer', 'Amounts are hidden', 'Current period'):
                self.assertNotIn(word, data[key], key)

    def test_numeric_search_matches_grouped_signed_display_and_original_gel(self):
        data = browser("""
page.run("S.screen = 'transactions'; render()");
const results = {};
for (const query of ['3\\u00a0200,00', '−702,00', '150,71', '1 2 34,56', '−702,00\\u00a0€', '150,71\\u00a0₾', '$702.00']) {
 page.document.querySelector('[data-action="search"]').click();
 page.document.getElementById('search-query').value = query;
 page.document.querySelector('[data-action="apply-search"]').click();
 results[query] = page.run('filteredRecords().map(x => x.id)');
}
page.run("UI.query = ''; render()");
page.document.querySelector('[data-action="record:market"]').click();
const original = page.document.getElementById('scroll').textContent;
page.document.querySelector('[data-action="page-back"]').click();
page.run("UI.query = '3\\u00a0200,00'; hiddenAmounts = true; render()");
console.log(JSON.stringify({results, original, hiddenCount:page.run('filteredRecords().length'), canonical:page.run("D.ledger.find(x => x.id === 'market').originalAmount")}));
""")
        self.assertEqual(data['results']['3\xa0200,00'], ['salary'])
        self.assertEqual(data['results']['−702,00'], ['rent'])
        self.assertEqual(data['results']['150,71'], ['market'])
        self.assertEqual(data['results']['1 2 34,56'], [])
        self.assertEqual(data['results']['−702,00\xa0€'], ['rent'])
        self.assertEqual(data['results']['150,71\xa0₾'], ['market'])
        self.assertEqual(data['results']['$702.00'], [])
        self.assertIn('150,71', data['original'])
        self.assertIn('₾', data['original'])
        self.assertNotIn('150.71', data['original'])
        self.assertEqual(data['canonical'], '₾150.71')
        self.assertEqual(data['hiddenCount'], 0)

    def test_category_and_numeric_query_survive_language_switch(self):
        data = browser("""
page.run("S.screen = 'transactions'; UI.query = 'продукты'; UI.filters = {Category:'Groceries'}; render()");
const before = page.run('filteredRecords().map(x => x.id)');
page.document.querySelector('[data-act="lang:en"]').click();
const after = page.run('filteredRecords().map(x => x.id)');
const enFilter = page.document.querySelector('[data-action="filter:Category"]').textContent;
page.run("UI.query = '3\\u00a0200,00'; UI.filters = {}; S.lang = 'ru'; render()");
const ruNumeric = page.run('filteredRecords().map(x => x.id)');
page.document.querySelector('[data-act="lang:en"]').click();
console.log(JSON.stringify({before,after,enFilter,ruNumeric,enNumeric:page.run('filteredRecords().map(x => x.id)')}));
""")
        self.assertEqual(data['before'], data['after'])
        self.assertEqual(len(data['before']), 6)
        self.assertIn('Groceries', data['enFilter'])
        self.assertEqual(data['ruNumeric'], ['salary'])
        self.assertEqual(data['enNumeric'], ['salary'])

    def test_open_entry_and_search_keep_draft_when_locale_changes_both_ways(self):
        data = browser("""
page.run("S.lang = 'en'; render()");
page.document.querySelector('[data-action="add"]').click();
page.document.querySelector('[data-action="entry:Expense"]').click();
page.document.getElementById('entry-payee').value = 'My coffee <tag>';
page.document.getElementById('entry-amount').value = '1 234,56';
page.document.getElementById('entry-date').value = '2026-09-19';
page.document.querySelector('[data-act="lang:ru"]').click();
const ru = {text:page.document.querySelector('[role="dialog"]').textContent,title:page.document.getElementById('entry-payee').value,amount:page.document.getElementById('entry-amount').value,date:page.document.getElementById('entry-date').value};
page.document.querySelector('[data-act="lang:en"]').click();
const en = {text:page.document.querySelector('[role="dialog"]').textContent,title:page.document.getElementById('entry-payee').value,amount:page.document.getElementById('entry-amount').value,date:page.document.getElementById('entry-date').value};
page.document.querySelector('[data-action="close"]').click();
page.run("S.screen = 'transactions'; render()");
page.document.querySelector('[data-action="search"]').click(); page.document.getElementById('search-query').value = 'Supermarket';
page.document.querySelector('[data-act="lang:ru"]').click();
const search = {text:page.document.querySelector('[role="dialog"]').textContent,value:page.document.getElementById('search-query').value,query:page.run('UI.query')};
page.document.querySelector('[data-act="lang:en"]').click();
console.log(JSON.stringify({ru,en,search,searchEn:page.document.querySelector('[role="dialog"]').textContent,valueEn:page.document.getElementById('search-query').value}));
""")
        self.assertIn('Получатель', data['ru']['text'])
        self.assertIn('Payee', data['en']['text'])
        for language in ('ru', 'en'):
            self.assertEqual(data[language]['title'], 'My coffee <tag>')
            self.assertEqual(data[language]['amount'], '1 234,56')
            self.assertEqual(data[language]['date'], '2026-09-19')
        self.assertIn('Поиск', data['search']['text'])
        self.assertIn('Search', data['searchEn'])
        self.assertEqual(data['search']['value'], 'Supermarket')
        self.assertEqual(data['valueEn'], 'Supermarket')
        self.assertEqual(data['search']['query'], '')

    def test_open_scope_and_snapshot_tasks_relocalize_both_ways(self):
        data = browser("""
const results = [];
const task = (screen, action, preparation='') => {
 page.run(`UI.sheet = null; UI.page = null; S.lang = 'en'; S.screen = '${screen}'; ${preparation}; render()`);
 page.document.querySelector(`[data-action="${action}"]`).click();
 const read = () => (page.document.querySelector('[role="dialog"]') || page.document.getElementById('scroll')).textContent;
 const before = read();
 page.document.querySelector('[data-act="lang:ru"]').click(); const ru = read();
 page.document.querySelector('[data-act="lang:en"]').click(); const en = read();
 results.push({action,before,ru,en});
};
task('planning','budget-scope');
task('analytics','category-page:eating', "UI.range = 'Week'; UI.period.analytics = 0");
task('analytics','category-page:eating', "UI.range = 'Week'; UI.period.analytics = -1");
task('capital','capital-snapshots');
page.document.querySelector('[data-action="capital-snapshot:2026-09-24"]').click();
const snapshotBefore = page.document.querySelector('[role="dialog"]').textContent;
page.document.querySelector('[data-act="lang:ru"]').click(); const snapshotRu = page.document.querySelector('[role="dialog"]').textContent;
page.document.querySelector('[data-act="lang:en"]').click(); const snapshotEn = page.document.querySelector('[role="dialog"]').textContent;
console.log(JSON.stringify({results,snapshotBefore,snapshotRu,snapshotEn}));
""")
        for result in data['results']:
            self.assertEqual(result['before'], result['en'], result['action'])
            self.assertIn('сент', result['ru'].lower(), result['action'])
            for word in ('All accounts', 'Current period', 'Source records', 'Completed month end'):
                self.assertNotIn(word, result['ru'], result['action'])
        self.assertIn('21–24 сент.', data['results'][1]['ru'])
        self.assertIn('14–20 сент.', data['results'][2]['ru'])
        self.assertIn('24 сент', data['snapshotRu'])
        self.assertIn('Текущий период', data['snapshotRu'])
        self.assertEqual(data['snapshotBefore'], data['snapshotEn'])

    def test_review_scenarios_and_generic_details_use_localized_copy(self):
        data = browser("""
const states = {};
for (const name of ['empty','negative','missing-rate','incomplete','hidden','long']) {
 page.run(`selectReviewScenario('${name}'); S.lang = 'ru'; S.screen = '${name === 'empty' ? 'overview' : 'capital'}'; render()`);
 states[name] = page.document.querySelector('.app').textContent;
 if (name === 'missing-rate' || name === 'incomplete') {page.document.querySelector('[data-action="valuation-basis"]').click();states[name] += page.document.querySelector('[role="dialog"]').textContent;}
}
page.run("selectReviewScenario('normal'); UI.sheet = null; S.screen = 'capital'; S.lang = 'en'; render()");
page.document.querySelector('[data-title="Family loan"]').click();
page.document.querySelector('[data-act="lang:ru"]').click(); const debtRu = page.document.querySelector('#scroll').textContent;
page.document.querySelector('[data-act="lang:en"]').click(); const debtEn = page.document.querySelector('#scroll').textContent;
console.log(JSON.stringify({states,debtRu,debtEn}));
""")
        for name, text in data['states'].items():
            for word in ('Unavailable', 'Incomplete', 'No actual records', 'Current net worth', 'Deficit', 'No provider'):
                self.assertNotIn(word, text, name)
        self.assertIn('Дефицит', data['states']['negative'])
        self.assertIn('курc'.replace('c', 'с'), data['states']['missing-rate'].lower())
        self.assertIn('Цена инвестиции недоступна', data['states']['incomplete'])
        self.assertIn('Семейный заём', data['debtRu'])
        self.assertIn('Минимальный платёж', data['debtRu'])
        self.assertIn('250,00', data['debtRu'])
        self.assertNotIn('Minimum payment', data['debtRu'])
        self.assertIn('Minimum payment', data['debtEn'])

    def test_account_details_keep_the_selected_account_and_amount(self):
        data = browser("""
const results = {};
for (const name of ['Everyday','Savings']) {
 page.run("UI.sheet=null; UI.page=null; S.screen='capital'; S.lang='en'; render()");
 page.document.querySelector(`[data-title="${name}"]`).click();
 const scroll = () => page.document.getElementById('scroll').textContent;
 const before = scroll(), opened = page.run('UI.page');
 page.document.querySelector('[data-act="lang:ru"]').click();const ru = scroll();
 page.document.querySelector('[data-act="lang:en"]').click();const en = scroll();
 results[name] = {before,ru,en,opened};
}
console.log(JSON.stringify(results));
""")
        for name, en_amount, ru_amount in (('Everyday', '€2,180.00', '2\xa0180,00'), ('Savings', '€8,695.00', '8\xa0695,00')):
            self.assertEqual(data[name]['opened'], 'account:' + name)
            self.assertIn(name, data[name]['before'])
            self.assertIn('Recent records', data[name]['before'])
            self.assertIn(en_amount, data[name]['before'])
            self.assertIn(ru_amount, data[name]['ru'])
            self.assertIn({'Everyday': 'Основной', 'Savings': 'Сбережения'}[name], data[name]['ru'], 'a seeded account name follows the app language (PC-21)')
            self.assertEqual(data[name]['before'], data[name]['en'])
        self.assertNotIn('Savings', data['Everyday']['before'])

    def test_same_named_occurrence_and_subscription_keep_distinct_details(self):
        data = browser("""
const results = [];
for (const index of [0,1]) {
 page.run("UI.sheet=null; UI.page=null; S.screen='planning'; S.lang='en'; render()");
 const music = page.document.querySelectorAll('[data-title="Internet"]');
 const selectedKey = music[index].dataset.detailKey; music[index].click();
 /* the occurrence opens a detail sheet; the subscription pushes its page, so the detail is read from the page body */
 const detail = () => (page.document.querySelector('[role="dialog"]') || page.document.getElementById('scroll')).textContent;
 const before = detail();
 page.document.querySelector('[data-act="lang:ru"]').click();const ru = detail();
 page.document.querySelector('[data-act="lang:en"]').click();const en = detail();
 results.push({selectedKey,before,ru,en});
}
console.log(JSON.stringify(results));
""")
        self.assertNotEqual(data[0]['selectedKey'], data[1]['selectedKey'])
        self.assertIn('Fri 2 Oct', data[0]['before'])
        self.assertIn('пт, 2 окт.', data[0]['ru'])  # the renewal row opens the occurrence sheet, which writes the due date with the weekday
        self.assertIn('Monthly\u00a0· renews 2 Oct', data[1]['before'])
        self.assertIn('Ежемесячно\u00a0· продление 2 окт.', data[1]['ru'])
        for result in data:
            self.assertIn('Интернет', result['ru'])  # a seeded fixture name shows in Russian (audit PC-21)
            self.assertIn('24,90', result['ru'])
            self.assertEqual(result['before'], result['en'])

    def test_generic_financial_details_keep_stable_identity_during_locale_change(self):
        data = browser("""
const results = {};
for (const [name,screen,title,prepare] of [['envelope','planning','Eating out',''],['goal','planning','Emergency fund',''],['difference','overview','Difference',"UI.flow='Flow'"]]) {
 page.run(`UI.sheet=null;UI.page=null;S.screen='${screen}';S.lang='en';${prepare};render()`);
 page.document.querySelector(`[data-title="${title}"]`).click();
 const before = (page.document.querySelector('[role="dialog"]') || page.document.querySelector('#scroll')).textContent;
 page.document.querySelector('[data-act="lang:ru"]').click();const ru = (page.document.querySelector('[role="dialog"]') || page.document.querySelector('#scroll')).textContent;
 page.document.querySelector('[data-act="lang:en"]').click();const en = (page.document.querySelector('[role="dialog"]') || page.document.querySelector('#scroll')).textContent;
 results[name]={before,ru,en};
}
console.log(JSON.stringify(results));
""")
        for name, fragment in (('envelope', 'Кафе и рестораны'), ('goal', 'Резервный фонд'), ('difference', 'Разница')):
            self.assertIn(fragment, data[name]['ru'])
            self.assertEqual(data[name]['before'], data[name]['en'])
        self.assertIn('168,40', data['envelope']['ru'])  # the row opens the envelope limit sheet, which shows the spent amount (audit PC-07)
        self.assertIn('3\xa0000,00', data['goal']['ru'])
        self.assertIn('2\xa0031,78', data['difference']['ru'])
        self.assertNotIn('Income minus', data['difference']['ru'])

    def test_hero_proposal_tracks_numeric_content_after_state_and_task_changes(self):
        data = browser("""
const shown={};
page.run("selectReviewScenario('incomplete'); S.screen='capital'; S.size='L'; render()");
shown.incomplete=page.document.querySelector('[data-proposal="hero-size"]').getAttribute('data-shown');
page.run("selectReviewScenario('normal'); S.screen='transactions'; render()");
shown.records=page.document.querySelector('[data-proposal="hero-size"]').getAttribute('data-shown');
page.run("S.screen='analytics'; UI.range='Week'; UI.period.analytics=-1; render()");
shown.coveredWeek=page.document.querySelector('[data-proposal="hero-size"]').getAttribute('data-shown');
console.log(JSON.stringify(shown));
""")
        self.assertEqual(data, {'incomplete':'false','records':'false','coveredWeek':'true'})


if __name__ == '__main__':
    unittest.main()
