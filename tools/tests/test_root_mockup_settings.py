"""Settings lane: the space avatar, Settings by scope, spaces, setup, the app lock, and the AI route review. Template and event checks only."""
import json
import os
import pathlib
import re
import subprocess
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
MOCKUP = pathlib.Path(os.environ.get('MOCKUP_PATH', ROOT / 'docs/design/mockups/root-screens.html'))
RUNTIME = ROOT / 'tools/tests/mockup_runtime.cjs'
PRELUDE = """
const q = (s) => page.document.querySelector(s);
const click = (a) => { const el = q(`[data-action="${a}"]`); if (!el) throw new Error('missing ' + a); el.click(); };
const dialog = () => q('[role="dialog"]')?.textContent || '';
page.run('render()');
"""


def browser(script, lang='en'):
    source = f"const {{loadMockup}} = require({json.dumps(str(RUNTIME))}); const page = loadMockup({json.dumps(str(MOCKUP))}); page.run(\"S.lang = '{lang}'\"); {PRELUDE} {script}"
    result = subprocess.run(['node', '-e', source], capture_output=True, text=True, timeout=30)
    if result.returncode:
        raise AssertionError(result.stderr + result.stdout)
    return json.loads(result.stdout)


class RootMockupSettingsTests(unittest.TestCase):
    def test_every_root_has_the_avatar_and_settings_groups_rows_by_scope(self):
        data = browser("""
page.run("stSetSpaces('persisted'); render()"); /* the test uses the persisted-space fixture (review scenario) */
const roots = {};
for (const name of ['overview','transactions','planning','capital','analytics']) { page.run(`S.screen = '${name}'; render()`); roots[name] = !!q('.toolbar [data-action="st-open"]'); }
click('st-open');
const headers = [...page.document.querySelectorAll('[role="dialog"] .sh2')].map((x) => x.textContent);
const radios = [...page.document.querySelectorAll('[role="dialog"] [role="radio"]')].map((x) => [x.textContent, x.getAttribute('aria-checked')]);
click('close');
console.log(JSON.stringify({roots, headers, radios, focus: page.document.activeElement?.dataset?.action, label: q('[data-action="st-open"]').getAttribute('aria-label')}));
""")
        self.assertTrue(all(data['roots'].values()), data['roots'])
        self.assertEqual(data['headers'], ['This space · Personal', 'You in Personal', 'You · all spaces', 'Help'])
        self.assertEqual([r[1] for r in data['radios']], ['true', 'false'])
        self.assertIn('Home', data['radios'][1][0])
        self.assertEqual(data['focus'], 'st-open', 'Close returns focus to the avatar')
        self.assertEqual(data['label'], 'Settings and spaces · Personal')

    def test_space_switch_replaces_the_scope_and_resets_scroll(self):
        data = browser("""
page.run("stSetSpaces('persisted'); render()"); /* the test uses the persisted-space fixture (review scenario) */
page.run("UI.scroll['overview'] = 400; render()");
click('space');
const menu = q('.menu').textContent;
click('st-switch:home');
const home = {space: q('.spacebtn').textContent, avatar: q('[data-action="st-open"]').textContent, text: q('#scroll').textContent, scroll: page.run('JSON.stringify(UI.scroll)')};
click('st-open'); click('st-switch:personal');
console.log(JSON.stringify({menu, home, back: q('.spacebtn').textContent, sheet: page.run('UI.sheet'), hero: !!q('#scroll .hero')}));
""")
        self.assertEqual(data['menu'], 'PersonalHomeNew spaceJoin with an invitationSettings')
        self.assertEqual(data['home']['space'], 'Home')
        self.assertEqual(data['home']['avatar'], 'H')
        self.assertIn('No records in Home yet', data['home']['text'])
        self.assertNotIn('€', data['home']['text'], 'no value from the previous space stays on screen')
        self.assertNotIn('"overview":400', data['home']['scroll'])
        self.assertEqual(data['back'], 'Personal')
        self.assertIsNone(data['sheet'], 'selecting a space closes Settings')
        self.assertTrue(data['hero'])

    def test_settings_levels_keep_back_in_hidden_mode(self):
        data = browser("""
click('st-open'); click('st-hide');
const hidden = page.run('hiddenAmounts');
click('st-page:privacy');
const sw = q('[data-action="st-hide"][role="switch"]').getAttribute('aria-checked');
click('sheet-back');
console.log(JSON.stringify({hidden, sw, key: page.run('UI.sheet.key'), text: dialog()}));
""")
        self.assertTrue(data['hidden'])
        self.assertEqual(data['sw'], 'true')
        self.assertEqual(data['key'], 'st:root')
        self.assertIn('Members and sharing', data['text'])

    def test_setup_keeps_reasons_rejects_a_second_tap_and_keeps_entries_after_a_failure(self):
        data = browser("""
page.run("stPanel('setup'); ST.setupFails = true; render()");
const first = {disabled: q('.st-setup .go').getAttribute('aria-disabled'), attr: 'disabled' in q('.st-setup .go').attributes, desc: q('.st-setup .go').getAttribute('aria-describedby'), codes: [...page.document.querySelectorAll('.st-setup [role="radio"]')].map((x) => x.textContent.slice(0, 3)), why: q('.st-setup .why').textContent, common: [...q('.st-setup [role="radiogroup"]').querySelectorAll('[role="radio"]')].map((x) => [x.textContent.slice(0, 3), x.getAttribute('aria-checked')]), inert: 'inert' in q('#scroll').attributes};
click('st-setup-cur:GEL'); click('st-setup-next');
{ const i = page.document.getElementById('st-name'); i.value = 'Lari <i>'; i.dispatchEvent({type: 'input'}); }
click('st-setup-next');
{ const i = page.document.getElementById('st-balance'); i.value = '−80,5'; i.dispatchEvent({type: 'input'}); }
click('st-setup-next');
page.run("var saves = 0; const realTimeout = setTimeout; setTimeout = (fn, ms) => { saves += 1; return realTimeout(fn, ms); }");
page.run("ACTION_HANDLERS['st-setup-next'](''); ACTION_HANDLERS['st-setup-next']('')");
const saving = {disabled: q('.st-setup .go').getAttribute('aria-disabled'), attr: 'disabled' in q('.st-setup .go').attributes, busy: q('.st-setup .go').getAttribute('aria-busy'), why: q('.st-setup .why').textContent, focus: page.document.activeElement === q('.st-setup .go'), saving: page.run('ST.setup.saving'), saves: page.run('saves')};
page.run('stSetupFinish()');
const failed = {alert: q('.st-setup [role="alert"]').textContent, balance: page.document.getElementById('st-balance').value, open: !!q('.st-setup')};
page.run('ST.setupFails = false'); click('st-setup-next'); page.run('stSetupFinish()');
console.log(JSON.stringify({first, saving, failed, done: dialog(), screen: page.run('S.screen'), overlay: !!q('.st-over')}));
""")
        self.assertEqual(data['first']['disabled'], 'true')
        self.assertFalse(data['first']['attr'], 'the go button never uses the disabled attribute')
        self.assertEqual(data['first']['desc'], 'st-why')
        self.assertEqual(len(data['first']['codes']), len(set(data['first']['codes'])), 'each currency code has one row')
        self.assertEqual(data['first']['why'], 'Choose a currency to continue.')
        self.assertEqual(data['first']['common'], [['EUR', 'false'], ['GEL', 'false'], ['RUB', 'false'], ['USD', 'false']])
        self.assertTrue(data['first']['inert'])
        self.assertEqual(data['saving'], {'disabled': 'true', 'attr': False, 'busy': 'true', 'why': 'Saving your first account.', 'focus': True, 'saving': True, 'saves': 0}, 'a tap while saving schedules no second save')
        self.assertIn('Not saved', data['failed']['alert'])
        self.assertEqual(data['failed']['balance'], '−80,5')
        self.assertTrue(data['failed']['open'])
        self.assertIn('Lari <i> · Bank account · −₾80.50', data['done'])
        self.assertEqual(data['screen'], 'overview')
        self.assertFalse(data['overlay'])

    def test_setup_scroll_reason_hidden_balance_and_step_focus(self):
        data = browser("""
page.run("stPanel('setup'); render()");
q('.st-setup .body').scrollTop = 240;
click('st-setup-cur:KZT');
const scroll = q('.st-setup .body').scrollTop;
click('st-setup-next');
const step2 = {focus: page.document.activeElement.id, desc: q('.st-setup h1').getAttribute('aria-describedby'), stepId: q('.st-setup .step').id};
{ const i = page.document.getElementById('st-name'); i.value = 'Main'; i.dispatchEvent({type: 'input'}); i.value = ''; i.dispatchEvent({type: 'input'}); }
const cleared = {why: q('#st-why').textContent, role: q('#st-why').getAttribute('role'), disabled: q('.st-setup .go').getAttribute('aria-disabled')};
{ const i = page.document.getElementById('st-name'); i.value = 'Main'; i.dispatchEvent({type: 'input'}); }
page.run('hiddenAmounts = true');
click('st-setup-next');
{ const i = page.document.getElementById('st-balance'); i.value = '12'; i.dispatchEvent({type: 'input'}); }
click('st-setup-back'); click('st-setup-next');
const hidden = {balance: page.document.getElementById('st-balance').value, focus: page.document.activeElement.id, attr: 'disabled' in q('.st-setup .go').attributes, why: q('#st-why').textContent};
console.log(JSON.stringify({scroll, step2, cleared, hidden, rows: page.document.querySelectorAll('.st-setup [role=radio]').length}));
""")
        self.assertEqual(data['scroll'], 240)
        self.assertEqual(data['step2'], {'focus': 'st-setup-title', 'desc': 'st-setup-step', 'stepId': 'st-setup-step'})
        self.assertEqual(data['cleared'], {'why': 'Enter an account name to continue.', 'role': 'status', 'disabled': 'true'})
        self.assertEqual(data['hidden']['balance'], '')
        self.assertEqual(data['hidden']['focus'], 'st-setup-title')
        self.assertFalse(data['hidden']['attr'])
        self.assertEqual(data['hidden']['why'], 'Enter the balance. Use 0 for an empty account.')

    def test_lock_covers_the_app_and_keeps_the_requested_screen(self):
        data = browser("""
page.run("S.screen = 'planning'; render()");
click('st-open'); click('st-page:privacy'); click('st-toggle:lock'); click('st-lock-now');
const locked = {text: q('.st-lock').textContent, inert: ['#scroll', '.toolbar', '.tabbar'].every((s) => 'inert' in q(s).attributes), sheet: page.run('UI.sheet')};
click('st-unlock');
console.log(JSON.stringify({locked, screen: page.run('S.screen'), overlay: !!q('.st-over')}));
""")
        self.assertIn('After unlock: Planning', data['locked']['text'])
        self.assertNotIn('Personal', data['locked']['text'], 'the cover names no space')
        self.assertTrue(data['locked']['inert'])
        self.assertIsNone(data['locked']['sheet'])
        self.assertEqual(data['screen'], 'planning')
        self.assertFalse(data['overlay'])

    def test_a_cloud_ai_route_needs_review_before_it_changes(self):
        data = browser("""
click('st-open'); click('st-page:ai'); click('st-ai:anthropic');
const review = {text: dialog(), route: page.run('ST.ai.route')};
click('sheet-back');
const canceled = page.run('ST.ai.route');
click('st-ai:anthropic'); const f = page.document.getElementById('st-ai-key'); f.value = 'sk-ant-1234'; f.dispatchEvent({type: 'input'}); click('st-ai-allow:anthropic');
console.log(JSON.stringify({review, canceled, route: page.run('ST.ai.route'), key: page.run('UI.sheet.key')}));
""")
        self.assertIn('Anthropic receives the selected data', data['review']['text'])
        self.assertIn('Not sent: account numbers', data['review']['text'])
        self.assertEqual(data['review']['route'], 'off')
        self.assertEqual(data['canceled'], 'off')
        self.assertEqual(data['route'], 'anthropic')
        self.assertEqual(data['key'], 'st:ai')

    def test_ask_ai_follows_the_analysis_route(self):
        data = browser("""
const out = {};
for (const route of ['off', 'openai', 'chatgpt']) {
  page.run(`ST.ai.route = '${route}'; S.screen = 'analytics'; UI.page = null; render()`);
  click('ai');
  const text = q('#scroll').textContent;
  out[route] = {text, composer: !!q('[data-action="ai-submit"]'), field: !!q('#ai-query'), settings: !!q('#scroll [data-action="st-page:ai"]')};
  if (route === 'off') { q('[data-act="aistate:example"]').click(); out.offExample = q('#scroll').textContent; }
  if (route === 'openai') { q('#ai-query').value = 'What changed?'; click('ai-submit'); out.submitted = dialog(); click('ait-cancel'); click('st-page:ai'); out.aiPage = {key: page.run('UI.sheet.key'), text: dialog()}; click('close'); }
}
console.log(JSON.stringify(out));
""")
        off, openai, chatgpt = data['off'], data['openai'], data['chatgpt']
        self.assertIn('AI analysis is off', off['text'])
        self.assertIn('No AI provider is connected', off['text'])
        self.assertFalse(off['composer'] or off['field'])
        self.assertTrue(off['settings'])
        self.assertIn('Answer', data['offExample'])
        for route, text in (('openai', 'Your OpenAI key'), ('chatgpt', 'ChatGPT plan')):
            self.assertIn(text, data[route]['text'])
            self.assertNotIn('No AI provider is connected', data[route]['text'])
            self.assertTrue(data[route]['composer'] and data[route]['field'] and data[route]['settings'])
        self.assertIn('OpenAI receives the selected data. You pay with your API account.', openai['text'])
        self.assertIn('You pay with your ChatGPT plan.', chatgpt['text'])
        self.assertIn('Review request', data['submitted'], 'a cloud question opens the per-request review before anything is sent (P1 B6)')
        self.assertNotIn('No AI provider is connected', data['submitted'])
        self.assertEqual(data['aiPage']['key'], 'st:ai')
        self.assertIn('Analysis route', data['aiPage']['text'])

    def test_ask_ai_route_copy_is_russian_and_analysis_runs_open_an_empty_list(self):
        data = browser("""
page.run("ST.ai.route = 'off'; S.screen = 'analytics'; render()"); click('ai');
const off = q('#scroll').textContent;
page.run("ST.ai.route = 'anthropic'; render()");
const cloud = q('#scroll').textContent;
click('st-page:ai'); click('st-runs');  /* Ask AI is a pushed page with Back; its route cell opens the AI settings */
console.log(JSON.stringify({off, cloud, runs: dialog(), key: page.run('UI.sheet.key')}));
""", lang='ru')
        self.assertIn('Анализ ИИ выключен', data['off'])
        self.assertIn('Выбрать способ', data['off'])
        self.assertIn('Выбранные данные получает Anthropic.', data['cloud'])  # AS-3: the route line says who receives the data; the review sheet keeps the instruction
        self.assertIn('Anthropic', data['cloud'])
        self.assertIn('Запусков анализа пока нет', data['runs'])
        self.assertEqual(data['key'], 'st-runs')

    def test_analysis_runs_open_a_list_with_an_empty_state(self):
        data = browser("""
click('st-open'); click('st-page:ai'); click('st-runs');
console.log(JSON.stringify({text: dialog(), key: page.run('UI.sheet.key')}));
""")
        self.assertIn('No analysis runs yet', data['text'])
        self.assertEqual(data['key'], 'st-runs')

    def test_new_space_keeps_the_typed_name_and_russian_settings_have_no_english_copy(self):
        data = browser("""
page.run("stSetSpaces('persisted'); render()"); /* the test uses the persisted-space fixture (review scenario) */
click('space'); click('st-new');
page.document.getElementById('st-space-name').value = '  ';
click('st-new-create');
const error = q('[role="dialog"] [role="alert"]').textContent;
page.document.getElementById('st-space-name').value = 'Дача <b>';
click('st-new-create'); page.run("ACTION_HANDLERS['st-new-create']('')");
click('st-open'); click('st-page:data');
const created = {space: q('.spacebtn').textContent, count: page.run('ST.spaces.length'), injected: !!(q('#scroll h2 b') || q('.toolbar .ttl b b') || q('.toolbar small b') || q('[role="dialog"] .cell b'))};
click('close');
page.run("ST.space = 'personal'; render()");
click('st-open');
console.log(JSON.stringify({error, created, root: dialog()}));
""", lang='ru')
        self.assertEqual(data['error'], 'Введите название пространства.')
        self.assertEqual(data['created'], {'space': 'Дача <b>', 'count': 3, 'injected': False})
        for english in ('Settings', 'Members', 'This space', 'Hide amounts', 'Up to date', 'Appearance', 'Help'):
            self.assertNotIn(english, data['root'])
        self.assertIn('Вы в пространстве «Личное»', data['root'])

    def test_new_space_rejects_duplicate_and_long_names_and_keeps_typed_fields(self):
        data = browser("""
page.run("stSetSpaces('persisted'); render()"); /* the test uses the persisted-space fixture (review scenario) */
const create = (name) => { page.document.getElementById('st-space-name').value = name; click('st-new-create'); return q('[role="dialog"] [role="alert"]')?.textContent || ''; };
click('space'); click('st-new');
const maxlength = page.document.getElementById('st-space-name').getAttribute('maxlength');
const upper = create('PERSONAL'), long = create('x'.repeat(41)), count = page.run('ST.spaces.length');
const first = create(' Trip <b> ');
click('space'); click('st-new');
const again = create('trip <B>'), after = page.run('ST.spaces.length');
click('close'); click('space'); click('st-new');
page.document.getElementById('st-space-name').value = 'Trip 2027';
page.run('S.dark = true; render()');
const name = page.document.getElementById('st-space-name').value;
click('close'); click('space'); click('st-join');
page.document.getElementById('st-join-link').value = 'veyrandi://join/abc';
page.run('S.dark = false; render()');
console.log(JSON.stringify({maxlength, upper, long, count, first, again, after, name, link: page.document.getElementById('st-join-link').value}));
""")
        self.assertEqual(data['maxlength'], '40')
        self.assertEqual(data['upper'], 'A space named PERSONAL already exists. Choose another name.')
        self.assertEqual(data['long'], 'Use 40 characters or fewer.')
        self.assertEqual(data['count'], 2)
        self.assertEqual(data['first'], '')
        self.assertEqual(data['again'], 'A space named trip <B> already exists. Choose another name.')
        self.assertEqual(data['after'], 3)
        self.assertEqual(data['name'], 'Trip 2027')
        self.assertEqual(data['link'], 'veyrandi://join/abc')

    def test_hidden_mode_drops_back_to_a_level_that_is_not_privacy_safe(self):
        data = browser("""
page.run("showSheet(() => 'Cash flow', () => '<p>source list</p>', false); hiddenAmounts = true; render()");
page.run("showSheet(() => 'Record', () => '', true, document.querySelector('[role=dialog]'))");
console.log(JSON.stringify({parent: page.run('UI.sheet.parent || null')}));
""")
        self.assertIsNone(data['parent'])

    def test_empty_space_has_one_prominent_action_and_a_useful_more_menu(self):
        data = browser("""
page.run("stSetSpaces('persisted'); render()"); /* the test uses the persisted-space fixture (review scenario) */
page.run("ST.space = 'home'; S.screen = 'overview'; render()");
const out = {};
out.home = {prominent: page.document.querySelectorAll('.capsule.prominent, .act.prominent').length, acts: [...page.document.querySelectorAll('.st-empty .act')].map((a) => a.textContent), tb: q('.toolbar .tb.add').dataset.action};
click('more'); out.more = [...page.document.querySelectorAll('.menu [role="menuitem"]')].map((i) => i.textContent); click('st-page:members');
out.members = q('[role="dialog"]').textContent.includes('Members'); click('close');
for (const id of ['planning', 'capital']) { page.document.querySelector('[data-go="' + id + '"]').click(); out[id] = {acts: [...page.document.querySelectorAll('.st-empty .act')].map((a) => a.textContent), tb: q('.toolbar .tb.add').dataset.action, label: q('.toolbar .tb.add').getAttribute('aria-label')}; }
page.run("S.lang = 'ru'; render()"); click('more'); out.ru = [...page.document.querySelectorAll('.menu [role="menuitem"]')].map((i) => i.textContent);
console.log(JSON.stringify(out));
""")
        self.assertEqual(data['home']['prominent'], 0, 'the toolbar Add is the one prominent action')
        self.assertEqual(data['home']['acts'], ['Add', 'Import a bank file'])
        self.assertGreaterEqual(len(data['more']), 2)
        self.assertEqual(data['more'], ['Members', 'Space settings'])
        self.assertTrue(data['members'])
        self.assertEqual(data['planning']['acts'], ['Add'], 'Planning offers no import')
        self.assertEqual(data['capital']['acts'], ['Add account'])
        self.assertEqual(data['capital']['tb'], 'add-account')
        self.assertEqual(data['capital']['label'], 'Add account')
        self.assertEqual(data['ru'], ['Участники', 'Настройки пространства', 'Активы и обязательства'])

    def test_space_switch_clears_the_transient_state_of_the_old_space(self):
        data = browser("""
page.run("stSetSpaces('persisted'); render()"); /* the test uses the persisted-space fixture (review scenario) */
page.run("S.screen = 'transactions'; UI.period = {transactions: -1}; UI.query = 'Supermarket'; UI.filters = {category: 'Food'}; UI.searchDraft = 'Super'; UI.scroll = {transactions: 300}; render()");
click('space'); click('st-switch:home');
console.log(JSON.stringify({state: page.run("JSON.stringify([UI.period, UI.query, UI.filters, UI.searchDraft, UI.scroll])"), text: page.document.querySelector('#scroll').textContent}));
""")
        self.assertEqual(data['state'], '[{},"",{},null,{}]')
        self.assertIn('No records in Home yet', data['text'])
        self.assertNotIn('No records for', data['text'], 'an empty space never shows the period message')

    def test_setup_after_a_discarded_entry_starts_in_personal_and_keeps_no_dismissal(self):
        data = browser("""
click('add'); click('entry:Expense');
{ const i = page.document.getElementById('entry-payee'); i.value = 'Tea'; i.dispatchEvent({type: 'input'}); }
click('close');
const discard = dialog();
page.run("stPanel('setup'); render()");
click('st-setup-cur:GEL'); click('st-setup-next');
{ const i = page.document.getElementById('st-name'); i.value = 'Cash'; i.dispatchEvent({type: 'input'}); }
click('st-setup-next');
{ const i = page.document.getElementById('st-balance'); i.value = '10'; i.dispatchEvent({type: 'input'}); }
click('st-setup-next'); page.run('stSetupFinish()');
console.log(JSON.stringify({discard, done: dialog(), close: !!q('[role="dialog"] [data-action="close"]'), dismissal: page.run('UI.entryDismissal'), entry: page.run('UI.entry')}));
""")
        self.assertIn('Discard this entry?', data['discard'])
        self.assertIn('Setup saved', data['done'])
        self.assertTrue(data['close'])
        self.assertIsNone(data['dismissal'])
        self.assertIsNone(data['entry'])

    def test_setup_is_a_personal_flow_even_after_a_space_switch(self):
        data = browser("""
page.run("stSetSpaces('persisted'); render()"); /* the test uses the persisted-space fixture (review scenario) */
click('space'); click('st-switch:home');
page.run("stPanel('setup'); render()");
const started = page.run('ST.space');
click('st-setup-cur:GEL'); click('st-setup-next');
{ const i = page.document.getElementById('st-name'); i.value = 'Cash'; i.dispatchEvent({type: 'input'}); }
click('st-setup-next');
{ const i = page.document.getElementById('st-balance'); i.value = '10'; i.dispatchEvent({type: 'input'}); }
click('st-setup-next'); page.run("ST.space = 'home'; stSetupFinish()");
console.log(JSON.stringify({started, space: page.run('ST.space'), hero: !!q('#scroll .hero')}));
""")
        self.assertEqual(data['started'], 'personal')
        self.assertEqual(data['space'], 'personal')
        self.assertFalse(data['hero'], 'after setup Personal shows the created account, not the demo ledger')

    def test_created_account_shows_on_the_empty_root_and_capital_and_the_panel_toggles_the_demo_ledger(self):
        data = browser("""
page.run("stPanel('setup'); render()");
click('st-setup-cur:GEL'); click('st-setup-next');
{ const i = page.document.getElementById('st-name'); i.value = 'Cash <b>x</b>'; i.dispatchEvent({type: 'input'}); }
click('st-setup-next');
{ const i = page.document.getElementById('st-balance'); i.value = '1250.5'; i.dispatchEvent({type: 'input'}); }
click('st-setup-next'); page.run('stSetupFinish()'); click('close');
const scroll = () => q('#scroll').textContent;
const out = { lead: scroll(), bold: !!q('#scroll b'), hero: !!q('#scroll .hero'), saved: page.run('JSON.stringify(ST.personalSetup)') };
page.run("S.screen = 'capital'; render()");
out.capital = scroll(); out.capBold = !!q('#scroll b'); out.add = q('.toolbar .add').dataset.action;
page.run('hiddenAmounts = true; render()');
out.masked = scroll();
page.run("hiddenAmounts = false; stPanel('demo-on'); render()");
out.demoCapital = scroll();
page.run("S.screen = 'overview'; render()");
out.demoHero = !!q('#scroll .hero');
page.run("stPanel('demo-off'); render()");
out.back = scroll();
console.log(JSON.stringify(out));
""")
        self.assertIn('Cash <b>x</b>', data['lead'])
        self.assertIn('₾1,250.50', data['lead'])
        self.assertFalse(data['bold'])
        self.assertFalse(data['hero'])
        self.assertIn('Cash <b>x</b>', data['capital'])
        self.assertIn('₾1,250.50', data['capital'])
        self.assertFalse(data['capBold'])
        self.assertEqual(data['add'], 'add-account')
        self.assertIn('Cash <b>x</b>', data['masked'])
        self.assertNotIn('1,250', data['masked'])
        self.assertNotIn('Cash <b>x</b>', data['demoCapital'])
        self.assertTrue(data['demoHero'])
        self.assertIn('Cash <b>x</b>', data['back'])

    def test_whats_new_opens_from_the_panel_and_is_skipped_during_setup_lock_and_entry(self):
        data = browser("""
const out = {};
page.run("stPanel('whatsnew'); render()");
out.open = dialog(); out.done = !!q('[role="dialog"] [data-action="close"]');
click('close'); out.closed = dialog();
page.run("stPanel('setup'); stPanel('whatsnew'); render()"); out.setup = dialog() === '' || !dialog().includes("What's new"); out.setupReason = q('#panel').textContent.includes('skipped: setup is open');
page.run("ST.setup = null; stPanel('lock'); stPanel('whatsnew'); render()"); out.lock = !dialog().includes("What's new"); out.lockReason = q('#panel').textContent.includes('the app is locked');
page.run("ST.lock.locked = false; ST.lock.on = false; render()"); click('add'); click('entry:Expense'); page.run("stPanel('whatsnew')");
out.entry = !dialog().includes("What's new in"); out.entryReason = q('#panel').textContent.includes('an entry draft is open');
console.log(JSON.stringify(out));
""")
        self.assertIn("What's new in 1.0", data['open'])
        self.assertIn('Changes in this version', data['open'])
        self.assertTrue(data['done'])
        self.assertEqual(data['closed'], '')
        self.assertTrue(data['setup'] and data['setupReason'])
        self.assertTrue(data['lock'] and data['lockReason'])
        self.assertTrue(data['entry'] and data['entryReason'])

    def test_whats_new_title_and_panel_copy_are_localized(self):
        data = browser("""
page.run("stPanel('whatsnew'); render()");
console.log(JSON.stringify({open: dialog(), done: q('[data-action="close"]').textContent}));
""", lang='ru')
        self.assertIn('Что нового в версии 1.0', data['open'])
        self.assertIn('Что изменилось в этой версии', data['open'])

    def test_another_space_shows_no_personal_values_and_revoke_asks_first(self):
        data = browser("""
page.run("stSetSpaces('persisted'); render()"); /* the test uses the persisted-space fixture (review scenario) */
page.run("TRASHED.add('market'); ST.space = 'home'; S.screen = 'transactions'; render()");
const toolbar = q('.toolbar .tb.group [data-action]').dataset.action;
click('more'); const menu = q('.menu').textContent; click('menu-close');
click('st-open');
const trash = q('[data-action="st-trash"]').textContent;
click('st-page:members'); click('st-revoke:inv-1');
const ask = {text: q('[role="alertdialog"]').textContent, invites: page.run("stSpace().invites.length")};
click('st-revoke-confirm:inv-1');
console.log(JSON.stringify({toolbar, menu, trash, ask, invites: page.run("stSpace().invites.length")}));
""")
        self.assertEqual(data['toolbar'], 'privacy', 'Search reads the Personal ledger, so another space shows the privacy action')
        self.assertEqual(data['menu'], 'SelectMembersSpace settings', 'Shared Transactions offers Select and its space commands')
        self.assertNotIn('Hide amounts', data['menu'], 'More outside Personal does not repeat the eye button')
        self.assertEqual(data['trash'], 'Trash0\u00a0records', 'a count keeps its unit and the number and the unit do not break apart')
        self.assertIn('Revoke this invitation?', data['ask']['text'])
        self.assertEqual(data['ask']['invites'], 1)
        self.assertEqual(data['invites'], 0)


    def test_invitations_get_unique_ids_distinct_rows_and_a_copyable_link(self):
        data = browser("""
page.run("stSetSpaces('persisted'); render()"); /* the test uses the persisted-space fixture (review scenario) */
page.run("ST.space = 'home'; render()");
const create = (role) => { click('st-open'); click('st-page:members'); click('st-invite'); click('st-invite-role:' + role); click('st-invite-create'); };
create('Viewer');
const created = {text: dialog(), live: q('#st-copied').getAttribute('role')};
click('st-copy-link');
const copied = q('#st-copied').textContent;
click('close'); create('Viewer');
const ids = page.run("stSpace().invites.map((x) => x.id)");
click('close'); click('st-open'); click('st-page:members');
const rows = [...page.document.querySelectorAll('[data-action^="st-revoke:"]')].map((x) => [x.dataset.action, x.getAttribute('aria-label'), x.textContent]);
click(rows[1][0]);
const ask = q('[role="alertdialog"]').textContent;
click('st-revoke-confirm:' + rows[1][0].split(':')[1]);
console.log(JSON.stringify({created, copied, ids, rows, ask, left: page.run("stSpace().invites.map((x) => x.id)")}));
""")
        self.assertEqual(data['ids'], ['inv-1', 'inv-2', 'inv-3'])
        self.assertEqual(data['left'], ['inv-1', 'inv-3'])
        self.assertIn('veyrandi://join/home-2', data['created']['text'])
        self.assertIn('Copy link', data['created']['text'])
        self.assertEqual(data['created']['live'], 'status')
        self.assertEqual(data['copied'], 'Copied')
        self.assertEqual(len({r[1] for r in data['rows']}), 3, data['rows'])
        self.assertEqual(data['rows'][1][1], 'Revoke invitation 2: Viewer, expires 1 Oct')  # R3B-17: the number names the invitation, no "#2"
        self.assertIn('Invitation 2', data['rows'][1][2])
        self.assertNotIn('#2', data['rows'][1][2])
        self.assertIn('Invitation 2: Viewer · expires 1 Oct', data['ask'])

    def test_join_validates_the_link_and_keeps_the_field_in_every_state(self):
        data = browser("""
page.run("stSetSpaces('persisted'); render()"); /* the test uses the persisted-space fixture (review scenario) */
click('st-open'); click('st-join');
const link = (v) => { page.document.getElementById('st-join-link').value = v; click('st-join-preview'); };
const state = () => ({alert: q('[role="dialog"] [role="alert"]')?.textContent || '', field: !!q('#st-join-link'), button: !!q('[data-action="st-join-preview"]'), focus: page.document.activeElement?.id, text: dialog()});
const out = {};
link('   '); out.empty = state();
link('hello'); out.invalid = state();
link('veyrandi://join/studio-expired'); out.expired = state();
link('veyrandi://join/studio-revoked'); out.revoked = state();
link('veyrandi://join/studio-member'); out.member = state();
link('veyrandi://join/other'); out.unknown = state();
link('veyrandi://join/studio'); out.ok = state(); out.accept = !!q('[data-action="st-join-accept"]');
page.document.getElementById('st-join-link').value = 'hello'; click('st-join-preview'); out.after = !!q('[data-action="st-join-accept"]');
console.log(JSON.stringify(out));
""")
        self.assertEqual(data['empty']['alert'], 'Paste the link first.')
        self.assertEqual(data['invalid']['alert'], 'Not an invitationThis is not a Veyrandi invitation. Nothing changed.')
        self.assertTrue(data['expired']['alert'].startswith('Link expired'), 'the banner title is bold, short, and first; the detail follows')
        self.assertIn('expired', data['expired']['alert'])
        self.assertIn('revoked', data['revoked']['alert'])
        self.assertIn('already a member', data['member']['alert'])
        self.assertIn('No invitation matches', data['unknown']['alert'])
        for key in ('empty', 'invalid', 'expired', 'revoked', 'member', 'unknown', 'ok'):
            self.assertTrue(data[key]['field'] and data[key]['button'], key)
            self.assertNotIn('veyrandi://join/studio', data[key]['text'], 'the sample links live in the review panel')
        for key in ('empty', 'invalid', 'expired', 'revoked', 'member', 'unknown'):
            self.assertEqual(data[key]['focus'], 'st-join-link', key)
        self.assertEqual(data['ok']['alert'], '')
        self.assertIn('Studio', data['ok']['text'])
        self.assertIn('You join as Viewer', data['ok']['text'])  # R2F-20: the role is a sentence; the token read-out is gone
        self.assertNotIn('ends studio', data['ok']['text'])
        self.assertTrue(data['accept'])
        self.assertFalse(data['after'], 'a new check replaces the earlier preview')

    def test_overlays_take_focus_trap_tab_and_submit_with_enter(self):
        data = browser("""
const key = (el, k, shift = false) => { const e = {type: 'keydown', key: k, shiftKey: shift, bubbles: true, defaultPrevented: false, preventDefault() { this.defaultPrevented = true; }}; el.dispatchEvent(e); return e; };
const out = {};
page.run("stPanel('setup'); render()");
out.setupFocus = page.document.activeElement.id;
const over = q('.st-setup'); const controls = [...over.querySelectorAll('button')];
controls.at(-1).focus(); key(over, 'Tab'); out.wrap = page.document.activeElement === controls[0];
controls[0].focus(); key(over, 'Tab', true); out.wrapBack = page.document.activeElement === controls.at(-1);
click('st-setup-cur:EUR'); click('st-setup-next');
const name = page.document.getElementById('st-name');
out.hints = [name.getAttribute('enterkeyhint'), name.getAttribute('aria-required')];
name.value = ''; key(name, 'Enter'); out.invalidEnter = page.run('ST.setup.step');
name.value = 'Main'; key(name, 'Enter'); out.validEnter = page.run('ST.setup.step');
const bal = page.document.getElementById('st-balance');
out.balance = [bal.getAttribute('enterkeyhint'), bal.getAttribute('aria-invalid')];
bal.value = 'abc'; key(bal, 'Enter');
const bad = page.document.getElementById('st-balance');
out.badBalance = [bad.getAttribute('aria-invalid'), bad.getAttribute('aria-describedby').includes('st-balance-error'), !!q('#st-balance-error')];
page.run("ST.setup = null; ST.lock.on = true; ST.lock.locked = true; render()");
out.lockFocus = page.document.activeElement.dataset.action;
page.run("ST.lock.locked = false; render(); stPanel('lock'); render()");
console.log(JSON.stringify(out));
""")
        self.assertEqual(data['setupFocus'], 'st-setup-title')
        self.assertTrue(data['wrap'])
        self.assertTrue(data['wrapBack'])
        self.assertEqual(data['hints'], ['next', 'true'])
        self.assertEqual(data['invalidEnter'], 2, 'Enter does nothing while the button gives a reason')
        self.assertEqual(data['validEnter'], 3, 'Enter in a valid field advances the step')
        self.assertEqual(data['balance'], ['done', None])
        self.assertEqual(data['badBalance'], ['true', True, True])
        self.assertEqual(data['lockFocus'], 'st-unlock')

    def test_lock_panel_focuses_the_unlock_button_and_new_space_names_an_error_only_when_shown(self):
        data = browser("""
page.run("stSetSpaces('persisted'); render()"); /* the test uses the persisted-space fixture (review scenario) */
page.run("stPanel('lock'); render()");
const lock = page.document.activeElement.dataset.action + ' ' + page.document.activeElement.getAttribute('class');
page.run("ST.lock.locked = false; render()");
click('st-open'); click('st-new');
const field = () => page.document.getElementById('st-space-name');
const before = [field().getAttribute('aria-describedby'), field().getAttribute('aria-invalid'), field().getAttribute('aria-required')];
field().value = ''; click('st-new-create');
const after = [field().getAttribute('aria-describedby'), field().getAttribute('aria-invalid'), !!q('#st-space-error')];
console.log(JSON.stringify({lock, before, after}));
""")
        self.assertEqual(data['lock'], 'st-unlock go')
        self.assertEqual(data['before'], [None, None, 'true'])
        self.assertEqual(data['after'], ['st-space-error', 'true', True])

    def test_alertdialog_traps_focus_escapes_and_returns_focus_to_its_opener(self):
        data = browser("""
page.run("stSetSpaces('persisted'); render()"); /* the test uses the persisted-space fixture (review scenario) */
const out = {};
const key = (el, k, shift = false) => el.dispatchEvent({type: 'keydown', key: k, shiftKey: shift, bubbles: true, preventDefault() {}});
page.run("ST.space = 'home'; render()");
click('st-open'); click('st-page:members'); click('st-role:anna');
click('st-remove:anna');
const ask = q('.ask'); const buttons = [...ask.querySelectorAll('button')];
out.attrs = [ask.getAttribute('role'), ask.getAttribute('aria-modal'), q('#' + ask.getAttribute('aria-describedby')).textContent, q('[role="dialog"]').getAttribute('inert') !== null];
out.start = page.document.activeElement === buttons.at(-1);
key(ask, 'Tab'); out.wrap = page.document.activeElement === buttons[0];
key(ask, 'Tab', true); out.wrapBack = page.document.activeElement === buttons.at(-1);
key(ask, 'Escape');
out.escaped = [!q('.ask'), page.document.activeElement.dataset.action, page.run("stSpace().members.some((m) => m.id === 'anna')"), q('[role="dialog"]').getAttribute('inert') !== null];
click('st-remove:anna'); click('st-ask-cancel'); out.cancel = [!q('.ask'), page.document.activeElement.dataset.action];
console.log(JSON.stringify(out));
""")
        self.assertEqual(data['attrs'][:2], ['alertdialog', 'true'])
        self.assertIn('lose access', data['attrs'][2])
        self.assertTrue(data['attrs'][3], 'the sheet is inert while the alert is open')
        self.assertTrue(data['start'])
        self.assertTrue(data['wrap'], 'Tab from the last button wraps to the first')
        self.assertTrue(data['wrapBack'], 'Shift+Tab from the first button wraps to the last')
        self.assertEqual(data['escaped'], [True, 'st-remove:anna', True, False], 'Escape cancels, keeps the member, and returns focus to the opener')
        self.assertEqual(data['cancel'], [True, 'st-remove:anna'])

    def test_role_gates_the_write_controls_in_settings_and_on_the_roots(self):
        data = browser("""
page.run("stSetSpaces('persisted'); render()"); /* the test uses the persisted-space fixture (review scenario) */
const out = {};
const pages = (names) => { const r = {}; for (const n of names) { page.run(`UI.sheet = null; render()`); click('st-open'); click(`st-page:${n}`); r[n] = dialog(); click('close'); } return r; };
const probe = (tag) => {
  const r = {};
  for (const name of ['overview','transactions','planning','capital','analytics']) { page.run(`S.screen = '${name}'; render()`); r[name] = [!!q('.toolbar [data-action="add"]'), !!q('#scroll [data-action="add"]')]; }
  page.run("S.screen = 'overview'; render()");
  click('st-open'); click('st-page:data'); const data = dialog(); click('sheet-back'); click('st-page:categories'); const cats = dialog(); click('close');
  out[tag] = {adds: r, data, cats, role: page.run('stRole()')};
};
click('st-open'); click('st-join'); page.document.getElementById('st-join-link').value = 'veyrandi://join/studio'; click('st-join-preview'); click('st-join-accept');
probe('viewer');
out.viewerText = q('#scroll').textContent;
page.run("ST.spaces.find((x) => x.id === 'studio').members.find((m) => m.id === 'you').role = 'Editor'; render()"); probe('editor');
page.run("ST.spaces.find((x) => x.id === 'studio').members.find((m) => m.id === 'you').role = 'Administrator'; render()"); probe('admin');
page.run("ST.space = 'home'; resetTransient(); render()"); probe('owner');
page.run("ST.space = 'personal'; S.detail = 'ro'; resetTransient(); render()"); probe('ro');
click('st-open'); click('st-trash'); out.roTrash = dialog(); out.roRestore = !!q('[data-action^="untrash:"]'); click('close');
page.run("S.detail = 'rw'; TRASHED.add('market'); render()"); click('st-open'); click('st-trash'); out.rwRestore = !!q('[data-action^="untrash:"]');
console.log(JSON.stringify(out));
""")
        flat = lambda who: any(v for pair in data[who]['adds'].values() for v in pair)
        self.assertEqual(data['viewer']['role'], 'Viewer')
        self.assertFalse(flat('viewer'), data['viewer']['adds'])
        self.assertIn('Read-only space. Your role is Viewer', data['viewerText'])
        self.assertNotIn('see what you add here', data['viewerText'])
        for text in (data['viewer']['data'],):
            for hidden in ('Import a bank file', 'Export records', 'Delete Studio'):
                self.assertNotIn(hidden, text)
        self.assertNotIn('Add a category', data['viewer']['cats'])
        self.assertIn('Read-only space', data['viewer']['data'])
        self.assertNotIn('Delete Studio', data['editor']['data'])
        self.assertIn('Import a bank file', data['editor']['data'])
        self.assertNotIn('Export records', data['editor']['data'])
        self.assertIn('Add a category', data['editor']['cats'])
        self.assertIn('Export records', data['admin']['data'])
        self.assertNotIn('Delete Studio', data['admin']['data'])
        self.assertIn('Delete Home', data['owner']['data'])
        self.assertIn('Export records', data['owner']['data'])
        self.assertTrue(data['owner']['adds']['overview'][0])
        self.assertFalse(flat('ro'), data['ro']['adds'])
        for hidden in ('Import a bank file', 'Delete'):
            self.assertNotIn(hidden, data['ro']['data'])
        self.assertNotIn('Add a category', data['ro']['cats'])
        self.assertFalse(data['roRestore'])
        self.assertTrue(data['rwRestore'])

    def test_read_only_refuses_restore_and_keeps_the_trashed_record(self):
        data = browser("""
page.run("TRASHED.add('market'); S.detail = 'ro'; render()");
page.run("handleAction('untrash:market')");
console.log(JSON.stringify({trashed: page.run("TRASHED.has('market')")}));
""")
        self.assertTrue(data['trashed'])

    def test_another_space_shows_no_personal_account_tag_or_queued_record(self):
        data = browser("""
page.run("stSetSpaces('persisted'); render()"); /* the test uses the persisted-space fixture (review scenario) */
click('st-open'); click('st-switch:home');
const out = {};
click('add'); click('entry:Expense');
out.entry = dialog(); out.reviewDisabled = q('#entry-save').getAttribute('aria-disabled') === 'true'; out.addAccount = !!q('[data-action="add-account"]');
click('close');
click('st-open');
out.layoutRow = !!q('[data-action="st-customize"]');
click('st-page:categories'); out.cats = dialog();
click('sheet-back'); page.run("ST.sync = 'offline'"); click('st-page:sync'); out.sync = dialog();
page.run('hiddenAmounts = true'); click('sheet-back'); click('st-page:sync'); out.syncHidden = dialog();
console.log(JSON.stringify(out));
""")
        for word in ('Everyday', 'Savings'):
            self.assertNotIn(word, data['entry'])
        self.assertIn('No account in this space yet', data['entry'])
        self.assertIn('Add an account first', data['entry'])
        self.assertTrue(data['reviewDisabled'])
        self.assertTrue(data['addAccount'])
        self.assertFalse(data['layoutRow'])
        self.assertNotIn('friends', data['cats'])
        self.assertIn('No tags in this space yet', data['cats'])
        self.assertNotIn('Vela', data['sync'])  # the fixture payees (taste audit 2026-10-12, MI-4)
        self.assertIn('2 changes in other spaces', data['sync'])
        self.assertNotIn('Little Nook', data['sync'])

    def test_personal_offline_queue_names_the_space_and_hides_titles_with_amounts(self):
        data = browser("""
page.run("ST.sync = 'offline'"); click('st-open'); click('st-page:sync');
const shown = dialog(); page.run('hiddenAmounts = true'); click('sheet-back'); click('st-page:sync');
console.log(JSON.stringify({shown, hidden: dialog()}));
""")
        self.assertIn('Vela', data['shown'])
        self.assertIn('Category changed · Personal', data['shown'])
        self.assertNotIn('Vela', data['hidden'])
        self.assertIn('Record added · Personal', data['hidden'])

    def test_sync_conflict_shows_both_versions_masks_amounts_and_confirms_the_choice(self):
        data = browser("""
page.run("ST.sync = 'conflict'"); click('st-open'); click('st-page:sync');
const shown = dialog(); page.run('hiddenAmounts = true'); click('sheet-back'); click('st-page:sync'); const hidden = dialog(); page.run('hiddenAmounts = false');
click('st-resolve:mine'); const mine = q('#st-resolved'); const mineText = mine?.textContent, mineRole = mine?.getAttribute('role'), mineFocus = page.document.activeElement?.id, sync = page.run('ST.sync');
page.run("ST.sync = 'conflict'; ST.resolved = null"); click('sheet-back'); click('st-page:sync'); click('st-resolve:anna');
const anna = q('#st-resolved')?.textContent;
const devices = [...page.document.querySelectorAll('[role="dialog"] .grp')].find((g) => page.document.getElementById(g.getAttribute('aria-labelledby'))?.textContent === 'Devices');
console.log(JSON.stringify({shown, hidden, mineText, mineRole, mineFocus, sync, anna, synced: dialog(), devices: devices.innerHTML.includes('class="ic"')}));
""")
        self.assertIn('You and Anna changed the amount of Rent in Home.', data['shown'])
        self.assertIn('€1,250.00', data['shown'])
        self.assertIn('€1,200.00', data['shown'])
        self.assertNotIn('1,250', data['hidden'])
        self.assertNotIn('1,200', data['hidden'])
        self.assertIn('€••••', data['hidden'])
        self.assertIn('•••• in Home', data['hidden'])
        self.assertEqual(data['mineText'], "You kept your change. Anna's version stays in the record history.")
        self.assertEqual((data['mineRole'], data['mineFocus'], data['sync']), ('status', 'st-resolved', 'synced'))
        self.assertEqual(data['anna'], "You kept Anna's change. Rent in Home updated.")
        self.assertNotEqual(data['mineText'], data['anna'])
        self.assertIn('24 Sep, 08:12 · end-to-end encrypted', data['synced'])
        self.assertNotIn('Up to dateUp to date', data['synced'])
        self.assertFalse(data['devices'])

    def test_synced_subtitle_does_not_repeat_the_title_and_the_root_row_keeps_it(self):
        data = browser("""
click('st-open'); const root = dialog(); click('st-page:sync');
const cell = q('[role="dialog"] .grp .cell');
console.log(JSON.stringify({root, text: cell.querySelector('.k').textContent, sub: cell.querySelector('small').textContent}));
""")
        self.assertIn('Up to date · 24 Sep, 08:12', data['root'])
        self.assertEqual(data['text'], 'Up to date' + data['sub'])
        self.assertFalse(data['sub'].startswith('Up to date'))

    def test_queued_offline_rows_open_the_record_and_hidden_mode_makes_them_plain(self):
        data = browser("""
page.run("ST.sync = 'offline'"); click('st-open'); click('st-page:sync');
const row = q('[data-action="open-record:coffee"]'); const tag = row?.tagName;
page.run('hiddenAmounts = true'); click('sheet-back'); click('st-page:sync');
console.log(JSON.stringify({tag, hiddenRows: !!q('[data-action^="open-record:"]')}));
""")
        self.assertEqual(data['tag'], 'BUTTON')
        self.assertFalse(data['hiddenRows'])

    def test_delete_space_asks_with_counts_then_removes_it_and_reports(self):
        data = browser("""
page.run("stSetSpaces('persisted'); render()"); /* the test uses the persisted-space fixture (review scenario) */
click('st-open'); click('st-switch:home'); click('st-open'); click('st-page:data');
click('st-delete-ask');
const ask = q('[role="alertdialog"]').textContent;
click('st-ask-cancel');
const kept = page.run("ST.spaces.some((x) => x.id === 'home')");
click('st-delete-ask'); click('st-delete-confirm');
const status = q('[role="status"]')?.textContent;
console.log(JSON.stringify({ask, kept, status, space: page.run('ST.space'), has: page.run("ST.spaces.some((x) => x.id === 'home')"), subtitle: q('.spacebtn').textContent}));
""")
        self.assertIn('Delete Home', data['ask'])
        self.assertIn('Members: 3', data['ask'])
        self.assertIn('Devices: 2', data['ask'])
        self.assertTrue(data['kept'])
        self.assertEqual(data['status'], 'Home was deleted from this iPhone.')
        self.assertEqual(data['space'], 'personal')
        self.assertFalse(data['has'])
        self.assertEqual(data['subtitle'], 'Personal')

    def test_personal_and_private_spaces_have_the_right_delete_wording(self):
        data = browser("""
page.run("stSetSpaces('persisted'); render()"); /* the test uses the persisted-space fixture (review scenario) */
click('st-open'); click('st-page:data');
const personal = dialog();
click('close'); click('st-open'); click('st-new'); click('st-new-kind:private');
page.document.getElementById('st-space-name').value = 'Notes'; click('st-new-create');
click('st-open'); click('st-page:data'); click('st-delete-ask');
console.log(JSON.stringify({personal, ask: q('[role="alertdialog"]').textContent}));
""")
        self.assertNotIn('Delete Personal', data['personal'])
        self.assertIn('Personal cannot be deleted.', data['personal'])
        self.assertIn('Delete Notes', data['ask'])
        self.assertNotIn('Members', data['ask'])
        self.assertNotIn('member', data['ask'])

    def test_non_owner_leave_asks_then_removes_the_space(self):
        data = browser("""
page.run("stSetSpaces('persisted'); render()"); /* the test uses the persisted-space fixture (review scenario) */
click('st-open'); click('st-join'); page.document.getElementById('st-join-link').value = 'veyrandi://join/studio'; click('st-join-preview'); click('st-join-accept');
click('st-open'); click('st-page:members'); click('st-leave');
const ask = q('[role="alertdialog"]').textContent;
click('st-ask-cancel');
const kept = page.run("ST.spaces.some((x) => x.id === 'studio')");
click('st-leave'); click('st-leave-confirm');
console.log(JSON.stringify({ask, kept, status: q('[role="status"]')?.textContent, space: page.run('ST.space'), has: page.run("ST.spaces.some((x) => x.id === 'studio')")}));
""")
        self.assertIn('Leave Studio?', data['ask'])
        self.assertIn('You lose access at once.', data['ask'])
        self.assertTrue(data['kept'])
        self.assertEqual(data['status'], 'You left Studio.')
        self.assertEqual(data['space'], 'personal')
        self.assertFalse(data['has'])

    def test_owner_leave_needs_a_new_owner_or_offers_delete(self):
        data = browser("""
page.run("stSetSpaces('persisted'); render()"); /* the test uses the persisted-space fixture (review scenario) */
click('st-open'); click('st-switch:home'); click('st-open'); click('st-page:members'); click('st-leave');
const radios = [...page.document.querySelectorAll('[role="dialog"] [role="radiogroup"] [role="radio"]')].map((x) => x.textContent);
const before = !q('[data-action="st-leave-ask"]');
click('st-transfer:anna'); click('st-leave-ask');
const ask = q('[role="alertdialog"]').textContent;
click('st-leave-confirm');
console.log(JSON.stringify({radios, before, ask, status: q('[role="status"]')?.textContent, has: page.run("ST.spaces.some((x) => x.id === 'home')")}));
""")
        self.assertEqual(len(data['radios']), 2)
        self.assertTrue(data['before'])
        self.assertIn('Anna becomes the owner.', data['ask'])
        self.assertEqual(data['status'], 'You left Home. Anna is now the owner.')
        self.assertFalse(data['has'])

    def test_owner_alone_in_a_shared_space_is_offered_delete(self):
        data = browser("""
page.run("stSetSpaces('persisted'); render()"); /* the test uses the persisted-space fixture (review scenario) */
click('st-open'); click('st-new'); page.document.getElementById('st-space-name').value = 'Trip'; click('st-new-create');
click('st-open'); click('st-page:members'); click('st-leave');
console.log(JSON.stringify({text: dialog(), radios: page.document.querySelectorAll('[role="dialog"] [role="radio"]').length, del: !!q('[data-action="st-delete-ask"]')}));
""")
        self.assertEqual(data['radios'], 0)
        self.assertTrue(data['del'])
        self.assertIn('only member', data['text'])

    def test_turning_the_ai_review_off_on_a_cloud_route_asks_first(self):
        data = browser("""
page.run("ST.ai.route = 'anthropic'");
click('st-open'); click('st-page:ai');
click('st-toggle:ask');
const ask = q('[role="alertdialog"]').textContent;
const during = page.run('ST.ai.ask');
click('st-ask-cancel');
const cancelled = page.run('ST.ai.ask');
click('st-toggle:ask'); click('st-ask-off');
const off = {ask: page.run('ST.ai.ask'), dialog: !q('[role="alertdialog"]')};
page.run("ST.ai.route = 'device'; ST.ai.ask = true; render()");
click('st-toggle:ask');
console.log(JSON.stringify({ask, during, cancelled, off, device: page.run('ST.ai.ask'), asked: !!q('[role="alertdialog"]')}));
""")
        self.assertIn('Requests then send to Anthropic without a preview.', data['ask'])
        self.assertTrue(data['during'])
        self.assertTrue(data['cancelled'])
        self.assertEqual(data['off'], {'ask': False, 'dialog': True})
        self.assertFalse(data['device'])
        self.assertFalse(data['asked'])

    def test_ai_route_needs_its_eligibility_row_before_use_is_active(self):
        data = browser("""
const go = () => q('[role="dialog"] .st-dock .go');
const state = () => ({off: go().getAttribute('aria-disabled'), why: q('#st-ai-why').textContent, invalid: q('#st-ai-key')?.getAttribute('aria-invalid') ?? null});
const type = (v) => { const f = page.document.getElementById('st-ai-key'); f.value = v; f.dispatchEvent({type: 'input'}); };
const out = {};
click('st-open'); click('st-page:ai'); click('st-ai:openai');
out.field = {type: q('#st-ai-key').getAttribute('type'), label: q('.st-field').textContent};
out.empty = state(); click('st-ai-allow:openai'); out.emptyTap = {route: page.run('ST.ai.route'), ...state()};
type('abc123'); out.bad = state(); click('st-ai-allow:openai'); out.badTap = {route: page.run('ST.ai.route'), ...state()};
type('sk-live-secret-9f2a'); out.good = state();
click('st-ai-allow:openai');
out.after = {route: page.run('ST.ai.route'), keys: JSON.stringify(page.run('ST.ai.keys')), state: JSON.stringify(page.run('ST')).includes('secret'), sheet: page.run('UI.sheet.key')};
click('st-ai:openai'); out.saved = dialog(); out.savedGo = go().getAttribute('aria-disabled');
page.run('hiddenAmounts = true; render()'); out.hidden = dialog(); page.run('hiddenAmounts = false; render()');
click('st-ai-key-replace:openai'); out.cleared = {key: !!q('#st-ai-key'), route: page.run('ST.ai.route'), off: go().getAttribute('aria-disabled')};
console.log(JSON.stringify(out));
""")
        self.assertEqual(data['field'], {'type': 'password', 'label': 'API key'})
        self.assertEqual(data['empty']['off'], 'true')
        self.assertEqual(data['empty']['why'], 'Enter your API key to continue.')
        self.assertEqual(data['emptyTap']['route'], 'off')
        self.assertEqual(data['emptyTap']['invalid'], 'true')
        self.assertEqual((data['bad']['off'], data['bad']['why'], data['bad']['invalid']), ('true', 'The key must start with sk-.', None))
        self.assertEqual((data['badTap']['route'], data['badTap']['invalid']), ('off', 'true'))
        self.assertIsNone(data['good']['off'])
        self.assertEqual(data['good']['why'], '')
        self.assertEqual(data['after']['route'], 'openai')
        self.assertEqual(json.loads(data['after']['keys']), {'openai': '9f2a'}, 'only the last four characters are kept')
        self.assertFalse(data['after']['state'], 'the key is never stored in clear')
        self.assertEqual(data['after']['sheet'], 'st:ai')
        self.assertIn('••••9f2a', data['saved'])
        self.assertNotIn('secret', data['saved'])
        self.assertIsNone(data['savedGo'])
        self.assertIn('••••', data['hidden'])
        self.assertNotIn('9f2a', data['hidden'], 'hidden mode never shows the key suffix')
        self.assertEqual(data['cleared'], {'key': True, 'route': 'openai', 'off': 'true'}, 'replacement input keeps the active profile until confirmation')

    def test_chatgpt_plan_needs_sign_in_and_an_eligible_plan_and_the_device_needs_readiness(self):
        data = browser("""
const go = () => q('[role="dialog"] .st-dock .go');
const out = {};
click('st-open'); click('st-page:ai'); click('st-ai:chatgpt');
out.out = {off: go().getAttribute('aria-disabled'), why: q('#st-ai-why').textContent, row: !!q('[data-action="st-ai-signin"]'), text: dialog()};
page.run('ST.aiPlanOk = false'); click('st-ai-signin');
out.no = {off: go().getAttribute('aria-disabled'), why: q('#st-ai-why').textContent, text: dialog(), retry: !!q('[data-action="st-ai-signin"]')};
click('st-ai-allow:chatgpt'); out.noRoute = page.run('ST.ai.route');
page.run('ST.aiPlanOk = true'); click('st-ai-signin');
out.yes = {off: go().getAttribute('aria-disabled'), text: dialog(), retry: !!q('[data-action="st-ai-signin"]')};
click('st-ai-allow:chatgpt'); out.yesRoute = page.run('ST.ai.route');
click('st-ai:device'); out.ready = {off: go().getAttribute('aria-disabled'), text: dialog()};
click('st-ai-allow:device'); out.readyRoute = page.run('ST.ai.route'); page.run('ST.aiDevice = "unsupported"'); out.panelRoute = page.run('ST.ai.route'); out.panelDevice = page.run('ST.aiDevice');
click('st-ai:device'); out.unavailable = {off: go().getAttribute('aria-disabled'), why: q('#st-ai-why').textContent};
click('st-ai-allow:device'); out.unavailableRoute = page.run('ST.ai.route');
page.run('ST.aiDevice = "ready"'); click('st-ai-allow:device'); out.deviceRoute = page.run('ST.ai.route');
console.log(JSON.stringify(out));
""")
        self.assertEqual((data['out']['off'], data['out']['why'], data['out']['row']), ('true', 'Sign in to ChatGPT to continue.', True))
        self.assertIn('Sign in to ChatGPT', data['out']['text'])
        self.assertEqual((data['no']['off'], data['no']['why'], data['no']['retry']), ('true', 'This ChatGPT plan is not eligible. Choose another route.', True))
        self.assertIn('Not eligible', data['no']['text'])
        self.assertEqual(data['noRoute'], 'off')
        self.assertIsNone(data['yes']['off'])
        self.assertIn('Eligible', data['yes']['text'])
        self.assertFalse(data['yes']['retry'])
        self.assertEqual(data['yesRoute'], 'chatgpt')
        self.assertIsNone(data['ready']['off'])
        self.assertIn('Ready on this iPhone', data['ready']['text'])
        self.assertNotIn('Sent for each question', data['ready']['text'], 'nothing is sent on the device route')
        self.assertEqual(data['readyRoute'], 'device')
        self.assertEqual(data['panelRoute'], 'device', 'a device that becomes unavailable keeps the route; Ask AI shows the reason and never switches (P1 B6)')
        self.assertEqual(data['panelDevice'], 'unsupported')
        self.assertEqual((data['unavailable']['off'], data['unavailable']['why']), ('true', 'This iPhone cannot run the on-device model. Reports still work. You can choose another route in Settings.'))
        self.assertEqual(data['unavailableRoute'], 'device', 'the grey button changes nothing')
        self.assertEqual(data['deviceRoute'], 'device')

    def test_country_comparisons_pick_a_country_show_it_as_the_row_value_and_turn_off(self):
        script = """
const out = {};
click('st-open'); click('st-page:privacy');
out.before = q('[data-action="st-country-pick"]').textContent;
click('st-country-pick');
out.sheet = {text: dialog(), group: q('[role="dialog"] [role="radiogroup"]').getAttribute('aria-label'), radios: page.document.querySelectorAll('[role="dialog"] [role="radio"]').length, off: !!q('[data-action="st-country:off"]'), key: page.run('UI.sheet.key')};
click('st-country:ge');
out.picked = {text: dialog(), checked: q('[data-action="st-country:ge"]').getAttribute('aria-checked'), off: !!q('[data-action="st-country:off"]'), country: page.run('ST.country')};
click('sheet-back'); out.after = q('[data-action="st-country-pick"]').textContent;
click('st-country-pick'); click('st-country:off'); out.off = {country: page.run('ST.country'), row: !!q('[data-action="st-country:off"]')};
click('sheet-back'); out.offRow = q('[data-action="st-country-pick"]').textContent;
page.run('hiddenAmounts = true'); click('st-country-pick'); out.hidden = {text: dialog(), key: page.run('UI.sheet.key')};
console.log(JSON.stringify(out));
"""
        en = browser(script)
        self.assertIn('Off', en['before'])
        self.assertEqual(en['sheet']['key'], 'st-country')
        self.assertEqual(en['sheet']['group'], 'Country')
        self.assertEqual(en['sheet']['radios'], 6)
        self.assertFalse(en['sheet']['off'], 'Turn off appears only when a country is set')
        self.assertIn('public statistics', en['sheet']['text'])
        self.assertIn('In hidden mode, a percentile stays hidden with amounts.', en['sheet']['text'])
        self.assertEqual((en['picked']['checked'], en['picked']['off'], en['picked']['country']), ('true', True, 'ge'))
        self.assertIn('Georgia', en['after'])
        self.assertIsNone(en['off']['country'])
        self.assertFalse(en['off']['row'])
        self.assertIn('Off', en['offRow'])
        self.assertEqual(en['hidden']['key'], 'st-country', 'the page holds no amounts, so hidden mode keeps it')
        ru = browser(script, lang='ru')
        self.assertIn('Выкл.', ru['before'])
        self.assertIn('Отключить', ru['picked']['text'])
        self.assertIn('Страна', ru['sheet']['group'])
        self.assertIn('Грузия', ru['after'])
        self.assertIn('Процентиль скрывается вместе с суммами', ru['after'])

    def test_ai_consent_states_the_route_can_change_and_shared_records(self):
        data = browser("""
page.run("stSetSpaces('persisted'); render()"); /* the test uses the persisted-space fixture (review scenario) */
click('st-open'); click('st-page:ai'); click('st-ai:openai'); const own = dialog();
click('close'); click('st-open'); click('st-switch:home'); click('st-open'); click('st-page:ai'); click('st-ai:openai');
console.log(JSON.stringify({own, shared: dialog()}));
""")
        self.assertIn('Change the route at any time in Settings.', data['own'])
        self.assertNotIn('other members', data['own'])
        self.assertIn('Records of other members can be among the sent records.', data['shared'])

    def test_destructive_copy_is_translated(self):
        data = browser("""
page.run("stSetSpaces('persisted'); render()"); /* the test uses the persisted-space fixture (review scenario) */
click('st-open'); click('st-switch:home'); click('st-open'); click('st-page:data'); click('st-delete-ask');
console.log(JSON.stringify({ask: q('[role="alertdialog"]').textContent}));
""", lang='ru')
        self.assertIn('Участников: 3', data['ask'])
        self.assertNotIn('Members', data['ask'])

    def test_viewer_copy_is_translated_and_names_the_role(self):
        data = browser("""
page.run("stSetSpaces('persisted'); render()"); /* the test uses the persisted-space fixture (review scenario) */
click('st-open'); click('st-join'); page.document.getElementById('st-join-link').value = 'veyrandi://join/studio'; click('st-join-preview'); click('st-join-accept');
console.log(JSON.stringify({text: q('#scroll').textContent}));
""", lang='ru')
        self.assertIn('Ваша роль:', data['text'])
        self.assertNotIn('Read-only', data['text'])

    def test_hidden_mode_masks_the_language_sample_amount(self):
        data = browser("""
click('st-open'); click('st-hide'); click('st-page:language');
console.log(JSON.stringify({text: dialog()}));
""")
        self.assertIn('€••••', data['text'])
        self.assertNotIn('1,234', data['text'])
        self.assertNotRegex(data['text'], r'\d[\d,. \u00a0]*[,.]\d{2}')

    def test_privacy_page_explains_priority_and_turning_the_lock_off_asks_to_authenticate(self):
        for lang, footer, authenticate in (('en', 'Hidden mode and the app lock take priority.', 'Authenticate'), ('ru', 'Режим скрытия и блокировка приложения важнее.', 'Подтвердить')):
            data = browser("""
click('st-open'); click('st-page:privacy');
if (!page.run('ST.lock.on')) click('st-toggle:lock');
const before = dialog();
click('st-toggle:lock');
const asked = {on: page.run('ST.lock.on'), ask: q('.ask')?.textContent || ''};
click('st-ask-cancel');
const cancelled = page.run('ST.lock.on');
click('st-toggle:lock'); click('st-auth-off:lock');
console.log(JSON.stringify({before, asked, cancelled, off: page.run('ST.lock.on'), ask: !!q('.ask')}));
""", lang=lang)
            self.assertIn(footer, data['before'])
            self.assertTrue(data['asked']['on'], 'the lock stays on until the person confirms')
            self.assertIn(authenticate, data['asked']['ask'])
            self.assertTrue(data['cancelled'])
            self.assertFalse(data['off'])
            self.assertFalse(data['ask'])

    def test_entry_setting_drives_the_add_button_and_the_default_account_shows_in_the_form(self):
        data = browser("""
const run = (mode) => { page.run(`ST.entry = '${mode}'; UI.sheet = null; UI.entry = null; render()`); click('add'); return {title: q('[role="dialog"] h2')?.textContent || '', form: !!page.document.getElementById('entry-amount'), focus: page.document.activeElement?.id || ''}; };
const chooser = run('chooser'), amount = run('amount'), form = run('form');
click('st-open'); click('st-page:entry'); const entryPage = dialog(); click('st-entry:amount'); click('close');
click('add'); const viaPanel = !!page.document.getElementById('entry-amount');
click('close'); click('st-open'); click('st-page:account'); click('st-account:Lari account'); click('close');
click('add'); const account = dialog();
page.run("UI.sheet = null; ST.entry = 'chooser'; render()"); click('add'); click('entry:Expense'); click('entry-type:Transfer'); const transfer = dialog();
page.run("stSpace('personal').accounts.push({id: 'a9', name: '<b>Mine</b>', type: 'bank', balance: 0}); ST.defaultAccount = '<b>Mine</b>'; UI.sheet = null; render()"); click('add'); click('entry:Expense'); const escaped = q('[role="dialog"]').innerHTML;
console.log(JSON.stringify({chooser, amount, form, entryPage, viaPanel, account, transfer, escaped}));
""")
        self.assertFalse(data['chooser']['form'])
        self.assertTrue(data['amount']['form'])
        self.assertEqual(data['amount']['focus'], 'entry-amount')
        self.assertTrue(data['form']['form'])
        self.assertNotEqual(data['form']['focus'], 'entry-amount')
        self.assertNotIn('voice', data['entryPage'])
        self.assertNotIn('receipt', data['entryPage'])
        self.assertTrue(data['viaPanel'])
        self.assertIn('Saves to Personal · Lari account', data['account'])
        self.assertIn('Lari account', data['transfer'])  # the Transfer form takes the default account as its From account
        self.assertIn('&lt;b&gt;Mine&lt;/b&gt;', data['escaped'])
        self.assertNotIn('<b>Mine</b>', data['escaped'])

    def test_theme_system_resolves_with_the_iphone_appearance_and_panel_changes_sync_the_radio(self):
        data = browser("""
page.run("window.matchMedia = (q) => ({ matches: true, media: q })");
click('st-open'); click('st-page:appearance');
click('st-theme:dark'); const dark = page.run('S.dark');
click('st-theme:system'); const system = {dark: page.run('S.dark'), theme: page.run('ST.theme')};
page.run("window.matchMedia = (q) => ({ matches: false, media: q })"); click('st-theme:system'); const light = page.run('S.dark');
page.run("S.dark = true; ST.theme = 'dark'"); page.run("document.querySelector('#panel [data-act=\\"mode:light\\"]')?.click()");
const radios = [...page.document.querySelectorAll('[role="dialog"] [role="radio"]')].slice(0, 3).map((x) => x.getAttribute('aria-checked'));
console.log(JSON.stringify({dark, system, light, panelTheme: page.run('ST.theme'), radios}));
""")
        self.assertTrue(data['dark'])
        self.assertEqual(data['system'], {'dark': True, 'theme': 'system'})
        self.assertFalse(data['light'])
        self.assertEqual(data['panelTheme'], 'light')

    def test_notification_and_lock_screen_samples_mask_amounts_and_leave_the_app_locks_when_immediate(self):
        data = browser("""
click('st-open'); click('st-page:privacy');
const off = dialog();
click('st-toggle:notifAmounts'); click('st-lockscreen:full');
const on = dialog();
click('st-hide'); const hidden = dialog(); click('st-hide');
page.run("stPanel('leave')"); const kept = page.run('ST.lock.locked');
page.run("ST.lock.on = true; ST.lock.after = '5m'; stPanel('leave')"); const timed = page.run('ST.lock.locked');
page.run("ST.lock.after = 'immediately'; stPanel('leave'); render()");
console.log(JSON.stringify({off, on, hidden, kept, timed, locked: page.run('ST.lock.locked'), cover: !!q('.st-lock')}));
""")
        self.assertIn('Rent is due tomorrow · ••••', data['off'])
        self.assertIn('1 payment due tomorrow', data['off'])
        self.assertIn('Rent is due tomorrow · €702.00', data['on'])
        self.assertIn('Rent · €702.00 · tomorrow', data['on'])
        self.assertIn('Rent is due tomorrow · ••••', data['hidden'])
        self.assertNotIn('702', data['hidden'])
        self.assertFalse(data['kept'])
        self.assertFalse(data['timed'])
        self.assertTrue(data['locked'])
        self.assertTrue(data['cover'])

    def test_lock_cover_failure_and_passcode_fallback_never_bypass_the_lock(self):
        data = browser("""
page.run("ST.lock.on = true; stPanel('lock'); stPanel('auth-fail'); render()");
click('st-unlock');
const face = { locked: page.run('ST.lock.locked'), alert: q('.st-lock [role="alert"]')?.textContent, dest: q('.st-lock').textContent, inert: q('#scroll').getAttribute('inert') !== null };
click('st-pc-open');
const pad = page.document.querySelectorAll('.st-pc .key').length, dots = page.document.querySelectorAll('.st-pc .dots i').length;
const type = (c) => [...c].forEach((k) => click('st-pc:' + k));
type('111111');
const wrong = { locked: page.run('ST.lock.locked'), alert: q('.st-pc [role="alert"]')?.textContent, code: page.run('ST.lock.code') };
type('12'); click('st-pc:del'); const partial = page.run('ST.lock.code');
type('23456');
const after = { locked: page.run('ST.lock.locked'), cover: !!q('.st-lock') };
console.log(JSON.stringify({ face, pad, dots, wrong, partial, after }));
""")
        self.assertTrue(data['face']['locked'])
        self.assertEqual(data['face']['alert'], 'Face ID did not recognize you. Try again or use the passcode.')
        self.assertIn('After unlock:', data['face']['dest'])
        self.assertTrue(data['face']['inert'])
        self.assertEqual((data['pad'], data['dots']), (11, 6))
        self.assertTrue(data['wrong']['locked'])
        self.assertEqual(data['wrong']['alert'], 'The passcode is not correct. Try again.')
        self.assertEqual(data['wrong']['code'], '')
        self.assertEqual(data['partial'], '1')
        self.assertFalse(data['after']['locked'])
        self.assertFalse(data['after']['cover'])

    def test_face_id_unlocks_when_authentication_works_and_return_follows_the_delay(self):
        data = browser("""
page.run("ST.lock.on = true; ST.lock.after = '5m'; stPanel('leave')"); const leave = page.run('ST.lock.locked');
const label = page.run("stPanelMarkup((on, label) => label + '|')");
page.run("stPanel('return'); render()"); const locked = page.run('ST.lock.locked');
click('st-unlock'); const open = page.run('ST.lock.locked');
console.log(JSON.stringify({ leave, locked, open, label }));
""")
        self.assertFalse(data['leave'])
        self.assertTrue(data['locked'])
        self.assertFalse(data['open'])
        self.assertIn('Return after 5 minutes|', data['label'])

    def test_back_restores_the_body_scroll_and_focuses_the_exact_row(self):
        data = browser("""
click('st-open');
q('[role="dialog"] .body').scrollTop = 700;
const row = page.document.querySelectorAll('[role="dialog"] [data-action="st-page:privacy"]');
row[row.length - 1].click();
const stack = q('[role="dialog"]').getAttribute('data-stack');
click('sheet-back');
const rows = [...page.document.querySelectorAll('[role="dialog"] [data-action="st-page:privacy"]')];
console.log(JSON.stringify({count: rows.length, scroll: q('[role="dialog"] .body').scrollTop, focusIndex: rows.indexOf(page.document.activeElement), stack, root: q('[role="dialog"]').getAttribute('data-stack')}));
""")
        self.assertEqual(data['count'], 2, 'the quick button and the Privacy row share one action')
        self.assertEqual(data['scroll'], 700)
        self.assertEqual(data['focusIndex'], 1, 'Back focuses the Privacy row that opened the page, not the quick button')
        self.assertEqual(data['stack'], 'settings')
        self.assertEqual(data['root'], 'settings', 'every Settings level shares one detent')

    def test_one_off_notices_over_settings_keep_their_content_height(self):
        data = browser("""
click('st-open'); click('st-page:connections');
const level = q('[role="dialog"]').getAttribute('data-stack');
q('[data-action^="st-na:"]').click();
console.log(JSON.stringify({level, stack: q('[role="dialog"]').getAttribute('data-stack'), text: dialog()}));
""")
        self.assertEqual(data['level'], 'settings')
        self.assertNotIn('In the full app', data['text'])
        self.assertIsNone(data['stack'])

    def test_customize_from_settings_has_back_and_returns_to_settings(self):
        data = browser("""
click('st-open'); click('st-customize');
const out = {back: !!q('[data-action="sheet-back"]'), parent: !!page.run('UI.sheet.parent'), cancel: !!q('[data-action="dashboard-done"]') && [...page.document.querySelectorAll('[role="dialog"] button')].some((b) => b.textContent === 'Cancel')};
const first = page.run('UI.draftDashboard.order[0]'); click('dash-row:' + first); click('dashboard:hide:' + first); /* Hide is an item of the row menu (audit OT-02) */
out.kept = !!q('[data-action="sheet-back"]');
click('dashboard-done');
out.afterDone = dialog().includes('Customize Overview') && !!q('[data-action="st-customize"]');
click('st-customize');
const cancel = [...page.document.querySelectorAll('[role="dialog"] button')].find((b) => b.textContent === 'Cancel'); cancel.click();
out.afterCancel = !!q('[data-action="st-customize"]');
console.log(JSON.stringify(out));
""")
        self.assertTrue(data['back'])
        self.assertTrue(data['parent'])
        self.assertTrue(data['cancel'])
        self.assertTrue(data['kept'], 'a block change keeps the Back path')
        self.assertTrue(data['afterDone'], 'Done returns to Settings')
        self.assertTrue(data['afterCancel'], 'Cancel returns to Settings')

    def test_condensed_toolbar_keeps_the_inline_title_whole(self):
        """Real widths are checked in a browser at the compact profile; this guards the rules."""
        css = MOCKUP.read_text(encoding='utf-8')
        title = next(line for line in css.splitlines() if line.startswith('.toolbar .ttl b{'))
        for rule in ('white-space:nowrap', 'overflow-wrap:normal', 'word-break:normal', 'overflow:hidden', 'text-overflow:ellipsis'):
            self.assertIn(rule, title, 'the inline title never breaks inside a word')
        self.assertNotIn('.toolbar .ttl b,', css, 'no later rule makes the inline title wrap again')
        avatar = next(line for line in css.splitlines() if line.startswith('.past-title .toolbar .tb.avatar{'))
        for rule in ('opacity:0', 'pointer-events:none', 'visibility:hidden', 'width:0'):
            self.assertIn(rule, avatar, 'the avatar fades out with the large title and gives its width to the title')
        # audit OT-27 (2026-10-14): the iPhone keeps the Add label at the compact width and at xxL; the label hides only, at the compact width, after the large title has scrolled away (IP-09 removed the iPad xxL rule)
        self.assertNotIn('.device[data-profile="compact"] .toolbar .tb.add span,.app.xl .toolbar .tb.add span{display:none}', css)
        self.assertIn('.device[data-profile="compact"] .past-title .toolbar .tb.add span{display:none}', css)
        self.assertNotIn('.device[data-profile^="ipad"] .app.xl .toolbar .tb.add', css)  # IP-09: a regular iPad width shows the label at xxL too
        self.assertIn('.toolbar .ttl small,.app.xl .toolbar .ttl small{display:none}', css)
        data = browser("""
const toolbar = page.run('toolbar()');
console.log(JSON.stringify({toolbar, avatar: /class="tb glass avatar"/.test(toolbar), label: /data-action="add" aria-label="Add"/.test(toolbar)}));
""")
        self.assertTrue(data['avatar'])
        self.assertTrue(data['label'], 'Add keeps its accessible name when only the icon shows')

    def test_monogram_is_a_whole_grapheme_and_shared_initials_get_distinct_marks(self):
        data = browser("""
page.run("stSetSpaces('persisted'); render()"); /* the test uses the persisted-space fixture (review scenario) */
const mark = (name) => { page.run(`ST.spaces.push({ id: 't', name: ${JSON.stringify(name)}, shared: false, members: [{ id: 'you', role: 'Owner' }], invites: [] })`); const html = page.run("stAv(ST.spaces[ST.spaces.length - 1])"); page.run('ST.spaces.pop()'); return html.replace(/<[^>]+>/g, ''); };
const cp = (...c) => String.fromCodePoint(...c), flag = mark(cp(0x1F1EC, 0x1F1EA) + ' Georgia'), zwj = mark(cp(0x1F468, 0x200D, 0x1F469, 0x200D, 0x1F467) + ' Family');
page.run("ST.spaces.push({ id: 'hol', name: 'Holiday', shared: false, members: [{ id: 'you', role: 'Owner' }], invites: [] })");
const home = page.run("stAv(ST.spaces.find((x) => x.id === 'home'))").replace(/<[^>]+>/g, ''), holiday = page.run("stAv(ST.spaces.find((x) => x.id === 'hol'))").replace(/<[^>]+>/g, '');
const ring = page.run("stAv(stSpace(), ' lg cur')");
console.log(JSON.stringify({flag: [...flag].map((c) => c.codePointAt(0)), zwj: [...zwj].map((c) => c.codePointAt(0)), home, holiday, ring}));
""")
        self.assertEqual(data['flag'], [0x1F1EC, 0x1F1EA])
        self.assertEqual(data['zwj'], [0x1F468, 0x200D, 0x1F469, 0x200D, 0x1F467])
        self.assertNotEqual(data['home'], data['holiday'])
        self.assertTrue(data['home'].startswith('H') and data['holiday'].startswith('H'))
        self.assertIn('av lg cur', data['ring'])

    def test_long_space_name_clamps_in_the_menu_and_toolbar_and_the_fixture_has_one(self):
        css = MOCKUP.read_text(encoding='utf-8')
        self.assertRegex(css, r'\.toolbar \.ttl small\{[^}]*overflow:hidden;text-overflow:ellipsis')
        self.assertRegex(css, r'\.toolbar \.ttl\{[^}]*max-height:44px;overflow:hidden')
        self.assertRegex(css, r'\.menu button\{[^}]*min-width:0')
        self.assertRegex(css, r'\.menu button \.ml\{[^}]*-webkit-line-clamp:2')
        self.assertRegex(css, r'\.av\{[^}]*background:var\(--fill\);color:var\(--label\)')
        data = browser("""
page.run("stSetSpaces('persisted'); render()"); /* the test uses the persisted-space fixture (review scenario) */
page.run("selectReviewScenario('long'); ST.space = 'home'"); page.run('render()');
const name = page.run('stName(stSpace())'), sub = q('.spacebtn').textContent;
click('space');
const items = [...page.document.querySelectorAll('.menu .ml')].map((x) => x.textContent);
page.run("ST.space = 'personal'; selectReviewScenario('normal')");
console.log(JSON.stringify({len: [...name].length, sub, items, after: page.run('stName(stSpace())')}));
""")
        self.assertEqual(data['len'], 60)
        self.assertIn('Pochaev', data['sub'])
        self.assertIn(data['sub'].strip(), data['items'])
        self.assertEqual(data['after'], 'Personal')

    def test_row_labels_keep_priority_and_russian_titles_stay_short(self):
        data = browser("""
click('st-open');
const row = (label) => [...page.document.querySelectorAll('[role="dialog"] .cell')].find((x) => x.textContent.includes(label))?.querySelector('.v')?.textContent;
const appearance = row('Оформление');
click('st-page:privacy');
console.log(JSON.stringify({appearance, title: q('[role="dialog"] .nav h2').textContent}));
""", lang='ru')
        self.assertEqual(data['appearance'].strip(), 'Как в системе')
        self.assertNotIn('·', data['appearance'])
        self.assertEqual(data['title'], 'Приватность и блокировка')
        html = MOCKUP.read_text(encoding='utf-8')
        key = next(line for line in html.splitlines() if line.startswith('.grp .cell .k{'))
        self.assertNotIn('overflow-wrap:anywhere', key)
        self.assertIn('overflow-wrap:normal', key)  # a label wraps between words (DESIGN.md section 11, 2026-10-15); test_mockup_form_labels measures it

    def test_new_surfaces_grow_at_the_xxl_size(self):
        html = MOCKUP.read_text(encoding='utf-8')
        css = html[html.index('/* LANE:settings CSS'):html.index('/* /LANE:settings CSS')]
        for selector in ('.st-setup .help', '.st-setup .why', '.st-setup .step', '.st-field', '.st-quick small', '.st-setup .error', '.st-lock p', '.st-empty p', '.st-setup .go', '.st-lock .go', '.st-lock .alt', '.st-lock h2', '.st-empty h2', '.st-quick button'):
            self.assertIn('.app.xl ' + selector, css, selector)

    def test_choice_groups_are_radiogroups_with_one_tab_stop_and_arrow_keys(self):
        data = browser("""
click('st-open'); click('st-page:appearance');
const group = () => [...page.document.querySelectorAll('[role="dialog"] [role="radiogroup"]')].find((g) => g.querySelector('[data-action^="st-pal:"]'));
const state = () => [...group().querySelectorAll('[role="radio"]')].map((r) => [r.dataset.action.split(':')[1], r.getAttribute('aria-checked'), r.getAttribute('tabindex')]);
const before = state();
group().querySelector('[aria-checked="true"]').focus();
const key = (k) => group().dispatchEvent({type: 'keydown', key: k});
key('ArrowDown'); const down = state(); const focusDown = page.document.activeElement.dataset.action;
key('ArrowUp'); key('ArrowUp'); const wrap = state();
key('Home'); const home = state()[0][1]; key('End'); const end = state().at(-1)[1];
console.log(JSON.stringify({before, down, focusDown, wrap, home, end}));
""")
        self.assertEqual([r[1] for r in data['before']], ['true'] + ['false'] * (len(data['before']) - 1))
        self.assertEqual(len(data['before']), 4, 'Slate, Sage, Stone, Graphite')
        self.assertEqual([r[2] for r in data['before']], ['0'] + ['-1'] * 3)
        self.assertEqual([r[1] for r in data['down']], ['false', 'true', 'false', 'false'])
        self.assertEqual([r[2] for r in data['down']], ['-1', '0', '-1', '-1'])
        self.assertEqual(data['focusDown'], 'st-pal:' + data['down'][1][0])
        self.assertEqual(data['wrap'][-1][1], 'true', 'ArrowUp from the first radio wraps to the last')
        self.assertEqual(data['home'], 'true')
        self.assertEqual(data['end'], 'true')

    def test_space_menu_exposes_the_current_space_and_the_switch_keeps_text_out_of_its_name(self):
        data = browser("""
page.run("stSetSpaces('persisted'); render()"); /* the test uses the persisted-space fixture (review scenario) */
click('space');
const items = [...q('.menu').querySelectorAll('[role="menuitemradio"]')].map((x) => [x.getAttribute('aria-checked'), x.dataset.action]);
const plain = q('.menu').querySelectorAll('[role="menuitem"]').length;
click('menu-close'); click('st-open');
const root = q('[role="dialog"]').innerHTML;
const hide = q('[data-action="st-hide"]');
console.log(JSON.stringify({items, plain, empty: root.includes('aria-label=""'), groups: [...page.document.querySelectorAll('[role="dialog"] .grp')].map((g) => [g.getAttribute('role'), !!(g.getAttribute('aria-label') || g.getAttribute('aria-labelledby'))]), heading: q('[role="dialog"] .sh2').getAttribute('role') + q('[role="dialog"] .sh2').getAttribute('aria-level'), small: hide.querySelector('small').getAttribute('aria-hidden'), lang: page.run("stLanguagePage()").includes('lang="ru"')}));
""")
        self.assertEqual(data['items'], [['true', 'st-switch:personal'], ['false', 'st-switch:home']])
        self.assertEqual(data['plain'], 3)
        self.assertFalse(data['empty'])
        self.assertTrue(all(named == (role is not None) for role, named in data['groups']), 'a group has a role exactly when it has a name')
        self.assertEqual(data['heading'], 'heading3')
        self.assertEqual(data['small'], 'true')
        self.assertTrue(data['lang'])

    def test_russian_copy_covers_the_lane_and_keeps_typed_names_and_terms(self):
        lane = MOCKUP.read_text(encoding='utf-8').split('/* LANE:settings JS')[1].split('/* /LANE:settings JS */')[0]
        keys = sorted({m for q, m in re.findall(r"\btr\((['\"])((?:(?!\1).)+)\1\)", lane)})
        data = browser("""
const keys = %s;
const titles = Object.values(page.run('ST_PAGES')).map((p) => typeof p[0] === 'string' ? p[0] : null).filter(Boolean);
const has = (k) => page.run(`Object.hasOwn(RU_COPY, ${JSON.stringify(k)})`);
const stKeys = page.run("Object.keys(MESSAGES).filter((k) => k.startsWith('st') && !MESSAGES[k][1])");
click('st-open'); click('st-page:account');
const account = dialog();
click('close');
page.run("ST.sync = 'offline'"); click('st-open'); click('st-page:sync');
const sync = {title: q('[role="dialog"]').textContent, text: dialog()};
console.log(JSON.stringify({missing: keys.filter((k) => !has(k)), titles: titles.filter((k) => !has(k)), stKeys, account, sync}));
""" % json.dumps(keys), lang='ru')
        self.assertEqual(data['missing'], [], 'every tr() key of the lane has a Russian entry')
        self.assertEqual(data['titles'], [], 'every Settings page title has a Russian entry')
        self.assertEqual(data['stKeys'], [])
        self.assertIn('Основной', data['account'], 'a seeded account name follows the app language; a name a person typed stays as typed (PC-21)')
        self.assertIn('Кредитная карта', data['account'])
        self.assertIn('Синхронизация и копии', data['sync']['title'])
        self.assertIn('Операция добавлена', data['sync']['text'])
        self.assertIn('Категория изменена', data['sync']['text'])


    def test_one_term_one_row_name_and_whole_phrases_in_en_and_ru(self):
        script = """
page.run("stSetSpaces('persisted'); render()"); /* the test uses the persisted-space fixture (review scenario) */
const text = (sel) => q(sel)?.textContent || '';
const out = {};
click('st-open');
const root = dialog();
out.rootRows = [...page.document.querySelectorAll('[role="dialog"] .cell')].map((c) => c.textContent);
out.spaceActions = [...page.document.querySelectorAll('[role="dialog"] .grp')].map((g) => g.getAttribute('aria-label')).filter(Boolean);
click('st-page:sync'); out.syncTitle = text('[role="dialog"] .nav h2'); out.syncGroup = text('[role="dialog"] .sh2');
click('sheet-back'); click('st-page:whatsnew'); out.whatsnew = dialog();
click('sheet-back'); click('st-page:ai'); click('st-ai:chatgpt'); out.useChatgpt = [...page.document.querySelectorAll('[role="dialog"] .st-dock .go')].map((b) => b.textContent);
click('sheet-back'); click('st-ai:openai'); out.useOpenai = text('[role="dialog"] .st-dock .go');
click('sheet-back'); click('st-ai:anthropic'); out.useAnthropic = text('[role="dialog"] .st-dock .go');
click('sheet-back'); click('st-ai:openrouter'); out.useOpenrouter = text('[role="dialog"] .st-dock .go');
click('close');
page.run("ST.space = 'home'; render()"); click('st-open'); click('st-page:members'); click('st-role:anna');
out.roleTitle = text('[role="dialog"] .nav h2'); out.roleHeaders = [...page.document.querySelectorAll('[role="dialog"] .sh2')].map((h) => h.textContent);
out.roleGroup = q('[role="dialog"] [role="radiogroup"]').getAttribute('aria-label');
click('close');
page.run("ST.space = 'personal'; ST.setup = {step: 1, currency: '', name: '', type: 'bank', balance: '', saving: false}; render()");
out.setup = [text('.st-setup h1'), text('.st-setup .intro')];
console.log(JSON.stringify(out));
"""
        en = browser(script)
        ru = browser(script, lang='ru')
        self.assertEqual(en['syncTitle'], 'Sync and backup')
        self.assertEqual(en['syncGroup'].split('Status')[0], '', 'the first group of the sync page is Status')
        self.assertTrue(any(c.startswith('Sync and backup') for c in en['rootRows']))
        self.assertFalse(any('iCloud sync' in c for c in en['rootRows']))
        self.assertTrue(any(c.startswith('Customize Overview') for c in en['rootRows']))
        self.assertFalse(any('Dashboard layout' in c for c in en['rootRows']))
        self.assertIn('Space actions', en['spaceActions'])
        self.assertIn('Changes in this version', en['whatsnew'])
        self.assertNotIn('first launch', en['whatsnew'], 'the suppression rule is a handoff rule, not UI copy')
        self.assertEqual(en['useChatgpt'][0], 'Use your ChatGPT plan')
        self.assertEqual((en['useOpenai'], en['useAnthropic'], en['useOpenrouter']), ('Use your OpenAI key', 'Use your Anthropic key', 'Use your OpenRouter key'))
        self.assertEqual(en['roleTitle'], 'Role of Anna')
        self.assertEqual(en['roleHeaders'], [], 'the title names the role page, so no group header repeats it')
        self.assertEqual(en['roleGroup'], 'Role of Anna')
        self.assertEqual(en['setup'][0], 'Reporting currency')
        self.assertEqual(en['setup'][1], '', 'the step title names the choice; no intro restates it')
        self.assertTrue(any(c.startswith('Notifications') and c.endswith('on') and re.search(r'\d+\son$', c) for c in en['rootRows']), 'a count has a unit')
        self.assertTrue(any(re.search(r'Categories and tags\d+\scategories$', c) for c in en['rootRows']))
        self.assertTrue(any(re.search(r'Templates\d+\stemplates$', c) for c in en['rootRows']))
        self.assertTrue(any(c.startswith('Privacy and lock') and c.endswith('Lock off') for c in en['rootRows']))
        self.assertTrue(any(c.startswith('Sync and backup') for c in ru['rootRows']) is False)
        self.assertTrue(any(c.startswith('Синхронизация и копии') for c in ru['rootRows']))
        self.assertTrue(any(c.startswith('Настроить обзор') for c in ru['rootRows']))
        self.assertIn('Действия с пространствами', ru['spaceActions'])
        self.assertIn('Что изменилось в этой версии', ru['whatsnew'])
        self.assertEqual(ru['syncTitle'], 'Синхронизация и копии')
        self.assertEqual(ru['useChatgpt'][0], 'Использовать ваш тариф ChatGPT')
        self.assertEqual((ru['useOpenai'], ru['useAnthropic'], ru['useOpenrouter']), ('Использовать ваш ключ OpenAI', 'Использовать ваш ключ Anthropic', 'Использовать ваш ключ OpenRouter'))
        self.assertEqual(ru['roleTitle'], 'Роль: Anna')
        self.assertEqual(ru['roleGroup'], 'Роль: Anna')
        self.assertEqual(ru['setup'][0], 'Валюта отчётов')
        self.assertEqual(ru['setup'][1], '')
        self.assertTrue(any(re.search(r'Уведомления\d+\sвключено$', c) for c in ru['rootRows']))
        self.assertTrue(any(c.startswith('Приватность и блокировка') and c.endswith('Без блокировки') for c in ru['rootRows']))

    def test_russian_pages_have_no_mixed_language_rows_and_one_term_for_the_prototype(self):
        data = browser("""
const flat = () => q('[role="dialog"]').innerHTML.replace(/<[^>]*>/g, ' ');
const pages = Object.keys(page.run('ST_PAGES')).filter((k) => !['root', 'role', 'invite'].includes(k));
const texts = {};
click('st-open'); texts.root = flat();
for (const k of pages) { page.run(`stShow(${JSON.stringify(k)}, null)`); texts[k] = flat(); }
page.run("stShow('ai', null)");
for (const r of ['chatgpt', 'openai', 'anthropic', 'openrouter', 'device']) { click('st-ai:' + r); texts['consent-' + r] = flat(); click('sheet-back'); }
page.run("ST.aiDevice = 'off'"); click('st-ai:device'); texts.deviceOff = flat(); click('sheet-back'); page.run("ST.aiDevice = 'ready'");
click('st-ai:chatgpt'); click('st-ai-signin'); texts.chatgptIn = flat(); click('sheet-back'); page.run("ST.ai.chatgpt = 'out'; ST.aiPlanOk = false"); click('st-ai:chatgpt'); click('st-ai-signin'); texts.chatgptNo = flat(); click('sheet-back');
click('close'); page.run("stShow('privacy', null)"); click('st-country-pick'); click('st-country:ge'); texts.country = flat(); click('sheet-back'); texts.privacyCountry = flat();
texts._data = page.run("[...new Set(D.ledger.map(payeeOf)), ...D.ledger.map((x) => x.title)].join(' ')");
console.log(JSON.stringify(texts));
""", lang='ru')
        allowed = {'Veyrandi', 'iPhone', 'iPad', 'iCloud', 'Face', 'ID', 'Intelligence', 'OpenAI', 'Anthropic', 'OpenRouter', 'ChatGPT', 'CSV', 'OFX', 'PDF', 'EUR', 'GEL', 'RUB', 'USD', 'Siri', 'Apple', 'Pay', 'StandBy', 'API', 'sk', 'Geist', 'Vercel', 'OFL', 'Lucide', 'ISC', 'Home', 'Anna', 'Lev', 'Studio', 'Everyday', 'Credit', 'card', 'Savings', 'Cash', 'Rent', 'Coffee', 'Metro', 'Supermarket', 'Market', 'Wi', 'Fi', 'Lock', 'Screen', 'English', 'JSON', 'Lari', 'account', 'food', 'friends', 'home', 'travel', 'work'} | {p['name'] for p in json.loads((ROOT / 'docs/design/color-tokens.json').read_text())['palettes'].values()}
        allowed |= set(re.findall(r'[A-Za-z]{2,}', data.pop('_data')))  # the payees page lists the payee names of the records, which are data and keep their text
        mixed = {}
        for name, text in data.items():
            words = {w for w in re.findall(r'[A-Za-z]{2,}', text)} - allowed
            if words:
                mixed[name] = sorted(words)
        self.assertEqual(mixed, {}, 'a Russian page has no English words outside brand names, palette names, and typed data (account names, tags)')
        every = ' '.join(data.values())
        for stale in ('превью', 'просмотре', 'резервном наборе', 'Основная валюта'):
            self.assertNotIn(stale, every)

    def test_sync_is_listed_with_the_person_on_all_spaces(self):
        data = browser("""
click('st-open');
const parts = q('[role="dialog"]').innerHTML.split('<p class="sh2"').slice(1);
console.log(JSON.stringify(parts.map((x) => [x.replace(/<[^>]*>/g, ' ').trim().split('  ')[0], x.includes('data-action="st-page:sync"')])));
""")
        self.assertEqual([name.split('>')[-1] for name, has in data if has], ['You · all spaces'], data)

    def test_sync_state_shows_on_every_root_and_the_avatar_names_a_conflict(self):
        data = browser("""
page.run("stSetSpaces('persisted'); render()"); /* the test uses the persisted-space fixture (review scenario) */
const roots = ['overview','transactions','planning','capital','analytics'], out = {};
for (const state of ['synced','offline','conflict']) {
  page.run(`ST.sync = '${state}'`);
  out[state] = roots.map((name) => { page.run(`S.screen = '${name}'; render()`); const b = q('#scroll .st-sync'); return [b ? b.textContent.trim() : null, b ? b.getAttribute('role') : null, b ? !!b.querySelector('[data-action="st-page:sync"]') : null, q('[data-action="st-open"]').getAttribute('aria-label'), !!q('.tb.avatar .badge svg')]; });
}
page.run("ST.sync = 'offline'; S.screen = 'overview'; render()"); click('st-page:sync');
const opened = q('[role="dialog"]').textContent; click('close');
page.run("ST.sync = 'offline'; ST.lock.on = true; ST.lock.locked = true; render()");
const locked = !!q('#scroll .st-sync');
page.run("ST.lock.locked = false; ST.lock.on = false; ST.sync = 'offline'; render(); ST.space = 'home'; render()");
const home = q('#scroll .st-sync')?.textContent.trim();
page.run("ST.space = 'personal'; ST.sync = 'conflict'; S.lang = 'ru'; render()");
console.log(JSON.stringify({out, opened, locked, home, ru: q('#scroll .st-sync').textContent.trim(), ruLabel: q('[data-action="st-open"]').getAttribute('aria-label')}));
""")
        for name in range(5):
            self.assertIsNone(data['out']['synced'][name][0], 'a synced state shows no banner')
            self.assertEqual(data['out']['synced'][name][3], 'Settings and spaces · Personal')
            self.assertEqual(data['out']['offline'][name][:3], ['Offline · 2 changes wait on this iPhoneDetails', 'status', True])
            self.assertFalse(data['out']['offline'][name][4], 'the badge marks a conflict only')
            self.assertEqual(data['out']['conflict'][name][:3], ['1 change needs reviewReview', 'status', True])
            self.assertEqual(data['out']['conflict'][name][3], 'Settings and spaces · Personal, 1 change needs review')
            self.assertTrue(data['out']['conflict'][name][4])
        self.assertIn('Sync and backup', data['opened'])
        self.assertIn('Devices', data['opened'], 'the banner button opens Settings at the sync page')
        self.assertFalse(data['locked'], 'the lock cover keeps the banner out')
        self.assertEqual(data['home'], 'Offline · Changes sync when the connection returnsDetails', 'a space lists only its own queue')
        self.assertIn('1 изменение нужно проверить', data['ru'])
        self.assertIn('1 изменение нужно проверить', data['ruLabel'])

    def test_banner_titles_are_two_or_three_words_and_the_invitation_preview_is_a_card(self):
        data = browser("""
page.run("stSetSpaces('persisted'); render()"); /* the test uses the persisted-space fixture (review scenario) */
const titles = () => [...page.document.querySelectorAll('[role="dialog"] .banner')].map((b) => b.querySelector('b')?.textContent || '');
const out = {join: {}};
click('st-open'); click('st-join');
for (const t of ['expired', 'revoked', 'member', 'other', 'hello']) { page.document.getElementById('st-join-link').value = t === 'hello' ? t : 'veyrandi://join/studio' + (t === 'other' ? '' : '-' + t) + (t === 'other' ? '-x' : ''); click('st-join-preview'); out.join[t] = titles(); }
page.document.getElementById('st-join-link').value = 'veyrandi://join/studio'; click('st-join-preview');
out.card = {banners: page.document.querySelectorAll('[role="dialog"] .banner').length, card: !!q('[role="dialog"] .st-invite')};
click('close'); page.run("ST.space = 'home'; render()");
click('st-open'); click('st-page:members'); click('st-invite');
out.invitePreview = {banners: page.document.querySelectorAll('[role="dialog"] .banner').length, card: !!q('[role="dialog"] .st-invite')};
click('st-invite-create'); out.created = titles();
click('close');
page.run("ST.setup = {step: 3, currency: 'EUR', name: 'Everyday', type: 'bank', balance: '1', saving: false, failed: true}; render()");
out.setup = titles();
console.log(JSON.stringify(out));
""")
        titles = [t for ts in data['join'].values() for t in ts] + data['created'] + data['setup']
        self.assertEqual(len(titles), 7, data)
        for t in titles:
            self.assertTrue(2 <= len(t.split()) <= 3, t)
        self.assertEqual(data['join']['expired'], ['Link expired'])
        self.assertEqual(data['created'], ['Invitation created'])
        self.assertEqual(data['setup'], ['Not saved'])
        self.assertEqual(data['card'], {'banners': 0, 'card': True})
        self.assertEqual(data['invitePreview'], {'banners': 0, 'card': True})

    def test_appearance_lists_the_default_palette_first_and_explains_haptics(self):
        data = browser("""
click('st-open'); click('st-page:appearance');
const group = [...page.document.querySelectorAll('[role="dialog"] [role="radiogroup"]')].find((g) => g.querySelector('[data-action^="st-pal:"]'));
const foot = [...page.document.querySelectorAll('[role="dialog"] .st-foot')].map((x) => x.textContent);
console.log(JSON.stringify({palettes: [...group.querySelectorAll('[role="radio"]')].map((r) => [r.dataset.action.split(':')[1], r.textContent]), foot, html: q('[role="dialog"]').innerHTML, dialog: dialog()}));
""")
        tokens = json.loads((ROOT / 'docs/design/color-tokens.json').read_text())
        self.assertEqual([p[0] for p in data['palettes']], list(tokens['palettes']), 'the palettes of the token source, in order')
        self.assertEqual(data['palettes'][0][0], tokens['defaultPalette'], 'the default palette is listed first (DESIGN.md section 9)')
        self.assertIn('Default', data['palettes'][0][1])
        self.assertNotIn('Proposal', data['dialog'])
        self.assertIn('Native control feedback follows the iPhone setting.', data['foot'])
        self.assertLess(data['html'].index('Haptics'), data['html'].index('Native control feedback'), 'the footer closes the Feedback group')
        self.assertLess(data['html'].index('Native control feedback'), data['html'].index('App icon'))

    def test_hide_amounts_tile_keeps_the_state_glyph_and_shows_the_on_state(self):
        data = browser("""
click('st-open');
const glyph = () => q('.st-quick [data-action="st-hide"] .sf')?.innerHTML.length;
const tile = () => ({on: q('.st-quick [data-action="st-hide"]').getAttribute('aria-checked'), small: q('.st-quick [data-action="st-hide"] small').textContent, svg: q('.st-quick [data-action="st-hide"]').innerHTML.replace(/<small.*/, '')});
const off = tile(); click('st-hide'); const on = tile();
console.log(JSON.stringify({off, on}));
""")
        self.assertEqual((data['off']['on'], data['off']['small']), ('false', 'Off'))
        self.assertEqual((data['on']['on'], data['on']['small']), ('true', 'On'))
        self.assertNotEqual(data['off']['svg'], data['on']['svg'], 'the glyph follows the state: eye when shown, eye.slash when hidden')
        css = MOCKUP.read_text(encoding='utf-8')
        self.assertIn('.st-quick button[aria-checked=true]{background:color-mix(', css)
        self.assertIn('.st-quick button[aria-checked=true] .sf{color:var(--tint)}', css)

    def test_rows_without_an_icon_keep_the_icon_column_in_mixed_groups(self):
        data = browser("""
const out = {};
click('st-open'); click('st-page:currency'); out.currency = [...page.document.querySelectorAll('[role="dialog"] .grp')].map((g) => [...g.querySelectorAll('.cell')].map((c) => c.innerHTML.slice(0, 22)));
click('sheet-back'); click('st-page:connections'); out.connections = [...page.document.querySelectorAll('[role="dialog"] .grp')].map((g) => [...g.querySelectorAll('.cell')].map((c) => c.innerHTML.slice(0, 22)));
console.log(JSON.stringify(out));
""")
        for page_name, groups in data.items():
            for rows in groups:
                lead = {r.startswith('<span class="ic"') for r in rows}
                self.assertEqual(len(lead), 1, (page_name, rows))


    def test_add_account_in_an_empty_space_shows_in_capital_and_becomes_the_default(self):
        data = browser("""
page.run("stSetSpaces('persisted'); render()"); /* the test uses the persisted-space fixture (review scenario) */
const out = {}, type = (id, v) => { const i = page.document.getElementById(id); i.value = v; i.dispatchEvent({type: 'input'}); };
click('st-open'); click('st-switch:home'); page.document.querySelector('[data-go="capital"]').click();
out.empty = q('#scroll').textContent; out.tb = q('.toolbar .tb.add').dataset.action;
click('add-account'); out.title = q('#preview-title').textContent;
const go = () => q('#rec-acct-save'); out.disabled = go().getAttribute('aria-disabled'); out.reason = q('#rec-why').textContent;
type('rec-acct-name', 'Main <b>'); out.reason2 = q('#rec-why').textContent;
type('rec-acct-balance', 'abc'); out.reason3 = q('#rec-why').textContent;
click('rec-acct-type:cash'); out.kept = [q('#rec-acct-name').value, q('[data-action="rec-acct-type:cash"]').getAttribute('aria-checked')];
type('rec-acct-balance', '1250,5'); out.ready = go().getAttribute('aria-disabled');
click('rec-acct-save');
out.after = q('#scroll').textContent; out.rows = page.document.querySelectorAll('#scroll .row').length; out.html = q('#scroll').innerHTML; out.sheet = page.run('UI.sheet');
out.def = page.run("ST.spaces.find((x) => x.id === 'home').defaultAccount");
click('st-open'); out.settings = dialog(); click('st-page:account'); out.radios = [...page.document.querySelectorAll('[role="dialog"] [role="radio"]')].map((r) => r.textContent);
click('add-account'); type('rec-acct-name', 'main <B>'); out.dup = q('#rec-why').textContent;
type('rec-acct-name', 'Cash'); type('rec-acct-balance', '-80'); click('rec-acct-save');
out.radios2 = [...page.document.querySelectorAll('[role="dialog"] [role="radio"]')].map((r) => [r.textContent, r.getAttribute('aria-checked')]);
console.log(JSON.stringify(out));
""")
        self.assertIn('No accounts in Home', data['empty'])
        self.assertEqual(data['tb'], 'add-account')
        self.assertEqual(data['title'], 'Add account')
        self.assertEqual(data['disabled'], 'true')
        self.assertEqual(data['reason'], 'Enter an account name to continue.')
        self.assertEqual(data['reason2'], 'Enter the balance. Use 0 for an empty account.')
        self.assertEqual(data['reason3'], 'Use a number with up to two decimals, for example 1250.00 or -80.')
        self.assertEqual(data['kept'], ['Main <b>', 'true'], 'a type change keeps the typed name')
        self.assertIsNone(data['ready'])
        self.assertIsNone(data['sheet'], 'Create closes the sheet')
        self.assertIn('Main &lt;b&gt;', data['html'])
        self.assertNotIn('Main <b>', data['html'])
        self.assertIn('€1,250.50', data['after'])
        self.assertEqual(data['rows'], 1)
        self.assertEqual(data['def'], 'Main <b>', 'the first account becomes the default')
        self.assertNotIn('No accounts in Home', data['after'])
        self.assertIn('Main <b>', data['settings'])
        self.assertEqual(data['radios'], ['Main <b>'])
        self.assertEqual(data['dup'], 'This space already uses the name main <B>.')
        self.assertEqual(data['radios2'], [['Main <b>', 'true'], ['Cash', 'false']])

    def test_add_account_is_reachable_from_the_entry_form_and_personal_capital_and_hidden_for_viewers(self):
        data = browser("""
page.run("stSetSpaces('persisted'); render()"); /* the test uses the persisted-space fixture (review scenario) */
const out = {}, type = (id, v) => { const i = page.document.getElementById(id); i.value = v; i.dispatchEvent({type: 'input'}); };
click('st-open'); click('st-switch:home'); click('add'); click('entry:Expense');
click('add-account'); type('rec-acct-name', 'Joint'); type('rec-acct-balance', '40'); click('rec-acct-save');
out.entry = dialog(); out.reason = q('#rec-why').textContent; out.addButton = !!q('[data-action="add-account"]');
click('close');
click('st-open'); click('st-switch:personal');
page.document.querySelector('[data-go="capital"]').click(); click('more'); out.item = q('.menu [data-action="add-account"]').textContent; q('.menu [data-action="add-account"]').click();
type('rec-acct-name', 'Wallet'); type('rec-acct-balance', '15'); click('rec-acct-save');
out.capital = q('#scroll').textContent; out.default = page.run('ST.defaultAccount');
page.run("S.detail = 'ro'; render()"); click('more'); out.roMenu = [...page.document.querySelectorAll('.menu [role="menuitem"]')].map((i) => i.dataset.action);
click('st-open'); click('st-switch:home'); out.roTb = q('.toolbar .tb.add')?.dataset.action ?? null; click('st-open'); click('st-page:account'); out.roAdd = !!q('[data-action="add-account"]');
console.log(JSON.stringify(out));
""")
        self.assertIn('Joint', data['entry'])
        self.assertNotIn('Add an account first', data['entry'])
        self.assertEqual(data['reason'], 'Enter an amount above zero.', 'the new account is the default, so only the amount is missing')
        self.assertFalse(data['addButton'])
        self.assertEqual(data['item'], 'Add account')
        self.assertIn('Wallet', data['capital'])
        self.assertIn('€15.00', data['capital'])
        self.assertEqual(data['default'], 'Everyday', 'Personal keeps its default')
        self.assertNotIn('add-account', data['roMenu'])
        self.assertIsNone(data['roTb'])
        self.assertFalse(data['roAdd'])

    def test_add_account_keeps_the_typed_name_untranslated_and_translates_the_chrome(self):
        data = browser("""
page.run("stSetSpaces('persisted'); render()"); /* the test uses the persisted-space fixture (review scenario) */
const type = (id, v) => { const i = page.document.getElementById(id); i.value = v; i.dispatchEvent({type: 'input'}); };
click('st-open'); click('st-switch:home'); page.document.querySelector('[data-go="capital"]').click();
click('add-account'); const form = dialog(); type('rec-acct-name', 'Savings'); type('rec-acct-balance', '10'); click('rec-acct-save');
console.log(JSON.stringify({form, after: q('#scroll').textContent}));
""", lang='ru')
        self.assertIn('Добавить счёт', data['form'])
        self.assertIn('Создать счёт', data['form'])
        self.assertIn('Savings', data['after'], 'a typed name is not translated')
        self.assertIn('Банковский счёт', data['after'])

    def test_add_a_category_lists_it_and_refuses_empty_and_duplicate_names(self):
        # The category editor is the records lane's rec:cat-edit level: the ids are rec-cat-*, the reason line is #rec-why
        data = browser("""
const out = {}, type = (id, v) => { const i = page.document.getElementById(id); i.value = v; i.dispatchEvent({type: 'input'}); };
const cats = () => [...page.document.querySelectorAll('[role="dialog"] .grp')].map((g) => g.textContent).join(' ');
click('st-open'); click('st-page:categories'); const before = cats();
click('st-add-category'); out.title = q('#preview-title').textContent; out.reason = q('#rec-why').textContent;
click('rec-cat-save'); out.invalid = q('#rec-cat-name').getAttribute('aria-invalid'); out.open = !!q('#rec-cat-name');
type('rec-cat-name', 'groceries'); out.dup = q('#rec-why').textContent; out.dupDisabled = q('#rec-cat-save').getAttribute('aria-disabled');
type('rec-cat-name', 'Gifts & <i>'); click('rec-cat-sym:plane'); out.name = q('#rec-cat-name').value; out.sym = q('[data-action="rec-cat-sym:plane"]').getAttribute('aria-checked');
click('rec-cat-save');
out.after = cats(); out.html = q('[role="dialog"]').innerHTML; out.max = null;
click('st-add-category'); type('rec-cat-name', 'Gifts & <I>'); out.dup2 = q('#rec-why').textContent; out.maxlength = q('#rec-cat-name').getAttribute('maxlength');
type('rec-cat-name', 'x'.repeat(41)); out.long = q('#rec-why').textContent;
console.log(JSON.stringify({...out, before}));
""")
        self.assertNotIn('Gifts', data['before'])
        self.assertEqual(data['title'], 'Add a category')
        self.assertEqual(data['reason'], 'Enter a name to continue.')
        self.assertEqual(data['invalid'], 'true')
        self.assertTrue(data['open'], 'an empty name keeps the sheet open')
        self.assertEqual(data['dup'], 'A category named groceries already exists. Choose another name.')
        self.assertEqual(data['dupDisabled'], 'true')
        self.assertEqual((data['name'], data['sym']), ('Gifts & <i>', 'true'))
        self.assertIn('Gifts & <i>', data['after'])
        self.assertIn('Gifts &amp; &lt;i&gt;', data['html'])
        self.assertEqual(data['dup2'], 'A category named Gifts & <I> already exists. Choose another name.')
        self.assertEqual(data['maxlength'], '40')
        self.assertEqual(data['long'], 'Use 40 characters or fewer.')

    def test_category_tag_template_and_payee_rows_are_buttons_with_edit_archive_use_and_delete(self):
        # Categories, templates, and rules are edited in the records lane (rec-cat-*, rec-tpl-*, rec-rule-*); tags keep the settings editor
        data = browser("""
const out = {}, type = (id, v) => { const i = page.document.getElementById(id); i.value = v; i.dispatchEvent({type: 'input'}); };
const grp = (n = 0) => [...page.document.querySelectorAll('[role="dialog"] .grp')][n]?.textContent;
const groupOf = (re) => [...page.document.querySelectorAll('[role="dialog"] .grp')].find((g) => re.test(g.textContent))?.textContent || '';
click('st-open'); click('st-page:categories');
out.catBtn = q('[data-action="rec-cat-edit:groceries"]').tagName; out.sysBtn = !!q('[data-action="rec-cat-edit:income"]');
click('rec-cat-edit:groceries'); out.editTitle = q('#preview-title').textContent; out.prefill = q('#rec-cat-name').value; out.symbols = !!q('.st-syms');
type('rec-cat-name', 'Food <b>'); click('rec-cat-save'); out.renamed = groupOf(/Food/).includes('Food <b>');
click('rec-cat-edit:groceries'); click('rec-cat-archive'); out.ask = q('.ask')?.textContent; click('rec-cat-archive-go');
out.archived = groupOf(/Food/).includes('Archived');
click('rec-cat-edit:groceries'); out.restoreLabel = q('[data-action="rec-cat-restore"]')?.textContent; click('rec-cat-restore'); out.restored = !groupOf(/Food/).includes('Archived');
out.tagBtn = !!q('[data-action="st-ent-edit:tag:tag-friends"]'); click('st-ent-edit:tag:tag-friends'); type('st-ent-name', 'work'); out.tagDup = q('#st-ent-why').textContent; type('st-ent-name', 'pals'); click('st-ent-save'); out.tags = groupOf(/pals|work/);
click('sheet-back'); click('st-page:templates'); out.tplBtn = !!q('[data-action="rec-tpl:t1"]');
click('rec-tpl:t1'); out.tplSheet = dialog(); click('rec-tpl-edit:t1'); type('rec-tpl-amt', '4,2'); click('rec-tpl-save'); out.tplAfter = dialog();
click('st-tpl-use:t1'); out.entry = dialog(); out.entryTitle = q('#entry-payee').value; out.entryAmount = q('#entry-amount').value;
click('close');
page.run("recRuleAdd('Lidl', 'groceries')"); click('st-open'); click('st-page:payees'); out.rule = q('[data-action^="rec-rule:"]').textContent;
click(q('[data-action^="rec-rule:"]').dataset.action); click('rec-rule-delete'); out.ruleAsk = q('.ask').textContent; click('rec-rule-delete-go'); out.rules = page.run('PAYEE_RULES.length'); out.payees = dialog();
console.log(JSON.stringify(out));
""")
        self.assertEqual(data['catBtn'], 'BUTTON')
        self.assertFalse(data['sysBtn'], 'Income stays built in')
        self.assertEqual((data['editTitle'], data['prefill'], data['symbols']), ('Edit category', 'Groceries', False))
        self.assertTrue(data['renamed'])
        self.assertIn('Archive Food <b>?', data['ask'])
        self.assertTrue(data['archived'])
        self.assertEqual(data['restoreLabel'], 'Restore')
        self.assertTrue(data['restored'])
        self.assertTrue(data['tagBtn'])
        self.assertEqual(data['tagDup'], 'This space already uses the name work.')
        self.assertIn('pals', data['tags'])
        self.assertNotIn('friends', data['tags'])
        self.assertTrue(data['tplBtn'])
        self.assertIn('Use now', data['tplSheet'])
        self.assertIn('Edit', data['tplSheet'])
        self.assertIn('€4.20', data['tplAfter'])
        self.assertEqual((data['entryTitle'], data['entryAmount']), ('Coffee', '4.20'))
        self.assertIn('Lidl', data['rule'])
        self.assertIn('Delete the rule for Lidl?', data['ruleAsk'])
        self.assertEqual(data['rules'], 0)
        self.assertIn('No payee rules yet', data['payees'])

    def test_export_records_prepares_a_readable_file_for_the_roles_that_may_export(self):
        # S8: the Settings export row opens the export level of the records lane (scope, format, coverage, then Create file)
        data = browser("""
page.run('REC.sync = true'); click('st-open'); click('st-page:data'); click('st-export');
const formats = [...page.document.querySelectorAll('[role="dialog"] [role="radiogroup"]')].map((g) => [...g.querySelectorAll('[role="radio"]')].map((r) => [r.textContent, r.getAttribute('aria-checked')]));
const first = dialog(), hasBanner = !!q('[role="dialog"] .banner');
click('rec-exp-format:json');
const picked = [...page.document.querySelectorAll('[role="dialog"] [aria-checked="true"]')].map((r) => r.textContent);
click('rec-exp-create'); page.run("ACTION_HANDLERS['rec-exp-create']()"); /* a second tap does nothing */
const status = q('[role="dialog"] [role="status"]'), done = dialog();
const doneActions = [...page.document.querySelectorAll('[role="dialog"] [data-action]')].map((e) => e.dataset.action);
click('rec-exp-done');
console.log(JSON.stringify({formats, first, hasBanner, picked, status: status?.textContent, done, doneActions, back: dialog().includes('Import and export'), exp: page.run('REC.exp')}));
""")
        self.assertEqual(len(data['formats']), 3, 'scope, format, and the CSV delimiter')
        self.assertTrue(data['formats'][1][0][0].startswith('CSV') and data['formats'][1][1][0].startswith('JSON'), data['formats'])
        self.assertTrue(data['formats'][0][1][0].startswith('All records of this space'), data['formats'])
        self.assertEqual([r[1] for r in data['formats'][1]], ['true', 'false', 'false', 'false', 'false'])
        self.assertIn('The file is readable and not encrypted', data['first'])
        self.assertIn('Create file', data['first'])
        self.assertFalse(data['hasBanner'], 'the hidden-mode note shows only in hidden mode')
        self.assertTrue(any('JSON' in x for x in data['picked']), data['picked'])
        self.assertEqual(data['doneActions'].count('rec-exp-create'), 0, 'the form is gone after the first tap')
        self.assertIn('File ready', data['done'])
        self.assertIn('JSON · ', data['done'])
        self.assertIn('Personal', data['done'])
        self.assertTrue(data['back'])
        self.assertIsNone(data['exp'])

    def test_export_in_hidden_mode_states_the_disclosure_and_asks_first(self):
        data = browser("""
page.run('REC.sync = true'); page.run('hiddenAmounts = true'); click('st-open'); click('st-page:data'); click('st-export');
const note = q('[role="dialog"] .banner')?.textContent || '';
click('rec-exp-create');
const ask = q('.ask')?.textContent || '', before = page.run('REC.exp.phase');
click('rec-exp-ask-no'); const afterCancel = page.run('REC.exp.phase');
click('rec-exp-create'); click('rec-exp-confirm');
console.log(JSON.stringify({note, ask, before, afterCancel, done: page.run('REC.exp.phase'), ask2: !!q('.ask'), text: dialog()}));
""")
        self.assertIn('The file contains amounts, also when hidden mode is on.', data['note'])
        self.assertIn('Hidden mode does not apply to the file', data['ask'])
        self.assertEqual(data['before'], 'form')
        self.assertEqual(data['afterCancel'], 'form')
        self.assertEqual(data['done'], 'done')
        self.assertFalse(data['ask2'])
        self.assertIn('File ready', data['text'])

    def test_export_names_stay_escaped_and_russian_copy_is_complete(self):
        data = browser("""
page.run("stSetSpaces('persisted'); render()"); /* the test uses the persisted-space fixture (review scenario) */
click('st-open'); click('st-new'); page.document.getElementById('st-space-name').value = 'A <b>&</b>'; click('st-new-create');
click('st-open'); click('st-page:data'); click('st-export');
const html = q('[role="dialog"]').innerHTML, text = dialog(); page.run("REC.sync = true");
console.log(JSON.stringify({html: html.includes('A &lt;b&gt;&amp;&lt;/b&gt;'), text}));
""", lang='ru')
        self.assertTrue(data['html'])
        self.assertIn('Создать файл', data['text'])
        self.assertIn('Файл не зашифрован', data['text'])

    def test_a_viewer_and_an_editor_have_no_export_row_and_get_the_reason(self):
        data = browser("""
page.run("stSetSpaces('persisted'); render()"); /* the test uses the persisted-space fixture (review scenario) */
click('st-open'); click('st-join'); page.document.getElementById('st-join-link').value = 'veyrandi://join/studio'; click('st-join-preview'); click('st-join-accept');
click('st-open'); click('st-page:data'); const viewer = [dialog(), !!q('[data-action="st-export"]')]; click('close');
page.run("ST.spaces.find((x) => x.id === 'studio').members.find((m) => m.id === 'you').role = 'Editor'; render()");
click('st-open'); click('st-page:data'); const editor = [dialog(), !!q('[data-action="st-export"]')]; const refused = page.run("ACTION_HANDLERS['st-export']()");
console.log(JSON.stringify({viewer, editor, refused, sheet: dialog()}));
""")
        self.assertFalse(data['viewer'][1])
        self.assertNotIn('Export records', data['viewer'][0])
        self.assertFalse(data['editor'][1])
        self.assertIn('Export needs an administrator or the owner', data['editor'][0])
        self.assertIs(data['refused'], False)
        self.assertNotIn('Create file', data['sheet'])

    def test_no_primary_action_is_left_as_a_generic_stub(self):
        data = browser("""
page.run("stSetSpaces('persisted'); render()"); /* the test uses the persisted-space fixture (review scenario) */
const out = {text: [], generic: []};
for (const [page_, action] of [['connections', 'st-na:Bank notifications'], ['guides', 'st-na:Shared spaces'], ['about', 'st-na:Privacy policy']]) {
  click('st-open'); page_.split('/').forEach((x) => click('st-page:' + x)); const el = q(`[data-action="${action}"]`); if (!el) { out.generic.push('missing ' + action); click('close'); continue; }
  el.click(); out.text.push(dialog()); click('close');
}
page.run("S.lang = 'ru'; render()"); click('st-open'); click('st-page:about'); q('[data-action="st-na:Privacy policy"]').click(); out.ru = dialog();
click('close'); click('st-open'); click('st-switch:home'); click('st-open'); click('st-page:members'); click('st-invite'); click('st-invite-create');
out.invite = [...page.document.querySelectorAll('[role="dialog"] [data-action]')].map((e) => e.dataset.action);
console.log(JSON.stringify(out));
""")
        self.assertEqual(data['generic'], [])
        for text in data['text']:
            self.assertNotIn('In the full app', text)
            self.assertNotIn('Not available yet.', text)
        self.assertNotIn('В полной версии', data['ru'])
        self.assertNotIn('st-na:Share the link', data['invite'])
        self.assertIn('st-share-link', data['invite'])

    def test_rate_source_off_changes_the_rate_row(self):
        data = browser("""
click('st-open'); click('st-page:currency');
const rows = () => [...page.document.querySelectorAll('[role="dialog"] .cell')].map((r) => r.textContent).filter((t) => t.includes('GEL'));
const out = {on: rows().find((t) => t.includes('Accepted rate'))};
click('st-rate:nbg');
out.off = rows().find((t) => t.includes('Rate source off'));
out.stale = rows().some((t) => t.includes('Accepted rate'));
console.log(JSON.stringify(out));
""")
        self.assertIn('1 GEL = 0.35 EUR', data['on'])
        self.assertIn('Rate source off · rate unavailable', data['off'])
        self.assertFalse(data['stale'])

    def test_reporting_currency_changes_only_through_the_ask(self):
        data = browser("""
click('st-open'); click('st-page:currency'); click('st-page:reporting');
click('st-reporting:USD');
const out = {ask: q('.ask')?.textContent || '', before: page.run('ST.reporting')};
click('st-ask-cancel');
out.cancelled = page.run('ST.reporting');
click('st-reporting:USD'); click('st-reporting-confirm:USD');
out.after = page.run('ST.reporting'); out.checked = q('[data-action="st-noop"]')?.textContent;
click('sheet-back');
out.page = dialog();
click('close'); click('st-open');
out.root = [...page.document.querySelectorAll('[role="dialog"] .cell')].find((r) => r.textContent.includes('Currency and rates')).textContent;
console.log(JSON.stringify(out));
""")
        self.assertIn('Report in USD?', data['ask'])
        self.assertIn('Original amounts do not change.', data['ask'])
        self.assertEqual((data['before'], data['cancelled'], data['after']), ('EUR', 'EUR', 'USD'))
        self.assertIn('USD', data['checked'])
        self.assertIn('1 GEL = 0.3804 USD', data['page'])
        self.assertIn('USD', data['root'])

    def test_manual_rate_is_validated_saved_and_shown(self):
        data = browser("""
click('st-open'); click('st-page:currency'); click('st-rate-manual');
const go = () => q('.st-dock .go');
const out = {empty: go().getAttribute('aria-disabled'), why: q('#st-ent-why').textContent};
const input = q('#st-ent-amount'); input.value = '0'; input.dispatchEvent({type: 'input'});
out.zero = go().getAttribute('aria-disabled');
input.value = '0,3600'; input.dispatchEvent({type: 'input'});
out.ok = go().getAttribute('aria-disabled');
click('st-ent-save');
out.row = [...page.document.querySelectorAll('[role="dialog"] .cell')].find((r) => r.textContent.includes('Manual rate')).textContent;
out.edit = !!q('[data-action="st-rate-manual"]') && q('[data-action="st-rate-manual"]').textContent.includes('Edit the manual rate');
click('st-rate:nbg');
out.offStill = [...page.document.querySelectorAll('[role="dialog"] .cell')].some((r) => r.textContent.includes('Manual rate'));
click('st-rate-manual'); click('st-rate-clear');
out.cleared = page.run('ST.manual');
console.log(JSON.stringify(out));
""")
        self.assertEqual(data['empty'], 'true')
        self.assertIn('Enter a rate above zero', data['why'])
        self.assertEqual(data['zero'], 'true')
        self.assertIsNone(data['ok'])
        self.assertIn('1 GEL = 0.36 EUR', data['row'])
        self.assertTrue(data['edit'])
        self.assertTrue(data['offStill'])
        self.assertIsNone(data['cleared'])

    def test_restore_creates_a_new_space_and_refuses_a_damaged_copy(self):
        data = browser("""
page.run("stSetSpaces('persisted'); render()"); /* the test uses the persisted-space fixture (review scenario) */
click('st-open'); click('st-page:sync'); click('st-page:restore');
const intro = dialog(); click('st-restore-open:bad'); const damaged = q('#st-restore-error')?.textContent, role = q('#st-restore-error')?.getAttribute('role');
const before = page.run('ST.spaces.length'); click('st-restore-open:2026-09-24'); const preview = dialog(); const replaceRow = !!q('[data-action="st-restore-ask"]');
click('st-restore-new'); const second = page.run("ACTION_HANDLERS['st-restore-new']()");
console.log(JSON.stringify({intro, damaged, role, before, after: page.run('ST.spaces.length'), name: page.run('ST.spaces.at(-1).name'), shared: page.run('ST.spaces.at(-1).shared'), current: page.run('ST.space'), personal: page.run('ST.spaces[0].records === undefined'), result: dialog(), preview, replaceRow, second}));
""")
        self.assertIn('Restore creates a new space from the copy. Nothing in Personal changes.', data['intro'])
        self.assertEqual((data['damaged'], data['role']), ('This copy is damaged. Nothing changed.', 'alert'))
        for text in ('Personal, Home', '21\xa0records', '24 Sep, 03:00', 'Valid', 'Restore as new space'):
            self.assertIn(text, data['preview'])
        self.assertTrue(data['replaceRow'])
        self.assertEqual((data['after'], data['name'], data['shared']), (data['before'] + 1, 'Restored 24 Sep', False))
        self.assertEqual(data['current'], 'space-2')
        self.assertIn('The new space Restored 24 Sep holds the copy. Nothing in Personal changed.', data['result'])
        self.assertEqual(data['after'], data['before'] + 1)

    def test_replace_is_an_owner_action_behind_a_preview_and_a_viewer_gets_none(self):
        data = browser("""
page.run("stSetSpaces('persisted'); render()"); /* the test uses the persisted-space fixture (review scenario) */
click('st-open'); click('st-page:sync'); click('st-page:restore'); click('st-restore-open:2026-09-23'); click('st-restore-ask');
const ask = q('.ask')?.textContent || ''; click('st-ask-cancel'); const kept = page.run('ST.spaces.length');
click('st-restore-ask'); click('st-restore-replace'); const done = dialog();
click('close'); click('st-open'); click('st-switch:home'); page.run("ST.spaces.find((x) => x.id === 'home').members.find((m) => m.id === 'you').role = 'Viewer'; render()");
click('st-open'); click('st-page:sync'); click('st-page:restore'); click('st-restore-open:2026-09-24');
console.log(JSON.stringify({ask, kept, done, viewerReplace: !!q('[data-action="st-restore-ask"]'), refused: page.run("ACTION_HANDLERS['st-restore-ask']()"), still: page.run('ST.spaces.length')}));
""")
        self.assertIn('Replace Personal?', data['ask'])
        self.assertIn('19 records', data['ask'])
        self.assertIn('stay in a separate copy', data['ask'])
        self.assertEqual(data['kept'], 2)
        self.assertIn('Personal now holds the copy from 23 Sep', data['done'])
        self.assertFalse(data['viewerReplace'])
        self.assertIs(data['refused'], False)
        self.assertEqual(data['still'], 3, 'replacement retains a separate recovery book')

    def test_recovery_kit_needs_the_acknowledgement_and_two_correct_words(self):
        data = browser("""
click('st-open'); click('st-page:sync'); click('st-page:recovery'); click('st-kit');
const warn = dialog(), blocked = q('[data-action="st-kit-show"]').getAttribute('aria-disabled'); click('st-kit-show'); const stillWarn = dialog().includes('Show the kit');
click('st-kit-ack'); click('st-kit-show'); const kit = dialog(); page.run('hiddenAmounts = true; render()'); const masked = dialog(); page.run('hiddenAmounts = false; render()');
click('st-kit-save:files'); click('st-kit-next');
q('#st-kit-w1').value = 'harbor'; q('#st-kit-w2').value = 'wrong'; click('st-kit-confirm');
const err = q('#st-kit-error'), bad = [err?.textContent, err?.getAttribute('role'), q('#st-kit-w2').getAttribute('aria-invalid'), q('#st-kit-w1').value, page.run('ST.kitSaved')];
q('#st-kit-w2').value = ' Thistle '; click('st-kit-confirm');
console.log(JSON.stringify({warn, blocked, stillWarn, kit, masked, bad, done: dialog(), saved: page.run('ST.kitSaved')}));
page.run("S.lang = 'ru'; render()");
""")
        self.assertIn('Veyrandi has no bypass', data['warn'])
        self.assertEqual(data['blocked'], 'true')
        self.assertTrue(data['stillWarn'])
        self.assertIn('1lantern', data['kit'])
        self.assertIn('Save to Files', data['kit'])
        self.assertIn('Print', data['kit'])
        self.assertNotIn('lantern', data['masked'])
        self.assertIn('Kit masked', data['masked'])
        self.assertEqual(data['bad'], ['A word does not match. Check the kit and try again. Nothing changed.', 'alert', 'true', 'harbor', '2026-09-03'])
        self.assertIn('The new kit is active', data['done'])
        self.assertEqual(data['saved'], '2026-09-24')

    def test_sync_off_and_device_removal_ask_first_and_state_the_consequence(self):
        data = browser("""
click('st-open'); click('st-page:sync'); const on = q('[data-action="st-sync-toggle"]').getAttribute('aria-checked'); click('st-sync-toggle');
const ask = q('.ask')?.textContent || '', stillOn = page.run('ST.icloud'); click('st-ask-cancel'); click('st-sync-toggle'); click('st-sync-off');
const off = {icloud: page.run('ST.icloud'), text: dialog(), line: page.run('stSyncLine()'), recoveryReachable: !!q('[data-action="st-page:recovery"]')};
click('st-sync-toggle'); const back = page.run('ST.icloud');
click('st-device-ask:ipad'); const gone = q('.ask')?.textContent || ''; const stillThere = page.run('ST.ipad'); click('st-device-remove:ipad');
console.log(JSON.stringify({on, ask, stillOn, off, back, gone, stillThere, ipad: page.run('ST.ipad'), text: dialog()}));
""")
        self.assertEqual(data['on'], 'true')
        self.assertIn('Turn off iCloud sync?', data['ask'])
        self.assertIn('Veyrandi has no bypass', data['ask'])
        self.assertTrue(data['stillOn'])
        self.assertFalse(data['off']['icloud'])
        self.assertIn('Sync is off', data['off']['text'])
        self.assertTrue(data['off']['recoveryReachable'])
        self.assertTrue(data['back'])
        self.assertIn('loses access to the synced data at once', data['gone'])
        self.assertTrue(data['stillThere'])
        self.assertFalse(data['ipad'])
        self.assertIn('The iPad was removed', data['text'])
        self.assertNotIn('Last sync 23 Sep', data['text'])

    def test_restore_and_recovery_copy_exists_in_russian(self):
        data = browser("""
click('st-open'); click('st-page:sync'); const sync = dialog(); click('st-page:restore'); click('st-restore-open:bad'); const damaged = q('#st-restore-error').textContent;
click('st-restore-open:2026-09-24'); const preview = dialog(); click('st-restore-new'); const result = dialog();
click('close'); click('st-open'); click('st-page:sync'); click('st-page:recovery'); click('st-kit'); const warn = dialog(); click('st-kit-ack'); click('st-kit-show'); click('st-kit-next');
q('#st-kit-w1').value = 'x'; click('st-kit-confirm'); const err = q('#st-kit-error').textContent;
console.log(JSON.stringify({sync, damaged, preview, result, warn, err}));
""", lang='ru')
        self.assertIn('Автоматическая копия', data['sync'])
        self.assertEqual(data['damaged'], 'Копия повреждена. Ничего не изменилось.')
        self.assertIn('Восстановить как новое пространство', data['preview'])
        self.assertIn('Новое пространство «', data['result'])
        self.assertIn('Обходного пути у Veyrandi нет', data['warn'])
        self.assertIn('Слово не совпадает', data['err'])

    def test_notification_permission_states_and_timing_choices(self):
        data = browser("""
const sw = () => [...page.document.querySelectorAll('[role="dialog"] [role="switch"]')].map((x) => [x.getAttribute('aria-disabled'), x.getAttribute('aria-checked')]);
click('st-open'); click('st-page:notifications');
const allowed = {text: dialog(), sw: sw()};
page.run("stPanel('notif-denied'); render()");
const denied = {text: dialog(), sw: sw(), open: !!q('[data-action="st-na:Open Settings"]')};
q('[role="dialog"] [role="switch"]').click(); const still = sw();
click('st-na:Open Settings'); const openText = dialog(); click('sheet-back');
page.run("stPanel('notif-notAsked'); render()");
const asked = {text: dialog(), sw: sw()}; page.run("UI.sheet = null; render()");
click('st-open'); click('st-page:notifications');
click('st-notif-allow'); const flipped = {text: dialog(), sw: sw()};
click('st-page:notifLead'); const radios = [...page.document.querySelectorAll('[role="dialog"] [role="radio"]')].map((x) => x.textContent);
click('st-notif-lead:3'); click('sheet-back'); const lead = dialog();
click('st-page:notifTime'); click('st-notif-time:18:00'); click('sheet-back'); const time = dialog();
page.run("S.lang = 'ru'; stPanel('notif-denied'); render()"); const ru = dialog();
console.log(JSON.stringify({allowed, denied, still, openText, asked, flipped, radios, lead, time, ru, upcoming: (page.run("S.lang = 'en'; UI.sheet = null; render()"), q('#scroll').textContent.includes('Upcoming')) }));
""")
        self.assertNotIn('Notifications are off', data['allowed']['text'])
        self.assertTrue(all(s[0] is None for s in data['allowed']['sw']))
        self.assertIn('Notifications are off in iPhone Settings', data['denied']['text'])
        self.assertIn('Reminders cannot be delivered. Upcoming still lists every event.', data['denied']['text'])
        self.assertTrue(data['denied']['open'])
        self.assertTrue(all(s[0] == 'true' for s in data['denied']['sw']), 'the switches stay visible but inactive')
        self.assertEqual(data['denied']['sw'], data['still'], 'an inactive switch does not flip')
        self.assertIn('iPhone Settings', data['openText'])
        self.assertIn('Allow notifications', data['asked']['text'])
        self.assertNotIn('Notifications are off', data['asked']['text'])
        self.assertTrue(all(s[0] == 'true' for s in data['asked']['sw']))
        self.assertNotIn('Allow notifications', data['flipped']['text'])
        self.assertIn('Allowed', data['flipped']['text'])
        self.assertTrue(all(s[0] is None for s in data['flipped']['sw']))
        self.assertEqual(data['radios'], ['On the day', '1 day before', '2 days before', '3 days before'])
        self.assertIn('3 days before, at 09:00', data['lead'])
        self.assertIn('3 days before, at 18:00', data['time'])
        self.assertIn('Уведомления выключены в настройках iPhone', data['ru'])
        self.assertIn('Открыть настройки', data['ru'])
        self.assertTrue(data['upcoming'], 'Upcoming stays on the Overview')

    def test_an_administrator_can_invite_but_not_change_roles(self):
        data = browser("""
page.run("stSetSpaces('persisted'); render()"); /* the test uses the persisted-space fixture (review scenario) */
page.run("ST.space = 'home'; stSpace().members.find((m) => m.id === 'you').role = 'Administrator'; render()");
click('st-open'); click('st-page:members');
console.log(JSON.stringify({invite: !!q('[data-action="st-invite"]'), roles: !!q('[data-action^="st-role:"]')}));
""")
        self.assertEqual(data, {'invite': True, 'roles': False})

    def test_russian_settings_copy_uses_one_term_for_the_prototype(self):
        data = browser("""
const lane = page.run("Object.entries(MESSAGES).filter(([key]) => key.startsWith('st')).map(([, value]) => value[1])");
lane.push(page.run("tr('These words are a sample for this preview. A real kit is made on the device.')"));
console.log(JSON.stringify(lane.filter((text) => /макет|превью/i.test(text))));
""", lang='ru')
        self.assertEqual(data, [])

if __name__ == '__main__':
    unittest.main()
