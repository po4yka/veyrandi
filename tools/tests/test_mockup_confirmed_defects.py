"""Regressions for the five confirmed UI-coverage audit defects; no native acceptance."""
import json
import pathlib
import subprocess
import unittest

from test_root_mockup_records import browser
from test_root_mockup_signature import chrome_cases


class WageEquivalentTests(unittest.TestCase):
    def test_unusable_pay_and_fractional_russian_equivalents(self):
        data = browser("""
const cases = {};
for (const amount of ['0.00','-100.00','3000.00']) {
  run(`editRecord('salary',{amount:'${amount}'});S.screen='analytics';UI.page=null;render()`);
  cases[amount] = {text:q('.fcard').textContent,bar:q('.fcard .ftrk').getAttribute('aria-label')};
}
run("S.lang='ru';render()"); click('insight-page:laptop'); const ru=q('#scroll').textContent;
run("UI.page=null;selectReviewScenario('empty');handleAction('insight-page:laptop',{});render()"); const missing=q('#scroll').textContent;
console.log(JSON.stringify({cases,ru,missing}));
""")
        for amount in ('0.00', '-100.00'):
            self.assertIn('Incomplete', data['cases'][amount]['text'])
            self.assertIn('Net pay must be positive', data['cases'][amount]['text'])
            self.assertIsNone(data['cases'][amount]['bar'])
        self.assertIn('85.33', data['cases']['3000.00']['text'])
        self.assertIn('85,33', data['ru'])
        self.assertIn('0,5333', data['ru'])
        self.assertIn('нет записи о доходе', data['missing'])

    def test_salary_correction_updates_card_detail_bar_and_hidden_projection(self):
        data = browser("""
run("S.screen='transactions';render()"); click('record:salary'); click('record-edit');
type('entry-amount', '6400.00'); click('entry-save'); click('rec-edit-save');
run("UI.page=null;S.screen='analytics';render()");
const card = q('.fcard').textContent, bar = q('.fcard .ftrk')?.getAttribute('aria-label');
click('insight-page:laptop'); const detail = q('#scroll').textContent;
run('hiddenAmounts=true;render()'); const hidden = q('#scroll').textContent;
console.log(JSON.stringify({card,bar,detail,hidden}));
""")
        self.assertIn('40', data['card'])
        self.assertIn('0.25', data['card'])
        self.assertEqual(data['bar'], '40 of 160 paid hours')
        self.assertIn('40', data['detail'])
        self.assertIn('0.25 of the net pay', data['detail'])
        self.assertNotIn('25%', data['detail'])
        self.assertNotIn('half', data['detail'])
        for text in ('6400', '6,400', '1600', '1,600', '40work hours', '0.25', '25%'):
            self.assertNotIn(text, data['hidden'])


class ProfileReplacementTests(unittest.TestCase):
    def test_cancel_preserves_active_profile(self):
        data = browser("""
click('st-open'); click('st-page:ai'); click('st-ai:openai');
type('st-ai-key','sk-synthetic-0001'); click('st-ai-allow:openai');
click('st-ai:openai'); const original=dialog(); click('st-ai-key-replace:openai');
click('close'); click('st-open'); click('st-page:ai'); click('st-ai:openai');
console.log(JSON.stringify({original,cancelled:dialog(),route:run('ST.ai.route')}));
""")
        self.assertIn('••••0001', data['original'])
        self.assertIn('••••0001', data['cancelled'])
        self.assertEqual(data['route'], 'openai')
        self.assertNotIn('sk-synthetic', data['cancelled'])

    def test_rejection_keeps_profile_and_valid_confirmation_replaces_it(self):
        data = browser("""
click('st-open'); click('st-page:ai'); click('st-ai:openai');
type('st-ai-key','sk-synthetic-0001'); click('st-ai-allow:openai');
click('st-ai:openai'); click('st-ai-key-replace:openai');
type('st-ai-key','invalid'); click('st-ai-allow:openai');
const rejected={text:q('#st-ai-why').textContent,invalid:q('#st-ai-key')?.getAttribute('aria-invalid'),route:run('ST.ai.route')};
click('close'); click('st-open'); click('st-page:ai'); click('st-ai:openai');
const afterRejected=dialog(); click('st-ai-key-replace:openai');
type('st-ai-key','sk-synthetic-0002'); click('st-ai-allow:openai');
click('st-ai:openai'); const confirmed=dialog();
run('hiddenAmounts=true;render()'); const hidden=dialog();
console.log(JSON.stringify({rejected,afterRejected,confirmed,hidden}));
""")
        self.assertEqual(data['rejected']['route'], 'openai')
        self.assertEqual(data['rejected']['invalid'], 'true')
        self.assertIn('The key must start with sk-.', data['rejected']['text'])
        self.assertIn('••••0001', data['afterRejected'])
        self.assertIn('••••0002', data['confirmed'])
        self.assertNotIn('••••0001', data['confirmed'])
        self.assertNotIn('0002', data['hidden'])
        self.assertNotIn('sk-synthetic', data['confirmed'])


class LedgerSearchTests(unittest.TestCase):
    def test_russian_decimal_comma_respects_original_currency_precision(self):
        data = browser("""
run("editRecord('dinner-17',{originalAmount:'KWD12.345'});S.screen='transactions';render()");
click('search'); type('search-query','KWD 12,345'); click('apply-search');
console.log(JSON.stringify({matches:qa('[data-action="record:dinner-17"]').length}));
""", lang='ru')
        self.assertGreater(data['matches'], 0)

    def test_currency_precision_and_other_space_exclusion(self):
        data = browser("""
run("S.screen='transactions';render()"); const results={};
for (const [original,phrase] of [['KWD12.345','KWD 12.345'],['¥123','123 JPY']]) {
  run(`editRecord('dinner-17',{originalAmount:'${original}'});render()`);
  click('search'); type('search-query',phrase); click('apply-search');
  results[phrase]=qa('[data-action="record:dinner-17"]').length;
}
run("UI.query='';UI.filters={};stSetSpaces('persisted');render()");
click('space'); click('st-switch:home');
// Fresh/shared search chrome is still a separate deferred flow; check its input projection for isolation.
run("S.screen='transactions';UI.query='Birthday dinner';render()");
console.log(JSON.stringify({results,other:run('filteredRecords().map(r=>r.id)'),text:q('#scroll').textContent}));
""")
        for phrase, count in data['results'].items():
            self.assertGreater(count, 0, phrase)
        self.assertEqual(data['other'], [])
        self.assertNotIn('Dinner with friends', data['text'])

    def test_custom_date_filter_retrieves_retained_history_without_expanding_default_month(self):
        data = browser("""
run("editRecord('dinner-17',{date:'2026-08-17'});S.screen='transactions';UI.page=null;render()");
const defaultMonth=qa('[data-action="record:dinner-17"]').length;
click('filters'); click('filter:Date'); click('rec-flt-custom');
type('rec-flt-from','2026-08-01'); type('rec-flt-to','2026-08-31'); click('rec-flt-apply');
const historical=qa('[data-action="record:dinner-17"]').length, scope=q('#rec-res-line').textContent;
click('search'); type('search-query','Birthday dinner'); click('apply-search');
const searched=qa('[data-action="record:dinner-17"]').length;
const wrongPeriod=qa('[data-action="record:salary"]').length;
console.log(JSON.stringify({defaultMonth,historical,searched,scope,wrongPeriod}));
""")
        # The normal ledger keeps its existing outside-month history section.
        self.assertGreater(data['defaultMonth'], 0)
        self.assertGreater(data['historical'], 0)
        self.assertGreater(data['searched'], 0)
        self.assertIn('Aug', data['scope'])
        self.assertEqual(data['wrongPeriod'], 0)

    def test_original_and_transfer_amounts_match_without_changing_totals(self):
        data = browser("""
run("editRecord('dinner-17',{originalAmount:'USD96.13'});S.screen='transactions';UI.page=null;render()");
click('add'); click('entry:Expense'); click('entry-type:Transfer'); click('entry-xfer-account:to'); click('entry-xfer-set:to:Savings'); type('entry-amount','123.45'); click('entry-save'); click('rec-done');
run("UI.sheet=null;UI.entry=null;UI.page=null;render()");
const before=run('JSON.stringify({income:D.income,expense:D.expense})');
const results={};
for (const phrase of ['$96.13','USD 96.13','123.45']) {
  click('search'); type('search-query',phrase); click('apply-search');
  results[phrase]=q('#scroll').textContent;
}
click('filters'); click('filter:Amount'); type('rec-flt-min','123.45'); type('rec-flt-max','123.45'); click('rec-flt-apply');
const amountFilter=q('#scroll').textContent;
run("hiddenAmounts=true;UI.filters={};UI.query='123.45';render()");
const hidden=q('#scroll').textContent;
console.log(JSON.stringify({results,amountFilter,hidden,before,after:run('JSON.stringify({income:D.income,expense:D.expense})')}));
""")
        for phrase in ('$96.13', 'USD 96.13'):
            self.assertIn('Dinner with friends', data['results'][phrase])
        self.assertIn('Transfer', data['results']['123.45'])
        self.assertIn('Transfer', data['amountFilter'])
        self.assertNotIn('Transfer', data['hidden'])
        self.assertEqual(data['before'], data['after'])

    def test_search_reads_saved_note_tags_payee_and_custom_category(self):
        data = browser("""
run("editRecord('dinner-17',{tags:['shared-evening'],payee:'Evening host',catName:'Special occasions'});S.screen='transactions';UI.page=null;render()");
const results={};
for (const phrase of ['Birthday dinner','shared-evening','Evening host','Special occasions']) {
  click('search'); type('search-query',phrase); click('apply-search');
  results[phrase]=qa('[data-action="record:dinner-17"]').length;
}
click('record:dinner-17');
console.log(JSON.stringify({results,detail:q('#scroll').textContent}));
""")
        for phrase, count in data['results'].items():
            self.assertGreater(count, 0, phrase)
        self.assertIn('Birthday dinner', data['detail'])
        self.assertIn('Evening host', data['detail'])


class CapitalTargetTests(unittest.TestCase):
    def test_history_points_and_range_controls_have_displayed_44_point_targets(self):
        measure = """
const app=document.querySelector('.app'), scale=app.getBoundingClientRect().width/app.offsetWidth;
return [...document.querySelectorAll('[data-action^="capital-pick:"],[data-action^="capital-range:"]')].map(el=>{
  const r=el.getBoundingClientRect(), s=getComputedStyle(el,'::after');
  const extra=s.content==='none' ? [0,0,0,0] : [s.top,s.right,s.bottom,s.left].map(v=>parseFloat(v)||0);
  return {action:el.dataset.action,width:r.width/scale-extra[1]-extra[3],height:r.height/scale-extra[0]-extra[2]};
});
"""
        cases = [(f'screen=capital&profile={profile}&size={size}&lang={lang}', '', measure)
                 for profile in ('compact', 'large', 'ipad11l')
                 for size, lang in (('L', 'en'), ('xxL', 'ru'))]
        for result in chrome_cases(cases):
            self.assertGreaterEqual(len(result), 5)
            for target in result:
                self.assertGreaterEqual(target['width'], 43.9, target)
                self.assertGreaterEqual(target['height'], 43.9, target)

    def test_each_point_center_resolves_its_own_target_at_compact_large_text(self):
        measure = """
return [...document.querySelectorAll('[data-action^="capital-pick:"]')].map(el=>{
  el.scrollIntoView({block:'center'}); const r=el.getBoundingClientRect();
  const at=document.elementFromPoint(r.x+r.width/2,r.y+r.height/2);
  return {expected:el.dataset.action,actual:at?.closest('[data-action]')?.dataset.action};
});
"""
        for result in chrome_cases([('frame=1&screen=capital&profile=compact&size=xxL&lang=ru', '', measure)]):
            self.assertGreaterEqual(len(result), 3)
            for point in result:
                self.assertEqual(point.get('actual'), point['expected'], point)


class GoalScopeTests(unittest.TestCase):
    def test_catalog_handoff_keeps_savings_goals_planned_and_layouts_proposed(self):
        root = pathlib.Path(__file__).resolve().parents[2]
        script = """
const {loadMockup}=require('./tools/tests/mockup_runtime.cjs');
const page=loadMockup('docs/design/mockups/card-use-cases.html'); page.run('renderNotes()');
console.log(JSON.stringify(page.document.getElementById('notes').textContent));
"""
        result = subprocess.run(['node', '-e', script], cwd=root, text=True, capture_output=True, check=True)
        text = json.loads(result.stdout)
        self.assertFalse('goals are not in the product scope' in text, 'catalog must not exclude the planned goal feature')
        self.assertIn('F-040', text)
        self.assertIn('layouts remain proposals', text)
