"""Sparse existing chart owners; synthetic source scopes are not native acceptance."""
import unittest
from test_root_mockup_p1 import browser
from test_space_record_journeys import SETUP
from test_connection_workflows import CN_SETUP

class SparseCapitalTests(unittest.TestCase):
 def test_zero_and_one_snapshot_keep_exact_readable_owner_list(self):
  for scenario in ('capital-zero','capital-one'):
   with self.subTest(scenario=scenario):
    d=browser("panel('scenario:"+scenario+"');run(\"S.screen='capital';render()\");const text=screenText(),history=q('.capital-history')?.textContent;click('capital-snapshots');console.log(JSON.stringify({text,history,list:dialog(),paths:qa('[data-series=\"net-worth\"]').length}));")
    self.assertIsNotNone(d['history']);self.assertIn('Fewer than three snapshots',d['text']);self.assertIn('All covered snapshots',d['list']);self.assertEqual(d['paths'],0)
    if scenario=='capital-zero':self.assertIn('No available snapshots',d['history']);self.assertIn('unavailable',d['list'])
    else:self.assertIn('24 Sep',d['history']);self.assertIn('Current period',d['list'])
 def test_two_snapshots_show_values_and_no_trend_then_open_exact_detail(self):
  d=browser("""
panel('scenario:capital-two');run("S.screen='capital';render()");const history=q('.capital-history').textContent,paths=qa('[data-series="net-worth"]').length;click('capital-snapshots');click('capital-snapshot:2026-08-31');console.log(JSON.stringify({history,paths,detail:dialog()}));
""")
  self.assertIn('31 Aug',d['history']);self.assertIn('€10,000.00',d['history']);self.assertEqual(d['paths'],0);self.assertIn('€10,000.00',d['detail'])
 def test_missing_interior_breaks_lines_delta_labels_and_selected_changes(self):
  d=browser("""
panel('scenario:capital-partial');run("S.screen='capital';render()");const paths=qa('[data-series="net-worth"]').map(x=>x.getAttribute('data-from')+'|'+x.getAttribute('data-through')),delta=qa('.delta').map(x=>x.textContent),range=q('.rline').textContent;click('capital-pick:2026-07-31');const picked=q('.rline').textContent;click('capital-snapshots');click('capital-snapshot:2026-06-30');console.log(JSON.stringify({paths,delta,range,picked,missing:dialog()}));
""")
  self.assertNotIn('2026-05-31|2026-07-31',d['paths']);self.assertNotIn('+€2k',d['delta']);self.assertIn('Unavailable',d['range']);self.assertNotIn('since',d['picked']);self.assertIn('historical snapshot is unavailable',d['missing'])
 def test_recent_range_with_no_valid_points_has_safe_scope_and_list(self):
  d=browser("""
panel('scenario:capital-empty-range');run("S.screen='capital';render()");click('capital-range:recent');const text=screenText(),history=q('.capital-history').textContent;click('capital-snapshots');console.log(JSON.stringify({text,history,list:dialog(),paths:qa('[data-series="net-worth"]').length}));
""")
  self.assertIn('No available snapshots',d['history']);self.assertIn('3M',d['text']);self.assertEqual(d['paths'],0);self.assertNotIn('NaN',d['text']);self.assertNotIn('Infinity',d['text'])
 def test_hidden_russian_sparse_values_and_chart_labels_do_not_disclose(self):
  d=browser("""
panel('scenario:capital-partial');run("S.screen='capital';S.lang='ru';hiddenAmounts=true;render()");console.log(JSON.stringify({text:screenText(),labels:qa('.app [aria-label]').map(x=>x.getAttribute('aria-label')).join(' '),marks:qa('[data-series="net-worth"]').length}));
""")
  self.assertEqual(d['marks'],0);self.assertNotIn('10000',d['text']+d['labels']);self.assertNotIn('10 000',d['text']+d['labels']);self.assertNotIn('NaN',d['text']+d['labels'])

class SparseOverviewAndReportTests(unittest.TestCase):
 def test_daily_cash_flow_category_share_and_story_first_value_then_partial_days(self):
  d=browser("""
panel('scenario:empty');run("S.screen='overview';render()");const zero=screenText();click('cash-list');const zeroList=dialog();click('close');click('add');click('entry:Expense');type('entry-payee','First coffee');type('entry-amount','12.00');click('entry-save');click('rec-done');const cash=screenText();click('cash-list');const one=dialog();click('close');click('segment:Cash flow view:Flow');const flow=screenText();run("UI.page=null;UI.sheet=null;S.screen='analytics';render()");click('analytics-categories');const categories=dialog();click('close');click('story-page');console.log(JSON.stringify({zero,zeroList,cash,one,flow,categories,story:screenText(),proof:qa('.sproof').map(x=>x.getAttribute('aria-label')),invalid:qa('.app [style],.app path').some(x=>/NaN|Infinity/.test((x.getAttribute('style')||'')+(x.getAttribute('d')||'')))}));
""")
  self.assertIn('No records',d['zero']);self.assertIn('No records',d['zeroList']);self.assertIn('€12.00',d['one']);self.assertIn('€12.00',d['flow']);self.assertIn('€12.00',d['categories']);self.assertIn('€12.00',d['story']);self.assertGreaterEqual(len(d['proof']),3);self.assertFalse(d['invalid'])
 def test_overview_growth_and_liability_sparse_marks_do_not_invent_history(self):
  d=browser("""
const out=[];for(const scenario of ['capital-zero','capital-one','capital-partial']){panel('scenario:'+scenario);run("S.screen='overview';render()");out.push({scenario,text:screenText(),growth:run('ovGrowthMonths()'),paths:qa('.tline path').map(x=>[x.getAttribute('data-from'),x.getAttribute('data-through')]),invalid:qa('.app [style],.app path').some(x=>/NaN|Infinity/.test((x.getAttribute('style')||'')+(x.getAttribute('d')||'')))});}console.log(JSON.stringify(out));
""")
  for row in d:self.assertFalse(row['invalid'],row['scenario'])
  self.assertEqual(d[1]['growth'],[]);july=next(x for x in d[2]['growth'] if x['iso']=='2026-07-31');self.assertIsNone(july['v']);self.assertNotIn(['2026-05-31','2026-07-31'],d[2]['paths']);self.assertIn('previous comparable liability snapshot',d[1]['text'])
 def test_budget_pace_zero_one_and_closed_partial_period_keep_actual_values(self):
  d=browser("""
panel('scenario:empty');gotoPlanning();const zero=screenText();click('add');click('entry:Expense');type('entry-payee','Only purchase');type('entry-amount','12.00');click('entry-cat:groceries');click('entry-save');click('rec-done');gotoPlanning();const one=screenText(),old=qa('svg.pace path').map(x=>x.getAttribute('d'));openEditor();click('bud-cycle');click('bud-cycle-kind:custom');type('bud-start','2026-09-21');type('bud-end','2026-09-30');click('bud-cycle-done');click('bud-save');gotoPlanning();click('bud-next');const future=screenText();console.log(JSON.stringify({zero,one,future,old,invalid:qa('.app [style],.app path').some(x=>/NaN|Infinity/.test((x.getAttribute('style')||'')+(x.getAttribute('d')||'')))}));
""")
  self.assertIn('spent €0.00',d['zero']);self.assertIn('€12.00',d['one']);self.assertIn('€0.00',d['future']);self.assertFalse(d['invalid']);self.assertTrue(d['old'])

SUB=SETUP+"""
setupSpace('fresh');
const subs=()=>{home();run("S.screen='planning';render()");if(q('[data-action="section:Subscriptions"]'))click('section:Subscriptions');else click('sub-list');click('sub-costs');};
const addSub=(name,amount='10.00',cur='EUR')=>{home();run("S.screen='planning';render()");click('more');click('sub-add');click('sub-custom');type('sub-name',name);type('sub-amount',amount);type('sub-next','2026-10-02');if(cur!=='EUR'){click('sub-cur');click('sub-cur-set:'+cur);}click('sub-save');};
"""
class SparseSubscriptionTests(unittest.TestCase):
 def test_zero_one_forecast_and_single_price_term_have_exact_list_alternatives(self):
  d=browser(SUB+"""
addSub('Only subscription');const price=screenText(),paths=qa('.sw-price path').length;subs();click('sc-view:sub');const one=screenText(),radial=qa('.rd').length,total=run('scData().total');click('subscription:Only subscription');click('sub-pause:u1');click('sub-pause-go');subs();const zero=screenText();console.log(JSON.stringify({zero,price,paths,one,radial,total,balance:balance()}));
""")
  self.assertIn('No planned charges',d['zero']);self.assertEqual(d['paths'],0);self.assertIn('€10.00',d['price']);self.assertIn('radial plot needs at least three',d['one']);self.assertIn('€120.00',d['one']);self.assertEqual((d['radial'],d['total'],d['balance']),(0,12000,100000))
 def test_missing_reporting_rate_preserves_foreign_schedule_and_known_subtotal(self):
  d=browser(SUB+"""
addSub('Known');addSub('Foreign','20.00','USD');home();click('st-open');click('st-page:currency');click('st-rate:ecb');click('close');subs();console.log(JSON.stringify({text:screenText(),data:run('JSON.parse(JSON.stringify(scData()))'),radial:qa('.rd').length,balance:balance()}));
""")
  self.assertIsNone(d['data']['total']);self.assertEqual(d['data']['known'],12000);self.assertEqual(len(d['data']['subs']),2);self.assertIn('Some planned costs have no reporting rate',d['text']);self.assertIn('Foreign',d['text']);self.assertIn('€120.00',d['text']);self.assertNotIn('No planned charges',d['text']);self.assertEqual((d['radial'],d['balance']),(0,100000))
 def test_foreign_only_missing_rate_is_unavailable_instead_of_zero(self):
  d=browser(SUB+"""
addSub('Foreign','20.00','USD');home();click('st-open');click('st-page:currency');click('st-rate:ecb');click('close');subs();const shown=screenText();run("hiddenAmounts=true;S.lang='ru';render()");console.log(JSON.stringify({shown,hidden:screenText(),total:run('scData().total'),balance:balance()}));
""")
  self.assertIsNone(d['total']);self.assertIn('Incomplete',d['shown']);self.assertNotIn('No planned charges',d['shown']);self.assertNotIn('120',d['hidden']);self.assertNotIn('20,00',d['hidden']);self.assertEqual(d['balance'],100000)
 def test_price_currency_change_keeps_original_terms_without_a_joined_price_curve(self):
  d=browser(SUB+"""
addSub('Changing price');const id=run('subList()[0].id');click('sub-edit:'+id);type('sub-amount','20.00');click('sub-cur');click('sub-cur-set:USD');click('sub-apply:date');type('sub-eff-date','2026-11-02');click('sub-save');console.log(JSON.stringify({text:screenText(),cur:run('subList()[0].terms.map(t=>t.cur)'),paths:qa('.sw-price path').length,balance:balance()}));
""")
  self.assertEqual(d['cur'],['EUR','USD']);self.assertEqual(d['paths'],0);self.assertIn('€10.00',d['text']);self.assertIn('$20.00',d['text']);self.assertEqual(d['balance'],100000)
 def test_three_subscriptions_draw_only_known_planned_values_and_hidden_masks_plot(self):
  d=browser(SUB+"""
for(const name of ['One','Two','Three'])addSub(name);subs();click('sc-view:sub');const count=qa('.rd').length,total=run('scData().total');run("hiddenAmounts=true;S.lang='ru';render()");console.log(JSON.stringify({count,total,hidden:screenText(),plot:qa('.rd').length,balance:balance()}));
""")
  self.assertEqual((d['count'],d['total'],d['plot'],d['balance']),(1,36000,0,100000));self.assertNotIn('360,00',d['hidden'])

class SparseSpreadsheetCharts(unittest.TestCase):
 def test_zero_one_and_partial_delivery_chart_use_only_delivered_rows(self):
  d=browser(CN_SETUP+"""
const report=(name,mode='success')=>{connections();click('cn-spreadsheets');if(!run('cnStore().sheet.active')){click('cn-sheet-connect');cnSave();}click('cn-export');type('cn-name',name);type('cn-fields','date,payee,amount,currency,category');type('cn-sheets','charts,transactions');run('CN.panel.delivery='+JSON.stringify(mode));cnSave();const id=run('cnStore().copies.at(-1).id');click('cn-copy:'+id);return {id,text:screenText(),chart:run('JSON.parse(JSON.stringify(cnStore().copies.at(-1).sheetData.charts))'),strip:qa('.strip i').length};};
const zero=report('Empty');home();addExpense('Only','12.00');const one=report('One');home();click('add');click('entry:Expense');type('entry-payee','Other');type('entry-amount','8.00');click('entry-cat:transport');click('entry-save');click('rec-done');const partial=report('Partial','partial'),job=run('cnStore().deliveries.at(-1).id');click('cn-spreadsheets');run("CN.panel.delivery='success'");click('cn-delivery-check:'+job);click('cn-delivery-retry:'+job);cnSave();click('cn-copy:'+partial.id);console.log(JSON.stringify({zero,one,partial,complete:run('JSON.parse(JSON.stringify(cnStore().copies.at(-1).sheetData.charts))'),balance:balance(),records:run('REC.ledger.length'),text:screenText()}));
""")
  self.assertEqual(d['zero']['chart'],[]);self.assertEqual(d['zero']['strip'],0);self.assertIn('No positive complete category share',d['zero']['text']);self.assertEqual(sum(r['minor'] for r in d['one']['chart']),1200);self.assertEqual(sum(r['minor'] for r in d['partial']['chart']),1200);self.assertEqual(sum(r['minor'] for r in d['complete']),2000);self.assertEqual((d['balance'],d['records']),(98000,2))

class SparsePublishedCapitalBoundary(unittest.TestCase):
 def test_existing_capital_owner_reproduces_sparse_and_gap_behavior_without_new_fixture_controls(self):
  d=browser("""
run("S.screen='capital';D.trend=[];D.growth=null;render()");const one=q('.capital-history')?.textContent,route=!!q('[data-action="capital-snapshots"]');run("D.trend=[['2026-05-31',10000,{assets:11920,liabilities:1920}],['2026-06-30',null,{assets:null,liabilities:null}],['2026-07-31',12000,{assets:13920,liabilities:1920}],['2026-08-31',13000,{assets:14920,liabilities:1920}]];render()");console.log(JSON.stringify({one,route,delta:qa('.delta').map(x=>x.textContent),range:q('.rline').textContent}));
""")
  self.assertIsNotNone(d['one']);self.assertTrue(d['route']);self.assertNotIn('+€2k',d['delta']);self.assertIn('Unavailable',d['range'])

class SparsePriceAndRateRecovery(unittest.TestCase):
 def test_normal_price_steps_and_planned_future_terms_remain_reviewable(self):
  d=browser("""
gotoPlanning();click('subscription:Video streaming');console.log(JSON.stringify({paths:qa('.sw-price path.sw-line').length,text:screenText(),terms:run('subByName(\"Video streaming\").terms.map(t=>t.minor)'),invalid:qa('.sw-price path').some(x=>/NaN|Infinity/.test(x.getAttribute('d')||''))}));
""")
  self.assertEqual((d['paths'],d['terms']),(2,[1299,1599]));self.assertIn('€12.99',d['text']);self.assertIn('€15.99',d['text']);self.assertFalse(d['invalid'])
 def test_partial_cost_rate_recovery_restores_the_original_schedule_once(self):
  d=browser(SUB+"""
addSub('Known');addSub('Foreign','20.00','USD');home();click('st-open');click('st-page:currency');click('st-rate:ecb');click('close');subs();const missing=screenText();click('sc-rates');const setup=dialog();click('st-rate:ecb');click('close');const restored=screenText();console.log(JSON.stringify({missing,setup,restored,total:run('scData().total'),subs:run('subList().length'),balance:balance(),records:run('REC.ledger.length')}));
""")
  self.assertIn('Some planned costs have no reporting rate',d['missing']);self.assertIn('Rate sources',d['setup']);self.assertIn('€340.80',d['restored']);self.assertEqual((d['total'],d['subs'],d['balance'],d['records']),(34080,2,100000,0))

class SparseZeroCategoryBoundary(unittest.TestCase):
 def test_fully_refunded_expense_is_known_zero_instead_of_incomplete_share_data(self):
  d=browser("""
panel('scenario:empty');run("S.screen='transactions';render()");click('add');click('entry:Expense');type('entry-payee','Zero net');type('entry-amount','12.00');click('entry-cat:groceries');click('entry-save');const id=run('REC.ledger.at(-1).id');click('rec-done');click('record:'+id);click('record-menu');click('rec-refund');click('entry-save');click('rec-done');run("UI.page=null;S.screen='analytics';render()");console.log(JSON.stringify({text:screenText(),expense:run('D.expense'),strip:qa('#category-chart-analytics .strip i').length,records:run('D.monthActual.length')}));
""")
  self.assertEqual((d['expense'],d['strip'],d['records']),(0,0,2));self.assertIn('No positive recorded expense to compare',d['text']);self.assertNotIn('total is incomplete',d['text'])

class SparseAxisGeometry(unittest.TestCase):
 def test_axis_dates_do_not_collide_at_normal_or_russian_larger_text(self):
  from test_root_mockup_signature import chrome_cases
  cases=[]
  for lang,size,recent in [('en','L',False),('ru','xxL',False),('en','L',True),('ru','xxL',True)]:
   setup=f"selectReviewScenario('capital-partial');S.screen='capital';S.lang='{lang}';S.size='{size}';UI.capitalRange='{'recent' if recent else 'all'}';render();"
   measure="const svg=document.querySelector('.capital-history svg.line'),h=svg.viewBox.baseVal.height,labels=[...svg.querySelectorAll('text.lbl')].filter(e=>Math.abs(Number(e.getAttribute('y'))-(h-3))<.1).map(e=>{const r=e.getBoundingClientRect();return {text:e.textContent,left:r.left,right:r.right};});return {labels,collision:labels.some((x,i)=>i&&x.left<labels[i-1].right+2),points:[...document.querySelectorAll('[data-snapshot-date]')].map(e=>({date:e.dataset.snapshotDate,x:e.getAttribute('cx')}))};"
   cases.append(('screen=capital',setup,measure))
  result=chrome_cases(cases)
  for row,(lang,size,recent) in zip(result,[('en','L',False),('ru','xxL',False),('en','L',True),('ru','xxL',True)],strict=True):
   self.assertFalse(row['collision'],(lang,size,recent,row['labels']));first=('30 июн.' if recent else '31 мар.') if lang=='ru' else ('30 Jun' if recent else '31 Mar');last='24 сент.' if lang=='ru' else '24 Sep';self.assertEqual(' '.join(row['labels'][0]['text'].split()),first);self.assertEqual(' '.join(row['labels'][-1]['text'].split()),last);self.assertTrue(row['points'])
 def test_empty_snapshot_series_has_no_change_or_endpoints(self):
  d=browser("console.log(JSON.stringify(run('capitalSeries([])')));")
  self.assertEqual(d['points'],[]);self.assertIsNone(d['change']);self.assertIsNone(d['first'])
