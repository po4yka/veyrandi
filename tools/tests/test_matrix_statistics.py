"""Unavailable statistics retain local reporting and historical provenance."""
import unittest
from test_root_mockup_p1 import browser
from test_statistical_fact_workflows import SA_SETUP


class StatisticsMatrixTests(unittest.TestCase):
    def test_failed_refresh_retains_historical_fact_and_local_category_report(self):
        d=browser(SA_SETUP+"""
addExpense('Local market','8.00');stats();fetchSeries('cpi-ge');click('sa-hub');click('sa-context');click('sa-context-new');type('sa-amount','80.00');saSave();click('sa-context-save:'+run('saStore().contexts[0].id'));
const id=run('saStore().facts[0].id');click('sa-source:cpi-ge');run("SA.panel.fetch='timeout'");click('sa-fetch:cpi-ge');const failed=screenText();click('sa-hub');click('sa-facts');click('sa-feed-filters');type('sa-filter-state','saved');click('close');click('sa-fact:'+id);const retained=screenText();
home();run("S.screen='analytics';render()");click('more');click('analytics-categories');
console.log(JSON.stringify({failed,retained,report:screenText(),value:run('saStore().facts[0].result.resultMinor'),release:run('saStore().facts[0].result.release'),balance:balance(),count:run('REC.ledger.length')}));
""")
        self.assertIn('Retrieval timed out', d['failed'])
        self.assertIn('88.00', d['retained'])
        self.assertEqual((d['value'], d['balance'], d['count']), (8800,99200,1))
        self.assertIn('8.00', d['report'])
        self.assertNotIn('88.00', d['report'])

    def test_source_staleness_does_not_replace_accepted_record_with_empty_data(self):
        d=browser(SA_SETUP+"""
const record=addExpense('Retained market','8.00');stats();fetchSeries('income-ge');run("SA.now='2027-08-01T14:00';render()");const source=screenText();home();click('record:'+record);
console.log(JSON.stringify({source,detail:screenText(),balance:balance(),count:run('REC.ledger.length'),release:run("saData('income-ge').active.release")}));
""")
        self.assertIn('Stale',d['source'])
        self.assertEqual((d['balance'],d['count'],d['release']),(99200,1,'v1'))
        self.assertIn('Retained market',d['detail'])
