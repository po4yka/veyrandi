"""Subscription checks suggest candidates; they do not establish paid charges."""
import json
import subprocess
import unittest

from test_root_mockup_sub_track import sb, SEC
from test_upcoming_mockup_subscriptions import ROOT, MOCKUP, RUNTIME


class RootCandidateTests(unittest.TestCase):
    def test_candidate_copy_does_not_claim_payment_or_duplicate_charge(self):
        data = sb(SEC + """
run("selectReviewScenario('sub-issues')"); review();
console.log(JSON.stringify({text: sec('Checked against records')}));
""")
        self.assertIn('Matching record found', data['text'])
        self.assertIn('Possible match €27.90, €3.00 more than planned', data['text'])
        self.assertIn('2 possible records: 22 Sep, 23 Sep', data['text'])
        self.assertNotIn('Paid', data['text'])
        self.assertNotIn('Charged', data['text'])
        self.assertNotIn('within 3 days', data['text'], 'no rule footer (simplicity standard)')
        self.assertIn('Possible match', data['text'], 'the row states that the match is not confirmed')

    def test_currency_space_kind_and_existing_subscription_links_control_eligibility(self):
        data = sb(SEC + """
const cases = [
 {cur:'USD', curMinor:-2490}, {space:'work'}, {kind:'transfer'},
 {planId:'another-plan', planDate:'2026-09-02'}, {link:true},
 {date:'2026-09-06'}, {date:'2026-09-05'}
];
const results = [];
for (let i=0; i<cases.length; i++) {
 const record = {id:'candidate', title:'Internet', date:'2026-09-02', account:'Everyday', category:'subs', amountMinor:-2490, ...cases[i]};
 run('D.monthActual=['+JSON.stringify(record)+']; OCC.links=[];');
 if (record.link) run("OCC.links.push({id:'active-link',rec:'candidate',planId:'another-plan',key:'another-plan:2026-09-02',eur:2490})");
 review(); results.push(qa('[aria-label="Checked against records"] .row-main').find(x=>x.dataset.title==='Internet').dataset.description);
}
console.log(JSON.stringify(results));
""")
        self.assertEqual(data[:6], ['Planned 2 Sep · No matching record found'] * 6)
        self.assertEqual(data[6], 'Planned 2 Sep · Matching record found')

    def test_counterparty_and_native_currency_do_not_depend_on_conversion(self):
        data = sb(SEC + """
run("const candidateSub=subByName('Internet'); candidateSub.counterparty='merchant-a'; candidateSub.terms[0].cur='GEL'; candidateSub.terms[0].minor=1000; D.rateGEL=null;");
run("D.monthActual=[{id:'native-charge',title:'Another payee label',counterparty:'merchant-b',date:'2026-09-02',account:'Everyday',category:'subs',amountMinor:-350,cur:'GEL',curMinor:-1000}]");
review(); const wrong=qa('[aria-label="Checked against records"] .row-main').find(x=>x.dataset.title==='Internet')?.dataset.description;
run("D.monthActual[0].counterparty='merchant-a'"); review(); const row=qa('[aria-label="Checked against records"] .row-main').find(x=>x.dataset.title==='Internet');
console.log(JSON.stringify({wrong,matched:row?.dataset.description,value:row?.dataset.value}));
""")
        self.assertEqual(data.get('wrong'), 'Planned 2 Sep · No matching record found')
        self.assertEqual(data.get('matched'), 'Planned 2 Sep · Matching record found')
        self.assertIn('10.00', data.get('value', ''))

    def test_one_record_cannot_satisfy_two_slots(self):
        data = sb(SEC + """
run("SUB.items.personal=[{...subByName('Internet')},{...subByName('Internet'),id:'internet-second'}]; D.monthActual=[{id:'one',title:'Internet',date:'2026-09-02',account:'Everyday',category:'subs',amountMinor:-2490}]");
review(); console.log(JSON.stringify(qa('[aria-label="Checked against records"] .row-main').map(x=>x.dataset.description)));
""")
        self.assertEqual(data.count('Planned 2 Sep · Matching record found'), 1)
        self.assertEqual(data.count('Planned 2 Sep · No matching record found'), 1)


class CalendarCandidateTests(unittest.TestCase):
    def run_js(self, script):
        source = "const {loadMockup}=require('./tools/tests/mockup_runtime.cjs'); const app=loadMockup(process.argv[1]); " + RUNTIME + script
        result = subprocess.run(['node', '-e', source, str(MOCKUP)], cwd=ROOT, capture_output=True, text=True, timeout=20)
        self.assertEqual(result.returncode, 0, result.stderr)
        return json.loads(result.stdout)

    def test_candidate_and_ambiguity_copy_after_opening_review(self):
        data = self.run_js("""
app.run("RECORDED.push({...RECORDED.find(r=>r.n==='Netflix'),id:'second-netflix',d:23}); S.view='planned';render()");
q('[data-rv-open="review"]').click();
console.log(JSON.stringify(q('.rv-sheet [aria-label="Checked against records"]').textContent));
""")
        self.assertNotIn('Matching record found', data, 'WC-25: a matched subscription has no row; the section header says it once')
        self.assertIn('2 possible records: 22 Sep, 23 Sep', data)
        self.assertNotIn('Paid', data)
        self.assertNotIn('Charged', data)
        self.assertNotIn('within 3 days', data, 'no rule footer (simplicity standard)')
        self.assertIn('possible records', data, 'the row states that the match is not confirmed')

    def test_currency_space_and_linked_candidates_are_excluded(self):
        data = self.run_js("""
const output=[];
for (const patch of [{cur:'USD'},{space:'work'},{kind:'transfer'},{accepted:false},{planId:'another-plan'},{d:6},{d:5}]) {
 app.run('RECORDED.splice(0,RECORDED.length,{id:"candidate",d:2,n:"Internet",c:"subs",v:24.90,a:"Everyday",space:"personal",cur:"EUR",kind:"expense",accepted:true,...'+JSON.stringify(patch)+'}); RV.open="review";render()');
 output.push(q('.rv-sheet [aria-label="Checked against records"]').textContent.includes('InternetPlanned 2 Sep · No matching record found'));
}
app.run('RV_LINKS.push({recordId:"candidate",planId:"another-plan"});render()');
output.push(q('.rv-sheet [aria-label="Checked against records"]').textContent.includes('InternetPlanned 2 Sep · No matching record found'));
console.log(JSON.stringify(output));
""")
        # WC-25: only a subscription without a match has a row, so the eligible case (d:5) has none and every excluded case shows the missing match
        self.assertEqual(data, [True, True, True, True, True, True, False, True])
