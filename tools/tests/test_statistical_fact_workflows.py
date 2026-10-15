"""Statistical UI session contracts, not live source or native acceptance."""
import unittest
from test_root_mockup_p1 import browser
from test_space_record_journeys import SETUP

SA_SETUP=SETUP+"""
setupSpace('fresh');
const stats=()=>{home();run("S.screen='analytics';render()");const route=q('[data-action="sa-hub"]');if(!route)return false;route.click();return true;};
const saSave=()=>{click('sa-review');click('sa-apply');};
const fetchSeries=id=>{click('sa-sources');click('sa-source:'+id);click('sa-fetch:'+id);};
"""

class StatisticalSourceTests(unittest.TestCase):
    def test_source_contract_and_positive_bounded_public_retrieval(self):
        data=browser(SA_SETUP+"""
const route=stats();if(!route)console.log(JSON.stringify({route}));else{fetchSeries('income-ge');const body=screenText();console.log(JSON.stringify({route,body,active:run("saData('income-ge').active.release"),query:run('SA.requests[0].query'),balance:balance(),records:run('REC.ledger.length')}));}
""")
        self.assertTrue(data['route'])
        self.assertIn('Strict-below threshold bands',data['body'])
        self.assertIn('Source rights',data['body'])
        self.assertEqual(data['active'],'v1')
        self.assertEqual(set(data['query']),{'source','series','geography','period','unit','release'})
        self.assertEqual((data['balance'],data['records']),(100000,0))

class StatisticalProfileTests(unittest.TestCase):
    def test_reviewed_components_distinguish_missing_zero_and_keep_ledger_unchanged(self):
        data=browser(SA_SETUP+"""
stats();click('sa-profiles');const button=q('[data-action="sa-new-profile"]');if(!button)console.log(JSON.stringify({route:false}));else{button.click();type('sa-name','Annual income');type('sa-wages','65000.00');click('sa-review');const missing=dialog();click('sa-apply');const partial=run('saStore().profiles[0].complete');click('sa-profile-edit:'+run('saStore().profiles[0].id'));for(const id of ['benefits','capital','imputed'])type('sa-'+id,'0.00');saSave();console.log(JSON.stringify({route:true,missing,partial,profile:run('saStore().profiles[0]'),balance:balance(),records:run('REC.ledger.length')}));}
""")
        self.assertTrue(data['route'])
        self.assertIn('Missing components',data['missing'])
        self.assertFalse(data['partial'])
        self.assertTrue(data['profile']['complete'])
        self.assertEqual(data['profile']['originalMinor'],6500000)
        self.assertEqual((data['balance'],data['records']),(100000,0))

RANK_SETUP=SA_SETUP+"""
const profileIncome=(source='income-ge',value='65000.00')=>{click('sa-hub');click('sa-profiles');click('sa-new-profile');type('sa-name','Annual income');type('sa-source',source);type('sa-wages',value);for(const id of ['benefits','capital','imputed'])type('sa-'+id,'0.00');saSave();};
"""
class StatisticalComparisonTests(unittest.TestCase):
    def test_supported_income_band_and_matched_population_range(self):
        data=browser(RANK_SETUP+"""
stats();fetchSeries('income-ge');profileIncome();click('sa-rank:income');const rank=screenText();const action=q('[data-action="sa-reach:income"]');if(!action)console.log(JSON.stringify({route:false,rank}));else{action.click();console.log(JSON.stringify({route:true,rank,reach:screenText(),balance:balance()}));}
""")
        self.assertTrue(data['route'])
        self.assertIn('60–70%',data['rank'])
        self.assertIn('6,000–7,000',data['reach'])
        self.assertIn('adults',data['reach'])
        self.assertEqual(data['balance'],100000)

class StatisticalContextTests(unittest.TestCase):
    def test_compatible_cpi_context_preserves_original_amount(self):
        data=browser(SA_SETUP+"""
stats();fetchSeries('cpi-ge');click('sa-hub');click('sa-context');const button=q('[data-action="sa-context-new"]');if(!button)console.log(JSON.stringify({route:false}));else{button.click();type('sa-amount','80.00');saSave();console.log(JSON.stringify({route:true,text:screenText(),context:run('saStore().contexts[0]'),balance:balance()}));}
""")
        self.assertTrue(data['route'])
        self.assertIn('€88.00',data['text'])
        self.assertEqual((data['context']['originalMinor'],data['context']['resultMinor']),(8000,8800))
        self.assertEqual(data['balance'],100000)

class RetainedStatisticalFactTests(unittest.TestCase):
    def test_retained_fact_keeps_original_release_after_revision_and_recalculates_separately(self):
        data=browser(SA_SETUP+"""
stats();fetchSeries('cpi-ge');click('sa-hub');click('sa-context');click('sa-context-new');type('sa-amount','80.00');saSave();const c=run('saStore().contexts[0].id');click('sa-context-save:'+c);const facts=run('saStore().facts.length');if(!facts)console.log(JSON.stringify({facts}));else{const id=run('saStore().facts[0].id');click('sa-source:cpi-ge');run("SA.panel.version='v2'");click('sa-fetch:cpi-ge');click('sa-hub');click('sa-facts');click('sa-feed-filters');type('sa-filter-state','saved');click('close');click('sa-fact:'+id);const old=screenText();click('sa-recalculate:'+id);console.log(JSON.stringify({facts,old,first:run('saStore().facts[0].result.resultMinor'),latest:run('saStore().facts.at(-1).result.resultMinor'),count:run('saStore().facts.length'),balance:balance()}));}
""")
        self.assertEqual(data['facts'],1)
        self.assertIn('Stale',data['old'])
        self.assertIn('€88.00',data['old'])
        self.assertEqual((data['first'],data['latest'],data['count'],data['balance']),(8800,9680,2,100000))

class StatisticalRecoveryTests(unittest.TestCase):
    def test_failed_refresh_preserves_last_good_release_and_success_time(self):
        data=browser(SA_SETUP+"""
stats();fetchSeries('income-ge');const last=run("saData('income-ge').last"),out=[];for(const mode of ['partial','invalid','cancelled','timeout','rate','oversize','checksum','stale']){run("SA.panel.version='v2';SA.panel.fetch="+JSON.stringify(mode)+";SA.now='2026-09-24T15:00'");click('sa-fetch:income-ge');out.push({mode,release:run("saData('income-ge').active.release"),last:run("saData('income-ge').last"),error:run("saData('income-ge').error")});}console.log(JSON.stringify({last,out,balance:balance()}));
""")
        for row in data['out']:
            self.assertEqual((row['release'],row['last']),('v1',data['last']))
            self.assertTrue(row['error'])
        self.assertEqual(data['balance'],100000)

    def test_retry_wait_and_attempt_bound_are_enforced(self):
        data=browser(SA_SETUP+"""
stats();run("SA.panel.fetch='rate'");fetchSeries('income-ge');click('sa-retry:income-ge');const blocked=run('SA.requests.length');run("SA.now='2026-09-24T14:01';SA.panel.fetch='success'");click('sa-retry:income-ge');run("ACTION_HANDLERS['sa-retry']('income-ge')");console.log(JSON.stringify({blocked,count:run('SA.requests.length'),release:run("saData('income-ge').active.release"),attempt:run("saData('income-ge').attempt")}));
""")
        self.assertEqual(data,{'blocked':1,'count':2,'release':'v1','attempt':2})

    def test_candidate_and_selected_series_rights_cannot_enable_an_unapproved_source(self):
        data=browser(SA_SETUP+"""
stats();fetchSeries('income-ge');click('sa-sources');click('sa-source:candidate-worldbank');click('sa-fetch:candidate-worldbank');const candidate=screenText(),before=run('SA.requests.length');click('sa-sources');click('sa-source:income-ge');panel('p1:sa-rights-revoked');click('sa-fetch:income-ge');console.log(JSON.stringify({candidate,before,after:run('SA.requests.length'),error:run("saData('income-ge').error"),other:run("saData('wealth-ge').rights")}));
""")
        self.assertIn('Repository approval is required',data['candidate'])
        self.assertEqual((data['before'],data['after'],data['other']),(1,1,'valid'))
        self.assertIn('Source rights',data['error'])

class StatisticalBoundaryExamples(unittest.TestCase):
    def test_negative_wealth_and_explicit_owned_components(self):
        data=browser(SA_SETUP+"""
stats();fetchSeries('wealth-ge');click('sa-hub');click('sa-profiles');click('sa-new-profile');type('sa-name','Wealth');type('sa-metric','wealth');type('sa-financial','240000.00');type('sa-nonfinancial','0.00');type('sa-pension','0.00');type('sa-liabilities','260000.00');saSave();click('sa-rank:wealth');console.log(JSON.stringify({value:run('saRank("wealth").adjustedMinor'),band:run('saRank("wealth").below'),text:screenText(),balance:balance()}));
""")
        self.assertEqual((data['value'],data['band'],data['balance']),(-2000000,[10,20],100000))
        self.assertIn('Wealth distribution',data['text'])
        self.assertNotIn('Income distribution',data['text'])

    def test_household_adult_allocation_does_not_count_children_as_adults(self):
        data=browser(RANK_SETUP+"""
stats();fetchSeries('income-split-ge');click('sa-hub');click('sa-profiles');click('sa-new-profile');type('sa-name','Household basis');type('sa-source','income-split-ge');type('sa-population','household');type('sa-allocation','equal-adults');type('sa-adults','2');type('sa-children','1');type('sa-wages','130000.00');for(const id of ['benefits','capital','imputed'])type('sa-'+id,'0.00');saSave();click('sa-rank:income');console.log(JSON.stringify({value:run('saRank("income").adjustedMinor'),band:run('saRank("income").below'),count:run('saRank("income").transforms[0].count')}));
""")
        self.assertEqual(data,{'value':6500000,'band':[60,70],'count':2})

    def test_weighted_ties_and_denominator_mismatch_keep_different_meanings(self):
        data=browser(RANK_SETUP+"""
stats();fetchSeries('income-ties-ge');profileIncome('income-ties-ge','20.00');click('sa-rank:income');const rank=run('saRank("income")');run("SA.panel.population='wrong-unit'");click('sa-reach:income');console.log(JSON.stringify({below:rank.below,equal:rank.equal,above:rank.above,reach:run('saReach("income")'),text:screenText()}));
""")
        self.assertEqual((data['below'],data['equal'],data['above']),([25,25],50,25))
        self.assertFalse(data['reach']['available'])
        self.assertNotIn('count',data['reach'])
        self.assertIn('Unmatched population: unit',data['text'])

    def test_compatibility_order_mean_and_unsupported_tail_are_explicit(self):
        data=browser(RANK_SETUP+"""
stats();fetchSeries('income-ge');profileIncome();const id=run('saStore().profiles[0].id');click('sa-profile-edit:'+id);type('sa-geography','de');type('sa-cur','GEL');saSave();const geography=run('saRank("income").gap');click('sa-profile-edit:'+id);type('sa-geography','ge');type('sa-cur','EUR');type('sa-wages','200000.00');saSave();const tail=run('saRank("income").gap');click('sa-profiles');click('sa-hub');fetchSeries('income-mean-ge');click('sa-hub');click('sa-profiles');click('sa-profile:'+id);click('sa-profile-edit:'+id);type('sa-source','income-mean-ge');type('sa-wages','65000.00');saSave();console.log(JSON.stringify({geography,tail,mean:run('saRank("income").gap')}));
""")
        self.assertEqual(data['geography'],'Incompatible metric contract: geography')
        self.assertIn('No extrapolation',data['tail'])
        self.assertIn('mean or aggregate',data['mean'])

class StatisticalPrivacyAndControlTests(unittest.TestCase):
    def test_hidden_share_omits_values_and_profile_but_retains_attribution_and_snapshot_date(self):
        data=browser(RANK_SETUP+"""
stats();fetchSeries('income-ge');profileIncome();click('sa-rank:income');click('sa-save-fact:income:income');const id=run('saStore().facts[0].id');run('hiddenAmounts=true;render()');const hidden=screenText();click('sa-share:'+id);type('sa-profile','yes');type('sa-value','yes');click('sa-review');const preview=dialog();click('sa-apply');const copy=run('SA.shares[0].data');console.log(JSON.stringify({hidden,preview,copy,json:run('JSON.stringify(SA.shares[0].data)')}));
""")
        self.assertNotIn('65,000',data['hidden'])
        self.assertNotIn('60–70%',data['hidden'])
        self.assertNotIn('inputs',data['copy'])
        self.assertIsInstance(data['copy']['values'],str)
        self.assertNotIn('6500000',data['json'])
        self.assertTrue(data['copy']['sources'])
        self.assertTrue(data['copy']['created'])
        self.assertIn('Amounts are hidden',data['preview'])

    def test_share_review_shows_exact_values_and_rejects_missing_attribution(self):
        data=browser(RANK_SETUP+"""
stats();fetchSeries('income-ge');profileIncome();click('sa-rank:income');click('sa-save-fact:income:income');const id=run('saStore().facts[0].id');click('sa-share:'+id);type('sa-source','no');click('sa-review');const blocked=dialog();type('sa-source','yes');type('sa-profile','yes');click('sa-review');const preview=dialog();click('sa-apply');console.log(JSON.stringify({blocked,preview,count:run('SA.shares.length')}));
""")
        self.assertIn('Source attribution is required',data['blocked'])
        self.assertIn('60–70%',data['preview'])
        self.assertIn('€65,000.00',data['preview'])
        self.assertEqual(data['count'],1)

    def test_favorites_hide_revisit_and_trash_restore_are_routed(self):
        data=browser(RANK_SETUP+"""
stats();fetchSeries('income-ge');profileIncome();click('sa-rank:income');click('sa-save-fact:income:income');const id=run('saStore().facts[0].id');click('sa-favorite:'+id);click('sa-hide:'+id);click('sa-facts');click('sa-feed-filters');type('sa-filter-state','hidden');click('close');const hiddenList=screenText();click('sa-fact:'+id);click('sa-hide:'+id);click('sa-trash:'+id);click('sa-trash-confirm:'+id);click('sa-feed-filters');type('sa-filter-state','trash');click('close');click('sa-fact:'+id);click('sa-restore:'+id);console.log(JSON.stringify({hiddenList,favorite:run('saStore().facts[0].favorite'),hidden:run('saStore().facts[0].hidden'),trashed:run('saStore().facts[0].trashed'),until:run('saStore().facts[0].trashUntil')}));
""")
        self.assertIn('Income distribution',data['hiddenList'])
        self.assertTrue(data['favorite'])
        self.assertFalse(data['hidden'])
        self.assertFalse(data['trashed'])
        self.assertEqual(data['until'],'2026-10-24')

    def test_source_rights_and_book_access_loss_suppress_retained_values(self):
        data=browser(RANK_SETUP+"""
stats();fetchSeries('income-ge');profileIncome();click('sa-rank:income');click('sa-save-fact:income:income');const id=run('saStore().facts[0].id');run("saData('income-ge').rights='revoked';render()");const rights=screenText();run("stCreateSpace('Another book',false);UI.page='sa-fact:"+id+"';render()");console.log(JSON.stringify({rights,other:screenText(),copies:run('SA.shares.length')}));
""")
        self.assertIn('Source rights',data['rights'])
        self.assertNotIn('65,000',data['rights'])
        self.assertNotIn('65,000',data['other'])
        self.assertEqual(data['copies'],0)

    def test_notification_denial_keeps_facts_and_preview_does_not_claim_delivery(self):
        data=browser(RANK_SETUP+"""
stats();fetchSeries('income-ge');profileIncome();click('sa-rank:income');click('sa-save-fact:income:income');click('sa-facts');click('sa-privacy');click('sa-reminder');type('sa-cadence','month');saSave();run("SA.panel.notification='denied'");click('sa-reminder-preview');console.log(JSON.stringify({text:dialog(),status:run('saStore().reminder.status'),facts:run('saStore().facts.length')}));
""")
        self.assertNotIn('delivered',data['text'])
        self.assertEqual((data['status'],data['facts']),('permission-denied',1))

class StatisticalImportAndCostTests(unittest.TestCase):
    def test_approved_user_release_import_validates_shape_and_rejects_private_fields(self):
        data=browser(SA_SETUP+"""
stats();click('sa-sources');click('sa-source:income-ge');click('sa-import:income-ge');const payload=run("JSON.stringify(saPayload(saSource('income-ge'),'local-v1'))");type('sa-payload',payload);saSave();const accepted=run("saData('income-ge').active.release");click('sa-import:income-ge');type('sa-payload',JSON.stringify({...JSON.parse(payload),release:'local-v2',salary:'private'}));click('sa-review');const denied=dialog();console.log(JSON.stringify({accepted,denied,active:run("saData('income-ge').active.release")}));
""")
        self.assertEqual((data['accepted'],data['active']),('local-v1','local-v1'))
        self.assertIn('Unexpected fields',data['denied'])

    def test_ppp_purpose_and_aggregate_mean_do_not_become_market_fx_or_personal_wage(self):
        data=browser(SA_SETUP+"""
stats();fetchSeries('ppp-ge');click('sa-hub');click('sa-context');click('sa-context-new');type('sa-type','ppp');type('sa-amount','80.00');type('sa-purpose','market-fx');click('sa-review');const wrong=dialog();type('sa-purpose','household-consumption');saSave();const ppp=screenText();click('sa-context');click('sa-hub');fetchSeries('expenditure-ge');click('sa-hub');click('sa-context');click('sa-context-new');type('sa-type','share');type('sa-amount','80.00');saSave();console.log(JSON.stringify({wrong,ppp,share:screenText(),percent:run('saStore().contexts.at(-1).percent'),balance:balance()}));
""")
        self.assertIn('Market FX is separate',data['wrong'])
        self.assertIn('40 international units',data['ppp'])
        self.assertEqual((data['percent'],data['balance']),(0.8,100000))
        self.assertIn('not your personal wage',data['share'])

class StatisticalAlignmentAndGlobalTests(unittest.TestCase):
    def test_declared_income_year_alignment_uses_reviewed_index_factors(self):
        data=browser(RANK_SETUP+"""
stats();fetchSeries('cpi-ge');click('sa-hub');fetchSeries('income-ge');profileIncome();const id=run('saStore().profiles[0].id');click('sa-profile-edit:'+id);type('sa-year','2024');type('sa-alignment','cpi');saSave();console.log(JSON.stringify({original:run('saRank("income").profile.originalMinor'),adjusted:run('saRank("income").adjustedMinor'),band:run('saRank("income").below'),transforms:run('saRank("income").transforms')}));
""")
        self.assertEqual((data['original'],data['adjusted'],data['band']),(6500000,7150000,[70,90]))
        self.assertEqual((data['transforms'][0]['base'],data['transforms'][0]['target']),('100','110'))

    def test_harmonized_world_population_and_cohort_each_use_their_matching_contract(self):
        data=browser(RANK_SETUP+"""
stats();fetchSeries('income-world');profileIncome('income-world');const id=run('saStore().profiles[0].id');click('sa-profile-edit:'+id);type('sa-geography','world');saSave();const world=run('saReach("income")');click('sa-profiles');click('sa-hub');fetchSeries('income-cohort-ge');profileIncome('income-cohort-ge');const cohortId=run('saStore().profiles.at(-1).id');click('sa-profile-edit:'+cohortId);type('sa-cohort','25-34');saSave();console.log(JSON.stringify({world:world.count,geo:world.source.geography,estimate:world.source.contract.estimate,cohort:run('saReach("income").count'),cohortName:run('saReach("income").source.cohort')}));
""")
        self.assertEqual((data['world'],data['geo'],data['estimate']),(['600000','770000'],'world',True))
        self.assertEqual((data['cohort'],data['cohortName']),(['1200','1400'],'25-34'))

    def test_storage_failure_and_stale_review_preserve_private_draft_without_financial_effect(self):
        data=browser(SA_SETUP+"""
stats();click('sa-profiles');click('sa-new-profile');type('sa-name','Draft');type('sa-wages','65000.00');for(const id of ['benefits','capital','imputed'])type('sa-'+id,'0.00');click('sa-review');run('REC.panel.fail=true');click('sa-apply');const failed=dialog(),count=run('saStore().profiles.length');run("REC.panel.fail=false;SA.now='2026-09-24T15:00'");click('sa-apply');const stale=dialog();click('sa-refresh');click('sa-apply');console.log(JSON.stringify({failed,count,stale,final:run('saStore().profiles.length'),balance:balance(),records:run('REC.ledger.length')}));
""")
        self.assertIn('Could not save',data['failed'])
        self.assertIn('Review changed',data['stale'])
        self.assertEqual((data['count'],data['final'],data['balance'],data['records']),(0,1,100000,0))

class StatisticalPeriodAndPrecisionTests(unittest.TestCase):
    def test_outward_quantum_and_signed_income_input_do_not_invent_supported_tails(self):
        data=browser(RANK_SETUP+"""
stats();click('sa-sources');click('sa-source:income-ge');click('sa-import:income-ge');const payload=run("JSON.stringify({...saPayload(saSource('income-ge'),'q400'),quantum:'400'})");type('sa-payload',payload);saSave();profileIncome();const range=run('saReach("income").count');const id=run('saStore().profiles[0].id');click('sa-profile-edit:'+id);type('sa-wages','-20.00');saSave();console.log(JSON.stringify({range,original:run('saStore().profiles[0].originalMinor'),gap:run('saRank("income").gap'),balance:balance()}));
""")
        self.assertEqual((data['range'],data['original'],data['balance']),(['6000','7200'],-2000,100000))
        self.assertIn('No extrapolation',data['gap'])

    def test_stock_date_and_retained_source_freshness_are_distinct(self):
        data=browser(SA_SETUP+"""
stats();fetchSeries('wealth-ge');click('sa-hub');click('sa-profiles');click('sa-new-profile');type('sa-name','Wealth');type('sa-metric','wealth');for(const [field,value]of [['financial','240000.00'],['nonfinancial','0.00'],['pension','0.00'],['liabilities','260000.00']])type('sa-'+field,value);type('sa-valuation','2025-06-01');saSave();const dateGap=run('saRank("wealth").gap');const id=run('saStore().profiles[0].id');click('sa-profile-edit:'+id);type('sa-valuation','2025-12-31');saSave();click('sa-rank:wealth');click('sa-save-fact:wealth:wealth');run("SA.now='2027-08-01T14:00';render()");console.log(JSON.stringify({dateGap,current:run('saRank("wealth").available'),saved:run('saStore().facts[0].result.adjustedMinor'),text:screenText()}));
""")
        self.assertIn('stock reference date',data['dateGap'])
        self.assertFalse(data['current'])
        self.assertEqual(data['saved'],-2000000)
        self.assertIn('Stale',data['text'])

class StatisticalSearchAndNotificationTests(unittest.TestCase):
    def test_search_preserves_focus_and_filters_fact_titles(self):
        data=browser(RANK_SETUP+"""
stats();fetchSeries('income-ge');profileIncome();click('sa-rank:income');click('sa-save-fact:income:income');click('sa-facts');click('sa-feed-filters');type('sa-filter-state','saved');click('close');q('#sa-filter-query').focus();type('sa-filter-query','wealth');const empty=screenText(),focus=page.document.activeElement.id;type('sa-filter-query','income');console.log(JSON.stringify({empty,focus,text:screenText()}));
""")
        self.assertIn('No eligible facts',data['empty'])
        self.assertEqual(data['focus'],'sa-filter-query')
        self.assertIn('Income distribution',data['text'])

    def test_value_notification_preview_needs_opt_in_and_hidden_mode_has_priority(self):
        data=browser(RANK_SETUP+"""
stats();fetchSeries('income-ge');profileIncome();click('sa-rank:income');click('sa-save-fact:income:income');click('sa-facts');click('sa-privacy');click('sa-reminder');type('sa-cadence','month');type('sa-privacy','value');saSave();click('sa-reminder-preview');const visible=dialog();click('close');run('hiddenAmounts=true;render()');click('sa-reminder-preview');console.log(JSON.stringify({visible,hidden:dialog()}));
""")
        self.assertIn('60–70%',data['visible'])
        self.assertNotIn('60–70%',data['hidden'])
        self.assertIn('Personal fact update is available',data['hidden'])

class StatisticalPublicScheduleTests(unittest.TestCase):
    def test_public_cadence_missed_window_and_due_coalescing_never_send_private_inputs(self):
        data=browser(SA_SETUP+"""
stats();fetchSeries('income-ge');click('sa-source-policy:income-ge');type('sa-cadence','source');saSave();run("SA.panel.window='missed';SA.now='2027-06-01T14:00'");click('sa-source-due:income-ge');const missed=run("saData('income-ge').schedule.status"),before=run('SA.requests.length');run("SA.panel.window='available';SA.panel.version='v2'");click('sa-source-due:income-ge');click('sa-source-due:income-ge');console.log(JSON.stringify({missed,before,after:run('SA.requests.length'),query:run('SA.requests.at(-1).query'),policy:run("saData('income-ge').schedule"),balance:balance()}));
""")
        self.assertIn('Missed system window',data['missed'])
        self.assertEqual((data['before'],data['after'],data['balance']),(1,2,100000))
        self.assertEqual(set(data['query']),{'source','series','geography','period','unit','release'})
        self.assertEqual(data['policy']['periods'],['2027-06-01'])
