"""Full subscription horizons retain unavailable historical months instead of inventing zeros."""
import json
import subprocess
import unittest
from decimal import Decimal

from test_upcoming_mockup_subscriptions import ROOT, MOCKUP, RUNTIME


class SubscriptionComparisonTests(unittest.TestCase):
    def rendered(self, setup=''):
        script = "const {loadMockup}=require('./tools/tests/mockup_runtime.cjs'); const app=loadMockup(process.argv[1]); " + RUNTIME + "app.run(" + json.dumps(setup + "; S.view='planned'; render()") + ");" + r"""
q('[data-rv-open="costs"]').click();
const comparison=q('.rv-sheet [aria-label="Compared with the last 12 months"]');
console.log(JSON.stringify({text:comparison?.textContent || '', label:comparison?.querySelector('[role="group"]')?.getAttribute('aria-label') || comparison?.querySelector('svg[role="img"]')?.getAttribute('aria-label'),
 chart:!!comparison?.querySelector('svg.sv-cmp'), plannedPath:comparison?.querySelector('.sv-next')?.getAttribute('d'), historyPath:comparison?.querySelector('.sv-past')?.getAttribute('d')}));
"""
        result = subprocess.run(['node', '-e', script, str(MOCKUP)], cwd=ROOT, capture_output=True, text=True, timeout=20)
        self.assertEqual(result.returncode, 0, result.stderr)
        return json.loads(result.stdout)

    def test_twelve_month_horizons_and_missing_coverage_are_visible_and_accessible(self):
        data = self.rendered()
        expected_plan = Decimal('82.85') * 12 + Decimal('39.99') + Decimal('14.00') + Decimal('1.00') * 11
        self.assertEqual(expected_plan, Decimal('1059.19'))
        for output in [data['text'], data.get('label', '')]:
            for value in ['Oct 2026 to Sep 2027', 'Oct 2025 to Sep 2026', '€1,059.19', '€664.74', 'Incomplete', '3 months unavailable', 'September is in progress']:
                self.assertIn(value, output)
            self.assertNotIn('%', output)
        # WC-04 (design audit 2026-10-14): an incomplete history is two figures with date ranges, not two lines whose gap reads as a saving.
        self.assertFalse(data['chart'])
        self.assertIn('Planned€1,059.19Oct 2026 to Sep 2027', data['text'])
        self.assertIn('Recorded subtotal€664.74Oct 2025 to Sep 2026', data['text'])
        self.assertNotIn('Month 1', data['text'])
        self.assertNotIn('€103.91 more', data['text'])

    def test_a_complete_history_draws_both_lines_with_no_month_numbers(self):
        months = ['2025-10', '2025-11', '2025-12'] + ['2026-%02d' % m for m in range(1, 9)]
        fill = ';'.join("RV_HISTORY['%s']='80.00'" % m for m in months) + '; TODAY.d=30'
        data = self.rendered(fill)
        self.assertTrue(data['chart'])
        self.assertEqual(data['plannedPath'].count('L'), 11)
        self.assertEqual(data['historyPath'].count('L'), 11)
        self.assertNotIn('Month 1', data['text'])
        self.assertNotIn('Incomplete', data['text'])

    def test_historical_spending_uses_recorded_amounts_not_current_price_terms(self):
        data = self.rendered("PLANNED.find(x=>x.n==='Netflix').v=19.99")
        self.assertIn('Recorded subtotal€664.74', data['text'])
        data = self.rendered("RECORDED.push({id:'additional-subscription-expense',space:'personal',cur:'EUR',kind:'expense',accepted:true,d:24,n:'Additional service',c:'subs',v:10,a:'Everyday'})")
        self.assertIn('Recorded subtotal€674.74', data['text'])
        self.assertIn('Planned€1,059.19', data['text'])

    def test_missing_and_zero_history_remain_distinct(self):
        data = self.rendered("RV_HISTORY['2026-01']=null; RV_HISTORY['2026-02']='0.00'")
        self.assertIn('4 months unavailable', data['text'])
        self.assertIn('Recorded subtotal€548.99', data['text'])
        self.assertNotIn('NaN', data['text'])
        self.assertNotIn('%', data['text'])
