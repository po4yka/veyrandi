"""Public comparison input states in the session mockup, not native acceptance."""
import unittest
from test_root_mockup_p1 import browser
from test_space_record_journeys import SETUP

SET = SETUP + """
setupSpace('fresh');
const job=(name,amount='20.00',basis='hourly',hours='8',cur='EUR',deduction='0')=>{
 home();run("S.screen='planning';render()");click('more');click('lf-hub');click('lf-list:job');click('lf-new:job');
 type('lf-name',name);type('lf-rateAmount',amount);type('lf-basis',basis);type('lf-basisHours',hours);type('lf-cur',cur);type('lf-deduction',deduction);click('lf-review');click('lf-apply');return run('lfRows("job").at(-1).id');
};
const insight=()=>{run("UI.page=null;UI.sheet=null;S.screen='analytics';render()");click('insight-page:laptop');};
const basis=()=>{insight();click('wb-setup');};
const use=()=>{click('wb-review');click('wb-apply');};
"""

class ComparisonStateTests(unittest.TestCase):
 def test_missing_basis_has_optional_setup_and_does_not_infer_salary(self):
  d=browser(SET+"""
insight();const missing=screenText();click('wb-setup');const form=dialog();console.log(JSON.stringify({missing,form,balance:balance(),records:run('REC.ledger.length')}));
""")
  self.assertIn('Choose a comparison basis',d['missing']);self.assertIn('Jobs and reference hours',d['form']);self.assertEqual((d['balance'],d['records']),(100000,0))
 def test_multiple_jobs_use_total_pay_and_hours_with_stated_net_deductions(self):
  d=browser(SET+"""
const a=job('Primary','20.00','hourly','8','EUR','25'),b=job('Side','40.00','hourly','2');basis();type('wb-mode','jobs');click('wb-job:'+a);click('wb-job:'+b);use();const detail=screenText();run("UI.page=null;render()");console.log(JSON.stringify({detail,card:q('.fcard').textContent,label:q('.ftrk').getAttribute('aria-label'),v:run('anLaptopValues()'),balance:balance()}));
""")
  self.assertEqual((d['v']['payValue'],d['v']['paidHours'],d['v']['hours']),(200,10,80));self.assertIn('After stated deductions',d['detail']);self.assertIn('Primary',d['detail']);self.assertIn('Side',d['detail']);self.assertEqual(d['label'],'80 of 10 paid hours');self.assertEqual(d['balance'],100000)
 def test_missing_hours_piece_basis_and_missing_conversion_name_the_exact_gap(self):
  d=browser(SET+"""
const a=job('Fixed','1600.00','fixed',''),b=job('Pieces','20.00','piece','8'),c=job('Foreign','20.00','hourly','8','USD');const out=[];for(const id of [a,b,c]){if(id===c)run('ST.rates.ecb=false');basis();type('wb-mode','jobs');click('wb-job:'+id);out.push(dialog());click('wb-cancel');click('p1-discard');}console.log(JSON.stringify({out,balance:balance()}));
""")
  self.assertIn('Reference hours are missing',d['out'][0]);self.assertIn('Piece pay needs observed shifts',d['out'][1]);self.assertIn('A conversion rate is missing',d['out'][2]);self.assertEqual(d['balance'],100000)
 def test_confirmed_cost_correction_and_refund_recalculate_without_extra_effect(self):
  d=browser(SET+"""
const a=job('Hourly');home();const expense=addExpense('Laptop','120.00');basis();type('wb-mode','jobs');click('wb-job:'+a);type('wb-cost',expense);use();const first=run('anLaptopValues().hours');home();click('record:'+expense);click('record-edit');type('entry-amount','100.00');click('entry-save');click('rec-edit-save');insight();console.log(JSON.stringify({first,corrected:run('anLaptopValues().hours'),cost:run('anLaptopValues().cost'),balance:balance(),count:run('REC.ledger.length')}));
""")
  self.assertEqual((d['first'],d['corrected'],d['cost'],d['balance'],d['count']),(6,5,100,90000,1))
 def test_stale_job_review_and_save_failure_retain_inputs_and_previous_choice(self):
  d=browser(SET+"""
const a=job('Hourly');basis();type('wb-mode','jobs');click('wb-job:'+a);click('wb-review');run('lfRows("job")[0].rev++');click('wb-apply');const stale=dialog();click('wb-review');run('REC.panel.fail=true');click('wb-apply');const failed=dialog();run('REC.panel.fail=false');click('wb-review');click('wb-apply');console.log(JSON.stringify({stale,failed,mode:run('wbStore().mode'),balance:balance()}));
""")
  self.assertIn('Review changed',d['stale']);self.assertIn('Could not save',d['failed']);self.assertEqual((d['mode'],d['balance']),('jobs',100000))
 def test_date_gross_choice_and_hidden_russian_do_not_leak_values(self):
  d=browser(SET+"""
const a=job('Работа','20.00','hourly','8','EUR','25');basis();type('wb-mode','jobs');click('wb-job:'+a);type('wb-pay','gross');use();const gross=run('anLaptopValues().hours');basis();type('wb-date','2026-09-23');const prior=dialog();click('wb-cancel');click('p1-discard');run("S.lang='ru';hiddenAmounts=true;render()");const hidden=screenText();console.log(JSON.stringify({gross,prior,hidden,label:q('.ftrk')?.getAttribute('aria-label'),balance:balance()}));
""")
  self.assertEqual(d['gross'],80);self.assertIn('No dated pay terms',d['prior']);self.assertNotIn('1600',d['hidden']);self.assertNotIn('1 600',d['hidden']);self.assertNotIn('80',d['hidden']);self.assertIsNone(d['label']);self.assertEqual(d['balance'],100000)
 def test_explicit_fixture_basis_still_tracks_corrected_salary(self):
  d=browser("""
run("S.screen='analytics';render()");click('insight-page:laptop');click('wb-setup');const form=dialog();type('wb-hours','80');click('wb-review');click('wb-apply');run("editRecord('salary',{amount:'6400.00'});render()");console.log(JSON.stringify({form,hours:run('anLaptopValues().hours'),pay:run('anLaptopValues().payValue')}));
""")
  self.assertIn('Recorded salary',d['form']);self.assertEqual((d['hours'],d['pay']),(20,6400))

class ComparisonSourceAndRestoreTests(unittest.TestCase):
 def test_linked_refund_changes_selected_cost_and_keeps_one_purchase(self):
  d=browser(SET+"""
const a=job('Hourly');home();const expense=addExpense('Laptop','120.00');basis();type('wb-mode','jobs');click('wb-job:'+a);type('wb-cost',expense);use();const first=run('anLaptopValues().hours');home();click('record:'+expense);click('record-menu');click('rec-refund');type('entry-amount','20.00');click('entry-save');click('rec-done');insight();console.log(JSON.stringify({first,after:run('anLaptopValues().hours'),balance:balance(),count:run('REC.ledger.length'),text:screenText()}));
""")
  self.assertEqual((d['first'],d['after'],d['balance'],d['count']),(6,5,90000,2))
 def test_observed_piece_pay_and_dated_correction_use_eligible_paid_hours(self):
  d=browser(SET+"""
const a=job('Pieces','20.00','piece','');click('lf-action:shift|'+a);type('lf-start','2026-09-24T09:00');type('lf-end','2026-09-24T17:00');type('lf-break','60');type('lf-pieces','7');click('lf-review');click('lf-apply');basis();type('wb-mode','jobs');type('wb-time','shifts');click('wb-job:'+a);use();const first=run('anLaptopValues()');run("UI.page='lf-detail:job|"+a+"';render()");click('lf-action:payterms|'+a);type('lf-rateAmount','40.00');click('lf-review');click('lf-apply');insight();console.log(JSON.stringify({first,after:run('anLaptopValues()'),balance:balance()}));
""")
  self.assertEqual((d['first']['paidHours'],d['first']['payValue'],d['first']['hours']),(7,140,80));self.assertEqual(d['after']['hours'],40);self.assertEqual(d['balance'],100000)
 def test_dirty_cancel_keeps_input_until_explicit_discard_and_manage_jobs_returns(self):
  d=browser(SET+"""
basis();type('wb-mode','jobs');click('wb-cancel');const askText=ask();click('p1-keep');const kept=run('WB.draft.form.mode');click('wb-jobs');const route=!!q('[data-action="wb-setup"]');click('wb-setup');const resumed=run('WB.draft.form.mode');click('wb-cancel');click('p1-discard');insight();console.log(JSON.stringify({askText,kept,route,resumed,mode:run('wbStore().mode'),balance:balance()}));
""")
  self.assertIn('Discard changes?',d['askText']);self.assertEqual((d['kept'],d['route'],d['resumed'],d['mode'],d['balance']),('jobs',True,'jobs','none',100000))
 def test_currency_basis_is_disclosed_and_corrected_rate_updates_result(self):
  d=browser(SET+"""
const a=job('Foreign','20.00','hourly','8','USD');basis();type('wb-mode','jobs');click('wb-job:'+a);use();const before=run('anLaptopValues().payValue'),text=screenText();run("ST.manual={from:'USD',to:'EUR',rate:1};render()");console.log(JSON.stringify({before,text,after:run('anLaptopValues().payValue'),balance:balance()}));
""")
  self.assertEqual((d['before'],d['after'],d['balance']),(147.2,160,100000));self.assertIn('Recorded conversion basis',d['text']);self.assertIn('23 Sep',d['text']);self.assertIn('0.92',d['text'])
 def test_snapshot_restore_remaps_selected_job_cost_and_override_without_source_access(self):
  d=browser(SET+"""
const a=job('Hourly');home();const expense=addExpense('Laptop','120.00');basis();type('wb-mode','jobs');click('wb-job:'+a);type('wb-hour-'+a,'4');type('wb-cost',expense);use();home();click('st-open');click('st-page:sync');click('sr-hub');click('sr-backups');click('sr-backup-new');type('sr-name','Comparison copy');click('sr-review');click('sr-apply');const backup=run('SR.backups.at(-1).id'),captured=run('JSON.parse(JSON.stringify(SR.backups.at(-1).payload.books[0].families.analysis.comparison))');run('lfRows("job")[0].terms[0].amount=4000;lfRows("job")[0].rev++');click('sr-backups');click('sr-backup:'+backup);click('sr-restore:'+backup);type('sr-source','personal');type('sr-name','Recovered comparison');click('sr-review');click('sr-apply');run("ACTION_HANDLERS['insight-page']('laptop')");console.log(JSON.stringify({captured,restored:run('JSON.parse(JSON.stringify(wbStore()))'),v:run('anLaptopValues()'),jobs:run('lfRows("job").map(g=>g.id)'),actuals:run('lfRecords().map(r=>r.id)'),balance:balance()}));
""")
  self.assertTrue(d['captured']['jobs'][0].startswith('lf-'));self.assertNotEqual(d['restored']['jobs'],d['captured']['jobs']);self.assertEqual(d['restored']['jobs'],d['jobs']);self.assertEqual(d['restored']['cost'],d['actuals'][0]);self.assertEqual(set(d['restored']['overrides']),set(d['jobs']));self.assertEqual((d['v']['hours'],d['v']['paidHours'],d['balance']),(6,4,88000))
 def test_fixture_gross_or_invalid_reference_hours_stays_unavailable_without_crashing(self):
  d=browser("""
run("S.screen='analytics';render()");click('insight-page:laptop');click('wb-setup');type('wb-pay','gross');click('wb-review');click('wb-apply');const gross=screenText();click('wb-setup');type('wb-pay','net');type('wb-hours','0');click('wb-review');click('wb-apply');console.log(JSON.stringify({gross,zero:screenText()}));
""")
  self.assertIn('only confirmed net pay',d['gross']);self.assertIn('Incomplete',d['zero']);self.assertNotIn('NaN',d['zero'])

class ComparisonObservedCurrencyTests(unittest.TestCase):
 def test_observed_shifts_use_each_effective_currency_and_disclose_their_terms(self):
  d=browser(SET+"""
const a=job('Currency job','20.00','hourly','8');click('lf-action:payterms|'+a);type('lf-effective','2026-09-23');click('lf-review');click('lf-apply');
click('lf-action:shift|'+a);type('lf-start','2026-09-23T09:00');type('lf-end','2026-09-23T17:00');click('lf-review');click('lf-apply');
click('lf-action:payterms|'+a);type('lf-effective','2026-09-24');type('lf-cur','USD');click('lf-review');click('lf-apply');click('lf-action:shift|'+a);click('lf-review');click('lf-apply');
basis();type('wb-mode','jobs');type('wb-time','shifts');type('wb-from','2026-09-24');click('wb-job:'+a);use();const usd=run('anLaptopValues()'),usdText=screenText();basis();type('wb-from','2026-09-23');use();console.log(JSON.stringify({usd,usdText,mixed:run('anLaptopValues()'),mixedText:screenText(),balance:balance()}));
""")
  self.assertEqual((d['usd']['payValue'],d['usd']['paidHours']),(147.2,8));self.assertEqual((d['mixed']['payValue'],d['mixed']['paidHours']),(307.2,16));self.assertEqual([j['cur'] for j in d['mixed']['jobs']],['EUR','USD']);self.assertIn('23 Sep',d['mixedText']);self.assertIn('24 Sep',d['mixedText']);self.assertIn('0.92',d['usdText']);self.assertEqual(d['balance'],100000)
 def test_reference_terms_hide_observation_start_and_programming_errors_are_not_availability(self):
  d=browser(SET+"""
const a=job('Hourly');click('lf-action:shift|'+a);click('lf-review');click('lf-apply');basis();type('wb-mode','jobs');const terms=!!q('#wb-from');type('wb-time','shifts');const shifts=!!q('#wb-from');run("lfShiftEstimate=()=>{throw new Error('Calculation failure');}");let thrown=false;try{click('wb-job:'+a);}catch(e){thrown=true;}console.log(JSON.stringify({terms,shifts,thrown}));
""")
  self.assertFalse(d['terms']);self.assertTrue(d['shifts']);self.assertTrue(d['thrown'])

class ComparisonStoredShapeTests(unittest.TestCase):
 def test_missing_required_date_stays_in_draft_instead_of_creating_an_unrestorable_choice(self):
  d=browser(SET+"""
basis();const previous=run('wbStore().date');type('wb-date','');click('wb-review');const apply=!!q('[data-action="wb-apply"]');if(apply)click('wb-apply');console.log(JSON.stringify({previous,date:run('wbStore().date'),draft:run('WB.draft?.form.date??null'),text:dialog(),apply,balance:balance()}));
""")
  self.assertEqual(d['date'],d['previous'])
  self.assertEqual(d['draft'],'')
  self.assertFalse(d['apply'])
  self.assertIn('Choose a valid date.',d['text'])
  self.assertEqual(d['balance'],100000)

class ComparisonScopeAndNameTests(unittest.TestCase):
 def test_viewer_setup_explains_access_and_keeps_read_only_source_route(self):
  d=browser(SETUP+"setupSpace('shared');"+"""
run("stSpace().members.find(m=>m.id==='you').role='Viewer';S.screen='analytics';render()");run("ACTION_HANDLERS['insight-page']('laptop')");click('wb-setup');console.log(JSON.stringify({text:dialog(),jobs:!!q('[data-action="lf-list:job"]'),draft:run('WB.draft'),balance:balance(),records:run('REC.ledger.length')}));
""")
  self.assertIn('Read-only',d['text'])
  self.assertTrue(d['jobs'])
  self.assertIsNone(d['draft'])
  self.assertEqual((d['balance'],d['records']),(100000,0))
 def test_cost_picker_keeps_user_name_when_it_matches_a_translation_key(self):
  d=browser(SET+"""
home();const id=addExpense('Cash','8.00');run("S.lang='ru';S.screen='analytics';render()");click('insight-page:laptop');click('wb-setup');console.log(JSON.stringify({name:q('#wb-cost option[value="'+id+'"]').textContent,balance:balance()}));
""")
  self.assertEqual(d['name'],'Cash')
  self.assertEqual(d['balance'],99200)
