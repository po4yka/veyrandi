"""Optional fields of the life and capital forms of the root mockup (DESIGN.md section 6: required fields first, optional details stay editable). For every form, the fields under "More options" must be accepted blank by the plan function that saves the form, and every other field must be required (a blank value is rejected) or always filled by default."""
import unittest

from test_root_mockup_p1 import browser

# One entry per form: kind, rec (open it on the first record of the kind), the action, setup (returns the creation arguments, or prepares an existing source record), and over, the values that make the form valid with every optional field blank.
FORMS = r"""[
 {kind: 'goal', over: {name: 'Bike', target: '100.00'}},
 {kind: 'goal', rec: true, action: 'contribute', over: {amount: '10.00'}},
 {kind: 'goal', rec: true, action: 'withdraw', over: {amount: '1.00'}},
 {kind: 'goal', rec: true, action: 'reverse', setup: () => ['goal', 'emergency', 'contribute', {amount: '10.00'}], over: (g) => ({entry: g.history.find((h) => !h.reversed).id, reason: 'x'})},
 {kind: 'debt', over: {name: 'Loan', principal: '100.00'}},
 {kind: 'debt', rec: true, action: 'pay', over: {principalPay: '10.00'}},
 {kind: 'debt', rec: true, action: 'waive', over: {principalPay: '10.00', reason: 'x'}},
 {kind: 'debt', rec: true, action: 'terms', over: {}},
 {kind: 'debt', rec: true, action: 'reverse', setup: () => ['debt', 'lf-family', 'pay', {principalPay: '10.00'}], over: (g) => ({entry: g.settlements.find((h) => !h.reversed).id, reason: 'x'})},
 {kind: 'debt', rec: true, action: 'payoff', over: {budget: '1000.00'}},
 {kind: 'debt', rec: true, action: 'fee', over: {amount: '5.00'}},
 {kind: 'position', over: {name: 'Fund X'}},
 {kind: 'position', rec: true, action: 'buy', over: {quantity: '1', price: '10'}},
 {kind: 'position', rec: true, action: 'sell', over: {quantity: '1', price: '10'}},
 {kind: 'position', rec: true, action: 'split', over: {numerator: '2', reason: 'x'}},
 {kind: 'position', rec: true, action: 'adjust', over: {quantity: '5', reason: 'x'}},
 {kind: 'position', rec: true, action: 'distribution', over: {amount: '1.00'}},
 {kind: 'position', rec: true, action: 'quote', over: {price: '10', source: 'Broker'}},
 {kind: 'position', rec: true, action: 'reverse', setup: () => ['position', lfRows('position')[0].id, 'buy', {quantity: '1', price: '10'}], over: (g) => ({entry: g.events.find((h) => !h.reversed).id, reason: 'x'})},
 {kind: 'position', rec: true, action: 'growth', over: {source: 'Assumption', starting: '100.00'}},
 {kind: 'asset', over: {name: 'Car', value: '1000.00', source: 'Dealer'}},
 {kind: 'asset', rec: true, action: 'growth', setup: () => ['asset', '', '', {name: 'Car', value: '1000.00', source: 'Dealer'}], over: {source: 'Assumption', starting: '100.00'}},
 {kind: 'job', over: {name: 'Cafe'}},
 {kind: 'job', rec: true, action: 'shift', over: {}},
 {kind: 'job', rec: true, action: 'payterms', over: {}},
 {kind: 'job', rec: true, action: 'receipt', over: {amount: '10.00'}},
 {kind: 'job', rec: true, action: 'hours', over: {price: '10.00'}},
 {kind: 'business', over: {name: 'Studio'}},
 {kind: 'business', rec: true, action: 'client', setup: () => ['business', '', '', {name: 'Studio'}], over: {clientName: 'Acme'}},
 {kind: 'business', rec: true, action: 'invoice', over: {title: 'Inv', amount: '10.00'}},
 {kind: 'business', rec: true, action: 'actual', over: {amount: '10.00'}},
 {kind: 'business', rec: true, action: 'link', setup: () => { D.ledger.find((r) => r.id === 'salary').kind = 'income'; }, over: {amount: '1.00', actual: 'salary'}}, /* the seeded ledger has no kind; the link needs a typed source record */
 {kind: 'list', over: {name: 'Shop'}},
 {kind: 'list', rec: true, action: 'item', setup: () => ['list', '', '', {name: 'Shop'}], over: {itemName: 'Milk'}},
 {kind: 'list', rec: true, action: 'review', over: {amount: '10.00'}},
 {kind: 'habit', over: {name: 'Coffee'}},
 {kind: 'habit', rec: true, action: 'occurrence', setup: () => ['habit', '', '', {name: 'Coffee'}], over: {}},
 {kind: 'item', over: {name: 'Laptop'}}
]"""

SCRIPT = r"""
run(`
  const forms = __FORMS__;
  const draftOf = (kind, id, action, over) => {
    const def = LF.defs[kind], rec = id && lfGet(kind, id);
    const form = action ? def.actionForm(rec, action) : rec ? def.editForm(rec) : def.blank();
    Object.assign(form, typeof over === 'function' ? over(rec) : over);
    const d = {key: lfKey(), kind, id: id || '', action: action || '', form, phase: 'form', token: 't', stamp: '', fail: '', approved: false};
    LF.draft = d;
    return {d, fields: action ? def.actionFields(action, form, d) : def.fields};
  };
  const ids = (s) => [...s.matchAll(/for="lf-(\\w+)"/g)].map((m) => m[1]);
  const result = [];
  let inspection, formSetup;
  const beginInspection = (f) => {
    const id = f.rec ? lfRows(f.kind)[0].id : '';
    inspection = {f, id, name: f.kind + ':' + (f.action || (id ? 'edit' : 'new'))};
  };
  const inspectBase = () => {
    const d = inspection.valid.d;
    LF.draft = d; /* the option lists of some fields read the open draft */
    inspection.row = {name: inspection.name, base: lfPlan(d).error || '', fields: []};
    inspection.optional = lfOptionalIds(d);
  };
  const inspectField = (index) => {
    const {valid, defaults, row, optional} = inspection, d = valid.d;
    const [fid, label, kind, options] = valid.fields[index];
    const kept = d.form[fid]; d.form[fid] = '';
    const blank = lfPlan(d); d.form[fid] = kept;
    const list = typeof options === 'function' ? options(d.form) : options;
    row.fields.push({id: fid, more: r2fIsOptional(fid, label, optional), blankOk: !blank.error, defaultBlank: defaults[fid] === '' || defaults[fid] == null, blankable: kind !== 'select' || !!(list || []).some(([v]) => v === '')});
  };
  const inspectDrawnForm = () => {
    const html = document.querySelector('[role="dialog"]').innerHTML, at = html.indexOf('More options'), row = inspection.row;
    row.shownMain = ids(at < 0 ? html : html.slice(0, at)); row.shownMore = at < 0 ? [] : ids(html.slice(at));
  };
`);
// Keep one shared page, but give each existing action or field check its own unchanged VM budget.
for (let index = 0; index < run("forms.length"); index++) {
  run(`formSetup = forms[${index}].setup?.() || null`);
  if (run("formSetup !== null")) {
    run("lfOpen(formSetup[0], formSetup[1], formSetup[2], null, formSetup[3])");
    run("lfReview()");
    run("lfApply()");
    run("closeSheet(true)");
  }
  run(`beginInspection(forms[${index}])`);
  run("inspection.defaults = draftOf(inspection.f.kind, inspection.id, inspection.f.action, {}).d.form");
  run("inspection.valid = draftOf(inspection.f.kind, inspection.id, inspection.f.action, inspection.f.over)");
  run("inspectBase()");
  for (let field = 0; field < run("inspection.valid.fields.length"); field++) run(`inspectField(${field})`);
  run("lfOpen(inspection.f.kind, inspection.id, inspection.f.action || '', null, typeof inspection.f.over === 'function' ? inspection.f.over(inspection.id && lfGet(inspection.f.kind, inspection.id)) : inspection.f.over)");
  run("inspectDrawnForm()");
  run("closeSheet(true)");
  run("LF.draft = null; result.push(inspection.row)");
}
console.log(run("JSON.stringify(result)"));
"""


class OptionalFieldTests(unittest.TestCase):
    rows = None

    @classmethod
    def setUpClass(cls):
        cls.rows = browser(SCRIPT.replace('__FORMS__', FORMS))

    def test_the_sweep_reaches_every_form_with_a_valid_draft(self):
        self.assertGreaterEqual(len(self.rows), 38)
        self.assertEqual({row['name']: row['base'] for row in self.rows if row['base']}, {}, 'a fixture is not a valid draft')

    def test_a_field_under_more_options_is_accepted_blank_by_the_save_path(self):
        hidden_required = {row['name']: [f['id'] for f in row['fields'] if f['more'] and not f['blankOk']] for row in self.rows}
        self.assertEqual({k: v for k, v in hidden_required.items() if v}, {}, 'required but hidden under More options')

    def test_a_field_outside_more_options_is_required_or_always_filled_by_default(self):
        shown_required = {row['name']: [f['id'] for f in row['fields'] if not f['more'] and f['blankOk'] and f['blankable'] and f['defaultBlank']] for row in self.rows}
        self.assertEqual({k: v for k, v in shown_required.items() if v}, {}, 'optional but shown as required')

    def test_the_drawn_form_puts_exactly_the_optional_fields_under_more_options(self):
        for row in self.rows:
            with self.subTest(form=row['name']):
                self.assertEqual(row['shownMain'], [f['id'] for f in row['fields'] if not f['more']], 'the first group holds the other fields, in order')
                self.assertEqual(row['shownMore'], [f['id'] for f in row['fields'] if f['more']], 'More options holds the optional fields, in order')

    def test_every_comparison_input_of_the_work_time_form_is_filled_by_default_and_none_is_optional(self):
        data = browser("""
run("S.screen='analytics'; render(); wbOpen()");
const html = q('[role="dialog"]').innerHTML, ids = [...html.matchAll(/for="wb-(\\w+)"/g)].map((m) => m[1]);
const defaults = run("JSON.stringify(wbDefault())");
console.log(JSON.stringify({ids, defaults: JSON.parse(defaults), more: html.includes('More options')}));
""")
        self.assertGreaterEqual(len(data['ids']), 5)
        self.assertEqual([i for i in data['ids'] if data['defaults'].get(i, '') == ''], [], 'a comparison input without a default value')
        self.assertFalse(data['more'], 'every comparison input is a required choice with a default, so none sits under More options')


if __name__ == '__main__':
    unittest.main()
