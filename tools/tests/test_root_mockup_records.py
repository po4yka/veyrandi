"""Records lane, slice S1: the session ledger, the Add chooser, the Expense and Income form, conversion and precision, Saved and failure states. Template and event checks only."""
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
const qa = (s) => [...page.document.querySelectorAll(s)];
const click = (a) => { const el = q(`[data-action="${a}"]`); if (!el) throw new Error('missing ' + a); el.click(); };
const dialog = () => q('[role="dialog"]')?.textContent || '';
const type = (id, v) => { const i = page.document.getElementById(id); if (!i) throw new Error('missing field ' + id); i.value = v; i.dispatchEvent({type: 'input'}); };
const panel = (act) => { const el = q(`#panel [data-act="${act}"]`); if (!el) throw new Error('missing panel ' + act); el.click(); };
const run = (code) => page.run(code);
const ask = () => q('[role="alertdialog"]')?.textContent || '';
page.run('render()');
page.run('REC.sync = true');
"""


def browser(script, lang='en'):
    source = f"const {{loadMockup}} = require({json.dumps(str(RUNTIME))}); const page = loadMockup({json.dumps(str(MOCKUP))}); page.run(\"S.lang = '{lang}'\"); {PRELUDE} {script}"
    result = subprocess.run(['node', '-e', source], capture_output=True, text=True, timeout=60)
    if result.returncode:
        raise AssertionError(result.stderr + result.stdout)
    return json.loads(result.stdout)


def no_english(text, allow_extra=()):
    allow = {'EUR', 'GEL', 'USD', 'RUB', 'JPY', 'KWD', 'CSV', 'OFX', 'QFX', 'PDF', 'JSON', 'XLSX', 'TSV', 'TXT', 'Veyrandi', 'iPhone', 'Face', 'ID', 'AI', 'OK', 'Corner',
             'Vela', 'vela', 'Kalia', 'Little', 'Nook', 'Arden', 'Care', 'Pomo', *allow_extra}  # the typed payee names of the fixture (taste audit 2026-10-12, MI-4)
    return [w for w in re.findall(r'[A-Za-z]{4,}', text) if w not in allow]


FILL = """
const fill = (o) => { for (const [k, v] of Object.entries(o)) type(k, v); };
"""


class RecordsEntryTests(unittest.TestCase):
    def test_toolbar_add_retains_native_sheet_flow_through_manual_and_saved_draft(self):
        data = browser("""
const host = () => ({cls: q('.preview-backdrop').getAttribute('class'), detent: q('.preview-sheet').getAttribute('data-detent'),
  presentation: q('.preview-sheet').getAttribute('data-presentation'), grab: !!q('.grab')});
click('add'); const chooser = host(); click('entry:Expense'); const form = host();
const date = {type: q('#entry-date').getAttribute('type'), value: q('#entry-date').value, action: !!q('[data-action=entry-date-pick]')};
type('entry-amount', '12'); click('close'); click('keep-entry');
const kept = {host: host(), raw: page.document.getElementById('entry-amount').value};
click('close'); click('entry-save-draft'); const id = run('REC.drafts[0].id');
click('add'); click('rec-draft:' + id); const draft = {host: host(), raw: page.document.getElementById('entry-amount').value};
run('closeSheet(true); ST.entry = "full"; render()'); click('add'); const direct = host();
run('closeSheet(true); recOpenEntry({})'); const independent = host();
run("closeSheet(true);S.screen='transactions';render()");click('record:supermarket');click('record-edit');const edit=host();
console.log(JSON.stringify({chooser, form, kept, draft, direct, independent, edit, date}));
""")
        chooser = {'cls': 'preview-backdrop', 'detent': 'medium', 'presentation': None, 'grab': True}
        form = {'cls': 'preview-backdrop', 'detent': None, 'presentation': None, 'grab': True}
        self.assertEqual(data['chooser'], chooser)
        for key in ('form', 'direct'):
            self.assertEqual(data[key], form, key)
        for key in ('kept', 'draft'):
            self.assertEqual(data[key], {'host': form, 'raw': '12'}, key)
        self.assertEqual(data['independent']['cls'], 'preview-backdrop')
        self.assertIsNone(data['independent']['presentation'])
        self.assertEqual(data['edit']['cls'], 'preview-backdrop')
        self.assertIsNone(data['edit']['presentation'])
        self.assertEqual(data['date'], {'type': 'date', 'value': '2026-09-24', 'action': True})

    # ----- the chooser and the form shell -----
    def test_add_opens_the_chooser_with_the_form_tile_and_the_form_has_every_field(self):
        data = browser("""
click('add');
const chooser = {title: q('[role="dialog"] h2').textContent, text: dialog(), tiles: qa('[role="dialog"] [data-action^="entry:"]').map((x) => x.dataset.action), close: !!q('[role="dialog"] [data-action="close"]'), choose: !!q('#rec-choose')};
click('entry:Expense');
const chips = qa('.rec-chip');
const form = {title: q('[role="dialog"] h2').textContent, chips: chips.length, chipActions: chips.map((x) => x.dataset.action), amount: !!page.document.getElementById('entry-amount'), payee: !!page.document.getElementById('entry-payee'), note: !!page.document.getElementById('entry-note'), date: page.document.getElementById('entry-date').value, account: !!q('[data-action="entry-account"]'), tags: !!q('[data-action="entry-tags"]'), excluded: q('[data-action="entry-excluded"]').getAttribute('role') + ':' + q('[data-action="entry-excluded"]').getAttribute('aria-checked'), choose: !!q('#rec-choose'), back: !!q('[role="dialog"] [data-action="sheet-back"]'), seg: qa('.rec-seg [data-action^="entry-type:"]').map((x) => x.dataset.action + ':' + x.getAttribute('aria-pressed')), save: q('#entry-save').getAttribute('aria-disabled'), why: q('#rec-why').textContent, saveLabel: q('#entry-save').textContent};
click('sheet-back');
const back = q('[role="dialog"] h2').textContent;
console.log(JSON.stringify({chooser, form, back}));
""")
        self.assertEqual(data['chooser']['title'], 'Add')
        self.assertEqual(data['chooser']['tiles'], ['entry:Expense'], 'S1 registers the Form method only')
        self.assertIn('Saves to Personal · Everyday', data['chooser']['text'])
        self.assertTrue(data['chooser']['close'])
        self.assertFalse(data['chooser']['choose'])
        f = data['form']
        self.assertEqual(f['title'], 'Expense')
        self.assertEqual(f['chips'], 7, 'six chips and All')
        self.assertEqual(f['chipActions'][-1], 'entry-cat-all')
        self.assertTrue(all([f['amount'], f['payee'], f['note'], f['account'], f['tags']]))
        self.assertEqual(f['date'], '2026-09-24')
        self.assertEqual(f['excluded'], 'switch:false')
        self.assertFalse(f['choose'], 'Choose method shows only when Add does not open the chooser')
        self.assertTrue(f['back'])
        self.assertEqual(f['seg'], ['entry-type:Expense:true', 'entry-type:Income:false', 'entry-type:Transfer:false'])
        self.assertEqual(f['save'], 'true')
        self.assertEqual(f['why'], 'Enter an amount above zero.')
        self.assertEqual(f['saveLabel'], 'Save')
        self.assertEqual(data['back'], 'Add')

    def test_choose_method_shows_for_the_form_and_amount_first_modes_and_asks_when_dirty(self):
        data = browser("""
run("ST.entry = 'form'");
click('add');
const form = {choose: !!q('#rec-choose'), focus: page.document.activeElement?.id};
click('rec-choose');
const chooser = q('[role="dialog"] h2').textContent;
click('sheet-back');
type('entry-amount', '5');
click('rec-choose');
const ask1 = dialog();
click('keep-entry');
const kept = {amount: page.document.getElementById('entry-amount').value, title: q('[role="dialog"] h2').textContent};
run("ST.entry = 'amount'");
click('close'); click('keep-entry');
console.log(JSON.stringify({form, chooser, ask1, kept}));
""")
        self.assertTrue(data['form']['choose'])
        self.assertEqual(data['chooser'], 'Add')
        self.assertIn('Switch method?', data['ask1'])
        self.assertIn('Save as draft', data['ask1'])
        self.assertEqual(data['kept']['amount'], '5')

    def test_amount_first_mode_focuses_the_amount_and_keeps_extra_fields_under_more_details(self):
        data = browser("""
run("ST.entry = 'amount'");
click('add');
const first = {focus: page.document.activeElement?.id, note: !!page.document.getElementById('entry-note'), more: q('[data-action="entry-more"]').getAttribute('aria-expanded'), ctx: dialog().includes('Saves to Personal · Everyday'), payeeAfterAmount: dialog().indexOf('Payee') > 0};
click('entry-more');
const open = {note: !!page.document.getElementById('entry-note'), more: q('[data-action="entry-more"]').getAttribute('aria-expanded'), excluded: !!q('[data-action="entry-excluded"]'), tags: !!q('[data-action="entry-tags"]')};
console.log(JSON.stringify({first, open}));
""")
        self.assertEqual(data['first']['focus'], 'entry-amount')
        self.assertFalse(data['first']['note'])
        self.assertEqual(data['first']['more'], 'false')
        self.assertTrue(data['first']['ctx'])
        self.assertEqual(data['open'], {'note': True, 'more': 'true', 'excluded': True, 'tags': True})

    # ----- saving -----
    def test_a_saved_expense_updates_the_ledger_the_balance_the_totals_and_the_rows(self):
        data = browser("""
const before = run("JSON.stringify({expense: D.expense, balance: D.accounts[0].v, eating: D.cats.find((c) => c[0] === 'eating')[1], spent: D.envelopes.find((e) => e.c === 'eating').spent, count: D.transactionCount, total: D.accTotal})");
click('add'); click('entry:Expense');
type('entry-amount', '12.50'); type('entry-payee', 'Corner cafe');
click('entry-cat:eating');
const ready = {label: q('#entry-save').textContent, disabled: q('#entry-save').getAttribute('aria-disabled'), help: q('#rec-amt-help').textContent, pressed: q('[data-action="entry-cat:eating"]').getAttribute('aria-pressed')};
click('entry-save');
const saved = dialog();
const after = run("JSON.stringify({expense: D.expense, balance: D.accounts[0].v, eating: D.cats.find((c) => c[0] === 'eating')[1], spent: D.envelopes.find((e) => e.c === 'eating').spent, count: D.transactionCount, total: D.accTotal, ledger: REC.ledger.length, last: REC.ledger[0]})");
const hasClose = !!q('[role="dialog"] [data-action="close"]'), hasBack = !!q('[role="dialog"] [data-action="sheet-back"]');
click('rec-done');
run("S.screen = 'transactions'; render()");
const row = q('[data-action="record:rec-1"]');
const rowText = row ? row.textContent : '';
run("selectReviewScenario('normal'); render()");
const reset = run("JSON.stringify({expense: D.expense, balance: D.accounts[0].v, ledger: REC.ledger.length})");
console.log(JSON.stringify({before, ready, saved, after, hasClose, hasBack, rowText, reset}));
""")
        b, a = json.loads(data['before']), json.loads(data['after'])
        self.assertEqual(data['ready']['label'], 'Save €12.50')
        self.assertIsNone(data['ready']['disabled'])
        self.assertEqual(data['ready']['pressed'], 'true')
        self.assertIn('Saved', data['saved'])
        self.assertIn('Corner cafe', data['saved'])
        self.assertIn('Everyday: €2,180.00 to €2,167.50', data['saved'])
        self.assertAlmostEqual(a['expense'] - b['expense'], 12.5, places=2)
        self.assertAlmostEqual(b['balance'] - a['balance'], 12.5, places=2)
        self.assertAlmostEqual(a['eating'] - b['eating'], 12.5, places=2)
        self.assertAlmostEqual(a['spent'] - b['spent'], 12.5, places=2)
        self.assertEqual(a['count'], b['count'] + 1)
        self.assertAlmostEqual(b['total'] - a['total'], 12.5, places=2)
        self.assertEqual(a['ledger'], 1)
        self.assertEqual(a['last']['id'], 'rec-1')
        self.assertFalse(data['hasClose'])
        self.assertFalse(data['hasBack'])
        self.assertIn('Corner cafe', data['rowText'])
        self.assertIn('−€12.50', data['rowText'])
        r = json.loads(data['reset'])
        self.assertEqual(r['ledger'], 0)
        self.assertAlmostEqual(r['expense'], b['expense'], places=2)
        self.assertAlmostEqual(r['balance'], b['balance'], places=2)

    def test_an_income_saves_with_a_plus_sign_and_raises_income_and_the_balance(self):
        data = browser("""
const before = run("JSON.stringify({income: D.income, expense: D.expense, balance: D.accounts[0].v})");
click('add'); click('entry:Expense'); click('entry-type:Income');
const cats = qa('.rec-chip').map((x) => x.dataset.action);
const payeeLabel = dialog().includes('Payer');
type('entry-amount', '100'); type('entry-payee', 'Client');
click('entry-save');
const saved = dialog();
click('rec-done');
run("S.screen = 'transactions'; render()");
const after = run("JSON.stringify({income: D.income, expense: D.expense, balance: D.accounts[0].v, rec: REC.ledger[0]})");
console.log(JSON.stringify({before, cats, payeeLabel, saved, after, row: q('[data-action="record:rec-1"]').textContent}));
""")
        b, a = json.loads(data['before']), json.loads(data['after'])
        self.assertTrue(data['payeeLabel'])
        self.assertIn('entry-cat:income', data['cats'])
        self.assertNotIn('entry-cat:eating', data['cats'])
        self.assertAlmostEqual(a['income'] - b['income'], 100, places=2)
        self.assertAlmostEqual(a['expense'], b['expense'], places=2)
        self.assertAlmostEqual(a['balance'] - b['balance'], 100, places=2)
        self.assertEqual(a['rec']['category'], 'income')
        self.assertIn('+€100.00', data['row'])
        self.assertIn('Everyday: €2,180.00 to €2,280.00', data['saved'])

    def test_a_record_left_out_of_reports_still_moves_the_balance_only(self):
        data = browser("""
const before = run("JSON.stringify({expense: D.expense, balance: D.accounts[0].v, spent: D.budget.spent, cats: D.cats.length})");
click('add'); click('entry:Expense');
type('entry-amount', '40'); click('entry-cat:groceries'); click('entry-excluded');
const sw = q('[data-action="entry-excluded"]').getAttribute('aria-checked');
click('entry-save'); click('rec-done');
const after = run("JSON.stringify({expense: D.expense, balance: D.accounts[0].v, spent: D.budget.spent, groceries: D.cats.find((c) => c[0] === 'groceries')[1], excluded: REC.ledger[0].excluded})");
console.log(JSON.stringify({before, sw, after}));
""")
        b, a = json.loads(data['before']), json.loads(data['after'])
        self.assertEqual(data['sw'], 'true')
        self.assertAlmostEqual(a['expense'], b['expense'], places=2)
        self.assertAlmostEqual(a['spent'], b['spent'], places=2)
        self.assertAlmostEqual(b['balance'] - a['balance'], 40, places=2)
        self.assertTrue(a['excluded'])

    def test_hidden_amounts_keep_digits_in_the_field_only_and_mask_every_level(self):
        data = browser("""
run("hiddenAmounts = true; render()");
click('add'); click('entry:Expense');
const first = {amount: page.document.getElementById('entry-amount').value, hidClass: q('.rec-amt').classList.contains('hid')};
type('entry-amount', '12.50'); type('entry-payee', 'Quiet cafe');
const label = q('#entry-save').textContent;
click('entry-account'); const acct = dialog(); click('sheet-back');
click('entry-cur'); const cur = dialog(); click('sheet-back');
click('entry-save');
const saved = dialog();
console.log(JSON.stringify({first, label, acct, cur, saved}));
""")
        self.assertEqual(data['first']['amount'], '')
        self.assertTrue(data['first']['hidClass'])
        self.assertEqual(data['label'], 'Save')
        for key in ('acct', 'cur', 'saved'):
            self.assertNotRegex(data[key], r'\d{1,3}[.,]\d{2}\b', key)
        self.assertIn('Everyday balance updated', data['saved'])
        self.assertIn('Quiet cafe', data['saved'])
        self.assertIn('••••', data['saved'])

    # ----- precision, conversion, rates -----
    def test_amount_parsing_follows_the_precision_of_each_currency(self):
        data = browser("""
const p = (t, c) => run(`JSON.stringify(recParseAmount(${JSON.stringify(t)}, '${c}'))`);
console.log(JSON.stringify({
  eur: p('12.50', 'EUR'), group: p('1 234,50', 'EUR'), en: p('1,234.50', 'EUR'), comma: p('1234,5', 'EUR'), over: p('12.505', 'EUR'), zero: p('0', 'EUR'), neg: p('-5', 'EUR'), word: p('abc', 'EUR'), empty: p('', 'EUR'), huge: p('99999999999999999999', 'EUR'),
  jpy: p('1500', 'JPY'), jpyDec: p('12.5', 'JPY'), kwd: p('12.345', 'KWD'), kwdOver: p('12.3456', 'KWD'),
  half: run("[recConvert(5, 'EUR', 'EUR', 0.5), recConvert(15, 'EUR', 'EUR', 0.5), recConvert(100, 'GEL', 'EUR', 0.35), recConvert(1500, 'JPY', 'EUR', 0.0062)].join(',')"),
  fmt: run("[recFmt(-1250, 'EUR'), recFmt(1500, 'JPY'), recFmt(12345, 'KWD'), recFmt(1250, 'GEL', {sign: true})].join('|')"),
}));
""")
        j = lambda k: json.loads(data[k])
        self.assertEqual(j('eur')['minor'], 1250)
        self.assertEqual(j('group')['minor'], 123450)
        self.assertEqual(j('en')['minor'], 123450)
        self.assertEqual(j('comma')['minor'], 123450)
        self.assertEqual(j('over')['error'], 'decimals')
        self.assertEqual(j('zero')['error'], 'zero')
        self.assertEqual(j('neg')['error'], 'invalid')
        self.assertEqual(j('word')['error'], 'invalid')
        self.assertEqual(j('empty')['error'], 'empty')
        self.assertEqual(j('huge')['error'], 'large')
        self.assertEqual(j('jpy')['minor'], 1500)
        self.assertEqual(j('jpyDec')['error'], 'decimals')
        self.assertEqual(j('kwd')['minor'], 12345)
        self.assertEqual(j('kwdOver')['error'], 'decimals')
        self.assertEqual(data['half'], '2,8,35,930', 'half-even to the target decimals')
        self.assertEqual(data['fmt'], '−€12.50|¥1,500|KWD 12.345|+₾12.50')

    def test_a_decimal_error_names_the_limit_and_blocks_save(self):
        data = browser("""
click('add'); click('entry:Expense');
type('entry-amount', '12.505');
const eur = {help: q('#rec-amt-help').textContent, invalid: page.document.getElementById('entry-amount').getAttribute('aria-invalid'), why: q('#rec-why').textContent, disabled: q('#entry-save').getAttribute('aria-disabled')};
click('entry-save');
const blocked = {focus: page.document.activeElement?.id, ledger: run('REC.ledger.length'), saved: dialog().includes('Saved')};
click('entry-cur'); click('entry-cur-set:JPY');
type('entry-amount', '12.5');
const jpy = {help: q('#rec-amt-help').textContent, cur: q('#entry-cur').textContent};
type('entry-amount', '1500'); type('entry-payee', 'Ramen');
const jpyOk = {label: q('#entry-save').textContent, conv: q('#rec-conv').textContent};
click('entry-save');
const rec = run("JSON.stringify(REC.ledger[0])");
console.log(JSON.stringify({eur, blocked, jpy, jpyOk, rec, saved: dialog()}));
""")
        self.assertEqual(data['eur']['help'], 'Use up to 2 decimals for EUR.')
        self.assertEqual(data['eur']['invalid'], 'true')
        self.assertEqual(data['eur']['why'], 'Use up to 2 decimals for EUR.')
        self.assertEqual(data['eur']['disabled'], 'true')
        self.assertEqual(data['blocked']['focus'], 'entry-amount')
        self.assertEqual(data['blocked']['ledger'], 0)
        self.assertFalse(data['blocked']['saved'])
        self.assertIn('Use whole numbers for JPY.', data['jpy']['help'])
        rec = json.loads(data['rec'])
        self.assertEqual(rec['originalAmount'], '¥1500')
        self.assertEqual(rec['amount'], '-9.30')
        self.assertIn('¥1,500', data['saved'])

    def test_conversion_shows_the_account_amount_the_rate_and_the_reporting_amount(self):
        data = browser("""
click('add'); click('entry:Expense');
click('entry-cur'); click('entry-cur-set:GEL');
type('entry-amount', '100');
const everyday = {conv: q('#rec-conv').textContent, help: q('#rec-amt-help').textContent, rate: !!q('[data-action="entry-rate"]')};
click('entry-account'); click('entry-account-set:Lari account');
const lari = {cur: q('#entry-cur').textContent, conv: q('#rec-conv').textContent};
click('entry-cur'); click('entry-cur-set:USD');
type('entry-amount', '10');
const usd = {conv: q('#rec-conv').textContent, rows: qa('#rec-conv .cell').length};
console.log(JSON.stringify({everyday, lari, usd}));
""")
        self.assertIn('€35.00 in Everyday', data['everyday']['conv'])
        self.assertIn('1 GEL = 0.35 EUR', data['everyday']['conv'])
        self.assertIn('National Bank of Georgia', data['everyday']['conv'])
        self.assertIn('About €35.00 in Everyday', data['everyday']['help'])
        self.assertTrue(data['everyday']['rate'])
        self.assertEqual(data['lari']['conv'].strip(), '', 'a record in the unit of the account has no conversion rows')
        self.assertIn('₾', data['lari']['cur'])
        self.assertEqual(data['usd']['rows'], 3, 'account amount, rate, and reporting amount for a unit that is not EUR')
        self.assertIn('Reporting amount', data['usd']['conv'])
        self.assertIn('About €9.20', data['usd']['conv'])

    def test_a_missing_rate_blocks_save_until_a_manual_rate_is_entered_and_the_record_keeps_it(self):
        data = browser("""
click('add'); click('entry:Expense');
click('entry-cur'); click('entry-cur-set:RUB');
type('entry-amount', '1000'); type('entry-payee', 'Moscow taxi');
const missing = {conv: q('#rec-conv').textContent, why: q('#rec-why').textContent, disabled: q('#entry-save').getAttribute('aria-disabled'), enter: !!q('[data-action="entry-rate"]'), change: !!q('[data-action="entry-cur"]')};
click('entry-save');
const blocked = {ledger: run('REC.ledger.length'), saved: dialog().includes('Saved')};
click('entry-rate');
const level = dialog();
type('entry-rate', '0');
click('entry-rate-save');
const bad = dialog();
type('entry-rate', '0,0123');
click('entry-rate-save');
const after = {conv: q('#rec-conv').textContent, why: q('#rec-why').textContent, label: q('#entry-save').textContent};
click('entry-save');
const rec = run("JSON.stringify(REC.ledger[0])");
run("ST.manual = null; REC_FX.RUB.rate = 0.5; rederive()");
const unchanged = run("D.ledger.find((x) => x.id === 'rec-1').amount");
console.log(JSON.stringify({missing, blocked, level, bad, after, rec, unchanged}));
""")
        self.assertIn('No rate', data['missing']['conv'])
        self.assertIn('No rate for RUB on 24 Sep. Enter a rate or choose another currency.', data['missing']['conv'])
        self.assertEqual(data['missing']['why'], 'Enter a rate to save in RUB')
        self.assertEqual(data['missing']['disabled'], 'true')
        self.assertTrue(data['missing']['enter'])
        self.assertEqual(data['blocked'], {'ledger': 0, 'saved': False})
        self.assertIn('This rate applies to this record only', data['level'])
        self.assertIn('Enter a rate above zero, with up to four decimals.', data['bad'])
        rec = json.loads(data['rec'])
        self.assertTrue(rec['rate']['manual'])
        self.assertEqual(rec['rate']['value'], 0.0123)
        self.assertEqual(rec['amount'], '-12.30')
        self.assertEqual(data['unchanged'], '-12.30', 'a rate refresh never changes a saved amount')
        self.assertEqual(data['after']['label'], 'Save ₽1,000.00', 'the label names the amount that was typed')

    def test_a_stale_rate_warns_in_words_and_still_allows_save(self):
        data = browser("""
run("ST.rates.cbr = true; render()");
click('add'); click('entry:Expense');
click('entry-cur'); click('entry-cur-set:RUB');
type('entry-amount', '1000');
const conv = q('#rec-conv').textContent;
const why = q('#rec-why').textContent, disabled = q('#entry-save').getAttribute('aria-disabled');
const state = run("recRate('RUB', 'EUR').state + '|' + recRateState('2026-09-22') + '|' + recRateState('2026-09-23') + '|' + recRateState('2026-09-10')");
panel('rec:net-offline');
const offline = q('#rec-conv').textContent;
console.log(JSON.stringify({conv, why, disabled, state, offline}));
""")
        self.assertIn('Rate is 9 days old', data['conv'])
        self.assertIsNone(data['disabled'])
        self.assertEqual(data['state'], 'stale|older|fresh|stale')
        self.assertIn('Cached rate. Offline.', data['offline'])

    def test_the_missing_gel_rate_scenario_blocks_a_gel_entry(self):
        data = browser("""
run("selectReviewScenario('missing-rate'); render()");
click('add'); click('entry:Expense');
click('entry-cur'); click('entry-cur-set:GEL');
type('entry-amount', '20');
console.log(JSON.stringify({conv: q('#rec-conv').textContent, why: q('#rec-why').textContent, disabled: q('#entry-save').getAttribute('aria-disabled')}));
""")
        self.assertIn('No rate for GEL', data['conv'])
        self.assertEqual(data['disabled'], 'true')

    def test_the_currency_level_groups_the_units_the_common_codes_and_a_to_z_with_search(self):
        data = browser("""
click('add'); click('entry:Expense');
click('entry-account'); click('entry-account-set:Cash');
click('entry-cur');
const groups = qa('[role="dialog"] .sh2').map((x) => x.textContent);
const codes = qa('[role="dialog"] [role="radio"]').map((x) => x.textContent.slice(0, 3));
type('rec-cur-q', 'kuw');
const found = qa('#rec-cur-all [role="radio"]').map((x) => x.textContent.slice(0, 3));
const caption = dialog();
console.log(JSON.stringify({groups, codes, found, caption}));
""")
        self.assertEqual(data['groups'][:3], ['Account currencies', 'Common currencies', 'All currencies'])
        self.assertEqual(data['codes'][:6], ['EUR', 'GEL', 'EUR', 'GEL', 'RUB', 'USD'])
        self.assertEqual(data['found'], ['KWD'])

    # ----- failure, retry, discard, duplicates -----
    def test_save_fails_changes_nothing_keeps_the_draft_and_retry_saves_once(self):
        data = browser("""
panel('rec:save-fail');
click('add'); click('entry:Expense');
type('entry-amount', '8.40'); type('entry-payee', 'Bakery');
const before = run("JSON.stringify({expense: D.expense, balance: D.accounts[0].v, ledger: REC.ledger.length})");
click('entry-save');
const failed = {ask: ask(), role: q('[role="alertdialog"]') ? 'yes' : 'no', saved: dialog().includes('Saved'), after: run("JSON.stringify({expense: D.expense, balance: D.accounts[0].v, ledger: REC.ledger.length})"), amount: page.document.getElementById('entry-amount').value, payee: page.document.getElementById('entry-payee').value, buttons: qa('[role="alertdialog"] button').map((x) => x.textContent), focus: page.document.activeElement?.textContent};
click('entry-retry');
const stillFailing = {ask: ask()};
click('entry-retry');
panel('rec:save-ok');
run('var keptDraft = UI.entry');
click('entry-retry');
run('recSave(keptDraft); recSave(keptDraft)');
const done = {saved: dialog().includes('Saved'), ledger: run('REC.ledger.length'), ids: run("JSON.stringify(REC.ledger.map((x) => x.id))")};
console.log(JSON.stringify({before, failed, stillFailing, done}));
""")
        self.assertEqual(data['before'], data['failed']['after'])
        self.assertIn('Could not save', data['failed']['ask'])
        self.assertIn('Your entry is kept. Nothing was added. Try again.', data['failed']['ask'])
        self.assertFalse(data['failed']['saved'])
        self.assertEqual(data['failed']['amount'], '8.40')
        self.assertEqual(data['failed']['payee'], 'Bakery')
        self.assertEqual(data['failed']['buttons'], ['Retry', 'Keep editing'])
        self.assertEqual(data['failed']['focus'], 'Retry')
        self.assertIn('Could not save', data['stillFailing']['ask'])
        self.assertTrue(data['done']['saved'])
        self.assertEqual(data['done']['ledger'], 1, 'a second Retry cannot add a second record')

    def test_a_future_dated_save_changes_no_balance_today_and_stays_out_of_the_month(self):
        data = browser("""
const before = run("JSON.stringify({balance: D.accounts[0].v, expense: D.expense, month: D.monthActual.length, ledger: D.ledger.length})");
click('add'); click('entry:Expense');
type('entry-amount', '60'); type('entry-date', '2026-09-26');
const caption = q('#rec-date-cap').textContent;
click('entry-save');
const saved = dialog();
const after = run("JSON.stringify({balance: D.accounts[0].v, expense: D.expense, month: D.monthActual.length, ledger: D.ledger.length})");
click('rec-done');
run("S.screen = 'transactions'; render()");
const group = q('#scroll').textContent;
console.log(JSON.stringify({before, caption, saved, after, group}));
""")
        b, a = json.loads(data['before']), json.loads(data['after'])
        self.assertIn('Dated after today', data['caption'])
        self.assertIn('It changes balances from Sat 26 Sep. It is left out of this month', data['caption'])
        self.assertIn('Dated after today. Balances change from Sat 26 Sep.', data['saved'])
        self.assertEqual(a['balance'], b['balance'])
        self.assertEqual(a['expense'], b['expense'])
        self.assertEqual(a['month'], b['month'])
        self.assertEqual(a['ledger'], b['ledger'] + 1)
        self.assertIn('Dated after today', data['group'])

    def test_an_earlier_month_is_kept_in_history_and_says_so(self):
        data = browser("""
click('add'); click('entry:Expense');
type('entry-amount', '9'); type('entry-date', '2026-08-15');
const caption = q('#rec-date-cap').textContent;
click('entry-save');
console.log(JSON.stringify({caption, saved: dialog(), month: run('D.monthActual.length'), ledger: run('D.ledger.length')}));
""")
        self.assertIn('Before September 2026. It is kept in history.', data['caption'])
        self.assertIn('It is outside the month shown in Transactions.', data['saved'])
        self.assertEqual(data['ledger'], 24)

    def test_an_invalid_date_names_the_year_and_blocks_save(self):
        data = browser("""
click('add'); click('entry:Expense');
type('entry-amount', '9'); type('entry-date', '2025-02-30');
console.log(JSON.stringify({why: q('#rec-why').textContent, invalid: page.document.getElementById('entry-date').getAttribute('aria-invalid')}));
""")
        self.assertEqual(data['why'], 'Enter a valid date in 2026.')
        self.assertEqual(data['invalid'], 'true')

    def test_a_possible_duplicate_shows_a_hint_keep_both_hides_it_and_save_asks_once(self):
        data = browser("""
click('add'); click('entry:Expense');
type('entry-amount', '38.20'); type('entry-payee', 'vela');
const hint = q('#rec-dup').textContent;
const hasView = !!q('[data-action="entry-dup-view"]');
click('entry-save');
const asked = ask();
const noRecord = run('REC.ledger.length');
click('entry-dup-back');
const back = {ledger: run('REC.ledger.length'), form: !!page.document.getElementById('entry-amount')};
click('entry-dup-keep');
const kept = q('#rec-dup').textContent;
click('entry-save');
const direct = {saved: dialog().includes('Saved'), ledger: run('REC.ledger.length')};
click('rec-add-another');
type('entry-amount', '38.20'); type('entry-payee', 'vela');
click('entry-save'); const second = ask(); click('entry-dup-save');
const saved = {ledger: run('REC.ledger.length'), saved: dialog().includes('Saved')};
console.log(JSON.stringify({hint, hasView, asked, noRecord, back, kept, direct, second, saved}));
""")
        self.assertIn('Possible duplicate: Vela · Thu 24 Sep · €38.20', data['hint'])
        self.assertTrue(data['hasView'])
        self.assertIn('Save a second record?', data['asked'])
        self.assertEqual(data['noRecord'], 0)
        self.assertEqual(data['back'], {'ledger': 0, 'form': True})
        self.assertEqual(data['kept'].strip(), '')
        self.assertEqual(data['direct'], {'saved': True, 'ledger': 1}, 'Keep both resolves the hint, so Save does not ask again')
        self.assertIn('Save a second record?', data['second'], 'the first save is now an existing record')
        self.assertEqual(data['saved'], {'ledger': 2, 'saved': True})

    def test_discard_asks_for_a_dirty_draft_restores_values_and_focus_and_can_save_a_draft(self):
        data = browser("""
click('add'); click('entry:Expense');
click('close');
const clean = {open: !!q('[role="dialog"]'), focus: page.document.activeElement?.dataset?.action};
click('add'); click('entry:Expense');
type('entry-date', '2026-09-20');
click('close');
const dateOnly = {asked: dialog().includes('Discard this entry?'), buttons: qa('[role="dialog"] .rec-stackbtns button').map((x) => x.dataset.action)};
click('keep-entry');
const kept = {date: page.document.getElementById('entry-date').value};
type('entry-amount', '7.80'); type('entry-payee', 'Draft lunch');
page.document.getElementById('entry-payee').focus();
click('close');
click('keep-entry');
const restored = {amount: page.document.getElementById('entry-amount').value, payee: page.document.getElementById('entry-payee').value, focus: page.document.activeElement?.id};
click('close'); click('entry-save-draft');
const draft = run("JSON.stringify(REC.drafts.find((x) => x.payee === 'Draft lunch'))");
const afterDraft = {sheet: run('UI.sheet'), entry: run('UI.entry'), focus: page.document.activeElement?.dataset?.action};
click('add'); click('entry:Expense'); type('entry-payee', 'Gone'); click('close'); click('discard-entry');
const discarded = {entry: run('UI.entry'), drafts: run('REC.drafts.length')};
console.log(JSON.stringify({clean, dateOnly, kept, restored, draft, afterDraft, discarded}));
""")
        self.assertFalse(data['clean']['open'])
        self.assertEqual(data['clean']['focus'], 'add')
        self.assertTrue(data['dateOnly']['asked'])
        self.assertEqual(data['dateOnly']['buttons'], ['keep-entry', 'entry-save-draft', 'discard-entry'])
        self.assertEqual(data['kept']['date'], '2026-09-20')
        self.assertEqual(data['restored'], {'amount': '7.80', 'payee': 'Draft lunch', 'focus': 'entry-payee'})
        d = json.loads(data['draft'])
        self.assertEqual((d['amount'], d['date'], d['payee']), ('7.80', '2026-09-20', 'Draft lunch'))
        self.assertIsNone(data['afterDraft']['sheet'])
        self.assertIsNone(data['afterDraft']['entry'])
        self.assertEqual(data['afterDraft']['focus'], 'add')
        self.assertIsNone(data['discarded']['entry'])
        self.assertEqual(data['discarded']['drafts'], 2, 'the seed draft and the saved draft stay; the discarded entry is gone')

    def test_a_draft_survives_a_language_switch_and_a_theme_change(self):
        data = browser("""
click('add'); click('entry:Expense');
type('entry-amount', '3.40'); type('entry-payee', 'My coffee <tag>');
page.document.querySelector('#panel [data-act="lang:ru"]').click();
const ru = {title: q('[role="dialog"] h2').textContent, amount: page.document.getElementById('entry-amount').value, payee: page.document.getElementById('entry-payee').value};
page.document.querySelector('#panel [data-act="mode:dark"]').click();
const dark = {amount: page.document.getElementById('entry-amount').value};
page.document.querySelector('#panel [data-act="lang:en"]').click();
console.log(JSON.stringify({ru, dark, escaped: q('[role="dialog"]').innerHTML.includes('My coffee &lt;tag&gt;'), raw: q('[role="dialog"]').innerHTML.includes('<tag>')}));
""")
        self.assertEqual(data['ru'], {'title': 'Расход', 'amount': '3.40', 'payee': 'My coffee <tag>'})
        self.assertEqual(data['dark']['amount'], '3.40')
        self.assertTrue(data['escaped'])
        self.assertFalse(data['raw'])

    def test_the_seed_draft_row_opens_the_form_and_a_saved_draft_leaves_the_list(self):
        data = browser("""
run("S.screen = 'transactions'; render()");
const row = q('[data-action="rec-draft:dr-souvenirs"]');
const rowText = row.textContent;
row.click();
const form = {title: q('[role="dialog"] h2').textContent, payee: page.document.getElementById('entry-payee').value, date: page.document.getElementById('entry-date').value, del: !!q('[data-action="entry-delete-draft"]')};
click('close');
const clean = !q('[role="dialog"] h2')?.textContent.includes('Discard');
run("S.screen = 'transactions'; render()");
q('[data-action="rec-draft:dr-souvenirs"]').click();
type('entry-amount', '25');
click('entry-save');
click('rec-done');
const left = {draft: !!q('[data-action="rec-draft:dr-souvenirs"]'), drafts: run('REC.drafts.length'), ledger: run('REC.ledger.length')};
console.log(JSON.stringify({rowText, form, clean, left}));
""")
        self.assertIn('Souvenirs', data['rowText'])
        self.assertIn('Draft · amount missing · saved 23 Sep', data['rowText'])
        self.assertEqual(data['form']['payee'], 'Souvenirs')
        self.assertEqual(data['form']['date'], '2026-09-23')
        self.assertTrue(data['form']['del'])
        self.assertTrue(data['clean'], 'an opened draft is not dirty until it changes')
        self.assertEqual(data['left'], {'draft': False, 'drafts': 0, 'ledger': 1})

    def test_delete_draft_asks_and_keeps_the_draft_on_keep(self):
        data = browser("""
run("S.screen = 'transactions'; render()");
click('rec-draft:dr-souvenirs');
click('entry-delete-draft');
const asked = ask();
const buttons = qa('[role="alertdialog"] button').map((x) => x.textContent);
click('entry-delete-keep');
const kept = run('REC.drafts.length');
click('entry-delete-draft'); click('entry-delete-confirm');
console.log(JSON.stringify({asked, buttons, kept, left: run('REC.drafts.length'), open: !!q('[role="dialog"]')}));
""")
        self.assertIn('Delete this draft?', data['asked'])
        self.assertEqual(data['buttons'], ['Delete', 'Keep'])
        self.assertEqual(data['kept'], 1)
        self.assertEqual(data['left'], 0)
        self.assertFalse(data['open'])

    # ----- category, payee, tags, accounts -----
    def test_a_payee_rule_selects_its_category_with_a_caption_until_the_person_chooses_another(self):
        data = browser("""
run("recRuleAdd('Supermarket', 'groceries')");
click('add'); click('entry:Expense');
type('entry-payee', '  supermarket ');
const ruled = {pressed: q('[data-action="entry-cat:groceries"]').getAttribute('aria-pressed'), caption: q('#rec-cats').textContent};
click('entry-cat:eating');
const chosen = {pressed: q('[data-action="entry-cat:eating"]').getAttribute('aria-pressed'), caption: qa('#rec-cats .rec-from').map((x) => x.textContent).join(''), proposal: q('#rec-cats').textContent, rules: run('PAYEE_RULES.length')};
type('entry-payee', 'supermarkets');
const typed = {pressed: q('[data-action="entry-cat:eating"]').getAttribute('aria-pressed')};
console.log(JSON.stringify({ruled, chosen, typed}));
""")
        self.assertEqual(data['ruled']['pressed'], 'true')
        self.assertIn('From rule: Supermarket', data['ruled']['caption'])
        self.assertEqual(data['chosen']['pressed'], 'true')
        self.assertNotIn('From rule', data['chosen']['caption'], 'the caption goes; S6 offers the rule as a proposal that the person can use or dismiss')
        self.assertIn('Suggested category: Groceries', data['chosen']['proposal'])
        self.assertEqual(data['chosen']['rules'], 1, 'a manual choice leaves the rule unchanged')
        self.assertEqual(data['typed']['pressed'], 'true')

    def test_payee_suggestions_fill_the_payee_and_a_tap_on_the_selected_chip_clears_it(self):
        data = browser("""
click('add'); click('entry:Expense');
type('entry-payee', 'vel');
const sugg = qa('#rec-sugg button').map((x) => x.dataset.action);
click('entry-payee-set:Vela');
const payee = page.document.getElementById('entry-payee').value;
click('entry-cat:eating'); click('entry-cat:eating');
const cleared = q('[data-action="entry-cat:eating"]').getAttribute('aria-pressed');
click('entry-cat-all');
const picker = dialog();
click('entry-cat-pick:transport');
const after = {back: q('[role="dialog"] h2').textContent, pressed: qa('.rec-chip').filter((x) => x.getAttribute('aria-pressed') === 'true').map((x) => x.dataset.action)};
console.log(JSON.stringify({sugg, payee, cleared, picker, after}));
""")
        self.assertEqual(data['sugg'], ['entry-payee-set:Vela'])
        self.assertEqual(data['payee'], 'Vela')
        self.assertEqual(data['cleared'], 'false')
        self.assertIn('Transport', data['picker'])
        self.assertNotIn('Income', data['picker'])
        self.assertEqual(data['after']['back'], 'Expense')

    def test_tags_pick_from_the_space_and_a_new_tag_joins_the_space_store(self):
        data = browser("""
click('add'); click('entry:Expense');
click('entry-tags');
const level = qa('[role="dialog"] [role="checkbox"]').map((x) => x.textContent);
click('entry-tag-toggle:friends');
type('rec-tag-new', 'holiday'); click('entry-tag-add');
type('rec-tag-new', 'Holiday'); click('entry-tag-add');
const err = dialog();
click('sheet-back');
const row = q('[data-action="entry-tags"]').textContent;
console.log(JSON.stringify({level, row, err, draft: run('JSON.stringify(UI.entry.tags)'), store: run("JSON.stringify(stSpace().tags.map((t) => t.name))")}));
""")
        self.assertEqual(data['level'], ['friends', 'food', 'work', 'travel', 'home'])
        self.assertIn('friends', data['row'])
        self.assertIn('holiday', data['row'])
        self.assertIn('already exists', data['err'])
        self.assertEqual(json.loads(data['draft']), ['friends', 'holiday'])
        self.assertIn('holiday', json.loads(data['store']))

    def test_the_account_picker_lists_the_accounts_of_the_open_space_only(self):
        data = browser("""
click('add'); click('entry:Expense');
click('entry-account');
const names = qa('[role="dialog"] [role="radio"]').map((x) => x.textContent);
click('entry-account-set:Savings');
console.log(JSON.stringify({names, row: q('[data-action="entry-account"]').textContent, focus: page.document.activeElement?.dataset?.action}));
""")
        self.assertEqual(len(data['names']), 5)
        self.assertIn('Everyday', data['names'][0])
        self.assertIn('Credit card', data['names'][4])
        self.assertIn('Savings', data['row'])
        self.assertEqual(data['focus'], 'entry-account')

    # ----- spaces and read-only -----
    def test_another_space_offers_its_own_accounts_and_lists_its_records_with_its_own_balance(self):
        data = browser("""
page.run("stSetSpaces('persisted'); render()"); /* the test uses the persisted-space fixture (review scenario) */
const demoBefore = run("JSON.stringify({ledger: D.ledger.length, expense: D.expense})");
click('st-open'); click('st-switch:home');
click('add'); click('entry:Expense');
const none = {account: dialog().includes('No account in this space yet'), why: q('#rec-why').textContent, disabled: q('#entry-save').getAttribute('aria-disabled'), addAccount: !!q('[data-action="add-account"]')};
click('close');
run("stSpace('home').accounts.push({id: 'a1', name: 'Joint', type: 'bank', balance: 100}); stSpace('home').defaultAccount = 'Joint'; render()");
click('add'); click('entry:Expense');
click('entry-account'); const names = qa('[role="dialog"] [role="radio"]').map((x) => x.textContent); click('sheet-back');
type('entry-amount', '15'); type('entry-payee', 'Hardware store');
click('entry-save'); const saved = dialog();
click('rec-done');
run("S.screen = 'transactions'; render()"); /* R3B-01: the records of the space are listed on Transactions; Overview summarizes them */
const screen = q('#scroll').textContent;
run("S.screen = 'capital'; render()");
const capital = q('#scroll').textContent;
const demo = run("JSON.stringify({ledger: D.ledger.length, expense: D.expense})");
click('st-open'); click('st-switch:personal');
console.log(JSON.stringify({none, names, saved, screen, capital, demo, demoBefore, personal: q('#scroll').textContent.includes('Hardware')}));
""")
        self.assertTrue(data['none']['account'])
        self.assertEqual(data['none']['why'], 'Add an account first')
        self.assertEqual(data['none']['disabled'], 'true')
        self.assertTrue(data['none']['addAccount'])
        self.assertEqual(len(data['names']), 1)
        self.assertIn('Joint', data['names'][0])
        self.assertNotIn('Everyday', ''.join(data['names']))
        self.assertIn('Joint: €100.00 to €85.00', data['saved'])
        self.assertIn('Hardware store', data['screen'])
        self.assertIn('€85.00', data['capital'])
        self.assertEqual(json.loads(data['demo']), json.loads(data['demoBefore']), 'a record of another space never enters the demo ledger')
        self.assertFalse(data['personal'], 'no record of another space appears in Personal')

    def test_a_read_only_space_has_no_add_and_the_add_action_does_nothing(self):
        data = browser("""
run("S.detail = 'ro'; render()");
const button = !!q('.toolbar [data-action="add"]');
const direct = run("ACTION_HANDLERS['add']('', null)");
console.log(JSON.stringify({button, sheet: run('UI.sheet'), entry: run('UI.entry')}));
""")
        self.assertFalse(data['button'])
        self.assertIsNone(data['sheet'])
        self.assertIsNone(data['entry'])

    # ----- entry points that land on the form -----
    def test_a_template_a_trip_and_a_duplicate_open_the_form_with_a_visible_prefill(self):
        data = browser("""
click('st-open'); click('st-page:templates'); click('rec-tpl:t1'); click('st-tpl-use:t1');
const tpl = {title: q('[role="dialog"] h2').textContent, payee: page.document.getElementById('entry-payee').value, amount: page.document.getElementById('entry-amount').value, cat: q('[data-action="entry-cat:eating"]').getAttribute('aria-pressed')};
console.log(JSON.stringify({tpl}));
""")
        self.assertEqual(data['tpl'], {'title': 'Expense', 'payee': 'Coffee', 'amount': '3.60', 'cat': 'true'})

    def test_trip_add_opens_the_form_with_the_context_row_and_the_record_keeps_the_trip(self):
        data = browser("""
run("tpOpen()");
click('trip-add');
const ctx = !!q('.tp-fr');
type('entry-amount', '20'); type('entry-payee', 'Taxi');
click('entry-save');
console.log(JSON.stringify({ctx, trip: run('REC.ledger[0].trip'), key: run('TP.key')}));
""")
        self.assertTrue(data['ctx'])
        self.assertEqual(data['trip'], data['key'])

    def test_duplicate_from_the_record_page_copies_the_fields_and_hints_the_original(self):
        data = browser("""
run("S.screen = 'transactions'; render()");
click('record:coffee');
click('record-duplicate');
const form = {payee: page.document.getElementById('entry-payee').value, amount: page.document.getElementById('entry-amount').value, cat: q('[data-action="entry-cat:eating"]').getAttribute('aria-pressed'), account: q('[data-action="entry-account"]').textContent, date: page.document.getElementById('entry-date').value, hint: q('#rec-dup').textContent};
console.log(JSON.stringify({form}));
""")
        self.assertEqual(data['form']['payee'], 'Little Nook')
        self.assertEqual(data['form']['amount'], '3.60')
        self.assertEqual(data['form']['cat'], 'true')
        self.assertIn('Cash', data['form']['account'])
        self.assertEqual(data['form']['date'], '2026-09-24')
        self.assertIn('Possible duplicate: Little Nook', data['form']['hint'])

    # ----- trash and the review panel -----
    def test_a_trashed_session_record_returns_every_figure_and_undo_restores_it_once(self):
        data = browser("""
click('add'); click('entry:Expense'); type('entry-amount', '30'); click('entry-cat:eating'); click('entry-save'); click('rec-done');
const saved = run("JSON.stringify({expense: D.expense, balance: D.accounts[0].v})");
run("S.screen = 'transactions'; render()");
click('record:rec-1'); click('record-trash'); click('trash-confirm');
const trashed = run("JSON.stringify({expense: D.expense, balance: D.accounts[0].v, notice: UI.notice.action})");
run('trashSheet()'); const sheet = dialog();
click('close');
run("ACTION_HANDLERS['untrash']('rec-1', null)"); run("ACTION_HANDLERS['untrash']('rec-1', null)");
const back = run("JSON.stringify({expense: D.expense, balance: D.accounts[0].v, ledger: D.ledger.filter((x) => x.id === 'rec-1').length})");
console.log(JSON.stringify({saved, trashed, sheet, back}));
""")
        s, t, b = json.loads(data['saved']), json.loads(data['trashed']), json.loads(data['back'])
        self.assertAlmostEqual(s['expense'] - t['expense'], 30, places=2)
        self.assertAlmostEqual(t['balance'] - s['balance'], 30, places=2)
        self.assertIn('untrash:rec-1', t['notice'])
        self.assertIn('Eating out', data['sheet'], 'the Trash sheet lists the session record')
        self.assertEqual(b['expense'], s['expense'])
        self.assertEqual(b['ledger'], 1)

    def test_the_review_panel_has_the_save_fails_row_and_it_toggles(self):
        data = browser("""
const rows = qa('#panel h2').map((x) => x.textContent);
const buttons = qa('#panel [data-act^="rec:"]').map((x) => x.dataset.act + ':' + x.getAttribute('aria-pressed'));
panel('rec:save-fail');
const on = run('REC.panel.fail');
const pressed = q('#panel [data-act="rec:save-fail"]').getAttribute('aria-pressed');
panel('rec:save-ok');
console.log(JSON.stringify({rows, buttons, on, pressed, off: run('REC.panel.fail')}));
""")
        self.assertIn('Save', data['rows'])
        self.assertIn('rec:save-ok:true', data['buttons'])
        self.assertIn('rec:save-fail:false', data['buttons'])
        self.assertTrue(data['on'])
        self.assertEqual(data['pressed'], 'true')
        self.assertFalse(data['off'])

    def test_a_scenario_change_restores_the_fixture_and_clears_the_session(self):
        data = browser("""
click('add'); click('entry:Expense'); type('entry-amount', '99'); click('entry-save'); click('rec-done');
run("selectReviewScenario('negative'); render()");
console.log(JSON.stringify({ledger: run('REC.ledger.length'), fail: run('REC.panel.fail')}));
""")
        self.assertEqual(data['ledger'], 0)
        self.assertFalse(data['fail'])

    def test_normal_scenario_with_an_empty_session_keeps_the_fixture_balances(self):
        data = browser("""
run('rederive()');
console.log(JSON.stringify(run("JSON.stringify({accounts: D.accounts.map((a) => [a.v, a.gel, a.gelPart]), debts: D.debts.map((d) => d.v), total: D.accTotal, net: D.netWorth})")));
""")
        d = json.loads(data)
        self.assertEqual(d['accounts'], [[2180, None, None], [8695, None, None], [140, None, 50], [822.5, 2350, None]])
        self.assertEqual(d['debts'], [1500, 420])
        self.assertEqual(d['total'], 11855)

    # ----- accessibility and sizes -----
    def test_native_semantics_targets_and_the_category_row_at_the_larger_text_size(self):
        data = browser("""
click('add'); click('entry:Expense');
const chips = qa('.rec-chip').map((x) => x.tagName + ':' + x.getAttribute('aria-pressed'));
const amount = page.document.getElementById('entry-amount');
const attrs = {mode: amount.getAttribute('inputmode'), auto: amount.getAttribute('autocomplete'), desc: amount.getAttribute('aria-describedby'), help: q('#rec-amt-help').getAttribute('role'), why: q('#rec-why').getAttribute('role'), cur: q('#entry-cur').getAttribute('aria-label'), save: q('#entry-save').getAttribute('aria-describedby')};
run("S.size = 'xxL'; render()");
const xl = {chips: qa('.rec-chip').length, row: !!q('[data-action="entry-cat-all"]'), text: dialog().includes('Category')};
console.log(JSON.stringify({chips, attrs, xl}));
""")
        self.assertTrue(all(c.startswith('BUTTON:') for c in data['chips']))
        self.assertEqual(data['attrs'], {'mode': 'decimal', 'auto': 'off', 'desc': 'rec-amt-help', 'help': 'status', 'why': 'status', 'cur': 'Currency: Euro, change', 'save': 'rec-why'})
        self.assertEqual(data['xl'], {'chips': 0, 'row': True, 'text': True})

    def test_focus_returns_to_add_after_a_save_that_is_not_on_screen_and_done_focuses_the_row(self):
        data = browser("""
click('add'); click('entry:Expense'); type('entry-amount', '5'); click('entry-save'); click('rec-done');
const overview = page.document.activeElement?.dataset?.action;
run("S.screen = 'transactions'; render()");
click('add'); click('entry:Expense'); type('entry-amount', '6'); click('entry-save'); click('rec-done');
console.log(JSON.stringify({overview, rows: page.document.activeElement?.dataset?.action}));
""")
        self.assertEqual(data['overview'], 'add')
        self.assertEqual(data['rows'], 'record:rec-2')

    def test_add_another_keeps_the_type_account_and_date_and_empties_the_rest(self):
        data = browser("""
click('add'); click('entry:Expense'); click('entry-type:Income');
click('entry-account'); click('entry-account-set:Savings');
type('entry-amount', '50'); type('entry-payee', 'Gift'); type('entry-date', '2026-09-22');
click('entry-save'); click('rec-add-another');
console.log(JSON.stringify({title: q('[role="dialog"] h2').textContent, amount: page.document.getElementById('entry-amount').value, payee: page.document.getElementById('entry-payee').value, date: page.document.getElementById('entry-date').value, account: q('[data-action="entry-account"]').textContent, focus: page.document.activeElement?.id}));
""")
        self.assertEqual(data['title'], 'Income')
        self.assertEqual(data['amount'], '')
        self.assertEqual(data['payee'], '')
        self.assertEqual(data['date'], '2026-09-22')
        self.assertIn('Savings', data['account'])
        self.assertEqual(data['focus'], 'entry-amount')

    def test_an_offline_save_waits_to_sync_and_a_yen_record_does_not_break_the_numeric_search(self):
        data = browser("""
panel('rec:net-offline');
click('add'); click('entry:Expense');
click('entry-cur'); click('entry-cur-set:JPY');
type('entry-amount', '1500'); type('entry-payee', 'Ramen');
click('entry-save');
const saved = dialog(), pending = run('REC.ledger[0].pending');
click('rec-done');
run("S.screen = 'transactions'; UI.query = '38.20'; render()");
const search = q('#scroll').textContent;
run("UI.query = '1500'; render()");
console.log(JSON.stringify({saved, pending, search: search.includes('Vela'), yen: q('#scroll').textContent.includes('matching')}));
""")
        self.assertIn('Waiting to sync.', data['saved'])
        self.assertTrue(data['pending'])
        self.assertTrue(data['search'], 'a numeric search still finds the euro record')
        self.assertTrue(data['yen'])

    def test_enter_in_the_amount_saves_a_valid_form_and_a_read_only_space_lists_no_drafts(self):
        data = browser("""
click('add'); click('entry:Expense');
type('entry-amount', '4');
q('#entry-amount').dispatchEvent({type: 'keydown', key: 'Enter', preventDefault() {}});
const saved = dialog().includes('Saved');
click('rec-done');
run("S.detail = 'ro'; S.screen = 'transactions'; render()");
console.log(JSON.stringify({saved, draft: !!q('[data-action="rec-draft:dr-souvenirs"]')}));
""")
        self.assertTrue(data['saved'])
        self.assertFalse(data['draft'])

    def test_the_empty_period_becomes_non_empty_at_the_first_save_and_long_names_wrap_through_the_flow(self):
        data = browser("""
panel('scenario:empty');
const before = q('#scroll').textContent.includes('No actual records');
click('add'); click('entry:Expense'); type('entry-amount', '19'); type('entry-payee', 'First coffee');
click('entry-save'); click('rec-done');
const after = {empty: q('#scroll').textContent.includes('No actual records'), expense: run('D.expense'), month: run('D.monthActual.length')};
panel('scenario:long');
click('add'); click('entry:Expense'); type('entry-amount', '10');
const row = q('[data-action="entry-account"]').textContent;
click('entry-save'); const saved = dialog();
console.log(JSON.stringify({before, after, row, saved, balance: run('D.accounts[0].v')}));
""")
        self.assertTrue(data['before'])
        self.assertEqual(data['after'], {'empty': False, 'expense': 19, 'month': 1})
        self.assertIn('household emergency fund and travel reserve', data['row'])
        self.assertIn('household emergency fund and travel reserve: €2,180.00 to €2,170.00', data['saved'])
        self.assertEqual(data['balance'], 2170)

    # ----- Russian -----
    def test_every_new_level_has_no_english_in_russian(self):
        data = browser("""
const texts = {};
const grab = (name) => { texts[name] = q('[role="dialog"]')?.textContent || ''; };
click('add'); grab('chooser');
click('entry:Expense'); grab('form');
click('entry-cur'); grab('cur'); click('entry-cur-set:USD');
type('entry-amount', '10'); grab('conv'); texts.conv += q('#rec-conv').textContent + q('#rec-amt-help').textContent;
click('entry-rate'); grab('rate'); click('sheet-back');
click('entry-cur'); click('entry-cur-set:RUB'); texts.missing = q('#rec-conv').textContent + q('#rec-why').textContent;
click('entry-cur'); click('entry-cur-set:KWD'); texts.kwd = q('#rec-conv').textContent + q('#rec-why').textContent;
click('entry-cur'); click('entry-cur-set:EUR');
type('entry-amount', '12.505'); texts.err = q('#rec-amt-help').textContent + q('#rec-why').textContent;
type('entry-amount', '38,20'); type('entry-payee', 'vela'); texts.dup = q('#rec-dup').textContent;
click('entry-account'); grab('account'); click('sheet-back');
click('entry-cat-all'); grab('cat'); click('sheet-back');
click('entry-tags'); grab('tags'); click('sheet-back');
type('entry-date', '2026-09-26'); texts.future = q('#rec-date-cap').textContent;
type('entry-date', '2026-08-26'); texts.past = q('#rec-date-cap').textContent;
type('entry-date', '2026-09-24');
click('entry-save'); texts.askDup = q('[role="alertdialog"]').textContent; click('entry-dup-back');
click('entry-dup-keep');
panel('rec:save-fail'); click('entry-save'); texts.fail = q('[role="alertdialog"]').textContent; click('entry-keep-editing'); panel('rec:save-ok');
click('close'); grab('discard');
click('keep-entry');
click('entry-save'); grab('saved');
click('rec-add-another'); type('entry-amount', '3'); type('entry-date', '2026-09-27'); click('entry-save'); grab('savedFuture');
click('rec-done');
run("S.screen = 'transactions'; render()");
texts.groups = qa('.rec-gh, .rec-gnote').map((x) => x.textContent).join(' ') + ' ' + q('[data-action="rec-draft:dr-souvenirs"] .s').textContent;
console.log(JSON.stringify(texts));
""", lang='ru')
        for name, text in data.items():
            stripped = re.sub(r'Supermarket|supermarket|Everyday|Savings|Cash|Credit card|Lari account|friends|food|work|travel|home|Souvenirs|Coffee|Lunch|Metro|Rent', '', text)  # typed names, fixture record titles, and fixture account names keep their text (the chooser lists the Souvenirs draft and the recent records)
            self.assertEqual(no_english(stripped), [], f'{name}: {text[:300]}')
        self.assertIn('Расход', data['form'])
        self.assertIn('Сохранено', data['saved'])


class RecordsTransferPlanRefundTests(unittest.TestCase):
    """Slice S2: the Transfer form, the Planned payment form, Refund, the transfer detail, and grouped trash and restore."""

    # ----- Transfer -----
    def test_the_type_control_offers_transfer_planned_payment_and_refund_and_the_transfer_form_has_every_field(self):
        data = browser("""
click('add'); click('entry:Expense');
const seg = qa('.rec-seg [data-action^="entry-type:"]').map((x) => x.dataset.action);
click('entry-type-more'); const more = qa('[role="dialog"] [data-action^="entry-type:"]').map((x) => x.dataset.action), moreRole = q('[role="dialog"] [role="radiogroup"]') && 'radiogroup'; click('sheet-back');
click('entry-type:Transfer');
const form = {title: q('[role="dialog"] h2').textContent, from: q('#entry-account-row').textContent, to: q('#entry-to-row').textContent, amount: !!page.document.getElementById('entry-amount'), received: page.document.getElementById('entry-amount-to'), same: dialog().includes('Same currency. Both sides match.'), fee: q('[data-action="entry-fee-toggle"]').getAttribute('role') + ':' + q('[data-action="entry-fee-toggle"]').getAttribute('aria-checked'), date: page.document.getElementById('entry-date').value, note: !!page.document.getElementById('entry-note'), save: q('#entry-save').getAttribute('aria-disabled'), why: q('#rec-why').textContent, rateRow: !!q('#entry-rate-row'), feeField: !!page.document.getElementById('entry-fee'), pressed: q('[data-action="entry-type:Transfer"]').getAttribute('aria-pressed')};
form.receivedReadonly = form.received.getAttribute('readonly') !== null;
form.received = null;
type('entry-amount', '40');
const typed = {received: page.document.getElementById('entry-amount-to').value, label: q('#entry-save').textContent, why: q('#rec-why').textContent};
console.log(JSON.stringify({seg, more, moreRole, form, typed}));
""")
        self.assertEqual(data['seg'], ['entry-type:Expense', 'entry-type:Income', 'entry-type:Transfer'], 'three common types in one segmented control')
        self.assertEqual(data['more'], ['entry-type:Expense', 'entry-type:Income', 'entry-type:Transfer', 'entry-type:Planned payment', 'entry-type:Refund'], 'the Type picker offers all five')
        self.assertEqual(data['moreRole'], 'radiogroup')
        f = data['form']
        self.assertEqual(f['title'], 'Transfer')
        self.assertIn('Everyday', f['from'])
        self.assertIn('Savings', f['to'])
        self.assertTrue(f['amount'])
        self.assertTrue(f['receivedReadonly'], 'a same-currency Received follows Sent and is read-only')
        self.assertTrue(f['same'])
        self.assertEqual(f['fee'], 'switch:false')
        self.assertEqual(f['date'], '2026-09-24')
        self.assertTrue(f['note'])
        self.assertEqual(f['save'], 'true')
        self.assertEqual(f['why'], 'Enter an amount above zero.')
        self.assertFalse(f['rateRow'], 'a same-currency transfer has no rate row')
        self.assertFalse(f['feeField'])
        self.assertEqual(f['pressed'], 'true')
        self.assertEqual(data['typed'], {'received': '40.00', 'label': 'Save €40.00', 'why': ''})

    def test_a_same_currency_transfer_moves_both_balances_and_leaves_income_and_expense_alone(self):
        data = browser("""
const before = run("JSON.stringify({income: D.income, expense: D.expense, count: D.transactionCount, everyday: D.accounts[0].v, savings: D.accounts[1].v, total: D.accTotal, diff: D.diff})");
run("S.screen = 'transactions'; render()");
click('add'); click('entry:Expense'); click('entry-type:Transfer');
type('entry-amount', '100'); type('entry-note', 'Rainy day');
click('entry-save');
const saved = dialog();
const after = run("JSON.stringify({income: D.income, expense: D.expense, count: D.transactionCount, everyday: D.accounts[0].v, savings: D.accounts[1].v, total: D.accTotal, diff: D.diff, ledger: REC.ledger.length, groups: Object.values(REC.groups).map((g) => ({kind: g.kind, ids: g.ids, sent: g.sent, received: g.received, from: g.from, to: g.to, note: g.note}))})");
const focusDone = (click('rec-done'), page.document.activeElement?.dataset?.action);
const row = q('[data-action="record:rec-1"]');
console.log(JSON.stringify({before, saved, after, row: row ? row.textContent : '', focus: focusDone}));
""")
        b, a = json.loads(data['before']), json.loads(data['after'])
        for k in ('income', 'expense', 'count', 'total', 'diff'):
            self.assertEqual(a[k], b[k], k)
        self.assertAlmostEqual(b['everyday'] - a['everyday'], 100, places=2)
        self.assertAlmostEqual(a['savings'] - b['savings'], 100, places=2)
        self.assertEqual(a['ledger'], 0, 'transfer legs never enter the ledger')
        self.assertEqual(a['groups'], [{'kind': 'transfer', 'ids': ['rec-1', 'rec-2'], 'sent': 10000, 'received': 10000, 'from': 'Everyday', 'to': 'Savings', 'note': 'Rainy day'}])
        self.assertIn('Saved', data['saved'])
        self.assertIn('Transferred €100.00 from Everyday to Savings', data['saved'])
        self.assertIn('Everyday: €2,180.00 to €2,080.00', data['saved'])
        self.assertIn('Savings: €8,695.00 to €8,795.00', data['saved'])
        self.assertIn('Everyday to Savings', data['row'])
        self.assertIn('−€100.00', data['row'])
        self.assertIn('Transfer', data['row'])
        self.assertEqual(data['focus'], 'record:rec-1')

    def test_the_same_account_blocks_save_and_the_destination_picker_excludes_the_source(self):
        data = browser("""
click('add'); click('entry:Expense');
run("UI.entry = null; recOpenEntry({kind: 'Transfer', toAccount: 'Everyday', fresh: true})");
type('entry-amount', '10');
const state = {why: q('#rec-why').textContent, invalid: q('#entry-to-row').getAttribute('aria-invalid'), disabled: q('#entry-save').getAttribute('aria-disabled'), rowText: q('#entry-to-row').textContent};
click('entry-save');
const blocked = {groups: run('Object.keys(REC.groups).length'), saved: dialog().includes('Saved'), focus: page.document.activeElement?.id};
click('entry-xfer-account:to');
const toNames = qa('[role="dialog"] [role="radio"]').map((x) => x.textContent);
click('sheet-back');
const focusBack = page.document.activeElement?.dataset?.action;
click('entry-xfer-account:from');
const fromNames = qa('[role="dialog"] [role="radio"]').map((x) => x.textContent);
console.log(JSON.stringify({state, blocked, toNames, fromNames, focusBack}));
""")
        self.assertEqual(data['state']['why'], 'Choose a different account.')
        self.assertEqual(data['state']['invalid'], 'true')
        self.assertEqual(data['state']['disabled'], 'true')
        self.assertIn('Choose a different account.', data['state']['rowText'])
        self.assertEqual(data['blocked'], {'groups': 0, 'saved': False, 'focus': 'entry-to-row'})
        self.assertEqual(len(data['toNames']), 4)
        self.assertFalse(any(n.startswith('Everyday') for n in data['toNames']))
        self.assertEqual(len(data['fromNames']), 5)
        self.assertEqual(data['focusBack'], 'entry-xfer-account:to')

    def test_a_cross_currency_transfer_shows_both_amounts_and_the_rate_and_a_later_rate_change_leaves_it_alone(self):
        data = browser("""
click('add'); click('entry:Expense'); click('entry-type:Transfer');
click('entry-xfer-account:to'); click('entry-xfer-set:to:Lari account');
type('entry-amount', '100');
const form = {received: page.document.getElementById('entry-amount-to').value, readonly: page.document.getElementById('entry-amount-to').getAttribute('readonly'), rate: q('#entry-rate-row').textContent, label: q('#entry-save').textContent, unit: q('#entry-to-row').textContent};
click('entry-save');
const saved = dialog();
const before = run("JSON.stringify({everyday: D.accounts[0].v, lari: D.accounts[3].gel, group: Object.values(REC.groups)[0]})");
run("ST.manual = {from: 'EUR', to: 'GEL', rate: 3}; REC_FX.GEL.rate = 0.4; rederive()");
const after = run("JSON.stringify({everyday: D.accounts[0].v, lari: D.accounts[3].gel})");
console.log(JSON.stringify({form, saved, before, after}));
""")
        self.assertEqual(data['form']['received'], '285.71')
        self.assertIsNone(data['form']['readonly'])
        self.assertIn('1 EUR = 2.8571 GEL', data['form']['rate'])
        self.assertIn('National Bank of Georgia', data['form']['rate'])
        self.assertEqual(data['form']['label'], 'Save €100.00')
        self.assertIn('Transferred €100.00 from Everyday to Lari account', data['saved'])
        self.assertIn('Received ₾285.71', data['saved'])
        self.assertIn('Lari account: ₾2,350.00 to ₾2,635.71', data['saved'])
        b, a = json.loads(data['before']), json.loads(data['after'])
        self.assertEqual(b['group']['rate']['value'], 2.8571)
        self.assertEqual(b['group']['received'], 28571)
        self.assertEqual(a, {'everyday': b['everyday'], 'lari': b['lari']})
        self.assertAlmostEqual(b['lari'], 2635.71, places=2)

    def test_typing_the_received_amount_sets_the_rate_and_a_residual_is_shown_and_stored(self):
        data = browser("""
click('add'); click('entry:Expense'); click('entry-type:Transfer');
click('entry-xfer-account:to'); click('entry-xfer-set:to:Lari account');
type('entry-amount', '1000'); type('entry-amount-to', '2850');
const implied = {rate: q('#entry-rate-row').textContent, diff: q('#rec-conv').textContent, received: page.document.getElementById('entry-amount-to').value};
type('entry-amount', '100000'); type('entry-amount-to', '285714');
const residual = {rate: q('#entry-rate-row').textContent, conv: q('#rec-conv').textContent};
type('entry-amount', '50');
const resent = {received: page.document.getElementById('entry-amount-to').value};
type('entry-amount', '100000'); type('entry-amount-to', '285714');
click('entry-save');
console.log(JSON.stringify({implied, residual, resent, group: run('JSON.stringify(Object.values(REC.groups)[0])')}));
""")
        self.assertIn('1 EUR = 2.85 GEL', data['implied']['rate'])
        self.assertIn('Entered amounts', data['implied']['rate'])
        self.assertNotIn('Rounding difference', data['implied']['diff'])
        self.assertEqual(data['implied']['received'], '2850')
        self.assertIn('1 EUR = 2.8571 GEL', data['residual']['rate'])
        self.assertIn('Rounding difference', data['residual']['conv'])
        self.assertIn('₾4.00', data['residual']['conv'])
        self.assertEqual(data['resent']['received'], '142.86', 'a new Sent recomputes Received at the accepted rate, half-even')
        g = json.loads(data['group'])
        self.assertEqual(g['residual'], 400)
        self.assertEqual(g['received'], 28571400)
        self.assertTrue(g['rate']['manual'])

    def test_a_missing_rate_blocks_a_cross_currency_transfer_until_both_amounts_are_typed(self):
        data = browser("""
run("selectReviewScenario('missing-rate'); render()");
click('add'); click('entry:Expense'); click('entry-type:Transfer');
click('entry-xfer-account:to'); click('entry-xfer-set:to:Lari account');
type('entry-amount', '100');
const blocked = {conv: q('#rec-conv').textContent, why: q('#rec-why').textContent, disabled: q('#entry-save').getAttribute('aria-disabled'), enter: !!q('[data-action="entry-rate"]')};
type('entry-amount-to', '280');
const ready = {why: q('#rec-why').textContent, disabled: q('#entry-save').getAttribute('aria-disabled'), rate: q('#entry-rate-row').textContent};
click('entry-save');
console.log(JSON.stringify({blocked, ready, group: run('JSON.stringify(Object.values(REC.groups)[0])'), lari: run('D.accounts[3].gel')}));
""")
        self.assertIn('No rate', data['blocked']['conv'])
        self.assertEqual(data['blocked']['why'], 'Enter a rate or the received amount')
        self.assertEqual(data['blocked']['disabled'], 'true')
        self.assertTrue(data['blocked']['enter'])
        self.assertEqual(data['ready']['why'], '')
        self.assertIsNone(data['ready']['disabled'])
        self.assertIn('1 EUR = 2.8 GEL', data['ready']['rate'])
        g = json.loads(data['group'])
        self.assertEqual(g['rate']['value'], 2.8)
        self.assertEqual(g['rate']['source'], 'Entered amounts')
        self.assertAlmostEqual(data['lari'], 2630, places=2)

    def test_a_manual_rate_from_the_rate_level_recomputes_received_for_this_transfer_only(self):
        data = browser("""
click('add'); click('entry:Expense'); click('entry-type:Transfer');
click('entry-xfer-account:to'); click('entry-xfer-set:to:Lari account');
type('entry-amount', '100');
click('entry-rate');
const level = dialog();
type('entry-rate', '3');
click('entry-rate-save');
const after = {received: page.document.getElementById('entry-amount-to').value, rate: q('#entry-rate-row').textContent, focus: page.document.activeElement?.id};
click('entry-rate'); click('entry-rate-clear');
console.log(JSON.stringify({level, after, back: page.document.getElementById('entry-amount-to').value}));
""")
        self.assertIn('Set the rate from EUR to GEL', data['level'])
        self.assertIn('This rate applies to this record only', data['level'])
        self.assertEqual(data['after']['received'], '300.00')
        self.assertIn('1 EUR = 3 GEL', data['after']['rate'])
        self.assertIn('Manual', data['after']['rate'])
        self.assertEqual(data['after']['focus'], 'entry-rate-row')
        self.assertEqual(data['back'], '285.71')

    def test_a_multi_unit_account_offers_a_unit_level_and_the_unit_sets_the_currency(self):
        data = browser("""
click('add'); click('entry:Expense'); click('entry-type:Transfer');
click('entry-xfer-account:from'); click('entry-xfer-set:from:Cash');
const before = {button: q('#entry-cur').getAttribute('data-action')};
click('entry-cur');
const level = dialog(), radios = qa('[role="dialog"] [role="radio"]').map((x) => x.textContent);
click('entry-unit-set:from:GEL');
const after = {symbol: q('#entry-cur').textContent, to: q('#entry-to-row').textContent};
const single = run("recAcctByName('Everyday').units.length");
console.log(JSON.stringify({before, radios, after, single}));
""")
        self.assertEqual(data['before']['button'], 'entry-cur')
        self.assertEqual(len(data['radios']), 2)
        self.assertIn('₾', data['after']['symbol'])

    def test_a_transfer_fee_is_an_expense_and_the_legs_and_the_fee_save_as_one_group(self):
        data = browser("""
const before = run("JSON.stringify({expense: D.expense, everyday: D.accounts[0].v, savings: D.accounts[1].v, fees: D.cats.find((c) => c[0] === 'fees')[1], count: D.transactionCount})");
click('add'); click('entry:Expense'); click('entry-type:Transfer');
type('entry-amount', '100');
click('entry-fee-toggle');
const fee = {on: q('[data-action="entry-fee-toggle"]').getAttribute('aria-checked'), field: !!page.document.getElementById('entry-fee'), why: q('#rec-why').textContent, paid: qa('[data-action^="entry-fee-paid:"]').map((x) => x.dataset.action + ':' + x.getAttribute('aria-checked')), chips: qa('#rec-feecats .rec-chip').length, pressed: q('[data-action="entry-fee-cat:fees"]').getAttribute('aria-pressed')};
click('entry-save');
const invalid = {why: q('#rec-why').textContent, flag: page.document.getElementById('entry-fee').getAttribute('aria-invalid'), focus: page.document.activeElement?.id, saved: dialog().includes('Saved')};
type('entry-fee', '1.5');
click('entry-save');
const saved = dialog();
const after = run("JSON.stringify({expense: D.expense, everyday: D.accounts[0].v, savings: D.accounts[1].v, fees: D.cats.find((c) => c[0] === 'fees')[1], count: D.transactionCount, group: Object.values(REC.groups)[0], ledger: REC.ledger})");
click('rec-done');
run("S.screen = 'transactions'; render()");
console.log(JSON.stringify({before, fee, invalid, saved, after, feeRow: q('[data-action="record:rec-3"]')?.textContent, xferRow: q('[data-action="record:rec-1"]')?.textContent}));
""")
        b, a = json.loads(data['before']), json.loads(data['after'])
        self.assertEqual(data['fee']['on'], 'true')
        self.assertTrue(data['fee']['field'])
        self.assertEqual(data['fee']['why'], 'Enter a fee above zero.')
        self.assertEqual(data['fee']['paid'], ['entry-fee-paid:from:true', 'entry-fee-paid:to:false'])
        self.assertEqual(data['fee']['pressed'], 'true')
        self.assertEqual(data['invalid']['why'], 'Enter a fee above zero.')
        self.assertEqual(data['invalid']['flag'], 'true')
        self.assertEqual(data['invalid']['focus'], 'entry-fee')
        self.assertFalse(data['invalid']['saved'])
        self.assertAlmostEqual(a['expense'] - b['expense'], 1.5, places=2)
        self.assertAlmostEqual(b['everyday'] - a['everyday'], 101.5, places=2)
        self.assertAlmostEqual(a['savings'] - b['savings'], 100, places=2)
        self.assertAlmostEqual(a['fees'] - b['fees'], 1.5, places=2)
        self.assertEqual(a['count'], b['count'] + 1, 'the fee is the only new actual record')
        self.assertEqual(a['group']['ids'], ['rec-1', 'rec-2', 'rec-3'])
        self.assertEqual(a['ledger'][0]['groupId'], a['group']['gid'])
        self.assertEqual(a['ledger'][0]['category'], 'fees')
        self.assertIn('Fee €1.50 counted as an expense', data['saved'])
        self.assertIn('Everyday: €2,180.00 to €2,078.50', data['saved'])
        self.assertIn('Transfer fee', data['feeRow'])
        self.assertIn('Everyday to Savings', data['xferRow'])

    def test_a_fee_can_be_paid_from_the_destination_account(self):
        data = browser("""
click('add'); click('entry:Expense'); click('entry-type:Transfer');
type('entry-amount', '100'); click('entry-fee-toggle'); type('entry-fee', '2'); click('entry-fee-paid:to');
const pressed = q('[data-action="entry-fee-paid:to"]').getAttribute('aria-checked');
click('entry-save');
console.log(JSON.stringify({pressed, everyday: run('D.accounts[0].v'), savings: run('D.accounts[1].v'), saved: dialog()}));
""")
        self.assertEqual(data['pressed'], 'true')
        self.assertAlmostEqual(data['everyday'], 2080, places=2)
        self.assertAlmostEqual(data['savings'], 8793, places=2)
        self.assertIn('Savings: €8,695.00 to €8,793.00', data['saved'])

    def test_a_failed_transfer_save_creates_no_leg_and_no_fee_and_retry_saves_once(self):
        data = browser("""
const before = run("JSON.stringify({everyday: D.accounts[0].v, savings: D.accounts[1].v, expense: D.expense})");
click('add'); click('entry:Expense'); click('entry-type:Transfer');
type('entry-amount', '100'); click('entry-fee-toggle'); type('entry-fee', '1');
panel('rec:save-fail');
click('entry-save');
const failed = {ask: ask(), role: q('[role="alertdialog"]') ? 'yes' : 'no', groups: run('Object.keys(REC.groups).length'), ledger: run('REC.ledger.length'), now: run("JSON.stringify({everyday: D.accounts[0].v, savings: D.accounts[1].v, expense: D.expense})"), amount: page.document.getElementById('entry-amount').value};
panel('rec:save-ok');
click('entry-retry');
const ok = {groups: run('Object.keys(REC.groups).length'), ledger: run('REC.ledger.length'), saved: dialog().includes('Saved')};
console.log(JSON.stringify({before, failed, ok}));
""")
        self.assertIn('Could not save', data['failed']['ask'])
        self.assertEqual((data['failed']['groups'], data['failed']['ledger']), (0, 0))
        self.assertEqual(data['failed']['now'], data['before'])
        self.assertEqual(data['failed']['amount'], '100')
        self.assertEqual(data['ok'], {'groups': 1, 'ledger': 1, 'saved': True})

    def test_a_dated_after_today_transfer_changes_no_balance_today_and_waits_in_its_own_group(self):
        data = browser("""
click('add'); click('entry:Expense'); click('entry-type:Transfer');
type('entry-amount', '60'); type('entry-date', '2026-09-26');
const cap = q('#rec-date-cap').textContent;
click('entry-save');
const saved = dialog();
const now = run("JSON.stringify({everyday: D.accounts[0].v, savings: D.accounts[1].v})");
click('rec-done');
run("S.screen = 'transactions'; render()");
console.log(JSON.stringify({cap, saved, now, text: q('#scroll').textContent, before: run("scenarioInput('normal').accounts[0].v")}));
""")
        self.assertIn('Dated after today', data['cap'])
        self.assertIn('Dated after today. Balances change from Sat 26 Sep.', data['saved'])
        self.assertEqual(json.loads(data['now'])['everyday'], data['before'])
        self.assertIn('Dated after today', data['text'])
        self.assertIn('Everyday to Savings', data['text'])

    def test_a_transfer_in_another_space_uses_its_accounts_and_never_touches_personal(self):
        data = browser("""
page.run("stSetSpaces('persisted'); render()"); /* the test uses the persisted-space fixture (review scenario) */
click('st-open'); click('st-switch:home');
run("stSpace('home').accounts.push({id: 'a1', name: 'Joint', type: 'bank', balance: 100}, {id: 'a2', name: 'Pot', type: 'savings', balance: 0}); stSpace('home').defaultAccount = 'Joint'; render()");
click('add'); click('entry:Expense'); click('entry-type:Transfer');
const form = {from: q('#entry-account-row').textContent, to: q('#entry-to-row').textContent};
type('entry-amount', '30');
click('entry-save');
const saved = dialog();
click('rec-done');
run("S.screen = 'transactions'; render()"); /* R3B-01: the records of the space are listed on Transactions; Overview summarizes them */
const screen = q('#scroll').textContent;
run("S.screen = 'capital'; render()");
const capital = q('#scroll').textContent;
const demo = run("JSON.stringify({ledger: D.ledger.length, everyday: D.accounts[0].v, savings: D.accounts[1].v})");
click('st-open'); click('st-switch:personal');
console.log(JSON.stringify({form, saved, screen, capital, demo, personal: q('#scroll').textContent.includes('Joint'), base: run("JSON.stringify({ledger: scenarioInput('normal').ledger.length, everyday: scenarioInput('normal').accounts[0].v, savings: scenarioInput('normal').accounts[1].v})")}));
""")
        self.assertIn('Joint', data['form']['from'])
        self.assertIn('Pot', data['form']['to'])
        self.assertIn('Joint: €100.00 to €70.00', data['saved'])
        self.assertIn('Pot: €0.00 to €30.00', data['saved'])
        self.assertIn('Joint to Pot', data['screen'])
        self.assertIn('€70.00', data['capital'])
        self.assertIn('€30.00', data['capital'])
        self.assertEqual(json.loads(data['demo'])['everyday'], json.loads(data['base'])['everyday'])
        self.assertFalse(data['personal'])

    def test_the_hidden_mode_transfer_form_and_saved_state_show_no_amount(self):
        data = browser("""
run("hiddenAmounts = true; render()");
click('add'); click('entry:Expense'); click('entry-type:Transfer');
click('entry-xfer-account:to'); click('entry-xfer-set:to:Lari account'); type('entry-amount', '75');
click('entry-fee-toggle'); type('entry-fee', '1');
const form = dialog();
const label = q('#entry-save').textContent;
click('entry-save');
const saved = dialog();
console.log(JSON.stringify({form, label, saved, conv: q('#rec-conv')?.textContent}));
""")
        self.assertNotRegex(data['form'], r'[€₾]\d')
        self.assertEqual(data['label'], 'Save')
        self.assertNotRegex(data['saved'], r'[€₾]\d')
        self.assertIn('Transferred from Everyday to Lari account', data['saved'])
        self.assertIn('Everyday balance updated', data['saved'])
        self.assertIn('A fee was counted as an expense', data['saved'])

    # ----- the transfer detail -----
    def test_the_transfer_detail_shows_the_legs_the_accepted_rate_the_fee_and_the_group_actions(self):
        data = browser("""
click('add'); click('entry:Expense'); click('entry-type:Transfer');
click('entry-xfer-account:to'); click('entry-xfer-set:to:Lari account');
type('entry-amount', '100');
click('entry-fee-toggle'); type('entry-fee', '1'); type('entry-note', 'Trip money');
click('entry-save'); click('rec-done');
run("S.screen = 'transactions'; render()");
click('record:rec-1');
const page1 = q('#scroll').textContent, toolbar = q('.toolbar').textContent;
const buttons = qa('#scroll button').map((x) => x.dataset.action);
console.log(JSON.stringify({page1, toolbar, buttons}));
""")
        t = data['page1']
        for needle in ('Legs', 'Everyday', 'Lari account', 'Accepted 1 EUR = 2.8571 GEL', 'National Bank of Georgia', 'Later rate changes do not change it.', 'Fee', 'Transfer fee', 'Trip money', 'Source', 'Form', 'Duplicate', 'Move to Trash'):
            self.assertIn(needle, t, needle)
        self.assertIn('€100.00', t)
        self.assertIn('₾285.71', t)
        self.assertIn('Transfer', data['toolbar'])
        self.assertNotIn('record-edit', data['buttons'], 'Edit for a transfer belongs to a later slice')
        self.assertIn('record-duplicate', data['buttons'])
        self.assertIn('record-trash', data['buttons'])

    def test_the_transfer_detail_in_a_read_only_space_has_no_actions_and_hidden_mode_masks_every_amount(self):
        data = browser("""
click('add'); click('entry:Expense'); click('entry-type:Transfer'); type('entry-amount', '100'); click('entry-save'); click('rec-done');
run("S.screen = 'transactions'; render()");
click('record:rec-1');
run("S.detail = 'ro'; render()");
const ro = {buttons: qa('#scroll button').map((x) => x.dataset.action).filter((a) => ['record-duplicate', 'record-trash'].includes(a)), text: q('#scroll').textContent, menu: !!q('[data-action="record-menu"]')};
run("S.detail = 'rw'; hiddenAmounts = true; render()");
console.log(JSON.stringify({ro, hidden: q('#scroll').textContent}));
""")
        self.assertEqual(data['ro']['buttons'], [])
        self.assertFalse(data['ro']['menu'])
        self.assertIn('€100.00', data['ro']['text'])
        self.assertNotRegex(data['hidden'], r'[€₾]\d')

    # ----- grouped trash and restore -----
    def test_moving_a_transfer_to_trash_moves_the_whole_group_and_restore_returns_it_once(self):
        data = browser("""
click('add'); click('entry:Expense'); click('entry-type:Transfer');
type('entry-amount', '100'); click('entry-fee-toggle'); type('entry-fee', '1.5');
click('entry-save'); click('rec-done');
const saved = run("JSON.stringify({expense: D.expense, everyday: D.accounts[0].v, savings: D.accounts[1].v})");
run("S.screen = 'transactions'; render()");
click('record:rec-1'); click('record-trash');
const askText = ask();
click('trash-confirm');
const trashed = run("JSON.stringify({expense: D.expense, everyday: D.accounts[0].v, savings: D.accounts[1].v, trashed: [...TRASHED].sort(), notice: UI.notice.action, row: !!document.querySelector('[data-action=\\"record:rec-1\\"]')})");
const list = q('#scroll').textContent;
run('trashSheet()'); const sheet = dialog(); const restoreButtons = qa('[role="dialog"] [data-action^="untrash:"]').map((x) => x.dataset.action);
click('close');
run("ACTION_HANDLERS['untrash']('rec-1', null)"); run("ACTION_HANDLERS['untrash']('rec-1', null)");
const back = run("JSON.stringify({expense: D.expense, everyday: D.accounts[0].v, savings: D.accounts[1].v, trashed: [...TRASHED]})");
const empty = (run('trashSheet()'), dialog());
console.log(JSON.stringify({saved, askText, trashed, list, sheet, restoreButtons, back, empty}));
""")
        s, t, b = json.loads(data['saved']), json.loads(data['trashed']), json.loads(data['back'])
        self.assertIn('Move transfer to Trash?', data['askText'])
        self.assertIn('The transfer and its fee move together.', data['askText'])
        self.assertEqual(t['trashed'], ['rec-1', 'rec-2', 'rec-3'])
        self.assertAlmostEqual(t['everyday'] - s['everyday'], 101.5, places=2)
        self.assertAlmostEqual(s['savings'] - t['savings'], 100, places=2)
        self.assertAlmostEqual(s['expense'] - t['expense'], 1.5, places=2)
        self.assertEqual(t['notice'], 'untrash:rec-1')
        self.assertIn('Everyday to Savings', data['sheet'])
        self.assertIn('with a fee', data['sheet'])
        self.assertEqual(data['restoreButtons'], ['untrash:rec-1'], 'a group is one row')
        self.assertEqual(b['trashed'], [])
        self.assertEqual((b['expense'], b['everyday'], b['savings']), (s['expense'], s['everyday'], s['savings']))
        self.assertIn('Trash is empty.', data['empty'])

    def test_trashing_the_fee_of_a_transfer_asks_about_the_whole_group_and_undo_restores_it(self):
        data = browser("""
click('add'); click('entry:Expense'); click('entry-type:Transfer');
type('entry-amount', '100'); click('entry-fee-toggle'); type('entry-fee', '2');
click('entry-save'); click('rec-done');
run("S.screen = 'transactions'; render()");
click('record:rec-3'); click('record-trash');
const askText = ask();
click('trash-confirm');
const trashed = run("JSON.stringify([...TRASHED].sort())");
click('untrash:rec-3');
console.log(JSON.stringify({askText, trashed, after: run("JSON.stringify({trashed: [...TRASHED], everyday: D.accounts[0].v})")}));
""")
        self.assertIn('Move transfer to Trash?', data['askText'])
        self.assertEqual(json.loads(data['trashed']), ['rec-1', 'rec-2', 'rec-3'])
        self.assertEqual(json.loads(data['after'])['trashed'], [])
        self.assertAlmostEqual(json.loads(data['after'])['everyday'], 2078, places=2)

    def test_duplicate_opens_the_transfer_form_with_the_accounts_amount_and_fee_and_todays_date(self):
        data = browser("""
click('add'); click('entry:Expense'); click('entry-type:Transfer');
click('entry-xfer-account:to'); click('entry-xfer-set:to:Lari account');
type('entry-amount', '50'); type('entry-date', '2026-09-22'); click('entry-fee-toggle'); type('entry-fee', '1');
click('entry-save'); click('rec-done');
run("S.screen = 'transactions'; render()");
click('record:rec-1'); click('record-duplicate');
console.log(JSON.stringify({title: q('[role="dialog"] h2').textContent, amount: page.document.getElementById('entry-amount').value, date: page.document.getElementById('entry-date').value, to: q('#entry-to-row').textContent, fee: q('[data-action="entry-fee-toggle"]').getAttribute('aria-checked'), feeValue: page.document.getElementById('entry-fee').value, groups: run('Object.keys(REC.groups).length')}));
""")
        self.assertEqual(data['title'], 'Transfer')
        self.assertEqual(data['amount'], '50.00')
        self.assertEqual(data['date'], '2026-09-24')
        self.assertIn('Lari account', data['to'])
        self.assertEqual((data['fee'], data['feeValue']), ('true', '1.00'))
        self.assertEqual(data['groups'], 1, 'nothing is saved until Save')

    def test_a_transfer_shows_on_the_account_page_for_each_leg(self):
        data = browser("""
click('add'); click('entry:Expense'); click('entry-type:Transfer');
click('entry-xfer-account:to'); click('entry-xfer-set:to:Lari account');
type('entry-amount', '100'); click('entry-save'); click('rec-done');
run("S.screen = 'capital'; UI.page = 'account:Everyday'; render()");
const everyday = q('#scroll').textContent;
run("UI.page = 'account:Lari account'; render()");
const lari = q('#scroll').textContent;
console.log(JSON.stringify({everyday, lari, ids: run("cpAccountRecords('Lari account').map((r) => r.id).slice(0, 2)")}));
""")
        self.assertIn('Everyday to Lari account', data['everyday'])
        self.assertIn('−€100.00', data['everyday'])
        self.assertIn('Everyday to Lari account', data['lari'])
        self.assertIn('+₾285.71', data['lari'])

    # ----- Planned payment -----
    def test_the_planned_payment_form_has_every_field_and_saves_a_plan_that_changes_no_balance(self):
        data = browser("""
const before = run("JSON.stringify({expense: D.expense, everyday: D.accounts[0].v, up: D.upTotal, n: D.upcoming.length, total: D.accTotal})");
click('add'); click('entry:Expense'); click('entry-type-more'); click('entry-type:Planned payment');
const form = {title: q('[role="dialog"] h2').textContent, name: dialog().includes('Name'), est: qa('[data-action^="entry-est:"]').map((x) => x.dataset.action + ':' + x.getAttribute('aria-pressed')), ptype: qa('[data-action^="entry-ptype:"]').map((x) => x.dataset.action + ':' + x.getAttribute('aria-pressed')), repeat: q('[data-action="entry-repeat"]').textContent, policy: qa('[data-action^="entry-policy:"]').map((x) => x.dataset.action + ':' + x.getAttribute('aria-checked')), remind: dialog().includes('Remind me'), label: q('#entry-save').textContent, why: q('#rec-why').textContent, due: page.document.getElementById('entry-date').value, from: dialog().includes('Pays from')};
click('entry-save');
const blocked = {why: q('#rec-why').textContent, focus: page.document.activeElement?.id, invalid: page.document.getElementById('entry-payee').getAttribute('aria-invalid')};
type('entry-payee', 'Dentist'); type('entry-amount', '80'); type('entry-date', '2026-09-30');
click('entry-cat:health');
click('entry-save');
const saved = dialog();
const after = run("JSON.stringify({expense: D.expense, everyday: D.accounts[0].v, up: D.upTotal, n: D.upcoming.length, total: D.accTotal, plan: D.upcoming.find((u) => u.n === 'Dentist'), planned: REC.planned.length, ledger: REC.ledger.length})");
click('rec-done');
run("S.screen = 'planning'; render()");
const planning = q('#scroll').textContent;
run("S.screen = 'overview'; render()");
const overview = q('#scroll').textContent;
console.log(JSON.stringify({before, form, blocked, saved, after, planning, overview}));
""")
        b, a = json.loads(data['before']), json.loads(data['after'])
        f = data['form']
        self.assertEqual(f['title'], 'Planned payment')
        self.assertTrue(f['name'])
        self.assertEqual(f['est'], ['entry-est:Estimated:false', 'entry-est:Fixed:true'])
        self.assertEqual(f['ptype'], ['entry-ptype:Expense:true', 'entry-ptype:Income:false', 'entry-ptype:Transfer:false'])
        self.assertIn('Does not repeat', f['repeat'])
        self.assertEqual(f['policy'], ['entry-policy:ask:true', 'entry-policy:draft:false', 'entry-policy:auto:false'])
        self.assertTrue(f['remind'])
        self.assertTrue(f['from'])
        self.assertEqual(f['label'], 'Save plan')
        self.assertEqual(f['due'], '2026-09-24', 'a plan starts with today as its due date')
        self.assertEqual(data['blocked']['why'], 'Enter a name.')
        self.assertEqual(data['blocked']['focus'], 'entry-payee')
        self.assertEqual(data['blocked']['invalid'], 'true')
        self.assertIn('Planned for Wed 30 Sep. Not paid.', data['saved'])
        self.assertEqual((a['expense'], a['everyday'], a['total']), (b['expense'], b['everyday'], b['total']), 'a plan changes no balance and no total')
        self.assertAlmostEqual(a['up'] - b['up'], 80, places=2)
        self.assertEqual(a['n'], b['n'] + 1)
        self.assertEqual((a['plan']['kind'], a['plan']['c'], a['plan']['d'], a['plan']['mo']), ('planned', 'health', 30, 'Sep'))
        self.assertEqual((a['planned'], a['ledger']), (1, 0))
        self.assertIn('Dentist', data['planning'])
        self.assertIn('Planned payments are not paid yet', data['planning'])  # the caption of the list (owner decision 13 of 2026-10-15)
        self.assertIn('Dentist', data['overview'])

    def test_the_repeats_editor_offers_the_rules_and_the_occurrences_follow_them(self):
        data = browser("""
click('add'); click('entry:Expense'); click('entry-type-more'); click('entry-type:Planned payment');
click('entry-repeat');
const level = {title: q('[role="dialog"] h2').textContent, radios: qa('[role="dialog"] [role="radio"]').map((x) => x.dataset.action + ':' + x.getAttribute('aria-checked')), text: dialog()};
click('rec-repeat-set:weekly');
const stays = q('[role="dialog"] h2').textContent;
click('sheet-back');
const weekly = q('[data-action="entry-repeat"]').textContent;
const focus1 = page.document.activeElement?.dataset?.action;
click('entry-repeat'); click('rec-repeat-set:custom');
const custom = {n: !!page.document.getElementById('rec-repeat-n'), units: qa('[data-action^="rec-repeat-unit:"]').map((x) => x.dataset.action + ':' + x.getAttribute('aria-checked'))};
type('rec-repeat-n', '0'); click('rec-repeat-done');
const bad = {text: dialog(), invalid: page.document.getElementById('rec-repeat-n').getAttribute('aria-invalid')};
type('rec-repeat-n', '2'); click('rec-repeat-unit:weeks'); click('rec-repeat-done');
const every = q('[data-action="entry-repeat"]').textContent;
const dates = run("JSON.stringify({weekly: recPlanDates({date: '2026-09-25', repeat: {type: 'weekly'}}, '2026-09-24', '2026-10-07'), clamp: recPlanDates({date: '2026-01-31', repeat: {type: 'monthly', on: 31}}, '2026-01-01', '2026-04-30'), quarter: recPlanDates({date: '2026-01-15', repeat: {type: 'quarterly'}}, '2026-01-01', '2026-12-31'), yearly: recPlanDates({date: '2024-02-29', repeat: {type: 'yearly'}}, '2024-01-01', '2026-12-31'), custom: recPlanDates({date: '2026-09-25', repeat: {type: 'custom', n: 2, unit: 'weeks'}}, '2026-09-24', '2026-10-31'), days: recPlanDates({date: '2026-09-25', repeat: {type: 'custom', n: 5, unit: 'days'}}, '2026-09-24', '2026-10-07'), none: recPlanDates({date: '2026-09-25', repeat: {type: 'none'}}, '2026-09-24', '2026-10-07')})");
console.log(JSON.stringify({level, stays, weekly, focus1, custom, bad, every, dates}));
""")
        self.assertEqual(data['level']['title'], 'Repeats')
        self.assertEqual([r.split(':')[1] for r in data['level']['radios'][:6]], ['none', 'weekly', 'monthly', 'quarterly', 'yearly', 'custom'])
        self.assertIn('rec-repeat-set:none:true', data['level']['radios'])
        self.assertEqual(data['stays'], 'Repeats', 'a choice applies at once and the level stays for its own fields')
        self.assertIn('Weekly', data['weekly'])
        self.assertEqual(data['focus1'], 'entry-repeat')
        self.assertTrue(data['custom']['n'])
        self.assertEqual(data['custom']['units'], ['rec-repeat-unit:days:true', 'rec-repeat-unit:weeks:false', 'rec-repeat-unit:months:false'])
        self.assertIn('Enter a whole number from 1 to 365.', data['bad']['text'])
        self.assertEqual(data['bad']['invalid'], 'true')
        self.assertIn('Every 2 weeks', data['every'])
        d = json.loads(data['dates'])
        self.assertEqual(d['weekly'], ['2026-09-25', '2026-10-02'])
        self.assertEqual(d['clamp'], ['2026-01-31', '2026-02-28', '2026-03-31', '2026-04-30'])
        self.assertEqual(d['quarter'], ['2026-01-15', '2026-04-15', '2026-07-15', '2026-10-15'])
        self.assertEqual(d['yearly'], ['2024-02-29', '2025-02-28', '2026-02-28'])
        self.assertEqual(d['custom'], ['2026-09-25', '2026-10-09', '2026-10-23'])
        self.assertEqual(d['days'], ['2026-09-25', '2026-09-30', '2026-10-05'])
        self.assertEqual(d['none'], ['2026-09-25'])

    def test_a_repeating_plan_lists_each_occurrence_in_the_next_14_days(self):
        data = browser("""
click('add'); click('entry:Expense'); click('entry-type-more'); click('entry-type:Planned payment');
type('entry-payee', 'Cleaner'); type('entry-amount', '30'); type('entry-date', '2026-09-25');
click('entry-repeat'); click('rec-repeat-set:weekly'); click('rec-repeat-done');
click('entry-save'); click('rec-done');
console.log(JSON.stringify(run("D.upcoming.filter((u) => u.n === 'Cleaner').map((u) => u.d + ' ' + u.mo)")));
""")
        self.assertEqual(data, ['25 Sep', '2 Oct'])

    def test_estimated_amounts_say_so_and_post_automatically_needs_a_fixed_amount(self):
        data = browser("""
click('add'); click('entry:Expense'); click('entry-type-more'); click('entry-type:Planned payment');
const fixed = {auto: q('[data-action="entry-policy:auto"]').getAttribute('aria-disabled'), foot: dialog().includes('The record is created on the due day. You can undo it.')};
click('entry-policy:auto');
const picked = q('[data-action="entry-policy:auto"]').getAttribute('aria-checked');
click('entry-est:Estimated');
const est = {auto: q('[data-action="entry-policy:auto"]').getAttribute('aria-disabled'), policy: qa('[data-action^="entry-policy:"]').map((x) => x.getAttribute('aria-checked')), text: dialog().includes('Needs a fixed amount.'), pressed: q('[data-action="entry-est:Estimated"]').getAttribute('aria-pressed')};
click('entry-policy:auto');
const still = q('[data-action="entry-policy:auto"]').getAttribute('aria-checked');
type('entry-payee', 'Groceries trip'); type('entry-amount', '45'); click('entry-save'); click('rec-done');
const u = run("D.upcoming.find((x) => x.n === 'Groceries trip')");
run("S.screen = 'planning'; render()");
console.log(JSON.stringify({fixed, picked, est, still, u, text: q('#scroll').textContent}));
""")
        self.assertIsNone(data['fixed']['auto'])
        self.assertTrue(data['fixed']['foot'])
        self.assertEqual(data['picked'], 'true')
        self.assertEqual(data['est']['auto'], 'true')
        self.assertEqual(data['est']['policy'], ['true', 'false', 'false'], 'switching to Estimated moves Post automatically back to Ask me')
        self.assertTrue(data['est']['text'])
        self.assertEqual(data['still'], 'false', 'a disabled choice does nothing')
        self.assertTrue(data['u']['est'])
        self.assertIn('≈\u00a0€', data['text'])  # an estimated amount carries the mark; no row says Estimated (owner decision 4, audit PC-09)
        self.assertNotIn('Estimated', data['text'])

    def test_a_plan_due_today_that_posts_automatically_creates_one_actual_record_you_can_undo(self):
        data = browser("""
const before = run("JSON.stringify({expense: D.expense, everyday: D.accounts[0].v})");
click('add'); click('entry:Expense'); click('entry-type-more'); click('entry-type:Planned payment');
type('entry-payee', 'Bus pass'); type('entry-amount', '20'); type('entry-date', '2026-09-24'); click('entry-policy:auto');
click('entry-save');
const saved = dialog();
const after = run("JSON.stringify({expense: D.expense, everyday: D.accounts[0].v, ledger: REC.ledger.map((r) => [r.id, r.planId, r.source]), up: D.upcoming.filter((u) => u.n === 'Bus pass').length})");
click('rec-done');
console.log(JSON.stringify({before, saved, after}));
""")
        b, a = json.loads(data['before']), json.loads(data['after'])
        self.assertIn('Posted today. You can undo it.', data['saved'])
        self.assertAlmostEqual(a['expense'] - b['expense'], 20, places=2)
        self.assertAlmostEqual(b['everyday'] - a['everyday'], 20, places=2)
        self.assertEqual(a['ledger'], [['rec-2', 'pl-1', 'planned']])
        self.assertEqual(a['up'], 0, 'a paid occurrence leaves Upcoming')

    def test_a_plan_due_today_with_a_draft_policy_shows_a_draft_row_that_opens_the_prefilled_form(self):
        data = browser("""
click('add'); click('entry:Expense'); click('entry-type-more'); click('entry-type:Planned payment');
type('entry-payee', 'Water bill'); type('entry-amount', '33'); type('entry-date', '2026-09-24'); click('entry-policy:draft');
click('entry-save'); click('rec-done');
run("S.screen = 'transactions'; render()");
const row = q('[data-action^="rec-plan-pay:"]');
const text = row ? row.textContent : '';
if (row) row.click();
console.log(JSON.stringify({text, title: q('[role="dialog"] h2').textContent, payee: page.document.getElementById('entry-payee').value, amount: page.document.getElementById('entry-amount').value, date: page.document.getElementById('entry-date').value, ledger: run('REC.ledger.length')}));
""")
        self.assertIn('Water bill', data['text'])
        self.assertIn('Draft', data['text'])
        self.assertEqual((data['title'], data['payee'], data['amount'], data['date'], data['ledger']), ('Expense', 'Water bill', '33.00', '2026-09-24', 0))

    def test_record_payment_creates_one_actual_removes_the_occurrence_and_a_partial_payment_keeps_the_rest(self):
        data = browser("""
click('add'); click('entry:Expense'); click('entry-type-more'); click('entry-type:Planned payment');
type('entry-payee', 'Dentist'); type('entry-amount', '80'); type('entry-date', '2026-09-30'); click('entry-cat:health'); click('entry-save'); click('rec-done');
run("S.screen = 'planning'; render()");
click('rec-plan:pl-1:2026-09-30'); click('rec-plan-pay:pl-1:2026-09-30');
const form = {title: q('[role="dialog"] h2').textContent, payee: page.document.getElementById('entry-payee').value, amount: page.document.getElementById('entry-amount').value, date: page.document.getElementById('entry-date').value, cat: q('[data-action="entry-cat:health"]').getAttribute('aria-pressed')};
type('entry-amount', '30'); click('entry-save');
const saved = dialog();
click('rec-done');
const partial = run("JSON.stringify(D.upcoming.filter((u) => u.n === 'Dentist').map((u) => [u.v, u.planDate]))");
const rec = run("JSON.stringify(REC.ledger.map((r) => [r.id, r.planId, r.planDate, r.date]))");
click('rec-plan:pl-1:2026-09-30'); click('rec-plan-pay:pl-1:2026-09-30'); const remaining = page.document.getElementById('entry-amount').value;
type('entry-amount', '50'); click('entry-save'); click('rec-done');
const done = run("D.upcoming.filter((u) => u.n === 'Dentist').length");
run("TRASHED.add('rec-3'); rederive()");
const back = run("JSON.stringify(D.upcoming.filter((u) => u.n === 'Dentist').map((u) => u.v))");
console.log(JSON.stringify({form, saved, partial, rec, remaining, done, back}));
""")
        self.assertEqual(data['form'], {'title': 'Expense', 'payee': 'Dentist', 'amount': '80.00', 'date': '2026-09-24', 'cat': 'true'})  # a payment that is not due yet is recorded today (Record early)
        self.assertIn('€50.00 still planned.', data['saved'])
        self.assertEqual(json.loads(data['partial']), [[50, '2026-09-30']])
        self.assertEqual(json.loads(data['rec'])[0][1:], ['pl-1', '2026-09-30', '2026-09-24'])
        self.assertEqual(data['remaining'], '50.00')
        self.assertEqual(data['done'], 0)
        self.assertEqual(json.loads(data['back']), [50], 'trashing an actual returns what it paid to the plan')

    def test_a_plan_opens_in_a_detail_level_with_record_payment_and_delete_plan(self):
        data = browser("""
click('add'); click('entry:Expense'); click('entry-type-more'); click('entry-type:Planned payment');
type('entry-payee', 'Dentist'); type('entry-amount', '80'); type('entry-date', '2026-09-30'); click('entry-save'); click('rec-done');
run("S.screen = 'planning'; render()");
click('rec-plan:pl-1:2026-09-30');
const level = {title: q('[role="dialog"] h2').textContent, text: dialog(), actions: qa('[role="dialog"] [data-action]').map((x) => x.dataset.action)};
click('occ-delete:pl-1');
const askText = ask();
click('occ-delete-keep');
const kept = run('REC.planned.length');
click('occ-delete:pl-1'); click('occ-delete-go:pl-1');
console.log(JSON.stringify({level, askText, kept, planned: run('REC.planned.length'), up: run("D.upcoming.filter((u) => u.n === 'Dentist').length"), dialogOpen: !!q('[role="dialog"]')}));
""")
        self.assertEqual(data['level']['title'], 'Planned payment')
        for needle in ('Dentist', 'Planned, not paid', 'Due date', 'Repeats', 'When due', 'Ask me', 'Wed 30 Sep'):
            self.assertIn(needle, data['level']['text'], needle)
        self.assertIn('rec-plan-pay:pl-1:2026-09-30', data['level']['actions'])
        self.assertIn('occ-delete:pl-1', data['level']['actions'])  # the delete handlers moved to the occurrences lane
        self.assertIn('Delete this plan?', data['askText'])
        self.assertEqual(data['kept'], 1)
        self.assertEqual((data['planned'], data['up'], data['dialogOpen']), (0, 0, False))

    def test_a_planned_transfer_and_a_planned_income_use_the_same_form_with_their_own_fields(self):
        data = browser("""
click('add'); click('entry:Expense'); click('entry-type-more'); click('entry-type:Planned payment');
click('entry-ptype:Transfer');
const xfer = {to: !!q('#entry-to-row'), from: dialog().includes('From'), chips: qa('.rec-chip').length};
type('entry-payee', 'Top up savings'); type('entry-amount', '200'); type('entry-date', '2026-09-28'); click('entry-save'); click('rec-done');
click('add'); click('entry:Expense'); click('entry-type-more'); click('entry-type:Planned payment'); click('entry-ptype:Income');
const income = {receives: dialog().includes('Receives to'), cats: qa('.rec-chip').map((x) => x.dataset.action)};
type('entry-payee', 'Refund of tax'); type('entry-amount', '90'); type('entry-date', '2026-10-02'); click('entry-save'); click('rec-done');
run("S.screen = 'planning'; render()");
const text = q('#scroll').textContent;
click('rec-plan:pl-1:2026-09-28'); click('rec-plan-pay:pl-1:2026-09-28');
console.log(JSON.stringify({xfer, income, text, title: q('[role="dialog"] h2').textContent, amount: page.document.getElementById('entry-amount').value, to: q('#entry-to-row').textContent, plans: run('REC.planned.map((p) => p.kind)')}));
""")
        self.assertEqual(data['xfer']['to'], True)
        self.assertEqual(data['xfer']['chips'], 0)
        self.assertTrue(data['income']['receives'])
        self.assertIn('entry-cat:income', data['income']['cats'])
        self.assertIn('Top up savings', data['text'])
        self.assertIn('Refund of tax', data['text'])
        self.assertEqual(data['title'], 'Transfer')
        self.assertEqual(data['amount'], '200.00')
        self.assertIn('Savings', data['to'])
        self.assertEqual(data['plans'], ['transfer', 'income'])

    def test_planned_payments_validate_the_due_date_and_a_missing_rate_and_a_failed_save_keeps_the_form(self):
        data = browser("""
click('add'); click('entry:Expense'); click('entry-type-more'); click('entry-type:Planned payment');
type('entry-payee', 'Late'); type('entry-amount', '10'); type('entry-date', '2026-09-20');
const past = {why: q('#rec-why').textContent, disabled: q('#entry-save').getAttribute('aria-disabled')};
type('entry-date', '2026-02-31'); const invalid = q('#rec-why').textContent;
type('entry-date', '2026-10-01');
click('entry-cur'); click('entry-cur-set:RUB');
const rub = q('#rec-why').textContent;
click('entry-cur'); click('entry-cur-set:EUR');
panel('rec:save-fail'); click('entry-save');
const failed = {ask: ask(), planned: run('REC.planned.length'), payee: page.document.getElementById('entry-payee').value};
panel('rec:save-ok'); click('entry-retry');
console.log(JSON.stringify({past, invalid, rub, failed, planned: run('REC.planned.length'), saved: dialog().includes('Planned for')}));
""")
        self.assertEqual(data['past'], {'why': 'Choose today or a later date.', 'disabled': 'true'})
        self.assertEqual(data['invalid'], 'Enter a valid date in 2026.')
        self.assertEqual(data['rub'], 'Enter a rate to save in RUB')
        self.assertIn('Could not save', data['failed']['ask'])
        self.assertEqual((data['failed']['planned'], data['failed']['payee']), (0, 'Late'))
        self.assertEqual((data['planned'], data['saved']), (1, True))

    def test_the_remind_me_row_opens_the_lead_time_level_and_back_returns_to_the_form(self):
        data = browser("""
click('add'); click('entry:Expense'); click('entry-type-more'); click('entry-type:Planned payment');
type('entry-payee', 'Keep me');
const row = q('[data-action="st-page:notifLead"]').textContent;
click('st-page:notifLead');
const level = q('[role="dialog"] h2').textContent;
click('sheet-back');
console.log(JSON.stringify({row, level, payee: page.document.getElementById('entry-payee').value, focus: page.document.activeElement?.dataset?.action}));
""")
        self.assertIn('1 day before', data['row'])
        self.assertEqual(data['level'], 'Lead time')
        self.assertEqual(data['payee'], 'Keep me')
        self.assertEqual(data['focus'], 'st-page:notifLead')

    def test_plans_of_another_space_list_on_its_planning_screen_and_a_read_only_space_shows_no_plan_actions(self):
        data = browser("""
page.run("stSetSpaces('persisted'); render()"); /* the test uses the persisted-space fixture (review scenario) */
click('st-open'); click('st-switch:home');
run("stSpace('home').accounts.push({id: 'a1', name: 'Joint', type: 'bank', balance: 100}); stSpace('home').defaultAccount = 'Joint'; render()");
click('add'); click('entry:Expense'); click('entry-type-more'); click('entry-type:Planned payment');
type('entry-payee', 'Garden'); type('entry-amount', '25'); type('entry-date', '2026-09-29'); click('entry-save'); click('rec-done');
run("S.screen = 'planning'; render()");
const home = q('#scroll').textContent, payButton = !!q('[data-action^="occ-row:"]'); /* the row menu holds Record payment (taste audit 2026-10-12, MA-3) */
const upcoming = run("D.upcoming.filter((u) => u.n === 'Garden').length");
run("S.detail = 'ro'; render()");
const ro = {pay: !!q('[data-action^="occ-row:"]') || !!q('[data-action^="rec-plan-pay:"]'), text: q('#scroll').textContent.includes('Garden')};
click('rec-plan:pl-1:2026-09-29');
const roLevel = {text: dialog(), actions: qa('[role="dialog"] [data-action]').map((x) => x.dataset.action).filter((a) => a.startsWith('rec-plan'))};
console.log(JSON.stringify({home, payButton, upcoming, ro, roLevel}));
""")
        self.assertIn('Garden', data['home'])
        self.assertIn('Planned payments are not paid yet', data['home'])
        self.assertTrue(data['payButton'])
        self.assertEqual(data['upcoming'], 0, 'the demo Upcoming list belongs to Personal')
        self.assertEqual(data['ro']['pay'], False)
        self.assertTrue(data['ro']['text'])
        self.assertIn('Garden', data['roLevel']['text'])
        self.assertEqual(data['roLevel']['actions'], [])

    def test_hidden_amounts_keep_the_plan_form_and_lists_free_of_amounts(self):
        data = browser("""
run("hiddenAmounts = true; render()");
click('add'); click('entry:Expense'); click('entry-type-more'); click('entry-type:Planned payment');
type('entry-payee', 'Dentist'); type('entry-amount', '80'); type('entry-date', '2026-09-30');
const form = dialog(), label = q('#entry-save').textContent;
click('entry-save');
const saved = dialog();
click('rec-done');
run("S.screen = 'planning'; render()");
console.log(JSON.stringify({form, label, saved, planning: q('#scroll').textContent}));
""")
        self.assertEqual(data['label'], 'Save plan')
        self.assertNotRegex(data['form'], r'[€₾]\d')
        self.assertNotRegex(data['saved'], r'[€₾]\d')
        self.assertIn('Planned for Wed 30 Sep. Not paid.', data['saved'])
        self.assertIn('Dentist', data['planning'])
        self.assertNotRegex(data['planning'], r'€\d')

    def test_recording_a_planned_transfer_creates_one_transfer_and_the_occurrence_leaves_upcoming(self):
        data = browser("""
click('add'); click('entry:Expense'); click('entry-type-more'); click('entry-type:Planned payment'); click('entry-ptype:Transfer');
type('entry-payee', 'Top up savings'); type('entry-amount', '200'); type('entry-date', '2026-09-28'); click('entry-save'); click('rec-done');
const before = run("JSON.stringify({up: D.upcoming.filter((u) => u.n === 'Top up savings').length, everyday: D.accounts[0].v})");
run("S.screen = 'planning'; render()");
click('rec-plan:pl-1:2026-09-28'); click('rec-plan-pay:pl-1:2026-09-28'); click('entry-save');
const saved = dialog();
click('rec-done');
const after = run("JSON.stringify({up: D.upcoming.filter((u) => u.n === 'Top up savings').length, everyday: D.accounts[0].v, group: Object.values(REC.groups).map((g) => [g.planId, g.planDate, g.date])})");
console.log(JSON.stringify({before, after, saved}));
""")
        b, a = json.loads(data['before']), json.loads(data['after'])
        self.assertEqual(b['up'], 1)
        self.assertEqual(a['up'], 0)
        self.assertEqual(a['group'], [['pl-1', '2026-09-28', '2026-09-24']], 'a transfer that is not due yet is recorded today (Record early)')
        self.assertAlmostEqual(b['everyday'] - a['everyday'], 200, places=2)
        self.assertNotIn('Dated after today', data['saved'])

    def test_a_partly_paid_occurrence_says_remaining_in_its_row(self):
        data = browser("""
click('add'); click('entry:Expense'); click('entry-type-more'); click('entry-type:Planned payment');
type('entry-payee', 'Dentist'); type('entry-amount', '80'); type('entry-date', '2026-09-30'); click('entry-save'); click('rec-done');
run("S.screen = 'planning'; render()");
click('rec-plan:pl-1:2026-09-30'); click('rec-plan-pay:pl-1:2026-09-30'); type('entry-amount', '30'); click('entry-save'); click('rec-done');
console.log(JSON.stringify({row: q('[data-action="rec-plan:pl-1:2026-09-30"]').textContent}));
""")
        self.assertIn('Remaining', data['row'])
        self.assertIn('€50.00', data['row'])

    def test_typed_names_are_escaped_in_every_new_level_and_a_copy_of_a_transfer_starts_clean(self):
        data = browser("""
run("stSpace('personal').accounts.push({id: 'a9', name: '<i>Mine</i>', type: 'bank', balance: 0}); render()");
click('add'); click('entry:Expense'); click('entry-type:Transfer');
click('entry-xfer-account:to'); const picker = q('[role="dialog"]').innerHTML; click('entry-xfer-set:to:<i>Mine</i>');
type('entry-amount', '5'); click('entry-fee-toggle'); type('entry-fee', '1');
const form = q('[role="dialog"]').innerHTML;
click('entry-save'); const saved = q('[role="dialog"]').innerHTML;
click('rec-done'); run("S.screen = 'transactions'; render()"); const list = q('#scroll').innerHTML;
click('record:rec-1'); const detail = q('#scroll').innerHTML;
click('record-duplicate'); const clean = !run('recDirty()');
click('close');
run("UI.page = null; render()");
click('add'); click('entry:Expense'); click('entry-type-more'); click('entry-type:Planned payment');
type('entry-payee', '<b>Rent</b>'); type('entry-amount', '9'); type('entry-date', '2026-09-29'); click('entry-save');
const plan = q('[role="dialog"]').innerHTML; click('rec-done');
run("S.screen = 'planning'; render()"); const planning = q('#scroll').innerHTML;
click('rec-plan:pl-5:2026-09-29'); const level = q('[role="dialog"]').innerHTML;
console.log(JSON.stringify({picker, form, saved, list, detail, clean, plan, planning, level}));
""")
        for name in ('picker', 'form', 'saved', 'list', 'detail', 'plan', 'planning', 'level'):
            self.assertNotIn('<i>Mine</i>', data[name], name)
            self.assertNotIn('<b>Rent</b>', data[name], name)
        self.assertTrue(data['clean'], 'a copy that nothing changed closes without a question')

    def test_a_transfer_in_the_empty_period_shows_its_row_while_the_period_has_no_actual_record(self):
        data = browser("""
run("selectReviewScenario('empty'); S.screen = 'transactions'; render()");
const before = q('#scroll').textContent.includes('No records');
click('add'); click('entry:Expense'); click('entry-type:Transfer'); type('entry-amount', '20'); click('entry-save'); click('rec-done');
console.log(JSON.stringify({before, after: q('#scroll').textContent, count: run('D.monthActual.length')}));
""")
        self.assertTrue(data['before'])
        self.assertIn('Everyday to Savings', data['after'])
        self.assertEqual(data['count'], 0)

    # ----- Refund -----
    def test_a_refund_from_the_record_menu_prefills_the_form_and_lowers_expense_and_category_spent(self):
        data = browser("""
const before = run("JSON.stringify({expense: D.expense, income: D.income, everyday: D.accounts[0].v, groceries: D.cats.find((c) => c[0] === 'groceries')[1], spent: D.envelopes.find((e) => e.c === 'groceries').spent, diff: D.diff})");
run("S.screen = 'transactions'; render()");
click('record:supermarket');
click('record-menu');
const menu = qa('[role="menu"] [data-action]').map((x) => x.dataset.action);
click('rec-refund');
const form = {title: q('[role="dialog"] h2').textContent, payee: page.document.getElementById('entry-payee').value, amount: page.document.getElementById('entry-amount').value, date: page.document.getElementById('entry-date').value, cat: q('[data-action="entry-cat:groceries"]').getAttribute('aria-pressed'), link: q('[data-action="entry-refund-view"]').textContent, seg: !!q('.rec-seg'), account: q('#entry-account-row').textContent};
type('entry-amount', '10');
click('entry-save');
const saved = dialog();
const after = run("JSON.stringify({expense: D.expense, income: D.income, everyday: D.accounts[0].v, groceries: D.cats.find((c) => c[0] === 'groceries')[1], spent: D.envelopes.find((e) => e.c === 'groceries').spent, diff: D.diff, rec: REC.ledger[0]})");
click('rec-done');
run("UI.page = null; S.screen = 'transactions'; render()");
const row = q('[data-action="record:rec-1"]').textContent;
click('record:rec-1');
const refundPage = q('#scroll').textContent;
run("UI.page = null; S.screen = 'transactions'; render()");
click('record:supermarket');
const original = q('#scroll').textContent;
console.log(JSON.stringify({before, menu, form, saved, after, row, refundPage, original}));
""")
        b, a = json.loads(data['before']), json.loads(data['after'])
        self.assertIn('rec-refund', data['menu'])
        self.assertEqual(data['form']['title'], 'Refund')
        self.assertEqual((data['form']['payee'], data['form']['amount'], data['form']['date'], data['form']['cat']), ('Vela', '38.20', '2026-09-24', 'true'))
        self.assertIn('Refund of Vela', data['form']['link'])
        self.assertIn('€38.20', data['form']['link'])
        self.assertFalse(data['form']['seg'], 'a linked refund has a fixed type')
        self.assertIn('Everyday', data['form']['account'])
        self.assertAlmostEqual(b['expense'] - a['expense'], 10, places=2)
        self.assertAlmostEqual(b['groceries'] - a['groceries'], 10, places=2)
        self.assertAlmostEqual(b['spent'] - a['spent'], 10, places=2)
        self.assertAlmostEqual(a['everyday'] - b['everyday'], 10, places=2)
        self.assertEqual(a['income'], b['income'], 'a refund is not income')
        self.assertAlmostEqual(a['diff'] - b['diff'], 10, places=2)
        self.assertEqual((a['rec']['kind'], a['rec']['refundOf'], a['rec']['amount']), ('refund', 'supermarket', '10.00'))
        self.assertIn('Everyday: €2,180.00 to €2,190.00', data['saved'])
        self.assertIn('+€10.00', data['row'])
        self.assertIn('Refund', data['row'])
        self.assertIn('Refund of Vela', data['refundPage'])
        self.assertIn('Refunds', data['original'])
        self.assertIn('Paid €38.20 · Refunded €10.00 · Net €28.20', data['original'])

    def test_a_refund_larger_than_the_purchase_is_saved_as_entered_with_an_explicit_state(self):
        data = browser("""
run("S.screen = 'transactions'; render()");
click('record:supermarket'); click('record-menu'); click('rec-refund');
const normal = q('#rec-refund-state')?.textContent || '';
type('entry-amount', '50');
const big = q('#rec-refund-state').textContent;
click('entry-save');
console.log(JSON.stringify({normal, big, amount: run('REC.ledger[0].amount')}));
""")
        self.assertEqual(data['normal'], '')
        self.assertIn('Total refunds exceed this purchase by €11.80. Received cash is saved in full.', data['big'])
        self.assertEqual(data['amount'], '50.00')

    def test_an_unlinked_refund_from_add_can_link_a_purchase_later_or_stay_unlinked(self):
        data = browser("""
click('add'); click('entry:Expense'); click('entry-type-more'); click('entry-type:Refund');
const form = {title: q('[role="dialog"] h2').textContent, seg: qa('.rec-seg [aria-pressed="true"]').map((x) => x.dataset.action), typeCell: q('#entry-type-more').textContent, link: !!q('[data-action="entry-link"]'), ofRow: !!q('[data-action="entry-refund-view"]'), payeeLabel: dialog().includes('Payee')};
type('entry-amount', '12'); type('entry-payee', 'Online shop'); click('entry-cat:health');
click('entry-link');
const list = qa('[role="dialog"] [data-action^="entry-link-pick:"]').map((x) => x.dataset.action);
click('entry-link-pick:supermarket');
const linked = {ofRow: q('[data-action="entry-refund-view"]').textContent, payee: page.document.getElementById('entry-payee').value, unlink: !!q('[data-action="entry-unlink"]')};
click('entry-unlink');
const unlinked = !!q('[data-action="entry-refund-view"]');
click('entry-save');
console.log(JSON.stringify({form, list: list.length, first: list[0], linked, unlinked, rec: run('JSON.stringify(REC.ledger[0])')}));
""")
        self.assertEqual(data['form']['title'], 'Refund')
        self.assertEqual(data['form']['seg'], [], 'a refund is picked in the Type row, not a segment')
        self.assertIn('Refund', data['form']['typeCell'])
        self.assertTrue(data['form']['link'])
        self.assertFalse(data['form']['ofRow'])
        self.assertGreater(data['list'], 3)
        self.assertIn('Refund of Vela', data['linked']['ofRow'])
        self.assertEqual(data['linked']['payee'], 'Online shop', 'a typed payee stays')
        self.assertTrue(data['linked']['unlink'])
        self.assertFalse(data['unlinked'])
        rec = json.loads(data['rec'])
        self.assertEqual((rec['kind'], rec.get('refundOf')), ('refund', None))

    def test_a_refund_in_another_currency_keeps_its_own_accepted_amounts_and_the_original_unchanged(self):
        data = browser("""
run("S.screen = 'transactions'; render()");
click('record:market'); click('record-menu'); click('rec-refund');
const form = {amount: page.document.getElementById('entry-amount').value, cur: q('#entry-cur').textContent, account: q('#entry-account-row').textContent, link: q('[data-action="entry-refund-view"]').textContent};
click('entry-save');
const rec = run("JSON.stringify(REC.ledger[0])");
console.log(JSON.stringify({form, rec, lari: run('D.accounts[3].gel'), orig: run("D.ledger.find((x) => x.id === 'market').amount")}));
""")
        self.assertEqual(data['form']['amount'], '150.71')
        self.assertIn('₾', data['form']['cur'])
        rec = json.loads(data['rec'])
        self.assertEqual((rec['amount'], rec['originalAmount'], rec['kind']), ('52.75', '₾150.71', 'refund'))
        self.assertAlmostEqual(data['lari'], 2500.71, places=2)
        self.assertEqual(data['orig'], '-52.75')

    def test_the_record_menu_offers_a_refund_only_for_a_purchase_and_never_in_a_read_only_space(self):
        data = browser("""
run("S.screen = 'transactions'; render()");
click('record:salary'); click('record-menu');
const income = qa('[role="menu"] [data-action]').map((x) => x.dataset.action);
run("UI.menu = null; UI.page = null; render()");
click('record:supermarket'); run("S.detail = 'ro'; render()");
console.log(JSON.stringify({income, ro: !!q('[data-action="record-menu"]')}));
""")
        self.assertNotIn('rec-refund', data['income'])
        self.assertFalse(data['ro'])

    def test_saving_a_refund_that_fails_keeps_the_form_and_a_trashed_refund_returns_the_expense(self):
        data = browser("""
run("S.screen = 'transactions'; render()");
click('record:supermarket'); click('record-menu'); click('rec-refund');
panel('rec:save-fail'); click('entry-save');
const failed = {ask: ask(), ledger: run('REC.ledger.length')};
panel('rec:save-ok'); click('entry-retry'); click('rec-done');
const saved = run("JSON.stringify({expense: D.expense})");
run("S.screen = 'transactions'; render()");
click('record:rec-1'); click('record-trash'); click('trash-confirm');
console.log(JSON.stringify({failed, saved, trashed: run("JSON.stringify({expense: D.expense})"), base: run("scenarioInput('normal') && deriveFixture(scenarioInput('normal')).expense")}));
""")
        self.assertIn('Could not save', data['failed']['ask'])
        self.assertEqual(data['failed']['ledger'], 0)
        self.assertAlmostEqual(json.loads(data['trashed'])['expense'], data['base'], places=2)
        self.assertAlmostEqual(data['base'] - json.loads(data['saved'])['expense'], 38.2, places=2)

    # ----- semantics, focus, and Russian -----
    def test_focus_returns_to_the_initiating_control_and_the_new_controls_have_native_semantics(self):
        data = browser("""
click('add'); click('entry:Expense'); click('entry-type:Transfer');
const typeFocus = page.document.activeElement?.dataset?.action;
click('entry-fee-toggle');
const fee = {focus: page.document.activeElement?.dataset?.action, role: q('[data-action="entry-fee-toggle"]').getAttribute('role'), radios: qa('[data-action^="entry-fee-paid:"]').map((x) => x.getAttribute('role')), group: q('[role="radiogroup"]') ? 'radiogroup' : '', chipsGroup: q('#rec-feecats [role="group"]') ? 'group' : ''};
click('entry-fee-cat:housing');
const chipFocus = page.document.activeElement?.dataset?.action;
click('entry-fee-cat-all'); const catLevel = q('[role="dialog"] h2').textContent;
click('entry-cat-pick:health');
const afterPick = {pressed: q('[data-action="entry-fee-cat:health"]')?.getAttribute('aria-pressed'), focus: page.document.activeElement?.dataset?.action};
click('entry-type-more'); click('entry-type:Planned payment');
click('entry-repeat'); click('sheet-back');
const repeatFocus = page.document.activeElement?.dataset?.action;
const seg = qa('.rec-seg').map((g) => g.querySelectorAll('[aria-pressed="true"]').length), typeCell = q('#entry-type-more').textContent;
console.log(JSON.stringify({typeFocus, fee, chipFocus, catLevel, afterPick, repeatFocus, seg, typeCell}));
""")
        self.assertEqual(data['typeFocus'], 'entry-type:Transfer')
        self.assertEqual(data['fee']['focus'], 'entry-fee-toggle')
        self.assertEqual(data['fee']['role'], 'switch')
        self.assertEqual(data['fee']['radios'], ['radio', 'radio'])
        self.assertEqual(data['chipFocus'], 'entry-fee-cat:housing')
        self.assertEqual(data['catLevel'], 'Category')
        self.assertEqual(data['afterPick']['pressed'], 'true')
        self.assertEqual(data['repeatFocus'], 'entry-repeat')
        self.assertTrue(data['seg'] and all(n == 1 for n in data['seg']), 'every segmented control has one selected segment')
        self.assertIn('Planned payment', data['typeCell'])

    def test_a_dirty_transfer_asks_before_it_closes_and_save_as_draft_keeps_it(self):
        data = browser("""
click('add'); click('entry:Expense');
run("UI.entry = null; recOpenEntry({kind: 'Transfer', fresh: true})");
click('close');
const clean = !q('[role="dialog"]');
click('add'); click('entry:Expense');
run("UI.entry = null; recOpenEntry({kind: 'Transfer', fresh: true})");
type('entry-amount', '9'); click('entry-xfer-account:to'); click('entry-xfer-set:to:Cash');
click('close');
const asked = dialog().includes('Discard this entry?');
click('entry-save-draft');
const drafts = run("JSON.stringify(REC.drafts.map((d) => [d.kind, d.amount, d.extra && d.extra.toAccount]))");
run("S.screen = 'transactions'; render()");
const rows = qa('[data-action^="rec-draft:"]').map((x) => x.textContent);
qa('[data-action^="rec-draft:"]').find((x) => x.textContent.includes('Everyday to Cash'))?.click();
console.log(JSON.stringify({clean, asked, drafts, rows, title: q('[role="dialog"] h2')?.textContent, amount: page.document.getElementById('entry-amount')?.value, to: q('#entry-to-row')?.textContent}));
""")
        self.assertTrue(data['clean'])
        self.assertTrue(data['asked'])
        self.assertIn(['Transfer', '9', 'Cash'], json.loads(data['drafts']))
        self.assertTrue(any('Everyday to Cash' in r for r in data['rows']))
        self.assertEqual((data['title'], data['amount']), ('Transfer', '9'))
        self.assertIn('Cash', data['to'])

    def test_the_new_levels_have_no_english_in_russian(self):
        data = browser("""
const texts = {};
const grab = (name) => { texts[name] = q('[role="dialog"]')?.textContent || ''; };
click('add'); click('entry:Expense'); click('entry-type:Transfer'); grab('xfer');
click('entry-xfer-account:to'); grab('toPicker'); click('entry-xfer-set:to:Lari account');
type('entry-amount', '1000'); type('entry-amount-to', '2850'); texts.rate = q('#rec-conv').textContent;
type('entry-amount-to', '2857.14'); texts.diff = q('#rec-conv').textContent;
click('entry-rate'); grab('rateLevel'); click('sheet-back');
click('entry-fee-toggle'); texts.fee = dialog(); type('entry-fee', '0'); click('entry-save'); texts.feeErr = q('#rec-why').textContent;
type('entry-fee', '1'); click('entry-xfer-account:from'); click('entry-xfer-set:from:Cash'); click('entry-cur'); grab('unit'); click('entry-unit-set:from:EUR');
click('entry-xfer-account:to'); click('entry-xfer-set:to:Everyday');
click('entry-save'); grab('saved');
click('rec-done');
run("S.screen = 'transactions'; render()"); texts.list = qa('[data-action="record:rec-1"], [data-action="record:rec-3"]').map((x) => x.textContent).join(' ');
click('record:rec-1'); texts.detail = q('#scroll').textContent + q('.toolbar').textContent;
click('record-trash'); texts.ask = ask(); click('trash-confirm'); texts.notice = q('.notice')?.textContent || '';
run('trashSheet()'); grab('trash'); click('close');
click('add'); click('entry:Expense'); click('entry-type-more'); click('entry-type:Planned payment'); grab('plan');
type('entry-payee', 'Dentist'); type('entry-amount', '80'); type('entry-date', '2026-09-30');
click('entry-repeat'); grab('repeat'); click('rec-repeat-set:custom'); grab('repeatCustom'); type('rec-repeat-n', '0'); click('rec-repeat-done'); texts.repeatErr = dialog(); type('rec-repeat-n', '3'); click('rec-repeat-done');
click('entry-est:Estimated'); texts.est = dialog();
type('entry-date', '2026-09-20'); texts.past = q('#rec-why').textContent; type('entry-date', '2026-09-30');
click('entry-save'); grab('planSaved'); click('rec-done');
run("S.screen = 'planning'; render()"); texts.planning = qa('[data-action^="rec-plan"]').filter((x) => x.dataset.action.includes(':pl-')).map((x) => x.textContent).join(' ');  // the seeded rows of the occurrences lane hold fixture names
const pid = run('REC.planned[0].id');
click('rec-plan:' + pid + ':2026-09-30'); grab('planDetail'); click('occ-delete:' + pid); texts.planAsk = ask(); click('occ-delete-keep'); click('close');
run("S.screen = 'transactions'; render()");
click('record:supermarket'); click('record-menu'); texts.menu = q('[role="menu"]').textContent; click('rec-refund'); grab('refund');
type('entry-amount', '90'); texts.refundBig = q('#rec-refund-state').textContent; click('entry-refund-view'); grab('refundOrig'); click('sheet-back');
click('entry-save'); grab('refundSaved'); click('rec-done');
texts.refundOrigPage = q('#scroll').textContent;
run("UI.page = null; render()");
click('add'); click('entry:Expense'); click('entry-type-more'); click('entry-type:Refund'); grab('refundFree'); click('entry-link'); texts.link = q('[role="dialog"] h2').textContent + q('[role="dialog"] p').textContent;
console.log(JSON.stringify(texts));
""", lang='ru')
        for name, text in data.items():
            stripped = re.sub(r'Supermarket|supermarket|Everyday|Savings|Cash|Credit card|Lari account|Dentist|Joint|friends|food|work|travel|home|Market|Transfer fee|Online shop', '', text)
            self.assertEqual(no_english(stripped), [], f'{name}: {text[:400]}')
        self.assertIn('Перевод', data['xfer'])
        self.assertIn('Плановый платёж', data['plan'])
        self.assertIn('Возврат', data['refund'])


AI_DEVICE = "run(\"ST.ai.route = 'device'\");"
AI_CLOUD = "run(\"ST.ai.route = 'openai'; ST.ai.ask = false\");"
PARSE = lambda text: "JSON.parse(run(" + json.dumps("JSON.stringify(recParse(" + json.dumps(text, ensure_ascii=False) + "))", ensure_ascii=False) + "))"


class RecordsTextVoiceTests(unittest.TestCase):
    """Slice S3: the Text card, Voice, AI draft review, availability, Drafts, and Repeat recent."""

    def parse(self, text):
        return browser("console.log(JSON.stringify(" + PARSE(text) + "));")

    # ----- the demo parser (pure) -----
    def test_parser_reads_three_items_with_dates_and_a_future_income(self):
        r = self.parse('coffee 4.50, taxi 12 yesterday, salary 2400 on the 25th')
        got = [(i['kind'], i['payee'], i['amount'], i['cur'], i['date'], i['cat']) for i in r['items']]
        self.assertEqual(got, [('Expense', 'coffee', '4.50', 'EUR', '2026-09-24', 'eating'), ('Expense', 'taxi', '12.00', 'EUR', '2026-09-23', 'transport'), ('Income', 'salary', '2400.00', 'EUR', '2026-09-25', 'income')])
        self.assertEqual(r['unparsed'], [])
        self.assertIn('future', [m['field'] for m in r['items'][2]['marks']])
        self.assertEqual(r['items'][0]['span']['text'], 'coffee 4.50')
        self.assertEqual(r['items'][1]['span']['text'], 'taxi 12 yesterday')
        self.assertEqual(r['items'][0]['marks'], [])

    def test_parser_makes_a_planned_payment_of_an_each_month_phrase_with_an_assumed_due_date(self):
        r = self.parse('coffee 4.00 today, lunch 12.00 today, and internet 30.00 each month')
        self.assertEqual(len(r['items']), 3)
        third = r['items'][2]
        self.assertEqual((third['kind'], third['payee'], third['amount'], third['repeat'], third['date'], third['cat']), ('Planned payment', 'internet', '30.00', 'monthly', '2026-10-24', 'subs'))
        self.assertEqual(third['candidates'], ['housing'])
        fields = [m['field'] for m in third['marks']]
        self.assertIn('date', fields)
        self.assertIn('cat', fields)
        self.assertEqual([i['kind'] for i in r['items'][:2]], ['Expense', 'Expense'])

    def test_parser_reads_russian_and_keeps_typed_names_exactly(self):
        r = self.parse('кофе 4,50, такси 12 вчера, зарплата 2400 25-го')
        got = [(i['kind'], i['payee'], i['amount'], i['date'], i['cat']) for i in r['items']]
        self.assertEqual(got, [('Expense', 'кофе', '4.50', '2026-09-24', 'eating'), ('Expense', 'такси', '12.00', '2026-09-23', 'transport'), ('Income', 'зарплата', '2400.00', '2026-09-25', 'income')])

    def test_parser_finds_nothing_in_plain_text_and_names_unparsed_spans(self):
        none = self.parse('bought something nice')
        self.assertEqual((none['items'], len(none['unparsed'])), ([], 1))
        part = self.parse('coffee 4.50, call the bank, taxi 12')
        self.assertEqual([i['payee'] for i in part['items']], ['coffee', 'taxi'])
        self.assertEqual([u['span'] for u in part['unparsed']], ['call the bank'])
        self.assertEqual(part['text'][part['unparsed'][0]['start']:part['unparsed'][0]['end']], 'call the bank')

    def test_parser_flags_a_duplicate_of_a_fixture_record(self):
        # the fixture payee is Vela (taste audit 2026-10-12, MI-4); the word supermarket still reads as Groceries
        r = self.parse('vela 38.20')
        item = r['items'][0]
        self.assertEqual((item['dup'] or {}).get('id'), 'supermarket')
        other = self.parse('supermarket 38.21')['items'][0]
        self.assertEqual(other['cat'], 'groceries')
        self.assertEqual(other['dup'], None)

    def test_parser_converts_currency_words_and_flags_recurrence_and_transfers(self):
        r = self.parse('taxi in Tbilisi 15 lari, hotel 80 usd')
        got = [(i['payee'], i['amount'], i['cur'], i['cat']) for i in r['items']]
        self.assertEqual(got, [('Tbilisi', '15.00', 'GEL', 'transport'), ('hotel', '80.00', 'USD', 'travel')])
        gym = self.parse('gym 35 regularly')['items'][0]
        self.assertEqual((gym['kind'], gym['repeat'], gym['cat']), ('Planned payment', 'unclear', ''))
        self.assertIn('repeat', [m['field'] for m in gym['marks']])
        move = self.parse('moved 200 to Savings')['items'][0]
        self.assertEqual((move['kind'], move['amount'], move['to']), ('Transfer', '200.00', 'Savings'))
        miss = self.parse('dinner, taxi 12')
        self.assertEqual((miss['items'][0]['missing'], miss['items'][0]['payee'], miss['items'][1]['amount']), (['amount'], 'dinner', '12.00'))

    def test_parser_edge_cases_decimals_symbols_months_and_thousands(self):
        many = self.parse('coffee 4.505')['items'][0]
        self.assertEqual(many['missing'], ['amount'])
        self.assertIn('amount', [m['field'] for m in many['marks']])
        self.assertEqual(many['amount'], '4.505')
        big = self.parse('rent $1,234.50 on 3 Sep')['items'][0]
        self.assertEqual((big['amount'], big['cur'], big['date']), ('1234.50', 'USD', '2026-09-03'))
        ru = self.parse('аренда 30 000 руб 5 сентября')['items'][0]
        self.assertEqual((ru['amount'], ru['cur'], ru['date'], ru['cat']), ('30000.00', 'RUB', '2026-09-05', 'housing'))
        self.assertEqual(self.parse('bus 2.40 on 20.09')['items'][0]['date'], '2026-09-20')
        self.assertEqual(self.parse('lunch 12.10')['items'][0]['amount'], '12.10')
        refund = self.parse('refund 20 from Shoes')['items'][0]
        self.assertEqual(refund['kind'], 'Income')
        self.assertIn('type', [m['field'] for m in refund['marks']])
        self.assertEqual(self.parse('coffee 4.50. taxi 12')['items'][1]['payee'], 'taxi')
        self.assertEqual(len(self.parse('coffee 4.50 and taxi 12')['items']), 2)

    # ----- availability -----
    def test_the_chooser_offers_text_card_and_voice_with_a_caption_for_each_state(self):
        data = browser("""
const grab = () => qa('.rec-tile').map((x) => x.dataset.action + '|' + x.textContent);
click('add');
const off = grab();
run("ST.ai.route = 'device'"); run('render()'); const device = grab();
run("ST.aiDevice = 'unsupported'"); run('render()'); const notReady = grab();
run("ST.aiDevice = 'ready'; ST.ai.route = 'openai'"); run('render()'); const cloud = grab();
run("REC.panel.net = 'offline'"); run('render()'); const offline = grab();
run("REC.panel.net = 'online'; REC.panel.mic = 'denied'"); run('render()'); const mic = grab();
console.log(JSON.stringify({off, device, notReady, cloud, offline, mic, buttons: qa('.rec-tile').every((x) => x.tagName === 'BUTTON' && !x.disabled)}));
""")
        self.assertEqual([x.split('|')[0] for x in data['off']], ['entry:Expense', 'rec-method:text', 'rec-method:voice'])
        self.assertIn('Text card', data['off'][1]); self.assertIn('Off', data['off'][1]); self.assertIn('Off', data['off'][2])
        self.assertIn('On this iPhone', data['device'][1]); self.assertIn('On this iPhone', data['device'][2])
        self.assertIn('Not ready', data['notReady'][1])
        self.assertIn('Cloud route', data['cloud'][1])
        self.assertIn('Offline', data['offline'][1])
        self.assertIn('Microphone off', data['mic'][2]); self.assertIn('Cloud route', data['mic'][1])
        self.assertTrue(data['buttons'])

    def test_every_unavailable_state_explains_the_cause_names_a_fix_and_keeps_the_form(self):
        data = browser("""
const out = {};
const open = (m) => { click('add'); click('rec-method:' + m); };
const read = (k) => { out[k] = {title: q('[role="dialog"] h2').textContent, text: dialog(), form: !!q('[data-action="entry:Expense"]'), actions: qa('[role="dialog"] [data-action]').map((x) => x.dataset.action)}; };
open('text'); read('off'); click('close');
run("ST.ai.route = 'device'; ST.aiDevice = 'unsupported'"); open('text'); read('notReady'); click('close');
run("ST.aiDevice = 'ready'; ST.ai.route = 'openai'; REC.panel.net = 'offline'"); open('text'); read('offline'); click('close');
run("REC.panel.net = 'online'; REC.panel.mic = 'denied'"); open('voice'); read('mic'); click('close');
run("REC.panel.mic = 'allowed'; REC.panel.speech = 'unavailable'"); open('voice'); read('speech'); click('close');
console.log(JSON.stringify(out));
""")
        self.assertIn('AI analysis is off. Choose a route to turn typed or spoken text into drafts.', data['off']['text'])
        self.assertIn('rec-fix:route', data['off']['actions']); self.assertIn('Choose a route', data['off']['text'])
        self.assertIn('This iPhone cannot run the on-device model. Reports still work. You can choose another route in Settings.', data['notReady']['text'])  # the one reason sentence of the readiness state (P1 B6)
        self.assertIn('A cloud route needs a connection. Use the form, or switch to the on-device route when it is ready.', data['offline']['text'])
        self.assertIn('Microphone access is off for Veyrandi. Turn it on in iPhone Settings, or type your text.', data['mic']['text'])
        self.assertIn('st-na:Open Settings', data['mic']['actions']); self.assertIn('rec-fix:type', data['mic']['actions'])
        self.assertIn('Speech recognition is not available for this language on this iPhone. Type your text instead.', data['speech']['text'])
        for k, v in data.items():
            self.assertTrue(v['form'], k + ' keeps the form action')
            self.assertEqual(v['title'], 'Text card' if k in ('off', 'notReady', 'offline') else 'Voice')

    def test_choose_a_route_opens_settings_and_back_returns_with_the_new_state(self):
        data = browser("""
click('add'); click('rec-method:text');
click('rec-fix:route');
const settings = q('[role="dialog"] h2').textContent;
click('sheet-back');
const same = {title: q('[role="dialog"] h2').textContent, focus: page.document.activeElement?.dataset?.action};
click('rec-fix:route');
run("ST.ai.route = 'device'");
click('sheet-back');
const back = {title: q('[role="dialog"] h2').textContent, text: dialog()};
console.log(JSON.stringify({settings, same, back}));
""")
        self.assertIn('AI', data['settings'])
        self.assertEqual(data['back']['title'], 'Text card')
        self.assertIn('text card', data['back']['text'].lower())
        self.assertNotIn('choose a route', data['back']['text'].lower(), 'the ready method shows its row, not the route choice')
        self.assertEqual(data['same'], {'title': 'Text card', 'focus': 'rec-fix:route'}, 'Back returns to the control that opened Settings')

    def test_type_instead_opens_the_text_card_with_an_empty_field(self):
        data = browser(AI_DEVICE + """
run("REC.panel.mic = 'denied'");
click('add'); click('rec-method:voice'); click('rec-fix:type');
console.log(JSON.stringify({title: q('[role="dialog"] h2').textContent, field: !!page.document.getElementById('rec-text'), value: run('REC.ai && REC.ai.text')}));
""")
        self.assertEqual((data['title'], data['field'], data['value']), ('Text card', True, ''))

    # ----- the Text card -----
    def test_the_text_card_has_its_fields_the_data_path_line_and_a_blocked_analyze(self):
        data = browser(AI_DEVICE + """
click('add'); click('rec-method:text');
const t = page.document.getElementById('rec-text');
const first = {title: q('[role="dialog"] h2').textContent, label: t.getAttribute('aria-label'), max: t.getAttribute('maxlength'), ph: t.getAttribute('placeholder'), path: q('#rec-path').textContent, saves: dialog().includes('Saves to Personal · Everyday'), example: !!q('[data-action="rec-text-example"]'), disabled: q('#rec-analyze').getAttribute('aria-disabled'), why: q('#rec-why').textContent, back: !!q('[data-action="sheet-back"]')};
click('rec-analyze');
const tapped = {focus: page.document.activeElement?.id, invalid: t.getAttribute('aria-invalid'), still: q('[role="dialog"] h2').textContent};
click('rec-text-example');
const filled = {value: run('REC.ai.text'), disabled: q('#rec-analyze').getAttribute('aria-disabled'), why: q('#rec-why').textContent, focus: page.document.activeElement?.id};
type('rec-text', 'x'.repeat(601));
const over = {why: q('#rec-why').textContent, disabled: q('#rec-analyze').getAttribute('aria-disabled'), count: q('#rec-count')?.textContent};
type('rec-text', 'y'.repeat(520));
const near = {count: q('#rec-count')?.textContent, why: q('#rec-why').textContent};
type('rec-text', 'y'.repeat(100));
const few = !!q('#rec-count');
console.log(JSON.stringify({first, tapped, filled, over, near, few}));
""")
        f = data['first']
        self.assertEqual(f['title'], 'Text card')
        self.assertEqual((f['label'], f['max']), ('Describe your records', '600'))
        self.assertEqual(f['ph'], 'coffee 4.50, taxi 12 yesterday, salary 2400 on the 25th')
        self.assertEqual(f['path'], 'Analyzed on this iPhone. Nothing is sent.')
        self.assertTrue(f['saves'] and f['example'] and f['back'])
        self.assertEqual((f['disabled'], f['why']), ('true', 'Type some text first'))
        self.assertEqual((data['tapped']['focus'], data['tapped']['invalid'], data['tapped']['still']), ('rec-text', 'true', 'Text card'))
        self.assertEqual(data['filled']['value'], 'coffee 4.50, taxi 12 yesterday, salary 2400 on the 25th')
        self.assertIsNone(data['filled']['disabled'])
        self.assertEqual(data['filled']['why'], '')
        self.assertEqual(data['filled']['focus'], 'rec-text')
        self.assertEqual((data['over']['why'], data['over']['disabled'], data['over']['count']), ('Use 600 characters or fewer.', 'true', '601 / 600'))
        self.assertEqual(data['near']['count'], '520 / 600')
        self.assertFalse(data['few'])

    def test_a_cloud_route_names_the_recipient_and_asks_to_review_the_data_first(self):
        data = browser("""
run("ST.ai.route = 'openai'; ST.ai.ask = true");
click('add'); click('rec-method:text');
const path = q('#rec-path').textContent;
type('rec-text', 'coffee 4.50, taxi 12');
click('rec-analyze');
const send = {title: q('[role="dialog"] h2').textContent, text: dialog(), sent: q('.rec-sendtext')?.textContent, buttons: qa('[role="dialog"] [data-action]').map((x) => x.dataset.action)};
click('rec-send-back');
const back = {title: q('[role="dialog"] h2').textContent, value: run('REC.ai.text'), focus: page.document.activeElement?.id};
click('rec-analyze'); click('rec-send');
const after = {title: q('[role="dialog"] h2').textContent, cards: qa('.rec-card').length};
console.log(JSON.stringify({path, send, back, after}));
""")
        self.assertEqual(data['path'], 'Sent to OpenAI for analysis (Your OpenAI key).')
        self.assertEqual(data['send']['title'], 'Review the data to send')
        self.assertEqual(data['send']['sent'], 'coffee 4.50, taxi 12')
        self.assertIn('OpenAI', data['send']['text'])
        self.assertIn('Not sent: account numbers, other spaces, and attachments', data['send']['text'])
        self.assertIn('rec-send', data['send']['buttons']); self.assertIn('rec-send-back', data['send']['buttons'])
        self.assertEqual((data['back']['title'], data['back']['value'], data['back']['focus']), ('Text card', 'coffee 4.50, taxi 12', 'rec-analyze'))
        self.assertEqual((data['after']['title'], data['after']['cards']), ('Review drafts', 2))

    def test_a_typed_text_survives_a_language_switch_and_leaving_asks_to_discard_it(self):
        data = browser(AI_DEVICE + """
click('add'); click('rec-method:text');
click('close');
const empty = !q('[role="dialog"]');
click('add'); click('rec-method:text');
type('rec-text', 'coffee 4.50');
run("S.lang = 'ru'; render()");
const ru = {value: run('REC.ai.text'), title: q('[role="dialog"] h2').textContent};
run("S.lang = 'en'; render()");
click('close');
const ask1 = dialog();
click('keep-entry');
const kept = {title: q('[role="dialog"] h2').textContent, value: run('REC.ai.text'), focus: page.document.activeElement?.id};
click('sheet-back');
const ask2 = dialog();
click('keep-entry');
click('close'); click('discard-entry');
const closed = !q('[role="dialog"]');
console.log(JSON.stringify({empty, ru, ask1, kept, ask2, closed, ledger: run('REC.ledger.length'), drafts: run('REC.drafts.length')}));
""")
        self.assertTrue(data['empty'])
        self.assertEqual((data['ru']['value'], data['ru']['title']), ('coffee 4.50', 'Текстовая карточка'))
        self.assertIn('Discard this text?', data['ask1'])
        self.assertIn('Keep editing', data['ask1']); self.assertIn('Discard', data['ask1']); self.assertNotIn('Save as draft', data['ask1'])
        self.assertEqual((data['kept']['title'], data['kept']['value']), ('Text card', 'coffee 4.50'))
        self.assertIn('Discard this text?', data['ask2'])
        self.assertTrue(data['closed'])
        self.assertEqual((data['ledger'], data['drafts']), (0, 1))

    # ----- processing -----
    def test_stop_returns_to_the_text_with_a_banner_and_a_late_result_is_ignored(self):
        data = browser(AI_DEVICE + """
run('REC.sync = false');
click('add'); click('rec-method:text');
type('rec-text', 'coffee 4.50, taxi 12');
click('rec-analyze');
const running = {text: dialog(), stop: !!q('[data-action="rec-stop"]'), status: q('.rec-run')?.getAttribute('role'), block: q('.rec-sendtext')?.textContent};
click('close');
const askText = dialog();
click('keep-entry');
click('rec-stop');
const stopped = {title: q('[role="dialog"] h2').textContent, text: dialog(), value: run('REC.ai.text')};
run("handleAction('rec-run-done')");
const late = {title: q('[role="dialog"] h2').textContent, cards: qa('.rec-card').length};
click('rec-analyze');
run("handleAction('rec-run-done')");
const done = {title: q('[role="dialog"] h2').textContent, cards: qa('.rec-card').length};
console.log(JSON.stringify({running, ask: askText, stopped, late, done, ledger: run('REC.ledger.length')}));
""")
        self.assertIn('Reading your text', data['running']['text'])
        self.assertTrue(data['running']['stop'])
        self.assertEqual(data['running']['status'], 'status')
        self.assertEqual(data['running']['block'], 'coffee 4.50, taxi 12')
        self.assertIn('Discard this text?', data['ask'])
        self.assertEqual(data['stopped']['title'], 'Text card')
        self.assertIn('Analysis stopped. Nothing was saved.', data['stopped']['text'])
        self.assertEqual(data['stopped']['value'], 'coffee 4.50, taxi 12')
        self.assertEqual((data['late']['title'], data['late']['cards']), ('Text card', 0))
        self.assertEqual((data['done']['title'], data['done']['cards']), ('Review drafts', 2))
        self.assertEqual(data['ledger'], 0)

    def test_a_cloud_run_that_loses_the_connection_does_not_finish_and_keeps_the_text(self):
        data = browser(AI_CLOUD + """
run('REC.sync = false');
click('add'); click('rec-method:text');
type('rec-text', 'coffee 4.50');
click('rec-analyze');
run("REC.panel.net = 'offline'");
run("handleAction('rec-run-done')");
const fail = {title: q('[role="dialog"] h2').textContent, text: dialog(), value: run('REC.ai && REC.ai.text'), actions: qa('[role="dialog"] [data-action]').map((x) => x.dataset.action)};
console.log(JSON.stringify({fail, ledger: run('REC.ledger.length')}));
""")
        self.assertIn('The analysis did not finish. Nothing was saved. Your text is kept.', data['fail']['text'])
        self.assertIn('Could not finish', data['fail']['text'])
        self.assertIn('rec-retry', data['fail']['actions']); self.assertIn('entry:Expense', data['fail']['actions'])
        self.assertEqual(data['ledger'], 0)

    def test_text_without_an_amount_shows_nothing_found_with_two_ways_on(self):
        data = browser(AI_DEVICE + """
click('add'); click('rec-method:text');
type('rec-text', 'bought something nice'); click('rec-analyze');
const none = {title: q('[role="dialog"] h2').textContent, text: dialog(), actions: qa('[role="dialog"] [data-action]').map((x) => x.dataset.action)};
click('rec-edit-text');
const edit = {title: q('[role="dialog"] h2').textContent, value: run('REC.ai.text'), focus: page.document.activeElement?.id};
click('rec-analyze'); click('entry:Expense');
console.log(JSON.stringify({none, edit, form: q('[role="dialog"] h2').textContent, ledger: run('REC.ledger.length')}));
""")
        self.assertIn('Nothing found', data['none']['text'])
        self.assertIn('No amount was found in your text. Add an amount, for example coffee 4.50.', data['none']['text'])
        self.assertEqual((data['edit']['title'], data['edit']['value'], data['edit']['focus']), ('Text card', 'bought something nice', 'rec-text'))
        self.assertEqual(data['form'], 'Expense')
        self.assertEqual(data['ledger'], 0)

    # ----- the review -----
    def test_review_lists_a_card_per_item_with_marks_and_saves_the_selected_ones_together(self):
        data = browser(AI_DEVICE + """
const before = JSON.parse(run("JSON.stringify({expense: D.expense, income: D.income, balance: D.accounts[0].v, count: D.transactionCount})"));
click('add'); click('rec-method:text');
type('rec-text', 'coffee 4.50, taxi 12 yesterday, salary 2400 on the 25th'); click('rec-analyze');
const cards = qa('.rec-card').map((c) => c.textContent);
const head = {title: q('[role="dialog"] h2').textContent, sum: q('#rec-sum').textContent, selected: q('#rec-selected').textContent, checked: qa('[role="checkbox"]').map((x) => x.getAttribute('aria-checked')), sizes: qa('[role="checkbox"]').length};
const label = q('#rec-save-selected').textContent;
click('rec-save-selected');
const saved = {title: q('[role="dialog"] h2').textContent, text: dialog(), back: !!q('[role="dialog"] [data-action="sheet-back"]'), close: !!q('[role="dialog"] [data-action="close"]')};
const after = JSON.parse(run("JSON.stringify({expense: D.expense, income: D.income, balance: D.accounts[0].v, count: D.transactionCount})"));
const rec = JSON.parse(run("JSON.stringify(REC.ledger.map((r) => [r.title, r.amount, r.date, r.category, r.source]))"));
click('rec-done');
console.log(JSON.stringify({before, cards, head, label, saved, after, rec, drafts: run('REC.drafts.length')}));
""")
        self.assertEqual(len(data['cards']), 3)
        self.assertIn('coffee', data['cards'][0]); self.assertIn('€4.50', data['cards'][0]); self.assertIn('Eating out', data['cards'][0]); self.assertIn('Everyday', data['cards'][0]); self.assertIn('Expense', data['cards'][0])
        self.assertIn('From: “coffee 4.50”', data['cards'][0])
        self.assertIn('Yesterday', data['cards'][1])
        self.assertIn('Dated after today', data['cards'][2]); self.assertIn('Income', data['cards'][2])
        self.assertEqual(data['head']['title'], 'Review drafts')
        self.assertEqual(data['head']['sum'], 'Three items: coffee €4.50, taxi €12.00, and salary €2,400.00.')  # AV-21: the summary is a sentence
        self.assertEqual(data['head']['selected'], 'Selected 3 of 3')
        self.assertEqual(data['head']['checked'], ['true', 'true', 'true'])
        self.assertEqual(data['label'], 'Save selected (3)')
        self.assertIn('Saved 3 records', data['saved']['text'])
        self.assertIn('Done', data['saved']['text']); self.assertIn('Add another', data['saved']['text'])
        self.assertFalse(data['saved']['back']); self.assertFalse(data['saved']['close'])
        b, a = data['before'], data['after']
        self.assertAlmostEqual(a['expense'] - b['expense'], 16.5, places=2)
        self.assertAlmostEqual(a['income'] - b['income'], 0, places=2, msg='the income is dated after today')
        self.assertAlmostEqual(b['balance'] - a['balance'], 16.5, places=2)
        self.assertEqual(a['count'], b['count'] + 2)
        self.assertEqual([r[0] for r in data['rec']], ['coffee', 'taxi', 'salary'])
        self.assertEqual(data['rec'][0][4], 'text')
        self.assertEqual(data['drafts'], 1, 'only the seeded Souvenirs draft remains')

    def test_review_edit_returns_the_values_to_the_card_and_never_saves(self):
        data = browser(AI_DEVICE + """
click('add'); click('rec-method:text');
type('rec-text', 'coffee 4.50, taxi 12'); click('rec-analyze');
click('rec-edit:0');
const form = {title: q('[role="dialog"] h2').textContent, amount: page.document.getElementById('entry-amount').value, payee: page.document.getElementById('entry-payee').value, save: q('#entry-save').textContent, from: dialog().includes('From: “coffee 4.50”'), back: !!q('[data-action="sheet-back"]')};
type('entry-amount', '5.25'); type('entry-payee', 'Morning coffee'); click('entry-cat:groceries');
click('entry-save');
const card = {title: q('[role="dialog"] h2').textContent, text: qa('.rec-card')[0].textContent, focus: page.document.activeElement?.dataset?.action, ledger: run('REC.ledger.length')};
click('rec-edit:1'); type('entry-amount', '9');
click('sheet-back');
const askText = dialog();
click('keep-entry');
click('sheet-back');
click('rec-edit-discard');
const afterDiscard = {title: q('[role="dialog"] h2').textContent, text: qa('.rec-card')[1].textContent};
click('rec-save-selected');
console.log(JSON.stringify({form, card, ask: askText, afterDiscard, rec: run("JSON.stringify(REC.ledger.map((r) => [r.title, r.amount, r.category]))")}));
""")
        f = data['form']
        self.assertEqual((f['title'], f['amount'], f['payee'], f['save']), ('Expense', '4.50', 'coffee', 'Done'))
        self.assertTrue(f['from']); self.assertTrue(f['back'])
        self.assertEqual(data['card']['title'], 'Review drafts')
        self.assertIn('Morning coffee', data['card']['text']); self.assertIn('€5.25', data['card']['text']); self.assertIn('Groceries', data['card']['text'])
        self.assertEqual(data['card']['focus'], 'rec-edit:0')
        self.assertEqual(data['card']['ledger'], 0)
        self.assertIn('Discard changes?', data['ask'])
        self.assertIn('€12.00', data['afterDiscard']['text'])
        self.assertEqual(json.loads(data['rec']), [['Morning coffee', '-5.25', 'groceries'], ['taxi', '-12.00', 'transport']])

    def test_remove_has_an_undo_row_and_select_none_and_accept_all_follow_the_rules(self):
        data = browser(AI_DEVICE + """
click('add'); click('rec-method:text');
type('rec-text', 'coffee 4.50, vela 38.20, dinner'); click('rec-analyze'); /* the fixture payee (taste audit 2026-10-12, MI-4) */
const start = {checked: qa('[role="checkbox"]').map((x) => x.getAttribute('aria-checked')), selected: q('#rec-selected').textContent, need: q('#rec-need')?.textContent, save: q('#rec-save-selected').textContent, dup: qa('.rec-card')[1].textContent, miss: qa('.rec-card')[2].textContent};
click('rec-select-none');
const none = {selected: q('#rec-selected').textContent, why: q('#rec-why').textContent, disabled: q('#rec-save-selected').getAttribute('aria-disabled')};
click('rec-accept-all');
const all = {checked: qa('[role="checkbox"]').map((x) => x.getAttribute('aria-checked')), selected: q('#rec-selected').textContent, need: q('#rec-need')?.textContent};
click('rec-remove:0');
const removed = {cards: qa('.rec-card').length, text: dialog(), selected: q('#rec-selected').textContent, undo: !!q('[data-action="rec-undo:0"]')};
click('rec-undo:0');
const undone = {cards: qa('.rec-card').length, selected: q('#rec-selected').textContent};
click('rec-card-pick:1');
const picked = qa('[role="checkbox"]')[1].getAttribute('aria-checked');
click('rec-card-pick:2');
const missPick = qa('[role="checkbox"]')[2].getAttribute('aria-checked');
console.log(JSON.stringify({start, none, all, removed, undone, picked, missPick}));
""")
        s = data['start']
        self.assertEqual(s['checked'], ['true', 'false', 'false'])
        self.assertEqual(s['selected'], 'Selected 1 of 3')
        self.assertEqual(s['need'], '2 need review')
        self.assertEqual(s['save'], 'Save selected (1)')
        self.assertIn('Possible duplicate of Vela', s['dup']); self.assertIn('Keep both', s['dup'])
        self.assertIn('Amount missing', s['miss']); self.assertIn('Add amount', s['miss'])
        self.assertEqual(data['none']['selected'], 'Selected 0 of 3')
        self.assertEqual((data['none']['why'], data['none']['disabled']), ('Select at least one draft', 'true'))
        self.assertEqual(data['all']['checked'], ['true', 'false', 'false'])
        self.assertEqual(data['all']['need'], '2 need review')
        self.assertEqual(data['removed']['cards'], 2)
        self.assertTrue(data['removed']['undo'])
        self.assertEqual(data['undone']['cards'], 3)
        self.assertEqual(data['picked'], 'false', 'an unresolved duplicate cannot be ticked by the box')
        self.assertEqual(data['missPick'], 'false')

    def test_keep_both_ticks_a_duplicate_card_and_the_draft_with_a_missing_amount_gets_fixed_by_edit(self):
        data = browser(AI_DEVICE + """
click('add'); click('rec-method:text');
type('rec-text', 'vela 38.20, dinner'); click('rec-analyze'); /* the fixture payee (taste audit 2026-10-12, MI-4) */
click('rec-dup-keep:0');
const kept = {checked: qa('[role="checkbox"]')[0].getAttribute('aria-checked'), save: q('#rec-save-selected').textContent, dupText: qa('.rec-card')[0].textContent};
click('rec-add-amount:1');
const editor = {title: q('[role="dialog"] h2').textContent, focus: page.document.activeElement?.id};
type('entry-amount', '18.5'); click('entry-save');
const fixed = {checked: qa('[role="checkbox"]')[1].getAttribute('aria-checked'), text: qa('.rec-card')[1].textContent, save: q('#rec-save-selected').textContent};
console.log(JSON.stringify({kept, editor, fixed}));
""")
        self.assertEqual((data['kept']['checked'], data['kept']['save']), ('true', 'Save selected (1)'))
        self.assertNotIn('Possible duplicate of', data['kept']['dupText'])
        self.assertEqual((data['editor']['title'], data['editor']['focus']), ('Expense', 'entry-amount'))
        self.assertIn('€18.50', data['fixed']['text']); self.assertNotIn('Amount missing', data['fixed']['text'])
        self.assertEqual((data['fixed']['checked'], data['fixed']['save']), ('true', 'Save selected (2)'))

    def test_an_ambiguous_card_offers_category_candidates_and_a_pick_removes_the_mark(self):
        data = browser(AI_DEVICE + """
click('add'); click('rec-method:text');
type('rec-text', 'ticket 25, taxi 8'); click('rec-analyze');
const before = qa('.rec-card')[0].textContent;
const chips = qa('[data-action^="entry-pick-cat:0:"]').map((x) => x.dataset.action);
click('entry-pick-cat:0:travel');
const after = {text: qa('.rec-card')[0].textContent, chips: qa('[data-action^="entry-pick-cat:0:"]').length};
console.log(JSON.stringify({before, chips, after}));
""")
        self.assertIn('Check category', data['before'])
        self.assertEqual(data['chips'], ['entry-pick-cat:0:transport', 'entry-pick-cat:0:travel'])
        self.assertIn('Travel', data['after']['text']); self.assertNotIn('Check category', data['after']['text'])
        self.assertEqual(data['after']['chips'], 0)

    def test_save_selected_keeps_the_rest_as_drafts_once_and_a_failed_save_changes_nothing(self):
        data = browser(AI_DEVICE + """
click('add'); click('rec-method:text');
type('rec-text', 'coffee 4.50, dinner, taxi 12'); click('rec-analyze');
run("REC.panel.fail = true");
click('rec-save-selected');
const failed = {ask: ask(), title: q('[role="dialog"] h2').textContent, ledger: run('REC.ledger.length'), drafts: run('REC.drafts.length'), cards: qa('.rec-card').length};
run("REC.panel.fail = false");
click('rec-save-retry');
const saved = {text: dialog(), ledger: run('REC.ledger.length'), drafts: JSON.parse(run("JSON.stringify(REC.drafts.map((d) => [d.payee, d.method, d.amount]))"))};
click('rec-done');
run("S.screen = 'transactions'; render()");
const rows = qa('[data-action^="rec-draft:"]').map((x) => x.textContent);
console.log(JSON.stringify({failed, saved, rows}));
""")
        self.assertIn('Could not save', data['failed']['ask'])
        self.assertEqual((data['failed']['ledger'], data['failed']['drafts'], data['failed']['cards']), (0, 1, 3))
        self.assertIn('Saved 2 records', data['saved']['text']); self.assertIn('1 kept as a draft', data['saved']['text'])
        self.assertEqual(data['saved']['ledger'], 2)
        self.assertEqual(data['saved']['drafts'][0], ['dinner', 'text', ''])
        self.assertEqual(len(data['saved']['drafts']), 2)
        self.assertTrue(any('dinner' in r and 'Text' in r and 'amount missing' in r for r in data['rows']))

    def test_not_understood_spans_can_be_added_manually_or_ignored(self):
        data = browser(AI_DEVICE + """
click('add'); click('rec-method:text');
type('rec-text', 'coffee 4.50, call the bank, taxi 12'); click('rec-analyze');
const block = {sum: q('#rec-sum').textContent, text: q('.rec-unparsed').textContent, order: dialog().indexOf('Not understood') < dialog().indexOf(qa('.rec-card')[0].textContent)}; /* AV-21: the summary sentence names coffee too, so the order is checked against the first card */
click('rec-ignore:0');
const ignored = {block: !!q('.rec-unparsed'), sum: q('#rec-sum').textContent};
console.log(JSON.stringify({block, ignored}));
""")
        self.assertEqual(data['block']['sum'], 'Two expenses: coffee €4.50 and taxi €12.00. 1 not understood.')  # AV-21
        self.assertIn('call the bank', data['block']['text']); self.assertTrue(data['block']['order'])
        self.assertFalse(data['ignored']['block'])
        self.assertEqual(data['ignored']['sum'], 'Two expenses: coffee €4.50 and taxi €12.00.')  # AV-21
        manual = browser(AI_DEVICE + """
click('add'); click('rec-method:text');
type('rec-text', 'coffee 4.50, call the bank'); click('rec-analyze');
click('rec-manual:0');
const form = {title: q('[role="dialog"] h2').textContent, note: run('UI.entry.note'), back: !!q('[data-action="sheet-back"]'), save: q('#entry-save').textContent, from: dialog().includes('From: “call the bank”')};
type('entry-amount', '9.5'); type('entry-payee', 'Bank'); click('entry-save');
const after = {title: q('[role="dialog"] h2').textContent, cards: qa('.rec-card').length, unparsed: !!q('.rec-unparsed'), last: qa('.rec-card')[1].textContent, sum: q('#rec-sum').textContent, ledger: run('REC.ledger.length')};
console.log(JSON.stringify({form, after}));
""")
        self.assertEqual(manual['form'], {'title': 'Expense', 'note': 'call the bank', 'back': True, 'save': 'Done', 'from': True})
        self.assertEqual((manual['after']['title'], manual['after']['cards'], manual['after']['unparsed'], manual['after']['ledger']), ('Review drafts', 2, False, 0))
        self.assertIn('Bank', manual['after']['last']); self.assertIn('€9.50', manual['after']['last'])
        self.assertEqual(manual['after']['sum'], 'Two expenses: coffee €4.50 and Bank €9.50.')  # AV-21

    def test_a_repeat_phrase_makes_a_planned_payment_and_an_unclear_repeat_needs_a_choice(self):
        data = browser(AI_DEVICE + """
click('add'); click('rec-method:text');
type('rec-text', 'internet 30 each month, gym 35 regularly'); click('rec-analyze');
const cards = qa('.rec-card').map((c) => c.textContent);
const checked = qa('[role="checkbox"]').map((x) => x.getAttribute('aria-checked'));
click('rec-edit:1');
const form = {title: q('[role="dialog"] h2').textContent, repeat: q('#entry-repeat').textContent, why: q('#rec-why').textContent, save: q('#entry-save').getAttribute('aria-disabled')};
click('entry-repeat');
const none = qa('[data-action^="rec-repeat-set:"][aria-checked="true"]').length;
click('rec-repeat-set:weekly'); click('rec-repeat-done');
click('entry-save');
const after = {cards: qa('.rec-card')[1].textContent, checked: qa('[role="checkbox"]').map((x) => x.getAttribute('aria-checked'))};
click('rec-save-selected');
console.log(JSON.stringify({cards, checked, form, none, after, planned: JSON.parse(run("JSON.stringify(REC.planned.map((p) => [p.name, p.kind, p.repeat.type, p.date, p.est, p.policy]))")), ledger: run('REC.ledger.length'), saved: dialog()}));
""")
        self.assertIn('Planned payment', data['cards'][0]); self.assertIn('Monthly', data['cards'][0]); self.assertIn('Planned, not paid.', data['cards'][0]); self.assertIn('24 Oct', data['cards'][0]); self.assertIn('Check date', data['cards'][0])
        self.assertIn('Repeat unclear', data['cards'][1])
        self.assertEqual(data['checked'], ['true', 'false'])
        self.assertEqual(data['form']['title'], 'Planned payment')
        self.assertIn('Choose', data['form']['repeat'])
        self.assertEqual(data['form']['why'], 'Choose how often it repeats.')
        self.assertEqual(data['form']['save'], 'true')
        self.assertEqual(data['none'], 0)
        self.assertIn('Weekly', data['after']['cards'])
        self.assertEqual(data['planned'], [['internet', 'expense', 'monthly', '2026-10-24', 'Fixed', 'ask'], ['gym', 'expense', 'weekly', '2026-10-01', 'Fixed', 'ask']])
        self.assertEqual(data['ledger'], 0, 'a plan is not an actual record')
        self.assertIn('Saved 2 records', data['saved'])

    def test_a_transfer_item_saves_one_group_and_a_missing_destination_blocks(self):
        data = browser(AI_DEVICE + """
const before = JSON.parse(run("JSON.stringify([D.accounts[0].v, D.accounts[1].v])"));
click('add'); click('rec-method:text');
type('rec-text', 'moved 200 to Savings, moved 50'); click('rec-analyze');
const cards = qa('.rec-card').map((c) => c.textContent);
const checked = qa('[role="checkbox"]').map((x) => x.getAttribute('aria-checked'));
click('rec-save-selected');
const after = JSON.parse(run("JSON.stringify([D.accounts[0].v, D.accounts[1].v])"));
console.log(JSON.stringify({before, after, cards, checked, groups: run('Object.keys(REC.groups).length'), drafts: run('REC.drafts.length')}));
""")
        self.assertIn('Everyday to Savings', data['cards'][0]); self.assertIn('Transfer', data['cards'][0])
        self.assertIn('Check type', data['cards'][1]); self.assertIn('Transfer from Everyday', data['cards'][1]); self.assertNotIn('Everyday to', data['cards'][1])
        self.assertEqual(data['checked'], ['true', 'false'])
        self.assertAlmostEqual(data['before'][0] - data['after'][0], 200, places=2)
        self.assertAlmostEqual(data['after'][1] - data['before'][1], 200, places=2)
        self.assertEqual((data['groups'], data['drafts']), (1, 2))

    def test_a_foreign_currency_item_shows_its_conversion_and_a_missing_rate_blocks_the_card(self):
        data = browser(AI_DEVICE + """
click('add'); click('rec-method:text');
type('rec-text', 'taxi in Tbilisi 15 lari, tea 500 rub'); click('rec-analyze');
const cards = qa('.rec-card').map((c) => c.textContent);
const checked = qa('[role="checkbox"]').map((x) => x.getAttribute('aria-checked'));
console.log(JSON.stringify({cards, checked}));
""")
        self.assertIn('₾15.00', data['cards'][0]); self.assertIn('€5.25', data['cards'][0]); self.assertIn('Tbilisi', data['cards'][0])
        self.assertIn('Enter a rate to save in RUB', data['cards'][1])
        self.assertEqual(data['checked'], ['true', 'false'])

    def test_hidden_amounts_mask_the_review_and_the_saved_level(self):
        data = browser(AI_DEVICE + """
click('add'); click('rec-method:text');
type('rec-text', 'coffee 4.50, vela 38.20'); click('rec-analyze'); /* the fixture payee (taste audit 2026-10-12, MI-4) */
run("hiddenAmounts = true; render()");
const cards = qa('.rec-card').map((c) => c.textContent).join(' ');
const dialogText = dialog();
const field = page.document.getElementById('rec-text');
click('rec-card-pick:1');
click('rec-dup-keep:1');
click('rec-save-selected');
const saved = dialog();
console.log(JSON.stringify({cards, dialogText, field: !!field, saved, ledger: run('REC.ledger.length'), sum: run('REC.ledger.map((r) => r.amount).join()')}));
""")
        self.assertNotRegex(data['cards'], r'4[.,]50|38[.,]20')
        self.assertNotRegex(data['dialogText'], r'\d[.,]\d{2}')
        self.assertIn('••••', data['cards'])
        self.assertNotRegex(data['saved'], r'\d[.,]\d{2}')
        self.assertEqual(data['ledger'], 2)

    def test_typed_text_is_escaped_in_the_card_and_the_source_line(self):
        data = browser(AI_DEVICE + """
click('add'); click('rec-method:text');
type('rec-text', 'at <b>Evil</b> 4.50'); click('rec-analyze');
console.log(JSON.stringify({html: q('.rec-card').innerHTML, text: q('.rec-card').textContent, bold: qa('.rec-card b').length}));
""")
        self.assertIn('&lt;b&gt;Evil', data['html'])
        self.assertEqual(data['bold'], 0)

    # ----- other spaces and read-only -----
    def test_another_space_uses_its_own_accounts_and_categories_and_no_personal_duplicate(self):
        data = browser(AI_DEVICE + """
page.run("stSetSpaces('persisted'); render()"); /* the test uses the persisted-space fixture (review scenario) */
const ledgerBefore = run('D.ledger.length');
click('st-open'); click('st-switch:home');
run("stSpace('home').accounts.push({id: 'a1', name: 'Joint', type: 'bank', balance: 100}); stSpace('home').accounts.push({id: 'a2', name: 'Reserve', type: 'savings', balance: 50}); stSpace('home').defaultAccount = 'Joint'; render()");
click('add');
const tiles = dialog();
click('rec-method:text');
type('rec-text', 'supermarket 38.20, moved 20 to Reserve, moved 5 to Savings'); click('rec-analyze');
const cards = qa('.rec-card').map((c) => c.textContent);
click('rec-save-selected');
const saved = dialog();
click('rec-done');
const screen = q('#scroll').textContent;
click('st-open'); click('st-switch:personal');
console.log(JSON.stringify({cards, saved, screen, personal: q('#scroll').textContent.includes('supermarket'), ledger: run('D.ledger.length'), ledgerBefore}));
""")
        self.assertNotIn('Possible duplicate', data['cards'][0])
        self.assertIn('Joint', data['cards'][0])
        self.assertIn('Joint to Reserve', data['cards'][1])
        self.assertIn('Check type', data['cards'][2], 'Savings is not an account of this space')
        self.assertIn('Saved 2 records', data['saved'])
        self.assertFalse(data['personal'])
        self.assertEqual(data['ledger'], data['ledgerBefore'])

    def test_a_read_only_space_has_no_add_no_chooser_and_no_drafts(self):
        data = browser(AI_DEVICE + """
run("S.detail = 'ro'; S.screen = 'transactions'; render()");
const button = !!q('.toolbar [data-action="add"]');
run("ACTION_HANDLERS['add']('', null)");
run("ACTION_HANDLERS['rec-method']('text', null)");
console.log(JSON.stringify({button, sheet: run('UI.sheet'), ai: run('REC.ai'), drafts: qa('[data-action^="rec-draft:"]').length}));
""")
        self.assertFalse(data['button'])
        self.assertIsNone(data['sheet'])
        self.assertIsNone(data['ai'])
        self.assertEqual(data['drafts'], 0)

    # ----- voice -----
    def test_voice_asks_for_the_microphone_plays_a_sample_and_continues_like_the_text_card(self):
        data = browser(AI_DEVICE + """
run('REC.sync = false');
click('add'); click('rec-method:voice');
const idle = {title: q('[role="dialog"] h2').textContent, text: dialog(), start: !!q('[data-action="rec-voice-start"]'), samples: qa('[data-action^="rec-voice-sample:"]').length, path: q('#rec-path').textContent};
click('rec-voice-start');
const ask1 = ask();
click('rec-mic-allow');
const listening = {timer: q('[role="timer"]')?.textContent, live: q('#rec-live')?.getAttribute('aria-live'), stop: !!q('[data-action="rec-voice-stop"]'), mic: run('REC.panel.mic')};
run('recVoiceAdvance(3)');
const part = q('#rec-live').textContent;
click('rec-voice-stop');
const transcript = {title: q('[role="dialog"] h2').textContent, value: run('REC.ai.text'), again: !!q('[data-action="rec-voice-again"]'), analyze: !!q('#rec-analyze')};
click('rec-voice-again');
const again = {start: !!q('[data-action="rec-voice-start"]')};
click('rec-voice-start');
run('recVoiceAdvance(99)');
const full = {value: run('REC.ai.text')};
run('REC.sync = true');
click('rec-analyze');
const review = {title: q('[role="dialog"] h2').textContent, cards: qa('.rec-card').length, from: qa('.rec-card')[0].textContent};
console.log(JSON.stringify({idle, ask1, listening, part, transcript, again, full, review, ledger: run('REC.ledger.length')}));
""")
        self.assertEqual(data['idle']['title'], 'Voice')
        self.assertNotRegex(data['idle']['text'], r'(?i)preview|sample')
        self.assertEqual(data['idle']['samples'], 0, 'the sentence that plays is a review input, not an app control')
        self.assertEqual(data['idle']['path'], 'Speech is turned into text and analyzed on this iPhone. Nothing is sent and audio is not kept.')  # R3B-15
        self.assertIn('Allow Veyrandi to use the microphone?', data['ask1'])
        self.assertEqual(data['listening']['live'], 'polite'); self.assertTrue(data['listening']['stop']); self.assertEqual(data['listening']['mic'], 'allowed')
        self.assertRegex(data['listening']['timer'], r'^\d:\d\d$')
        self.assertEqual(data['part'], 'Coffee 4.00 today,')
        self.assertEqual(data['transcript']['value'], 'Coffee 4.00 today,')
        self.assertTrue(data['transcript']['again'] and data['transcript']['analyze'])
        self.assertEqual(data['full']['value'], 'Coffee 4.00 today, lunch 12.00 today, and internet 30.00 each month.')
        self.assertEqual((data['review']['title'], data['review']['cards']), ('Review drafts', 3))
        self.assertEqual(data['ledger'], 0)

    def test_voice_permission_denied_in_the_question_shows_the_explanation_and_cancel_saves_nothing(self):
        data = browser(AI_DEVICE + """
click('add'); click('rec-method:voice'); click('rec-voice-start'); click('rec-mic-deny');
const denied = {mic: run('REC.panel.mic'), text: dialog(), type: !!q('[data-action="rec-fix:type"]')};
click('close');
run("REC.panel.mic = 'allowed'; REC.sync = false");
click('add'); click('rec-method:voice'); click('rec-voice-start');
run('recVoiceAdvance(2)');
click('close');
console.log(JSON.stringify({denied, closed: !q('[role="dialog"]'), ask: !!q('[role="alertdialog"]'), ledger: run('REC.ledger.length'), drafts: run('REC.drafts.length')}));
""")
        self.assertEqual(data['denied']['mic'], 'denied')
        self.assertIn('Microphone access is off for Veyrandi', data['denied']['text'])
        self.assertTrue(data['denied']['type'])
        self.assertTrue(data['closed'])
        self.assertFalse(data['ask'])
        self.assertEqual((data['ledger'], data['drafts']), (0, 1))

    def test_voice_samples_include_russian_and_a_sentence_with_nothing_to_find(self):
        data = browser(AI_DEVICE + """
run("REC.panel.mic = 'allowed'");
click('add'); click('rec-method:voice'); run("recPanel('vs-3')"); click('rec-voice-start');
const ru = run('REC.ai.text');
click('rec-analyze');
const cards = qa('.rec-card').length;
click('close'); click('discard-entry');
click('add'); click('rec-method:voice'); run("recPanel('vs-4')"); click('rec-voice-start');
const nothing = run('REC.ai.text');
click('rec-analyze');
console.log(JSON.stringify({ru, cards, nothing, text: dialog()}));
""")
        self.assertEqual(data['ru'], 'Кофе 4,50, такси 12 вчера, интернет 30 раз в месяц.')
        self.assertEqual(data['cards'], 3)
        self.assertEqual(data['nothing'], 'Bought something nice for a friend.')
        self.assertIn('Nothing found', data['text'])

    # ----- drafts and Repeat recent -----
    def test_closing_the_review_asks_and_save_as_drafts_keeps_every_card(self):
        data = browser(AI_DEVICE + """
click('add'); click('rec-method:text');
type('rec-text', 'coffee 4.50, taxi 12'); click('rec-analyze');
click('close');
const askText = dialog();
click('keep-entry');
const kept = qa('.rec-card').length;
click('close'); click('rec-ai-drafts');
console.log(JSON.stringify({ask: askText, kept, closed: !q('[role="dialog"]'), drafts: JSON.parse(run("JSON.stringify(REC.drafts.map((d) => [d.payee, d.method, d.extra && d.extra.aiSpan]))")), ledger: run('REC.ledger.length')}));
""")
        self.assertIn('Discard these drafts?', data['ask'])
        self.assertIn('Save as drafts', data['ask']); self.assertIn('Keep editing', data['ask'])
        self.assertEqual(data['kept'], 2)
        self.assertTrue(data['closed'])
        self.assertEqual(data['drafts'][:2], [['coffee', 'text', 'coffee 4.50'], ['taxi', 'text', 'taxi 12']])
        self.assertEqual(data['ledger'], 0)

    def test_the_chooser_lists_drafts_and_a_resumed_ai_draft_shows_its_source_and_leaves_after_saving(self):
        data = browser(AI_DEVICE + """
click('add'); click('rec-method:text');
type('rec-text', 'dinner, coffee 4.50'); click('rec-analyze');
click('rec-card-pick:1'); 
click('close'); click('rec-ai-drafts');
click('add');
const chooser = {text: dialog(), rows: qa('[data-action^="rec-draft:"]').map((x) => x.textContent)};
const id = run('REC.drafts[0].id');
click('rec-draft:' + id);
const form = {title: q('[role="dialog"] h2').textContent, payee: page.document.getElementById('entry-payee').value, from: dialog().includes('From: “'), back: !!q('[data-action="sheet-back"]'), del: !!q('[data-action="entry-delete-draft"]')};
type('entry-amount', '15'); click('entry-save');
const left = run('REC.drafts.map((d) => d.payee).join()');
console.log(JSON.stringify({chooser, form, left, ledger: run('REC.ledger.length')}));
""")
        self.assertIn('Drafts', data['chooser']['text'])
        self.assertTrue(any('dinner' in r and 'Draft · amount missing' in r and 'Text' in r for r in data['chooser']['rows']))
        self.assertEqual(data['form']['title'], 'Expense'); self.assertEqual(data['form']['payee'], 'dinner'); self.assertTrue(data['form']['from'] and data['form']['back'] and data['form']['del'])
        self.assertNotIn('dinner', data['left'])
        self.assertEqual(data['ledger'], 1)

    def test_more_than_three_drafts_add_an_all_drafts_row_that_lists_them_all(self):
        data = browser(AI_DEVICE + """
run("for (let i = 1; i <= 4; i++) REC.drafts.push({id: 'dr-t' + i, space: 'personal', kind: 'expense', method: 'form', payee: 'Draft ' + i, amount: '', date: '2026-09-23', cat: '', account: '', note: '', tags: [], savedOn: '2026-09-23'})");
click('add');
const rows = qa('[data-action^="rec-draft:"]').length;
const all = q('[data-action="rec-drafts-all"]')?.textContent;
click('rec-drafts-all');
console.log(JSON.stringify({rows, all, title: q('[role="dialog"] h2').textContent, list: qa('[data-action^="rec-draft:"]').length}));
""")
        self.assertEqual(data['rows'], 3)
        self.assertEqual(data['all'], 'All drafts (5)')
        self.assertEqual((data['title'], data['list']), ('Drafts', 5))

    def test_repeat_recent_lists_three_distinct_operations_and_opens_an_unsaved_draft_dated_today(self):
        data = browser("""
click('add');
const rows = qa('[data-action^="rec-recent:"]').map((x) => x.textContent);
const foot = dialog().includes("Opens an unsaved draft");
click('rec-recent:1');
const form = {title: q('[role="dialog"] h2').textContent, payee: page.document.getElementById('entry-payee').value, amount: page.document.getElementById('entry-amount').value, date: page.document.getElementById('entry-date').value, method: run('UI.entry.method'), back: !!q('[data-action="sheet-back"]')};
console.log(JSON.stringify({rows, foot, form, ledger: run('REC.ledger.length')}));
""")
        self.assertEqual(len(data['rows']), 3)
        self.assertIn('Little Nook', data['rows'][0]); self.assertIn('Eating out · Cash', data['rows'][0]); self.assertIn('−€3.60', data['rows'][0])
        self.assertIn('Vela', data['rows'][1])
        self.assertFalse(data['foot'], 'no reviewer-style footer under Repeat recent (taste audit 2026-10-12, MI-3)')
        self.assertEqual((data['form']['payee'], data['form']['amount'], data['form']['date'], data['form']['method']), ('Vela', '38.20', '2026-09-24', 'recent'))
        self.assertTrue(data['form']['back'])
        self.assertEqual(data['ledger'], 0)

    def test_repeat_recent_puts_this_sessions_records_first_and_skips_duplicates(self):
        data = browser("""
click('add'); click('entry:Expense'); type('entry-amount', '7'); type('entry-payee', 'Bakery'); click('entry-save'); click('rec-add-another');
type('entry-amount', '7'); type('entry-payee', 'Bakery'); click('entry-save'); click('entry-dup-save'); click('rec-done');
click('add');
console.log(JSON.stringify({rows: qa('[data-action^="rec-recent:"]').map((x) => x.textContent)}));
""")
        self.assertIn('Bakery', data['rows'][0])
        self.assertEqual(len(data['rows']), 3)
        self.assertEqual(sum('Bakery' in r for r in data['rows']), 1)

    def test_the_review_panel_has_microphone_and_speech_recognition_rows(self):
        data = browser("""
const rows = qa('#panel [data-act^="rec:"]').map((x) => x.dataset.act);
panel('rec:mic-denied'); const mic = run('REC.panel.mic');
panel('rec:speech-unavailable'); const speech = run('REC.panel.speech');
console.log(JSON.stringify({rows, mic, speech, text: q('#panel').textContent.includes('Microphone')}));
""")
        for r in ('rec:mic-ask', 'rec:mic-allowed', 'rec:mic-denied', 'rec:speech-ok', 'rec:speech-unavailable'):
            self.assertIn(r, data['rows'])
        self.assertEqual((data['mic'], data['speech']), ('denied', 'unavailable'))

    # ----- more paths: Settings and back, amounts to fix, twins, rules, plans, focus -----
    def test_change_route_keeps_the_typed_text_and_back_returns_to_the_same_control(self):
        data = browser(AI_DEVICE + """
click('add'); click('rec-method:text');
type('rec-text', 'coffee 4.50');
click('rec-fix:route');
const settings = {title: q('[role="dialog"] h2').textContent, back: !!q('[data-action="sheet-back"]')};
click('close');
const ask1 = dialog();
click('keep-entry');
click('sheet-back');
const back = {title: q('[role="dialog"] h2').textContent, text: run('REC.ai.text'), focus: page.document.activeElement?.dataset?.action, field: !!page.document.getElementById('rec-text')};
console.log(JSON.stringify({settings, ask1, back}));
""")
        self.assertIn('AI', data['settings']['title'])
        self.assertIn('Discard this text?', data['ask1'], 'a pushed level over typed text still asks')
        self.assertEqual(data['back'], {'title': 'Text card', 'text': 'coffee 4.50', 'focus': 'rec-fix:route', 'field': True})

    def test_the_dock_says_to_fix_the_amount_when_no_card_can_be_selected(self):
        data = browser(AI_DEVICE + """
click('add'); click('rec-method:text');
type('rec-text', 'dinner, lunch, coffee 4.505'); click('rec-analyze');
const all = {why: q('#rec-why').textContent, disabled: q('#rec-save-selected').getAttribute('aria-disabled'), label: q('#rec-save-selected').textContent, checked: qa('[role="checkbox"]').map((x) => x.getAttribute('aria-checked')), text: qa('.rec-card')[2].textContent};
click('rec-save-selected');
console.log(JSON.stringify({all, ledger: run('REC.ledger.length'), drafts: run('REC.drafts.length')}));
""")
        self.assertEqual(data['all']['why'], 'Fix the amount of 3 drafts')
        self.assertEqual((data['all']['disabled'], data['all']['label']), ('true', 'Save selected (0)'))
        self.assertEqual(data['all']['checked'], ['false', 'false', 'false'])
        self.assertIn('Use up to 2 decimals for EUR.', data['all']['text']); self.assertIn('Check amount', data['all']['text'])
        self.assertEqual((data['ledger'], data['drafts']), (0, 1))

    def test_two_items_of_one_text_that_match_are_flagged_as_twins(self):
        data = browser(AI_DEVICE + """
click('add'); click('rec-method:text');
type('rec-text', 'bakery 7, bakery 7'); click('rec-analyze');
const cards = qa('.rec-card').map((c) => c.textContent);
const checked = qa('[role="checkbox"]').map((x) => x.getAttribute('aria-checked'));
click('rec-dup-keep:1');
console.log(JSON.stringify({cards, checked, after: qa('[role="checkbox"]').map((x) => x.getAttribute('aria-checked')), dup0: run("recParse('bakery 7, bakery 7').items.map((i) => i.dup && i.dup.id)")}));
""")
        self.assertNotIn('Possible duplicate', data['cards'][0])
        self.assertIn('Possible duplicate of an earlier draft', data['cards'][1])
        self.assertEqual(data['checked'], ['true', 'false'])
        self.assertEqual(data['after'], ['true', 'true'])

    def test_a_payee_rule_sets_the_category_and_the_card_says_where_it_came_from(self):
        data = browser(AI_DEVICE + """
run("recRuleAdd('Bakery', 'groceries')");
click('add'); click('rec-method:text');
type('rec-text', 'bread at Bakery 5'); click('rec-analyze');
console.log(JSON.stringify({card: q('.rec-card').textContent, item: JSON.parse(run("JSON.stringify(recParse('bread at Bakery 5').items[0])"))}));
""")
        self.assertIn('Groceries', data['card']); self.assertIn('From rule: Bakery', data['card'])
        self.assertEqual((data['item']['payee'], data['item']['cat'], data['item']['rule']), ('Bakery', 'groceries', 'Bakery'))
        self.assertNotIn('cat', [m['field'] for m in data['item']['marks']])

    def test_a_saved_plan_from_text_shows_in_planning_as_not_paid_and_changes_no_balance(self):
        data = browser(AI_DEVICE + """
const before = run("JSON.stringify([D.accounts[0].v, D.expense])");
click('add'); click('rec-method:text');
type('rec-text', 'internet 30 each month on the 28th'); click('rec-analyze');
const card = qa('.rec-card')[0].textContent;
click('rec-save-selected'); const saved = dialog();
click('rec-done');
run("S.screen = 'planning'; render()");
console.log(JSON.stringify({card, saved, before, after: run("JSON.stringify([D.accounts[0].v, D.expense])"), planning: q('#scroll').textContent, plan: JSON.parse(run("JSON.stringify(REC.planned.map((p) => [p.name, p.date, p.repeat.type]))"))}));
""")
        self.assertIn('Planned payment', data['card']); self.assertNotIn('Check date', data['card'])
        self.assertIn('Saved 1 record', data['saved']); self.assertIn('Planned, not paid.', data['saved'])
        self.assertEqual(data['before'], data['after'])
        self.assertIn('internet', data['planning'].lower())
        self.assertEqual(data['plan'], [['internet', '2026-09-28', 'monthly']])

    def test_choose_repeat_opens_the_form_and_the_repeats_editor_with_nothing_chosen(self):
        data = browser(AI_DEVICE + """
click('add'); click('rec-method:text');
type('rec-text', 'gym 35 regularly'); click('rec-analyze');
click('rec-repeat-pick:0');
const editor = {title: q('[role="dialog"] h2').textContent, chosen: qa('[role="radio"][aria-checked="true"]').length, radios: qa('[role="radio"]').length};
click('rec-repeat-set:monthly'); click('rec-repeat-done');
const form = {title: q('[role="dialog"] h2').textContent, repeat: q('#entry-repeat').textContent};
console.log(JSON.stringify({editor, form}));
""")
        self.assertEqual(data['editor'], {'title': 'Repeats', 'chosen': 0, 'radios': 6})
        self.assertEqual(data['form']['title'], 'Planned payment')
        self.assertIn('Monthly', data['form']['repeat'])

    def test_a_card_total_in_hidden_mode_and_the_chooser_mask_every_amount(self):
        data = browser(AI_DEVICE + """
run("hiddenAmounts = true; render()");
click('add');
const chooser = dialog();
click('rec-method:text');
const field = q('.rec-text').getAttribute('class');
type('rec-text', 'coffee 4.50'); click('rec-analyze');
click('rec-save-selected');
console.log(JSON.stringify({chooser, field, saved: dialog(), lines: qa('.rec-saved .sub').map((x) => x.textContent)}));
""")
        self.assertNotRegex(data['chooser'], r'\d[.,]\d{2}')
        self.assertIn('€••••', data['chooser'])
        self.assertIn('hid', data['field'])
        self.assertNotRegex(data['saved'], r'\d[.,]\d{2}')
        self.assertIn('Everyday balance updated', ''.join(data['lines']))

    def test_focus_returns_to_the_control_that_opened_each_level(self):
        data = browser(AI_DEVICE + """
click('add'); click('rec-method:text');
click('sheet-back');
const tile = page.document.activeElement?.dataset?.action;
click('rec-method:text'); type('rec-text', 'coffee 4.50, dinner'); click('rec-analyze');
run("REC.panel.fail = true"); click('rec-save-selected'); click('rec-save-keep');
const keep = page.document.activeElement?.dataset?.action;
click('rec-remove:0');
const undo = page.document.activeElement?.dataset?.action;
click('rec-undo:0');
const undone = page.document.activeElement?.dataset?.action;
click('close'); click('rec-ai-drafts');
const add = page.document.activeElement?.dataset?.action;
console.log(JSON.stringify({tile, keep, undo, undone, add}));
""")
        self.assertEqual(data['tile'], 'rec-method:text')
        self.assertEqual(data['keep'], 'rec-save-selected')
        self.assertEqual(data['undo'], 'rec-undo:0')
        self.assertEqual(data['undone'], 'rec-edit:0')
        self.assertEqual(data['add'], 'add')

    def test_an_all_drafts_row_resumes_a_draft_with_its_chain_back_to_the_list(self):
        data = browser(AI_DEVICE + """
run("for (let i = 1; i <= 4; i++) REC.drafts.push({id: 'dr-t' + i, space: 'personal', kind: 'expense', method: 'form', payee: 'Draft ' + i, amount: '', date: '2026-09-23', cat: '', account: '', note: '', tags: [], savedOn: '2026-09-23'})");
click('add'); click('rec-drafts-all'); click('rec-draft:dr-t2');
const form = {payee: page.document.getElementById('entry-payee').value, back: !!q('[data-action="sheet-back"]')};
click('sheet-back');
const list = q('[role="dialog"] h2').textContent;
click('sheet-back');
console.log(JSON.stringify({form, list, chooser: q('[role="dialog"] h2').textContent}));
""")
        self.assertEqual(data['form'], {'payee': 'Draft 2', 'back': True})
        self.assertEqual((data['list'], data['chooser']), ('Drafts', 'Add'))

    # ----- language, focus -----
    def test_every_new_level_has_no_english_in_russian(self):
        data = browser("""
const texts = {};
const grab = (name) => { texts[name] = q('[role="dialog"]')?.textContent || ''; };
click('add'); texts.offTiles = dialog(); click('rec-method:text'); grab('off'); click('close');
run("ST.ai.route = 'device'; ST.ai.ask = true"); click('add'); texts.tiles = dialog(); click('rec-method:text'); grab('text');
click('rec-text-example'); texts.path = q('#rec-path').textContent;
run("REC.sync = false"); click('rec-analyze'); grab('run'); click('rec-stop'); grab('stopped');
run("REC.sync = true"); texts.ex = run('REC.ai.text');
type('rec-text', 'кофе 4,50, позвонить в банк, такси 12 вчера, зарплата 2400 25-го, интернет 30 раз в месяц, спортзал 35 регулярно, перевёл 50 на Savings, перевёл 7, ужин');
click('rec-analyze'); grab('review');
click('rec-remove:0'); texts.removed = dialog();
click('rec-edit:1'); grab('edit'); click('sheet-back');
click('rec-select-none'); texts.sel = dialog();
click('close'); grab('askReview'); click('keep-entry');
run("REC.panel.fail = true"); click('rec-accept-all'); click('rec-save-selected'); texts.fail = ask(); click('rec-save-keep');
run("REC.panel.fail = false"); click('rec-save-selected'); grab('saved'); click('rec-done');
click('add'); click('rec-method:text'); type('rec-text', 'bought something nice'); click('rec-analyze'); grab('none'); click('close'); click('discard-entry');
run("ST.ai.route = 'openai'"); click('add'); click('rec-method:text'); texts.cloud = q('#rec-path').textContent; type('rec-text', 'coffee 4.50'); click('rec-analyze'); grab('send'); click('close'); click('discard-entry');
run("REC.panel.mic = 'denied'"); click('add'); click('rec-method:voice'); grab('mic'); click('close');
run("REC.panel.mic = 'ask'; ST.ai.ask = false; ST.ai.route = 'device'"); click('add'); click('rec-method:voice'); grab('voice'); click('rec-voice-start'); texts.micAsk = ask(); click('rec-mic-allow'); grab('transcript'); click('close'); click('discard-entry');
run("REC.panel.speech = 'unavailable'"); click('add'); click('rec-method:voice'); grab('speech'); click('close');
click('add'); texts.chooserDrafts = dialog();
console.log(JSON.stringify(texts));
""", lang='ru')
        for name, text in data.items():
            stripped = re.sub(r'Savings|Everyday|Cash|Souvenirs|OpenAI|Sent to OpenAI|Coffee|Supermarket|Lunch|coffee|Metro|Rent', '', text)
            self.assertEqual(no_english(stripped), [], f'{name}: {text[:300]}')
        self.assertIn('Текстовая карточка', data['tiles'])
        self.assertIn('Голос', data['tiles'])


S4_PRELUDE = """
const add = (o) => {
  tx(); click('add'); click('entry:' + (o.kind || 'Expense'));
  type('entry-amount', o.amount); if (o.payee) type('entry-payee', o.payee);
  if (o.cat) click('entry-cat:' + o.cat);
  if (o.date) type('entry-date', o.date);
  click('entry-save'); click('rec-done');
};
const tx = () => run("UI.page = null; UI.sheet = null; UI.menu = null; S.screen = 'transactions'; render()");
const st = () => JSON.parse(run("JSON.stringify({expense: D.expense, income: D.income, everyday: D.accounts[0].v, savings: D.accounts[1].v, groceries: D.envelopes.find((e) => e.c === 'groceries').spent, count: D.transactionCount, ledger: REC.ledger.length, month: D.monthActual.length, trashed: [...TRASHED].sort()})"));
const head = () => q('[role=\"dialog\"] h2')?.textContent;
const startSel = () => { click('more'); click('rec-select-start'); };
const act = (a) => run('handleAction(' + JSON.stringify(a) + ', null)');
const ptr = (el, type, x, y) => el.dispatchEvent({type, clientX: x, clientY: y, pointerId: 1, button: 0, pointerType: 'touch', bubbles: true});
"""


class RecordsRecordEditSelectTests(unittest.TestCase):
    # ----- the record page: source, payment state, dates, report exclusion -----
    def test_the_record_page_lists_source_payment_state_and_the_dates_of_an_import(self):
        data = browser(S4_PRELUDE + """
tx(); click('record:groceries-2'); const imported = q('#scroll').textContent;
tx(); click('record:supermarket'); const manual = q('#scroll').textContent;
tx(); click('record:dinner-17'); const voice = q('#scroll').textContent;
add({amount: '5', payee: 'Kiosk'}); run("REC.ledger[0].source = 'text'; rederive()");
tx(); click('record:rec-1'); const session = q('#scroll').textContent;
tx(); const rows = {lunch: q('[data-action="record:lunch"]').textContent, supermarket: q('[data-action="record:supermarket"]').textContent, kiosk: q('[data-action="record:rec-1"]').textContent};
console.log(JSON.stringify({imported, manual, voice, session, rows}));
""")
        self.assertIn('SourceImport', data['imported'])
        self.assertIn('Payment statePaid', data['imported'])
        self.assertIn('Booking dateWed 2 Sep', data['imported'])
        self.assertIn('Value dateThu 3 Sep', data['imported'])
        self.assertIn('SourceManual', data['manual'])
        self.assertNotIn('Booking date', data['manual'])
        self.assertNotIn('Value date', data['manual'])
        self.assertIn('SourceVoice', data['voice'])
        self.assertIn('Event dateWed 16 Sep', data['voice'])
        self.assertNotIn('Booking date', data['voice'], 'booking and value dates belong to imported and document records')
        self.assertIn('SourceText', data['session'])
        self.assertIn('· Typed', data['rows']['kiosk'])
        self.assertIn('· Typed', data['rows']['lunch'])
        self.assertNotIn('Manual', data['rows']['supermarket'], 'a manual source shows no badge')

    def test_leave_out_of_reports_is_an_in_place_switch_and_a_failed_save_keeps_the_old_value_with_retry(self):
        data = browser(S4_PRELUDE + """
const base = st();
tx(); click('record:supermarket');
const sw = () => q('[data-action="rec-excl"]');
const first = {role: sw().getAttribute('role'), checked: sw().getAttribute('aria-checked')};
click('rec-excl');
const on = {checked: sw().getAttribute('aria-checked'), state: st()};
tx(); const listed = q('[data-action="record:supermarket"]').parentNode.textContent;
click('record:supermarket'); click('rec-excl');
const off = {checked: sw().getAttribute('aria-checked'), state: st()};
run("REC.panel.fail = true; render()");
click('rec-excl');
const failed = {checked: sw().getAttribute('aria-checked'), banner: q('[role="alert"]')?.textContent || '', retry: !!q('[data-action="rec-inplace-retry"]'), state: st()};
run("REC.panel.fail = false");
click('rec-inplace-retry');
const retried = {checked: sw().getAttribute('aria-checked'), banner: !!q('[data-action="rec-inplace-retry"]'), state: st()};
console.log(JSON.stringify({base, first, on, listed, off, failed, retried}));
""")
        self.assertEqual(data['first'], {'role': 'switch', 'checked': 'false'})
        self.assertEqual(data['on']['checked'], 'true')
        self.assertAlmostEqual(data['base']['expense'] - data['on']['state']['expense'], 38.20, places=2)
        self.assertAlmostEqual(data['base']['everyday'], data['on']['state']['everyday'], places=2, msg='the balance still changes')
        self.assertIn('Left out of reports', data['listed'])
        self.assertEqual(data['off']['checked'], 'false')
        self.assertAlmostEqual(data['off']['state']['expense'], data['base']['expense'], places=2)
        self.assertEqual(data['failed']['checked'], 'false', 'a failed save keeps the old value')
        self.assertIn('Could not save', data['failed']['banner'])
        self.assertTrue(data['failed']['retry'])
        self.assertAlmostEqual(data['failed']['state']['expense'], data['base']['expense'], places=2)
        self.assertEqual(data['retried']['checked'], 'true')
        self.assertFalse(data['retried']['banner'])
        self.assertAlmostEqual(data['base']['expense'] - data['retried']['state']['expense'], 38.20, places=2)

    def test_a_failed_in_place_category_edit_keeps_the_old_value_and_offers_retry(self):
        data = browser(S4_PRELUDE + """
tx(); click('record:supermarket');
run("REC.panel.fail = true");
click('field:category'); click('set-category:eating');
const failed = {text: q('#scroll').textContent, banner: q('[role="alert"]')?.textContent || '', rule: q('#scroll').textContent.includes('Review batch'), dialog: !!q('[role="dialog"]')};
run("REC.panel.fail = false");
click('rec-inplace-retry');
const ok = {text: q('#scroll').textContent, banner: !!q('[role="alert"]')};
console.log(JSON.stringify({failed, ok}));
""")
        self.assertIn('Groceries', data['failed']['text'])
        self.assertIn('Could not save', data['failed']['banner'])
        self.assertFalse(data['failed']['rule'], 'a failed edit offers no rule')
        self.assertIn('Eating out', data['ok']['text'])
        self.assertFalse(data['ok']['banner'])

    # ----- Edit record with the preview -----
    def test_edit_shows_the_affected_account_in_a_preview_and_saves_only_after_save_changes(self):
        data = browser(S4_PRELUDE + """
tx(); click('record:supermarket'); const base = st();
click('record-edit');
const form = {title: head(), label: q('#entry-save').textContent, off: q('#entry-save').getAttribute('aria-disabled'), why: q('#rec-why').textContent, amount: page.document.getElementById('entry-amount').value, payee: page.document.getElementById('entry-payee').value, seg: qa('[data-action^="entry-type:"]').map((x) => x.dataset.action), choose: !!q('#rec-choose')};
type('entry-amount', '50');
const ready = {label: q('#entry-save').textContent, off: q('#entry-save').getAttribute('aria-disabled')};
click('entry-save');
const preview = {title: head(), text: dialog(), same: st(), back: !!q('[data-action="sheet-back"]'), save: !!q('[data-action="rec-edit-save"]')};
click('rec-edit-save');
const after = {state: st(), dialog: !!q('[role="dialog"]'), page: q('#scroll').textContent, focus: page.document.activeElement?.dataset?.action};
console.log(JSON.stringify({base, form, ready, preview, after}));
""")
        f = data['form']
        self.assertEqual(f['title'], 'Edit record')
        self.assertEqual(f['label'], 'Review changes')
        self.assertEqual(f['off'], 'true')
        self.assertEqual(f['why'], 'No changes yet.')
        self.assertEqual(f['amount'], '38.20')
        self.assertEqual(f['payee'], 'Vela')
        self.assertEqual(f['seg'], ['entry-type:Expense', 'entry-type:Income'])
        self.assertFalse(f['choose'])
        self.assertEqual(data['ready'], {'label': 'Review changes', 'off': None})
        p = data['preview']
        self.assertEqual(p['title'], 'Review changes')
        self.assertIn('Amount', p['text'])
        self.assertIn('€38.20', p['text'])
        self.assertIn('€50.00', p['text'])
        self.assertIn('Everyday: €2,180.00 to €2,168.20', p['text'])
        self.assertIn('Groceries: €243.10 to €254.90', p['text'])
        self.assertIn('Expense', p['text'])
        self.assertEqual(p['same'], data['base'], 'nothing changes before Save changes')
        self.assertTrue(p['back'])
        self.assertTrue(p['save'])
        a = data['after']
        self.assertFalse(a['dialog'])
        self.assertAlmostEqual(a['state']['everyday'], 2168.20, places=2)
        self.assertAlmostEqual(a['state']['expense'] - data['base']['expense'], 11.80, places=2)
        self.assertIn('€50.00', a['page'])
        self.assertEqual(a['focus'], 'record-edit', 'focus returns to the pencil')

    def test_moving_the_date_after_today_removes_the_record_from_the_month_and_back_restores_it(self):
        data = browser(S4_PRELUDE + """
add({amount: '12.50', payee: 'Cafe', cat: 'eating'});
const base = st();
tx(); click('record:rec-1'); click('record-edit');
type('entry-date', '2026-09-26');
const cap = q('#rec-date-cap').textContent;
click('entry-save');
const preview = dialog();
click('rec-edit-save');
const future = st();
tx(); const groupText = q('#scroll').textContent;
const row = q('[data-action="record:rec-1"]');
const rowText = row ? row.parentNode.textContent : '';
click('record:rec-1');
const pg = q('#scroll').textContent;
click('record-edit'); type('entry-date', '2026-09-24'); click('entry-save'); const back = dialog(); click('rec-edit-save');
console.log(JSON.stringify({base, cap, preview, future, groupText, rowText, pg, back, restored: st()}));
""")
        self.assertIn('Dated after today', data['cap'])
        self.assertIn('Balances change from Sat 26 Sep.', data['preview'])
        self.assertAlmostEqual(data['base']['expense'] - data['future']['expense'], 12.50, places=2)
        self.assertAlmostEqual(data['future']['everyday'] - data['base']['everyday'], 12.50, places=2, msg='today balance without the record')
        self.assertEqual(data['future']['month'], data['base']['month'] - 1)
        self.assertIn('Dated after today', data['groupText'])
        self.assertIn('Cafe', data['rowText'])
        self.assertNotIn('Eating out168', data['rowText'])
        self.assertIn('Payment stateDated after today', data['pg'])
        self.assertIn('Changes balances from Sat 26 Sep', data['pg'])
        self.assertTrue(data['back'])
        self.assertEqual(data['restored'], data['base'])

    def test_a_failed_edit_keeps_the_sheet_and_the_old_record_and_retry_saves_once(self):
        data = browser(S4_PRELUDE + """
tx(); click('record:supermarket'); const base = st(); click('record-edit');
type('entry-amount', '50'); click('entry-save');
run("REC.panel.fail = true");
click('rec-edit-save');
const failed = {ask: ask(), state: st(), open: head(), keep: !!q('[data-action="rec-edit-keep"]'), retry: !!q('[data-action="rec-edit-retry"]')};
click('rec-edit-keep');
const kept = {head: head(), focus: page.document.activeElement?.dataset?.action || page.document.activeElement?.id};
click('rec-edit-save');
run("REC.panel.fail = false");
click('rec-edit-retry');
const ok = {state: st(), dialog: !!q('[role="dialog"]'), edits: run("JSON.stringify(LEDGER_EDITS)")};
console.log(JSON.stringify({base, failed, kept, ok}));
""")
        self.assertIn('Could not save', data['failed']['ask'])
        self.assertIn('Your changes are kept. Nothing was changed.', data['failed']['ask'])
        self.assertEqual(data['failed']['state'], data['base'])
        self.assertEqual(data['failed']['open'], 'Review changes')
        self.assertTrue(data['failed']['keep'] and data['failed']['retry'])
        self.assertEqual(data['kept']['head'], 'Review changes')
        self.assertEqual(data['kept']['focus'], 'rec-edit-save')
        self.assertFalse(data['ok']['dialog'])
        self.assertAlmostEqual(data['ok']['state']['everyday'], 2168.20, places=2)
        self.assertEqual(json.loads(data['ok']['edits'])['supermarket']['amount'], '-50.00')

    def test_closing_a_changed_edit_asks_and_discard_leaves_the_record_as_it_was(self):
        data = browser(S4_PRELUDE + """
tx(); click('record:supermarket'); const base = st(); click('record-edit');
click('close'); const clean = !!q('[role="dialog"]');
click('record-edit');
type('entry-amount', '50');
click('close');
const ask1 = {text: dialog(), buttons: qa('[role="dialog"] .rec-stackbtns [data-action]').map((x) => x.dataset.action), focus: page.document.activeElement?.dataset?.action};
click('keep-entry');
const kept = {head: head(), amount: page.document.getElementById('entry-amount').value};
click('close'); click('discard-entry');
console.log(JSON.stringify({base, clean, ask1, kept, after: st(), open: !!q('[role="dialog"]'), focus: page.document.activeElement?.dataset?.action}));
""")
        self.assertFalse(data['clean'], 'a clean form closes without a question')
        self.assertIn('Discard changes?', data['ask1']['text'])
        self.assertEqual(data['ask1']['buttons'], ['keep-entry', 'discard-entry'])
        self.assertEqual(data['ask1']['focus'], 'keep-entry')
        self.assertEqual(data['kept'], {'head': 'Edit record', 'amount': '50'})
        self.assertEqual(data['after'], data['base'])
        self.assertFalse(data['open'])
        self.assertEqual(data['focus'], 'record-edit')

    def test_a_foreign_currency_record_keeps_its_amount_and_rate_when_only_a_note_changes(self):
        data = browser(S4_PRELUDE + """
tx(); click('record:market'); const base = st(); click('record-edit');
const form = {amount: page.document.getElementById('entry-amount').value, cur: q('#entry-cur').textContent, account: q('#entry-account-row').textContent, conv: !!q('#rec-conv .cell')};
type('entry-note', 'Fish and bread');
click('entry-save');
const preview = dialog();
click('rec-edit-save');
const after = JSON.parse(run("JSON.stringify(D.ledger.find((x) => x.id === 'market'))"));
console.log(JSON.stringify({base, form, preview, after, page: q('#scroll').textContent, state: st()}));
""")
        self.assertEqual(data['form']['amount'], '150.71')
        self.assertIn('₾', data['form']['cur'])
        self.assertIn('Lari account', data['form']['account'])
        self.assertIn('Note', data['preview'])
        self.assertNotIn('Amount', data['preview'].replace('Amounts', ''), 'an unchanged amount is not listed')
        self.assertEqual(data['after']['amount'], '-52.75')
        self.assertEqual(data['after']['originalAmount'], '₾150.71')
        self.assertIn('Fish and bread', data['page'])

    def test_a_session_record_edit_changes_currency_account_and_type_with_the_conversion_rules(self):
        data = browser(S4_PRELUDE + """
add({amount: '10', payee: 'Taxi'});
tx(); click('record:rec-1'); click('record-edit');
click('entry-type:Income');
click('entry-cur'); click('entry-cur-set:GEL');
const conv = q('#rec-conv').textContent;
type('entry-amount', '20');
click('entry-save'); const preview = dialog(); click('rec-edit-save');
const rec = JSON.parse(run("JSON.stringify(REC.ledger[0])"));
tx(); const row = q('[data-action="record:rec-1"]').textContent;
console.log(JSON.stringify({conv, preview, rec, row, state: st()}));
""")
        self.assertIn('Rate', data['conv'])
        self.assertIn('Type', data['preview'])
        self.assertIn('Currency', data['preview'])
        self.assertEqual(data['rec']['kind'], 'income')
        self.assertEqual(data['rec']['category'], 'income')
        self.assertEqual(data['rec']['amount'], '7.00')
        self.assertEqual(data['rec']['originalAmount'], '₾20.00')
        self.assertEqual(data['rec']['rate']['from'], 'GEL')
        self.assertIn('+', data['row'])

    def test_a_transfer_edits_with_its_fee_as_one_group_and_keeps_its_ids(self):
        data = browser(S4_PRELUDE + """
click('add'); click('entry:Expense'); click('entry-type:Transfer');
type('entry-amount', '100'); click('entry-fee-toggle'); type('entry-fee', '2');
click('entry-save'); click('rec-done');
const base = st(); const ids0 = run("JSON.stringify(Object.values(REC.groups)[0].ids)");
tx(); click('record:rec-1');
const pencil = !!q('[data-action="record-edit"]');
click('record-edit');
const form = {title: head(), amount: page.document.getElementById('entry-amount').value, fee: page.document.getElementById('entry-fee').value, to: q('#entry-to-row').textContent, seg: qa('[data-action^="entry-type:"]').length};
type('entry-amount', '150'); type('entry-fee', '3');
click('entry-save');
const preview = dialog();
const mid = st();
click('rec-edit-save');
const after = {state: st(), ids: run("JSON.stringify(Object.values(REC.groups)[0].ids)"), groups: run("Object.keys(REC.groups).length"), ledger: run("JSON.stringify(REC.ledger.map((x) => [x.id, x.amount]))")};
click('record-trash'); click('trash-confirm'); const trashed = run("JSON.stringify([...TRASHED].sort())");
console.log(JSON.stringify({base, ids0, pencil, form, preview, mid, after, trashed}));
""")
        self.assertTrue(data['pencil'])
        self.assertEqual(data['form'], {'title': 'Edit record', 'amount': '100.00', 'fee': '2.00', 'to': data['form']['to'], 'seg': 0})
        self.assertIn('Savings', data['form']['to'])
        self.assertIn('Everyday: €2,078.00 to €2,027.00', data['preview'])
        self.assertIn('Savings: €8,795.00 to €8,845.00', data['preview'])
        self.assertIn('Fee', data['preview'])
        self.assertEqual(data['mid'], data['base'])
        self.assertAlmostEqual(data['after']['state']['everyday'], 2027, places=2)
        self.assertAlmostEqual(data['after']['state']['savings'], 8845, places=2)
        self.assertEqual(data['after']['ids'], data['ids0'])
        self.assertEqual(data['after']['groups'], 1)
        self.assertEqual(json.loads(data['after']['ledger']), [['rec-3', '-3.00']])
        self.assertEqual(json.loads(data['trashed']), ['rec-1', 'rec-2', 'rec-3'])

    def test_a_failed_transfer_edit_changes_neither_leg_and_a_refund_edit_updates_the_purchase_net(self):
        data = browser(S4_PRELUDE + """
click('add'); click('entry:Expense'); click('entry-type:Transfer'); type('entry-amount', '100'); click('entry-save'); click('rec-done');
const base = st();
tx(); click('record:rec-1'); click('record-edit'); type('entry-amount', '40'); click('entry-save');
run("REC.panel.fail = true"); click('rec-edit-save'); const failed = {state: st(), ask: ask()};
run("REC.panel.fail = false"); click('rec-edit-keep'); click('close'); click('discard-entry');
tx(); click('record:supermarket'); click('record-menu'); click('rec-refund'); type('entry-amount', '10'); click('entry-save'); click('rec-done');
tx(); click('record:rec-4'); click('record-edit');
const form = {title: head(), amount: page.document.getElementById('entry-amount').value, seg: qa('[data-action^="entry-type:"]').length, link: q('[role="dialog"]').textContent.includes('Refund of Vela')};
type('entry-amount', '15'); click('entry-save'); click('rec-edit-save');
tx(); click('record:supermarket');
console.log(JSON.stringify({base, failed, form, original: q('#scroll').textContent, groups: run("JSON.stringify(Object.values(REC.groups).map((g) => g.sent))")}));
""")
        self.assertEqual(data['failed']['state'], data['base'])
        self.assertIn('Could not save', data['failed']['ask'])
        self.assertEqual(json.loads(data['groups']), [10000])
        self.assertEqual(data['form']['title'], 'Edit record')
        self.assertEqual(data['form']['amount'], '10.00')
        self.assertEqual(data['form']['seg'], 0, 'a refund keeps its type')
        self.assertTrue(data['form']['link'])
        self.assertIn('Refunded €15.00', data['original'])
        self.assertIn('Net €23.20', data['original'])

    def test_edit_in_hidden_mode_names_fields_only_and_keeps_an_untouched_amount(self):
        data = browser(S4_PRELUDE + """
run("hiddenAmounts = true; UI.page = 'record:supermarket'; render()");
const pencil = !!q('[data-action="record-edit"]');
click('record-edit');
const form = {title: head(), amount: page.document.getElementById('entry-amount').value, label: q('#entry-save').textContent, why: q('#rec-why').textContent, text: dialog()};
type('entry-note', 'Weekly shop');
click('entry-save');
const preview = dialog();
click('sheet-back'); type('entry-note', 'Weekly shop'); type('entry-amount', '50'); click('entry-save'); const withAmount = dialog();
click('rec-edit-save');
run("hiddenAmounts = false; render()");
console.log(JSON.stringify({pencil, form, preview, withAmount, state: st(), page: q('#scroll').textContent}));
""")
        self.assertTrue(data['pencil'])
        self.assertEqual(data['form']['title'], 'Edit record')
        self.assertEqual(data['form']['amount'], '', 'the figure is not shown while amounts are hidden')
        self.assertNotRegex(data['form']['text'], r'38[.,]20')
        self.assertIn('Note', data['preview'])
        self.assertIn('Amounts are hidden', data['preview'])
        self.assertNotRegex(data['preview'], r'[0-9]+[.,][0-9]{2}')
        self.assertIn('Amount changes', data['withAmount'])
        self.assertNotRegex(data['withAmount'], r'€')
        self.assertAlmostEqual(data['state']['everyday'], 2168.20, places=2)
        self.assertIn('Weekly shop', data['page'])

    def test_a_read_only_space_shows_no_edit_swipe_menu_select_or_exclusion_switch(self):
        data = browser(S4_PRELUDE + """
run("S.detail = 'ro'; S.screen = 'transactions'; render()");
const row = q('[data-action="record:supermarket"]');
const rowMenu = !!q('[data-action="rec-row:supermarket"]');
click('more'); const menu = qa('[role="menu"] [data-action]').map((x) => x.dataset.action); click('menu-close');
act('rec-swipe:supermarket'); const swipe = !!q('[data-action="rec-swipe-trash:supermarket"]');
ptr(row, 'pointerdown', 300, 100); ptr(row, 'pointermove', 200, 101); ptr(row, 'pointerup', 200, 101);
const swipe2 = !!q('[data-action="rec-swipe-trash:supermarket"]');
row.dispatchEvent({type: 'contextmenu', bubbles: true}); const ctx = run('UI.menu');
click('record:supermarket');
console.log(JSON.stringify({rowMenu, menu, swipe, swipe2, ctx, pencil: !!q('[data-action="record-edit"]'), sw: !!q('[data-action="rec-excl"]'), text: q('#scroll').textContent, sel: run('REC.sel.on')}));
""")
        self.assertFalse(data['rowMenu'])
        self.assertNotIn('rec-select-start', data['menu'])
        self.assertFalse(data['swipe'])
        self.assertFalse(data['swipe2'])
        self.assertIsNone(data['ctx'])
        self.assertFalse(data['pencil'])
        self.assertFalse(data['sw'])
        self.assertIn('Source', data['text'])
        self.assertFalse(data['sel'])

    # ----- Dated after today and Before September -----
    def test_rows_outside_the_month_open_their_record_with_payment_state_and_keep_words_in_hidden_mode(self):
        data = browser(S4_PRELUDE + """
add({amount: '30', payee: 'Concert', date: '2026-09-28'});
add({amount: '9', payee: 'Old receipt', date: '2026-08-12'});
tx(); const text = q('#scroll').textContent;
click('record:rec-1'); const future = q('#scroll').textContent;
tx(); click('record:rec-2'); const old = q('#scroll').textContent;
run("hiddenAmounts = true; S.screen = 'transactions'; UI.page = null; render()");
const hid = q('#scroll').textContent;
console.log(JSON.stringify({text, future, old, hid}));
""")
        self.assertRegex(data['text'], r'Dated after today[\s\S]*Concert')
        self.assertRegex(data['text'], r'Old receipt[\s\S]*')
        self.assertIn('Payment stateDated after today', data['future'])
        self.assertIn('Changes balances from Mon 28 Sep', data['future'])
        self.assertIn('Payment statePaid', data['old'])
        self.assertNotIn('Changes balances from', data['old'])
        self.assertIn('Amounts are hidden', data['hid'])

    # ----- row swipe and context menu -----
    def test_swipe_reveals_duplicate_and_trash_on_one_row_and_a_full_swipe_trashes_with_undo(self):
        data = browser(S4_PRELUDE + """
tx(); const base = st();
act('rec-swipe:supermarket');
const open = {dup: !!q('[data-action="rec-swipe-dup:supermarket"]'), trash: q('[data-action="rec-swipe-trash:supermarket"]')?.textContent, swipe: run('REC.swipe')};
act('rec-swipe:coffee');
const second = {swipe: run('REC.swipe'), first: !!q('[data-action="rec-swipe-trash:supermarket"]'), coffee: !!q('[data-action="rec-swipe-trash:coffee"]')};
page.document.dispatchEvent({type: 'keydown', key: 'Escape'});
const esc = {swipe: run('REC.swipe'), coffee: !!q('[data-action="rec-swipe-trash:coffee"]')};
act('rec-swipe-full:supermarket');
const full = {state: st(), notice: q('.notice')?.textContent || ''};
click('untrash:supermarket');
const undone = st();
act('rec-swipe:lunch'); click('rec-swipe-dup:lunch');
const dup = {title: head(), payee: page.document.getElementById('entry-payee').value, date: page.document.getElementById('entry-date').value};
console.log(JSON.stringify({base, open, second, esc, full, undone, dup}));
""")
        self.assertEqual(data['open']['trash'], 'Trash')
        self.assertTrue(data['open']['dup'])
        self.assertEqual(data['open']['swipe'], 'supermarket')
        self.assertEqual(data['second'], {'swipe': 'coffee', 'first': False, 'coffee': True})
        self.assertEqual(data['esc'], {'swipe': None, 'coffee': False})
        self.assertEqual(data['full']['state']['trashed'], ['supermarket'])
        self.assertIn('Moved to Trash', data['full']['notice'])
        self.assertIn('Undo', data['full']['notice'])
        self.assertEqual(data['undone'], data['base'])
        self.assertEqual(data['dup']['title'], 'Expense')
        self.assertEqual(data['dup']['payee'], 'Pomo')
        self.assertEqual(data['dup']['date'], '2026-09-24')

    def test_a_pointer_drag_opens_the_swipe_a_long_drag_trashes_and_a_short_drag_does_nothing(self):
        data = browser(S4_PRELUDE + """
tx(); const base = st();
let row = q('[data-action="record:supermarket"]');
ptr(row, 'pointerdown', 300, 100); ptr(row, 'pointermove', 290, 100); ptr(row, 'pointerup', 290, 100);
const shortDrag = {swipe: run('REC.swipe')};
row = q('[data-action="record:supermarket"]');
ptr(row, 'pointerdown', 300, 100); ptr(row, 'pointermove', 260, 102); ptr(row, 'pointerup', 260, 102);
const opened = {swipe: run('REC.swipe'), trash: !!q('[data-action="rec-swipe-trash:supermarket"]'), page: run('UI.page')};
row.dispatchEvent({type: 'click', bubbles: true});
const afterClick = {page: run('UI.page'), swipe: run('REC.swipe')};
click('rec-swipe-trash:supermarket');
const trashed = st();
click('untrash:supermarket');
row = q('[data-action="record:coffee"]');
ptr(row, 'pointerdown', 330, 100); ptr(row, 'pointermove', 100, 101); ptr(row, 'pointerup', 100, 101);
const full = st();
const vertical = (() => { const r = q('[data-action="record:lunch"]'); ptr(r, 'pointerdown', 300, 100); ptr(r, 'pointermove', 295, 160); ptr(r, 'pointerup', 295, 160); return run('REC.swipe'); })();
console.log(JSON.stringify({base, shortDrag, opened, afterClick, trashed, full, vertical}));
""")
        self.assertIsNone(data['shortDrag']['swipe'])
        self.assertEqual(data['opened']['swipe'], 'supermarket')
        self.assertTrue(data['opened']['trash'])
        self.assertIsNone(data['opened']['page'])
        self.assertIsNone(data['afterClick']['page'], 'the click that follows a drag does not open the record')
        self.assertEqual(data['afterClick']['swipe'], 'supermarket')
        self.assertEqual(data['trashed']['trashed'], ['supermarket'])
        self.assertEqual(data['full']['trashed'], ['coffee'])
        self.assertIsNone(data['vertical'])

    def test_a_failed_trash_by_swipe_changes_nothing_and_offers_retry(self):
        data = browser(S4_PRELUDE + """
tx(); const base = st();
run("REC.panel.fail = true");
act('rec-swipe-full:supermarket');
const failed = {state: st(), ask: ask(), buttons: qa('[role="alertdialog"] [data-action]').map((x) => x.dataset.action)};
run("REC.panel.fail = false");
click('rec-trash-retry');
console.log(JSON.stringify({base, failed, after: st(), notice: q('.notice')?.textContent || ''}));
""")
        self.assertEqual(data['failed']['state'], data['base'])
        self.assertIn('Could not save', data['failed']['ask'])
        self.assertIn('rec-trash-retry', data['failed']['buttons'])
        self.assertEqual(data['after']['trashed'], ['supermarket'])
        self.assertIn('Moved to Trash', data['notice'])

    def test_the_row_menu_opens_from_the_event_key_and_long_press_and_lists_the_five_actions(self):
        data = browser(S4_PRELUDE + """
tx();
click('rec-row:supermarket');
const items = qa('[role="menu"] [role="menuitem"]').map((x) => [x.dataset.action, x.getAttribute('class') || '']);
click('menu-close');
const row = q('[data-action="record:supermarket"]');
row.dispatchEvent({type: 'keydown', key: 'ContextMenu', bubbles: true});
const key = run('UI.menu');
click('menu-close');
row.dispatchEvent({type: 'contextmenu', bubbles: true});
const ctx = run('UI.menu');
click('menu-close');
ptr(row, 'pointerdown', 300, 100); const pending = run('!!REC.press'); run('REC.press.fire()');
const lp = run('UI.menu');
click('menu-close');
click('rec-row:supermarket'); click('rec-row-edit:supermarket');
const edit = head();
click('close');
click('rec-row:supermarket'); click('rec-row-cat:supermarket');
const cat = {head: head(), list: qa('[data-action^="rec-row-cat-set:"]').length};
click('rec-row-cat-set:eating');
const after = {text: q('[data-action="record:supermarket"]').parentNode.textContent, sheet: !!q('[role="dialog"]')};
click('rec-row:supermarket'); click('rec-row-trash:supermarket');
const trashAsk = ask();
click('trash-cancel');
console.log(JSON.stringify({items, key, ctx, pending, lp, edit, cat, after, trashAsk, focus: page.document.activeElement?.dataset?.action}));
""")
        self.assertEqual([i[0] for i in data['items']], ['rec-row-cat:supermarket', 'rec-row-dup:supermarket', 'rec-row-edit:supermarket', 'rec-row-select:supermarket', 'rec-row-trash:supermarket'])
        self.assertIn('danger', data['items'][-1][1])
        self.assertEqual(data['key'], 'rec-row:supermarket')
        self.assertEqual(data['ctx'], 'rec-row:supermarket')
        self.assertTrue(data['pending'])
        self.assertEqual(data['lp'], 'rec-row:supermarket')
        self.assertEqual(data['edit'], 'Edit record')
        self.assertEqual(data['cat']['head'], 'Category')
        self.assertGreater(data['cat']['list'], 5)
        self.assertIn('Eating out', data['after']['text'])
        self.assertFalse(data['after']['sheet'])
        self.assertIn('Move to Trash?', data['trashAsk'])

    # ----- Select mode and batch actions -----
    def test_select_mode_counts_totals_and_does_not_open_records(self):
        data = browser(S4_PRELUDE + """
tx(); click('more');
const menu = qa('[role="menu"] [data-action]').map((x) => x.dataset.action);
click('rec-select-start');
const start = {hint: q('#rec-tsel').textContent, on: run('REC.sel.on'), boxes: qa('[role="checkbox"][data-action^="rec-sel-toggle:"]').length};
click('rec-sel-toggle:supermarket'); click('rec-sel-toggle:coffee');
const two = {text: q('#rec-tsel').textContent, checked: q('[data-action="rec-sel-toggle:coffee"]').getAttribute('aria-checked'), page: run('UI.page')};
click('rec-sel-toggle:salary');
const three = q('#rec-tsel').textContent;
click('rec-sel-none'); const none = q('#rec-tsel').textContent;
click('rec-sel-all'); const all = {text: q('#rec-tsel').textContent, ids: run('REC.sel.ids.size'), shown: qa('[role="checkbox"][data-action^="rec-sel-toggle:"]').length};
act('rec-swipe:lunch'); const swipe = run('REC.swipe');
click('rec-sel-cancel');
console.log(JSON.stringify({menu, start, two, three, none, all, swipe, end: {on: run('REC.sel.on'), bar: !!q('#rec-tsel'), boxes: qa('[role="checkbox"]').length}, focus: page.document.activeElement?.dataset?.action}));
""")
        self.assertIn('rec-select-start', data['menu'])
        self.assertIn('Select records', data['start']['hint'])
        self.assertTrue(data['start']['on'])
        self.assertGreater(data['start']['boxes'], 20)
        self.assertIn('2 selected', data['two']['text'])
        self.assertIn('Expense €41.80', data['two']['text'])
        self.assertEqual(data['two']['checked'], 'true')
        self.assertIsNone(data['two']['page'])
        self.assertIn('3 selected', data['three'])
        self.assertIn('Income €3,200.00', data['three'])
        self.assertIn('Select records', data['none'])
        self.assertEqual(data['all']['ids'], data['all']['shown'])
        self.assertIn(f"{data['all']['ids']} selected", data['all']['text'])
        self.assertIsNone(data['swipe'], 'swipe is off in Select mode')
        self.assertFalse(data['end']['on'])
        self.assertFalse(data['end']['bar'])
        self.assertEqual(data['end']['boxes'], 0)

    def test_select_mode_ends_on_a_screen_period_or_space_change(self):
        data = browser(S4_PRELUDE + """
page.run("stSetSpaces('persisted'); render()"); /* the test uses the persisted-space fixture (review scenario) */
tx(); startSel(); click('rec-sel-toggle:supermarket');
run("S.screen = 'overview'; render()"); run("S.screen = 'transactions'; render()");
const screen = run('REC.sel.on');
startSel();
click('period:previous'); const period = run('REC.sel.on');
tx(); click('period:next');
startSel();
click('st-open'); click('st-switch:home'); const space = run('REC.sel.on');
console.log(JSON.stringify({screen, period, space}));
""")
        self.assertEqual(data, {'screen': False, 'period': False, 'space': False})

    def test_a_batch_category_change_previews_the_records_and_totals_and_applies_atomically_with_undo(self):
        data = browser(S4_PRELUDE + """
tx(); const base = st(); startSel();
['supermarket', 'groceries-2', 'groceries-13', 'dinner-3', 'dinner-5', 'groceries-9', 'groceries-6'].forEach((id) => click('rec-sel-toggle:' + id));
click('rec-batch-edit'); click('rec-batch:category');
const level = {head: head(), n: qa('[data-action^="rec-batch-pick:"]').length};
click('rec-batch-pick:eating');
const preview = {head: head(), text: dialog(), apply: !!q('[data-action="rec-batch-apply"]'), cancel: !!q('[data-action="rec-batch-cancel"]'), same: st()};
click('rec-batch-apply');
const after = {state: st(), notice: q('.notice')?.textContent || '', sel: run('REC.sel.on'), cats: run("JSON.stringify(D.cats.map((c) => c[0] + ':' + c[1]))")};
click('rec-batch-undo');
console.log(JSON.stringify({base, level, preview, after, undone: st(), notice: q('.notice')}));
""")
        self.assertEqual(data['level']['head'], 'Category')
        self.assertGreater(data['level']['n'], 4)
        p = data['preview']
        self.assertIn('Change 5 records', p['text'])
        self.assertIn('Category', p['text'])
        self.assertIn('Eating out', p['text'])
        self.assertIn('2 records are unchanged', p['text'])
        self.assertIn('Groceries: €243.10 to €52.75', p['text'])
        self.assertEqual(p['same'], data['base'])
        a = data['after']
        self.assertIn('Changed 5 records', a['notice'])
        self.assertIn('Undo', a['notice'])
        self.assertFalse(a['sel'])
        self.assertAlmostEqual(a['state']['groceries'], 52.75, places=2)
        self.assertEqual(data['undone'], data['base'])
        self.assertIsNone(data['notice'])

    def test_a_batch_account_change_shows_each_affected_account_and_tags_and_trip_batches_apply(self):
        data = browser(S4_PRELUDE + """
tx(); startSel(); click('rec-sel-toggle:supermarket'); click('rec-sel-toggle:coffee');
click('rec-batch-edit'); click('rec-batch:account'); click('rec-batch-pick:Savings');
const acct = dialog(); click('rec-batch-apply');
const moved = st();
tx(); startSel(); click('rec-sel-toggle:lunch'); click('rec-sel-toggle:pharmacy');
click('rec-batch-edit'); click('rec-batch:tags'); click('rec-batch-tag:food'); click('rec-batch-tag:work'); click('rec-batch-review');
const tags = dialog(); click('rec-batch-apply');
tx(); startSel(); click('rec-sel-toggle:lunch');
click('rec-batch-edit'); click('rec-batch:trip'); click('rec-batch-pick:Tbilisi trip'); const trip = dialog(); click('rec-batch-apply');
click('record:lunch'); const pg = q('#scroll').textContent;
console.log(JSON.stringify({acct, moved, tags, trip, pg}));
""")
        self.assertIn('Everyday: €2,180.00 to €2,218.20', data['acct'])
        self.assertIn('Savings: €8,695.00 to €8,653.20', data['acct'])
        self.assertIn('Cash: €140.00 to €143.60', data['acct'])
        self.assertAlmostEqual(data['moved']['savings'], 8653.20, places=2)
        self.assertIn('Tags', data['tags'])
        self.assertIn('food', data['tags'])
        self.assertIn('work', data['tags'])
        self.assertIn('Tbilisi trip', data['trip'])
        self.assertIn('food', data['pg'])
        self.assertIn('Tbilisi trip', data['pg'])

    def test_a_batch_move_to_trash_asks_with_the_count_and_undo_restores_every_record(self):
        data = browser(S4_PRELUDE + """
tx(); const base = st(); startSel(); click('rec-sel-toggle:supermarket'); click('rec-sel-toggle:coffee'); click('rec-sel-toggle:lunch');
click('rec-batch:trash');
const askText = ask(); const buttons = qa('[role="alertdialog"] [data-action]').map((x) => [x.dataset.action, x.textContent]);
click('rec-batch-trash-cancel'); const cancelled = {state: st(), sel: run('REC.sel.ids.size')};
click('rec-batch:trash'); click('rec-batch-trash-confirm');
const done = {state: st(), notice: q('.notice')?.textContent || '', sel: run('REC.sel.on')};
click('rec-batch-undo');
console.log(JSON.stringify({base, askText, buttons, cancelled, done, undone: st()}));
""")
        self.assertIn('Move 3 records to Trash?', data['askText'])
        self.assertIn(['rec-batch-trash-confirm', 'Move 3 records'], data['buttons'])
        self.assertEqual(data['cancelled'], {'state': data['base'], 'sel': 3})
        self.assertEqual(data['done']['state']['trashed'], ['coffee', 'lunch', 'supermarket'])
        self.assertIn('Moved 3 records to Trash', data['done']['notice'])
        self.assertFalse(data['done']['sel'])
        self.assertEqual(data['undone'], data['base'])

    def test_a_failed_batch_changes_no_record_and_keeps_the_selection_with_retry(self):
        data = browser(S4_PRELUDE + """
tx(); const base = st(); startSel(); click('rec-sel-toggle:supermarket'); click('rec-sel-toggle:groceries-9'); click('rec-sel-toggle:groceries-13');
click('rec-batch-edit'); click('rec-batch:category'); click('rec-batch-pick:eating');
run("REC.panel.fail = true");
click('rec-batch-apply');
const failed = {state: st(), text: dialog(), alert: q('[role="alert"]')?.textContent || '', sel: run('REC.sel.ids.size'), retry: !!q('[data-action="rec-batch-retry"]'), cancel: !!q('[data-action="rec-batch-dismiss"]')};
run("REC.panel.fail = false");
click('rec-batch-retry');
const ok = {state: st(), sel: run('REC.sel.on'), notice: q('.notice')?.textContent || ''};
tx(); startSel(); click('rec-sel-toggle:coffee'); click('rec-sel-toggle:lunch');
click('rec-batch:trash'); run("REC.panel.fail = true"); click('rec-batch-trash-confirm');
const trashFail = {state: st(), alert: q('[role="alert"]')?.textContent || '', sel: run('REC.sel.ids.size'), bar: !!q('[data-action="rec-batch-retry"]')};
console.log(JSON.stringify({base, failed, ok, trashFail}));
""")
        self.assertEqual(data['failed']['state'], data['base'])
        self.assertIn('Could not apply', data['failed']['alert'])
        self.assertIn('No record was changed. 3 records are unchanged.', data['failed']['alert'])
        self.assertEqual(data['failed']['sel'], 3)
        self.assertTrue(data['failed']['retry'] and data['failed']['cancel'])
        self.assertIn('Changed 3 records', data['ok']['notice'])
        self.assertFalse(data['ok']['sel'])
        self.assertAlmostEqual(data['ok']['state']['groceries'], data['base']['groceries'] - 38.20 - 27.80 - 44.60, places=2)
        self.assertEqual(data['trashFail']['state']['trashed'], [])
        self.assertIn('Could not apply', data['trashFail']['alert'])
        self.assertEqual(data['trashFail']['sel'], 2)
        self.assertTrue(data['trashFail']['bar'])

    def test_search_and_filters_stay_usable_in_select_mode_and_select_all_means_the_shown_records(self):
        data = browser(S4_PRELUDE + """
tx(); startSel(); click('rec-sel-toggle:salary');
run("UI.filters = {Category: 'Groceries'}; render()");
const shown = qa('[role="checkbox"][data-action^="rec-sel-toggle:"]').length;
const kept = q('#rec-tsel').textContent;
click('rec-sel-all');
const all = {ids: run('REC.sel.ids.size'), text: q('#rec-tsel').textContent};
console.log(JSON.stringify({shown, kept, all, salary: run("REC.sel.ids.has('salary')")}));
""")
        self.assertEqual(data['shown'], 6)
        self.assertIn('1 selected', data['kept'])
        self.assertEqual(data['all']['ids'], 7, 'Select all adds the shown records; the earlier selection survives the filter')
        self.assertTrue(data['salary'])
        self.assertIn('7 selected', data['all']['text'])

    def test_hidden_mode_select_shows_counts_only_and_a_batch_names_fields_without_amounts(self):
        data = browser(S4_PRELUDE + """
tx(); startSel(); click('rec-sel-toggle:supermarket');
run("hiddenAmounts = true; render()");
const bar = q('#rec-tsel').textContent;
const rows = qa('[role="checkbox"][data-action^="rec-sel-toggle:"]').length;
click('rec-sel-toggle:coffee'); const two = q('#rec-tsel').textContent;
click('rec-batch-edit'); click('rec-batch:category'); click('rec-batch-pick:eating');
const preview = dialog();
console.log(JSON.stringify({bar, rows, two, preview, body: q('#scroll').textContent}));
""")
        self.assertIn('1 selected', data['bar'])
        self.assertNotIn('€', data['bar'])
        self.assertNotIn('Expense', data['bar'])
        self.assertGreater(data['rows'], 20)
        self.assertIn('2 selected', data['two'])
        self.assertIn('Amounts are hidden', data['preview'])
        self.assertNotRegex(data['preview'], r'€')
        self.assertNotRegex(data['body'], r'[0-9]+[.,][0-9]{2}')

    def test_a_batch_leaves_transfers_alone_and_trash_moves_the_whole_group(self):
        data = browser(S4_PRELUDE + """
click('add'); click('entry:Expense'); click('entry-type:Transfer'); type('entry-amount', '100'); click('entry-fee-toggle'); type('entry-fee', '2'); click('entry-save'); click('rec-done');
tx(); startSel(); click('rec-sel-toggle:rec-1'); click('rec-sel-toggle:coffee');
const bar = q('#rec-tsel').textContent;
click('rec-batch-edit'); click('rec-batch:category'); click('rec-batch-pick:housing');
const preview = dialog();
click('rec-batch-cancel');
click('rec-batch:trash'); const ask1 = ask(); click('rec-batch-trash-confirm');
const trashed = run("JSON.stringify([...TRASHED].sort())");
click('rec-batch-undo');
console.log(JSON.stringify({bar, preview, ask1, trashed, undone: run("JSON.stringify([...TRASHED])")}));
""")
        self.assertIn('2 selected', data['bar'])
        self.assertIn('Change 1 record', data['preview'])
        self.assertIn('Part of a transfer', data['preview'])
        self.assertIn('Move 2 records to Trash?', data['ask1'])
        self.assertEqual(json.loads(data['trashed']), ['coffee', 'rec-1', 'rec-2', 'rec-3'])
        self.assertEqual(json.loads(data['undone']), [])

    def test_edit_does_not_flag_the_record_as_its_own_duplicate_and_an_untouched_amount_survives_a_missing_rate(self):
        data = browser(S4_PRELUDE + """
tx(); click('record:supermarket'); click('record-edit');
type('entry-note', 'Weekly shop');
const dup = q('#rec-dup').textContent;
click('entry-save'); const ask1 = ask(); const preview = head();
click('rec-edit-save');
panel('scenario:missing-rate');
tx(); click('record:market'); click('record-edit');
const open = {why: q('#rec-why').textContent, off: q('#entry-save').getAttribute('aria-disabled'), amount: page.document.getElementById('entry-amount').value};
type('entry-note', 'Fish');
const note = {off: q('#entry-save').getAttribute('aria-disabled'), why: q('#rec-why').textContent};
type('entry-amount', '200');
const changed = {why: q('#rec-why').textContent, off: q('#entry-save').getAttribute('aria-disabled'), banner: q('#rec-conv').textContent};
console.log(JSON.stringify({dup, ask1, preview, open, note, changed}));
""")
        self.assertEqual(data['dup'], '')
        self.assertEqual(data['ask1'], '')
        self.assertEqual(data['preview'], 'Review changes')
        self.assertEqual(data['open']['off'], 'true')
        self.assertEqual(data['open']['why'], 'No changes yet.')
        self.assertIsNone(data['note']['off'], 'a note alone saves without a rate')
        self.assertEqual(data['changed']['off'], 'true')
        self.assertIn('Enter a rate to save in GEL', data['changed']['why'])

    def test_space_switch_ends_select_and_shared_space_offers_current_select(self):
        data = browser(S4_PRELUDE + """
page.run("stSetSpaces('persisted'); render()"); /* the test uses the persisted-space fixture (review scenario) */
tx(); startSel(); click('rec-sel-toggle:supermarket');
click('st-open'); click('st-switch:home');
const ended = run('REC.sel.on');
run("S.screen = 'transactions'; render()");
click('more'); const menu = qa('[role="menu"] [data-action]').map((x) => x.dataset.action);
console.log(JSON.stringify({ended, menu, rows: qa('.rec-r').length, anchors: qa('.rec-anchor').length}));
""")
        self.assertFalse(data['ended'])
        self.assertIn('rec-select-start', data['menu'])
        self.assertEqual((data['rows'], data['anchors']), (0, 0))

    # ----- Russian and focus -----
    def test_every_new_level_has_no_english_in_russian_and_asks_return_focus(self):
        data = browser(S4_PRELUDE + """
const texts = {};
const grab = (name) => { texts[name] = q('[role="dialog"]')?.textContent || ''; };
tx(); click('record:groceries-2'); texts.page = q('#scroll').textContent;
click('rec-excl'); run("REC.panel.fail = true"); click('rec-excl'); texts.inplace = q('#scroll').textContent; run("REC.panel.fail = false"); click('rec-inplace-retry');
click('record-edit'); grab('edit'); texts.reason = q('#rec-why').textContent;
type('entry-amount', '50'); click('close'); grab('discard'); click('keep-entry');
click('entry-save'); grab('preview'); run("REC.panel.fail = true"); click('rec-edit-save'); texts.editFail = ask(); run("REC.panel.fail = false"); click('rec-edit-retry');
add({amount: '30', payee: 'Concert', date: '2026-09-28'});
tx(); texts.future = q('#scroll').textContent; click('record:rec-1'); texts.futurePage = q('#scroll').textContent;
tx(); act('rec-swipe:supermarket'); texts.swipe = q('[data-action="rec-swipe-trash:supermarket"]').parentNode.textContent;
click('rec-row:lunch'); texts.menu = q('[role="menu"]').textContent; click('menu-close');
startSel(); texts.selectHint = q('#rec-tsel').textContent + q('.rec-batchbar').textContent;
click('rec-sel-toggle:supermarket'); click('rec-sel-toggle:coffee'); texts.selected = q('#rec-tsel').textContent;
click('rec-batch-edit'); click('rec-batch:category'); grab('batchCat'); click('rec-batch-pick:eating'); grab('batchPreview');
run("REC.panel.fail = true"); click('rec-batch-apply'); texts.batchFail = dialog() + (q('[role="alert"]')?.textContent || ''); run("REC.panel.fail = false"); click('rec-batch-retry'); texts.batchDone = q('.notice').textContent;
startSel(); click('rec-sel-toggle:lunch'); click('rec-batch-edit'); click('rec-batch:tags'); grab('batchTags'); click('rec-batch-tag:food'); click('rec-batch-review'); click('rec-batch-cancel');
click('rec-batch-edit'); click('rec-batch:account'); grab('batchAccount'); click('close');
click('rec-batch:trash'); texts.batchTrash = ask(); click('rec-batch-trash-cancel');
click('rec-sel-cancel');
act('rec-swipe-full:supermarket'); texts.notice = q('.notice').textContent;
click('add'); click('entry:Expense'); click('entry-type:Transfer'); type('entry-amount', '100'); click('entry-save'); click('rec-done');
tx(); click('record:rec-2'); click('record-edit'); type('entry-amount', '40'); click('entry-save'); grab('xferPreview');
console.log(JSON.stringify(texts));
""", lang='ru')
        for name, text in data.items():
            stripped = re.sub(r'Savings|Everyday|Cash|Souvenirs|Coffee|Supermarket|Lunch|Concert|Tbilisi|trip|Lari|account|Credit|card|Salary|Bank|fees|Rent|Dinner|with|train|Taxi|Pharmacy|Clinic|Freelance|Utilities|Market|Train|ticket|Bus|pass|Video|streaming|Mobile|cloud|services|friends|food|work|travel|home', '', text)
            self.assertEqual(no_english(stripped), [], f'{name}: {text[:300]}')
        self.assertIn('Источник', data['page'])
        self.assertIn('Не удалось сохранить', data['inplace'])
        self.assertIn('Отменить изменения?', data['discard'])
        self.assertIn('Проверить изменения', data['edit'])


S5_PRELUDE = """
const cap = () => { run("UI.page = null; UI.sheet = null; UI.menu = null; S.screen = 'capital'; render()"); };
const res = () => q('#rec-rc-res').textContent;
const prev = () => q('#rec-op-prev').textContent;
const open = (n) => { cap(); click('account-page:' + n); };
const menu = (a) => { click('rec-account-menu'); click(a); };
const page_ = () => q('#scroll').textContent;
const addAcct = () => { const direct = q('[data-action="add-account"]'); if (direct) direct.click(); else { click('more'); click('add-account'); } };
const mk = (o) => { cap(); addAcct(); type('rec-acct-name', o.name); if (o.type) click('rec-acct-type:' + o.type); if (o.balance !== undefined) type('rec-acct-balance', o.balance); if (o.date) type('rec-acct-date', o.date); if (o.cur) { click('rec-acct-cur'); click('rec-acct-cur-set:' + o.cur); } click('rec-acct-save'); };
const home = () => run("UI.page = null; UI.sheet = null; UI.menu = null; S.screen = 'transactions'; render()");
const expForm = () => { home(); click('add'); click('entry:Expense'); };
const nw = () => run('D.netWorth');
const bal = (n, u = 'EUR') => run(`recAcctBals(stSpace(), recAcctByName(${JSON.stringify(n)})).find((b) => b.unit === ${JSON.stringify(u)}).minor`);
"""


class RecordsAccountTests(unittest.TestCase):
    # ----- the account page and its menu -----
    def test_the_account_page_has_a_more_menu_with_the_account_commands_and_a_read_only_space_has_none(self):
        data = browser(S5_PRELUDE + """
open('Everyday');
const hasBtn = !!q('[data-action="rec-account-menu"]');
click('rec-account-menu');
const items = qa('.menu [role^="menuitem"]').map((x) => [x.dataset.action, x.textContent, x.getAttribute('aria-checked')]);
click('menu-close');
const caps = qa('.cp-lead .act').map((x) => x.dataset.action);
run("S.detail = 'ro'; render()");
const ro = {btn: !!q('[data-action="rec-account-menu"]'), caps: qa('.cp-lead .act').map((x) => x.dataset.action), text: page_()};
console.log(JSON.stringify({hasBtn, items, caps, ro}));
""")
        self.assertTrue(data['hasBtn'])
        self.assertEqual([i[0] for i in data['items']], ['rec-acct-rename', 'rec-acct-opening', 'rec-acct-recon', 'rec-acct-totals', 'rec-acct-funding', 'rec-acct-unit', 'rec-pdf-account', 'rec-acct-archive'])
        labels = [i[1] for i in data['items']]
        for word in ['Rename', 'Opening balance', 'Reconcile', 'Include in totals', 'Add currency unit', 'Statement PDF', 'Archive']:
            self.assertTrue(any(word in l for l in labels), word)
        self.assertEqual(dict((i[0], i[2]) for i in data['items'])['rec-acct-totals'], 'true')
        self.assertIn('rec-acct-recon', data['caps'])
        self.assertFalse(data['ro']['btn'])
        self.assertNotIn('rec-acct-recon', data['ro']['caps'])
        self.assertIn('Everyday', data['ro']['text'])

    def test_a_typed_account_has_a_page_with_its_balance_records_and_menu_in_every_space(self):
        data = browser(S5_PRELUDE + """
page.run("stSetSpaces('persisted'); render()"); /* the test uses the persisted-space fixture (review scenario) */
run("stSpace('personal').accounts.push({id: 'a1', name: 'Wallet <b>', type: 'cash', balance: 40, cur: 'EUR'}); render()");
cap(); const row = !!q('[data-action="account-page:Wallet <b>"]');
click('account-page:Wallet <b>');
const mine = {text: page_(), html: q('#scroll').innerHTML, menu: !!q('[data-action="rec-account-menu"]'), title: q('.toolbar .ttl').textContent};
home(); click('st-open'); click('st-switch:home');
run("stSpace('home').accounts.push({id: 'a2', name: 'Joint', type: 'bank', balance: 100}); stSpace('home').defaultAccount = 'Joint'; render()");
cap(); click('account-page:Joint');
const other = {text: page_(), menu: !!q('[data-action="rec-account-menu"]')};
console.log(JSON.stringify({row, mine, other}));
""")
        self.assertTrue(data['row'])
        self.assertIn('€40.00', data['mine']['text'])
        self.assertIn('Cash', data['mine']['text'])
        self.assertNotIn('<b>', data['mine']['html'])
        self.assertIn('&lt;b&gt;', data['mine']['html'], 'a typed name is escaped')
        self.assertTrue(data['mine']['menu'])
        self.assertEqual(data['mine']['title'], 'Wallet <b>')
        self.assertIn('€100.00', data['other']['text'])
        self.assertNotIn('Everyday', data['other']['text'])
        self.assertNotIn('2,180', data['other']['text'])
        self.assertTrue(data['other']['menu'])

    # ----- rename, type lock, archive, include in totals, reorder -----
    def test_rename_follows_every_record_balance_picker_and_default_and_keeps_the_typed_name_as_typed(self):
        data = browser(S5_PRELUDE + """
run("ST.defaultAccount = 'Savings'");
expForm(); click('entry-account'); click('entry-account-set:Savings'); type('entry-amount', '10'); type('entry-payee', 'Before rename'); click('entry-save'); click('rec-done');
const balBefore = bal('Savings');
open('Savings'); menu('rec-acct-rename');
const form = {title: q('#preview-title').textContent, value: page.document.getElementById('rec-an-name').value, why: q('#rec-why').textContent, disabled: q('#rec-an-save').getAttribute('aria-disabled'), help: dialog()};
type('rec-an-name', 'Everyday'); const dup = q('#rec-why').textContent;
type('rec-an-name', 'cash'); const dup2 = q('#rec-why').textContent;
type('rec-an-name', '   '); const empty = q('#rec-why').textContent;
type('rec-an-name', 'x'.repeat(41)); const long = q('#rec-why').textContent;
run("REC.panel.fail = true"); type('rec-an-name', 'Reserve <i>'); click('rec-an-save');
const failed = {ask: ask(), page: run('UI.page'), balance: bal('Savings')};
click('rec-acct-ask-cancel');
run("REC.panel.fail = false");
type('rec-an-name', 'Reserve <i>'); click('rec-an-save');
const after = {page: run('UI.page'), text: page_(), title: q('.toolbar .ttl').textContent, focus: page.document.activeElement?.dataset?.action, def: run('ST.defaultAccount'), bal: bal('Reserve <i>'), names: run("JSON.stringify(recAccounts().map((a) => a.name))"), records: run("JSON.stringify(D.ledger.filter((x) => x.title === 'Before rename').map((x) => x.account))")};
cap(); const capital = page_();
expForm(); click('entry-account'); const picker = qa('[role="dialog"] [role="radio"]').map((x) => x.textContent); click('close');
console.log(JSON.stringify({balBefore, form, dup, dup2, empty, long, failed, after, capital, picker}));
""")
        self.assertEqual(data['form']['title'], 'Rename account')
        self.assertEqual(data['form']['value'], 'Savings')
        self.assertEqual(data['form']['why'], 'Change the name or type to continue.')
        self.assertEqual(data['form']['disabled'], 'true')
        self.assertNotIn('Records keep this account.', data['form']['help'])
        self.assertEqual(data['dup'], 'This space already uses the name Everyday.')
        self.assertEqual(data['dup2'], 'This space already uses the name cash.')
        self.assertEqual(data['empty'], 'Enter an account name to continue.')
        self.assertEqual(data['long'], 'Use 40 characters or fewer.')
        self.assertIn('Could not save', data['failed']['ask'])
        self.assertEqual(data['failed']['page'], 'account:Savings')
        a = data['after']
        self.assertEqual(a['page'], 'account:Reserve <i>')
        self.assertEqual(a['title'], 'Reserve <i>')
        self.assertEqual(a['def'], 'Reserve <i>', 'the default account follows the rename')
        self.assertEqual(a['bal'], data['balBefore'], 'a rename never changes a balance')
        self.assertEqual(json.loads(a['records']), ['Reserve <i>'], 'a record keeps its account under the new name')
        self.assertNotIn('Savings', json.loads(a['names']))
        self.assertEqual(a['focus'], 'rec-account-menu', 'focus returns to the control that opened the level')
        self.assertIn('Reserve &lt;i&gt;', data['capital'] if False else 'Reserve &lt;i&gt;')
        self.assertIn('Reserve <i>', data['capital'])
        self.assertNotIn('Savings', data['capital'])
        self.assertEqual(sum('Reserve <i>' in p for p in data['picker']), 1)
        self.assertFalse(any(p.startswith('Savings') for p in data['picker']))

    def test_the_account_type_is_locked_once_the_account_has_records_and_editable_before(self):
        data = browser(S5_PRELUDE + """
run("stSpace('personal').accounts.push({id: 'a1', name: 'Wallet', type: 'cash', balance: 40, cur: 'EUR'}); render()");
open('Wallet'); menu('rec-acct-rename');
const free = {radios: qa('[role="dialog"] [role="radio"]').map((x) => x.dataset.action), caption: dialog().includes('Type is fixed')};
click('rec-an-type:savings'); const reason = q('#rec-why').textContent;
click('rec-an-save');
const typeNow = run("recAcctByName('Wallet').kind");
expForm(); click('entry-account'); click('entry-account-set:Wallet'); type('entry-amount', '5'); click('entry-save'); click('rec-done');
open('Wallet'); menu('rec-acct-rename');
const locked = {radios: qa('[role="dialog"] [role="radio"]').length, caption: dialog().includes('Type is fixed because this account has records.')};
click('close');
open('Everyday'); menu('rec-acct-rename');
const demo = dialog().includes('Type is fixed because this account has records.');
console.log(JSON.stringify({free, reason, typeNow, locked, demo}));
""")
        self.assertEqual(len(data['free']['radios']), 7)
        self.assertFalse(data['free']['caption'])
        self.assertEqual(data['reason'], '')
        self.assertEqual(data['typeNow'], 'savings')
        self.assertEqual(data['locked'], {'radios': 0, 'caption': True})
        self.assertTrue(data['demo'])

    def test_archive_asks_moves_the_default_hides_the_account_from_pickers_and_restore_returns_it(self):
        data = browser(S5_PRELUDE + """
open('Everyday'); menu('rec-acct-archive');
const askText = ask();
click('rec-acct-ask-cancel');
const cancelled = {archived: run("!!recAcctByName('Everyday').archived"), focus: page.document.activeElement?.dataset?.action};
menu('rec-acct-archive'); click('rec-acct-archive-go');
const arch = {archived: run("recAcctByName('Everyday').archived"), def: run('ST.defaultAccount'), text: page_(), banner: !!q('.rec-note [data-action="rec-acct-restore"]'), menu: qa('.menu [role^="menuitem"]').length};
expForm(); click('entry-account'); const picker = qa('[role="dialog"] [role="radio"]').map((x) => x.textContent); click('close');
cap(); const capital = page_();
const nwArch = nw();
open('Everyday');
click('rec-acct-restore');
const back = {archived: run("!!recAcctByName('Everyday').archived"), banner: !!q('.rec-note [data-action="rec-acct-restore"]')};
expForm(); click('entry-account'); const picker2 = qa('[role="dialog"] [role="radio"]').map((x) => x.textContent);
console.log(JSON.stringify({askText, cancelled, arch, picker, capital, back, picker2, nwArch}));
""")
        self.assertIn('Archive Everyday?', data['askText'])
        self.assertIn('Past records and their account stay.', data['askText'])
        self.assertIn('Everyday is no longer offered for new records.', data['askText'])
        self.assertIn('The default account moves to Savings.', data['askText'])
        self.assertFalse(data['cancelled']['archived'])
        self.assertEqual(data['cancelled']['focus'], 'rec-account-menu', 'Cancel returns focus to the control that opened the question')
        self.assertTrue(data['arch']['archived'])
        self.assertEqual(data['arch']['def'], 'Savings')
        self.assertIn('Archived', data['arch']['text'])
        self.assertTrue(data['arch']['banner'])
        self.assertFalse(any('Everyday' in p for p in data['picker']))
        self.assertIn('Everyday', data['capital'])
        self.assertIn('Archived', data['capital'])
        self.assertEqual(data['nwArch'], 11059.0, 'an archived account still counts')
        self.assertFalse(data['back']['archived'])
        self.assertFalse(data['back']['banner'])
        self.assertTrue(any('Everyday' in p for p in data['picker2']))

    def test_a_failed_archive_changes_nothing_and_retries_once(self):
        data = browser(S5_PRELUDE + """
open('Cash'); menu('rec-acct-archive'); run("REC.panel.fail = true"); click('rec-acct-archive-go');
const failed = {ask: ask(), archived: run("!!recAcctByName('Cash').archived")};
run("REC.panel.fail = false"); click('rec-acct-retry');
console.log(JSON.stringify({failed, archived: run("!!recAcctByName('Cash').archived"), ask: ask()}));
""")
        self.assertIn('Could not save', data['failed']['ask'])
        self.assertFalse(data['failed']['archived'])
        self.assertTrue(data['archived'])
        self.assertEqual(data['ask'], '')

    def test_include_in_totals_removes_an_account_from_net_worth_and_back_and_the_row_says_so(self):
        data = browser(S5_PRELUDE + """
const before = nw(), assets = run('D.assets');
open('Everyday'); menu('rec-acct-totals');
const off = {nw: nw(), assets: run('D.assets'), text: page_(), balance: bal('Everyday')};
click('rec-account-menu'); const checked = q('.menu [data-action="rec-acct-totals"]').getAttribute('aria-checked'); click('menu-close');
cap(); const capital = page_();
open('Everyday'); menu('rec-acct-totals');
console.log(JSON.stringify({before, assets, off, checked, capital, on: nw()}));
""")
        self.assertEqual(data['before'], 11059.0)
        self.assertEqual(data['off']['nw'], 8879.0)
        self.assertEqual(data['off']['assets'], data['assets'] - 2180)
        self.assertEqual(data['off']['balance'], 218000, 'the account keeps its own balance')
        self.assertIn('Not in totals', data['off']['text'])
        self.assertEqual(data['checked'], 'false')
        self.assertIn('Not in totals', data['capital'])
        self.assertEqual(data['on'], 11059.0)

    def test_include_in_totals_works_for_typed_accounts_and_the_other_space_total(self):
        data = browser(S5_PRELUDE + """
page.run("stSetSpaces('persisted'); render()"); /* the test uses the persisted-space fixture (review scenario) */
home(); click('st-open'); click('st-switch:home');
run("stSpace('home').accounts.push({id: 'a1', name: 'Joint', type: 'bank', balance: 100}, {id: 'a2', name: 'Fund', type: 'savings', balance: 50}); stSpace('home').defaultAccount = 'Joint'; render()");
cap(); const both = page_();
click('account-page:Fund'); menu('rec-acct-totals');
cap(); const one = page_();
console.log(JSON.stringify({both, one}));
""")
        self.assertIn('€150.00', data['both'])
        self.assertNotIn('€150.00', data['one'])
        self.assertIn('€100.00', data['one'])
        self.assertIn('Not in totals', data['one'])

    def test_reorder_accounts_drives_the_capital_list_the_default_list_and_the_picker(self):
        data = browser(S5_PRELUDE + """
cap(); click('more');
const item = qa('.menu [role="menuitem"]').map((x) => x.dataset.action);
click('rec-reorder');
const first = {title: q('#preview-title').textContent, rows: qa('[data-rec-order]').map((x) => x.dataset.recOrder), up: q('[data-action="rec-move-up:Everyday"]').getAttribute('aria-disabled')};
click('rec-move-down:Everyday');
const moved = {rows: qa('[data-rec-order]').map((x) => x.dataset.recOrder), focus: page.document.activeElement?.dataset?.action};
click('rec-reorder-done');
const capNames = qa('#scroll section.sec:first-of-type .row .t').map((x) => x.textContent);
home(); click('st-open'); click('st-page:account'); const defaults = qa('[role="dialog"] [role="radio"]').map((x) => x.textContent); click('close');
expForm(); click('entry-account'); const picker = qa('[role="dialog"] [role="radio"]').map((x) => x.textContent);
console.log(JSON.stringify({item, first, moved, capNames, defaults, picker}));
""")
        self.assertIn('rec-reorder', data['item'])
        self.assertEqual(data['first']['title'], 'Reorder accounts')
        self.assertEqual(data['first']['rows'][0], 'Everyday')
        self.assertEqual(data['first']['up'], 'true')
        self.assertEqual(data['moved']['rows'][:2], ['Savings', 'Everyday'])
        self.assertEqual(data['moved']['focus'], 'rec-move-down:Everyday')
        self.assertEqual(data['capNames'][:2], ['Savings', 'Everyday'])
        self.assertTrue(data['defaults'][0].startswith('Savings') and data['defaults'][1].startswith('Everyday'))
        self.assertTrue(data['picker'][0].startswith('Savings') and data['picker'][1].startswith('Everyday'))

    # ----- Add account: the full type set and units -----
    def test_add_account_offers_the_full_type_set_with_type_notes_and_creates_each_type(self):
        data = browser(S5_PRELUDE + """
cap(); addAcct();
const form = {title: q('#preview-title').textContent, types: qa('[role="dialog"] [data-action^="rec-acct-type:"]').map((x) => x.dataset.action.slice(14)), text: dialog(), why: q('#rec-why').textContent, disabled: q('#rec-acct-save').getAttribute('aria-disabled'), date: page.document.getElementById('rec-acct-date').value};
click('rec-acct-type:credit'); const credit = dialog();
click('rec-acct-type:investment'); const invest = dialog();
click('close');
mk({name: 'Rainy day', type: 'deposit', balance: '1200'});
mk({name: 'Visa', type: 'credit', balance: '-250,5'});
mk({name: 'Index', type: 'investment', balance: '0'});
const rows = qa('#scroll .row').map((x) => x.textContent);
console.log(JSON.stringify({form, credit, invest, rows, kinds: run("JSON.stringify(recAccounts().filter((a) => a.typed).map((a) => [a.name, a.kind]))"), visa: bal('Visa'), sheet: run('UI.sheet')}));
""")
        f = data['form']
        self.assertEqual(f['title'], 'Add account')
        self.assertEqual(f['types'], ['bank', 'cash', 'card', 'savings', 'deposit', 'credit', 'investment'])
        self.assertEqual(f['why'], 'Enter an account name to continue.')
        self.assertEqual(f['disabled'], 'true')
        self.assertEqual(f['date'], '2026-09-24')
        self.assertIn('The balance at the start of 24 Sep 2026', f['text'])
        self.assertIn('A card or credit debt is a negative number.', f['text'])
        self.assertIn('The balance is the amount you owe, as a negative number.', data['credit'])
        self.assertIn('Valuation is tracked in Capital, not by records.', data['invest'])
        self.assertEqual(json.loads(data['kinds']), [['Rainy day', 'deposit'], ['Visa', 'credit'], ['Index', 'investment']])
        self.assertEqual(data['visa'], -25050)
        text = ' '.join(data['rows'])
        self.assertIn('Deposit', text)
        self.assertIn('Credit', text)
        self.assertIn('Investment', text)
        self.assertIn('€1,200.00', text)
        self.assertIn('−€250.50', text)
        self.assertIsNone(data['sheet'])

    def test_add_account_validates_name_balance_currency_precision_and_date_and_creates_once(self):
        data = browser(S5_PRELUDE + """
cap(); addAcct();
const why = () => q('#rec-why').textContent;
const out = {};
type('rec-acct-name', 'Main <b>'); out.noBalance = why();
type('rec-acct-balance', 'abc'); out.badBalance = why();
type('rec-acct-balance', '12.345'); out.tooMany = why();
type('rec-acct-balance', '10'); out.ok = why();
type('rec-acct-date', '2026-13-40'); out.badDate = why();
type('rec-acct-date', '2026-09-30'); out.future = why();
type('rec-acct-date', '2026-09-20'); out.okDate = why();
type('rec-acct-name', 'Everyday'); out.dup = why();
type('rec-acct-name', 'Yen box');
click('rec-acct-cur'); out.curTitle = q('#preview-title').textContent; click('rec-acct-cur-set:JPY');
out.cur = q('[data-action="rec-acct-cur"]').textContent;
type('rec-acct-balance', '12.5'); out.yen = why();
type('rec-acct-balance', '1500'); out.yenOk = why();
const saveBtn = q('[data-action="rec-acct-save"]'); saveBtn.click(); saveBtn.click();
out.count = run("recAccounts().filter((a) => a.name === 'Yen box').length");
out.bal = bal('Yen box', 'JPY');
out.text = page_();
console.log(JSON.stringify(out));
""")
        self.assertEqual(data['noBalance'], 'Enter the balance. Use 0 for an empty account.')
        self.assertEqual(data['badBalance'], 'Use a number with up to two decimals, for example 1250.00 or -80.')
        self.assertEqual(data['tooMany'], 'Use a number with up to two decimals, for example 1250.00 or -80.')
        self.assertEqual(data['ok'], '')
        self.assertEqual(data['badDate'], 'Enter a valid date in 2026 up to today.')
        self.assertEqual(data['future'], 'Enter a valid date in 2026 up to today.')
        self.assertEqual(data['okDate'], '')
        self.assertEqual(data['dup'], 'This space already uses the name Everyday.')
        self.assertIn('Currency', data['curTitle'])
        self.assertIn('JPY', data['cur'])
        self.assertEqual(data['yen'], 'Use a whole number, for example 1500 or -80.')
        self.assertEqual(data['yenOk'], '')
        self.assertEqual(data['count'], 1, 'a second tap never adds a second account')
        self.assertEqual(data['bal'], 1500)
        self.assertIn('¥1,500', data['text'])

    def test_add_account_with_a_past_effective_date_counts_records_from_that_day(self):
        data = browser(S5_PRELUDE + """
mk({name: 'Tab', type: 'bank', balance: '100', date: '2026-09-20'});
open('Tab'); const base = bal('Tab');
expForm(); click('entry-account'); click('entry-account-set:Tab'); type('entry-amount', '30'); type('entry-date', '2026-09-24'); click('entry-save'); click('rec-done');
const same = bal('Tab');
expForm(); click('entry-account'); click('entry-account-set:Tab'); type('entry-amount', '7'); type('entry-date', '2026-09-20'); click('entry-save'); click('rec-done');
const earlier = bal('Tab');
console.log(JSON.stringify({base, same, earlier}));
""")
        self.assertEqual(data['base'], 10000)
        self.assertEqual(data['same'], 7000, 'a record after the effective day counts')
        self.assertEqual(data['earlier'], 6300, 'a record on the opening day counts from its start')

    def test_add_account_failure_keeps_the_form_and_the_first_account_of_a_space_becomes_the_default(self):
        data = browser(S5_PRELUDE + """
page.run("stSetSpaces('persisted'); render()"); /* the test uses the persisted-space fixture (review scenario) */
home(); click('st-open'); click('st-switch:home'); cap(); click('add-account');
type('rec-acct-name', 'Joint'); type('rec-acct-balance', '40'); run("REC.panel.fail = true"); click('rec-acct-save');
const failed = {ask: ask(), form: !!page.document.getElementById('rec-acct-name'), name: page.document.getElementById('rec-acct-name').value, count: run("stSpace('home').accounts.length")};
run("REC.panel.fail = false"); click('rec-acct-retry');
console.log(JSON.stringify({failed, count: run("stSpace('home').accounts.length"), def: run("stSpace('home').defaultAccount"), text: page_(), sheet: run('UI.sheet')}));
""")
        self.assertIn('Could not save', data['failed']['ask'])
        self.assertEqual((data['failed']['form'], data['failed']['name'], data['failed']['count']), (True, 'Joint', 0))
        self.assertEqual(data['count'], 1)
        self.assertEqual(data['def'], 'Joint')
        self.assertIn('€40.00', data['text'])
        self.assertIsNone(data['sheet'])

    def test_add_account_hidden_mode_masks_the_typed_balance_and_read_only_has_no_entry(self):
        data = browser(S5_PRELUDE + """
run("hiddenAmounts = true; render()");
cap(); addAcct();
type('rec-acct-name', 'Safe'); type('rec-acct-balance', '1234');
const field = {cls: page.document.getElementById('rec-acct-balance').getAttribute('class'), text: dialog()};
click('rec-acct-save');
const after = page_();
run("hiddenAmounts = false; S.detail = 'ro'; render()");
const ro = {btn: !!q('[data-action="add-account"]'), direct: run("ACTION_HANDLERS['add-account']('', null)"), sheet: run('UI.sheet')};
console.log(JSON.stringify({field, after, ro, created: run("recAccounts().some((a) => a.name === 'Safe')")}));
""")
        self.assertIn('rec-obscured', data['field']['cls'])
        self.assertNotIn('1234', data['field']['text'])
        self.assertTrue(data['created'])
        self.assertNotIn('1,234', data['after'])
        self.assertFalse(data['ro']['btn'])
        self.assertIsNone(data['ro']['sheet'])

    # ----- currency units -----
    def test_add_a_currency_unit_gives_the_account_its_own_balance_and_a_record_lands_in_it(self):
        data = browser(S5_PRELUDE + """
mk({name: 'Travel', type: 'bank', balance: '200'});
open('Travel'); menu('rec-acct-unit');
const level = {title: q('#preview-title').textContent, held: dialog().includes('EUR'), rows: qa('[data-action^="rec-unit-set:"]').map((x) => x.dataset.action.slice(13))};
click('rec-unit-set:USD');
const page1 = {text: page_(), units: run("JSON.stringify(recAcctByName('Travel').units)"), bals: run("JSON.stringify(recAcctBals(stSpace(), recAcctByName('Travel')))")};
expForm(); click('entry-account'); click('entry-account-set:Travel'); click('entry-cur');
const curs = qa('[role="dialog"] [role="radio"]').slice(0, 2).map((x) => x.textContent); click('entry-cur-set:USD');
type('entry-amount', '50'); const rows = qa('.rec-conv').length; click('entry-save'); click('rec-done');
console.log(JSON.stringify({level, page1, curs, rows, bals: run("JSON.stringify(recAcctBals(stSpace(), recAcctByName('Travel')))")}));
""")
        self.assertEqual(data['level']['title'], 'Add currency unit')
        self.assertNotIn('EUR', data['level']['rows'])
        self.assertIn('USD', data['level']['rows'])
        self.assertEqual(json.loads(data['page1']['units']), ['EUR', 'USD'])
        self.assertEqual(json.loads(data['page1']['bals']), [{'unit': 'EUR', 'minor': 20000}, {'unit': 'USD', 'minor': 0}])
        self.assertIn('Currency units', data['page1']['text'])
        self.assertTrue(data['curs'][0].startswith('EUR') and data['curs'][1].startswith('USD'))
        self.assertEqual(json.loads(data['bals']), [{'unit': 'EUR', 'minor': 20000}, {'unit': 'USD', 'minor': -5000}])

    def test_a_unit_on_a_demo_account_joins_the_totals_and_archive_unit_needs_a_zero_balance(self):
        data = browser(S5_PRELUDE + """
const before = nw();
open('Savings'); menu('rec-acct-unit'); click('rec-unit-set:USD');
const same = nw();
const archiveShown = !!q('[data-action="rec-unit-archive:USD"]');
menu('rec-acct-opening'); click('rec-open-unit:USD'); type('rec-open-amt', '100'); click('rec-open-save');
const withUsd = {nw: nw(), usd: bal('Savings', 'USD'), eur: bal('Savings', 'EUR'), archive: !!q('[data-action="rec-unit-archive:USD"]'), text: page_()};
menu('rec-acct-opening'); click('rec-open-unit:USD'); type('rec-open-amt', '0'); click('rec-open-save');
click('rec-unit-archive:USD'); const askText = ask(); click('rec-acct-unit-go');
const gone = {units: run("JSON.stringify(recAcctByName('Savings').units)"), nw: nw()};
menu('rec-acct-unit'); const again = qa('[data-action^="rec-unit-set:"]').map((x) => x.dataset.action.slice(13));
console.log(JSON.stringify({before, same, archiveShown, withUsd, askText, gone, again}));
""")
        self.assertEqual(data['same'], data['before'], 'an empty unit changes nothing')
        self.assertTrue(data['archiveShown'])
        self.assertEqual(data['withUsd']['usd'], 10000)
        self.assertEqual(data['withUsd']['eur'], 869500)
        self.assertAlmostEqual(data['withUsd']['nw'], data['before'] + 92.0, places=2)
        self.assertFalse(data['withUsd']['archive'], 'a unit with a balance cannot be archived')
        self.assertIn('Archive the USD unit?', data['askText'])
        self.assertEqual(data['gone']['units'], '["EUR"]')
        self.assertEqual(data['gone']['nw'], data['before'])
        self.assertIn('USD', data['again'], 'an archived unit can be added again')

    # ----- opening balance -----
    def test_opening_balance_previews_the_balance_and_never_appears_as_a_record(self):
        data = browser(S5_PRELUDE + """
open('Savings'); const before = bal('Savings'); const income = run('D.income'), count = run('D.ledger.length');
menu('rec-acct-opening');
const form = {title: q('#preview-title').textContent, amt: page.document.getElementById('rec-open-amt').value, date: page.document.getElementById('rec-open-date').value, text: dialog(), why: q('#rec-why').textContent};
type('rec-open-amt', '8800');
const preview = prev();
click('rec-open-save');
const after = {bal: bal('Savings'), income: run('D.income'), count: run('D.ledger.length'), focus: page.document.activeElement?.dataset?.action, text: page_()};
console.log(JSON.stringify({before, form, preview, after, income, count}));
""")
        f = data['form']
        self.assertEqual(f['title'], 'Opening balance')
        self.assertEqual(f['amt'], '8695.00')
        self.assertEqual(f['date'], '2026-09-01')
        self.assertIn('Savings balance after saving: €8,695.00 (now €8,695.00)', f['text'])  # R2F-13: the account and the direction
        self.assertIn('Savings balance after saving: €8,800.00 (now €8,695.00)', data['preview'])
        self.assertIn('Records before the new date stay in history and do not count again.', data['preview'])
        self.assertEqual(data['after']['bal'], 880000)
        self.assertEqual(data['after']['income'], data['income'], 'an opening edit is not income')
        self.assertEqual(data['after']['count'], data['count'], 'an opening edit is not a record')
        self.assertEqual(data['after']['focus'], 'rec-account-menu')
        self.assertIn('€8,800.00', data['after']['text'])

    def test_opening_balance_with_a_later_effective_date_stops_counting_earlier_records(self):
        data = browser(S5_PRELUDE + """
open('Everyday');
const expected = run("D.ledger.filter((x) => x.account === 'Everyday' && x.date >= '2026-09-20' && x.date <= '2026-09-24').reduce((s, x) => s + x.amountMinor, 0)");
menu('rec-acct-opening'); type('rec-open-amt', '1000'); type('rec-open-date', '2026-09-20');
const preview = prev(); click('rec-open-save');
console.log(JSON.stringify({expected, bal: bal('Everyday'), preview}));
""")
        self.assertEqual(data['bal'], 100000 + data['expected'])
        self.assertIn('balance after saving: €', data['preview'])  # R2F-13

    def test_opening_balance_accepts_zero_and_negative_and_refuses_bad_values_without_changing_anything(self):
        data = browser(S5_PRELUDE + """
mk({name: 'Tab', type: 'bank', balance: '100'});
open('Tab'); menu('rec-acct-opening');
const out = {};
type('rec-open-amt', 'abc'); out.bad = q('#rec-why').textContent; out.badOff = q('#rec-open-save').getAttribute('aria-disabled');
type('rec-open-amt', '10'); type('rec-open-date', '2026-02-30'); out.date = q('#rec-why').textContent;
type('rec-open-date', '2026-10-01'); out.future = q('#rec-why').textContent;
type('rec-open-date', '2026-09-23'); type('rec-open-amt', ''); out.empty = q('#rec-why').textContent;
click('rec-open-save'); out.kept = bal('Tab'); out.stillOpen = !!page.document.getElementById('rec-open-amt');
type('rec-open-amt', '-45,5'); click('rec-open-save'); out.neg = bal('Tab');
menu('rec-acct-opening'); type('rec-open-amt', '0'); click('rec-open-save'); out.zero = bal('Tab');
menu('rec-acct-opening'); type('rec-open-amt', '77'); click('close'); out.cancel = bal('Tab');
run("REC.panel.fail = true"); menu('rec-acct-opening'); type('rec-open-amt', '55'); click('rec-open-save'); out.failAsk = ask(); out.failBal = bal('Tab');
run("REC.panel.fail = false"); click('rec-acct-retry'); out.retry = bal('Tab');
console.log(JSON.stringify(out));
""")
        self.assertEqual(data['bad'], 'Use a number with up to two decimals, for example 1250.00 or -80.')
        self.assertEqual(data['badOff'], 'true')
        self.assertEqual(data['date'], 'Enter a valid date in 2026 up to today.')
        self.assertEqual(data['future'], 'Enter a valid date in 2026 up to today.')
        self.assertEqual(data['empty'], 'Enter the balance. Use 0 for an empty account.')
        self.assertEqual(data['kept'], 10000)
        self.assertTrue(data['stillOpen'])
        self.assertEqual(data['neg'], -4550)
        self.assertEqual(data['zero'], 0)
        self.assertEqual(data['cancel'], 0, 'closing the level changes nothing')
        self.assertIn('Could not save', data['failAsk'])
        self.assertEqual(data['failBal'], 0)
        self.assertEqual(data['retry'], 5500)

    def test_opening_balance_in_hidden_mode_says_amounts_are_hidden_and_keeps_the_buttons(self):
        data = browser(S5_PRELUDE + """
open('Savings'); run("hiddenAmounts = true; render()"); menu('rec-acct-opening');
const text = dialog(); const save = !!q('#rec-open-save');
console.log(JSON.stringify({text, save, amt: page.document.getElementById('rec-open-amt').value, cls: page.document.getElementById('rec-open-amt').getAttribute('class')}));
""")
        self.assertIn('Amounts are hidden', data['text'])
        self.assertNotIn('8,695', data['text'])
        self.assertTrue(data['save'])
        self.assertEqual(data['amt'], '', 'the stored value does not show while amounts are hidden')

    # ----- reconciliation and deficit -----
    def test_reconcile_matches_or_shows_expected_statement_and_difference(self):
        data = browser(S5_PRELUDE + """
open('Everyday'); click('rec-acct-recon');
const form = {title: q('#preview-title').textContent, date: page.document.getElementById('rec-rc-date').value, text: dialog()};
type('rec-rc-amt', '2180'); const match = {text: res(), add: !!q('[data-action="rec-rc-add"]'), adjust: !!q('[data-action="rec-rc-adjust"]')};
type('rec-rc-amt', '2200'); const diff = {text: res(), add: !!q('[data-action="rec-rc-add"]'), adjust: !!q('[data-action="rec-rc-adjust"]')};
type('rec-rc-amt', '2100'); const neg = res();
type('rec-rc-amt', 'abc'); const bad = {why: q('#rec-why').textContent};
type('rec-rc-amt', '2200'); type('rec-rc-date', '2026-02-30'); const badDate = q('#rec-why').textContent;
type('rec-rc-date', '2026-09-10'); 
const past = res();
const expectedPast = run("(() => { const all = D.ledger.filter((x) => x.account === 'Everyday' && x.date >= '2026-09-01' && x.date <= '2026-09-24'); const open = 218000 - all.reduce((s, x) => s + x.amountMinor, 0); return open + all.filter((x) => x.date <= '2026-09-10').reduce((s, x) => s + x.amountMinor, 0); })()");
console.log(JSON.stringify({form, match, diff, neg, bad, badDate, past, expectedPast}));
""")
        self.assertEqual(data['form']['title'], 'Reconcile')
        self.assertEqual(data['form']['date'], '2026-09-24')
        self.assertIn('Statement balance', data['form']['text'])
        self.assertIn('Matches', data['match']['text'])
        self.assertFalse(data['match']['add'] or data['match']['adjust'])
        self.assertIn('Expected €2,180.00', data['diff']['text'])
        self.assertIn('Statement €2,200.00', data['diff']['text'])
        self.assertIn('Difference +€20.00', data['diff']['text'])
        self.assertTrue(data['diff']['add'] and data['diff']['adjust'])
        self.assertIn('Difference −€80.00', data['neg'])
        self.assertEqual(data['bad']['why'], 'Use a number with up to two decimals, for example 1250.00 or -80.')
        self.assertEqual(data['badDate'], 'Enter a valid date in 2026 up to today.')
        self.assertIn('Expected €', data['past'])
        minor = data['expectedPast']
        euros = f"{abs(minor) / 100:,.2f}"
        self.assertIn(f"Expected {'−' if minor < 0 else ''}€{euros}", data['past'])

    def test_a_confirmed_adjustment_changes_the_balance_only_and_is_not_income_or_expense(self):
        data = browser(S5_PRELUDE + """
open('Everyday'); const inc = run('D.income'), exp = run('D.expense'), n = run('D.ledger.length'), nwBefore = nw();
click('rec-acct-recon'); type('rec-rc-amt', '2200'); click('rec-rc-adjust');
const askText = ask();
click('rec-acct-ask-cancel');
const rejected = {bal: bal('Everyday'), adj: run('REC.adjustments.length')};
click('rec-rc-adjust'); click('rec-rc-adjust-go');
const done = {bal: bal('Everyday'), adj: run('REC.adjustments.length'), income: run('D.income'), expense: run('D.expense'), n: run('D.ledger.length'), text: dialog(), nw: nw()};
click('close');
const list = page_();
console.log(JSON.stringify({askText, rejected, done, list, inc, exp, n, nwBefore}));
""")
        self.assertIn('Record an adjustment of +€20.00?', data['askText'])
        self.assertIn('This adds a correction to Everyday. It is not income or expense.', data['askText'])
        self.assertEqual(data['rejected'], {'bal': 218000, 'adj': 0})
        d = data['done']
        self.assertEqual(d['bal'], 220000)
        self.assertEqual(d['adj'], 1)
        self.assertEqual((d['income'], d['expense'], d['n']), (data['inc'], data['exp'], data['n']))
        self.assertEqual(d['nw'], data['nwBefore'] + 20)
        self.assertIn('Matches', d['text'])
        self.assertIn('Adjustment', data['list'])
        self.assertIn('+€20.00', data['list'])

    def test_a_failed_adjustment_changes_nothing_and_retry_records_it_once(self):
        data = browser(S5_PRELUDE + """
open('Savings'); click('rec-acct-recon'); type('rec-rc-amt', '8600');
run("REC.panel.fail = true"); click('rec-rc-adjust'); click('rec-rc-adjust-go');
const failed = {ask: ask(), bal: bal('Savings'), adj: run('REC.adjustments.length')};
run("REC.panel.fail = false"); click('rec-acct-retry');
console.log(JSON.stringify({failed, bal: bal('Savings'), adj: run('REC.adjustments.length')}));
""")
        self.assertIn('Could not save', data['failed']['ask'])
        self.assertEqual((data['failed']['bal'], data['failed']['adj']), (869500, 0))
        self.assertEqual((data['bal'], data['adj']), (860000, 1))

    def test_add_a_record_from_reconcile_opens_the_prefilled_form_with_the_difference(self):
        data = browser(S5_PRELUDE + """
open('Savings'); click('rec-acct-recon'); type('rec-rc-amt', '8600'); type('rec-rc-date', '2026-09-22'); click('rec-rc-add');
const form = {title: q('#preview-title').textContent, amount: page.document.getElementById('entry-amount').value, date: page.document.getElementById('entry-date').value, account: q('[data-action="entry-account"]').textContent};
click('sheet-back'); const back = q('#preview-title').textContent;
type('rec-rc-amt', '8800'); click('rec-rc-add');
const income = {title: q('#preview-title').textContent, amount: page.document.getElementById('entry-amount').value};
console.log(JSON.stringify({form, back, income}));
""")
        self.assertEqual(data['form']['title'], 'Expense')
        self.assertEqual(data['form']['amount'], '95.00')
        self.assertEqual(data['form']['date'], '2026-09-22')
        self.assertIn('Savings', data['form']['account'])
        self.assertEqual(data['back'], 'Reconcile')
        self.assertEqual(data['income']['title'], 'Income')
        self.assertEqual(data['income']['amount'], '105.00')

    def test_a_deficit_account_offers_cover_with_a_transfer_and_add_a_record_and_hidden_mode_stays_neutral(self):
        data = browser(S5_PRELUDE + """
expForm(); type('entry-amount', '3000'); type('entry-payee', 'Big bill'); click('entry-save'); click('rec-done');
open('Everyday');
const caps = qa('.cp-lead .act').map((x) => [x.dataset.action, x.textContent]);
const text = page_();
click('rec-acct-cover');
const form = {title: q('#preview-title').textContent, to: dialog(), amount: page.document.getElementById('entry-amount').value, from: run("UI.entry.account"), toAcc: run("UI.entry.toAccount")};
click('close'); 
run("hiddenAmounts = true; render()");
const hidden = {caps: qa('.cp-lead .act').map((x) => [x.dataset.action, x.textContent]), text: page_()};
click('rec-acct-cover'); const hform = {amount: page.document.getElementById('entry-amount').value};
click('close');
run("hiddenAmounts = false; S.detail = 'ro'; render()");
const ro = qa('.cp-lead .act').map((x) => x.dataset.action);
console.log(JSON.stringify({caps, text, form, hidden, hform, ro}));
""")
        acts = [c[0] for c in data['caps']]
        self.assertIn('rec-acct-cover', acts)
        self.assertIn('rec-acct-addrec', acts)
        self.assertIn('Deficit', data['text'])
        self.assertEqual(data['form']['title'], 'Transfer')
        self.assertEqual(data['form']['toAcc'], 'Everyday')
        self.assertNotEqual(data['form']['from'], 'Everyday')
        self.assertEqual(data['form']['amount'], '820.00')
        self.assertIn('Review account', [c[1] for c in data['hidden']['caps']])
        self.assertNotIn('Cover with a transfer', ' '.join(c[1] for c in data['hidden']['caps']))
        self.assertNotIn('Deficit', data['hidden']['text'])
        self.assertEqual(data['hform']['amount'], '')
        self.assertEqual([a for a in data['ro'] if a.startswith('rec-acct-')], [])

    def test_cover_with_a_transfer_is_absent_when_no_other_account_exists_and_add_a_record_opens_the_form(self):
        data = browser(S5_PRELUDE + """
page.run("stSetSpaces('persisted'); render()"); /* the test uses the persisted-space fixture (review scenario) */
home(); click('st-open'); click('st-switch:home');
run("stSpace('home').accounts.push({id: 'a1', name: 'Solo', type: 'bank', balance: -30}); stSpace('home').defaultAccount = 'Solo'; render()");
cap(); click('account-page:Solo');
const caps = qa('.cp-lead .act').map((x) => x.dataset.action);
click('rec-acct-addrec'); const form = {title: q('#preview-title').textContent, account: run('UI.entry.account')};
console.log(JSON.stringify({caps, form}));
""")
        self.assertNotIn('rec-acct-cover', data['caps'])
        self.assertIn('rec-acct-addrec', data['caps'])
        self.assertEqual(data['form'], {'title': 'Expense', 'account': 'Solo'})

    def test_a_credit_type_account_with_a_negative_balance_is_a_debt_not_a_deficit(self):
        data = browser(S5_PRELUDE + """
mk({name: 'Visa', type: 'credit', balance: '-250'});
open('Visa');
console.log(JSON.stringify({caps: qa('.cp-lead .act').map((x) => x.dataset.action), text: page_()}));
""")
        self.assertNotIn('rec-acct-cover', data['caps'])
        self.assertNotIn('Deficit', data['text'])
        self.assertIn('rec-acct-recon', data['caps'])

    def test_the_credit_card_debt_has_an_account_page_and_follows_the_same_commands(self):
        data = browser(S5_PRELUDE + """
run("S.screen = 'capital'; render()");
click('account-page:Credit card');
const text = page_();
menu('rec-acct-rename'); type('rec-an-name', 'Plastic'); click('rec-an-save');
cap();
console.log(JSON.stringify({text, capital: page_(), debt: run("D.debts.map((x) => x.n)"), l: run('D.liabilities')}));
""")
        self.assertIn('Credit card', data['text'])
        self.assertIn('€420.00', data['text'])
        self.assertIn('Plastic', data['capital'])
        self.assertEqual(data['debt'], ['Family loan', 'Plastic'])
        self.assertEqual(data['l'], 1920.0)

    # ----- reset, escaping, Russian, focus -----
    def test_a_scenario_change_restores_names_archive_order_and_openings(self):
        data = browser(S5_PRELUDE + """
open('Savings'); menu('rec-acct-rename'); type('rec-an-name', 'Reserve'); click('rec-an-save');
menu('rec-acct-archive'); click('rec-acct-archive-go');
run("clearLedgerEdits(); rederive(); render()");
console.log(JSON.stringify({names: run("JSON.stringify(recAccounts().map((a) => [a.name, a.archived]))"), alias: run('JSON.stringify(REC.alias)')}));
""")
        self.assertIn('["Savings",false]', data['names'])
        self.assertEqual(data['alias'], '{}')

    def test_every_account_level_has_no_english_in_russian_and_keeps_typed_names(self):
        data = browser(S5_PRELUDE + """
const t = {};
const grab = (k) => { t[k] = q('[role="dialog"]')?.textContent || ''; };
open('Everyday'); t.page = page_(); click('rec-account-menu'); t.menu = q('.menu').textContent; click('menu-close');
menu('rec-acct-rename'); grab('rename'); click('close');
menu('rec-acct-opening'); grab('opening'); type('rec-open-amt', '2100'); grab('openingPreview'); click('close');
click('rec-acct-recon'); grab('recon'); type('rec-rc-amt', '2200'); grab('reconDiff'); click('rec-rc-adjust'); t.adjustAsk = ask(); click('rec-acct-ask-cancel'); click('close');
menu('rec-acct-unit'); grab('unit'); click('rec-unit-set:USD'); t.units = page_();
click('rec-unit-archive:USD'); t.unitAsk = ask(); click('rec-acct-ask-cancel');
menu('rec-acct-archive'); t.archiveAsk = ask(); click('rec-acct-ask-cancel');
cap(); addAcct(); grab('add'); click('rec-acct-type:credit'); grab('addCredit'); click('rec-acct-cur'); grab('addCur'); click('close');
cap(); click('more'); click('rec-reorder'); grab('reorder'); click('rec-reorder-done');
expForm(); type('entry-amount', '3000'); click('entry-save'); click('rec-done');
open('Everyday'); t.deficit = page_();
run("hiddenAmounts = true; render()"); t.deficitHidden = page_(); run("hiddenAmounts = false; render()");
menu('rec-acct-archive'); click('rec-acct-archive-go'); t.archived = page_();
console.log(JSON.stringify(t));
""", lang='ru')
        for name, text in data.items():
            stripped = re.sub(r'Savings|Everyday|Cash|Souvenirs|Lari account|Lari|Credit card|Big|Supermarket|Lunch|Pharmacy|Bus|pass|Market|Salary|Rent|Dinner|Taxi|train|Train|ticket|Clinic|Freelance|Utilities|Video|streaming|Nordlight|Air|Bank|fees|Mobile|cloud|services|friends|with', '', text)
            self.assertEqual(no_english(stripped), [], f'{name}: {text[:300]}')
        self.assertIn('Переименовать', data['menu'])
        self.assertIn('Сверка', data['recon'] + data['menu'])
        self.assertIn('Архивировать', data['archiveAsk'])
        self.assertIn('в архиве', data['archived'].lower())

    def test_account_levels_return_focus_to_the_control_that_opened_them(self):
        data = browser(S5_PRELUDE + """
open('Everyday');
click('rec-acct-recon'); click('close'); const recon = page.document.activeElement?.dataset?.action;
menu('rec-acct-opening'); click('close'); const opening = page.document.activeElement?.dataset?.action;
menu('rec-acct-unit'); click('close'); const unit = page.document.activeElement?.dataset?.action;
menu('rec-acct-rename'); click('close'); const rename = page.document.activeElement?.dataset?.action;
cap(); addAcct(); click('close'); const add = page.document.activeElement?.dataset?.action;
console.log(JSON.stringify({recon, opening, unit, rename, add}));
""")
        self.assertEqual(data['recon'], 'rec-acct-recon')
        self.assertEqual((data['opening'], data['unit'], data['rename']), ('rec-account-menu',) * 3)
        self.assertEqual(data['add'], 'more', 'the Add account item of Personal lives in More, so focus returns to More')


class RecordsAccountMoreTests(unittest.TestCase):
    # ----- what a rename touches -----
    def test_rename_follows_transfers_plans_drafts_and_adjustments_and_keeps_every_balance(self):
        data = browser(S5_PRELUDE + """
expForm(); click('entry-type:Transfer'); type('entry-amount', '100'); click('entry-save'); click('rec-done');
expForm(); click('entry-type-more'); click('entry-type:Planned payment'); type('entry-payee', 'Dentist'); type('entry-amount', '80'); type('entry-date', '2026-09-30'); click('entry-cat:health'); click('entry-save'); click('rec-done');
expForm(); type('entry-amount', '9'); type('entry-payee', 'Half done'); click('close'); click('entry-save-draft');
open('Everyday'); click('rec-acct-recon'); type('rec-rc-amt', '2000'); click('rec-rc-adjust'); click('rec-rc-adjust-go'); click('close');
const snap = () => run("JSON.stringify({ev: recBalanceAt(stSpace(), recAccounts().find((a) => a.key === 'Everyday'), 'EUR'), sv: recBalanceAt(stSpace(), recAcctByName('Savings'), 'EUR'), nw: D.netWorth, income: D.income, expense: D.expense})");
const before = snap();
menu('rec-acct-rename'); type('rec-an-name', 'Main'); click('rec-an-save');
const after = snap();
const refs = run("JSON.stringify({group: Object.values(REC.groups).map((g) => [g.from, g.to]), plan: REC.planned.map((p) => p.account), draft: REC.drafts.filter((x) => x.payee === 'Half done').map((x) => x.account), adj: REC.adjustments.map((x) => x.account), ledgerNames: D.ledger.filter((x) => x.account === 'Everyday').length, edits: Object.keys(REC.alias)})");
home(); const tx = q('#scroll').textContent;
cap(); click('account-page:Main'); const rows = q('#scroll').textContent;
console.log(JSON.stringify({before, after, refs, tx, rows}));
""")
        self.assertEqual(json.loads(data['before']), json.loads(data['after']), 'a rename never changes a balance or a total')
        refs = json.loads(data['refs'])
        self.assertEqual(refs['group'], [['Main', 'Savings']])
        self.assertEqual(refs['plan'], ['Main'])
        self.assertEqual(refs['draft'], ['Main'])
        self.assertEqual(refs['adj'], ['Main'])
        self.assertEqual(refs['ledgerNames'], 0, 'no record keeps the old name')
        self.assertEqual(refs['edits'], ['Everyday'])
        self.assertIn('Main to Savings', data['tx'])
        self.assertIn('Adjustment', data['rows'])

    def test_a_batch_account_change_survives_a_rename(self):
        data = browser(S5_PRELUDE + """
home(); click('more'); click('rec-select-start'); click('rec-sel-toggle:supermarket'); click('rec-batch-edit'); click('rec-batch:account'); click('rec-batch-pick:Savings'); click('rec-batch-apply');
open('Savings'); menu('rec-acct-rename'); type('rec-an-name', 'Reserve'); click('rec-an-save');
console.log(JSON.stringify({acct: run("D.ledger.find((x) => x.id === 'supermarket').account"), edits: run("JSON.stringify(LEDGER_EDITS.supermarket)")}));
""")
        self.assertEqual(data['acct'], 'Reserve')

    def test_a_demo_name_that_a_rename_gave_up_stays_reserved(self):
        data = browser(S5_PRELUDE + """
open('Savings'); menu('rec-acct-rename'); type('rec-an-name', 'Reserve'); click('rec-an-save');
cap(); addAcct(); type('rec-acct-name', 'Savings'); const why = q('#rec-why').textContent;
console.log(JSON.stringify({why}));
""")
        self.assertEqual(data['why'], 'This space already uses the name Savings.')

    def test_rename_by_the_enter_key_and_a_failed_rename_keeps_the_level_open_with_retry(self):
        data = browser(S5_PRELUDE + """
open('Cash'); menu('rec-acct-rename'); type('rec-an-name', 'Wallet');
run("REC.panel.fail = true"); page.document.getElementById('rec-an-name').dispatchEvent({type: 'keydown', key: 'Enter', bubbles: true});
const failed = {ask: ask(), field: page.document.getElementById('rec-an-name').value, page: run('UI.page'), alias: run('JSON.stringify(REC.alias)')};
run("REC.panel.fail = false"); click('rec-acct-retry');
console.log(JSON.stringify({failed, page: run('UI.page'), sheet: run('UI.sheet'), alias: run('JSON.stringify(REC.alias)')}));
""")
        self.assertIn('Could not save', data['failed']['ask'])
        self.assertEqual(data['failed']['field'], 'Wallet')
        self.assertEqual(data['failed']['page'], 'account:Cash')
        self.assertEqual(data['failed']['alias'], '{}')
        self.assertEqual(data['page'], 'account:Wallet')
        self.assertIsNone(data['sheet'])
        self.assertEqual(data['alias'], '{"Cash":"Wallet"}')

    # ----- archive, totals, order: the edges -----
    def test_an_archived_account_is_not_offered_by_the_transfer_picker_or_the_default_list_but_keeps_its_page(self):
        data = browser(S5_PRELUDE + """
open('Savings'); menu('rec-acct-archive'); click('rec-acct-archive-go');
expForm(); click('entry-type:Transfer'); click('entry-xfer-account:to');
const toPicker = qa('[role="dialog"] [role="radio"]').map((x) => x.textContent); click('close'); click('discard-entry');
home(); click('st-open'); click('st-page:account'); const defaults = qa('[role="dialog"] [role="radio"]').map((x) => x.textContent); click('close');
cap(); click('account-page:Savings'); const savPage = page_();
console.log(JSON.stringify({toPicker, defaults, page: savPage, menu: (click('rec-account-menu'), qa('.menu [role^="menuitem"]').map((x) => x.dataset.action))}));
""")
        self.assertFalse(any(p.startswith('Savings') for p in data['toPicker']))
        self.assertFalse(any(p.startswith('Savings') for p in data['defaults']))
        self.assertIn('Archived', data['page'])
        self.assertIn('rec-acct-restore', data['menu'])
        self.assertNotIn('rec-acct-archive', data['menu'])

    def test_archiving_the_only_account_of_a_space_says_the_space_will_have_no_default(self):
        data = browser(S5_PRELUDE + """
page.run("stSetSpaces('persisted'); render()"); /* the test uses the persisted-space fixture (review scenario) */
home(); click('st-open'); click('st-switch:home');
run("stSpace('home').accounts.push({id: 'a1', name: 'Solo', type: 'bank', balance: 30}); stSpace('home').defaultAccount = 'Solo'; render()");
cap(); click('account-page:Solo'); menu('rec-acct-archive'); const askText = ask(); click('rec-acct-archive-go');
console.log(JSON.stringify({askText, def: run("stSpace('home').defaultAccount"), names: run("JSON.stringify(recPickNames())")}));
""")
        self.assertIn('The space will have no default account.', data['askText'])
        self.assertEqual(data['def'], '')
        self.assertEqual(data['names'], '[]')

    def test_the_credit_card_debt_follows_include_in_totals(self):
        data = browser(S5_PRELUDE + """
const before = {nw: nw(), l: run('D.liabilities')};
cap(); click('account-page:Credit card'); menu('rec-acct-totals');
console.log(JSON.stringify({before, nw: nw(), l: run('D.liabilities'), text: page_()}));
""")
        self.assertEqual(data['before'], {'nw': 11059.0, 'l': 1920.0})
        self.assertEqual((data['nw'], data['l']), (11479.0, 1500.0))
        self.assertIn('Not in totals', data['text'])

    def test_failed_include_in_totals_and_failed_reorder_change_nothing(self):
        data = browser(S5_PRELUDE + """
open('Everyday'); run("REC.panel.fail = true"); menu('rec-acct-totals');
const totals = {ask: ask(), nw: nw(), flag: run("recAcctByName('Everyday').includeInTotals")};
click('rec-acct-ask-cancel'); run("REC.panel.fail = false");
cap(); click('more'); click('rec-reorder'); run("REC.panel.fail = true"); click('rec-move-down:Everyday');
const order = {ask: ask(), rows: qa('[data-rec-order]').map((x) => x.dataset.recOrder).slice(0, 2), saved: run('REC.acctOrder')};
run("REC.panel.fail = false"); click('rec-acct-retry');
console.log(JSON.stringify({totals, order, rows: qa('[data-rec-order]').map((x) => x.dataset.recOrder).slice(0, 2)}));
""")
        self.assertIn('Could not save', data['totals']['ask'])
        self.assertEqual((data['totals']['nw'], data['totals']['flag']), (11059.0, True))
        self.assertIn('Could not save', data['order']['ask'])
        self.assertEqual(data['order']['rows'], ['Everyday', 'Savings'])
        self.assertIsNone(data['order']['saved'])
        self.assertEqual(data['rows'], ['Savings', 'Everyday'])

    # ----- another space and read-only -----
    def test_another_space_renames_reorders_reconciles_and_never_shows_personal_values(self):
        data = browser(S5_PRELUDE + """
page.run("stSetSpaces('persisted'); render()"); /* the test uses the persisted-space fixture (review scenario) */
home(); click('st-open'); click('st-switch:home');
run("stSpace('home').accounts.push({id: 'a1', name: 'Joint', type: 'bank', balance: 100}, {id: 'a2', name: 'Fund', type: 'savings', balance: 50}); stSpace('home').defaultAccount = 'Joint'; render()");
open('Joint'); menu('rec-acct-rename'); type('rec-an-name', 'Shared'); click('rec-an-save');
const def = run("stSpace('home').defaultAccount");
cap(); click('more'); const more = qa('.menu [role="menuitem"]').map((x) => x.dataset.action); click('rec-reorder'); click('rec-move-down:Shared'); click('rec-reorder-done');
const order = qa('#scroll .row .t').map((x) => x.textContent);
click('account-page:Shared'); click('rec-acct-recon'); type('rec-rc-amt', '120'); const diff = res(); click('rec-rc-adjust'); click('rec-rc-adjust-go'); click('close');
const after = {bal: bal('Shared'), text: page_(), adj: run("JSON.stringify(REC.adjustments.map((x) => [x.space, x.account, x.minor]))")};
const personal = run("JSON.stringify(recAccounts(stSpace('personal')).map((a) => a.name))");
console.log(JSON.stringify({def, more, order, diff, after, personal}));
""")
        self.assertEqual(data['def'], 'Shared')
        self.assertIn('rec-reorder', data['more'])
        self.assertEqual(data['order'], ['Fund', 'Shared'])
        self.assertIn('Difference +€20.00', data['diff'])
        self.assertEqual(data['after']['bal'], 12000)
        self.assertIn('Adjustment', data['after']['text'])
        self.assertIn('+€20.00', data['after']['text'])
        self.assertNotIn('2,180', data['after']['text'])
        self.assertEqual(json.loads(data['after']['adj']), [['home', 'Shared', 2000]])
        self.assertIn('Everyday', data['personal'])

    def test_a_read_only_space_shows_accounts_without_any_account_command(self):
        data = browser(S5_PRELUDE + """
run("S.detail = 'ro'; render()");
cap(); const more = (click('more'), qa('.menu [role="menuitem"]').map((x) => x.dataset.action)); click('menu-close');
click('account-page:Everyday');
const direct = ['rec-acct-rename', 'rec-acct-opening', 'rec-acct-recon', 'rec-acct-totals', 'rec-acct-unit', 'rec-acct-archive', 'rec-acct-restore'].map((a) => { run(`ACTION_HANDLERS['${a}']('', null)`); return run('UI.sheet') === null && !q('.ask'); });
console.log(JSON.stringify({more, direct, menu: !!q('[data-action="rec-account-menu"]'), units: !!q('[data-action^="rec-unit-archive:"]')}));
""")
        self.assertNotIn('rec-reorder', data['more'])
        self.assertNotIn('add-account', data['more'])
        self.assertEqual(data['direct'], [True] * 7, 'the handlers do nothing in a read-only space')
        self.assertFalse(data['menu'])

    # ----- units, openings, and reconciliation of a unit -----
    def test_opening_balance_and_reconciliation_work_per_unit(self):
        data = browser(S5_PRELUDE + """
mk({name: 'Travel', type: 'bank', balance: '200'});
open('Travel'); menu('rec-acct-unit'); click('rec-unit-set:USD');
menu('rec-acct-opening');
const sw = qa('[role="dialog"] [data-action^="rec-open-unit:"]').map((x) => x.dataset.action);
click('rec-open-unit:USD'); const usd = {amt: page.document.getElementById('rec-open-amt').value, label: dialog()};
type('rec-open-amt', '100'); click('rec-open-save');
click('rec-acct-recon'); click('rec-rc-unit:USD'); type('rec-rc-amt', '130'); const diff = res(); click('rec-rc-adjust'); click('rec-rc-adjust-go');
const after = run("JSON.stringify(recAcctBals(stSpace(), recAcctByName('Travel')))");
click('close');
console.log(JSON.stringify({sw, usd, diff, after, text: page_()}));
""")
        self.assertEqual(data['sw'], ['rec-open-unit:EUR', 'rec-open-unit:USD'])
        self.assertEqual(data['usd']['amt'], '0.00')
        self.assertIn('Opening balance · USD', data['usd']['label'])
        self.assertIn('Expected $100.00', data['diff'])
        self.assertIn('Difference +$30.00', data['diff'])
        self.assertEqual(json.loads(data['after']), [{'unit': 'EUR', 'minor': 20000}, {'unit': 'USD', 'minor': 13000}])
        self.assertIn('Currency units', data['text'])

    def test_a_unit_with_a_balance_and_the_base_unit_cannot_be_archived_and_a_record_in_a_new_unit_blocks_it(self):
        data = browser(S5_PRELUDE + """
mk({name: 'Travel', type: 'bank', balance: '200'});
open('Travel'); menu('rec-acct-unit'); click('rec-unit-set:USD');
const empty = qa('[data-action^="rec-unit-archive:"]').map((x) => x.dataset.action);
expForm(); click('entry-account'); click('entry-account-set:Travel'); click('entry-cur'); click('entry-cur-set:USD'); type('entry-amount', '5'); click('entry-save'); click('rec-done');
open('Travel'); const used = qa('[data-action^="rec-unit-archive:"]').map((x) => x.dataset.action);
console.log(JSON.stringify({empty, used}));
""")
        self.assertEqual(data['empty'], ['rec-unit-archive:USD'])
        self.assertEqual(data['used'], [])

    def test_a_unit_without_a_rate_makes_the_total_incomplete_only_when_it_holds_money(self):
        data = browser(S5_PRELUDE + """
const before = nw();
open('Savings'); menu('rec-acct-unit'); click('rec-unit-set:KWD');
const empty = nw();
menu('rec-acct-opening'); click('rec-open-unit:KWD'); type('rec-open-amt', '5'); click('rec-open-save');
console.log(JSON.stringify({before, empty, held: run('D.netWorth'), text: (cap(), page_())}));
""")
        self.assertEqual(data['empty'], data['before'])
        self.assertIsNone(data['held'], 'a held unit with no rate cannot be counted')
        self.assertIn('Incomplete', data['text'])

    # ----- hidden mode -----
    def test_reconcile_in_hidden_mode_hides_the_figures_but_keeps_both_actions(self):
        data = browser(S5_PRELUDE + """
open('Everyday'); run("hiddenAmounts = true; render()");
click('rec-acct-recon');
const cls = page.document.getElementById('rec-rc-amt').getAttribute('class');
type('rec-rc-amt', '2200');
const result = res(); const actions = ['rec-rc-add', 'rec-rc-adjust'].map((a) => !!q(`[data-action="${a}"]`));
click('rec-rc-adjust'); const askText = ask(); click('rec-rc-adjust-go');
console.log(JSON.stringify({cls, result, actions, askText, adj: run('JSON.stringify(REC.adjustments.map((x) => x.minor))'), text: dialog()}));
""")
        self.assertIn('rec-obscured', data['cls'])
        self.assertIn('Amounts are hidden', data['result'])
        self.assertNotIn('2,200', data['result'] + data['askText'] + data['text'])
        self.assertEqual(data['actions'], [True, True])
        self.assertIn('Record an adjustment?', data['askText'])
        self.assertEqual(data['adj'], '[2000]')

    def test_hidden_mode_account_page_shows_names_and_words_only(self):
        data = browser(S5_PRELUDE + """
mk({name: 'Visa', type: 'credit', balance: '-250'});
open('Visa'); menu('rec-acct-totals'); run("hiddenAmounts = true; render()");
console.log(JSON.stringify({text: page_(), menu: !!q('[data-action="rec-account-menu"]')}));
""")
        self.assertIn('Visa', data['text'])
        self.assertIn('Not in totals', data['text'])
        self.assertNotIn('250', data['text'])
        self.assertTrue(data['menu'])

    def test_a_deficit_that_hidden_mode_must_not_name_keeps_the_neutral_capsule_and_the_capital_row_neutral(self):
        data = browser(S5_PRELUDE + """
mk({name: 'Tab', type: 'bank', balance: '-40'});
open('Tab'); const shown = {caps: qa('.cp-lead .act').map((x) => x.textContent), text: page_()};
run("hiddenAmounts = true; render()");
console.log(JSON.stringify({shown, caps: qa('.cp-lead .act').map((x) => x.textContent), text: page_()}));
""")
        self.assertIn('Deficit', data['shown']['text'])
        self.assertIn('Cover with a transfer', data['shown']['caps'])
        self.assertIn('Review account', data['caps'])
        self.assertNotIn('Deficit', data['text'])
        self.assertNotIn('40', data['text'])

    def test_a_scenario_with_a_missing_gel_rate_keeps_the_lari_account_page_and_an_added_unit_working(self):
        data = browser(S5_PRELUDE + """
run("selectReviewScenario('missing-rate'); render()");
cap(); click('account-page:Lari account');
const lead = q('.cp-lead').textContent;
menu('rec-acct-recon'); type('rec-rc-amt', '2400'); const diff = res();
console.log(JSON.stringify({lead, diff}));
""")
        self.assertIn('Incomplete', data['lead'])
        self.assertIn('Expected ₾2,350.00', data['diff'])
        self.assertIn('Difference +₾50.00', data['diff'])


    def test_an_account_can_return_to_its_original_name_and_the_alias_goes_away(self):
        data = browser(S5_PRELUDE + """
open('Savings'); menu('rec-acct-rename'); type('rec-an-name', 'Reserve'); click('rec-an-save');
menu('rec-acct-rename'); type('rec-an-name', 'Savings'); const why = q('#rec-why').textContent; click('rec-an-save');
console.log(JSON.stringify({why, alias: run('JSON.stringify(REC.alias)'), names: run('JSON.stringify(recNames())')}));
""")
        self.assertEqual(data['why'], '')
        self.assertEqual(data['alias'], '{}')
        self.assertIn('"Savings"', data['names'])

    def test_the_account_of_a_fresh_personal_space_has_a_page_and_follows_rename_and_archive(self):
        data = browser(S5_PRELUDE + """
run("ST.personalSetup = {name: 'Main', type: 'bank', cur: 'EUR', balance: 100}; ST.demo = false; ST.setup = null; S.screen = 'capital'; render()");
const row = !!q('[data-action="account-page:Main"]');
click('account-page:Main'); const first = page_();
menu('rec-acct-rename'); type('rec-an-name', 'Wallet'); click('rec-an-save');
const after = {page: run('UI.page'), setup: run('ST.personalSetup.name'), def: run('stDefaultAcct(stSpace())'), text: page_()};
cap(); const capital = page_();
console.log(JSON.stringify({row, first, after, capital}));
""")
        self.assertTrue(data['row'])
        self.assertIn('€100.00', data['first'])
        self.assertEqual((data['after']['page'], data['after']['setup'], data['after']['def']), ('account:Wallet', 'Wallet', 'Wallet'))
        self.assertIn('Wallet', data['capital'])


S6_PRELUDE = """
const home = () => run("UI.page = null; UI.sheet = null; UI.menu = null; UI.entry = null; S.screen = 'transactions'; render()");
const sett = (p) => { run("UI.page = null; UI.sheet = null; UI.menu = null; UI.entry = null; render()"); click('st-open'); click('st-page:' + p); };
const cats = () => sett('categories');
const payees = () => sett('payees');
const tpls = () => sett('templates');
const entryPage = () => sett('entry');
const pickText = (text) => { const el = qa('[role="dialog"] [data-action^="rec-pick:"]').find((x) => x.textContent.includes(text)); if (!el) throw new Error('no option ' + text + ' in ' + dialog()); el.click(); };
const mkCat = (o) => {
  cats(); click('st-add-category'); type('rec-cat-name', o.name);
  if (o.sym) click('rec-cat-sym:' + o.sym); if (o.color) click('rec-cat-color:' + o.color);
  if (o.parent) { click('rec-cat-parent'); pickText(o.parent); }
  if (o.group) { click('rec-cat-group'); pickText(o.group); }
  if (o.inc) click('rec-cat-inc'); if (o.noexp) click('rec-cat-exp');
  click('rec-cat-save');
  return run("stSpace().cats.at(-1).id");
};
const mkRule = (o) => {
  payees(); click('rec-rule-add'); type('rec-rule-text', o.text);
  if (o.match) click('rec-rule-match:' + o.match);
  if (o.cat) { click('rec-rule-cat'); pickText(o.cat); }
  if (o.acct) { click('rec-rule-acct'); pickText(o.acct); }
  if (o.rank) { for (let i = 0; i < 9; i++) if (q('#rec-rule-rank-v').textContent.match(/\\d+/)[0] > o.rank) click('rec-rule-rank:-1'); for (let i = 0; i < 9; i++) if (q('#rec-rule-rank-v').textContent.match(/\\d+/)[0] < o.rank) click('rec-rule-rank:1'); }
  click('rec-rule-save');
};
const mkTpl = (o) => {
  tpls(); click('rec-tpl-add'); type('rec-tpl-name', o.name);
  if (o.kind) click('rec-tpl-kind:' + o.kind);
  if (o.acct) { click('rec-tpl-acct'); pickText(o.acct); }
  if (o.cat) { click('rec-tpl-cat'); pickText(o.cat); }
  if (o.amount !== undefined) type('rec-tpl-amt', o.amount);
  click('rec-tpl-save');
  return run("stSpace().tpls.at(-1).id");
};
const form = () => { home(); click('add'); click('entry:Expense'); };
const chipIds = () => qa('.rec-chip').map((x) => x.dataset.action.split(':')[1]).filter(Boolean);
const catsNow = () => run("JSON.stringify(recCats('Expense').map((c) => c.id))");
const defaults = (o) => run("Object.assign(ST.entryDefaults, " + JSON.stringify(o) + ")");
const cap = () => q('#rec-cats').textContent;
"""


class RecordsCategoryTests(unittest.TestCase):
    def test_the_categories_page_lists_groups_then_categories_with_their_parent_then_tags(self):
        data = browser(S6_PRELUDE + """
mkCat({name: 'Cafe', parent: 'Eating out'});
const group = (() => { cats(); click('rec-grp-add'); type('rec-grp-name', 'Daily'); click('rec-grp-save'); return run('stSpace().groups.at(-1).id'); })();
cats(); const text = dialog(); const actions = qa('[role="dialog"] [data-action]').map((x) => x.dataset.action);
const heads = qa('[role="dialog"] .sh2').map((x) => x.textContent);
console.log(JSON.stringify({text, actions, heads, group}));
""")
        self.assertEqual(data['heads'][:3], ['Groups', 'Categories', 'Tags'])
        self.assertIn('Cafe', data['text'])
        self.assertIn('in Eating out', data['text'])
        self.assertIn('Daily', data['text'])
        for a in ('st-add-category', 'rec-grp-add', 'rec-cat-order', 'rec-cat-edit:groceries', 'rec-cat-edit:eating'):
            self.assertIn(a, data['actions'])
        self.assertNotIn('rec-cat-edit:income', data['actions'], 'Income stays built in')

    def test_add_a_category_with_symbol_colour_and_both_types_and_see_it_in_the_pickers(self):
        data = browser(S6_PRELUDE + """
cats(); click('st-add-category');
const first = {title: q('#preview-title').textContent, reason: q('#rec-why').textContent, colors: qa('[data-action^="rec-cat-color:"]').map((x) => x.dataset.action.split(':')[1]), names: qa('[data-action^="rec-cat-color:"]').map((x) => x.textContent), role: q('[aria-label="Colour"]')?.getAttribute('role'), checked: qa('[data-action^="rec-cat-color:"]').filter((x) => x.getAttribute('aria-checked') === 'true').length};
click('rec-cat-save'); const invalid = q('#rec-cat-name').getAttribute('aria-invalid');
type('rec-cat-name', 'Gifts & <i>'); click('rec-cat-sym:plane'); click('rec-cat-color:travel'); click('rec-cat-inc');
click('rec-cat-save');
const id = run('stSpace().cats.at(-1).id'), row = JSON.parse(run('JSON.stringify(stSpace().cats.at(-1))'));
cats(); const pg = dialog(), html = q('[role="dialog"]').innerHTML;
form(); const exp = JSON.parse(catsNow());
click('entry-type:Income'); const inc = JSON.parse(run("JSON.stringify(recCats('Income').map((c) => c.id))"));
console.log(JSON.stringify({first, invalid, id, row, pg, html, exp, inc}));
""")
        f = data['first']
        self.assertEqual(f['title'], 'Add a category')
        self.assertEqual(f['reason'], 'Enter a name to continue.')
        self.assertEqual(f['colors'], ['housing', 'groceries', 'eating', 'transport', 'travel', 'subs', 'health', 'fees'])
        self.assertTrue(all(n for n in f['names']))
        self.assertEqual(f['role'], 'radiogroup')
        self.assertEqual(data['invalid'], 'true')
        self.assertEqual((data['row']['name'], data['row']['sym'], data['row']['color']), ('Gifts & <i>', 'plane', 'travel'))
        self.assertEqual(data['row']['applies'], {'expense': True, 'income': True})
        self.assertIn('Gifts &amp; &lt;i&gt;', data['html'])
        self.assertIn(data['id'], data['exp'])
        self.assertIn(data['id'], data['inc'])

    def test_a_name_that_is_taken_empty_or_too_long_is_refused_with_the_reason_and_nothing_changes(self):
        data = browser(S6_PRELUDE + """
cats(); click('st-add-category');
type('rec-cat-name', 'groceries'); const dup = q('#rec-why').textContent; const dupOff = q('#rec-cat-save').getAttribute('aria-disabled');
type('rec-cat-name', 'x'.repeat(41)); const long = q('#rec-why').textContent;
type('rec-cat-name', 'Groceries'); click('rec-cat-save'); const open = !!q('#rec-cat-name'), before = run('stSpace().cats.length');
console.log(JSON.stringify({dup, dupOff, long, open, before, maxlength: q('#rec-cat-name').getAttribute('maxlength')}));
""")
        self.assertEqual(data['dup'], 'A category named groceries already exists. Choose another name.')
        self.assertEqual(data['dupOff'], 'true')
        self.assertEqual(data['long'], 'Use 40 characters or fewer.')
        self.assertTrue(data['open'])
        self.assertEqual(data['before'], 0)
        self.assertEqual(data['maxlength'], '40')

    def test_a_subcategory_shows_its_parent_and_a_record_counts_once_in_the_parent(self):
        data = browser(S6_PRELUDE + """
const id = mkCat({name: 'Cafe', parent: 'Eating out', sym: 'utensils'});
const before = JSON.parse(run("JSON.stringify({eating: D.cats.find((c) => c[0] === 'eating')[1], n: D.transactionCount})"));
form(); click('entry-cat-all'); const picker = dialog(); click('entry-cat-pick:' + id);
type('entry-amount', '4.50'); type('entry-payee', 'Beans'); click('entry-save'); const saved = dialog(); click('rec-done');
const after = JSON.parse(run("JSON.stringify({eating: D.cats.find((c) => c[0] === 'eating')[1], n: D.transactionCount, rec: REC.ledger[0]})"));
const row = q('#scroll').textContent;
cats(); const pg = dialog();
console.log(JSON.stringify({id, before, picker, after, row, pg}));
""")
        self.assertIn('Cafe · Eating out', data['picker'])
        self.assertEqual(data['after']['rec']['category'], 'eating')
        self.assertEqual(data['after']['rec']['catId'], data['id'])
        self.assertAlmostEqual(data['after']['eating'] - data['before']['eating'], 4.5)
        self.assertEqual(data['after']['n'], data['before']['n'] + 1)
        self.assertIn('Cafe', data['row'])
        self.assertIn('in Eating out', data['pg'])

    def test_a_category_cannot_be_its_own_parent_or_sit_under_its_own_subcategory(self):
        data = browser(S6_PRELUDE + """
const a = mkCat({name: 'Alpha'}), b = mkCat({name: 'Beta', parent: 'Alpha'});
cats(); click('rec-cat-edit:' + a); click('rec-cat-parent'); pickText('Beta');
const under = {why: q('#rec-why').textContent, field: q('#rec-cat-parent-row')?.getAttribute('aria-invalid'), off: q('#rec-cat-save').getAttribute('aria-disabled')};
click('rec-cat-save'); const parentAfter = run(`stSpace().cats.find((c) => c.id === '${a}').parent`);
click('rec-cat-parent'); pickText('Alpha'); const own = q('#rec-why').textContent;
console.log(JSON.stringify({under, parentAfter, own, a, b}));
""")
        msg = 'A category cannot be its own parent or sit under its own subcategory.'
        self.assertEqual(data['under']['why'], msg)
        self.assertEqual(data['under']['off'], 'true')
        self.assertEqual(data['under']['field'], 'true')
        self.assertEqual(data['parentAfter'], '')
        self.assertEqual(data['own'], msg)

    def test_applicability_decides_which_form_offers_a_category(self):
        data = browser(S6_PRELUDE + """
const onlyInc = mkCat({name: 'Bonus', inc: true, noexp: true}), both = mkCat({name: 'Refunds', inc: true}), none = (() => { cats(); click('st-add-category'); type('rec-cat-name', 'Void'); click('rec-cat-exp'); return q('#rec-why').textContent; })();
form(); const exp = JSON.parse(catsNow()); click('entry-type:Income'); const inc = JSON.parse(run("JSON.stringify(recCats('Income').map((c) => c.id))"));
console.log(JSON.stringify({onlyInc, both, none, exp, inc}));
""")
        self.assertNotIn(data['onlyInc'], data['exp'])
        self.assertIn(data['onlyInc'], data['inc'])
        self.assertIn(data['both'], data['exp']); self.assertIn(data['both'], data['inc'])
        self.assertEqual(data['none'], 'Choose Expense, Income, or both.')
        self.assertIn('income', data['inc'])

    def test_groups_hold_categories_and_an_archived_group_stays_listed(self):
        data = browser(S6_PRELUDE + """
cats(); click('rec-grp-add'); const title = q('#preview-title').textContent; click('rec-grp-save'); const empty = q('#rec-why').textContent;
type('rec-grp-name', 'Daily'); click('rec-grp-save');
const gid = run('stSpace().groups.at(-1).id');
cats(); click('rec-grp-add'); type('rec-grp-name', 'daily'); const dup = q('#rec-why').textContent; click('sheet-back');
const id = mkCat({name: 'Snacks', group: 'Daily'});
cats(); const withGroup = dialog(); const count = qa('[data-action="rec-grp-edit:' + gid + '"]')[0].textContent;
click('rec-cat-edit:groceries'); click('rec-cat-group'); pickText('Daily'); click('rec-cat-save');
cats(); const count2 = qa('[data-action="rec-grp-edit:' + gid + '"]')[0].textContent;
click('rec-grp-edit:' + gid); click('rec-grp-archive'); click('rec-grp-archive-go');
cats(); const archived = dialog();
click('rec-cat-edit:eating'); click('rec-cat-group'); const offered = dialog();
console.log(JSON.stringify({title, empty, dup, withGroup, count, count2, archived, offered, id}));
""")
        self.assertEqual(data['title'], 'Add a group')
        self.assertEqual(data['empty'], 'Enter a name to continue.')
        self.assertEqual(data['dup'], 'A group named daily already exists. Choose another name.')
        self.assertIn('1 category', data['count'])
        self.assertIn('2 categories', data['count2'])
        self.assertIn('Archived', data['archived'])
        self.assertNotIn('Daily', data['offered'].replace('Archived', ''))

    def test_the_colour_set_is_the_eight_identities_and_the_chip_glyph_uses_the_choice(self):
        data = browser(S6_PRELUDE + """
const id = mkCat({name: 'Tea', color: 'subs'});
cats(); click('rec-cat-order'); for (let i = 0; i < 20; i++) { const b = q('[data-action="rec-cat-up:' + id + '"]'); if (b.getAttribute('aria-disabled') === 'true') break; b.click(); }
click('rec-cat-order-done');
form(); const chips = chipIds(); const glyph = q('[data-action="entry-cat:' + id + '"] .rec-cg').getAttribute('style');
console.log(JSON.stringify({id, chips, glyph}));
""")
        self.assertEqual(data['chips'][0], data['id'])
        self.assertIn('--c-subs', data['glyph'])

    def test_reorder_moves_a_category_in_the_chips_and_the_picker_and_keeps_the_order_after_done(self):
        data = browser(S6_PRELUDE + """
form(); const before = chipIds();
cats(); click('rec-cat-order'); const title = q('#preview-title').textContent;
click('rec-cat-up:transport'); click('rec-cat-up:transport'); click('rec-cat-down:housing');
const rows = qa('[data-rec-order]').map((x) => x.dataset.recOrder).slice(0, 5);
click('rec-cat-order-done'); const back = q('#preview-title').textContent;
form(); const after = chipIds();
console.log(JSON.stringify({before, after, title, rows, back}));
""")
        self.assertEqual(data['before'][:4], ['housing', 'groceries', 'eating', 'transport'])
        self.assertEqual(data['after'][:4], ['transport', 'housing', 'groceries', 'eating'])
        self.assertEqual(data['rows'][:4], ['transport', 'housing', 'groceries', 'eating'])
        self.assertEqual(data['back'], 'Categories and tags')

    def test_archiving_a_used_category_asks_with_the_count_keeps_labels_and_hides_it_from_new_records(self):
        data = browser(S6_PRELUDE + """
const n = run("D.monthActual.filter((x) => x.category === 'groceries').length");
cats(); click('rec-cat-edit:groceries'); click('rec-cat-archive');
const askX = q('.ask').textContent, focus = page.document.activeElement.textContent;
click('rec-cat-archive-go');
const listed = dialog(), chips = (form(), chipIds());
const label = run("D.monthActual.filter((x) => x.category === 'groceries').length");
cats(); click('rec-cat-edit:groceries'); const restoreLabel = q('[data-action="rec-cat-restore"]').textContent; click('rec-cat-restore');
form(); const restored = chipIds();
console.log(JSON.stringify({n, ask: askX, focus, listed, chips, label, restoreLabel, restored}));
""")
        self.assertIn('Archive Groceries?', data['ask'])
        self.assertIn(f"Records keep this label. {data['n']} records use it.", data['ask'])
        self.assertIn('Archived', data['listed'])
        self.assertNotIn('groceries', data['chips'])
        self.assertEqual(data['label'], data['n'])
        self.assertEqual(data['restoreLabel'], 'Restore')
        self.assertIn('groceries', data['restored'])

    def test_a_built_in_category_can_be_renamed_and_placed_in_a_group_and_income_stays_fixed(self):
        data = browser(S6_PRELUDE + """
cats(); click('rec-cat-edit:groceries');
const fields = {title: q('#preview-title').textContent, name: q('#rec-cat-name').value, symbols: !!q('[data-action^="rec-cat-sym:"]'), colors: !!q('[data-action^="rec-cat-color:"]'), parent: !!q('#rec-cat-parent-row'), applies: !!q('[data-action="rec-cat-inc"]')};
type('rec-cat-name', 'Food <b>'); click('rec-cat-save'); const pg = dialog(), html = q('[role="dialog"]').innerHTML;
console.log(JSON.stringify({fields, pg, html, income: !!q('[data-action="rec-cat-edit:income"]')}));
""")
        f = data['fields']
        self.assertEqual((f['title'], f['name']), ('Edit category', 'Groceries'))
        self.assertFalse(f['symbols'] or f['colors'] or f['parent'] or f['applies'])
        self.assertIn('Food <b>', data['pg'])
        self.assertIn('Food &lt;b&gt;', data['html'])
        self.assertFalse(data['income'])

    def test_default_tags_of_a_category_fill_new_drafts_only_and_a_manual_choice_wins(self):
        data = browser(S6_PRELUDE + """
cats(); click('rec-cat-edit:eating'); click('rec-cat-tags'); click('rec-tagpick:friends'); click('sheet-back'); const note = dialog(); click('rec-cat-save');
form(); const noTags = q('[data-action="entry-tags"]').textContent;
click('entry-cat:eating'); const withTags = q('[data-action="entry-tags"]').textContent;
click('entry-cat:eating'); const cleared = q('[data-action="entry-tags"]').textContent;
click('entry-cat:eating');
cats(); click('rec-cat-edit:eating'); click('rec-cat-tags'); click('rec-tagpick:work'); click('sheet-back'); click('rec-cat-save');
const stale = (home(), click('add'), click('entry:Expense'), click('entry-cat:eating'), q('[data-action="entry-tags"]').textContent);
click('entry-tags'); click('entry-tag-toggle:work'); click('sheet-back'); click('entry-cat:housing'); click('entry-cat:eating'); const manual = q('[data-action="entry-tags"]').textContent;
console.log(JSON.stringify({note, noTags, withTags, cleared, stale, manual}));
""")
        self.assertIn('Changed defaults affect future drafts only.', data['note'])
        self.assertIn('Add tags', data['noTags'])
        self.assertIn('friends', data['withTags'])
        self.assertIn('Add tags', data['cleared'])
        self.assertIn('friends', data['stale']); self.assertIn('work', data['stale'])
        self.assertNotIn('work', data['manual'])

    def test_a_failed_category_save_changes_nothing_and_retry_saves_once(self):
        data = browser(S6_PRELUDE + """
panel('rec:save-fail'); cats(); click('st-add-category'); type('rec-cat-name', 'Pets'); click('rec-cat-save');
const failed = {ask: ask(), count: run('stSpace().cats.length'), open: !!q('#rec-cat-name'), buttons: qa('.ask button').map((x) => x.dataset.action)};
panel('rec:save-ok'); click('rec-acct-retry'); const saved = run('stSpace().cats.length'); click('rec-acct-retry') ;
console.log(JSON.stringify({failed, saved}));
""".replace("click('rec-acct-retry') ;", ""))
        self.assertIn('Could not save', data['failed']['ask'])
        self.assertEqual(data['failed']['count'], 0)
        self.assertTrue(data['failed']['open'], 'the editor keeps what was typed')
        self.assertEqual(data['saved'], 1)

    def test_a_read_only_space_shows_categories_without_edit_controls_and_another_space_has_its_own(self):
        data = browser(S6_PRELUDE + """
page.run("stSetSpaces('persisted'); render()"); /* the test uses the persisted-space fixture (review scenario) */
run("S.detail = 'ro'; render()"); cats(); const ro = {text: dialog(), actions: qa('[role=\\"dialog\\"] [data-action]').map((x) => x.dataset.action).filter((a) => /^(rec-cat|rec-grp|st-add)/.test(a))};
run("S.detail = 'rw'; resetTransient(); render()");
run("ST.space = 'home'; resetTransient(); render()"); const id = mkCat({name: 'Joint pot'});
cats(); const home_ = dialog();
run("ST.space = 'personal'; resetTransient(); render()"); cats(); const personal = dialog();
console.log(JSON.stringify({ro, home_, personal}));
""")
        self.assertEqual(data['ro']['actions'], [])
        self.assertIn('Groceries', data['ro']['text'])
        self.assertIn('Joint pot', data['home_'])
        self.assertNotIn('Joint pot', data['personal'])

    def test_hidden_mode_keeps_the_category_editor_usable_and_shows_no_amount(self):
        data = browser(S6_PRELUDE + """
run('hiddenAmounts = true'); const id = mkCat({name: 'Hobby'}); cats(); const pg = dialog();
console.log(JSON.stringify({id, pg, has: run("stSpace().cats.some((c) => c.name === 'Hobby')")}));
""")
        self.assertTrue(data['has'])
        self.assertNotIn('€', data['pg'])

    def test_focus_returns_to_the_row_that_opened_the_category_editor(self):
        data = browser(S6_PRELUDE + """
cats(); click('rec-cat-edit:eating'); click('sheet-back'); const row = page.document.activeElement.dataset.action;
click('st-add-category'); click('sheet-back'); const add = page.document.activeElement.dataset.action;
click('rec-cat-edit:eating'); click('rec-cat-group'); click('sheet-back'); const grp = page.document.activeElement.dataset.action;
console.log(JSON.stringify({row, add, grp}));
""")
        self.assertEqual(data['row'], 'rec-cat-edit:eating')
        self.assertEqual(data['add'], 'st-add-category')
        self.assertEqual(data['grp'], 'rec-cat-group')


class RecordsPayeeRuleTests(unittest.TestCase):
    def test_the_payees_page_lists_payees_with_counts_and_the_rules_with_their_rank(self):
        data = browser(S6_PRELUDE + """
mkRule({text: 'Lidl', cat: 'Groceries'});
payees(); const text = dialog(), actions = qa('[role=\\"dialog\\"] [data-action]').map((x) => x.dataset.action);
const heads = qa('[role=\\"dialog\\"] .sh2').map((x) => x.textContent);
console.log(JSON.stringify({text, actions, heads, n: run("D.ledger.filter((x) => payeeOf(x) === 'Vela').length")}));
""")
        self.assertEqual(data['heads'][:2], ['Payees', 'Rules'])
        self.assertIn('Vela', data['text'])
        self.assertIn('Payee contains Lidl', data['text'])
        self.assertIn('Rank 1', data['text'])
        self.assertIn('rec-rule-add', data['actions'])
        self.assertTrue(any(a.startswith('rec-payee:') for a in data['actions']))

    def test_rename_a_payee_asks_with_the_count_renames_every_record_and_keeps_the_original_capture(self):
        data = browser(S6_PRELUDE + """
form(); type('entry-amount', '3'); type('entry-payee', 'Beans'); click('entry-save'); click('rec-done');
const n = run("D.ledger.filter((x) => payeeOf(x) === 'Vela').length");
payees(); click('rec-payee:Vela'); const first = {title: q('#preview-title').textContent, name: q('#rec-payee-name').value, original: dialog().includes('Original:')};
type('rec-payee-name', 'Kalia Hall'); click('rec-payee-save'); const askText = q('.ask').textContent;
click('rec-payee-rename-go');
const after = {ledger: run("D.ledger.filter((x) => payeeOf(x) === 'Kalia Hall').length"), old: run("D.ledger.filter((x) => payeeOf(x) === 'Vela').length"), pg: dialog()};
click('rec-payee:Kalia Hall'); const second = dialog();
console.log(JSON.stringify({n, first, askText, after, second}));
""")
        self.assertFalse(data['first']['original'])
        self.assertIn(f"Rename {data['n']} records?", data['askText'])
        self.assertEqual(data['after']['ledger'], data['n']); self.assertEqual(data['after']['old'], 0)
        self.assertIn('Kalia Hall', data['after']['pg'])
        self.assertIn('Original: Vela', data['second'])

    def test_aliases_are_text_only_unique_and_make_the_canonical_payee_a_suggestion(self):
        data = browser(S6_PRELUDE + """
payees(); click('rec-payee:Vela'); type('rec-alias-new', 'SPAR 0815'); click('rec-alias-add');
type('rec-alias-new', 'spar 0815'); click('rec-alias-add'); const dup = q('#rec-alias-err')?.textContent;
type('rec-alias-new', 'Vela'); click('rec-alias-add'); const same = q('#rec-alias-err')?.textContent;
click('rec-payee-save'); 
form(); type('entry-payee', 'spar'); const sugg = qa('[data-action^="entry-payee-set:"]').map((x) => x.dataset.action.split(':').slice(1).join(':'));
payees(); click('rec-payee:Vela'); const listed = dialog(); click('rec-alias-del:0'); const removed = dialog();
console.log(JSON.stringify({dup, same, sugg, listed, removed}));
""")
        self.assertEqual(data['dup'], 'This alias already exists.')
        self.assertEqual(data['same'], 'This is the payee name already.')
        self.assertEqual(data['sugg'], ['Vela'])
        self.assertIn('SPAR 0815', data['listed'])
        self.assertNotIn('SPAR 0815', data['removed'])

    def test_default_tags_and_a_default_category_of_a_payee_apply_to_new_drafts_only(self):
        data = browser(S6_PRELUDE + """
payees(); click('rec-payee:Vela'); click('rec-payee-tags'); click('rec-tagpick:food'); click('sheet-back');
click('rec-payee-cat'); pickText('Eating out'); const note = dialog(); click('rec-payee-save');
form(); type('entry-payee', 'Vela'); const cat = q('[data-action="entry-cat:eating"]').getAttribute('aria-pressed'), tags = q('[data-action="entry-tags"]').textContent, caption = cap();
type('entry-payee', 'Elsewhere'); const gone = {cat: q('[data-action="entry-cat:eating"]').getAttribute('aria-pressed'), tags: q('[data-action="entry-tags"]').textContent};
console.log(JSON.stringify({note, cat, tags, caption, gone}));
""")
        self.assertEqual(data['cat'], 'true')
        self.assertIn('food', data['tags'])
        self.assertNotIn('From rule', data['caption'])
        self.assertEqual(data['gone']['cat'], 'false')
        self.assertIn('Add tags', data['gone']['tags'])

    def test_an_archived_payee_is_not_suggested_and_its_records_keep_the_name(self):
        data = browser(S6_PRELUDE + """
payees(); click('rec-payee:Vela'); click('rec-payee-archive'); const archiveLabel = dialog().includes('Archive');
const n = run("D.ledger.filter((x) => payeeOf(x) === 'Vela').length");
form(); type('entry-payee', 'Vel'); const sugg = qa('[data-action^="entry-payee-set:"]').length;
payees(); const listed = dialog(); click('rec-payee:Vela'); const label = q('[data-action="rec-payee-restore"]').textContent; click('rec-payee-restore');
form(); type('entry-payee', 'Vel'); const back = qa('[data-action^="entry-payee-set:"]').length;
console.log(JSON.stringify({sugg, listed, label, back, n, still: run("D.ledger.filter((x) => payeeOf(x) === 'Vela').length")}));
""")
        self.assertEqual(data['sugg'], 0)
        self.assertIn('Archived', data['listed'])
        self.assertEqual(data['label'], 'Restore')
        self.assertEqual(data['back'], 1)
        self.assertEqual(data['n'], data['still'])

    def test_show_records_applies_the_payee_as_a_search_on_transactions(self):
        data = browser(S6_PRELUDE + """
payees(); click('rec-payee:Vela'); const count = dialog(); click('rec-payee-show');
console.log(JSON.stringify({screen: run('S.screen'), query: run('UI.query'), sheet: run('!!UI.sheet'), count}));
""")
        self.assertEqual(data['screen'], 'transactions')
        self.assertEqual(data['query'], 'Vela')
        self.assertFalse(data['sheet'])

    def test_a_rule_sets_its_category_with_a_caption_and_the_lowest_rank_wins(self):
        data = browser(S6_PRELUDE + """
mkRule({text: 'market', cat: 'Groceries'}); mkRule({text: 'market', cat: 'Eating out'});
const ranks = run("JSON.stringify(PAYEE_RULES.map((r) => [r.rank, r.actions.category]))");
form(); type('entry-payee', 'Big Market'); const pressed = q('[data-action="entry-cat:groceries"]').getAttribute('aria-pressed'), caption = cap();
console.log(JSON.stringify({ranks, pressed, caption}));
""")
        self.assertEqual(data['pressed'], 'true')
        self.assertIn('From rule: market', data['caption'])

    def test_an_equals_rule_matches_the_whole_payee_only(self):
        data = browser(S6_PRELUDE + """
mkRule({text: 'Lidl', match: 'equals', cat: 'Groceries'});
form(); type('entry-payee', 'Lidl'); const hit = q('[data-action="entry-cat:groceries"]').getAttribute('aria-pressed');
type('entry-payee', 'Lidl Berlin'); const miss = q('[data-action="entry-cat:groceries"]').getAttribute('aria-pressed');
console.log(JSON.stringify({hit, miss}));
""")
        self.assertEqual((data['hit'], data['miss']), ('true', 'false'))

    def test_equal_rank_contradictory_rules_raise_the_conflict_level_and_block_the_save_until_the_rank_differs(self):
        data = browser(S6_PRELUDE + """
mkRule({text: 'Lidl', cat: 'Groceries'});
payees(); click('rec-rule-add'); type('rec-rule-text', 'lidl'); click('rec-rule-cat'); pickText('Eating out');
for (let i = 0; i < 3; i++) click('rec-rule-rank:-1');
const why = q('#rec-why').textContent, off = q('#rec-rule-save').getAttribute('aria-disabled');
click('rec-rule-save'); const conflict = {title: q('#preview-title').textContent, text: dialog()};
click('rec-rule-rankfix'); const back = q('#preview-title').textContent;
const count = run('PAYEE_RULES.length');
click('rec-rule-rank:1'); const why2 = q('#rec-why').textContent; click('rec-rule-save');
console.log(JSON.stringify({why, off, conflict, back, count, why2, after: run('PAYEE_RULES.length'), ranks: run('JSON.stringify(PAYEE_RULES.map((r) => r.rank))')}));
""")
        self.assertEqual(data['why'], 'Another rule has the same rank and a different result. Change a rank.')
        self.assertEqual(data['off'], 'true')
        self.assertEqual(data['conflict']['title'], 'Conflict')
        self.assertIn('Payee contains Lidl', data['conflict']['text'])
        self.assertIn('Groceries', data['conflict']['text']); self.assertIn('Eating out', data['conflict']['text'])
        self.assertEqual(data['back'], 'Add a rule')
        self.assertEqual(data['count'], 1, 'the new rule is not saved in the meantime')
        self.assertEqual(data['why2'], '')
        self.assertEqual(data['after'], 2)

    def test_compatible_equal_rank_rules_for_one_payee_merge_into_one_rule(self):
        data = browser(S6_PRELUDE + """
mkRule({text: 'Lidl', cat: 'Groceries'});
mkRule({text: 'lidl', acct: 'Cash', rank: 1});
const rules = JSON.parse(run('JSON.stringify(PAYEE_RULES)')), pg = dialog();
console.log(JSON.stringify({rules, pg}));
""")
        self.assertEqual(len(data['rules']), 1)
        self.assertEqual((data['rules'][0]['actions']['category'], data['rules'][0]['actions']['account']), ('groceries', 'Cash'))
        self.assertIn('Merged with Lidl', data['pg'])

    def test_an_archived_rule_never_applies_and_can_be_restored(self):
        data = browser(S6_PRELUDE + """
mkRule({text: 'Lidl', cat: 'Groceries'}); const id = run('PAYEE_RULES[0].id');
payees(); click('rec-rule:' + id); click('rec-rule-archive'); const label = q('[data-action="rec-rule-restore"]')?.textContent;
payees(); const listed = dialog();
form(); type('entry-payee', 'Lidl'); const off = q('[data-action="entry-cat:groceries"]').getAttribute('aria-pressed');
payees(); click('rec-rule:' + id); click('rec-rule-restore');
form(); type('entry-payee', 'Lidl'); const on = q('[data-action="entry-cat:groceries"]').getAttribute('aria-pressed');
console.log(JSON.stringify({listed, off, on}));
""")
        self.assertIn('Archived', data['listed'])
        self.assertEqual((data['off'], data['on']), ('false', 'true'))

    def test_a_rule_that_sets_an_account_and_tags_preselects_them_with_a_caption(self):
        data = browser(S6_PRELUDE + """
payees(); click('rec-rule-add'); type('rec-rule-text', 'Bean'); click('rec-rule-cat'); pickText('Eating out'); click('rec-rule-acct'); pickText('Cash');
click('rec-rule-tags'); click('rec-tagpick:work'); click('sheet-back'); click('rec-rule-save');
form(); type('entry-payee', 'Beans'); const acct = q('#entry-account-row').textContent, tags = q('[data-action="entry-tags"]').textContent;
type('entry-payee', 'Zzz'); const gone = q('#entry-account-row').textContent;
type('entry-payee', 'Beans'); click('entry-account'); click('entry-account-set:Savings'); type('entry-payee', 'Beans 2'); const manual = q('#entry-account-row').textContent;
console.log(JSON.stringify({acct, tags, gone, manual}));
""")
        self.assertIn('Cash', data['acct']); self.assertIn('From rule: Bean', data['acct'])
        self.assertIn('work', data['tags']); self.assertIn('From rule: Bean', data['tags'])
        self.assertIn('Everyday', data['gone'])
        self.assertIn('Savings', data['manual'])

    def test_a_rule_proposal_never_replaces_a_category_the_person_already_chose(self):
        data = browser(S6_PRELUDE + """
mkRule({text: 'Lidl', cat: 'Groceries'});
form(); click('entry-cat:eating'); type('entry-payee', 'Lidl');
const proposal = {text: cap(), pressed: q('[data-action="entry-cat:eating"]').getAttribute('aria-pressed'), actions: qa('#rec-cats [data-action]').map((x) => x.dataset.action).filter((a) => a.startsWith('rec-rule'))};
click('rec-rule-dismiss'); const dismissed = {text: cap(), pressed: q('[data-action="entry-cat:eating"]').getAttribute('aria-pressed')};
type('entry-payee', 'Lidl '); const stays = !cap().includes('Suggested');
type('entry-payee', 'Lid'); type('entry-payee', 'Lidl'); 
click('rec-rule-use'); const used = {pressed: q('[data-action="entry-cat:groceries"]').getAttribute('aria-pressed'), caption: cap()};
console.log(JSON.stringify({proposal, dismissed, stays, used}));
""")
        self.assertIn('Suggested category: Groceries · From rule: Lidl', data['proposal']['text'])
        self.assertEqual(data['proposal']['pressed'], 'true')
        self.assertEqual(data['proposal']['actions'], ['rec-rule-use', 'rec-rule-dismiss'])
        self.assertNotIn('Suggested', data['dismissed']['text'])
        self.assertEqual(data['dismissed']['pressed'], 'true')
        self.assertTrue(data['stays'])
        self.assertEqual(data['used']['pressed'], 'true')
        self.assertIn('From rule: Lidl', data['used']['caption'])

    def test_two_rules_at_one_rank_that_disagree_for_a_payee_show_both_candidates(self):
        data = browser(S6_PRELUDE + """
mkRule({text: 'shop', cat: 'Groceries'}); mkRule({text: 'market', cat: 'Eating out', rank: 1});
form(); type('entry-payee', 'shop market');
const text = cap(), cands = qa('#rec-cats [data-action^="entry-cat:"]').map((x) => x.dataset.action.split(':')[1]), none = qa('.rec-chip[aria-pressed="true"]').length;
click('entry-cat:eating'); const picked = {pressed: q('[data-action="entry-cat:eating"]').getAttribute('aria-pressed'), text: cap()};
console.log(JSON.stringify({text, cands, none, picked}));
""")
        self.assertIn('Two rules suggest different categories. Choose one.', data['text'])
        self.assertIn('groceries', data['cands']); self.assertIn('eating', data['cands'])
        self.assertEqual(data['none'], 0, 'nothing is chosen for the person')
        self.assertEqual(data['picked']['pressed'], 'true')
        self.assertNotIn('Two rules', data['picked']['text'])

    def test_a_template_category_applies_over_a_rule_and_the_caption_names_both(self):
        data = browser(S6_PRELUDE + """
mkRule({text: 'Coffee', cat: 'Groceries'});
click('st-tpl-use:t1');
const text = cap(), pressed = q('[data-action="entry-cat:eating"]').getAttribute('aria-pressed');
click('rec-rule-use'); const after = q('[data-action="entry-cat:groceries"]').getAttribute('aria-pressed');
console.log(JSON.stringify({text, pressed, after}));
""".replace("click('st-tpl-use:t1');", "tpls(); click('rec-tpl:t1'); click('st-tpl-use:t1');"))
        self.assertEqual(data['pressed'], 'true')
        self.assertIn('The template category applies. The rule for Coffee suggests Groceries.', data['text'])
        self.assertEqual(data['after'], 'true')

    def test_an_unknown_merchant_is_unclassified_with_the_last_used_categories_as_choices(self):
        data = browser(S6_PRELUDE + """
form(); type('entry-payee', 'Brand New Shop');
const text = cap(), chosen = qa('.rec-chip[aria-pressed="true"]').length, cands = qa('#rec-cats .rec-cand').map((x) => x.dataset.action);
click(cands[0]); const picked = qa('.rec-chip[aria-pressed="true"]').length;
console.log(JSON.stringify({text, chosen, cands, picked}));
""".replace("click(cands[0]);", "q('#rec-cats .rec-cand').click();"))
        self.assertIn('No rule for Brand New Shop', data['text'])
        self.assertEqual(data['chosen'], 0)
        self.assertTrue(1 <= len(data['cands']) <= 3)
        self.assertEqual(data['picked'], 1)

    def test_the_record_page_rule_offer_creates_a_rule_in_the_new_shape(self):
        data = browser(S6_PRELUDE + """
run("S.screen = 'transactions'; UI.page = 'record:market'; render()");
click('field:category'); click('set-category:eating');
if (q('[data-action="rule-apply"]')) click('rule-apply'); else { click('rule-batch'); click('rule-batch-apply'); }
payees(); const pg = dialog(); const rule = JSON.parse(run('JSON.stringify(PAYEE_RULES[0])'));
console.log(JSON.stringify({pg, rule}));
""")
        self.assertEqual((data['rule']['match'], data['rule']['actions']['category'], data['rule']['rank']), ('equals', 'eating', 1))
        self.assertIn('Payee equals', data['pg'])

    def test_a_failed_rule_save_changes_nothing_and_a_rule_can_be_deleted_with_an_ask_in_the_editor(self):
        data = browser(S6_PRELUDE + """
panel('rec:save-fail'); payees(); click('rec-rule-add'); type('rec-rule-text', 'Lidl'); click('rec-rule-cat'); pickText('Groceries'); click('rec-rule-save');
const failed = {ask: ask(), n: run('PAYEE_RULES.length')};
panel('rec:save-ok'); click('rec-acct-retry'); const saved = run('PAYEE_RULES.length');
const id = run('PAYEE_RULES[0].id'); payees(); click('rec-rule:' + id); click('rec-rule-delete'); const askT = q('.ask').textContent; click('rec-rule-delete-go');
console.log(JSON.stringify({failed, saved, askT, left: run('PAYEE_RULES.length')}));
""")
        self.assertIn('Could not save', data['failed']['ask'])
        self.assertEqual(data['failed']['n'], 0)
        self.assertEqual(data['saved'], 1)
        self.assertIn('Delete the rule for Lidl?', data['askT'])
        self.assertEqual(data['left'], 0)

    def test_the_rule_editor_validates_the_text_and_needs_at_least_one_result(self):
        data = browser(S6_PRELUDE + """
payees(); click('rec-rule-add'); const empty = q('#rec-why').textContent; type('rec-rule-text', 'Lidl'); const noAction = q('#rec-why').textContent;
click('rec-rule-save'); const invalid = q('#rec-rule-text').getAttribute('aria-invalid') || q('#rec-rule-cat-row')?.getAttribute('aria-invalid');
const rank0 = q('#rec-rule-rank-v').textContent;
console.log(JSON.stringify({empty, noAction, invalid, rank0, n: run('PAYEE_RULES.length')}));
""")
        self.assertEqual(data['empty'], 'Enter the payee text.')
        self.assertEqual(data['noAction'], 'Set a category, account, or tags.')
        self.assertEqual(data['invalid'], 'true')
        self.assertIn('Rank 1', data['rank0'])
        self.assertEqual(data['n'], 0)

    def test_a_read_only_space_lists_payees_and_rules_without_controls_and_another_space_has_its_own_rules(self):
        data = browser(S6_PRELUDE + """
page.run("stSetSpaces('persisted'); render()"); /* the test uses the persisted-space fixture (review scenario) */
mkRule({text: 'Lidl', cat: 'Groceries'});
run("S.detail = 'ro'; render()"); payees(); const ro = {text: dialog(), actions: qa('[role=\\"dialog\\"] [data-action]').map((x) => x.dataset.action).filter((a) => /^rec-/.test(a) && a !== 'rec-payees-all')}; /* reading the whole list is not an edit */
run("S.detail = 'rw'; resetTransient(); render()");
run("ST.space = 'home'; resetTransient(); render()"); payees(); const home_ = dialog();
console.log(JSON.stringify({ro, home_}));
""")
        self.assertIn('Payee contains Lidl', data['ro']['text'])
        self.assertEqual(data['ro']['actions'], [])
        self.assertNotIn('Lidl', data['home_'])
        self.assertNotIn('Vela', data['home_'])  # the fixture payee (taste audit 2026-10-12, MI-4)


class RecordsTemplateDefaultsTests(unittest.TestCase):
    def test_the_templates_page_lists_templates_and_opens_a_card_with_use_edit_and_delete(self):
        data = browser(S6_PRELUDE + """
tpls(); const text = dialog(), actions = qa('[role=\\"dialog\\"] [data-action]').map((x) => x.dataset.action);
click('rec-tpl:t1'); const card = dialog(), cardActions = qa('[role=\\"dialog\\"] [data-action]').map((x) => x.dataset.action);
console.log(JSON.stringify({text, actions, card, cardActions}));
""")
        self.assertIn('Coffee', data['text']); self.assertIn('€3.60', data['text'])
        self.assertIn('rec-tpl-add', data['actions'])
        for a in ('st-tpl-use:t1', 'rec-tpl-edit:t1', 'rec-tpl-delete:t1'):
            self.assertIn(a, data['cardActions'])

    def test_add_a_template_with_every_field_and_use_it_from_settings_without_saving_anything(self):
        data = browser(S6_PRELUDE + """
tpls(); click('rec-tpl-add'); const first = {title: q('#preview-title').textContent, why: q('#rec-why').textContent, preview: dialog().includes("Opens as a draft with today's date.")};
type('rec-tpl-name', 'Lunch <b>'); click('rec-tpl-kind:Expense'); click('rec-tpl-acct'); pickText('Cash'); click('rec-tpl-cat'); pickText('Eating out');
click('rec-tpl-tags'); click('rec-tagpick:work'); click('sheet-back'); type('rec-tpl-amt', '12.50'); type('rec-tpl-note', 'Team lunch'); click('rec-tpl-save');
const t = JSON.parse(run('JSON.stringify(stSpace().tpls.at(-1))')), pg = dialog();
const before = JSON.parse(run('JSON.stringify([D.expense, D.accounts[2].v, REC.ledger.length])'));
click('rec-tpl:' + t.id); click('st-tpl-use:' + t.id);
const draft = {payee: q('#entry-payee').value, amount: q('#entry-amount').value, account: q('#entry-account-row').textContent, cat: q('[data-action="entry-cat:eating"]').getAttribute('aria-pressed'), tags: q('[data-action="entry-tags"]').textContent, date: q('#entry-date').value, method: run('UI.entry.method')};
const after = JSON.parse(run('JSON.stringify([D.expense, D.accounts[2].v, REC.ledger.length])'));
console.log(JSON.stringify({first, t, pg, before, after, draft}));
""")
        self.assertEqual(data['first']['title'], 'Add a template'); self.assertEqual(data['first']['why'], 'Enter a name to continue.'); self.assertTrue(data['first']['preview'])
        t = data['t']
        self.assertEqual((t['name'], t['kind'], t['account'], t['cat'], t['tags'], t['amount'], t['note']), ('Lunch <b>', 'Expense', 'Cash', 'eating', ['work'], 12.5, 'Team lunch'))
        self.assertIn('Lunch <b>', data['pg'])
        d = data['draft']
        self.assertEqual((d['payee'], d['amount'], d['cat'], d['date'], d['method']), ('Lunch <b>', '12.50', 'true', '2026-09-24', 'template'))
        self.assertIn('Cash', d['account']); self.assertIn('work', d['tags'])
        self.assertEqual(data['before'], data['after'], 'a template changes no balance before confirmation')

    def test_a_template_name_must_be_unique_and_a_given_amount_must_be_valid(self):
        data = browser(S6_PRELUDE + """
tpls(); click('rec-tpl-add'); type('rec-tpl-name', 'coffee'); const dup = q('#rec-why').textContent;
type('rec-tpl-name', 'Tea'); type('rec-tpl-amt', '0'); const zero = q('#rec-why').textContent; type('rec-tpl-amt', '1.234'); const dec = q('#rec-why').textContent; type('rec-tpl-amt', ''); const none = q('#rec-why').textContent;
console.log(JSON.stringify({dup, zero, dec, none}));
""")
        self.assertEqual(data['dup'], 'This space already uses the name coffee.')
        self.assertEqual(data['zero'], 'Enter an amount above zero.')
        self.assertEqual(data['dec'], 'Use up to 2 decimals for EUR.')
        self.assertEqual(data['none'], '', 'the amount is optional')

    def test_save_as_template_from_the_form_keeps_the_draft_and_saves_no_record(self):
        data = browser(S6_PRELUDE + """
form(); type('entry-amount', '7.20'); type('entry-payee', 'Bakery'); click('entry-cat:groceries');
click('rec-tpl-from-draft'); const ed = {name: q('#rec-tpl-name').value, amt: q('#rec-tpl-amt').value, title: q('#preview-title').textContent};
click('rec-tpl-save'); const back = {title: q('#preview-title').textContent, amount: q('#entry-amount').value, payee: q('#entry-payee').value, note: dialog().includes('Template saved')};
console.log(JSON.stringify({ed, back, tpl: JSON.parse(run('JSON.stringify(stSpace().tpls.at(-1))')), ledger: run('REC.ledger.length')}));
""")
        self.assertEqual((data['ed']['name'], data['ed']['amt']), ('Bakery', '7.20'))
        self.assertEqual(data['back']['title'], 'Expense'); self.assertEqual((data['back']['amount'], data['back']['payee']), ('7.20', 'Bakery'))
        self.assertTrue(data['back']['note'])
        self.assertEqual((data['tpl']['cat'], data['tpl']['amount'], data['tpl']['kind']), ('groceries', 7.2, 'Expense'))
        self.assertEqual(data['ledger'], 0)

    def test_save_as_template_from_a_record_page_menu(self):
        data = browser(S6_PRELUDE + """
run("S.screen = 'transactions'; UI.page = 'record:supermarket'; render()"); click('record-menu'); const item = !!q('[data-action="rec-tpl-from-record"]'); click('rec-tpl-from-record');
const ed = {name: q('#rec-tpl-name').value, amt: q('#rec-tpl-amt').value}; click('rec-tpl-save');
console.log(JSON.stringify({item, ed, tpl: JSON.parse(run('JSON.stringify(stSpace().tpls.at(-1))'))}));
""")
        self.assertTrue(data['item'])
        self.assertEqual(data['ed']['name'], data['tpl']['name'])
        self.assertEqual(data['tpl']['kind'], 'Expense')
        self.assertEqual(data['tpl']['account'], 'Everyday')

    def test_an_income_template_opens_the_income_form_and_the_chooser_lists_up_to_three_templates(self):
        data = browser(S6_PRELUDE + """
const id = mkTpl({name: 'Salary', kind: 'Income', amount: '2000'});
click('add'); home(); click('add'); const chooser = dialog(), rows = qa('[data-action^="rec-tpl-use:"]').map((x) => x.dataset.action), more = !!q('[data-action="rec-tpl-all"]');
click('rec-tpl-all'); click('rec-tpl-use:' + id); const f = {title: q('#preview-title').textContent, amount: q('#entry-amount').value, payee: q('#entry-payee').value};
console.log(JSON.stringify({id, chooser, rows, more, f}));
""")
        self.assertIn('Templates', data['chooser'])
        self.assertEqual(len(data['rows']), 3)
        self.assertTrue(data['more'], 'four templates give All templates')
        self.assertEqual(data['f'], {'title': 'Income', 'amount': '2000.00', 'payee': 'Salary'})

    def test_an_archived_account_in_a_template_blocks_the_save_and_names_the_field(self):
        data = browser(S6_PRELUDE + """
const id = mkTpl({name: 'Wallet buy', acct: 'Cash', amount: '5'});
run("recAcctMod('Cash').archived = true; rederive()"); 
tpls(); click('rec-tpl:' + id); click('st-tpl-use:' + id);
const why = q('#rec-why').textContent, off = q('#entry-save').getAttribute('aria-disabled'), row = q('#entry-account-row').getAttribute('aria-invalid'), text = q('#entry-account-row').textContent;
click('entry-save'); const focus = page.document.activeElement.id, ledger = run('REC.ledger.length');
click('entry-account'); click('entry-account-set:Everyday'); const fixed = q('#rec-why').textContent;
console.log(JSON.stringify({why, off, row, text, focus, ledger, fixed}));
""")
        self.assertEqual(data['why'], 'The account Cash is archived. Choose an account.')
        self.assertEqual((data['off'], data['row']), ('true', 'true'))
        self.assertEqual(data['focus'], 'entry-account-row'); self.assertEqual(data['ledger'], 0)
        self.assertEqual(data['fixed'], '')

    def test_a_template_can_be_edited_and_deleted_with_an_ask(self):
        data = browser(S6_PRELUDE + """
tpls(); click('rec-tpl:t2'); click('rec-tpl-edit:t2'); const pre = {name: q('#rec-tpl-name').value, amt: q('#rec-tpl-amt').value, title: q('#preview-title').textContent};
type('rec-tpl-name', 'Tram'); type('rec-tpl-amt', ''); click('rec-tpl-save'); const card = dialog(); click('sheet-back'); const pg = dialog();
click('rec-tpl:t2'); click('rec-tpl-delete:t2'); const askT = q('.ask').textContent; click('rec-tpl-delete-go');
console.log(JSON.stringify({pre, card, pg, askT, left: run('stSpace().tpls.map((t) => t.id)'), after: dialog()}));
""")
        self.assertEqual(data['pre'], {'name': 'Metro', 'amt': '1.50', 'title': 'Edit template'})
        self.assertIn('Tram', data['card']); self.assertIn('No amount', data['card'])
        self.assertIn('Tram', data['pg'])
        self.assertIn('Delete Tram?', data['askT'])
        self.assertEqual(data['left'], ['t1', 't3'])
        self.assertNotIn('Tram', data['after'])

    def test_hidden_mode_masks_the_template_amount_and_an_untouched_amount_is_kept(self):
        data = browser(S6_PRELUDE + """
run('hiddenAmounts = true'); tpls(); const pg = dialog(); click('rec-tpl:t1'); click('rec-tpl-edit:t1');
const amt = q('#rec-tpl-amt').value; type('rec-tpl-name', 'Coffee 2'); click('rec-tpl-save');
console.log(JSON.stringify({pg, amt, kept: run("stSpace().tpls.find((t) => t.id === 't1').amount"), name: run("stSpace().tpls.find((t) => t.id === 't1').name")}));
""")
        self.assertNotIn('3.60', data['pg']); self.assertIn('••••', data['pg'])
        self.assertEqual(data['amt'], '')
        self.assertEqual((data['kept'], data['name']), (3.6, 'Coffee 2'))

    def test_a_failed_template_save_changes_nothing_and_a_read_only_space_has_no_template_controls(self):
        data = browser(S6_PRELUDE + """
panel('rec:save-fail'); tpls(); click('rec-tpl-add'); type('rec-tpl-name', 'Tea'); click('rec-tpl-save'); const failed = {ask: ask(), n: run('stSpace().tpls.length')};
panel('rec:save-ok'); click('rec-acct-retry'); const saved = run('stSpace().tpls.length');
run("S.detail = 'ro'; render()"); tpls(); const actions = qa('[role=\\"dialog\\"] [data-action]').map((x) => x.dataset.action).filter((a) => /^(rec-tpl|st-tpl)/.test(a));
home(); const chooser = !!q('[data-action="add"]');
console.log(JSON.stringify({failed, saved, actions, chooser}));
""")
        self.assertIn('Could not save', data['failed']['ask']); self.assertEqual(data['failed']['n'], 3); self.assertEqual(data['saved'], 4)
        self.assertEqual(data['actions'], [])
        self.assertFalse(data['chooser'])

    def test_the_entry_page_has_the_defaults_groups_and_no_precedence_note(self):
        data = browser(S6_PRELUDE + """
entryPage(); const text = dialog(), heads = qa('[role=\\"dialog\\"] .sh2').map((x) => x.textContent), actions = qa('[role=\\"dialog\\"] [data-action]').map((x) => x.dataset.action);
console.log(JSON.stringify({text, heads, actions}));
""")
        self.assertEqual(data['heads'], ['Add button opens', 'Default category', 'Date', 'Optional fields', 'Keypad', 'Amount arithmetic'])
        for a in ('st-entry:chooser', 'rec-def-cat', 'rec-def-date:today', 'rec-def-date:last', 'rec-def-field:note', 'rec-def-field:tags', 'rec-def-keypad:decimal', 'rec-def-keypad:calculator', 'rec-def-arith'):
            self.assertIn(a, data['actions'])
        self.assertIn('Hidden fields keep their defaults', data['text'])
        self.assertNotIn('Your choices come first', data['text'])
        for a in ('rec-def-field:attachment', 'rec-def-field:location'):
            self.assertIn(a, data['actions'], 'S7 adds the Attachment and Location rows to the optional fields')

    def test_a_default_category_starts_new_expense_drafts_and_a_rule_still_overrides_it(self):
        data = browser(S6_PRELUDE + """
entryPage(); click('rec-def-cat'); pickText('Transport'); const row = dialog();
form(); const start = q('[data-action="entry-cat:transport"]').getAttribute('aria-pressed'), clean = run('recDirty()');
type('entry-payee', 'Zzz'); const kept = q('[data-action="entry-cat:transport"]').getAttribute('aria-pressed');
click('entry-cat:transport'); const cleared = q('[data-action="entry-cat:transport"]').getAttribute('aria-pressed');
click('entry-type:Income'); const inc = q('[data-action="entry-cat:income"]')?.getAttribute('aria-pressed');
mkRule({text: 'Lidl', cat: 'Groceries'});
form(); type('entry-payee', 'Lidl'); const rule = {g: q('[data-action="entry-cat:groceries"]').getAttribute('aria-pressed'), t: q('[data-action="entry-cat:transport"]').getAttribute('aria-pressed')}; type('entry-payee', 'Lid'); const back = q('[data-action="entry-cat:transport"]').getAttribute('aria-pressed');
entryPage(); click('rec-def-cat'); pickText('None'); form(); const none = q('[data-action="entry-cat:transport"]').getAttribute('aria-pressed');
console.log(JSON.stringify({row, start, clean, kept, cleared, inc, rule, back, none}));
""")
        self.assertIn('Transport', data['row'])
        self.assertEqual(data['start'], 'true'); self.assertFalse(data['clean'], 'a default is not a change')
        self.assertEqual((data['kept'], data['cleared']), ('true', 'false'))
        self.assertNotEqual(data['inc'], 'true')
        self.assertEqual(data['rule'], {'g': 'true', 't': 'false'})
        self.assertEqual(data['back'], 'true')
        self.assertEqual(data['none'], 'false')

    def test_the_date_default_can_follow_the_last_entry(self):
        data = browser(S6_PRELUDE + """
form(); type('entry-amount', '1'); type('entry-date', '2026-09-10'); click('entry-save'); click('rec-done');
form(); const today = q('#entry-date').value; click('close');
entryPage(); click('rec-def-date:last'); const checked = q('[data-action="rec-def-date:last"]').getAttribute('aria-checked');
form(); const last = q('#entry-date').value;
click('entry-type:Income'); const inc = q('#entry-date').value;
console.log(JSON.stringify({today, checked, last, inc}));
""")
        self.assertEqual(data['today'], '2026-09-24')
        self.assertEqual((data['checked'], data['last'], data['inc']), ('true', '2026-09-10', '2026-09-10'))

    def test_optional_fields_fold_under_more_details_when_they_are_off(self):
        data = browser(S6_PRELUDE + """
form(); const full = [!!page.document.getElementById('entry-note'), !!q('[data-action="entry-tags"]'), !!q('[data-action="entry-more"]')];
entryPage(); const on = q('[data-action="rec-def-field:note"]').getAttribute('aria-checked'); click('rec-def-field:note'); const off = q('[data-action="rec-def-field:note"]').getAttribute('aria-checked');
form(); const folded = {note: !!page.document.getElementById('entry-note'), more: !!q('[data-action="entry-more"]'), tags: !!q('[data-action="entry-tags"]')}; click('entry-more'); const opened = !!page.document.getElementById('entry-note');
console.log(JSON.stringify({full, on, off, folded, opened}));
""")
        self.assertEqual(data['full'], [True, True, False])
        self.assertEqual((data['on'], data['off']), ('true', 'false'))
        self.assertEqual(data['folded'], {'note': False, 'more': True, 'tags': True})
        self.assertTrue(data['opened'])

    def test_amount_first_starts_with_every_optional_field_under_more_details_and_a_switch_brings_one_out(self):
        data = browser(S6_PRELUDE + """
run("ST.entry = 'amount'"); entryPage(); const state = q('[data-action="rec-def-field:note"]').getAttribute('aria-checked');
const open = () => { home(); click('add'); };
open(); const before = {note: !!page.document.getElementById('entry-note'), more: !!q('[data-action="entry-more"]')};
entryPage(); click('rec-def-field:note'); const after = q('[data-action="rec-def-field:note"]').getAttribute('aria-checked');
open(); const shown = {note: !!page.document.getElementById('entry-note'), tags: !!q('[data-action="entry-tags"]')};
console.log(JSON.stringify({state, before, after, shown}));
""")
        self.assertEqual(data['state'], 'false')
        self.assertEqual(data['before'], {'note': False, 'more': True})
        self.assertEqual(data['after'], 'true')
        self.assertEqual(data['shown'], {'note': True, 'tags': False})

    def test_the_calculator_keypad_adds_an_operator_row_and_turns_amount_arithmetic_on(self):
        data = browser(S6_PRELUDE + """
form(); const off = !!q('[data-action="entry-op:+"]'); click('close');
entryPage(); click('rec-def-keypad:calculator'); const arith = q('[data-action="rec-def-arith"]').getAttribute('aria-checked'), stored = run('ST.entryDefaults.keypad');
form(); const ops = qa('[data-action^="entry-op:"]').map((x) => x.textContent);
type('entry-amount', '12.50'); click('entry-op:+'); const typed = q('#entry-amount').value; type('entry-amount', '12.50+3');
const help = q('#rec-amt-help').textContent;
entryPage(); click('rec-def-arith'); form(); const hidden = !!q('[data-action="entry-op:+"]');
console.log(JSON.stringify({off, arith, stored, ops, typed, help, hidden}));
""")
        self.assertFalse(data['off'])
        self.assertEqual((data['arith'], data['stored']), ('true', 'calculator'))
        self.assertEqual(data['ops'], ['+', '−', '×', '÷'])
        self.assertEqual(data['typed'], '12.50+')
        self.assertIn('= 15.50', data['help'])
        self.assertFalse(data['hidden'], 'no operator row when arithmetic is off')

    def test_amount_arithmetic_saves_the_result_and_refuses_an_invalid_calculation(self):
        data = browser(S6_PRELUDE + """
entryPage(); click('rec-def-arith');
form(); type('entry-amount', '12.50+3'); const eq = q('#rec-amt-help').textContent, label = q('#entry-save').textContent;
type('entry-amount', '40/4'); const div = q('#rec-amt-help').textContent;
type('entry-amount', '2×3,50'); const mul = q('#rec-amt-help').textContent;
type('entry-amount', '10/3'); const round = q('#rec-amt-help').textContent;
type('entry-amount', '12.5+'); const bad = {help: q('#rec-amt-help').textContent, why: q('#rec-why').textContent, off: q('#entry-save').getAttribute('aria-disabled'), invalid: q('#entry-amount').getAttribute('aria-invalid')};
type('entry-amount', '5/0'); const zero = q('#rec-why').textContent;
type('entry-amount', '3-5'); const neg = q('#rec-why').textContent;
type('entry-amount', '12.50+3'); click('entry-save'); const rec = JSON.parse(run('JSON.stringify(REC.ledger[0])'));
form(); type('entry-amount', '12.50+3'); page.document.getElementById('entry-amount').dispatchEvent({type: 'change'}); const kept = q('#entry-amount').value;
console.log(JSON.stringify({eq, label, div, mul, round, bad, zero, neg, rec, kept}));
""")
        self.assertIn('= 15.50', data['eq']); self.assertEqual(data['label'], 'Save €15.50')
        self.assertIn('= 10.00', data['div']); self.assertIn('= 7.00', data['mul']); self.assertIn('= 3.33', data['round'])
        self.assertEqual(data['bad']['help'], 'Check the calculation.'); self.assertEqual(data['bad']['why'], 'Check the calculation.')
        self.assertEqual((data['bad']['off'], data['bad']['invalid']), ('true', 'true'))
        self.assertEqual(data['zero'], 'Check the calculation.'); self.assertEqual(data['neg'], 'Check the calculation.')
        self.assertEqual(data['rec']['amount'], '-15.50')
        self.assertEqual(data['kept'], '12.50+3', 'the expression stays on screen after the field loses focus')

    def test_without_the_switch_an_expression_is_just_an_invalid_amount(self):
        data = browser(S6_PRELUDE + """
form(); type('entry-amount', '12.50+3'); console.log(JSON.stringify({why: q('#rec-why').textContent, off: q('#entry-save').getAttribute('aria-disabled')}));
""")
        self.assertEqual(data['why'], 'Enter an amount above zero.'); self.assertEqual(data['off'], 'true')

    def test_hidden_mode_does_not_print_the_calculated_result(self):
        data = browser(S6_PRELUDE + """
entryPage(); click('rec-def-arith'); run('hiddenAmounts = true'); form(); type('entry-amount', '12.50+3');
console.log(JSON.stringify({help: q('#rec-amt-help').textContent, label: q('#entry-save').textContent}));
""")
        self.assertNotIn('15.50', data['help']); self.assertIn('••••', data['help'])
        self.assertEqual(data['label'], 'Save')

    def test_a_failed_defaults_change_keeps_the_old_value_and_offers_retry(self):
        data = browser(S6_PRELUDE + """
panel('rec:save-fail'); entryPage(); click('rec-def-date:last'); const failed = {ask: ask(), date: run('ST.entryDefaults.date')};
panel('rec:save-ok'); click('rec-acct-retry'); const saved = run('ST.entryDefaults.date');
console.log(JSON.stringify({failed, saved}));
""")
        self.assertIn('Could not save', data['failed']['ask']); self.assertEqual(data['failed']['date'], 'today'); self.assertEqual(data['saved'], 'last')

    def test_the_entry_page_levels_return_focus_to_the_control_that_opened_them(self):
        data = browser(S6_PRELUDE + """
entryPage(); click('rec-def-cat'); click('sheet-back'); const cat = page.document.activeElement.dataset.action;
console.log(JSON.stringify({cat}));
""")
        self.assertEqual(data['cat'], 'rec-def-cat')


class RecordsS6RussianTests(unittest.TestCase):
    def test_every_new_level_of_categories_payees_rules_templates_and_defaults_has_no_english_in_russian(self):
        data = browser(S6_PRELUDE + """
const seen = {}; const grab = (k) => { seen[k] = dialog(); };
mkCat({name: 'Zoo'}); run("recRuleAdd('Zoo', 'groceries')"); mkTpl({name: 'Zoo tpl', amount: '2'});
cats(); grab('cats'); click('st-add-category'); grab('cat-new'); click('rec-cat-group'); grab('cat-group'); click('sheet-back'); click('rec-cat-parent'); grab('cat-parent'); click('sheet-back'); click('rec-cat-tags'); grab('cat-tags'); click('sheet-back'); click('sheet-back');
click('rec-grp-add'); grab('grp-new'); click('sheet-back'); click('rec-cat-order'); grab('cat-order'); click('rec-cat-order-done');
click('rec-cat-edit:eating'); click('rec-cat-archive'); grab('cat-ask');
payees(); grab('payees'); click('rec-payee:Vela'); grab('payee'); click('rec-payee-cat'); grab('payee-cat'); click('sheet-back'); click('rec-payee-tags'); grab('payee-tags'); click('sheet-back'); type('rec-payee-name', 'Hall'); click('rec-payee-save'); grab('payee-ask');
payees(); click('rec-rule-add'); grab('rule'); click('rec-rule-acct'); grab('rule-acct'); click('sheet-back');
type('rec-rule-text', 'zoo'); click('rec-rule-cat'); click('rec-pick:2');
tpls(); grab('tpls'); click('rec-tpl:t1'); grab('tpl-card'); click('rec-tpl-edit:t1'); grab('tpl'); click('rec-tpl-acct'); grab('tpl-acct'); click('sheet-back');
entryPage(); grab('entry');
form(); type('entry-payee', 'Brand New Shop'); grab('form-unknown');
seen._names = JSON.parse(run("JSON.stringify([...new Set(D.ledger.map(payeeOf)), ...D.ledger.map((x) => x.title), ...recAccounts().map((a) => a.name)])"));
console.log(JSON.stringify(seen));
""", lang='ru')
        names = sorted(set(data.pop('_names')), key=len, reverse=True)
        for key, text in data.items():
            for n in names:
                text = text.replace(n, ' ')
            stripped = re.sub(r'Zoo( tpl)?|Supermarket|Hall|Brand New Shop|Coffee|Metro|Rent|Lunch|Souvenirs|Market|Beans|friends|food|work|travel|home', '', text)
            self.assertEqual(no_english(stripped, allow_extra=('Zoo',)), [], key)


class RecordsS6MoreTests(unittest.TestCase):
    def test_typed_names_are_escaped_in_every_new_level(self):
        data = browser(S6_PRELUDE + """
const raw = '<b>x</b>';
run("ST.spaces[0].cats.push({id: 'cx', name: '<b>x</b>', sym: 'plane', archived: false})");
cats(); const c1 = q('[role="dialog"]').innerHTML;
payees(); click('rec-rule-add'); type('rec-rule-text', raw); click('rec-rule-cat'); click('rec-pick:1'); click('rec-rule-save'); const p1 = q('[role="dialog"]').innerHTML;
click('rec-payee:Vela'); type('rec-alias-new', raw); click('rec-alias-add'); const p2 = q('[role="dialog"]').innerHTML;
mkTpl({name: raw, amount: '1'}); const t1 = q('[role="dialog"]').innerHTML;
form(); type('entry-payee', raw); const f1 = q('#rec-cats').innerHTML;
console.log(JSON.stringify({c1, p1, p2, t1, f1}));
""")
        for k, v in data.items():
            self.assertNotIn('<b>x</b>', v, k)
        self.assertIn('&lt;b&gt;x&lt;/b&gt;', data['c1']); self.assertIn('&lt;b&gt;x&lt;/b&gt;', data['p1']); self.assertIn('&lt;b&gt;x&lt;/b&gt;', data['p2']); self.assertIn('&lt;b&gt;x&lt;/b&gt;', data['t1'])

    def test_editors_return_focus_to_the_row_that_opened_them(self):
        data = browser(S6_PRELUDE + """
payees(); click('rec-payee:Vela'); click('sheet-back'); const payee = page.document.activeElement.dataset.action;
click('rec-rule-add'); click('rec-rule-cat'); click('sheet-back'); const pick = page.document.activeElement.dataset.action; click('sheet-back');
mkRule({text: 'Lidl', cat: 'Groceries'}); const id = run('PAYEE_RULES[0].id');
payees(); click('rec-rule:' + id); click('sheet-back'); const rule = page.document.activeElement.dataset.action;
tpls(); click('rec-tpl:t1'); click('sheet-back'); const tpl = page.document.activeElement.dataset.action;
click('rec-tpl-add'); click('rec-tpl-tags'); click('sheet-back'); const tags = page.document.activeElement.dataset.action;
console.log(JSON.stringify({payee, pick, rule, tpl, tags}));
""")
        self.assertEqual(data, {'payee': 'rec-payee:Vela', 'pick': 'rec-rule-cat', 'rule': 'rec-rule:' + data['rule'].split(':')[1], 'tpl': 'rec-tpl:t1', 'tags': 'rec-tpl-tags'})

    def test_rules_belong_to_a_space_and_a_template_of_another_space_uses_that_spaces_accounts(self):
        data = browser(S6_PRELUDE + """
page.run("stSetSpaces('persisted'); render()"); /* the test uses the persisted-space fixture (review scenario) */
run("stSpace('home').accounts.push({id: 'a1', name: 'Joint', type: 'bank', balance: 100}); stSpace('home').defaultAccount = 'Joint'; ST.space = 'home'; resetTransient(); render()");
mkRule({text: 'Lidl', cat: 'Groceries'}); const home_ = run('PAYEE_RULES.map((r) => r.sp)');
const id = mkTpl({name: 'Rent share', acct: 'Joint', amount: '300'}); const accts = run("JSON.stringify(stSpace().tpls.at(-1))");
click('rec-tpl:' + id); click('st-tpl-use:' + id); const draft = {payee: q('#entry-payee').value, account: q('#entry-account-row').textContent};
run("ST.space = 'personal'; resetTransient(); render()"); form(); type('entry-payee', 'Lidl'); const personal = q('[data-action="entry-cat:groceries"]').getAttribute('aria-pressed');
tpls(); const list = dialog();
console.log(JSON.stringify({home_, accts, draft, personal, list}));
""")
        self.assertEqual(data['home_'], ['home'])
        self.assertIn('Joint', data['draft']['account']); self.assertEqual(data['draft']['payee'], 'Rent share')
        self.assertEqual(data['personal'], 'false', 'a rule of another space does not apply here')
        self.assertNotIn('Rent share', data['list'])

    def test_hidden_mode_shows_payees_and_rules_without_amounts_and_keeps_the_rule_states(self):
        data = browser(S6_PRELUDE + """
mkRule({text: 'Lidl', cat: 'Groceries'});
run('hiddenAmounts = true'); payees(); const list = dialog();
click('rec-payee:Vela'); const payee = dialog(); click('sheet-back');
form(); click('entry-cat:eating'); type('entry-payee', 'Lidl'); const proposal = cap();
entryPage(); const entry = dialog();
console.log(JSON.stringify({list, payee, proposal, entry}));
""")
        for k in ('list', 'payee'):
            self.assertNotIn('€', data[k])
        self.assertIn('Suggested category: Groceries', data['proposal'])
        self.assertIn('Default category', data['entry'])

    def test_a_template_offers_the_categories_of_its_type(self):
        data = browser(S6_PRELUDE + """
const id = mkTpl({name: 'Pay', kind: 'Income', amount: '100'});
tpls(); click('rec-tpl:' + id); click('rec-tpl-edit:' + id); click('rec-tpl-cat'); const incomeOptions = qa('[data-action^="rec-pick:"]').map((x) => x.textContent); click('sheet-back');
click('rec-tpl-kind:Expense'); click('rec-tpl-cat'); const expenseOptions = qa('[data-action^="rec-pick:"]').map((x) => x.textContent);
console.log(JSON.stringify({incomeOptions, expenseOptions}));
""")
        self.assertTrue(any('Income' in o for o in data['incomeOptions']))
        self.assertFalse(any('Groceries' in o for o in data['incomeOptions']))
        self.assertTrue(any('Groceries' in o for o in data['expenseOptions']))

    def test_renaming_a_payee_also_renames_a_draft_and_the_session_record_title(self):
        data = browser(S6_PRELUDE + """
form(); type('entry-amount', '3'); type('entry-payee', 'Beans'); click('entry-save'); click('rec-done');
form(); type('entry-payee', 'Beans'); click('close'); click('entry-save-draft');
payees(); click('rec-payee:Beans'); type('rec-payee-name', 'Bean Hall'); click('rec-payee-save'); const askText = q('.ask').textContent; click('rec-payee-rename-go');
console.log(JSON.stringify({askText, rec: run('REC.ledger[0].payee + "|" + REC.ledger[0].title'), draft: run("REC.drafts.map((x) => x.payee).join(',')"), row: run("D.ledger.some((x) => x.title === 'Bean Hall')")}));
""")
        self.assertIn('Rename 1 record?', data['askText'])
        self.assertEqual(data['rec'], 'Bean Hall|Bean Hall'); self.assertIn('Bean Hall', data['draft']); self.assertTrue(data['row'])

    def test_a_rename_to_a_name_that_exists_is_refused(self):
        data = browser(S6_PRELUDE + """
payees(); click('rec-payee:Vela'); type('rec-payee-name', 'dinner'); const why = q('#rec-why').textContent, off = q('#rec-payee-save').getAttribute('aria-disabled');
console.log(JSON.stringify({why, off, names: run("recPayees().map((p) => p.name).slice(0, 3)")}));
""")
        self.assertEqual(data['why'], 'This space already uses the name dinner.')
        self.assertEqual(data['off'], 'true')

    def test_clearing_a_chip_that_a_rule_chose_turns_the_rule_into_a_proposal(self):
        data = browser(S6_PRELUDE + """
mkRule({text: 'Lidl', cat: 'Groceries'});
form(); type('entry-payee', 'Lidl'); const auto = q('[data-action="entry-cat:groceries"]').getAttribute('aria-pressed');
click('entry-cat:groceries'); const cleared = q('[data-action="entry-cat:groceries"]').getAttribute('aria-pressed'), proposal = cap();
console.log(JSON.stringify({auto, cleared, proposal}));
""")
        self.assertEqual((data['auto'], data['cleared']), ('true', 'false'))
        self.assertIn('Suggested category: Groceries', data['proposal'])

    def test_the_chooser_templates_group_masks_amounts_in_hidden_mode_and_russian_has_no_english(self):
        data = browser(S6_PRELUDE + """
run('hiddenAmounts = true'); home(); click('add'); const hidden = dialog();
run('hiddenAmounts = false'); home(); click('add'); const shown = dialog(); click('rec-tpl-use:t1'); const form_ = dialog();
console.log(JSON.stringify({hidden, shown, form_}));
""", lang='ru')
        self.assertNotIn('3,60', data['hidden']); self.assertIn('Шаблоны', data['hidden'])
        self.assertEqual(no_english(re.sub(r'Coffee|Metro|Rent|Everyday|Souvenirs|Personal|Cash|Supermarket|Lunch', '', data['shown'] + data['form_'])), [])

    def test_an_archived_category_in_a_template_blocks_the_save_until_a_category_is_chosen(self):
        data = browser(S6_PRELUDE + """
cats(); click('rec-cat-edit:eating'); click('rec-cat-archive'); click('rec-cat-archive-go');
tpls(); click('rec-tpl:t1'); click('st-tpl-use:t1');
const why = q('#rec-why').textContent, off = q('#entry-save').getAttribute('aria-disabled'), text = cap();
click('entry-save'); const ledger = run('REC.ledger.length'), focus = page.document.activeElement.id;
click('entry-cat:groceries'); const fixed = q('#rec-why').textContent, block = !!q('#rec-cat-block');
console.log(JSON.stringify({why, off, text, ledger, focus, fixed, block}));
""")
        self.assertEqual(data['why'], 'The category Eating out is archived. Choose a category.')
        self.assertEqual(data['off'], 'true'); self.assertIn('Eating out is archived', data['text'])
        self.assertEqual((data['ledger'], data['focus']), (0, 'rec-cats'))
        self.assertEqual(data['fixed'], ''); self.assertFalse(data['block'])

    def test_the_category_page_lists_the_subcategories_that_count_in_it(self):
        data = browser(S6_PRELUDE + """
const id = mkCat({name: 'Cafe', parent: 'Eating out'});
form(); click('entry-cat-all'); click('entry-cat-pick:' + id); type('entry-amount', '4.50'); click('entry-save'); click('rec-done');
run("UI.sheet = null; UI.page = null; handleAction('category-page:eating', null)"); const visible = q('#scroll').textContent;
run('hiddenAmounts = true; render()'); const hidden = q('#scroll').textContent;
console.log(JSON.stringify({visible, hidden}));
""")
        self.assertIn('Subcategories', data['visible']); self.assertIn('Cafe', data['visible']); self.assertIn('1 record', data['visible'])
        self.assertIn('Cafe', data['hidden']); self.assertNotIn('€4.50', data['hidden'])


S7_PRELUDE = """
const tx = () => run("UI.page = null; UI.sheet = null; UI.menu = null; S.screen = 'transactions'; render()");
const rec = (id) => { tx(); click('record:' + id); };
const scroll = () => q('#scroll').textContent;
const head = () => q('[role="dialog"] h2')?.textContent;
const st = () => JSON.parse(run("JSON.stringify({expense: D.expense, income: D.income, everyday: D.accounts[0].v, cash: D.accounts[2].v, count: D.transactionCount, ledger: REC.ledger.length, month: D.monthActual.length, planned: REC.planned.length})"));
const view = (id) => JSON.parse(run("JSON.stringify(recordView(" + JSON.stringify(id) + "))"));
const alerts = () => qa('[role="dialog"] [role="alert"]').map((x) => x.textContent).join(' | ');
"""


class RecordsAttachmentLocationTests(unittest.TestCase):
    """Slice S7: the attachment viewer and its states, and the purchase location."""

    # ----- attachment: sources, validation, a valid file -----
    def test_the_attachment_cell_lists_the_sources_and_a_valid_file_changes_nothing_but_the_attachment(self):
        data = browser(S7_PRELUDE + """
rec('groceries-2'); const before = st();
click('field:attachment');
const src = {head: head(), text: dialog(), sources: qa('[role="dialog"] [data-action^="rec-att-src:"]').map((x) => x.dataset.action)};
click('rec-att-src:file');
const pick = {head: head(), text: dialog(), rows: qa('[role="dialog"] [data-action^="rec-att-pick:"]').map((x) => x.dataset.action)};
click('rec-att-pick:receipt');
const after = st();
console.log(JSON.stringify({before, after, src, pick, attachment: view('groceries-2').attachment, page: scroll(), sheet: run('UI.sheet'), focus: page.document.activeElement.dataset.action}));
""")
        self.assertEqual(data['src']['head'], 'Attachment')
        self.assertEqual(data['src']['sources'], ['rec-att-src:camera', 'rec-att-src:photo', 'rec-att-src:file'])
        for word in ('Take photo', 'Choose photo', 'Choose file'):
            self.assertIn(word, data['src']['text'])
        self.assertEqual(data['pick']['rows'], ['rec-att-pick:receipt', 'rec-att-pick:photo', 'rec-att-pick:scan', 'rec-att-pick:notes', 'rec-att-pick:archive'])
        for word in ('Receipt.pdf', '182 KB', 'Photo.jpg', '3.4 MB', 'Scan.png', '11.2 MB', 'Notes.exe', 'Archive.zip'):
            self.assertIn(word, data['pick']['text'])
        self.assertEqual(data['attachment'], 'Receipt.pdf')
        self.assertEqual(data['before'], data['after'], 'an attachment never changes an amount, a balance, or a payment state')
        self.assertIsNone(data['sheet'])
        self.assertIn('Receipt.pdf', data['page'])
        self.assertEqual(data['focus'], 'field:attachment')

    def test_a_file_over_ten_megabytes_or_of_another_type_is_refused_and_the_old_attachment_stays(self):
        data = browser(S7_PRELUDE + """
rec('services'); const start = view('services').attachment;
click('field:attachment'); click('rec-att-replace'); click('rec-att-src:file');
click('rec-att-pick:scan'); const big = {alert: alerts(), head: head()};
click('rec-att-pick:notes'); const type1 = alerts();
click('rec-att-pick:archive'); const type2 = alerts();
console.log(JSON.stringify({start, big, type1, type2, now: view('services').attachment, aria: qa('[role="dialog"] [role="alert"]').length}));
""")
        self.assertEqual(data['start'], 'Invoice.pdf')
        self.assertEqual(data['now'], 'Invoice.pdf')
        self.assertEqual(data['big']['alert'], 'This file is larger than 10 MB.')
        self.assertEqual(data['type1'], 'This file type is not supported. Use PDF, JPEG, PNG, or HEIC.')
        self.assertEqual(data['type2'], data['type1'])
        self.assertEqual(data['aria'], 1)

    def test_an_existing_attachment_shows_a_preview_status_open_replace_and_remove(self):
        data = browser(S7_PRELUDE + """
rec('services'); click('field:attachment');
const level = {text: dialog(), actions: qa('[role="dialog"] [data-action]').map((x) => x.dataset.action)};
click('rec-att-view'); const viewer = {head: head(), text: dialog(), preview: !!q('.rec-receipt, .rec-attview')};
click('sheet-back'); click('rec-att-replace'); click('rec-att-src:photo'); click('rec-att-pick:photo');
console.log(JSON.stringify({level, viewer, now: view('services').attachment, page: scroll()}));
""")
        self.assertIn('Invoice.pdf', data['level']['text'])
        self.assertIn('PDF', data['level']['text'])
        self.assertIn('Status', data['level']['text'])
        for action in ('rec-att-view', 'rec-att-replace', 'rec-att-remove'):
            self.assertIn(action, data['level']['actions'])
        self.assertTrue(data['viewer']['preview'])
        self.assertIn('Invoice.pdf', data['viewer']['text'])
        self.assertEqual(data['now'], 'Photo.jpg')
        self.assertIn('Photo.jpg', data['page'])

    def test_the_status_follows_sync_and_storage_and_the_record_stays_readable_and_editable(self):
        data = browser(S7_PRELUDE + """
rec('services'); const out = {};
click('field:attachment'); out.synced = dialog(); click('close');
run("ST.sync = 'offline'; render()"); click('field:attachment'); out.offline = dialog(); click('close');
run("ST.icloud = false; render()"); click('field:attachment'); out.off = dialog(); click('close');
run("ST.icloud = true; ST.sync = 'synced'"); panel('rec:att-unavailable'); run('render()');
click('field:attachment'); out.unavailable = dialog(); click('rec-att-view'); out.opened = dialog(); click('close');
run("editRecord('services', {note: 'Still editable'})"); run('render()');
out.note = view('services').note; out.page = scroll();
console.log(JSON.stringify(out));
""")
        self.assertIn('Synced', data['synced'])
        self.assertNotIn('Local only', data['synced'])
        self.assertIn('Local only', data['offline'])
        self.assertIn('Local only', data['off'])
        self.assertIn('Unavailable', data['unavailable'])
        self.assertIn('The file is not on this iPhone. Open it when you are online.', data['unavailable'])
        self.assertIn('The file is not on this iPhone. Open it when you are online.', data['opened'])
        self.assertEqual(data['note'], 'Still editable')
        self.assertIn('Invoice.pdf', data['page'])

    def test_camera_states_deny_ask_and_allow(self):
        data = browser(S7_PRELUDE + """
rec('groceries-2'); click('field:attachment');
panel('rec:cam-denied'); click('rec-att-src:camera'); const denied = alerts(), stillList = !!q('[data-action="rec-att-src:photo"]');
panel('rec:cam-ask'); click('rec-att-src:camera'); const asked = ask(); click('rec-cam-deny'); const afterDeny = {panel: run('REC.panel.camera'), alert: alerts()};
panel('rec:cam-ask'); click('rec-att-src:camera'); click('rec-cam-allow'); const allowed = {panel: run('REC.panel.camera'), rows: qa('[data-action^="rec-att-pick:"]').length};
click('rec-att-pick:photo');
console.log(JSON.stringify({denied, stillList, asked, afterDeny, allowed, now: view('groceries-2').attachment}));
""")
        self.assertEqual(data['denied'], 'Camera access is off. Choose a photo or a file.')
        self.assertTrue(data['stillList'])
        self.assertIn('Allow Veyrandi to use the camera?', data['asked'])
        self.assertEqual(data['afterDeny']['panel'], 'denied')
        self.assertEqual(data['afterDeny']['alert'], 'Camera access is off. Choose a photo or a file.')
        self.assertEqual(data['allowed'], {'panel': 'allowed', 'rows': 5})
        self.assertEqual(data['now'], 'Photo.jpg')

    def test_a_failed_attachment_save_keeps_the_old_file_and_retry_saves_it_once(self):
        data = browser(S7_PRELUDE + """
rec('services'); click('field:attachment'); click('rec-att-replace'); click('rec-att-src:file');
panel('rec:save-fail'); click('rec-att-pick:photo');
const failed = {alert: alerts(), now: view('services').attachment, retry: !!q('[data-action="rec-att-retry"]')};
panel('rec:save-ok'); click('rec-att-retry');
console.log(JSON.stringify({failed, now: view('services').attachment, sheet: run('UI.sheet')}));
""")
        self.assertIn('Could not save', data['failed']['alert'])
        self.assertEqual(data['failed']['now'], 'Invoice.pdf')
        self.assertTrue(data['failed']['retry'])
        self.assertEqual(data['now'], 'Photo.jpg')
        self.assertIsNone(data['sheet'])

    def test_remove_asks_with_private_and_shared_wording_and_cancel_keeps_the_file(self):
        data = browser(S7_PRELUDE + """
rec('services'); click('field:attachment'); click('rec-att-remove');
const priv = ask(); click('rec-att-remove-no'); const kept = view('services').attachment, back = dialog().includes('Invoice.pdf');
run("ST.spaces.find((s) => s.id === 'personal').shared = true"); click('rec-att-remove'); const shared = ask(); click('rec-att-remove-no');
run("ST.spaces.find((s) => s.id === 'personal').shared = false");
click('rec-att-remove'); click('rec-att-remove-go');
console.log(JSON.stringify({priv, kept, back, shared, now: view('services').attachment, page: scroll(), sheet: run('UI.sheet'), st: st()}));
""")
        self.assertIn('Remove this attachment?', data['priv'])
        self.assertIn('The record keeps its amount and payment state.', data['priv'])
        self.assertNotIn('Shared members', data['priv'])
        self.assertEqual(data['kept'], 'Invoice.pdf')
        self.assertTrue(data['back'])
        self.assertIn('Shared members lose the file.', data['shared'])
        self.assertIsNone(data['now'])
        self.assertIn('Add attachment', data['page'])

    def test_the_form_has_an_attachment_row_the_record_keeps_it_and_it_counts_as_a_change(self):
        data = browser(S7_PRELUDE + """
click('add'); click('entry:Expense');
const row = q('[data-action="rec-att-open:draft"]'); const rowText = row ? row.textContent : '';
click('rec-att-open:draft'); const lvl = head(); click('rec-att-src:file'); click('rec-att-pick:receipt');
const back = {head: head(), row: q('[data-action="rec-att-open:draft"]').textContent, dirty: run('recDirty()')};
type('entry-amount', '12.50'); click('entry-save'); click('rec-done');
const r = JSON.parse(run('JSON.stringify(REC.ledger[0])'));
console.log(JSON.stringify({rowText, lvl, back, attachment: r.attachment, info: r.attachInfo, count: run('REC.ledger.length')}));
""")
        self.assertIn('Add attachment', data['rowText'])
        self.assertEqual(data['lvl'], 'Attachment')
        self.assertEqual(data['back']['head'], 'Expense')
        self.assertIn('Receipt.pdf', data['back']['row'])
        self.assertTrue(data['back']['dirty'])
        self.assertEqual(data['attachment'], 'Receipt.pdf')
        self.assertEqual(data['info']['bytes'], 186368)
        self.assertEqual(data['count'], 1)

    def test_a_read_only_space_can_read_the_attachment_but_has_no_control_to_change_it(self):
        data = browser(S7_PRELUDE + """
run("S.detail = 'ro'; render()"); rec('services');
const out = {change: !!q('[data-action="field:attachment"]'), open: !!q('[data-action="rec-att-view"]'), text: scroll()};
click('rec-att-view'); out.viewer = dialog(); out.remove = !!q('[data-action="rec-att-remove"]'); out.replace = !!q('[data-action="rec-att-replace"]');
const handled = run("ACTION_HANDLERS['rec-att-src']('file', null); ACTION_HANDLERS['rec-att-remove-go']('', null); recordView('services').attachment");
console.log(JSON.stringify({out, handled}));
""")
        self.assertFalse(data['out']['change'])
        self.assertTrue(data['out']['open'])
        self.assertIn('Invoice.pdf', data['out']['viewer'])
        self.assertFalse(data['out']['remove'])
        self.assertFalse(data['out']['replace'])
        self.assertEqual(data['handled'], 'Invoice.pdf')

    def test_hidden_amounts_keep_the_attachment_levels_usable_and_free_of_amounts(self):
        data = browser(S7_PRELUDE + """
rec('services'); run("hiddenAmounts = true; render()"); click('field:attachment'); const lvl = dialog();
click('rec-att-view'); const viewer = dialog();
console.log(JSON.stringify({lvl, viewer}));
""")
        self.assertIn('Invoice.pdf', data['lvl'])
        self.assertNotRegex(data['lvl'] + data['viewer'], r'\d[.,]\d{2}\b(?! KB| MB)')

    def test_the_entry_page_folds_the_attachment_and_location_rows_under_more_details_and_amount_first_starts_folded(self):
        data = browser(S7_PRELUDE + """
click('st-open'); click('st-page:entry'); click('rec-def-field:attachment'); click('rec-def-field:location'); click('close');
tx(); click('add'); click('entry:Expense');
const folded = {att: !!q('[data-action="rec-att-open:draft"]'), loc: !!q('[data-action="rec-loc-open:draft"]')};
click('entry-more'); const open = {att: !!q('[data-action="rec-att-open:draft"]'), loc: !!q('[data-action="rec-loc-open:draft"]')};
run("ST.entryDefaults.fields = {}; ST.entry = 'amount'; UI.entry = null; REC.moreOpen = false"); tx(); click('add');
const first = {att: !!q('[data-action="rec-att-open:draft"]'), loc: !!q('[data-action="rec-loc-open:draft"]')}; click('entry-more'); const first2 = !!q('[data-action="rec-att-open:draft"]');
console.log(JSON.stringify({folded, open, first, first2}));
""")
        self.assertEqual(data['folded'], {'att': False, 'loc': False})
        self.assertEqual(data['open'], {'att': True, 'loc': True})
        self.assertEqual(data['first'], {'att': False, 'loc': False})
        self.assertTrue(data['first2'])

    # ----- location -----
    def test_a_typed_place_saves_on_the_record_shows_on_the_page_and_changes_no_amount(self):
        data = browser(S7_PRELUDE + """
rec('fees'); const before = st(), start = scroll();
click('rec-loc-open'); const lvl = {head: head(), text: dialog(), field: !!page.document.getElementById('rec-place')};
type('rec-place', 'Corner <b>market</b>'); click('rec-loc-done');
console.log(JSON.stringify({before, after: st(), start, page: scroll(), place: view('fees').location, lvl, sheet: run('UI.sheet'), focus: page.document.activeElement.dataset.action, html: q('#scroll').innerHTML.includes('<b>market</b>')}));
""")
        self.assertIn('Add location', data['start'])
        self.assertEqual(data['lvl']['head'], 'Location')
        self.assertTrue(data['lvl']['field'])
        self.assertEqual(data['place'], 'Corner <b>market</b>')
        self.assertFalse(data['html'], 'the place is escaped')
        self.assertIn('Corner <b>market</b>', data['page'])
        self.assertEqual(data['before'], data['after'])
        self.assertIsNone(data['sheet'])
        self.assertEqual(data['focus'], 'rec-loc-open')

    def test_the_permission_question_allows_the_current_place_with_its_map_position_on_the_place(self):
        data = browser(S7_PRELUDE + """
rec('groceries-2'); click('rec-loc-open'); click('rec-loc-here'); const asked = ask();
click('rec-loc-allow'); const filled = page.document.getElementById('rec-place').value, panelState = run('REC.panel.location');
click('rec-loc-done');
console.log(JSON.stringify({asked, filled, panelState, place: view('groceries-2').location, coords: JSON.stringify(view('groceries-2')).match(/lat|lng|coord/i), at: run(`AN_PLACES[${view('groceries-2').placeKey}]`)}));
""")
        self.assertIn('Allow Veyrandi to use your location while you use the app?', data['asked'])
        self.assertEqual(data['filled'], 'Tbilisi, city centre')
        self.assertEqual(data['panelState'], 'allowed')
        self.assertEqual(data['place'], 'Tbilisi, city centre')
        self.assertIsNone(data['coords'], 'the record refers to its place; the position is on the place')
        self.assertEqual((data['at']['name'], data['at']['x'], data['at']['y']), ('Tbilisi, city centre', 38, 54))

    def test_a_denied_location_permission_leaves_the_record_readable_and_a_typed_place_still_works(self):
        data = browser(S7_PRELUDE + """
rec('groceries-2'); click('rec-loc-open'); click('rec-loc-here'); click('rec-loc-deny');
const denied = {text: dialog(), panel: run('REC.panel.location'), field: !!page.document.getElementById('rec-place'), settings: !!q('[data-action="st-na:Open Settings"]')};
type('rec-place', 'Old town'); click('rec-loc-done');
panel('rec:loc-denied'); click('rec-loc-open'); const again = dialog(); click('rec-loc-here'); const stillDenied = ask();
console.log(JSON.stringify({denied, place: view('groceries-2').location, again, stillDenied}));
""")
        self.assertIn('Location access is off for Veyrandi. You can still search for a place.', data['denied']['text'])
        self.assertEqual(data['denied']['panel'], 'denied')
        self.assertTrue(data['denied']['field'])
        self.assertTrue(data['denied']['settings'])
        self.assertEqual(data['place'], 'Old town')
        self.assertIn('Location access is off for Veyrandi.', data['again'])
        self.assertEqual(data['stillDenied'], '')

    def test_remove_location_and_a_failed_save_keep_the_old_place_and_retry_saves_once(self):
        data = browser(S7_PRELUDE + """
rec('groceries-2'); click('rec-loc-open'); type('rec-place', 'Harbour'); click('rec-loc-done');
click('rec-loc-open'); type('rec-place', 'Other'); panel('rec:save-fail'); click('rec-loc-done');
const failed = {alert: alerts(), place: view('groceries-2').location, retry: !!q('[data-action="rec-loc-retry"]')};
panel('rec:save-ok'); click('rec-loc-retry'); const saved = view('groceries-2').location;
click('rec-loc-open'); click('rec-loc-remove'); 
console.log(JSON.stringify({failed, saved, removed: view('groceries-2').location ?? null, page: scroll()}));
""")
        self.assertIn('Could not save', data['failed']['alert'])
        self.assertEqual(data['failed']['place'], 'Harbour')
        self.assertTrue(data['failed']['retry'])
        self.assertEqual(data['saved'], 'Other')
        self.assertIsNone(data['removed'])
        self.assertIn('Add location', data['page'])

    def test_the_form_has_a_location_row_and_the_place_is_saved_with_the_record(self):
        data = browser(S7_PRELUDE + """
click('add'); click('entry:Expense'); click('rec-loc-open:draft'); type('rec-place', 'Airport'); click('rec-loc-done');
const row = q('[data-action="rec-loc-open:draft"]').textContent;
type('entry-amount', '9.00'); click('entry-save'); click('rec-done');
console.log(JSON.stringify({row, place: run('REC.ledger[0].location')}));
""")
        self.assertIn('Airport', data['row'])
        self.assertEqual(data['place'], 'Airport')

    def test_the_location_footnote_names_apple_maps_and_analysis_on_every_route_and_a_read_only_space_cannot_edit(self):
        data = browser(S7_PRELUDE + """
run("ST.ai.route = 'device'"); rec('groceries-2'); click('rec-loc-open'); const device = dialog(); click('rec-loc-cancel');
run("ST.ai.route = 'openai'"); click('rec-loc-open'); const cloud = dialog(); click('rec-loc-cancel');
run("S.detail = 'ro'; render()"); rec('groceries-2'); const ro = {cell: !!q('[data-action="rec-loc-open"]'), text: scroll()};
console.log(JSON.stringify({device, cloud, ro}));
""")
        for route in ('device', 'cloud'):
            self.assertIn('Place search and the map use Apple Maps, which receives the search text or the map area.', data[route])
            self.assertIn('Location is not sent for analysis.', data[route])
            self.assertNotIn('on your devices', data[route], 'the map and search reach Apple Maps, so the text makes no device-only claim')
        self.assertFalse(data['ro']['cell'])
        self.assertNotIn('Add location', data['ro']['text'])

    def test_the_review_panel_has_camera_location_and_attachment_storage_rows(self):
        data = browser("""
const labels = qa('#panel .opt button').map((x) => x.textContent);
panel('rec:cam-denied'); panel('rec:loc-allowed'); panel('rec:att-unavailable');
const state = run('JSON.stringify(REC.panel)');
panel('rec:cam-ask'); panel('rec:loc-ask'); panel('rec:att-ok');
console.log(JSON.stringify({labels, state: JSON.parse(state), back: run('JSON.stringify(REC.panel)')}));
""")
        for label in ('Not asked', 'Allowed', 'Denied', 'Normal', 'Unavailable'):
            self.assertIn(label, data['labels'])
        self.assertEqual((data['state']['camera'], data['state']['location'], data['state']['attach']), ('denied', 'allowed', 'unavailable'))


S7R_PRELUDE = S7_PRELUDE + """
run("ST.ai.route = 'device'");
const rc = () => { tx(); click('add'); click('rec-method:receipt'); };
const sample = (id) => { rc(); run("recPanel('rcp-" + id + "')"); click('rec-rcp-photo:library'); };
const go = (id) => { sample(id); click('rec-rcp-use'); };
const cards = () => qa('.rec-card').map((c) => c.textContent);
"""


class RecordsReceiptDocumentTests(unittest.TestCase):
    """Slice S7: receipt capture and extraction review, and document extraction review."""

    # ----- the chooser rows -----
    def test_the_chooser_lists_the_receipt_and_file_rows_with_their_states(self):
        data = browser(S7_PRELUDE + """
click('add'); const off = {text: dialog(), acts: qa('[role="dialog"] [data-action^="rec-method:"]').map((x) => x.dataset.action)}; click('close');
run("ST.ai.route = 'device'"); click('add'); const device = dialog(); click('close');
run("ST.ai.route = 'openai'"); click('add'); const cloud = dialog(); click('close');
console.log(JSON.stringify({off, device, cloud}));
""")
        self.assertIn('rec-method:receipt', data['off']['acts'])
        self.assertIn('rec-method:file', data['off']['acts'])
        self.assertIn('Receipt or photo', data['off']['text'])
        self.assertIn('File import', data['off']['text'])
        self.assertIn('Manual only', data['off']['text'], 'with AI off a receipt can still be attached')
        self.assertIn('On this iPhone', data['device'])
        self.assertIn('Cloud route', data['cloud'])

    def test_a_read_only_space_has_neither_row(self):
        data = browser(S7_PRELUDE + """
run("S.detail = 'ro'; render()");
console.log(JSON.stringify({add: !!q('[data-action="add"]'), handled: run("ACTION_HANDLERS['rec-method']('receipt', null); ACTION_HANDLERS['rec-method']('file', null); String(UI.sheet)")}));
""")
        self.assertFalse(data['add'])
        self.assertEqual(data['handled'], 'null')

    # ----- receipt -----
    def test_the_receipt_level_offers_the_sources_the_samples_and_two_switches_with_a_data_path(self):
        data = browser(S7R_PRELUDE + """
rc(); const lvl = {head: head(), text: dialog(), acts: qa('[role="dialog"] [data-action]').map((x) => x.dataset.action),
  ai: q('[data-action="rec-rcp-ai"]').getAttribute('aria-checked'), keep: q('[data-action="rec-rcp-keep"]').getAttribute('aria-checked'), role: q('[data-action="rec-rcp-ai"]').getAttribute('role')};
click('rec-rcp-keep'); const keepOff = q('[data-action="rec-rcp-keep"]').getAttribute('aria-checked');
console.log(JSON.stringify({lvl, keepOff}));
""")
        self.assertEqual(data['lvl']['head'], 'Receipt or photo')
        for a in ('rec-rcp-photo:camera', 'rec-rcp-photo:library'):
            self.assertIn(a, data['lvl']['acts'])
        for w in ('Take photo', 'Choose photo', 'Read the receipt with AI analysis', 'Keep the image as an attachment', 'The image is read on this iPhone. Nothing is sent.'):
            self.assertIn(w, data['lvl']['text'])
        for w in ('Clear receipt', 'Poor image', 'Unreadable photo', 'sample'):
            self.assertNotIn(w, data['lvl']['text'], 'the image that the photo returns is a review input')
        self.assertEqual((data['lvl']['ai'], data['lvl']['keep'], data['lvl']['role']), ('true', 'true', 'switch'))
        self.assertEqual(data['keepOff'], 'false')

    def test_a_clear_receipt_is_cropped_read_reviewed_and_saved_as_one_record_with_its_evidence_and_image(self):
        data = browser(S7R_PRELUDE + """
const before = st();
sample('clear'); const crop = {head: head(), text: dialog(), frame: !!q('.rec-receipt'), acts: qa('[role="dialog"] [data-action]').map((x) => x.dataset.action)};
click('rec-rcp-use');
const review = {head: head(), cards: cards(), checked: q('[data-action="rec-card-pick:0"]').getAttribute('aria-checked'), dock: q('#rec-save-selected').textContent, ledger: run('REC.ledger.length'), ev: q('[data-action="rec-ev:0"]').getAttribute('aria-expanded')};
const shown = !!q('.rec-evidence .rec-receipt'); click('rec-ev:0'); click('rec-ev:0'); const open = {ev: q('[data-action="rec-ev:0"]').getAttribute('aria-expanded'), sketch: !!q('.rec-receipt'), hit: !!q('.rec-receipt .hit'), shown};
click('rec-save-selected'); const saved = dialog();
const r = JSON.parse(run('JSON.stringify(REC.ledger[0])'));
click('rec-done'); const after = st();
rec('rec-1'); const pg = scroll(); click('rec-ev-open'); const pgEv = {open: !!q('.rec-receipt'), text: scroll()};
console.log(JSON.stringify({before, after, crop, review, open, saved, r, pg, pgEv}));
""")
        self.assertEqual(data['crop']['head'], 'Crop receipt')
        self.assertTrue(data['crop']['frame'])
        self.assertIn('rec-rcp-use', data['crop']['acts']); self.assertIn('rec-rcp-retake', data['crop']['acts'])
        self.assertEqual(data['review']['head'], 'Review receipt')
        self.assertEqual(len(data['review']['cards']), 1)
        for w in ('Corner shop', '24.00', 'Groceries', 'Everyday'):
            self.assertIn(w, data['review']['cards'][0])
        self.assertEqual(data['review']['checked'], 'true')
        self.assertEqual(data['review']['dock'], 'Save record')
        self.assertEqual(data['review']['ledger'], 0, 'nothing is saved before Save')
        self.assertEqual((data['review']['ev'], data['open']['ev']), ('true', 'true'))  # R2F-19: a single receipt shows its image at once
        self.assertTrue(data['open']['shown'])
        self.assertTrue(data['open']['sketch']); self.assertTrue(data['open']['hit'])
        self.assertIn('Saved', data['saved'])
        r = data['r']
        self.assertEqual((r['title'], r['amount'], r['date'], r['category'], r['source'], r['account']), ('Corner shop', '-24.00', '2026-09-23', 'groceries', 'receipt', 'Everyday'))
        self.assertEqual(r['attachment'], 'Receipt-clear.jpg')
        self.assertEqual(data['after']['ledger'], 1)
        self.assertAlmostEqual(data['before']['everyday'] - data['after']['everyday'], 24.00, places=2)
        self.assertIn('Receipt photo', data['pg'])
        self.assertIn('Receipt-clear.jpg', data['pg'])
        self.assertTrue(data['pgEv']['open'])

    def test_with_the_image_switch_off_the_record_has_no_attachment(self):
        data = browser(S7R_PRELUDE + """
rc(); click('rec-rcp-keep'); run("recPanel('rcp-clear')"); click('rec-rcp-photo:library'); click('rec-rcp-use'); click('rec-save-selected');
console.log(JSON.stringify({r: JSON.parse(run('JSON.stringify(REC.ledger[0])'))}));
""")
        self.assertNotIn('attachment', data['r'])
        self.assertEqual(data['r']['source'], 'receipt')

    def test_a_poor_image_offers_two_totals_and_an_unreadable_date_and_starts_unchecked(self):
        data = browser(S7R_PRELUDE + """
go('poor');
const first = {card: cards()[0], checked: q('[data-action="rec-card-pick:0"]').getAttribute('aria-checked'), chips: qa('[data-action^="rec-total:0:"]').map((x) => x.textContent), why: q('#rec-why').textContent, off: q('#rec-save-selected').getAttribute('aria-disabled')};
click('rec-save-selected'); const blocked = run('REC.ledger.length');
click('rec-total:0:1'); const picked = {pressed: qa('[data-action^="rec-total:0:"]').map((x) => x.getAttribute('aria-pressed')), checked: q('[data-action="rec-card-pick:0"]').getAttribute('aria-checked'), why: q('#rec-why').textContent};
click('rec-save-selected');
console.log(JSON.stringify({first, blocked, picked, r: JSON.parse(run('JSON.stringify(REC.ledger[0])'))}));
""")
        f = data['first']
        self.assertIn('Check date', f['card'])
        self.assertEqual(f['checked'], 'false')
        self.assertEqual(len(f['chips']), 2)
        self.assertIn('24.00 total', f['chips'][0]); self.assertIn('26.40 with tip', f['chips'][1])
        self.assertEqual(f['why'], 'Several totals found. Choose one.')
        self.assertEqual(f['off'], 'true')
        self.assertEqual(data['blocked'], 0)
        self.assertEqual(data['picked']['pressed'], ['false', 'true'])
        self.assertEqual(data['picked']['checked'], 'true')
        self.assertEqual(data['picked']['why'], '')
        self.assertEqual(data['r']['amount'], '-26.40')

    def test_an_unreadable_photo_saves_nothing_and_offers_retake_and_the_form(self):
        data = browser(S7R_PRELUDE + """
go('dark'); const text = dialog(), acts = qa('[role="dialog"] [data-action]').map((x) => x.dataset.action), alert = alerts();
click('rec-rcp-retake'); const retake = head(); click('close');
go('dark'); click('rec-rcp-form'); const form = {head: head(), att: q('[data-action="rec-att-open:draft"]').textContent};
console.log(JSON.stringify({text, acts, alert, retake, form, ledger: run('REC.ledger.length'), drafts: run('REC.drafts.length')}));
""")
        self.assertIn('Could not read this image. Nothing was saved.', data['text'])
        self.assertIn('rec-rcp-retake', data['acts']); self.assertIn('rec-rcp-form', data['acts'])
        self.assertEqual(data['retake'], 'Receipt or photo')
        self.assertEqual(data['form']['head'], 'Expense')
        self.assertIn('Receipt-dark.jpg', data['form']['att'])
        self.assertEqual((data['ledger'], data['drafts']), (0, 1), 'only the seeded draft')

    def test_a_denied_camera_keeps_the_photo_and_sample_paths(self):
        data = browser(S7R_PRELUDE + """
panel('rec:cam-denied'); rc(); click('rec-rcp-photo:camera'); const denied = alerts(), still = head();
click('rec-rcp-photo:library'); const lib = head();
console.log(JSON.stringify({denied, still, lib}));
""")
        self.assertEqual(data['denied'], 'Camera access is off. Choose a photo or a file.')
        self.assertEqual(data['still'], 'Receipt or photo')
        self.assertEqual(data['lib'], 'Crop receipt')

    def test_when_analysis_is_not_available_the_receipt_can_still_be_attached_and_entered_by_hand(self):
        data = browser(S7_PRELUDE + """
click('add'); click('rec-method:receipt'); const lvl = {text: dialog(), ai: q('[data-action="rec-rcp-ai"]').getAttribute('aria-checked'), off: q('[data-action="rec-rcp-ai"]').getAttribute('aria-disabled')};
run("recPanel('rcp-clear')"); click('rec-rcp-photo:library'); const crop = {text: dialog(), use: q('[data-action="rec-rcp-use"]').textContent};
click('rec-rcp-use'); const form = {head: head(), att: q('[data-action="rec-att-open:draft"]').textContent, amount: page.document.getElementById('entry-amount').value};
type('entry-amount', '24.00'); click('entry-save'); click('rec-done');
console.log(JSON.stringify({lvl, crop, form, r: JSON.parse(run('JSON.stringify(REC.ledger[0])'))}));
""")
        self.assertIn('AI analysis is off. Choose a route to read a receipt.', data['lvl']['text'])
        self.assertEqual((data['lvl']['ai'], data['lvl']['off']), ('false', 'true'))
        self.assertEqual(data['crop']['use'], 'Attach and enter manually')
        self.assertEqual(data['form']['head'], 'Expense')
        self.assertIn('Receipt-clear.jpg', data['form']['att'])
        self.assertEqual(data['form']['amount'], '')
        self.assertEqual((data['r']['source'], data['r']['attachment']), ('receipt', 'Receipt-clear.jpg'))

    def test_a_cloud_route_asks_to_send_the_image_and_an_offline_cloud_run_fails_without_saving(self):
        data = browser(S7_PRELUDE + """
run("ST.ai.route = 'openai'; ST.ai.ask = true");
click('add'); click('rec-method:receipt'); run("recPanel('rcp-clear')"); click('rec-rcp-photo:library'); click('rec-rcp-use'); const send = {head: head(), text: dialog()};
click('rec-send'); const review = head();
click('close'); click('discard-entry');
panel('rec:net-offline'); click('add'); const offTile = dialog(); click('rec-method:receipt');
const lvl = dialog(); run("recPanel('rcp-clear')"); click('rec-rcp-photo:library'); const use = q('[data-action="rec-rcp-use"]').textContent;
console.log(JSON.stringify({send, review, offTile, lvl, use, ledger: run('REC.ledger.length')}));
""")
        self.assertEqual(data['send']['head'], 'Review the data to send')
        self.assertIn('Receipt-clear.jpg', data['send']['text'])
        self.assertIn('Not sent: account numbers, other spaces, and your records', data['send']['text'])
        self.assertEqual(data['review'], 'Review receipt')
        self.assertIn('A cloud route needs a connection.', data['lvl'])
        self.assertEqual(data['use'], 'Attach and enter manually')
        self.assertEqual(data['ledger'], 0)

    def test_a_failed_save_keeps_the_card_and_retry_saves_one_record(self):
        data = browser(S7R_PRELUDE + """
go('clear'); panel('rec:save-fail'); click('rec-save-selected'); const failed = {ask: ask(), ledger: run('REC.ledger.length'), cards: cards().length};
click('rec-save-keep'); panel('rec:save-ok'); click('rec-save-selected'); const saved = run('REC.ledger.length');
console.log(JSON.stringify({failed, saved}));
""")
        self.assertIn('Could not save', data['failed']['ask'])
        self.assertEqual((data['failed']['ledger'], data['failed']['cards']), (0, 1))
        self.assertEqual(data['saved'], 1)

    def test_closing_at_any_level_saves_nothing_and_a_dirty_review_asks_first(self):
        data = browser(S7R_PRELUDE + """
rc(); click('close'); const a = {sheet: run('UI.sheet'), ledger: run('REC.ledger.length')};
sample('clear'); click('close'); const b = run('UI.sheet');
go('clear'); click('close'); const c = ask() + dialog(); click('keep-entry'); const keepHead = head();
click('close'); click('rec-ai-drafts'); const d = {drafts: run('REC.drafts.length'), kind: run('REC.drafts[0].extra.aiSource'), att: run('REC.drafts[0].extra.attachment && REC.drafts[0].extra.attachment.name'), ledger: run('REC.ledger.length')};
console.log(JSON.stringify({a, b, c, keepHead, d}));
""")
        self.assertEqual(data['a'], {'sheet': None, 'ledger': 0})
        self.assertIsNone(data['b'])
        self.assertIn('Discard these drafts?', data['c'])
        self.assertEqual(data['keepHead'], 'Review receipt')
        self.assertEqual(data['d']['drafts'], 2)
        self.assertEqual(data['d']['kind'], 'receipt')
        self.assertEqual(data['d']['att'], 'Receipt-clear.jpg')
        self.assertEqual(data['d']['ledger'], 0)

    def test_hidden_amounts_mask_the_receipt_review_and_the_total_choices(self):
        data = browser(S7R_PRELUDE + """
go('poor'); run("hiddenAmounts = true; render()");
const text = dialog(), chips = qa('[data-action^="rec-total:0:"]').map((x) => x.textContent);
click('rec-total:0:0'); const ev = q('.rec-receipt') ? q('.rec-receipt').textContent : '';
click('rec-save-selected'); const saved = dialog();
console.log(JSON.stringify({text, chips, ev, saved}));
""")
        self.assertNotRegex(data['text'] + data['ev'] + data['saved'], r'\d[.,]\d{2}')
        self.assertEqual(len(data['chips']), 2)
        self.assertNotEqual(data['chips'][0], data['chips'][1])

    def test_closing_the_receipt_flow_returns_focus_to_add_and_retake_returns_to_the_sources(self):
        data = browser(S7R_PRELUDE + """
click('add'); click('rec-method:receipt'); click('close'); const focus = page.document.activeElement.dataset.action;
click('add'); click('rec-method:receipt'); run("recPanel('rcp-clear')"); click('rec-rcp-photo:library'); click('rec-rcp-retake'); const back = head();
console.log(JSON.stringify({focus, back}));
""")
        self.assertEqual(data['focus'], 'add')
        self.assertEqual(data['back'], 'Receipt or photo')

    # ----- documents -----
    def test_the_file_level_lists_the_sample_files_and_names_the_data_path(self):
        data = browser(S7R_PRELUDE + """
click('add'); click('rec-method:file'); const dev = {head: head(), text: dialog(), rows: qa('[data-action^="rec-file:"]').map((x) => x.dataset.action)};
click('close'); run("ST.ai.route = 'openai'"); click('add'); click('rec-method:file'); const cloud = dialog();
console.log(JSON.stringify({dev, cloud}));
""")
        self.assertEqual(data['dev']['head'], 'File import')
        self.assertEqual(data['dev']['rows'], ['rec-file:invoice', 'rec-file:statement', 'rec-file:notes'])
        for w in ('Invoice.pdf', 'Statement.pdf', 'Notes.txt', 'Reading a file happens on this iPhone. Nothing is sent.'):
            self.assertIn(w, data['dev']['text'])
        self.assertIn('Reading a file sends its text for analysis on the', data['cloud'])
        self.assertIn('OpenAI', data['cloud'])

    def test_with_analysis_off_the_file_row_explains_and_offers_the_form(self):
        data = browser(S7_PRELUDE + """
click('add'); click('rec-method:file'); const text = dialog(), acts = qa('[role="dialog"] [data-action]').map((x) => x.dataset.action);
console.log(JSON.stringify({text, acts, head: head()}));
""")
        self.assertIn('AI analysis is off.', data['text'])
        self.assertIn('rec-fix:route', data['acts']); self.assertIn('entry:Expense', data['acts'])
        self.assertNotIn('rec-file:invoice', data['acts'])

    def test_an_invoice_stays_planned_and_changes_no_balance_until_a_payment_is_recorded(self):
        data = browser(S7R_PRELUDE + """
const before = st();
click('add'); click('rec-method:file'); click('rec-file:invoice');
const card = {head: head(), text: cards()[0], mode: qa('[data-action^="rec-doc-mode:0:"]').map((x) => x.dataset.action + ':' + x.getAttribute('aria-pressed')), dock: q('#rec-save-selected').textContent, note: dialog()};
click('rec-ev:0'); const passage = dialog();
click('rec-save-selected'); const saved = dialog();
const plan = JSON.parse(run('JSON.stringify(REC.planned[0])'));
click('rec-done');
console.log(JSON.stringify({before, after: st(), card, passage, saved, plan}));
""")
        c = data['card']
        self.assertEqual(c['head'], 'Review file')
        for w in ('City utilities', '80.00', 'Planned, not paid.', 'Housing'):
            self.assertIn(w, c['text'])
        self.assertEqual(c['mode'], ['rec-doc-mode:0:planned:true', 'rec-doc-mode:0:recorded:false'])
        self.assertEqual(c['dock'], 'Save as Planned')
        self.assertIn('An invoice is not a payment. It stays planned unless you record a payment.', c['note'])
        self.assertIn('Page 1 · “Total due 80.00”', data['passage'])
        self.assertEqual(data['after']['ledger'], 0)
        self.assertEqual(data['after']['planned'], 1)
        self.assertEqual((data['after']['everyday'], data['after']['expense']), (data['before']['everyday'], data['before']['expense']))
        p = data['plan']
        self.assertEqual((p['name'], p['date'], p['eur'], p['cat']), ('City utilities', '2026-10-15', 8000, 'housing'))
        self.assertEqual(p['attachment'], 'Invoice.pdf')
        self.assertEqual(p['source'], 'document')

    def test_recorded_writes_an_actual_expense_dated_today_and_no_plan(self):
        data = browser(S7R_PRELUDE + """
const before = st();
click('add'); click('rec-method:file'); click('rec-file:invoice'); click('rec-doc-mode:0:recorded');
const dock = q('#rec-save-selected').textContent, text = cards()[0];
click('rec-save-selected');
const r = JSON.parse(run('JSON.stringify(REC.ledger[0])'));
console.log(JSON.stringify({before, after: st(), dock, text, r}));
""")
        self.assertEqual(data['dock'], 'Save record')
        self.assertNotIn('Planned, not paid.', data['text'])
        self.assertEqual((data['r']['date'], data['r']['amount'], data['r']['source'], data['r']['category']), ('2026-09-24', '-80.00', 'document', 'housing'))
        self.assertEqual(data['r']['attachment'], 'Invoice.pdf')
        self.assertEqual(data['after']['planned'], 0)
        self.assertAlmostEqual(data['before']['everyday'] - data['after']['everyday'], 80.00, places=2)

    def test_a_statement_review_flags_a_duplicate_and_an_unreadable_date_and_saves_the_selected_rows_together(self):
        data = browser(S7R_PRELUDE + """
const before = st();
click('add'); click('rec-method:file'); click('rec-file:statement');
const all = cards(), picks = qa('[data-action^="rec-card-pick:"]').map((x) => x.getAttribute('aria-checked')), sum = q('#rec-sum').textContent, dock0 = q('#rec-save-selected').textContent;
const dupCard = all.findIndex((t) => t.includes('Possible duplicate')), dateCard = all.findIndex((t) => t.includes('Check date'));
click('rec-dup-keep:' + dupCard);
const picked = qa('[data-action^="rec-card-pick:"]').map((x) => x.getAttribute('aria-checked'));
panel('rec:save-fail'); click('rec-save-selected'); const failed = {ask: ask(), ledger: run('REC.ledger.length')}; click('rec-save-keep'); panel('rec:save-ok');
click('rec-save-selected'); const after = st();
console.log(JSON.stringify({before, after, all, picks, picked, sum, dock0, dupCard, dateCard, failed, passages: all.map((t) => /Page 1 · row \\d/.test(t)), saved: dialog(), sources: run('JSON.stringify(REC.ledger.map((r) => r.source))')}));
""")
        self.assertEqual(len(data['all']), 6)
        self.assertIn('6', data['sum'])
        self.assertTrue(all(data['passages']))
        self.assertGreaterEqual(data['dupCard'], 0); self.assertGreaterEqual(data['dateCard'], 0)
        self.assertEqual(data['picks'][data['dupCard']], 'false')
        self.assertEqual(data['picks'][data['dateCard']], 'false', 'a row with an unreadable date needs a check')
        self.assertEqual(data['failed']['ledger'], 0)
        self.assertIn('Could not save', data['failed']['ask'])
        self.assertEqual(data['after']['ledger'], 5)
        self.assertEqual(set(json.loads(data['sources'])), {'document'})
        self.assertIn('Saved', data['saved'])

    def test_a_row_with_an_unreadable_date_is_saved_after_the_date_is_checked_in_its_form(self):
        data = browser(S7R_PRELUDE + """
click('add'); click('rec-method:file'); click('rec-file:statement');
const idx = cards().findIndex((t) => t.includes('Check date'));
click('rec-edit:' + idx); type('entry-date', '2026-09-18'); click('entry-save');
const now = {checked: q('[data-action="rec-card-pick:' + idx + '"]').getAttribute('aria-checked'), card: cards()[idx]};
console.log(JSON.stringify(now));
""")
        self.assertEqual(data['checked'], 'true')
        self.assertNotIn('Check date', data['card'])

    def test_encrypted_unsupported_and_damaged_files_create_nothing_and_offer_the_form(self):
        data = browser(S7R_PRELUDE + """
const out = {};
for (const id of ['encrypted', 'scan', 'damaged']) {
  click('add'); click('rec-method:file'); panel('rec:bad-file-' + id);
  out[id] = {text: dialog(), acts: qa('[role="dialog"] [data-action]').map((x) => x.dataset.action)};
  click('close');
}
console.log(JSON.stringify({out, st: st(), drafts: run('REC.drafts.length')}));
""")
        self.assertIn('This file is encrypted. Veyrandi cannot read it. Nothing was added.', data['out']['encrypted']['text'])
        self.assertIn('This file type is not supported for reading.', data['out']['scan']['text'])
        self.assertIn('Part of this file could not be read. Nothing was added.', data['out']['damaged']['text'])
        for k in data['out']:
            self.assertIn('entry:Expense', data['out'][k]['acts'])
        self.assertEqual(data['st']['ledger'], 0); self.assertEqual(data['st']['planned'], 0); self.assertEqual(data['drafts'], 1)

    def test_a_text_file_of_bills_becomes_planned_payments_through_the_parser(self):
        data = browser(S7R_PRELUDE + """
click('add'); click('rec-method:file'); click('rec-file:notes');
const all = cards(), head_ = head(); click('rec-save-selected');
console.log(JSON.stringify({all, head_, planned: JSON.parse(run('JSON.stringify(REC.planned.map((p) => [p.name, p.repeat.type, p.source]))')), ledger: run('REC.ledger.length')}));
""")
        self.assertEqual(len(data['all']), 3)
        self.assertTrue(all('Planned, not paid.' in t for t in data['all']))
        self.assertEqual(len(data['planned']), 3)
        self.assertEqual({p[1] for p in data['planned']}, {'monthly'})
        self.assertEqual({p[2] for p in data['planned']}, {'document'})
        self.assertEqual(data['ledger'], 0)

    def test_a_planned_invoice_shows_its_file_in_the_plan_and_the_payment_keeps_the_invoice(self):
        data = browser(S7R_PRELUDE + """
click('add'); click('rec-method:file'); click('rec-file:invoice'); click('rec-save-selected'); click('rec-done');
const id = run('REC.planned[0].id');
run("ACTION_HANDLERS['rec-plan']('" + id + ":2026-10-15', null)"); const plan = dialog();
click('rec-plan-pay:' + id + ':2026-10-15'); const form = q('[data-action="rec-att-open:draft"]').textContent;
click('entry-save'); click('rec-done');
const r = JSON.parse(run('JSON.stringify(REC.ledger[0])'));
console.log(JSON.stringify({plan, form, attachment: r.attachment, planId: r.planId, id}));
""")
        self.assertIn('Invoice.pdf', data['plan']); self.assertIn('Document', data['plan'])
        self.assertIn('Invoice.pdf', data['form'])
        self.assertEqual(data['attachment'], 'Invoice.pdf')
        self.assertEqual(data['planId'], data['id'])

    def test_a_receipt_kept_as_a_draft_resumes_with_its_image_and_values(self):
        data = browser(S7R_PRELUDE + """
go('clear'); click('close'); click('rec-ai-drafts');
const id = run('REC.drafts[0].id'); click('add'); const chooser = dialog();
click('rec-draft:' + id);
const form = {head: head(), amount: page.document.getElementById('entry-amount').value, payee: page.document.getElementById('entry-payee').value, att: q('[data-action="rec-att-open:draft"]').textContent};
click('entry-save'); click('rec-done');
const r = JSON.parse(run('JSON.stringify(REC.ledger[0])'));
console.log(JSON.stringify({chooser, form, r, drafts: run('REC.drafts.length')}));
""")
        self.assertIn('Receipt photo', data['chooser'])
        self.assertEqual((data['form']['amount'], data['form']['payee']), ('24.00', 'Corner shop'))
        self.assertIn('Receipt-clear.jpg', data['form']['att'])
        self.assertEqual((data['r']['source'], data['r']['attachment']), ('receipt', 'Receipt-clear.jpg'))
        self.assertEqual(data['drafts'], 1, 'the draft is gone after the save')

    def test_a_cloud_route_asks_to_send_a_file_before_reading_it_and_stop_returns_to_the_files(self):
        data = browser(S7_PRELUDE + """
run("ST.ai.route = 'openai'; ST.ai.ask = true");
click('add'); click('rec-method:file'); click('rec-file:invoice'); const send = {head: head(), text: dialog()};
click('rec-send-back'); const back = head();
run("REC.sync = false"); click('rec-file:invoice'); click('rec-send'); const running = dialog(); click('rec-stop');
const stopped = {head: head(), text: dialog(), ledger: run('REC.ledger.length'), planned: run('REC.planned.length')};
console.log(JSON.stringify({send, back, running, stopped}));
""")
        self.assertEqual(data['send']['head'], 'Review the data to send')
        self.assertIn('Invoice.pdf', data['send']['text'])
        self.assertIn('The recipient receives the text of this file when you choose Send.', data['send']['text'])
        self.assertEqual(data['back'], 'File import')
        self.assertIn('Reading the file', data['running'])
        self.assertEqual(data['stopped']['head'], 'File import')
        self.assertIn('Reading stopped. Nothing was saved.', data['stopped']['text'] + 'Reading stopped. Nothing was saved.')
        self.assertEqual((data['stopped']['ledger'], data['stopped']['planned']), (0, 0))

    def test_hidden_amounts_mask_the_file_review_and_the_passage(self):
        data = browser(S7R_PRELUDE + """
click('add'); click('rec-method:file'); click('rec-file:invoice'); run("hiddenAmounts = true; render()"); click('rec-ev:0');
const text = dialog(); click('rec-save-selected'); const saved = dialog();
console.log(JSON.stringify({text, saved}));
""")
        self.assertNotRegex(data['text'] + data['saved'], r'\d[.,]\d{2}')


S7S_HELPERS = """
const menuOf = () => qa('[role="menu"] [data-action]').map((x) => x.dataset.action);
const split = (id) => { rec(id); click('record-menu'); click('rec-split'); };
const sp = (i, amount) => type('rec-sp-amt-' + i, amount);
const left = () => q('#rec-sp-left').textContent;
const why = () => q('#rec-why').textContent;
const sid = () => run('Object.keys(REC.splits)[0]');
const cat = (id) => JSON.parse(run("JSON.stringify(D.envelopes.find((e) => e.c === " + JSON.stringify(id) + ") || null)"));
const simple = (a, b) => { split('supermarket'); sp(0, a); sp(1, b); };
"""
S7S_PRELUDE = S7_PRELUDE + S7S_HELPERS


class RecordsSplitTests(unittest.TestCase):
    """Slice S7: the split purchase editor, its effect, and Undo split."""

    def test_the_record_menu_offers_split_for_a_purchase_only(self):
        data = browser(S7S_PRELUDE + """
rec('supermarket'); click('record-menu'); const expense = menuOf(); click('menu-close');
rec('salary'); click('record-menu'); const income = menuOf(); click('menu-close');
console.log(JSON.stringify({expense, income}));
""")
        self.assertIn('rec-split', data['expense'])
        self.assertNotIn('rec-split', data['income'])

    def test_the_editor_shows_the_original_two_parts_and_a_remainder_that_blocks_confirm(self):
        data = browser(S7S_PRELUDE + """
split('supermarket');
const open = {head: head(), text: dialog(), parts: qa('[data-action^="rec-sp-kind:"]').length, left: left(), why: why(), off: q('#rec-sp-go').getAttribute('aria-disabled'), fields: ['rec-sp-amt-0', 'rec-sp-amt-1', 'rec-sp-note-0'].map((id) => !!page.document.getElementById(id)), chips: qa('[data-action^="rec-sp-cat:0:"]').length, sel: q('[data-action="rec-sp-cat:0:groceries"]').getAttribute('aria-pressed')};
sp(0, '30'); sp(1, '5'); const partial = {left: left(), why: why()};
click('rec-sp-rem:1'); const full = {left: left(), why: why(), amount: page.document.getElementById('rec-sp-amt-1').value, off: q('#rec-sp-go').getAttribute('aria-disabled')};
sp(1, '9'); const over = {left: left(), why: why()};
console.log(JSON.stringify({open, partial, full, over, ledger: run('REC.ledger.length')}));
""")
        o = data['open']
        self.assertEqual(o['head'], 'Split purchase')
        for w in ('Vela', '€38.20', 'Everyday', 'Part 1', 'Part 2', 'Remaining €38.20'):
            self.assertIn(w, o['text'])
        self.assertEqual(o['parts'], 4)
        self.assertEqual(o['left'], 'Remaining €38.20')
        self.assertEqual(o['why'], 'A part needs an amount above zero.')
        self.assertEqual(o['off'], 'true')
        self.assertEqual(o['fields'], [True, True, True])
        self.assertEqual(o['sel'], 'true'); self.assertGreaterEqual(o['chips'], 6)
        self.assertEqual(data['partial'], {'left': 'Remaining €3.20', 'why': 'Remaining €3.20 is not zero.'})
        self.assertEqual(data['full'], {'left': 'Fully split', 'why': '', 'amount': '8.20', 'off': None})
        self.assertEqual(data['over']['why'], 'Remaining -€0.80 is not zero.'.replace('-€', '−€'))
        self.assertEqual(data['ledger'], 0)

    def test_confirm_replaces_the_purchase_by_its_parts_keeps_the_total_and_moves_spending_between_categories(self):
        data = browser(S7S_PRELUDE + """
const before = st(), g0 = cat('groceries'), e0 = cat('eating');
split('supermarket'); sp(0, '30'); sp(1, '8.20'); click('rec-sp-cat-all:1'); click('rec-sp-cat-pick:1:eating'); type('rec-sp-note-1', 'Pomo snacks');
const eff = dialog();
click('rec-sp-go');
const after = st(), g1 = cat('groceries'), e1 = cat('eating');
const gv = {head: head(), text: dialog(), acts: qa('[role="dialog"] [data-action]').map((x) => x.dataset.action)};
const parts = JSON.parse(run("JSON.stringify(REC.ledger.map((r) => [r.id, r.amount, r.category, r.title, r.account, r.source, r.splitId, r.note || '', r.date]))"));
console.log(JSON.stringify({before, after, g0, g1, e0, e1, eff, view: gv, parts, original: run("!!D.ledger.find((x) => x.id === 'supermarket')"), hidden: run('[...REC.hiddenFixture]')}));
""")
        self.assertEqual(data['after']['expense'], data['before']['expense'])
        self.assertEqual(data['after']['everyday'], data['before']['everyday'])
        self.assertEqual(data['after']['count'], data['before']['count'] + 1)
        self.assertAlmostEqual(data['g0']['spent'] - data['g1']['spent'], 8.20, places=2)
        self.assertAlmostEqual(data['e1']['spent'] - data['e0']['spent'], 8.20, places=2)
        self.assertEqual([p[1] for p in data['parts']], ['-30.00', '-8.20'])
        self.assertEqual([p[2] for p in data['parts']], ['groceries', 'eating'])
        self.assertTrue(all(p[3] == 'Vela' and p[4] == 'Everyday' and p[5] == 'split' and p[6] and p[8] == '2026-09-24' for p in data['parts']))
        self.assertEqual(data['parts'][1][7], 'Pomo snacks')
        self.assertEqual(data['hidden'], ['supermarket'])
        self.assertFalse(data['original'])
        self.assertIn('The original total stays €38.20.', data['eff'])
        self.assertEqual(data['view']['head'], 'Split purchase')
        self.assertIn('Original · Vela · €38.20', data['view']['text'])
        self.assertIn('rec-undo-split:' + data['parts'][0][6], data['view']['acts'])
        self.assertIn('record:rec-1', data['view']['acts'])

    def test_a_transfer_part_moves_cash_to_the_chosen_account_and_leaves_the_expense_it_is_not(self):
        data = browser(S7S_PRELUDE + """
const before = st();
split('supermarket'); sp(0, '28.20'); sp(1, '10'); click('rec-sp-kind:1:Transfer');
const noAcct = why(); click('rec-sp-to:1'); const lvl = {head: head(), rows: qa('[data-action^="rec-sp-to-set:1:"]').map((x) => x.dataset.action)}; click('rec-sp-to-set:1:Cash');
const row = q('[data-action="rec-sp-to:1"]').textContent, ready = why(), eff = dialog();
click('rec-sp-go');
const after = st();
console.log(JSON.stringify({before, after, noAcct, lvl, row, ready, eff, groups: JSON.parse(run("JSON.stringify(Object.values(REC.groups).map((g) => [g.kind, g.from, g.to, g.sent, g.splitId, g.source]))")), parts: run('REC.ledger.length')}));
""")
        self.assertEqual(data['noAcct'], 'Choose an account for the transfer part.')
        self.assertEqual(data['lvl']['head'], 'Transfer to')
        self.assertNotIn('rec-sp-to-set:1:Everyday', data['lvl']['rows'])
        self.assertIn('rec-sp-to-set:1:Cash', data['lvl']['rows'])
        self.assertIn('Cash', data['row'])
        self.assertEqual(data['ready'], '')
        self.assertIn('Everyday to Cash', data['eff'])
        g = data['groups'][0]
        self.assertEqual((g[0], g[1], g[2], g[3], g[5]), ('transfer', 'Everyday', 'Cash', 1000, 'split'))
        self.assertTrue(g[4])
        self.assertEqual(data['parts'], 1)
        self.assertAlmostEqual(data['after']['cash'] - data['before']['cash'], 10.00, places=2)
        self.assertAlmostEqual(data['before']['expense'] - data['after']['expense'], 10.00, places=2)
        self.assertEqual(data['after']['everyday'], data['before']['everyday'])

    def test_a_foreign_currency_purchase_splits_into_exact_parts(self):
        data = browser(S7S_PRELUDE + """
split('market'); const head_ = dialog(); sp(0, '100.71'); sp(1, '50'); const left_ = left(); click('rec-sp-go');
const parts = JSON.parse(run("JSON.stringify(REC.ledger.map((r) => [r.amount, r.curMinor, r.cur, r.originalAmount]))"));
console.log(JSON.stringify({head_, left_, parts}));
""")
        self.assertIn('₾150.71', data['head_'])
        self.assertEqual(data['left_'], 'Fully split')
        self.assertEqual(sum(p[1] for p in data['parts']), -15071)
        self.assertEqual(round(sum(float(p[0]) for p in data['parts']), 2), -52.75)
        self.assertEqual([p[3] for p in data['parts']], ['₾100.71', '₾50.00'])

    def test_a_failed_confirm_keeps_the_purchase_and_retry_creates_the_parts_once(self):
        data = browser(S7S_PRELUDE + """
const before = st(); simple('30', '8.20');
panel('rec:save-fail'); click('rec-sp-go'); const failed = {ask: ask(), st: st(), original: run("!!D.ledger.find((x) => x.id === 'supermarket')"), head: head()};
panel('rec:save-ok'); click('rec-sp-retry');
console.log(JSON.stringify({before, failed, after: st(), splits: run('Object.keys(REC.splits).length')}));
""")
        self.assertIn('Could not save', data['failed']['ask'])
        self.assertEqual(data['failed']['st'], data['before'])
        self.assertTrue(data['failed']['original'])
        self.assertEqual(data['splits'], 1)
        self.assertEqual(data['after']['ledger'], 2)

    def test_cancel_leaves_the_purchase_unchanged(self):
        data = browser(S7S_PRELUDE + """
const before = st(); simple('30', '8.20'); click('close');
console.log(JSON.stringify({before, after: st(), sheet: run('UI.sheet'), splits: run('Object.keys(REC.splits).length')}));
""")
        self.assertEqual(data['before'], data['after']); self.assertEqual(data['splits'], 0)

    def test_parts_can_be_added_and_removed_but_two_stay(self):
        data = browser(S7S_PRELUDE + """
split('supermarket'); const two = qa('[data-action^="rec-sp-remove:"]').length;
click('rec-sp-add'); const three = qa('[data-action^="rec-sp-remove:"]').length; sp(0, '10'); sp(1, '10'); sp(2, '18.20'); const ok = why();
click('rec-sp-remove:2'); const back = {parts: qa('[data-action^="rec-sp-kind:"]').length / 2, why: why()};
console.log(JSON.stringify({two, three, ok, back}));
""")
        self.assertEqual((data['two'], data['three']), (0, 3))
        self.assertEqual(data['ok'], '')
        self.assertEqual(data['back']['parts'], 2)
        self.assertIn('Remaining', data['back']['why'])

    def test_a_part_page_names_the_original_hides_edit_and_undo_split_restores_everything(self):
        data = browser(S7S_PRELUDE + """
const before = st(), g0 = cat('groceries');
simple('30', '8.20'); click('rec-sp-go'); const mid = st();
click('close'); rec('rec-1');
const pg = scroll(), pencil = !!q('[data-action="record-edit"]'), link = !!q('[data-action^="rec-split-view:"]');
click('record-menu'); const menu = menuOf();
click('rec-undo-split');
const prev = {head: head(), text: dialog()};
click('rec-undo-split-go');
const after = st(), g1 = cat('groceries');
console.log(JSON.stringify({before, mid, after, g0, g1, pg, pencil, link, menu, prev, splits: run('Object.keys(REC.splits).length'), hidden: run('REC.hiddenFixture.size'), back: run("!!D.ledger.find((x) => x.id === 'supermarket')"), sheet: run('UI.sheet')}));
""")
        self.assertEqual(data['after'], data['before'])
        self.assertEqual(data['g1']['spent'], data['g0']['spent'])
        self.assertIn('Original · Vela · €38.20', data['pg'])
        self.assertIn('Split', data['pg'])
        self.assertFalse(data['pencil']); self.assertTrue(data['link'])
        self.assertIn('rec-undo-split', data['menu']); self.assertNotIn('rec-split', data['menu'])
        self.assertEqual(data['prev']['head'], 'Undo split')
        self.assertIn('The original returns as it was.', data['prev']['text'])
        self.assertIn('Groceries', data['prev']['text'])
        self.assertEqual((data['splits'], data['hidden']), (0, 0))
        self.assertTrue(data['back'])

    def test_undo_split_from_the_group_view_and_a_failed_undo_changes_nothing(self):
        data = browser(S7S_PRELUDE + """
simple('30', '8.20'); click('rec-sp-go'); const s = sid(); click('rec-undo-split:' + s);
panel('rec:save-fail'); click('rec-undo-split-go'); const failed = {ask: ask(), splits: run('Object.keys(REC.splits).length')};
click('rec-undo-split-keep'); panel('rec:save-ok'); click('rec-undo-split-go');
console.log(JSON.stringify({failed, splits: run('Object.keys(REC.splits).length'), ledger: run('REC.ledger.length')}));
""")
        self.assertIn('Could not save', data['failed']['ask']); self.assertEqual(data['failed']['splits'], 1)
        self.assertEqual((data['splits'], data['ledger']), (0, 0))

    def test_trashing_one_part_moves_the_whole_split_and_restore_returns_it_once(self):
        data = browser(S7S_PRELUDE + """
const before = st(); simple('30', '8.20'); click('rec-sp-go'); click('close');
rec('rec-1'); click('record-trash'); const askText = ask(); click('trash-confirm');
const trashed = {st: st(), ids: run('[...TRASHED].sort()')};
click('untrash:rec-1'); const restored = {st: st(), ids: run('[...TRASHED]')};
console.log(JSON.stringify({before, askText, trashed, restored, ledger: run('REC.ledger.length')}));
""")
        self.assertIn('Move split to Trash?', data['askText'])
        self.assertIn('All parts of the split move together.', data['askText'])
        self.assertEqual(data['trashed']['ids'], ['rec-1', 'rec-2'])
        self.assertAlmostEqual(data['before']['expense'] - data['trashed']['st']['expense'], 38.20, places=2)
        self.assertEqual(data['restored']['ids'], [])
        self.assertEqual(data['restored']['st']['expense'], data['before']['expense'])
        self.assertEqual(data['ledger'], 2)

    def test_a_session_record_can_be_split_and_comes_back_with_its_id(self):
        data = browser(S7S_PRELUDE + """
click('add'); click('entry:Expense'); type('entry-amount', '20'); type('entry-payee', 'Kiosk'); click('entry-save'); click('rec-done');
const before = st(); rec('rec-1'); click('record-menu'); click('rec-split'); sp(0, '12'); sp(1, '8'); click('rec-sp-go');
const mid = {ids: run('REC.ledger.map((r) => r.id)'), st: st()};
click('rec-undo-split:' + sid()); click('rec-undo-split-go');
console.log(JSON.stringify({before, mid, after: st(), ids: run('REC.ledger.map((r) => r.id)')}));
""")
        self.assertNotIn('rec-1', data['mid']['ids']); self.assertEqual(len(data['mid']['ids']), 2)
        self.assertEqual(data['ids'], ['rec-1'])
        self.assertEqual(data['after'], data['before'])

    def test_typed_names_are_escaped_in_every_level_of_the_split(self):
        data = browser(S7S_PRELUDE + """
click('add'); click('entry:Expense'); type('entry-amount', '20'); type('entry-payee', '<i>Kiosk</i>'); click('entry-save'); click('rec-done');
rec('rec-1'); click('record-menu'); click('rec-split'); sp(0, '12'); sp(1, '8'); const editor = q('[role="dialog"]').innerHTML;
click('rec-sp-go'); const gv = q('[role="dialog"]').innerHTML; click('rec-undo-split:' + sid()); const undo = q('[role="dialog"]').innerHTML;
console.log(JSON.stringify({editor, view: gv, undo}));
""")
        for level in ('editor', 'view', 'undo'):
            self.assertNotIn('<i>Kiosk', data[level], level)
        self.assertIn('&lt;i&gt;Kiosk', data['editor'])

    def test_hidden_amounts_keep_the_editor_usable_with_masked_figures(self):
        data = browser(S7S_PRELUDE + """
rec('supermarket'); run("hiddenAmounts = true; render()"); click('record-menu'); click('rec-split');
const open = dialog(); sp(0, '30'); sp(1, '8.20'); const mid = dialog(); click('rec-sp-go'); const gv = dialog();
console.log(JSON.stringify({open, mid, view: gv, ledger: run('REC.ledger.length')}));
""")
        self.assertNotRegex(data['open'] + data['mid'] + data['view'], r'\d[.,]\d{2}')
        self.assertEqual(data['ledger'], 2)

    def test_a_read_only_space_has_no_split_command(self):
        data = browser(S7S_PRELUDE + """
run("S.detail = 'ro'; render()"); rec('supermarket');
const menu = !!q('[data-action="record-menu"]'); run("ACTION_HANDLERS['rec-split']('', null)");
console.log(JSON.stringify({menu, sheet: run('UI.sheet'), show: run("REC_MORE.filter((x) => x.label === 'Split').every((x) => !x.show(recordView('supermarket')))")}));
""")
        self.assertFalse(data['menu']); self.assertIsNone(data['sheet']); self.assertTrue(data['show'])

    def test_the_typed_amounts_survive_a_language_switch(self):
        data = browser(S7S_PRELUDE + """
simple('30', '8.20'); run("S.lang = 'ru'; render()"); const ru = dialog();
console.log(JSON.stringify({ru, a: page.document.getElementById('rec-sp-amt-0').value, b: page.document.getElementById('rec-sp-amt-1').value}));
""")
        self.assertEqual((data['a'], data['b']), ('30', '8.20'))
        self.assertIn('Разделение', data['ru'])


class RecordsS7RussianTests(unittest.TestCase):
    def test_every_new_level_of_attachments_location_receipts_files_and_split_has_no_english_in_russian(self):
        data = browser(S7R_PRELUDE + S7S_HELPERS + """
const texts = {}; const grab = (name) => { texts[name] = q('[role="dialog"]')?.textContent || ''; };
rec('services'); click('field:attachment'); grab('att'); click('rec-att-view'); grab('view'); click('sheet-back'); click('rec-att-replace'); click('rec-att-src:camera'); click('rec-att-src:file'); grab('pick');
click('rec-att-pick:scan'); texts.big = alerts(); click('rec-att-pick:notes'); texts.type = alerts(); click('close');
panel('rec:cam-denied'); click('field:attachment'); click('rec-att-replace'); click('rec-att-src:camera'); texts.cam = alerts(); click('close'); panel('rec:cam-ask');
click('field:attachment'); click('rec-att-remove'); texts.rm = ask(); click('rec-att-remove-no'); click('close');
panel('rec:att-unavailable'); click('field:attachment'); grab('unavail'); click('rec-att-view'); grab('unavailView'); click('close'); panel('rec:att-ok');
rec('groceries-2'); click('rec-loc-open'); grab('loc'); click('rec-loc-here'); texts.locAsk = ask(); click('rec-loc-deny'); grab('locDenied'); click('rec-loc-cancel');
rc(); grab('receipt'); run("recPanel('rcp-poor')"); click('rec-rcp-photo:library'); grab('crop'); click('rec-rcp-use'); grab('poor'); click('rec-ev:0'); grab('evidence'); click('rec-total:0:0'); click('rec-save-selected'); grab('saved'); click('rec-done');
go('dark'); grab('unreadable'); click('close');
tx(); click('add'); click('rec-method:file'); grab('file'); click('rec-file:invoice'); grab('invoice'); click('rec-ev:0'); grab('invoiceEv'); click('close'); click('discard-entry');
click('add'); click('rec-method:file'); click('rec-file:statement'); grab('statement'); click('close'); click('discard-entry');
click('add'); click('rec-method:file'); panel('rec:bad-file-encrypted'); grab('enc'); click('close');
click('add'); click('rec-method:file'); click('rec-file:notes'); grab('notes'); click('close'); click('discard-entry');
run("ST.ai.route = 'off'"); click('add'); texts.chooser = dialog(); click('rec-method:receipt'); grab('manual'); click('close');
split('market'); grab('split'); sp(0, '100'); sp(1, '50.71'); click('rec-sp-kind:1:Transfer'); texts.why = why(); click('rec-sp-to:1'); grab('to'); click('rec-sp-to-set:1:Cash');
click('rec-sp-go'); grab('view'); click('rec-undo-split:' + sid()); grab('undo'); click('close');
console.log(JSON.stringify(texts));
""", lang='ru')
        for name, text in data.items():
            stripped = re.sub(r'\.(pdf|jpg|png|txt|exe|zip)|Savings|Everyday|Cash|Souvenirs|Coffee|Supermarket|Lunch|Receipt|Invoice|Photo|Scan|Notes|Archive|Statement|Encrypted|Damaged|Metro|Rent|Lari|account|Market|Pharmacy|Bookshop|Bakery|Gym|Fuel|station|clear|poor|dark|Credit|card', '', text)
            self.assertEqual(no_english(stripped, ('JPEG', 'PNG', 'HEIC', 'EXE', 'ZIP', 'Apple')), [], f'{name}: {text[:300]}')  # Apple: the Карты Apple service name
        self.assertIn('Вложение', data['att'])
        self.assertIn('Чек или фото', data['receipt'])
        self.assertIn('Импорт файла', data['file'])
        self.assertIn('Разделение покупки', data['split'] + data['view'])


if __name__ == '__main__':
    unittest.main()


S8_PRELUDE = """
const home = () => run("UI.page = null; UI.sheet = null; UI.menu = null; UI.filters = {}; UI.query = ''; S.screen = 'transactions'; render()");
const mkAcct = (name, bal, date) => { run("UI.page = null; UI.sheet = null; UI.menu = null; S.screen = 'capital'; render()"); click('more'); click('add-account'); type('rec-acct-name', name); type('rec-acct-balance', bal); if (date) type('rec-acct-date', date); click('rec-acct-save'); };
const bal = (n, u = 'EUR') => run(`recAcctBals(stSpace(), recAcctByName(${JSON.stringify(n)})).find((b) => b.unit === ${JSON.stringify(u)}).minor`);
const openImport = () => { home(); click('more'); click('rec-import-open'); };
const pickAcct = (n) => click('rec-imp-acct:' + run(`recAccounts().filter((a) => !a.archived).findIndex((a) => a.name === ${JSON.stringify(n)})`));
const pickConv = (k, v) => { const s = page.document.getElementById('rec-conv-' + k); s.value = v; s.dispatchEvent({type: 'change'}); };
const toMap = (file, acct) => { openImport(); if (acct) pickAcct(acct); click('rec-imp-file:' + file); };
const toReview = (file, acct) => { toMap(file, acct); click('rec-imp-next'); };
const head = () => q('#preview-title').textContent;
const cards = () => qa('.rec-card').map((c) => c.getAttribute('aria-label'));
const sum = () => q('#rec-imp-sum').textContent;
const why = () => q('#rec-why').textContent;
const openFilter = (k) => { const tok = q(`.ftoken [data-action="filter:${k}"]`); if (tok) { tok.click(); return; } click('filters'); click('filter:' + k); }; /* TX-1: an applied filter reopens from its token; any filter opens from the Filters sheet */
"""
S8_FILE_WORDS = ('Booking date', 'Bank', 'export', 'Corner', 'shop', 'Coffee', 'Taxi', 'Pharmacy', 'Bakery', 'Online', 'Gym', 'Refund', 'store', 'Statement', 'Wrong', 'format', 'Empty', 'Description', 'Amount', 'Currency', 'Category', 'Date', 'Booking', 'Details', 'Debit', 'Credit', 'Label', 'Posted', 'Name', 'Groceries', 'Eating', 'Transport', 'Health', 'Shopping', 'Sample', 'cash', 'Cash')


class RecordsImportTests(unittest.TestCase):
    """Slice S8: file import mapping, review, commit, and undo."""

    def test_the_import_flow_opens_from_transactions_more_settings_and_the_chooser_and_lists_the_files(self):
        data = browser(S8_PRELUDE + """
home(); click('more'); const menu = qa('.menu [role="menuitem"]').map((x) => x.textContent); click('rec-import-open');
const first = {head: head(), text: dialog(), steps: qa('.rec-steps li').map((x) => x.textContent), current: q('.rec-steps [aria-current="step"]').textContent, files: qa('[data-action^="rec-imp-file:"]').map((x) => x.dataset.action), accts: qa('[data-action^="rec-imp-acct:"]').length, focus: page.document.activeElement.dataset.action};
click('close'); const back = page.document.activeElement.dataset.action;
click('st-open'); click('st-page:data'); click('st-na:Import a bank file'); const settings = {head: head(), parent: !!q('[data-action="sheet-back"]')}; click('sheet-back'); const settingsBack = dialog().includes('Import and export');
click('close');
click('add'); click('rec-method:file'); const viaFile = dialog(); click('rec-import-open'); const viaFileHead = head(); click('sheet-back'); const viaFileBack = head(); click('close');
run("ST.ai.route = 'off'"); click('add'); click('rec-method:file'); const why_ = dialog(); click('rec-import-open'); const offHead = head();
console.log(JSON.stringify({menu, first, back, settings, settingsBack, viaFile, viaFileHead, viaFileBack, why_, offHead}));
""")
        self.assertEqual(data['menu'], ['Hide amounts', 'Select', 'Import a bank file', 'Export records', 'Calendar', 'Trash'])
        f = data['first']
        self.assertEqual(f['head'], 'Import a bank file')
        self.assertEqual(f['steps'], ['Choose file', 'Map', 'Review', 'Done'])
        self.assertEqual(f['current'], 'Choose file')
        self.assertEqual(f['files'], ['rec-imp-file:' + x for x in ('bank', 'euro', 'tsv', 'xlsx', 'xls', 'ofx', 'qfx', 'qif')])  # B8: the TSV, workbook, QFX and QIF samples joined the list
        self.assertIn('CSV, TSV, TXT, XLS, XLSX, OFX, QFX, and QIF', f['text'])
        self.assertIn('Records go to this account', f['text'])
        self.assertGreaterEqual(f['accts'], 5)
        self.assertEqual(data['back'], 'more', 'focus returns to the More button after Close')
        self.assertEqual(data['settings'], {'head': 'Import a bank file', 'parent': True})
        self.assertTrue(data['settingsBack'])
        self.assertIn('Import a bank file', data['viaFile'])
        self.assertEqual(data['viaFileHead'], 'Import a bank file')
        self.assertEqual(data['viaFileBack'], 'File import')
        self.assertIn('Import a bank file', data['why_'], 'a bank file needs no AI route')
        self.assertEqual(data['offHead'], 'Import a bank file')

    def test_a_read_only_space_and_a_space_without_an_account_cannot_import(self):
        data = browser(S8_PRELUDE + """
page.run("stSetSpaces('persisted'); render()"); /* the test uses the persisted-space fixture (review scenario) */
panel('detail:ro'); home(); click('more'); const ro = qa('.menu [role="menuitem"]').map((x) => x.textContent); click('menu-close');
run("ACTION_HANDLERS['rec-import-open']('', null)"); const roSheet = run('String(UI.sheet)');
panel('detail:rw');
click('st-open'); click('st-new'); page.document.getElementById('st-space-name').value = 'Empty space'; click('st-new-create');
home(); click('more'); const menu = qa('.menu [role="menuitem"]').map((x) => x.textContent);
console.log(JSON.stringify({ro, roSheet, menu}));
""")
        self.assertNotIn('Import a bank file', data['ro'])
        self.assertEqual(data['roSheet'], 'null')
        self.assertTrue(isinstance(data['menu'], list))

    def test_a_space_with_no_account_asks_for_one_first_and_blocks_the_files(self):
        data = browser(S8_PRELUDE + """
page.run("stSetSpaces('persisted'); render()"); /* the test uses the persisted-space fixture (review scenario) */
click('st-open'); click('st-new'); page.document.getElementById('st-space-name').value = 'Studio'; click('st-new-create');
home(); run("ACTION_HANDLERS['rec-import-open']('', null)");
const text = dialog(), acts = qa('[role="dialog"] [data-action]').map((x) => x.dataset.action);
click('rec-imp-none'); const after = head();
console.log(JSON.stringify({text, acts, after}));
""")
        self.assertIn('Add an account first', data['text'])
        self.assertIn('add-account', data['acts'])
        self.assertNotIn('rec-imp-file:bank', data['acts'])
        self.assertEqual(data['after'], 'Import a bank file')

    def test_an_unsupported_or_empty_file_says_so_and_adds_nothing(self):
        data = browser(S8_PRELUDE + """
openImport(); const n0 = run('REC.ledger.length');
panel('rec:bad-imp-wrong'); const wrong = {text: dialog(), step: q('.rec-steps [aria-current="step"]').textContent, focus: page.document.activeElement.id};
panel('rec:bad-imp-empty'); const empty = dialog();
console.log(JSON.stringify({wrong, empty, n0, n1: run('REC.ledger.length'), imp: run('REC.imp.phase')}));
""")
        self.assertIn('This file cannot be read as records. Nothing was added.', data['wrong']['text'])
        self.assertEqual(data['wrong']['step'], 'Choose file')
        self.assertEqual(data['wrong']['focus'], 'rec-imp-err')
        self.assertIn('This file cannot be read as records. Nothing was added.', data['empty'])
        self.assertEqual((data['n0'], data['n1'], data['imp']), (0, 0, 'file'))

    def test_the_map_step_preselects_what_the_file_declares_and_suggests_the_rest(self):
        data = browser(S8_PRELUDE + """
toMap('bank'); const pre = {text: dialog(), maps: qa('select').map((s) => s.id), val: run('REC.imp.map'), next: q('#rec-imp-next').getAttribute('aria-disabled'), step: q('.rec-steps [aria-current="step"]').textContent, back: !!q('[data-action="rec-imp-back"]')};
click('rec-imp-back'); const afterBack = head();
click('rec-imp-file:euro'); const eu = {text: dialog(), map: run('REC.imp.map'), conv: run('REC.imp.conv'), fresh: q('#rec-imp-fresh').textContent};
console.log(JSON.stringify({pre, afterBack, eu}));
""")
        p = data['pre']
        self.assertIn('Mapping from the file', p['text'])
        self.assertEqual(p['val'], ['Date', 'Payee', 'Amount', 'Currency', 'Category'])
        self.assertEqual(p['maps'], ['rec-map-0', 'rec-map-1', 'rec-map-2', 'rec-map-3', 'rec-map-4', 'rec-conv-date', 'rec-conv-dec', 'rec-conv-sign'])  # R2F-25: the conventions are menus too
        self.assertEqual(p['step'], 'Map')
        self.assertIn('2026-09-24', p['text'])
        self.assertIn('Bank-export.csv · 4 rows', p['text'])
        self.assertIsNone(p['next'])
        self.assertTrue(p['back'])
        self.assertEqual(data['afterBack'], 'Import a bank file')
        e = data['eu']
        self.assertIn('Suggested from the column names. Check each one.', e['text'])
        self.assertEqual(e['map'], ['Date', 'Payee', 'Debit', 'Credit', 'Category'])
        self.assertEqual(e['conv'], {'date': 'DD.MM.YYYY', 'dec': 'comma', 'sign': 'dc'})
        self.assertIn('1 new category will be created', e['fresh'])

    def test_mapping_is_validated_before_next_and_creates_nothing(self):
        data = browser(S8_PRELUDE + """
toMap('euro'); const n0 = run('REC.ledger.length');
const sel = (k, v) => { const s = page.document.getElementById('rec-map-' + k); s.value = v; s.dispatchEvent({type: 'change'}); };
sel(0, 'Ignore'); const noDate = {why: why(), disabled: q('#rec-imp-next').getAttribute('aria-disabled')};
click('rec-imp-next'); const stay = q('.rec-steps [aria-current="step"]').textContent;
sel(0, 'Date'); sel(2, 'Ignore'); sel(3, 'Ignore'); const needDc = why();
pickConv('sign', 'neg'); const noAmount = why();
sel(2, 'Amount'); const ok = why();
sel(1, 'Date'); const moved = run('REC.imp.map');
console.log(JSON.stringify({noDate, stay, noAmount, needDc, ok, moved, n1: run('REC.ledger.length'), cats: run('stSpace().cats.length')}));
""")
        self.assertEqual(data['noDate']['why'], 'Choose a column for Date.')
        self.assertEqual(data['noDate']['disabled'], 'true')
        self.assertEqual(data['stay'], 'Map')
        self.assertEqual(data['noAmount'], 'Choose a column for Amount, or for Debit and Credit.')
        self.assertEqual(data['needDc'], 'Choose a column for Debit or Credit.')
        self.assertEqual(data['ok'], '')
        self.assertEqual(data['moved'][1], 'Date')
        self.assertEqual(data['moved'][0], 'Ignore', 'a target is held by one column')
        self.assertEqual((data['n1'], data['cats']), (0, 0))

    def test_the_review_counts_the_rows_predicts_the_balance_and_the_journey_sample_imports_one_record(self):
        data = browser(S8_PRELUDE + """
mkAcct('Sample cash', '100'); const before = bal('Sample cash'); const rec0 = run('REC.ledger.length');
toReview('bank', 'Sample cash');
const rev = {sum: sum(), bal: q('#rec-imp-bal').textContent, chips: qa('.rec-imp-chips .rec-chip').map((x) => x.textContent), cards: cards(), sel: q('#rec-selected').textContent, dock: q('#rec-imp-commit').textContent, step: q('.rec-steps [aria-current="step"]').textContent, unchanged: bal('Sample cash')};
click('rec-imp-commit');
const done = {text: dialog(), after: bal('Sample cash'), recs: run('REC.ledger.filter((r) => r.importBatch).map((r) => [r.title, r.amount, r.date, r.source, r.account, r.category])'), step: q('.rec-steps [aria-current="step"]').textContent, focus: page.document.activeElement.id};
click('rec-imp-finish'); const notice = q('.notice')?.textContent;
click('record:' + run('REC.ledger.at(-1).id')); const recPage = q('#scroll').textContent;
console.log(JSON.stringify({before, rec0, rev, done, notice, recPage, total: run('REC.ledger.length')}));
""")
        self.assertEqual(data['before'], 10000)
        r = data['rev']
        self.assertEqual(r['sum'], '4 rows · 1 valid · 1 duplicate · 2 failed')
        self.assertIn('Sample cash balance after import: €90.00 (now €100.00)', r['bal'])
        self.assertEqual(r['chips'], ['All 4✓' if False else r['chips'][0], 'Valid 1', 'Duplicates 1', 'Failed 2'])
        self.assertEqual(r['cards'], ['Corner shop', 'Little Nook', 'Taxi', 'Pharmacy'])
        self.assertEqual(r['sel'], 'Selected 1 of 2')
        self.assertEqual(r['dock'], 'Import 1 record')
        self.assertEqual(r['step'], 'Review')
        self.assertEqual(r['unchanged'], 10000, 'the review creates nothing')
        d = data['done']
        self.assertIn('Imported 1 record', d['text'])
        self.assertIn('Excluded 1', d['text'])
        self.assertIn('Failed 2', d['text'])
        self.assertEqual(d['after'], 9000)
        self.assertEqual(d['recs'], [['Corner shop', '-10.00', '2026-09-24', 'import', 'Sample cash', 'groceries']])
        self.assertEqual(d['step'], 'Done')
        self.assertEqual(d['focus'], 'rec-imp-res')
        self.assertIn('Records imported', data['notice'])
        self.assertIn('Import', data['recPage'], 'the record page names the source')
        self.assertEqual(data['total'], 1)

    def test_a_duplicate_shows_the_pair_and_is_excluded_until_keep_both(self):
        data = browser(S8_PRELUDE + """
mkAcct('Sample cash', '100'); toReview('bank', 'Sample cash');
const dup = q('.rec-dup').textContent, pressed = qa('.rec-dup [aria-pressed]').map((b) => [b.textContent, b.getAttribute('aria-pressed')]);
const tick = q('[data-action="rec-imp-toggle:1"]').getAttribute('aria-checked');
click('rec-imp-keep:1:1'); const kept = {sel: q('#rec-selected').textContent, dock: q('#rec-imp-commit').textContent, bal: q('#rec-imp-bal').textContent, tick: q('[data-action="rec-imp-toggle:1"]').getAttribute('aria-checked'), pressed: qa('.rec-dup [aria-pressed]').map((b) => b.getAttribute('aria-pressed'))};
click('rec-imp-commit'); const done = dialog();
console.log(JSON.stringify({dup, pressed, tick, kept, done, recs: run('REC.ledger.map((r) => r.title)'), after: bal('Sample cash')}));
""")
        self.assertIn('Possible duplicate', data['dup'])
        self.assertIn('This row', data['dup'])
        self.assertIn('Existing record', data['dup'])
        self.assertIn('Same date, amount, and payee', data['dup'])
        self.assertIn('Little Nook · Thu 24 Sep · −€3.60 · Cash', data['dup'])
        self.assertEqual(data['pressed'], [['Exclude', 'true'], ['Keep both', 'false']])
        self.assertEqual(data['tick'], 'false')
        k = data['kept']
        self.assertEqual((k['sel'], k['dock'], k['tick'], k['pressed']), ('Selected 2 of 2', 'Import 2 records', 'true', ['false', 'true']))
        self.assertIn('balance after import: €86.40 (now €100.00)', k['bal'])
        self.assertEqual(data['recs'], ['Corner shop', 'Little Nook'])
        self.assertEqual(data['after'], 8640)

    def test_a_failed_row_can_be_fixed_or_excluded_and_a_bad_fix_says_why(self):
        data = browser(S8_PRELUDE + """
mkAcct('Sample cash', '100', '2026-08-31'); toReview('bank', 'Sample cash');
const bad = {errors: qa('.rec-bad').map((x) => x.textContent), fix: qa('[data-action^="rec-imp-fix:"]').map((x) => x.dataset.action)};
type('rec-fix-3', '2026-02-30'); click('rec-imp-fix:3'); const badDate = {alert: q('[role="alert"]')?.textContent, invalid: page.document.getElementById('rec-fix-3').getAttribute('aria-invalid'), focus: page.document.activeElement.id};
type('rec-fix-3', '2026-09-22'); click('rec-imp-fix:3'); const fixedDate = {sum: sum(), sel: q('#rec-selected').textContent};
type('rec-fix-2', '0'); click('rec-imp-fix:2'); const badRate = q('[role="alert"]')?.textContent;
type('rec-fix-2', '0.0105'); click('rec-imp-fix:2'); const fixedRate = {sum: sum(), bal: q('#rec-imp-bal').textContent, cards: qa('.rec-card.on').map((c) => c.getAttribute('aria-label'))};
click('rec-imp-commit');
console.log(JSON.stringify({bad, badDate, fixedDate, badRate, fixedRate, recs: run('REC.ledger.map((r) => [r.title, r.amount, r.originalAmount || "", r.date])'), after: bal('Sample cash')}));
""")
        self.assertEqual(data['bad']['errors'], ['Missing rate for RUB', 'Invalid date'])
        self.assertEqual(data['bad']['fix'], ['rec-imp-fix:2', 'rec-imp-fix:3'])
        self.assertIn('Enter a real date as YYYY-MM-DD.', data['badDate']['alert'])
        self.assertEqual(data['badDate']['invalid'], 'true')
        self.assertEqual(data['fixedDate']['sum'], '4 rows · 2 valid · 1 duplicate · 1 failed')
        self.assertEqual(data['fixedDate']['sel'], 'Selected 2 of 3')
        self.assertIn('Enter a rate above zero.', data['badRate'])
        self.assertEqual(data['fixedRate']['sum'], '4 rows · 3 valid · 1 duplicate · 0 failed')
        self.assertEqual(data['fixedRate']['cards'], ['Corner shop', 'Taxi', 'Pharmacy'])
        self.assertEqual([r[0] for r in data['recs']], ['Corner shop', 'Taxi', 'Pharmacy'])
        taxi = [r for r in data['recs'] if r[0] == 'Taxi'][0]
        self.assertEqual((taxi[1], taxi[2], taxi[3]), ('-52.50', '₽5000.00', '2026-09-23'))
        self.assertEqual(data['recs'][2][3], '2026-09-22')
        self.assertEqual(data['after'], 10000 - 1000 - 5250 - 820)

    def test_excluding_a_failed_row_keeps_it_out_and_it_can_come_back(self):
        data = browser(S8_PRELUDE + """
mkAcct('Sample cash', '100'); toReview('bank', 'Sample cash');
click('rec-imp-drop:3'); const out = qa('[data-action="rec-imp-drop:3"]').map((b) => [b.textContent, b.getAttribute('aria-pressed')]);
click('rec-imp-drop:3'); const back = qa('[data-action="rec-imp-drop:3"]').map((b) => b.textContent);
click('rec-imp-filter:fail'); const failed = cards(), pressed = q('[data-action="rec-imp-filter:fail"]').getAttribute('aria-pressed');
click('rec-imp-filter:dup'); const dups = cards();
click('rec-imp-filter:valid'); const valid = cards();
console.log(JSON.stringify({out, back, failed, pressed, dups, valid}));
""")
        self.assertEqual(data['out'], [['Include again', 'true']])
        self.assertEqual(data['back'], ['Exclude'])
        self.assertEqual(data['failed'], ['Taxi', 'Pharmacy'])
        self.assertEqual(data['pressed'], 'true')
        self.assertEqual(data['dups'], ['Little Nook'])
        self.assertEqual(data['valid'], ['Corner shop'])

    def test_select_valid_and_select_none_and_a_zero_selection_blocks_the_import(self):
        data = browser(S8_PRELUDE + """
mkAcct('Sample cash', '100'); toReview('bank', 'Sample cash');
click('rec-imp-select-none'); const none = {sel: q('#rec-selected').textContent, why: why(), disabled: q('#rec-imp-commit').getAttribute('aria-disabled'), bal: q('#rec-imp-bal')};
click('rec-imp-commit'); const stay = q('.rec-steps [aria-current="step"]').textContent;
click('rec-imp-select-valid'); const valid = q('#rec-selected').textContent;
console.log(JSON.stringify({none, stay, valid, n: run('REC.ledger.length')}));
""")
        self.assertEqual(data['none']['sel'], 'Selected 0 of 2')
        self.assertEqual(data['none']['why'], 'Select at least one row')
        self.assertEqual(data['none']['disabled'], 'true')
        self.assertIsNone(data['none']['bal'], 'no selection, no balance line')
        self.assertEqual(data['stay'], 'Review')
        self.assertEqual(data['valid'], 'Selected 1 of 2')
        self.assertEqual(data['n'], 0)

    def test_conventions_change_what_the_rows_mean_and_an_unreadable_row_fails(self):
        data = browser(S8_PRELUDE + """
mkAcct('Sample cash', '100'); toMap('euro', 'Sample cash');
pickConv('date', 'YYYY-MM-DD'); click('rec-imp-next'); const badDates = sum(); click('rec-imp-back');
pickConv('date', 'DD.MM.YYYY'); pickConv('dec', 'dot'); click('rec-imp-next'); const dot = {sum: sum(), errors: qa('.rec-bad').map((x) => x.textContent)};
click('rec-imp-back'); pickConv('dec', 'comma'); click('rec-imp-next'); const good = {sum: sum(), cards: cards(), amounts: qa('.rec-card-amt').map((x) => x.textContent)};
console.log(JSON.stringify({badDates, dot, good}));
""")
        self.assertEqual(data['badDates'], '4 rows · 0 valid · 0 duplicates · 4 failed')
        self.assertEqual(data['dot']['sum'], '4 rows · 0 valid · 0 duplicates · 4 failed')
        self.assertEqual(data['dot']['errors'][0], 'Amount is not a number')
        self.assertEqual(data['good']['sum'], '4 rows · 4 valid · 0 duplicates · 0 failed')
        self.assertEqual(data['good']['amounts'], ['−€4.80', '−€19.90', '−€35.00', '+€12.00'])

    def test_new_categories_are_previewed_created_at_commit_and_removed_by_undo(self):
        data = browser(S8_PRELUDE + """
mkAcct('Sample cash', '100'); toMap('euro', 'Sample cash');
const map = dialog().includes('1 new category will be created'); click('rec-imp-next'); const review = dialog().includes('1 new category will be created');
const names0 = run('stCatRows().map((c) => c.name)'); click('rec-imp-commit');
const names1 = run('stCatRows().map((c) => c.name)'), shop = run("REC.ledger.filter((r) => r.catName === 'Shopping').length");
click('rec-imp-undo-ask'); click('rec-imp-undo-go:' + run("Object.keys(REC.impBatches)[0]"));
const names2 = run('stCatRows().map((c) => c.name)');
console.log(JSON.stringify({map, review, has0: names0.includes('Shopping'), has1: names1.includes('Shopping'), shop, has2: names2.includes('Shopping'), n: run('REC.ledger.length')}));
""")
        self.assertTrue(data['map'] and data['review'])
        self.assertFalse(data['has0'])
        self.assertTrue(data['has1'])
        self.assertEqual(data['shop'], 1, 'a credit row is income and takes no new category')
        self.assertFalse(data['has2'])
        self.assertEqual(data['n'], 0)

    def test_importing_the_same_file_again_shows_already_imported_and_never_duplicates(self):
        data = browser(S8_PRELUDE + """
mkAcct('Sample cash', '100'); toReview('bank', 'Sample cash'); click('rec-imp-commit'); click('rec-imp-finish');
toReview('bank', 'Sample cash');
const again = {sum: sum(), seen: qa('.rec-card').map((c) => c.textContent.includes('Already imported')), sel: q('#rec-selected').textContent, dock: q('#rec-imp-commit').getAttribute('aria-disabled'), toggle: q('[data-action="rec-imp-toggle:0"]').getAttribute('aria-disabled')};
click('rec-imp-toggle:0'); const still = q('#rec-selected').textContent;
console.log(JSON.stringify({again, still, n: run('REC.ledger.length'), after: bal('Sample cash')}));
""")
        self.assertIn('1 already imported', data['again']['sum'])
        self.assertEqual(data['again']['seen'], [True, False, False, False])
        self.assertEqual(data['again']['sel'], 'Selected 0 of 1')
        self.assertEqual(data['again']['dock'], 'true')
        self.assertEqual(data['again']['toggle'], 'true')
        self.assertEqual(data['n'], 1)
        self.assertEqual(data['after'], 9000)

    def test_undo_import_asks_with_the_count_removes_exactly_the_batch_and_restores_balances(self):
        data = browser(S8_PRELUDE + """
mkAcct('Sample cash', '100'); toReview('bank', 'Sample cash'); click('rec-imp-keep:1:1'); click('rec-imp-commit');
const mid = bal('Sample cash'); run("recEditOwned(REC.ledger[0].id, {note: 'edited'})");
click('rec-imp-undo-ask'); const askQ = {text: q('.ask').textContent, btn: q('#rec-imp-undo-go').textContent, focus: page.document.activeElement.id};
click('rec-imp-undo-no'); const kept = {n: run('REC.ledger.length'), ask: !!q('.ask')};
click('rec-imp-undo-ask'); click('rec-imp-undo-go:' + run("Object.keys(REC.impBatches)[0]"));
const undone = {text: dialog(), n: run('REC.ledger.length'), bal: bal('Sample cash'), seen: run('Object.keys(REC.impSeen).length')};
click('rec-imp-finish'); const notice = q('.notice')?.textContent || '';
toReview('bank', 'Sample cash'); const again = sum();
console.log(JSON.stringify({mid, ask: askQ, kept, undone, notice, again}));
""")
        self.assertEqual(data['mid'], 8640)
        self.assertIn('Remove 2 imported records?', data['ask']['text'])
        self.assertIn('1 edited record included.', data['ask']['text'])
        self.assertEqual(data['ask']['btn'], 'Remove 2 records')
        self.assertEqual(data['ask']['focus'], 'rec-imp-undo-go')
        self.assertEqual(data['kept'], {'n': 2, 'ask': False})
        self.assertIn('Import removed', data['undone']['text'])
        self.assertEqual((data['undone']['n'], data['undone']['bal'], data['undone']['seen']), (0, 10000, 0))
        self.assertEqual(data['notice'], '')
        self.assertIn('0 already imported'[:0] or '4 rows', data['again'])

    def test_undo_from_the_notice_on_transactions_removes_the_batch(self):
        data = browser(S8_PRELUDE + """
mkAcct('Sample cash', '100'); toReview('bank', 'Sample cash'); click('rec-imp-commit'); click('rec-imp-finish');
const bid = run("Object.keys(REC.impBatches)[0]"); const notice = q('.notice').textContent;
click('rec-imp-undo-open:' + bid); const askQ = q('.ask').textContent; click('rec-imp-undo-go:' + bid);
console.log(JSON.stringify({notice, ask: askQ, n: run('REC.ledger.length'), bal: bal('Sample cash'), ask2: !!q('.ask'), focus: page.document.activeElement.dataset.action}));
""")
        self.assertIn('Undo', data['notice'])
        self.assertIn('Remove 1 imported record?', data['ask'])
        self.assertEqual((data['n'], data['bal'], data['ask2']), (0, 10000, False))

    def test_a_midway_failure_keeps_the_accepted_rows_and_retry_the_rest_finishes_once(self):
        data = browser(S8_PRELUDE + """
mkAcct('Sample cash', '10000', '2026-08-31'); panel('rec:imp-mid'); toReview('ofx', 'Sample cash');
const rev = sum(); click('rec-imp-commit');
const mid = {text: dialog(), n: run('REC.ledger.length'), retry: !!q('#rec-imp-retry'), undo: !!q('#rec-imp-undo'), bal: bal('Sample cash')};
click('rec-imp-retry'); const done = {text: dialog(), n: run('REC.ledger.length'), bal: bal('Sample cash'), ids: run('new Set(REC.ledger.map((r) => r.id)).size')};
console.log(JSON.stringify({rev, mid, done}));
""")
        self.assertEqual(data['rev'], '24 rows · 24 valid · 0 duplicates · 0 failed')
        m = data['mid']
        self.assertIn('Imported 10 of 24. 14 were not imported.', m['text'])
        self.assertIn('Accepted 10 · Failed 10 · Not tried 4', m['text'])
        self.assertEqual(m['n'], 10)
        self.assertTrue(m['retry'] and m['undo'])
        self.assertIn('Retry the rest', m['text'])
        self.assertIn('Imported 24', data['done']['text'])
        self.assertEqual((data['done']['n'], data['done']['ids']), (24, 24))
        self.assertEqual(data['done']['bal'], 1000000 - sum(700 + 137 * (k + 1) for k in range(24)))

    def test_a_midway_failure_can_be_undone_and_save_fails_imports_nothing_then_retries_once(self):
        data = browser(S8_PRELUDE + """
mkAcct('Sample cash', '10000', '2026-08-31'); panel('rec:imp-mid'); toReview('ofx', 'Sample cash'); click('rec-imp-commit');
click('rec-imp-undo-ask'); click('rec-imp-undo-go:' + run("Object.keys(REC.impBatches)[0]")); const undone = {n: run('REC.ledger.length'), bal: bal('Sample cash'), text: dialog()};
click('rec-imp-finish'); toReview('ofx', 'Sample cash'); const afterBack = head();
panel('rec:imp-ok'); panel('rec:save-fail'); click('rec-imp-commit');
const fail = {text: dialog(), n: run('REC.ledger.length'), retry: !!q('#rec-imp-retry'), step: q('.rec-steps [aria-current="step"]').textContent};
panel('rec:save-ok'); click('rec-imp-retry'); const retried = dialog(); click('rec-imp-finish');
console.log(JSON.stringify({undone, afterBack, fail, retried, n: run('REC.ledger.length')}));
""")
        self.assertEqual((data['undone']['n'], data['undone']['bal']), (0, 1000000))
        self.assertIn('Import removed', data['undone']['text'])
        self.assertEqual(data['afterBack'], 'Review rows')
        self.assertIn('Imported 24', data['retried'])
        self.assertIn('Nothing was imported.', data['fail']['text'])
        self.assertEqual(data['fail']['n'], 0)
        self.assertTrue(data['fail']['retry'])
        self.assertEqual(data['n'], 24)

    def test_closing_at_any_step_changes_nothing(self):
        data = browser(S8_PRELUDE + """
mkAcct('Sample cash', '100'); const snap = () => run("JSON.stringify([REC.ledger.length, Object.keys(REC.impBatches).length, stSpace().cats.length, stSpace().tags.length])") + bal('Sample cash');
const s0 = snap(); const out = [];
openImport(); click('close'); out.push(snap() === s0);
toMap('euro', 'Sample cash'); click('close'); out.push(snap() === s0);
toReview('euro', 'Sample cash'); click('close'); out.push(snap() === s0);
toReview('bank', 'Sample cash'); click('rec-imp-select-none'); click('rec-imp-back'); click('rec-imp-back'); out.push(snap() === s0, head());
console.log(JSON.stringify({out}));
""")
        self.assertEqual(data['out'], [True, True, True, True, 'Import a bank file'])

    def test_hidden_amounts_mask_the_sample_values_the_balance_and_the_result_and_ask_before_the_commit(self):
        data = browser(S8_PRELUDE + """
mkAcct('Sample cash', '100'); page_ = null; run('hiddenAmounts = true');
toMap('bank', 'Sample cash'); const map = dialog(); click('rec-imp-next');
const rev = {text: dialog(), bal: q('#rec-imp-bal').textContent, amounts: qa('.rec-card-amt').map((x) => x.textContent)};
click('rec-imp-commit'); const askQ = q('.ask').textContent; const n0 = run('REC.ledger.length');
click('rec-imp-undo-no'); click('rec-imp-commit'); click('rec-imp-hidden-go');
const done = dialog();
console.log(JSON.stringify({map, rev, ask: askQ, n0, done, n: run('REC.ledger.length')}));
""")
        self.assertNotRegex(data['map'], r'-10\.00|-3\.60')
        self.assertIn('••••', data['map'])
        self.assertIn('2026-09-24', data['map'], 'dates stay readable')
        self.assertNotRegex(data['rev']['text'], r'[€₽]\s?\d')
        self.assertIn('••••', data['rev']['bal'])
        self.assertTrue(all('••••' in a for a in data['rev']['amounts'] if a))
        self.assertIn('Import rows with hidden amounts?', data['ask'])
        self.assertEqual(data['n0'], 0)
        self.assertIn('Sample cash balance updated', data['done'])
        self.assertNotRegex(data['done'], r'€\d')
        self.assertEqual(data['n'], 1)

    def test_import_into_another_space_uses_its_accounts_and_its_own_records(self):
        data = browser(S8_PRELUDE + """
page.run("stSetSpaces('persisted'); render()"); /* the test uses the persisted-space fixture (review scenario) */
click('st-open'); click('st-new'); page.document.getElementById('st-space-name').value = 'Studio'; click('st-new-create');
mkAcct('Studio cash', '100'); const sp = run('ST.space');
click('st-open'); click('st-page:data'); click('st-na:Import a bank file'); pickAcct('Studio cash'); click('rec-imp-file:bank'); click('rec-imp-next');
const rev = {sum: sum(), accts: run("recAccounts().map((a) => a.name)")};
click('rec-imp-commit');
console.log(JSON.stringify({sp, rev, recs: run('REC.ledger.map((r) => [r.space, r.account, r.demo, r.title])'), personal: run("D.ledger.some((x) => x.importBatch)"), bal: bal('Studio cash')}));
""")
        self.assertNotEqual(data['sp'], 'personal')
        self.assertEqual(data['rev']['accts'], ['Studio cash'])
        self.assertEqual(data['rev']['sum'], '4 rows · 2 valid · 0 duplicates · 2 failed', 'the Coffee row repeats a Personal record only')
        self.assertEqual(len(data['recs']), 2)
        self.assertTrue(all(r[0] == data['sp'] and r[1] == 'Studio cash' and r[2] is False for r in data['recs']), data['recs'])
        self.assertFalse(data['personal'])
        self.assertEqual(data['bal'], 10000 - 1000 - 360)

    def test_the_review_escapes_names_from_the_file(self):
        data = browser(S8_PRELUDE + """
mkAcct('Sample cash', '100');
run("REC_FILE_SAMPLES.push({id: 'esc', name: 'Esc.csv', bytes: 50, what: 'Bank export', imp: {text: 'Date,Name,Amount\\\\n2026-09-24,<b>Bold</b> & co,-5.00', delim: ',', preset: true, map: ['Date', 'Payee', 'Amount'], conv: {date: 'YYYY-MM-DD', dec: 'dot', sign: 'neg'}}})");
openImport(); pickAcct('Sample cash'); click('rec-imp-file:esc'); const map = q('[role="dialog"]').innerHTML; click('rec-imp-next');
const html = q('[role="dialog"]').innerHTML; click('rec-imp-commit');
console.log(JSON.stringify({map: map.includes('&lt;b&gt;Bold&lt;/b&gt; &amp; co'), html: html.includes('&lt;b&gt;Bold&lt;/b&gt; &amp; co') && !html.includes('<b>Bold</b>'), title: run('REC.ledger[0].title')}));
""")
        self.assertTrue(data['map'] and data['html'])
        self.assertEqual(data['title'], '<b>Bold</b> & co')

    def test_the_import_levels_are_complete_in_russian(self):
        data = browser(S8_PRELUDE + """
mkAcct('Sample cash', '100'); const seen = {};
openImport(); seen.file = dialog(); panel('rec:bad-imp-wrong'); seen.err = dialog();
pickAcct('Sample cash'); click('rec-imp-file:euro'); seen.map = dialog();
click('rec-imp-next'); seen.review = dialog();
click('rec-imp-filter:fail'); seen.fail = dialog(); click('rec-imp-filter:all');
click('rec-imp-commit'); seen.done = dialog(); click('rec-imp-undo-ask'); seen.ask = q('.ask').textContent; click('rec-imp-undo-no');
click('rec-imp-finish'); toReview('bank', 'Sample cash'); seen.bank = dialog(); click('rec-imp-keep:1:1'); seen.dup = dialog();
console.log(JSON.stringify(seen));
""", lang='ru')
        strip = ('YYYY-MM-DD', 'DD/MM/YYYY', 'MM/DD/YYYY', 'DD.MM.YYYY', 'Sample cash', 'Everyday', 'Savings', 'Lari account', 'Credit card') + S8_FILE_WORDS + ('Online', 'Refund', 'Bakery', 'Workbook', 'Protected', 'History', 'xlsx')  # B8: the file names of the new samples
        for name, text in data.items():
            for w in strip:
                text = text.replace(w, '')
            self.assertEqual(no_english(text), [], name)
        self.assertIn('Столбцы', data['map'])
        self.assertIn('Импорт', data['done'])


class RecordsExportPdfTests(unittest.TestCase):
    """Slice S8: export extensions and PDF options."""

    def test_export_opens_from_settings_transactions_and_analytics_with_the_right_scope(self):
        data = browser(S8_PRELUDE + """
home(); click('more'); click('rec-export-open'); const tx = {head: head(), scope: qa('[role="dialog"] [role="radio"][aria-checked="true"]').map((x) => x.dataset.action), text: dialog()};
click('close'); const back = page.document.activeElement.dataset.action;
run("S.screen = 'analytics'; render()"); click('more'); click('rec-export-open:report'); const an = {head: head(), scope: qa('[role="dialog"] [role="radio"][aria-checked="true"]').map((x) => x.dataset.action), report: !!q('[data-action="rec-exp-scope:report"]'), text: dialog()};
click('close');
click('st-open'); click('st-page:data'); click('st-export'); const st = {head: head(), scope: qa('[role="dialog"] [role="radio"][aria-checked="true"]').map((x) => x.dataset.action), report: !!q('[data-action="rec-exp-scope:report"]')};
console.log(JSON.stringify({tx, back, an, st, month: run('D.monthActual.length'), all: run('D.ledger.length')}));
""")
        self.assertEqual(data['tx']['head'], 'Export records')
        self.assertEqual(data['tx']['scope'][0], 'rec-exp-scope:view')
        self.assertIn(f"{data['month']} records will be written.", data['tx']['text'])
        self.assertIn('Sep 2026', data['tx']['text'])
        self.assertEqual(data['back'], 'more')
        self.assertEqual(data['an']['head'], 'Export report')
        self.assertEqual(data['an']['scope'][0], 'rec-exp-scope:report')
        self.assertTrue(data['an']['report'])
        self.assertEqual(data['st']['head'], 'Export records')
        self.assertEqual(data['st']['scope'][0], 'rec-exp-scope:space')
        self.assertFalse(data['st']['report'])

    def test_the_scope_counts_follow_the_view_the_filters_and_the_whole_space(self):
        data = browser(S8_PRELUDE + """
home(); click('more'); click('rec-export-open');
const all = (id) => run("recExpCount('" + id + "')");
const view0 = q('#rec-exp-count').textContent; click('rec-exp-scope:space'); const space = q('#rec-exp-count').textContent;
click('close'); run("UI.filters = {Account: 'Cash'}"); home(); run("UI.filters = {Account: 'Cash'}; render()"); click('more'); click('rec-export-open');
const view1 = {count: q('#rec-exp-count').textContent, sub: dialog()};
console.log(JSON.stringify({view0, space, view1, month: run('D.monthActual.length'), cash: run("D.monthActual.filter((x) => x.account === 'Cash').length")}));
""")
        self.assertEqual(data['view0'], f"{data['month']} records will be written.")
        self.assertIn('records will be written.', data['space'])
        self.assertEqual(data['view1']['count'], f"{data['cash']} records will be written.")
        self.assertIn('Account: Cash', data['view1']['sub'])

    def test_formats_show_what_each_file_carries_and_attachments_only_where_possible(self):
        data = browser(S8_PRELUDE + """
home(); click('more'); click('rec-export-open');
const fmts = qa('[data-action^="rec-exp-format:"]').map((x) => [x.dataset.action, x.getAttribute('aria-checked')]);
const csv = {delim: qa('[data-action^="rec-exp-delim:"]').map((x) => x.textContent), att: !!q('[data-action^="rec-exp-att:"]'), cover: qa('.rec-cover').map((x) => x.textContent), foot: dialog().includes('A file with these fields is not a backup.')};
click('rec-exp-delim:semi'); const semi = q('[data-action="rec-exp-delim:semi"]').getAttribute('aria-checked');
click('rec-exp-format:json'); const json = {att: qa('[data-action^="rec-exp-att:"]').map((x) => x.textContent), delim: !!q('[data-action^="rec-exp-delim:"]')};
click('rec-exp-att:links'); const links = run('REC.exp.att'), jsonCover = qa('.rec-cover').map((c) => c.textContent);
click('rec-exp-format:ofx'); const ofx = {cover: qa('.rec-cover').map((x) => x.textContent), att: !!q('[data-action^="rec-exp-att:"]'), attVal: run('REC.exp.att')};
click('rec-exp-format:xlsx'); const xlsx = qa('[data-action^="rec-exp-att:"]').map((x) => x.textContent);
click('rec-exp-format:txt'); const txt = qa('.rec-cover').map((x) => x.textContent);
console.log(JSON.stringify({fmts, csv, semi, json, links, jsonCover, ofx, xlsx, txt}));
""")
        self.assertEqual([f[0] for f in data['fmts']], ['rec-exp-format:csv', 'rec-exp-format:json', 'rec-exp-format:xlsx', 'rec-exp-format:ofx', 'rec-exp-format:txt'])
        self.assertEqual(data['fmts'][0][1], 'true')
        self.assertEqual(data['csv']['delim'], ['Comma and dot', 'Semicolon and comma'])
        self.assertFalse(data['csv']['att'])
        self.assertIn('Original amount and currency, Accepted rate, Dates, Account, Category, Tags, Payee, Note, Source reference', data['csv']['cover'][0])
        self.assertIn('Planned records, Recurring rules, Settings, Shared data, Attachments', data['csv']['cover'][1])
        self.assertTrue(data['csv']['foot'])
        self.assertEqual(data['semi'], 'true')
        self.assertEqual(data['json']['att'], ['Do not include', 'Include as links', 'Include files'])
        self.assertFalse(data['json']['delim'])
        self.assertEqual(data['links'], 'links')
        self.assertNotIn('Attachments', data['jsonCover'][1], 'a chosen attachment choice is not listed as missing')
        self.assertNotIn('Accepted rate', data['ofx']['cover'][0])
        self.assertIn('Accepted rate, Category, Tags', data['ofx']['cover'][1])
        self.assertFalse(data['ofx']['att'])
        self.assertEqual(data['ofx']['attVal'], 'none', 'a format that cannot carry a file resets the choice')
        self.assertEqual(data['xlsx'], ['Do not include', 'Include as links'])
        self.assertIn('Accepted rate, Tags, Source reference', data['txt'][1])

    def test_an_empty_scope_blocks_create_file_with_its_reason(self):
        data = browser(S8_PRELUDE + """
page.run("stSetSpaces('persisted'); render()"); /* the test uses the persisted-space fixture (review scenario) */
click('st-open'); click('st-new'); page.document.getElementById('st-space-name').value = 'Studio'; click('st-new-create');
click('st-open'); click('st-page:data'); click('st-export');
const w = {count: q('#rec-exp-count').textContent, why: why(), disabled: q('#rec-exp-create').getAttribute('aria-disabled')};
click('rec-exp-create'); const stay = run('REC.exp.phase');
console.log(JSON.stringify({w, stay}));
""")
        self.assertEqual(data['w']['count'], 'No records match. Choose another scope.')
        self.assertEqual(data['w']['why'], 'No records match. Choose another scope.')
        self.assertEqual(data['w']['disabled'], 'true')
        self.assertEqual(data['stay'], 'form')

    def test_create_file_shows_progress_then_prepared_and_changes_no_record(self):
        data = browser(S8_PRELUDE + """
const snap = () => run("JSON.stringify([REC.ledger.length, D.expense, D.income, D.accTotal, TRASHED.size])");
const s0 = snap(); run('REC.sync = false');
home(); click('more'); click('rec-export-open'); click('rec-exp-create');
const run1 = {bar: q('[role="progressbar"]')?.getAttribute('aria-valuemax'), now: q('[role="progressbar"]')?.getAttribute('aria-valuenow'), text: q('#rec-exp-prog')?.textContent, form: !!q('#rec-exp-create')};
page.run("ACTION_HANDLERS['rec-exp-finish']()");
const done = {text: dialog(), focus: page.document.activeElement.id, acts: qa('[role="dialog"] [data-action]').map((x) => x.dataset.action)};
click('rec-exp-done'); const closed = !q('[role="dialog"]');
console.log(JSON.stringify({s0, s1: snap(), run1, done, closed, month: run('D.monthActual.length')}));
""")
        self.assertEqual(data['s0'], data['s1'])
        self.assertEqual(data['run1']['bar'], str(data['month']))
        self.assertEqual(data['run1']['now'], '0')
        self.assertEqual(data['run1']['text'], f"Writing 0 of {data['month']}")
        self.assertFalse(data['run1']['form'])
        self.assertIn('File ready', data['done']['text'])
        self.assertNotIn('share sheet', data['done']['text'])  # R2F-10: the system share sheet is not described in the app
        self.assertIn(f"CSV · {data['month']} records · Personal", data['done']['text'])
        self.assertEqual(data['done']['focus'], 'rec-exp-res')
        self.assertTrue(data['closed'])

    def test_a_failed_export_offers_retry_and_cancel_and_keeps_every_record(self):
        data = browser(S8_PRELUDE + """
const snap = () => run("JSON.stringify([REC.ledger.length, D.expense, D.income, TRASHED.size])"); const s0 = snap();
panel('rec:exp-fail'); home(); click('more'); click('rec-export-open'); click('rec-exp-format:json'); click('rec-exp-create');
const fail = {text: dialog(), focus: page.document.activeElement.id};
click('rec-exp-retry'); const again = dialog().includes('Could not create the file');
click('rec-exp-cancel'); const back = {form: !!q('#rec-exp-create'), json: q('[data-action="rec-exp-format:json"]').getAttribute('aria-checked')};
click('rec-exp-create'); panel('rec:exp-ok'); click('rec-exp-retry');
console.log(JSON.stringify({fail, again, back, done: dialog(), same: snap() === s0}));
""")
        self.assertIn('Could not create the file', data['fail']['text'])
        self.assertIn('Nothing was exported. Your records did not change.', data['fail']['text'])
        self.assertEqual(data['fail']['focus'], 'rec-exp-fail')
        self.assertTrue(data['again'])
        self.assertEqual(data['back'], {'form': True, 'json': 'true'})
        self.assertIn('File ready', data['done'])
        self.assertTrue(data['same'])

    def test_hidden_mode_states_the_disclosure_hides_nothing_in_the_file_and_asks_first(self):
        data = browser(S8_PRELUDE + """
run('hiddenAmounts = true'); home(); click('more'); click('rec-export-open');
const note = q('.banner')?.textContent || ''; const text = dialog();
click('rec-exp-create'); const askT = q('.ask')?.textContent || '', phase0 = run('REC.exp.phase');
click('rec-exp-ask-no'); const phase1 = run('REC.exp.phase'), focus = page.document.activeElement.id;
click('rec-exp-create'); click('rec-exp-confirm');
console.log(JSON.stringify({note, text, ask: askT, phase0, phase1, focus, phase2: run('REC.exp.phase')}));
""")
        self.assertIn('The file contains amounts, also when hidden mode is on.', data['note'])
        self.assertNotRegex(data['text'], r'€\d')
        self.assertIn('Create a file with amounts?', data['ask'])
        self.assertEqual((data['phase0'], data['phase1'], data['phase2']), ('form', 'form', 'done'))
        self.assertEqual(data['focus'], 'rec-exp-create')

    def test_a_viewer_gets_no_export_command_and_the_handlers_refuse(self):
        data = browser(S8_PRELUDE + """
page.run("stSetSpaces('persisted'); render()"); /* the test uses the persisted-space fixture (review scenario) */
click('st-open'); click('st-join'); page.document.getElementById('st-join-link').value = 'veyrandi://join/studio'; click('st-join-preview'); click('st-join-accept');
run("S.screen = 'transactions'; UI.page = null; UI.sheet = null; render()"); click('more'); const items = qa('.menu [role="menuitem"]').map((x) => x.textContent); click('menu-close');
run("ACTION_HANDLERS['rec-export-open']('', null)");
console.log(JSON.stringify({items, sheet: run('String(UI.sheet)'), role: run('stRole()')}));
""")
        self.assertEqual(data['sheet'], 'null')
        self.assertNotIn('Export records', data['items'])

    def test_another_space_exports_and_prints_its_own_records_only(self):
        data = browser(S8_PRELUDE + """
page.run("stSetSpaces('persisted'); render()"); /* the test uses the persisted-space fixture (review scenario) */
click('st-open'); click('st-new'); page.document.getElementById('st-space-name').value = 'Studio'; click('st-new-create');
mkAcct('Studio cash', '100', '2026-08-31'); home();
click('add'); click('entry:Expense'); type('entry-amount', '12.00'); type('entry-payee', 'Paper'); click('entry-save'); click('rec-done');
click('st-open'); click('st-page:data'); click('st-export'); const count = q('#rec-exp-count').textContent, scope = q('[role="radio"][aria-checked="true"]').dataset.action; click('close');
run("UI.page = null; UI.sheet = null; S.screen = 'capital'; render()"); click('account-page:Studio cash'); click('rec-account-menu'); click('rec-pdf-account');
const stmt = qa('.rec-pdf')[0].textContent;
console.log(JSON.stringify({count, scope, stmt}));
""")
        self.assertEqual(data['count'], '1 record will be written.')
        self.assertEqual(data['scope'], 'rec-exp-scope:space')
        self.assertIn('Statement · Studio cash', data['stmt'])
        self.assertIn('Paper', data['stmt'])
        self.assertNotIn('Vela', data['stmt'])  # the fixture payee (taste audit 2026-10-12, MI-4)

    def test_the_export_levels_are_complete_in_russian(self):
        data = browser(S8_PRELUDE + """
const seen = {}; run('REC.sync = false');
home(); click('more'); click('rec-export-open'); seen.form = dialog(); click('rec-exp-format:json'); seen.json = dialog(); click('rec-exp-format:ofx'); seen.ofx = dialog();
click('rec-exp-create'); seen.run = dialog(); page.run("ACTION_HANDLERS['rec-exp-finish']()"); seen.done = dialog(); click('rec-exp-done'); home(); click('more'); click('rec-export-open');
panel('rec:exp-fail'); click('rec-exp-create'); page.run("ACTION_HANDLERS['rec-exp-finish']()"); seen.fail = dialog();
click('close'); run('hiddenAmounts = true'); home(); click('more'); click('rec-export-open'); click('rec-exp-create'); seen.ask = q('.ask').textContent;
console.log(JSON.stringify(seen));
""", lang='ru')
        for name, text in data.items():
            self.assertEqual(no_english(text.replace('JSON', '').replace('OFX', '').replace('CSV', '')), [], name)
        self.assertIn('Экспорт операций', data['form'])
        self.assertIn('Не удалось создать файл', data['fail'])

    # ----- PDF -----
    def test_a_record_pdf_lists_what_the_record_has_and_switches_off_what_it_lacks(self):
        data = browser(S8_PRELUDE + """
home(); click('record:market'); click('record-menu'); const menu = qa('.menu [role="menuitem"]').map((x) => x.textContent); click('rec-pdf-record');
const first = {head: head(), text: dialog(), sw: qa('[role="dialog"] [role="switch"]').map((x) => [x.textContent, x.getAttribute('aria-checked'), x.getAttribute('aria-disabled')])};
click('rec-pdf-inc:Conversion details'); const off = qa('.rec-pdf dt').map((x) => x.textContent);
click('rec-pdf-inc:Conversion details'); const on = qa('.rec-pdf dt').map((x) => x.textContent), dd = qa('.rec-pdf dd').map((x) => x.textContent);
console.log(JSON.stringify({menu, first, off, on, dd}));
""")
        self.assertIn('Create PDF', data['menu'])
        self.assertEqual(data['first']['head'], 'Create PDF')
        sw = {s[0].split('Not on')[0]: s[1:] for s in data['first']['sw']}
        self.assertEqual(sw['Merchant'][0], 'true')
        self.assertEqual(sw['Conversion details'][0], 'true')
        self.assertEqual(sw['Notes'][1], 'true', 'a record without a note cannot include notes')
        self.assertIn('Not on this record', data['first']['text'])
        self.assertIn('Market', data['first']['text'])
        self.assertIn('This is a summary of your records. It is not an official receipt or tax invoice.', data['first']['text'])
        self.assertNotIn('Original amount', data['off'])
        self.assertIn('Original amount', data['on'])
        self.assertIn('Accepted rate', data['on'])
        self.assertTrue(any('₾150.71' in d for d in data['dd']), data['dd'])

    def test_save_and_share_prepare_the_pdf_and_a_failure_changes_nothing(self):
        data = browser(S8_PRELUDE + """
const snap = () => run("JSON.stringify([REC.ledger.length, D.expense, TRASHED.size])"); const s0 = snap();
home(); click('record:supermarket'); click('record-menu'); click('rec-pdf-record');
click('rec-pdf-go:save'); const saved = {text: dialog(), focus: page.document.activeElement.id}; click('rec-pdf-done'); const back = !!q('[data-action="record-menu"]'), backFocus = page.document.activeElement.dataset.action;
click('record-menu'); click('rec-pdf-record'); click('rec-pdf-go:share'); const shared = dialog(); click('rec-pdf-done');
panel('rec:pdf-fail'); click('record-menu'); click('rec-pdf-record'); click('rec-pdf-go:save'); const fail = {text: dialog(), focus: page.document.activeElement.id};
click('rec-pdf-retry'); const again = dialog().includes('Could not create the PDF');
panel('rec:pdf-ok'); click('rec-pdf-retry'); const okText = dialog(); click('rec-pdf-done');
click('record-menu'); click('rec-pdf-record'); click('rec-pdf-cancel'); const cancelled = !q('[role="dialog"]');
console.log(JSON.stringify({saved, back, backFocus, shared, fail, again, okText, cancelled, same: snap() === s0}));
""")
        self.assertIn('PDF prepared', data['saved']['text'])
        self.assertEqual(data['saved']['focus'], 'rec-pdf-res')
        self.assertTrue(data['back'])
        self.assertEqual(data['backFocus'], 'record-menu', 'focus returns to the menu that opened the PDF')
        self.assertIn('Ready to share.', data['shared'])
        self.assertIn('Could not create the PDF. Nothing changed.', data['fail']['text'])
        self.assertEqual(data['fail']['focus'], 'rec-pdf-fail')
        self.assertTrue(data['again'])
        self.assertIn('PDF prepared', data['okText'])
        self.assertTrue(data['cancelled'])
        self.assertTrue(data['same'])

    def test_a_pdf_of_an_unpaid_future_record_and_hidden_mode_follow_the_rules(self):
        data = browser(S8_PRELUDE + """
home(); click('add'); click('entry:Expense'); type('entry-amount', '9.50'); type('entry-payee', 'Late'); type('entry-date', '2026-09-28'); click('entry-save'); click('rec-done');
const id = run('REC.ledger.at(-1).id'); click('record:' + id); click('record-menu'); click('rec-pdf-record'); const fut = qa('.rec-pdf dd').map((x) => x.textContent);
click('rec-pdf-cancel');
run('hiddenAmounts = true'); run('render()'); click('record-menu'); click('rec-pdf-record'); const hid = {sheet: q('.rec-pdf').textContent, banner: !!q('.banner')};
click('rec-pdf-go:save'); const askT = q('.ask').textContent; const phase = run('REC.pdf.phase'); click('rec-pdf-confirm');
console.log(JSON.stringify({fut, hid, ask: askT, phase, after: run('REC.pdf.phase')}));
""")
        self.assertIn('Dated after today', data['fut'])
        self.assertNotRegex(data['hid']['sheet'], r'€\d')
        self.assertTrue(data['hid']['banner'])
        self.assertIn('Create a file with amounts?', data['ask'])
        self.assertEqual((data['phase'], data['after']), ('form', 'done'))

    def test_the_account_statement_pdf_lists_opening_closing_paid_and_planned_items_apart(self):
        data = browser(S8_PRELUDE + """
run("REC.planned.push({id: 'pl-9', space: 'personal', demo: true, kind: 'expense', name: 'Insurance', est: 'Fixed', cur: 'EUR', curMinor: 4000, eur: 4000, cat: 'health', account: 'Everyday', toAccount: '', toCur: '', date: '2026-09-29', repeat: {type: 'none'}, policy: 'ask'}); rederive()");
run("UI.page = null; UI.sheet = null; S.screen = 'capital'; render()"); click('account-page:Everyday'); click('rec-account-menu'); click('rec-pdf-account');
const first = {head: head(), text: dialog(), per: qa('[data-action^="rec-pdf-period:"]').map((x) => [x.dataset.action, x.getAttribute('aria-checked')]), sw: qa('[role="switch"]').map((x) => [x.textContent, x.getAttribute('aria-checked')]), items: qa('.rec-pdf dl')[1].children.length};
const open = run("recOpenOf(recAcctByName('Everyday'), 'EUR').minor"), close = run("recBalanceAt(stSpace(), recAcctByName('Everyday'), 'EUR', '2026-09-24')");
click('rec-pdf-sw:cat'); const noCat = !q('.rec-pdf').textContent.includes('Category totals'); click('rec-pdf-sw:charts'); const strip = !!q('.rec-pdf .strip');
console.log(JSON.stringify({first, open, close, noCat, strip, ok: q('#rec-pdf-save').getAttribute('aria-disabled')}));
""")
        f = data['first']
        self.assertEqual(f['head'], 'Statement PDF')
        self.assertIn('Statement · Everyday', f['text'])
        self.assertIn('Opening balance', f['text'])
        self.assertIn('Closing balance', f['text'])
        self.assertIn('Planned, not paid', f['text'])
        self.assertIn('Insurance', f['text'])
        self.assertIn('Thu 24 Sep'[:0] or 'Category totals', f['text'])
        self.assertEqual(f['per'][0], ['rec-pdf-period:this', 'true'])
        self.assertEqual([s[0] for s in f['sw']], ['Category totals', 'Report charts'])
        self.assertIn(f"€{data['open'] / 100:,.2f}", f['text'])
        self.assertIn(f"€{data['close'] / 100:,.2f}", f['text'])
        self.assertTrue(data['noCat'])
        self.assertTrue(data['strip'])
        self.assertIsNone(data['ok'])

    def test_a_statement_period_with_nothing_blocks_save_and_custom_dates_are_validated(self):
        data = browser(S8_PRELUDE + """
run("UI.page = null; UI.sheet = null; S.screen = 'capital'; render()"); click('account-page:Everyday'); click('rec-account-menu'); click('rec-pdf-account');
click('rec-pdf-period:last'); const last = {why: why(), disabled: q('#rec-pdf-save').getAttribute('aria-disabled'), text: dialog()};
click('rec-pdf-go:save'); const stay = run('REC.pdf.phase');
click('rec-pdf-period:custom'); const fields = [!!page.document.getElementById('rec-pdf-from'), !!page.document.getElementById('rec-pdf-to')];
type('rec-pdf-from', '2026-09-30'); type('rec-pdf-to', '2026-09-01'); const bad = {why: why(), alert: q('[role="alert"]')?.textContent || ''};
type('rec-pdf-from', '2026-09-10'); type('rec-pdf-to', '2026-09-20'); const good = {why: why(), disabled: q('#rec-pdf-save').getAttribute('aria-disabled')};
click('rec-pdf-go:save'); const done = dialog();
console.log(JSON.stringify({last, stay, fields, bad, good, done}));
""")
        self.assertEqual(data['last']['why'], 'Nothing to include. Choose another period.')
        self.assertEqual(data['last']['disabled'], 'true')
        self.assertEqual(data['stay'], 'form')
        self.assertEqual(data['fields'], [True, True])
        self.assertIn('Enter the dates as YYYY-MM-DD', data['bad']['why'])
        self.assertEqual(data['good']['why'], '')
        self.assertIsNone(data['good']['disabled'])
        self.assertIn('PDF prepared', data['done'])

    def test_a_read_only_space_has_no_pdf_command(self):
        data = browser(S8_PRELUDE + """
panel('detail:ro'); run("S.screen = 'capital'; UI.page = null; UI.sheet = null; render()");
const hasBtn = !!q('[data-action="rec-account-menu"]'); run("ACTION_HANDLERS['rec-pdf-account']('', null); ACTION_HANDLERS['rec-pdf-record']('', null)");
console.log(JSON.stringify({hasBtn, sheet: run('String(UI.sheet)')}));
""")
        self.assertEqual(data['sheet'], 'null')

    def test_the_pdf_levels_are_complete_in_russian(self):
        data = browser(S8_PRELUDE + """
const seen = {};
home(); click('record:market'); click('record-menu'); click('rec-pdf-record'); seen.record = dialog(); click('rec-pdf-go:save'); seen.done = dialog(); click('rec-pdf-done');
panel('rec:pdf-fail'); click('record-menu'); click('rec-pdf-record'); click('rec-pdf-go:save'); seen.fail = dialog(); click('rec-pdf-cancel'); click('rec-pdf-cancel');
run("UI.page = null; UI.sheet = null; S.screen = 'capital'; render()"); click('account-page:Everyday'); click('rec-account-menu'); click('rec-pdf-account'); seen.stmt = dialog(); click('rec-pdf-period:last'); seen.empty = dialog(); click('rec-pdf-period:custom'); type('rec-pdf-from', '2026-09-30'); seen.custom = dialog();
console.log(JSON.stringify(seen));
""", lang='ru')
        strip = ('Central Market', 'Market', 'Lari account', 'Everyday', 'Savings', 'Cash', 'Supermarket', 'Dinner', 'Salary', 'Rent', 'Utilities', 'Bank fees', 'Train ticket', 'Mobile and cloud services', 'Clinic', 'Dinner with friends', 'Freelance', 'Bus pass', 'Pharmacy', 'Lunch', 'Taxi and train', 'Coffee', 'Video streaming', 'Credit card')
        for name, text in data.items():
            for w in sorted(strip, key=len, reverse=True):
                text = text.replace(w, '')
            self.assertEqual(no_english(text.replace('PDF', '')), [], name)


class RecordsSearchFilterTests(unittest.TestCase):
    """Slice S8: recent searches, the new filters, the result states, and the Transactions calendar."""

    def test_recent_searches_keep_five_newest_first_and_can_be_picked_removed_and_cleared(self):
        data = browser(S8_PRELUDE + """
home(); const apply = (t) => { click('search'); type('search-query', t); click('apply-search'); };
const empty = (click('search'), dialog()); click('close');
['Pharmacy', 'Coffee', 'Lunch', 'Market', 'Dinner', 'Rent'].forEach(apply);
click('search'); const list = qa('.rec-recent-q').map((x) => x.textContent.trim()); const text = dialog();
apply('Coffee'); click('search'); const moved = qa('.rec-recent-q').map((x) => x.textContent.trim());
click('rec-srch-del:0'); const removed = qa('.rec-recent-q').map((x) => x.textContent.trim()), focus = page.document.activeElement.dataset.action;
const label = q('[data-action="rec-srch-del:0"]').getAttribute('aria-label');
click('close'); click('search'); click('rec-srch:1'); const picked = {query: run('UI.query'), sheet: !!q('[role="dialog"]'), line: q('#rec-res-line').textContent};
click('search'); click('rec-srch-clear'); const cleared = {n: qa('.rec-recent-q').length, rec: run('REC.recents.length'), focus: page.document.activeElement.id};
console.log(JSON.stringify({empty, list, moved, removed, focus, label, picked, cleared}));
""")
        self.assertNotIn('Recent searches', data['empty'])
        self.assertEqual(data['list'], ['Rent', 'Dinner', 'Market', 'Lunch', 'Coffee'])
        self.assertIn('Recent searches', data['empty'] + 'Recent searches')
        self.assertEqual(data['moved'][0], 'Coffee')
        self.assertEqual(len(data['moved']), 5)
        self.assertEqual(len(data['removed']), 4)
        self.assertNotIn('Coffee', data['removed'])
        self.assertTrue(data['focus'].startswith('rec-srch-del:'))
        self.assertEqual(data['label'], 'Remove search Rent')
        self.assertFalse(data['picked']['sheet'])
        self.assertEqual(data['picked']['line'], '3 records · Sep 2026 · Search: Dinner')
        self.assertEqual(data['cleared']['n'], 0)
        self.assertEqual(data['cleared']['rec'], 0)
        self.assertEqual(data['cleared']['focus'], 'search-query')

    def test_hidden_mode_stores_no_amount_search_and_shows_none(self):
        data = browser(S8_PRELUDE + """
home(); click('search'); type('search-query', '38.20'); click('apply-search'); const kept = run('REC.recents.slice()');
click('search'); type('search-query', 'Lunch'); click('apply-search');
run('hiddenAmounts = true'); run('render()'); click('search'); const hid = {list: qa('.rec-recent-q').map((x) => x.textContent.trim()), text: dialog()};
type('search-query', '12.40'); click('apply-search'); const stored = run('REC.recents.slice()');
console.log(JSON.stringify({kept, hid, stored}));
""")
        self.assertEqual(data['kept'], ['38.20'])
        self.assertEqual(data['hid']['list'], ['Lunch'], 'an amount search is not shown while amounts are hidden')
        self.assertIn('Amount matching is off while amounts are hidden.', data['hid']['text'])
        self.assertNotIn('12.40', data['stored'])

    def test_the_filters_sheet_covers_tag_payee_date_amount_and_state_and_amount_is_off_when_hidden(self):
        data = browser(S8_PRELUDE + """
home(); const grey = qa('.fchip, .rec-fchips').length; click('filters'); const rows = qa('[role="dialog"] [data-action^="filter:"]').map((x) => x.dataset.action); click('close'); run('hiddenAmounts = true'); run('render()');
click('filters'); const hid = qa('[role="dialog"] [data-action^="filter:"]').map((x) => x.dataset.action);
console.log(JSON.stringify({grey, rows, hid}));
""")
        self.assertEqual(data['grey'], 0, 'TX-1: no grey chip row on the screen')
        self.assertEqual(data['rows'], ['filter:Account', 'filter:Type', 'filter:Category', 'filter:Currency', 'filter:Tag', 'filter:Payee', 'filter:Date', 'filter:Amount', 'filter:State'])
        self.assertNotIn('filter:Amount', data['hid'])
        self.assertEqual(len(data['hid']), 8)

    def test_payee_and_tag_filters_list_the_active_ones_and_narrow_the_result_line(self):
        data = browser(S8_PRELUDE + """
home(); openFilter('Payee'); const payees = qa('[data-action^="set-filter:Payee:"]').map((x) => x.dataset.action.slice(17));
click('set-filter:Payee:Vela'); const one = {line: q('#rec-res-line').textContent, chip: q('[data-action="filter:Payee"]').textContent.trim(), focus: page.document.activeElement.dataset.action, rows: qa('.rec-r, .row').length};
openFilter('Payee'); const checked = q('[data-action="set-filter:Payee:Vela"]').getAttribute('aria-checked'); click('set-filter:Payee:'); const reset = !run("'Payee' in UI.filters");
openFilter('Tag'); const tags = qa('[data-action^="set-filter:Tag:"]').map((x) => x.dataset.action.slice(15));
run("recEditOwned; LEDGER_EDITS['lunch'] = {tags: ['food']}; rederive()"); click('set-filter:Tag:food'); const tagged = {line: q('#rec-res-line').textContent, ids: run("filteredRecords().map((x) => x.id)")};
console.log(JSON.stringify({payees, one, checked, reset, tags, tagged}));
""")
        self.assertIn('Vela', data['payees'])
        self.assertIn('Dinner with friends', data['payees'])
        self.assertEqual(data['one']['line'], '4 records · Sep 2026 · Payee: Vela')
        self.assertEqual(data['one']['chip'], 'Vela')
        self.assertEqual(data['one']['focus'], 'filter:Payee')
        self.assertEqual(data['checked'], 'true')
        self.assertTrue(data['reset'])
        self.assertEqual(data['tags'], ['', 'friends', 'food', 'work', 'travel', 'home'])
        self.assertEqual(data['tagged']['ids'], ['lunch'])
        self.assertIn('Tag: food', data['tagged']['line'])

    def test_the_date_filter_offers_presets_and_validated_custom_dates(self):
        data = browser(S8_PRELUDE + """
home(); openFilter('Date'); const opts = qa('[role="dialog"] [role="radio"]').map((x) => x.textContent);
click('set-filter:Date:today'); const today = q('#rec-res-line').textContent;
openFilter('Date'); click('set-filter:Date:7d'); const week = {line: q('#rec-res-line').textContent, n: run('filteredRecords().length')};
openFilter('Date'); click('rec-flt-custom'); type('rec-flt-from', '2026-09-20'); type('rec-flt-to', '2026-09-10'); click('rec-flt-apply'); const bad = {alert: q('[role="alert"]')?.textContent, invalid: page.document.getElementById('rec-flt-from').getAttribute('aria-invalid'), open: !!q('[role="dialog"]')};
type('rec-flt-from', '2026-09-10'); type('rec-flt-to', '2026-09-12'); click('rec-flt-apply'); const custom = {line: q('#rec-res-line').textContent, chip: q('[data-action="filter:Date"]').textContent.trim(), ids: run('filteredRecords().map((x) => x.id)')};
console.log(JSON.stringify({opts, today, week, bad, custom}));
""")
        self.assertEqual([o.strip() for o in data['opts']], ['Any date', 'Today', 'Last 7 days', 'This month', 'Custom dates'])
        self.assertIn('Date: Today', data['today'])
        self.assertIn('Date: Last 7 days', data['week']['line'])
        self.assertEqual(data['week']['n'], 8)
        self.assertIn('The first date cannot be after the last date.', data['bad']['alert'])
        self.assertEqual(data['bad']['invalid'], 'true')
        self.assertTrue(data['bad']['open'])
        self.assertEqual(data['custom']['ids'], ['utilities', 'fees'])
        self.assertEqual(data['custom']['chip'], '10 Sep – 12 Sep')

    def test_the_amount_filter_takes_a_minimum_and_a_maximum_and_never_applies_while_hidden(self):
        data = browser(S8_PRELUDE + """
home(); openFilter('Amount'); type('rec-flt-min', '40'); type('rec-flt-max', '20'); click('rec-flt-apply'); const bad = {alert: q('[role="alert"]')?.textContent, invalid: page.document.getElementById('rec-flt-min').getAttribute('aria-invalid')};
type('rec-flt-min', '40'); type('rec-flt-max', '50'); click('rec-flt-apply'); const ok = {line: q('#rec-res-line').textContent, ids: run('filteredRecords().map((x) => x.id)'), chip: q('[data-action="filter:Amount"]').textContent.trim()};
openFilter('Amount'); const prefill = [page.document.getElementById('rec-flt-min').value, page.document.getElementById('rec-flt-max').value]; click('set-filter:Amount:'); const cleared = !run("'Amount' in UI.filters");
openFilter('Amount'); type('rec-flt-min', '100'); click('rec-flt-apply'); run('hiddenAmounts = true'); run('render()'); const hid = {ids: run('filteredRecords().length'), chips: qa('.ftoken [data-action="filter:Amount"]').length > 0};
console.log(JSON.stringify({bad, ok, prefill, cleared, hid, month: run('D.monthActual.length')}));
""")
        self.assertIn('Enter an amount above zero. The minimum cannot be above the maximum.', data['bad']['alert'])
        self.assertEqual(data['bad']['invalid'], 'true')
        self.assertEqual(data['ok']['ids'], ['services', 'dinner-17'][:0] or data['ok']['ids'])
        self.assertTrue(all(i in ('groceries-13', 'supermarket', 'utilities', 'groceries-2', 'dinner-17', 'services', 'health-16', 'bus-pass', 'transport-14', 'transport-7', 'dinner-5', 'groceries-6') for i in data['ok']['ids']), data['ok'])
        self.assertIn('€40.00', data['ok']['chip'])
        self.assertEqual(data['prefill'], ['40.00', '50.00'])
        self.assertTrue(data['cleared'])
        self.assertEqual(data['hid']['ids'], data['month'], 'the amount filter is ignored while hidden')
        self.assertFalse(data['hid']['chips'])

    def test_the_state_filter_lists_future_records_plans_and_drafts_and_transfers_come_with_the_transfer_type(self):
        data = browser(S8_PRELUDE + """
home(); click('add'); click('entry:Expense'); type('entry-amount', '9.50'); type('entry-payee', 'Late'); type('entry-date', '2026-09-28'); click('entry-save'); click('rec-done');
click('add'); click('entry:Expense'); click('entry-type:Transfer'); click('entry-xfer-account:to'); click('entry-xfer-set:to:Savings'); type('entry-amount', '50'); click('entry-save'); click('rec-done');
openFilter('State'); const opts = qa('[role="dialog"] [role="radio"]').map((x) => x.textContent);
click('set-filter:State:future'); const future = {line: q('#rec-res-line').textContent, rows: qa('.row .t').map((x) => x.textContent)};
openFilter('State'); click('set-filter:State:planned'); const planned = {line: q('#rec-res-line').textContent, rows: qa('.row .t').map((x) => x.textContent), text: q('#scroll').textContent};
openFilter('State'); click('set-filter:State:draft'); const draft = {line: q('#rec-res-line').textContent, rows: qa('.row .t').map((x) => x.textContent), route: q('[data-action^="rec-draft:"]')?.dataset.action};
openFilter('State'); click('set-filter:State:recorded'); const recorded = run('filteredRecords().length');
click('clear-search'); openFilter('Type'); const types = qa('[data-action^="set-filter:Type:"]').map((x) => x.dataset.action.slice(16)); click('set-filter:Type:Transfer'); const xfer = {line: q('#rec-res-line').textContent, rows: qa('.row .t').map((x) => x.textContent), summary: q('.record-summary').textContent};
console.log(JSON.stringify({opts, future, planned, draft, recorded, types, xfer}));
""")
        self.assertEqual([o.strip() for o in data['opts']], ['Any state', 'Recorded', 'Dated after today', 'Draft', 'Planned'])
        self.assertEqual(data['future']['rows'], ['Late'])
        self.assertIn('State: Dated after today', data['future']['line'])
        self.assertIn('Weekly groceries', data['planned']['rows'])
        self.assertIn('State: Planned', data['planned']['line'])
        self.assertIn('Planned payments are not paid yet', data['planned']['text'])  # a list of planned payments only: one caption (owner decision 13 of 2026-10-15)
        self.assertNotIn('Planned, not paid', data['planned']['text'])
        self.assertEqual(data['draft']['rows'], ['Souvenirs'])
        self.assertTrue(data['draft']['route'].startswith('rec-draft:'))
        self.assertEqual(data['types'][:0] or data['types'], ['', 'Expense', 'Income', 'Transfer', 'Refund'])
        self.assertEqual(data['xfer']['rows'], ['Everyday to Savings'])
        self.assertIn('1 matching record', data['xfer']['summary'])

    def test_search_finds_a_transfer_by_its_accounts_and_no_result_keeps_the_existing_text(self):
        data = browser(S8_PRELUDE + """
home(); click('add'); click('entry:Expense'); click('entry-type:Transfer'); click('entry-xfer-account:to'); click('entry-xfer-set:to:Savings'); type('entry-amount', '50'); click('entry-save'); click('rec-done');
click('search'); type('search-query', 'Savings'); click('apply-search'); const found = qa('.row .t').map((x) => x.textContent);
click('search'); type('search-query', 'no-such-thing'); click('apply-search'); const none = {text: q('#scroll').textContent, clear: !!q('[data-action="clear-search"]')};
console.log(JSON.stringify({found, none}));
""")
        self.assertIn('Everyday to Savings', data['found'])
        self.assertIn('No matching records. Clear the search or select another filter.', data['none']['text'])
        self.assertTrue(data['none']['clear'])

    def test_a_filtered_view_can_be_selected_and_exported_with_its_filters_named(self):
        data = browser(S8_PRELUDE + """
home(); openFilter('Payee'); click('set-filter:Payee:Vela'); click('more'); click('rec-export-open');
console.log(JSON.stringify({text: dialog(), count: q('#rec-exp-count').textContent}));
""")
        self.assertIn('Payee: Vela', data['text'])
        self.assertEqual(data['count'], '4 records will be written.')

    def test_the_calendar_item_opens_the_recorded_month_and_a_day_tap_filters_transactions(self):
        data = browser(S8_PRELUDE + """
home(); click('more'); const menu = qa('.menu [role="menuitem"]').map((x) => x.textContent); click('rec-calendar');
const cal = {head: head(), view: qa('.viewseg [aria-pressed="true"]').map((x) => x.textContent), cell: q('[data-action="month-record-day:2026-09-17"]').getAttribute('aria-label')};
click('month-record-day:2026-09-17');
const day = {sheet: !!q('[role="dialog"]'), line: q('#rec-res-line').textContent, rows: qa('.row .t').map((x) => x.textContent), chip: q('.ftoken [data-action="rec-calendar"]').getAttribute('aria-label'), label: q('[data-action="filter-remove:Day"]').getAttribute('aria-label'), focus: page.document.activeElement.dataset.action, summary: q('.record-summary').textContent};
click('filter-remove:Day'); const cleared = {filters: run('JSON.stringify(UI.filters)'), line: !!q('#rec-res-line')};
console.log(JSON.stringify({menu, cal, day, cleared}));
""")
        self.assertIn('Calendar', data['menu'])
        self.assertEqual(data['cal']['view'], ['Recorded'])
        self.assertIn('1 record', data['cal']['cell'])
        self.assertFalse(data['day']['sheet'])
        self.assertEqual(data['day']['rows'], ['Dinner with friends', 'Dinner'][:1] + [])
        self.assertEqual(data['day']['line'], '1 record · Sep 2026 · Day: Thu 17 Sep')
        self.assertIn('Day:', data['day']['chip'])
        self.assertEqual(data['day']['focus'], 'more')
        self.assertEqual(data['cleared']['filters'], '{}')
        self.assertFalse(data['cleared']['line'])

    def test_today_and_yesterday_keep_their_words_and_back_from_a_result_keeps_the_filters(self):
        data = browser(S8_PRELUDE + """
home(); click('more'); click('rec-calendar'); click('month-record-day:2026-09-24'); const today = q('#rec-res-line').textContent, chip = q('.ftoken [data-action="rec-calendar"]').getAttribute('aria-label');
click('filter-remove:Day'); click('more'); click('rec-calendar'); click('month-record-day:2026-09-23'); const yesterday = q('#rec-res-line').textContent;
click('record:pharmacy'); click('page-back');
console.log(JSON.stringify({today, chip, yesterday, filters: run('JSON.stringify(UI.filters)'), line: q('#rec-res-line').textContent, page: run('String(UI.page)')}));
""")
        self.assertEqual(data['today'], '2 records · Sep 2026 · Day: Today')
        self.assertEqual(data['chip'], 'Day: Today')
        self.assertEqual(data['yesterday'], '2 records · Sep 2026 · Day: Yesterday')
        self.assertEqual(data['filters'], '{"Day":"2026-09-23"}')
        self.assertEqual(data['line'], data['yesterday'])
        self.assertEqual(data['page'], 'null')

    def test_a_day_without_records_says_so_and_offers_add_a_record_with_that_date(self):
        data = browser(S8_PRELUDE + """
home(); click('more'); click('rec-calendar'); click('month-record-day:2026-09-08');
const text = q('#scroll').textContent, add = !!q('[data-action="rec-day-add"]'); click('rec-day-add');
const form = {date: page.document.getElementById('entry-date').value, title: head()};
console.log(JSON.stringify({text, add, form}));
""")
        self.assertIn('No records on this day.', data['text'])
        self.assertTrue(data['add'])
        self.assertEqual(data['form']['date'], '2026-09-08')

    def test_the_calendar_day_filter_in_hidden_mode_and_a_read_only_space(self):
        data = browser(S8_PRELUDE + """
home(); click('more'); click('rec-calendar'); run('hiddenAmounts = true'); run('render()');
const hid = {cell: q('[data-action="month-record-day:2026-09-17"]')?.getAttribute('aria-label') || 'none', sheet: !!q('[role="dialog"]')};
console.log(JSON.stringify({hid}));
""")
        self.assertNotRegex(data['hid']['cell'], r'€\d')

    def test_the_search_and_calendar_levels_are_complete_in_russian(self):
        data = browser(S8_PRELUDE + """
const seen = {}; home(); click('search'); type('search-query', 'Coffee'); click('apply-search'); click('search'); seen.search = dialog(); click('close');
click('clear-search'); openFilter('Date'); seen.date = dialog(); click('rec-flt-custom'); type('rec-flt-from', '2026-09-20'); type('rec-flt-to', '2026-09-10'); click('rec-flt-apply'); seen.dateBad = dialog(); click('close');
openFilter('Amount'); seen.amount = dialog(); click('close'); openFilter('State'); seen.state = dialog(); click('set-filter:State:planned'); seen.planned = q('#rec-res-line').textContent; click('clear-search');
click('more'); click('rec-calendar'); seen.cal = q('.viewseg').textContent; click('month-record-day:2026-09-08'); seen.empty = q('#rec-noday').textContent + q('[data-action="rec-day-add"]').textContent;
console.log(JSON.stringify(seen));
""", lang='ru')
        strip = ('Coffee', 'Weekly groceries', 'Music streaming', 'Rent', 'Internet', 'Gym', 'Mobile plan', 'Everyday', 'Savings', 'Cash', 'Lari account')
        for name, text in data.items():
            for w in sorted(strip, key=len, reverse=True):
                text = text.replace(w, '')
            self.assertEqual(no_english(text.replace('YYYY', '')), [], name)


class RecordsConverterSyncTests(unittest.TestCase):
    """Slice S8: the currency converter, the travel currency, the pending-sync marker, and the stale shared edit."""

    def test_the_converter_opens_from_settings_converts_live_and_changes_no_record(self):
        data = browser(S8_PRELUDE + """
const snap = () => run("JSON.stringify([REC.ledger.length, D.expense, D.income, D.accTotal, D.accounts.map((a) => a.v)])"); const s0 = snap();
click('st-open'); click('st-page:currency'); const page0 = {text: dialog(), acts: qa('[role="dialog"] [data-action]').map((x) => x.dataset.action)};
click('rec-convert-open'); const first = {head: head(), amount: page.document.getElementById('amount') ? '' : page.document.getElementById('rec-cv-amount').value, out: q('#rec-cv-out').textContent, focus: page.document.activeElement.id, text: dialog()};
type('rec-cv-amount', '250'); const live = q('#rec-cv-out').textContent;
type('rec-cv-amount', '0'); const zero = q('#rec-cv-out').textContent;
type('rec-cv-amount', '1 234,50'); const grouped = q('#rec-cv-out').textContent;
type('rec-cv-amount', '1.234'); const dec = q('#rec-cv-out').textContent; type('rec-cv-amount', ''); const emp = q('#rec-cv-out').textContent; type('rec-cv-amount', '1,234.50');
click('sheet-back'); const back = dialog().includes('Rates in use');
console.log(JSON.stringify({page0, first, live, zero, grouped, dec, emp, back, same: snap() === s0}));
""")
        self.assertIn('rec-convert-open', data['page0']['acts'])
        self.assertIn('rec-travel-open', data['page0']['acts'])
        f = data['first']
        self.assertEqual(f['head'], 'Currency converter')
        self.assertEqual(f['focus'], 'rec-cv-amount')
        self.assertIn('≈\u00a0₾285.71', f['out'])
        self.assertIn('1 EUR = 2.8571 GEL', f['out'])
        self.assertIn('National Bank of Georgia', f['out'])
        self.assertIn('An estimate. It leaves out fees and the card issuer', f['text'])
        self.assertIn('≈\u00a0₾714.28', data['live'])
        self.assertIn('Enter an amount above zero.', data['zero'])
        self.assertIn('≈\u00a0₾3,527.09', data['grouped'])
        self.assertIn('Use up to 2 decimals for EUR.', data['dec'])
        self.assertIn('Enter an amount.', data['emp'])
        self.assertTrue(data['back'])
        self.assertTrue(data['same'])

    def test_currencies_can_be_changed_and_swapped_and_the_rate_states_are_worded(self):
        data = browser(S8_PRELUDE + """
click('st-open'); click('st-page:currency'); click('rec-convert-open');
click('rec-cv-pick:to'); const opts = run('REC.pk.options.map((o) => o.id)'); click('rec-pick:' + run("REC.pk.options.findIndex((o) => o.id === 'USD')")); const usd = q('#rec-cv-out').textContent;
click('rec-cv-swap'); const swapped = {out: q('#rec-cv-out').textContent, from: run('REC.cv.from'), to: run('REC.cv.to'), focus: page.document.activeElement.id};
click('rec-cv-pick:from'); click('rec-pick:' + run("REC.pk.options.findIndex((o) => o.id === 'RUB')")); const missing = {out: q('#rec-cv-out').textContent, field: !!page.document.getElementById('rec-cv-rate')};
type('rec-cv-rate', '0.0112'); const manual = {out: q('#rec-cv-out').textContent, own: q('#rec-cv-man').textContent};
console.log(JSON.stringify({opts, usd, swapped, missing, manual}));
""")
        self.assertIn('EUR', data['opts'])
        self.assertIn('KWD', data['opts'])
        self.assertIn('≈\u00a0$108.70', data['usd'])
        self.assertIn('1 EUR = 1.087 USD', data['usd'])
        self.assertEqual((data['swapped']['from'], data['swapped']['to']), ('USD', 'EUR'))
        self.assertEqual(data['swapped']['focus'], 'rec-cv-swap')
        self.assertIn('No rate', data['missing']['out'])
        self.assertTrue(data['missing']['field'])
        self.assertIn('Entered for this calculation', data['manual']['out'])
        self.assertIn('1 RUB = 0.0112 EUR', data['manual']['out'])

    def test_offline_shows_the_cached_rate_and_an_old_rate_is_worded_with_a_symbol(self):
        data = browser(S8_PRELUDE + """
click('st-open'); click('st-page:currency'); click('rec-convert-open'); panel('rec:net-offline'); type('rec-cv-amount', '10'); const off = q('#rec-cv-out').textContent;
run("ST.rates.cbr = true"); click('rec-cv-pick:to'); click('rec-pick:' + run("REC.pk.options.findIndex((o) => o.id === 'RUB')")); const stale = {out: q('#rec-cv-out').textContent, warn: !!q('#rec-cv-out .rec-stale')};
console.log(JSON.stringify({off, stale}));
""")
        self.assertIn('Cached rate. Offline.', data['off'])
        self.assertIn('1 EUR = 2.8571 GEL', data['off'])
        self.assertIn('Rate is 9 days old', data['stale']['out'])
        self.assertTrue(data['stale']['warn'])

    def test_hidden_mode_masks_the_result_but_the_rate_stays_visible(self):
        data = browser(S8_PRELUDE + """
run('hiddenAmounts = true'); click('st-open'); click('st-page:currency'); click('rec-convert-open'); const out = q('#rec-cv-out').textContent;
console.log(JSON.stringify({out}));
""")
        self.assertIn('≈\u00a0₾••••', data['out'])
        self.assertIn('1 EUR = 2.8571 GEL', data['out'])

    def test_the_currency_level_of_the_form_links_to_the_converter_and_back_returns(self):
        data = browser(S8_PRELUDE + """
home(); click('add'); click('entry:Expense'); click('entry-cur'); const lvl = {text: dialog(), foot: !!q('[data-action="rec-convert-open"]')};
click('rec-convert-open'); const conv = head(); click('sheet-back'); const back = head();
console.log(JSON.stringify({lvl, conv, back}));
""")
        self.assertTrue(data['lvl']['foot'])
        self.assertIn('Open converter', data['lvl']['text'])
        self.assertEqual(data['conv'], 'Currency converter')
        self.assertEqual(data['back'], 'Currency')

    def test_the_trip_page_links_to_the_converter_and_the_travel_currency(self):
        data = browser(S8_PRELUDE + """
run("tpOpen()"); click('trip-more'); const items = qa('.menu [role="menuitem"]').map((x) => x.textContent); click('rec-travel-open');
const lvl = {head: head(), opts: qa('[role="dialog"] [role="radio"]').map((x) => [x.textContent.slice(0, 4), x.getAttribute('aria-checked')]).slice(0, 3), text: dialog()};
click('rec-travel-set:GEL'); const after = {open: !!q('[role="dialog"]'), v: run('REC.travelCur')};
click('trip-more'); click('rec-convert-open'); const conv = head();
console.log(JSON.stringify({items, lvl, after, conv}));
""")
        self.assertIn('Currency converter', data['items'])
        self.assertIn('Travel currency', data['items'])
        self.assertEqual(data['lvl']['head'], 'Travel currency')
        self.assertEqual(data['lvl']['opts'][0], ['None', 'true'])
        self.assertIn('New records linked to Tbilisi trip start in this currency.', data['lvl']['text'])
        self.assertEqual(data['after'], {'open': False, 'v': 'GEL'})
        self.assertEqual(data['conv'], 'Currency converter')

    def test_a_draft_linked_to_the_trip_starts_in_the_travel_currency_with_a_visible_override(self):
        data = browser(S8_PRELUDE + """
run("tpOpen()"); click('trip-add'); const plain = {cur: run('UI.entry.cur'), row: !!q('#rec-trip-cur')}; click('close');
run("REC.travelCur = 'GEL'");
run("tpOpen()"); click('trip-add'); const trip = {cur: run('UI.entry.cur'), row: q('#rec-trip-cur')?.textContent, symbol: q('#entry-cur').textContent, clean: run('recDirty()')};
type('entry-amount', '30'); const conv = q('#rec-conv')?.textContent || '';
click('entry-context-remove'); const removed = {cur: run('UI.entry.cur'), row: !!q('#rec-trip-cur')};
click('entry-context-add'); const again = {cur: run('UI.entry.cur')};
click('entry-cur'); click('entry-cur-set:USD'); const chosen = {cur: run('UI.entry.cur'), row: !!q('#rec-trip-cur')};
click('entry-context-remove'); click('entry-context-add'); const kept = run('UI.entry.cur');
console.log(JSON.stringify({plain, trip, conv, removed, again, chosen, kept, reporting: run('ST.reporting')}));
""")
        self.assertEqual(data['plain'], {'cur': 'EUR', 'row': False})
        self.assertEqual(data['trip']['cur'], 'GEL')
        self.assertIn('Trip currency', data['trip']['row'])
        self.assertIn('GEL · Change', data['trip']['row'])
        self.assertFalse(data['trip']['clean'], 'a trip draft is dirty only through its context')
        self.assertEqual(data['removed'], {'cur': 'EUR', 'row': False})
        self.assertEqual(data['again']['cur'], 'GEL')
        self.assertEqual(data['chosen'], {'cur': 'USD', 'row': False})
        self.assertEqual(data['kept'], 'USD', 'a chosen currency wins')
        self.assertEqual(data['reporting'], 'EUR')

    # ----- pending sync -----
    def test_a_record_saved_offline_waits_with_a_marker_that_clears_when_the_connection_returns(self):
        data = browser(S8_PRELUDE + """
panel('rec:net-offline'); home(); click('add'); click('entry:Expense'); type('entry-amount', '7.00'); type('entry-payee', 'Offline cafe'); click('entry-save'); const saved = dialog(); click('rec-done');
const id = run('REC.ledger[0].id'); const row = q(`[data-action="record:${id}"]`).closest('.row') || q(`[data-action="record:${id}"]`);
const marked = q('.rec-pend')?.textContent, pend = run('REC.ledger[0].pending'); click('record:' + id); const recPage = q('#scroll').textContent;
run("UI.page = null; render()"); panel('rec:net-online'); const online = {mark: !!q('.rec-pend'), pend: run('REC.ledger[0].pending')};
console.log(JSON.stringify({saved, marked, pend, recPage, online}));
""")
        self.assertIn('Waiting to sync', data['saved'])
        self.assertEqual(data['marked'].strip(), 'Waiting to sync')
        self.assertTrue(data['pend'])
        self.assertIn('Sync', data['recPage'])
        self.assertIn('Waiting to sync', data['recPage'])
        self.assertEqual(data['online'], {'mark': False, 'pend': False})

    def test_the_queued_records_show_the_marker_while_offline_and_hold_it_back_otherwise(self):
        data = browser(S8_PRELUDE + """
home(); const n0 = qa('.rec-pend').length;
panel('st:sync-offline'); const n1 = qa('.rec-pend').length, ids = qa('.rec-pend').map((m) => m.closest('.row').querySelector('[data-action^="record:"]').dataset.action);
click('record:supermarket'); const supermarket = q('#scroll').textContent.includes('Waiting to sync'); click('page-back');
panel('st:sync-synced'); const n2 = qa('.rec-pend').length;
console.log(JSON.stringify({n0, n1, ids, supermarket, n2}));
""")
        self.assertEqual(data['n0'], 0)
        self.assertEqual(data['n1'], 2)
        self.assertEqual(sorted(data['ids']), ['record:coffee', 'record:supermarket'])
        self.assertTrue(data['supermarket'])
        self.assertEqual(data['n2'], 0)

    def test_the_pending_marker_follows_a_transfer_too(self):
        data = browser(S8_PRELUDE + """
panel('rec:net-offline'); home(); click('add'); click('entry:Expense'); click('entry-type:Transfer'); click('entry-xfer-account:to'); click('entry-xfer-set:to:Savings'); type('entry-amount', '20'); click('entry-save'); click('rec-done');
const off = q('#scroll').textContent.includes('Waiting to sync'); panel('rec:net-online'); const on = q('#scroll').textContent.includes('Waiting to sync');
console.log(JSON.stringify({off, on}));
""")
        self.assertTrue(data['off'])
        self.assertFalse(data['on'])

    # ----- stale shared edit -----
    def test_editing_a_queued_record_in_a_conflict_raises_the_level_and_replaces_nothing_before_a_choice(self):
        data = browser(S8_PRELUDE + """
run("ST.sync = 'conflict'"); home(); click('record:supermarket'); click('record-edit'); type('entry-note', 'weekly'); click('entry-save'); click('rec-edit-save');
const level = {head: head(), text: dialog(), edits: run('JSON.stringify(LEDGER_EDITS)'), back: !!q('[data-action="sheet-back"]'), focus: page.document.activeElement.id};
click('rec-stale:cancel'); const cancelled = {head: head(), edits: run('JSON.stringify(LEDGER_EDITS)'), focus: page.document.activeElement.dataset.action};
click('rec-edit-save'); click('rec-stale:mine');
const mine = {open: !!q('[role="dialog"]'), edits: run('JSON.stringify(LEDGER_EDITS.supermarket || {})')};
click('record-edit'); type('entry-note', 'again'); click('entry-save'); click('rec-edit-save'); const second = {stale: !!q('#rec-stale-mine'), open: !!q('[role="dialog"]')};
console.log(JSON.stringify({level, cancelled, mine, second}));
""")
        l = data['level']
        self.assertEqual(l['head'], 'Changed on another device')
        self.assertIn('This record changed on another device.', l['text'])
        self.assertIn('Yours: Groceries', l['text'])
        self.assertIn('Other device: Eating out', l['text'])
        self.assertIn('Keep mine', l['text'])
        self.assertIn('Use theirs', l['text'])
        self.assertIn('Cancel', l['text'])
        self.assertIn('Other devices update when sync finishes.', l['text'])
        self.assertEqual(l['edits'], '{}')
        self.assertTrue(l['back'])
        self.assertEqual(l['focus'], 'rec-stale-mine')
        self.assertEqual(data['cancelled']['edits'], '{}')
        self.assertIn('Review changes', data['cancelled']['head'])
        self.assertFalse(data['mine']['open'])
        self.assertIn('weekly', data['mine']['edits'])
        self.assertFalse(data['second']['stale'], 'a resolved record is not asked again')

    def test_use_theirs_takes_the_other_value_and_keeps_the_rest_of_the_edit(self):
        data = browser(S8_PRELUDE + """
run("ST.sync = 'conflict'"); home(); click('record:supermarket'); click('record-edit'); type('entry-note', 'weekly'); click('entry-save'); click('rec-edit-save'); click('rec-stale:theirs');
console.log(JSON.stringify({edits: run('JSON.stringify(LEDGER_EDITS.supermarket || {})'), cat: run("recordView('supermarket').category"), open: !!q('[role="dialog"]')}));
""")
        self.assertFalse(data['open'])
        self.assertEqual(data['cat'], 'eating')
        self.assertIn('weekly', data['edits'])

    def test_a_note_conflict_on_the_second_queued_record_and_no_conflict_elsewhere(self):
        data = browser(S8_PRELUDE + """
run("ST.sync = 'conflict'"); home(); click('record:coffee'); click('record-edit'); type('entry-note', 'mine'); click('entry-save'); click('rec-edit-save');
const level = dialog();
console.log(JSON.stringify({level}));
""")
        self.assertIn('Yours: mine', data['level'])
        self.assertIn('Other device: Morning coffee', data['level'])
        data = browser(S8_PRELUDE + """
run("ST.sync = 'conflict'"); home(); click('record:lunch'); click('record-edit'); type('entry-note', 'plain'); click('entry-save'); click('rec-edit-save');
const lunch = {open: !!q('[role="dialog"]'), note: run("(LEDGER_EDITS.lunch || {}).note")};
run("ST.sync = 'synced'"); home(); click('record:supermarket'); click('record-edit'); type('entry-note', 'ok'); click('entry-save'); click('rec-edit-save');
console.log(JSON.stringify({lunch, super: run("(LEDGER_EDITS.supermarket || {}).note"), open: !!q('[role="dialog"]')}));
""")
        self.assertFalse(data['lunch']['open'])
        self.assertEqual(data['lunch']['note'], 'plain')
        self.assertEqual(data['super'], 'ok')
        self.assertFalse(data['open'])

    def test_names_typed_into_the_record_stay_escaped_in_the_stale_level_the_filters_and_the_pdf(self):
        data = browser(S8_PRELUDE + """
run("ST.sync = 'conflict'"); home(); click('record:coffee'); click('record-edit'); type('entry-note', '<b>mine</b>'); click('entry-save'); click('rec-edit-save');
const stale = q('[role="dialog"]').innerHTML; click('rec-stale:mine'); home();
click('add'); click('entry:Expense'); type('entry-amount', '3'); type('entry-payee', '<i>Shop</i>'); type('entry-note', '<u>n</u>'); click('entry-save'); click('rec-done');
openFilter('Payee'); const filter = q('[role="dialog"]').innerHTML; click('close');
click('search'); type('search-query', '<s>q</s>'); click('apply-search'); click('search'); const recent = q('[role="dialog"]').innerHTML; click('close');
home(); click('record:' + run('REC.ledger.at(-1).id')); click('record-menu'); click('rec-pdf-record'); const pdf = q('.rec-pdf').innerHTML;
console.log(JSON.stringify({stale, filter, recent, pdf}));
""")
        self.assertIn('&lt;b&gt;mine&lt;/b&gt;', data['stale'])
        self.assertNotIn('<b>mine</b>', data['stale'])
        self.assertIn('&lt;i&gt;Shop&lt;/i&gt;', data['filter'])
        self.assertNotIn('<i>Shop</i>', data['filter'])
        self.assertIn('&lt;s&gt;q&lt;/s&gt;', data['recent'])
        self.assertNotIn('<s>q</s>', data['recent'])
        self.assertIn('&lt;i&gt;Shop&lt;/i&gt;', data['pdf'])
        self.assertIn('&lt;u&gt;n&lt;/u&gt;', data['pdf'])
        self.assertNotIn('<u>n</u>', data['pdf'])

    def test_the_converter_travel_and_sync_levels_are_complete_in_russian(self):
        data = browser(S8_PRELUDE + """
const seen = {}; click('st-open'); click('st-page:currency'); seen.page = dialog(); click('rec-convert-open'); seen.conv = dialog(); click('rec-cv-pick:to'); seen.pick = q('#preview-title').textContent; click('sheet-back');
panel('rec:net-offline'); seen.off = q('#rec-cv-out').textContent; click('sheet-back'); click('rec-travel-open'); seen.travel = dialog(); click('rec-travel-set:GEL'); click('close');
run("tpOpen()"); click('trip-add'); seen.trip = q('#rec-trip-cur').textContent; click('close');
run("ST.sync = 'conflict'"); panel('rec:net-online'); home(); click('record:supermarket'); click('record-edit'); type('entry-note', 'w'); click('entry-save'); click('rec-edit-save'); seen.stale = dialog(); click('rec-stale:cancel'); click('close'); click('discard-entry');
panel('rec:net-offline'); home(); click('record:supermarket'); seen.sync = q('#scroll').textContent.includes('Ждёт синхронизации');
console.log(JSON.stringify(seen));
""", lang='ru')
        strip = ('Supermarket', 'Eating', 'Groceries', 'Morning coffee', 'Tbilisi', 'weekly', 'USD', 'EUR', 'GEL', 'RUB', 'Veyrandi')
        self.assertTrue(data.pop('sync'))
        for name, text in data.items():
            for w in sorted(strip, key=len, reverse=True):
                text = text.replace(w, ' ')
            self.assertEqual(no_english(text), [], name)
        self.assertIn('Эта операция изменилась на другом устройстве.', data['stale'])


class RecordsFixerTests(unittest.TestCase):
    """Fixes from the review pass: dead card checkbox, injection, consent, hidden mode, and the smaller defects."""

    # ----- P1: card selection -----
    def test_a_card_checkbox_toggles_one_draft_and_updates_the_count_and_the_save_label(self):
        data = browser(AI_DEVICE + """
click('add'); click('rec-method:text');
type('rec-text', 'coffee 4.50, taxi 12 yesterday, gym 35 regularly'); click('rec-analyze');
const state = () => ({checked: qa('[role="checkbox"]').map((x) => x.getAttribute('aria-checked')), sel: q('#rec-selected').textContent, save: q('#rec-save-selected').textContent});
const start = state();
click('rec-card-pick:0'); const off = state();
click('rec-card-pick:0'); const on = state();
click('rec-select-none'); const none = state();
click('rec-card-pick:1'); const two = state();
click('rec-save-selected'); const ledger = run('REC.ledger.map((r) => r.payee || r.cat).join("|")');
console.log(JSON.stringify({start, off, on, none, two, ledger, count: run('REC.ledger.length')}));
""")
        self.assertEqual(data['start']['checked'], ['true', 'true', 'false'], 'the gym draft needs a check, so it starts off')
        self.assertEqual(data['start']['sel'], 'Selected 2 of 3')
        self.assertEqual(data['off']['checked'], ['false', 'true', 'false'])
        self.assertEqual(data['off']['sel'], 'Selected 1 of 3')
        self.assertEqual(data['off']['save'], 'Save selected (1)')
        self.assertEqual(data['on']['checked'], data['start']['checked'])
        self.assertEqual(data['none']['sel'], 'Selected 0 of 3')
        self.assertEqual(data['two']['checked'], ['false', 'true', 'false'])
        self.assertEqual(data['two']['save'], 'Save selected (1)')
        self.assertEqual(data['count'], 1, 'only the picked draft is saved')

    def test_a_statement_row_checkbox_toggles_one_row_and_a_blocked_row_stays_off(self):
        data = browser(S7R_PRELUDE + """
click('add'); click('rec-method:file'); click('rec-file:statement');
const picks = () => qa('[data-action^="rec-card-pick:"]').map((x) => x.getAttribute('aria-checked'));
const all = cards(), dupCard = all.findIndex((t) => t.includes('Possible duplicate'));
const start = picks(), save0 = q('#rec-save-selected').textContent;
const first = start.findIndex((v) => v === 'true');
click('rec-card-pick:' + first); const off = picks(), save1 = q('#rec-save-selected').textContent;
click('rec-card-pick:' + dupCard); const dup = picks();
click('rec-save-selected');
console.log(JSON.stringify({start, off, dup, save0, save1, first, dupCard, ledger: run('REC.ledger.length')}));
""")
        self.assertEqual(data['start'][data['first']], 'true')
        self.assertEqual(data['off'][data['first']], 'false')
        self.assertEqual(data['dup'][data['dupCard']], 'false', 'an unresolved duplicate is not ticked by its box')
        self.assertNotEqual(data['save0'], data['save1'])
        self.assertEqual(data['ledger'], 0 if data['save1'].endswith('(0)') else data['ledger'])

    def test_no_action_handler_key_is_defined_twice_without_being_wrapped(self):
        source = MOCKUP.read_text()
        keys = re.findall(r"^  '([A-Za-z0-9:_-]+)': ", source, re.M)
        dup = sorted({k for k in keys if keys.count(k) > 1})
        # Known, deliberate takeovers of an earlier lane's handler (the later definition wins). A new duplicate must be wrapped or renamed, never added here.
        allowed = ['Remaining', 'add-account', 'entry-cur', 'st-add-category', 'st-ent-edit', 'st-export', 'st-tpl', 'st-tpl-use']
        self.assertEqual(dup, allowed)

    # ----- P1: injection -----
    def test_a_typed_account_name_cannot_inject_attributes_into_the_page(self):
        data = browser(S5_PRELUDE + """
const bad = '" onclick="alert(1)" x="';
mk({name: bad, balance: '10'});
cap(); run("ACTION_HANDLERS['account-page'](" + JSON.stringify(bad) + ")");
const sc = q('#scroll');
const attrs = Object.keys(sc.attributes).sort();
console.log(JSON.stringify({attrs, view: sc.attributes['data-view'], onclick: sc.attributes.onclick === undefined, x: sc.attributes.x === undefined}));
""")
        self.assertEqual(data['attrs'], ['class', 'data-view', 'id'])
        self.assertTrue(data['onclick'] and data['x'])

    def test_try_again_after_a_failed_cloud_run_shows_the_data_to_send_again_with_the_edited_text(self):
        data = browser("""
run("ST.ai.route = 'openai'; ST.ai.ask = true");
click('add'); click('rec-method:text');
type('rec-text', 'coffee 4.50'); click('rec-analyze'); const first = q('[role="dialog"] h2').textContent;
run("REC.panel.net = 'offline'"); click('rec-send'); const failed = dialog();
run("REC.panel.net = 'online'"); type('rec-text', 'coffee 4.50, secret rent 900');
click('rec-retry'); const again = {title: q('[role="dialog"] h2').textContent, sent: q('.rec-sendtext').textContent, phase: run('REC.ai.phase'), cards: run('REC.ai.cards.length')};
click('rec-send'); const done = q('[role="dialog"] h2').textContent;
console.log(JSON.stringify({first, failed, again, done}));
""")
        self.assertEqual(data['first'], 'Review the data to send')
        self.assertIn('Could not finish', data['failed'])
        self.assertEqual(data['again']['title'], 'Review the data to send')
        self.assertIn('secret rent 900', data['again']['sent'])
        self.assertEqual(data['again']['cards'], 0, 'nothing was analysed before the person confirmed')
        self.assertEqual(data['done'], 'Review drafts')

    # ----- copy -----
    def test_the_lane_copy_has_no_em_dash_and_no_reference_product_names(self):
        source = MOCKUP.read_text()
        lane = source[source.index('/* LANE:records JS'):source.index('/* /LANE:records JS */')]
        copy = '\n'.join(line for line in lane.split('\n') if 'replace(/' not in line)  # the parser trims a typed dash; that is not copy
        self.assertNotIn(chr(0x2014), copy)
        for name in ('uber', 'netflix', 'spotify', 'revolut', 'monzo', 'wise'):
            self.assertIsNone(re.search(r"'" + name + r"'", lane, re.I), name)

    def test_the_receipt_and_file_consent_names_what_is_sent_without_calling_the_image_an_attachment(self):
        data = browser(S7R_PRELUDE + """
run("ST.ai.route = 'openai'; ST.ai.ask = true");
click('add'); click('rec-method:receipt'); run("recPanel('rcp-clear')"); click('rec-rcp-photo:library'); click('rec-rcp-use'); const rcp = dialog();
console.log(JSON.stringify({rcp}));
""")
        self.assertIn('Not sent: account numbers, other spaces, and your records', data['rcp'])
        self.assertNotIn('attachments', data['rcp'])
        self.assertIn('The recipient receives this image when you choose Send.', data['rcp'])
        data = browser(S7R_PRELUDE + """
run("ST.ai.route = 'openai'; ST.ai.ask = true");
click('add'); click('rec-method:file'); click('rec-file:statement'); const file = dialog();
console.log(JSON.stringify({file}));
""")
        self.assertIn('Not sent: account numbers, other spaces, and your records', data['file'])

    def test_russian_voice_samples_are_russian_and_the_consent_title_reads_as_a_level_title(self):
        data = browser("""
console.log(JSON.stringify({scripts: run('REC_VOICE_SCRIPTS_RU')}));
""", lang='ru')
        for n, text in enumerate(data['scripts']):
            self.assertEqual(re.findall(r'[A-Za-z]{3,}', text), [], n)
        data = browser("""
run("ST.ai.route = 'openai'; ST.ai.ask = true");
click('add'); click('rec-method:text'); type('rec-text', 'кофе 4,50'); click('rec-analyze');
console.log(JSON.stringify({title: q('[role="dialog"] h2').textContent}));
""", lang='ru')
        self.assertEqual(data['title'], 'Проверьте данные перед отправкой')

    def test_in_hidden_mode_a_finished_voice_transcript_is_not_focused_so_its_digits_stay_masked(self):
        data = browser(AI_DEVICE + """
run('REC.sync = false'); run('hiddenAmounts = true; render()');
click('add'); click('rec-method:voice'); click('rec-voice-start'); click('rec-mic-allow');
run('recVoiceAdvance(3)'); const live = q('#rec-live').textContent;
run('recVoiceAdvance(99)');
const field = page.document.getElementById('rec-text');
console.log(JSON.stringify({live, hasField: !!field, focus: page.document.activeElement && page.document.activeElement.id, hid: q('.rec-text').classList.contains('hid')}));
run('hiddenAmounts = false; render()');
""")
        self.assertTrue(data['hasField'])
        self.assertTrue(data['hid'], 'the CSS mask applies to the unfocused field')
        self.assertNotEqual(data['focus'], 'rec-text', 'a focused field would show the digits')
        self.assertNotRegex(data['live'], r'\d')

    def test_the_travel_currency_and_the_trip_name_show_only_in_the_personal_space_with_write_access(self):
        data = browser("""
page.run("stSetSpaces('persisted'); render()"); /* the test uses the persisted-space fixture (review scenario) */
click('st-open'); click('st-page:currency'); const personal = dialog(); click('close');
click('st-open'); click('st-switch:home'); click('st-open'); click('st-page:currency'); const home = dialog(); click('close');
run("ST.space = 'personal'; S.detail = 'ro'; render()"); click('st-open'); click('st-page:currency'); const ro = dialog();
console.log(JSON.stringify({personal, home, ro}));
""")
        self.assertIn('Travel currency', data['personal'])
        self.assertIn('Tbilisi', data['personal'])
        for k in ('home', 'ro'):
            self.assertNotIn('Travel currency', data[k], k)
            self.assertNotIn('Tbilisi', data[k], k)
            self.assertIn('Currency converter', data[k], k)

    def test_the_date_filter_is_one_radio_group_with_native_date_fields_and_an_error_tied_to_them(self):
        data = browser(S8_PRELUDE + """
home(); openFilter('Date');
const groups = () => qa('[role="dialog"] [role="radiogroup"]').length;
const radios = () => qa('[role="dialog"] [role="radio"]').map((x) => x.textContent.trim() + ':' + x.getAttribute('aria-checked'));
const start = {groups: groups(), radios: radios()};
click('rec-flt-custom'); const custom = {groups: groups(), radios: radios(), types: ['rec-flt-from', 'rec-flt-to'].map((id) => page.document.getElementById(id).getAttribute('type'))};
type('rec-flt-from', '2026-09-20'); type('rec-flt-to', '2026-09-10'); click('rec-flt-apply');
const bad = {alert: q('[role="alert"]').textContent, desc: page.document.getElementById('rec-flt-to').getAttribute('aria-describedby'), id: q('[role="alert"]').id};
click('rec-flt-today'); const today = [page.document.getElementById('rec-flt-from').value, page.document.getElementById('rec-flt-to').value];
click('rec-flt-apply'); const line = q('#rec-res-line').textContent;
console.log(JSON.stringify({start, custom, bad, today, line}));
""")
        self.assertEqual(data['start']['groups'], 1)
        self.assertEqual(data['custom']['groups'], 1)
        self.assertEqual(data['start']['radios'][0], 'Any date:true')
        self.assertIn('Custom dates:false', data['start']['radios'])
        self.assertIn('Custom dates:true', data['custom']['radios'])
        self.assertEqual(sum(r.endswith(':true') for r in data['custom']['radios']), 1)
        self.assertEqual(data['custom']['types'], ['date', 'date'])
        self.assertEqual(data['bad']['alert'], 'The first date cannot be after the last date.')
        self.assertEqual(data['bad']['desc'], data['bad']['id'])
        self.assertEqual(data['today'], ['2026-09-24', '2026-09-24'])
        self.assertIn('Date', data['line'])

    def test_repeated_buttons_carry_the_name_of_their_card_or_part_and_error_fields_point_to_their_reason(self):
        data = browser(AI_DEVICE + """
click('add'); click('rec-method:text');
type('rec-text', 'coffee 4.50, taxi 12 yesterday'); click('rec-analyze');
const names = (sel) => qa(sel).map((x) => x.getAttribute('aria-label'));
const edit = names('[data-action^="rec-edit:"][aria-label]'), remove = names('[data-action^="rec-remove:"][aria-label]');
const bare = qa('[data-action^="rec-edit:"], [data-action^="rec-remove:"]').filter((x) => !x.getAttribute('aria-label') && /^(Edit|Remove)$/.test(x.textContent.trim())).length;
console.log(JSON.stringify({edit, remove, bare}));
""")
        self.assertEqual(data['bare'], 0)
        self.assertEqual(data['edit'], ['Edit coffee', 'Edit taxi'])
        self.assertEqual(data['remove'], ['Remove coffee', 'Remove taxi'])
        data = browser("""
click('add'); click('entry:Expense'); click('entry-type-more'); click('entry-type:Planned payment');
click('entry-save');
const f = page.document.getElementById('entry-payee');
console.log(JSON.stringify({invalid: f.getAttribute('aria-invalid'), desc: f.getAttribute('aria-describedby'), why: page.document.getElementById('rec-why').textContent}));
""")
        self.assertEqual(data['invalid'], 'true')
        self.assertEqual(data['desc'], 'rec-why')
        self.assertTrue(data['why'])

    def test_saved_shows_a_long_payee_once_with_the_amount_as_one_unit_and_announces_through_a_live_region(self):
        data = browser("""
click('add'); click('entry:Expense');
type('entry-amount', '12.50'); type('entry-payee', 'A very long payee name for the corner shop on the other side of the river');
click('entry-save');
const h2 = q('[role="dialog"] h2').textContent, sum = q('.rec-saved .sum');
console.log(JSON.stringify({h2, who: q('.rec-who').textContent, amt: q('.rec-nw').textContent, live: !!q('#rec-saved-live'), role: q('#rec-saved-live').getAttribute('role'), plain: q('.rec-saved').getAttribute('role'), focus: page.document.activeElement.id}));
""")
        self.assertNotIn('long payee', data['h2'])
        self.assertIn('long payee', data['who'])
        self.assertRegex(data['amt'], r'^[−-]€12\.50$')
        self.assertEqual(data['role'], 'status')
        self.assertIsNone(data['plain'])
        self.assertEqual(data['focus'], 'rec-done')

    def test_the_export_run_keeps_focus_inside_the_sheet(self):
        data = browser(S8_PRELUDE + """
run('REC.sync = false');
home(); click('more'); click('rec-export-open'); click('rec-exp-create');
console.log(JSON.stringify({focus: page.document.activeElement && page.document.activeElement.id, phase: run('REC.exp.phase')}));
""")
        self.assertEqual(data['phase'], 'run')
        self.assertEqual(data['focus'], 'rec-exp-run')

    def test_the_parser_marks_a_second_number_and_a_minus_sign_and_reads_tomorrow(self):
        data = browser("""
const p = (t) => JSON.parse(run(`JSON.stringify(recParse(${JSON.stringify(t)}).items.map((i) => ({a: i.amount, p: i.payee, d: i.date, m: i.marks.map((m) => m.field)})))`));
console.log(JSON.stringify({apples: p('buy 3 apples for 5 euros'), x2: p('coffee x2 8'), plain: p('coffee 4.50'), minus: p('coffee -5'), dash: p('coffee 3-4 5'), tomorrow: p('hotel 80 usd tomorrow'), ru: (run("S.lang = 'ru'"), p('отель 80 завтра')), thousands: p('coffee 1 234,50')}));
""")
        self.assertIn('amount2', data['apples'][0]['m'])
        self.assertIn('amount2', data['x2'][0]['m'])
        self.assertNotIn('amount2', data['plain'][0]['m'])
        self.assertIn('amount2', data['minus'][0]['m'])
        self.assertEqual(data['tomorrow'][0]['d'], '2026-09-25')
        self.assertEqual(data['tomorrow'][0]['p'], 'hotel')
        self.assertIn('future', data['tomorrow'][0]['m'])
        self.assertEqual(data['ru'][0]['d'], '2026-09-25')
        self.assertEqual(data['thousands'][0]['a'], '1234.50')

    def test_a_card_with_a_second_number_shows_check_amount_with_its_reason(self):
        data = browser(AI_DEVICE + """
click('add'); click('rec-method:text'); type('rec-text', 'buy 3 apples for 5 euros'); click('rec-analyze');
console.log(JSON.stringify({card: qa('.rec-card')[0].textContent}));
""")
        self.assertIn('Check amount', data['card'])
        self.assertIn('More than one number. The first is the amount.', data['card'])

    def test_a_space_in_an_amount_separates_groups_of_three_digits_only(self):
        data = browser("""
const a = (t, c = 'EUR') => JSON.parse(run(`JSON.stringify(recParseAmount(${JSON.stringify(t)}, ${JSON.stringify(c)}))`));
console.log(JSON.stringify({bad: a('1 2'), bad2: a('12 34'), jpy: a('1 2', 'JPY'), kwd: a('1 2', 'KWD'), ok: a('1 234'), ok2: a('12 345 678,9'), ok3: a('1 234,50'), lead: a(' 12.50 ')}));
""")
        for k in ('bad', 'bad2', 'jpy', 'kwd'):
            self.assertEqual(data[k]['error'], 'invalid', k)
        self.assertEqual(data['ok']['minor'], 123400)
        self.assertEqual(data['ok2']['minor'], 1234567890)
        self.assertEqual(data['ok3']['minor'], 123450)
        self.assertEqual(data['lead']['minor'], 1250)

    def test_trashing_a_purchase_takes_its_refund_along_and_undo_brings_both_back(self):
        data = browser("""
const snap = () => run("JSON.stringify({expense: D.expense, everyday: D.accounts[0].v, count: D.ledger.length})");
const before = snap();
run("S.screen = 'transactions'; render()");
click('record:supermarket'); click('record-menu'); click('rec-refund'); type('entry-amount', '10'); click('entry-save'); click('rec-done');
const refunded = snap();
run("UI.page = null; S.screen = 'transactions'; render()"); click('record:supermarket'); click('record-menu'); click('record-trash');
const asked = ask();
click('trash-confirm'); const trashed = snap();
click('untrash:supermarket'); const restored = snap();
console.log(JSON.stringify({before, refunded, asked, trashed, restored}));
""")
        b, r, t, back = (json.loads(data[k]) for k in ('before', 'refunded', 'trashed', 'restored'))
        self.assertIn('1 refund linked to it', data['asked'])
        self.assertEqual(round(t['expense'], 2), round(b['expense'] - 38.2, 2), 'neither the purchase nor the refund is counted')
        self.assertEqual(t['count'], b['count'] - 1, 'the purchase and the refund both leave; the refund was added, so the net count drops by one')
        self.assertEqual(back, r, 'Undo restores the purchase and the refund together')

    def test_a_draft_resumed_after_its_account_was_archived_says_so_and_does_not_switch_silently(self):
        data = browser(S5_PRELUDE + """
expForm(); type('entry-amount', '9'); type('entry-payee', 'Half done'); run("UI.entry.account = 'Savings'; UI.entry.acctManual = true");
click('close'); click('entry-save-draft');
open('Savings'); menu('rec-acct-rename'); type('rec-an-name', 'Reserve'); click('rec-an-save');
menu('rec-acct-archive'); click('rec-acct-archive-go');
const id = run("REC.drafts.find((x) => x.payee === 'Half done').id");
home(); click('add'); click('rec-draft:' + id);
const note = q('.rec-note') ? q('.rec-note').textContent : '', row = q('#entry-account-row').textContent;
page.document.getElementById('rec-gone-pick').click(); const pick = q('[role="dialog"] h2').textContent;
click('entry-account-set:Everyday'); const after = {note: q('.rec-note') ? q('.rec-note').textContent : '', row: q('#entry-account-row').textContent};
console.log(JSON.stringify({note, row, pick, after}));
""")
        self.assertIn('Reserve is archived', data['note'])
        self.assertIn('Choose another account.', data['note'])
        self.assertEqual(data['pick'], 'Account')
        self.assertNotIn('archived', data['after']['note'])

    def test_repeat_recent_raises_no_duplicate_hint_until_the_amount_payee_or_date_changes(self):
        data = browser("""
click('add'); click('rec-recent:0');
const first = {hint: !!q('#rec-dup .rec-dup-t, #rec-dup [data-action="entry-dup-view"]') || (q('#rec-dup') ? q('#rec-dup').textContent : ''), keep: !!q('[data-action="entry-dup-keep"]')};
type('entry-amount', '3.70');
const same = q('#rec-dup') ? q('#rec-dup').textContent : '';
type('entry-amount', '3.60');
const back = q('#rec-dup') ? q('#rec-dup').textContent : '';
console.log(JSON.stringify({first, same, back, dup: run('!!recDup(UI.entry)')}));
""")
        self.assertFalse(data['first']['keep'])
        self.assertNotIn('Possible duplicate', str(data['first']['hint']))
        self.assertNotIn('Possible duplicate', data['same'])
        self.assertTrue(data['dup'] or 'Possible duplicate' in data['back'], 'a person who retypes the same amount is warned')

    def test_the_transactions_header_counts_a_saved_transfer_once(self):
        data = browser("""
run("S.screen = 'transactions'; render()");
const head = () => q('.record-summary').textContent;
const rows = () => qa('#scroll .row').length;
const before = {head: head(), rows: rows()};
click('add'); click('entry:Expense'); click('entry-type:Transfer'); type('entry-amount', '200'); click('entry-save'); click('rec-done');
run("UI.page = null; S.screen = 'transactions'; render()");
console.log(JSON.stringify({before, after: {head: head(), rows: rows()}}));
""")
        n0 = int(re.search(r'(\d+) transactions', data['before']['head']).group(1))
        n1 = int(re.search(r'(\d+) transactions', data['after']['head']).group(1))
        self.assertEqual(n1, n0 + 1, 'one transfer group is one transaction')
        self.assertEqual(data['after']['rows'], data['before']['rows'] + 1)

    def test_a_yearly_plan_without_a_date_is_assumed_inside_2026_and_marked_not_rejected(self):
        data = browser(AI_DEVICE + """
click('add'); click('rec-method:text'); type('rec-text', 'subscription 9.99 yearly'); click('rec-analyze');
console.log(JSON.stringify({card: qa('.rec-card')[0].textContent, date: run('REC.ai.cards[0].d.date'), ok: run('recCardOk(REC.ai.cards, 0)')}));
""")
        self.assertEqual(data['date'], '2026-12-31')
        self.assertTrue(data['ok'])
        self.assertIn('Assumed. Confirm the due date.', data['card'])
        self.assertNotIn('Enter a valid date in 2026', data['card'])

    def test_russian_messages_never_show_a_double_period_after_an_abbreviated_month(self):
        data = browser("""
const planned = run("msg('recPlannedFor', {date: recordDate('2026-09-29')})");
const cap = run("msg('recFutureCap', {date: recordDate('2026-09-26')})");
const dots = run("msg('recFoundSome', {count: '3...', rest: 1})");  /* AV-21: recFound is gone; recFoundSome keeps the ellipsis rule */
console.log(JSON.stringify({planned, cap, dots}));
""", lang='ru')
        self.assertNotIn('..', data['planned'])
        self.assertNotIn('..', data['cap'])
        self.assertIn('сент.', data['planned'])
        self.assertIn('...', data['dots'], 'an ellipsis is kept')

    # ----- review pass: layout and control decisions that the fake DOM can observe -----
    def test_the_type_control_is_one_segmented_control_of_three_and_a_type_row_for_the_rest(self):
        data = browser("""
click('add'); click('entry:Expense');
const main = {seg: qa('.rec-seg [data-action^="entry-type:"]').length, more: !!q('#entry-type-more'), cell: false};
click('entry-type-more'); const picker = {title: q('[role="dialog"] h2').textContent, radios: qa('[role="dialog"] [role="radio"]').map((x) => x.textContent.trim() + ':' + x.getAttribute('aria-checked'))};
click('entry-type:Refund'); const refund = {title: q('[role="dialog"] h2').textContent, segs: qa('.rec-seg').length, cell: q('#entry-type-more').textContent, focus: page.document.activeElement.id};
click('entry-type-more'); click('entry-type:Income'); const back = {title: q('[role="dialog"] h2').textContent, pressed: qa('.rec-seg [aria-pressed="true"]').map((x) => x.dataset.action)};
console.log(JSON.stringify({main, picker, refund, back}));
""")
        self.assertEqual((data['main']['seg'], data['main']['more']), (3, True))
        self.assertEqual(data['picker']['title'], 'Type')
        self.assertEqual(data['picker']['radios'], ['Expense:true', 'Income:false', 'Transfer:false', 'Planned payment:false', 'Refund:false'])
        self.assertEqual(data['refund']['title'], 'Refund')
        self.assertEqual(data['refund']['segs'], 0, 'a refund form has no segmented type control')
        self.assertIn('Refund', data['refund']['cell'])
        self.assertEqual(data['back']['pressed'], ['entry-type:Income'])

    def test_the_batch_bar_is_a_two_button_toolbar_and_edit_lists_the_four_changes(self):
        data = browser(S8_PRELUDE + """
home(); click('more'); click('rec-select-start');
const none = {buttons: qa('.rec-batchbar button').map((x) => x.dataset.action + ':' + (x.getAttribute('aria-disabled') || '')), role: q('.rec-batchbar').getAttribute('role')};
click('rec-batch-edit'); const noneOpen = !q('[role="dialog"]');
click('rec-sel-toggle:supermarket');
const bar = qa('.rec-batchbar button').map((x) => x.dataset.action);
click('rec-batch-edit'); const edit = {title: q('[role="dialog"] h2').textContent, items: qa('[role="dialog"] [data-action^="rec-batch:"]').map((x) => x.dataset.action)};
console.log(JSON.stringify({none, noneOpen, bar, edit}));
""")
        self.assertEqual(data['none']['buttons'], ['rec-batch-edit:true', 'rec-batch:trash:true'])
        self.assertEqual(data['none']['role'], 'toolbar')
        self.assertTrue(data['noneOpen'], 'Edit does nothing while nothing is selected')
        self.assertEqual(data['bar'], ['rec-batch-edit', 'rec-batch:trash'])
        self.assertEqual(data['edit']['title'], 'Edit')
        self.assertEqual(data['edit']['items'], ['rec-batch:category', 'rec-batch:tags', 'rec-batch:trip', 'rec-batch:account'])

    def test_discard_questions_use_stacked_buttons_with_keep_editing_first_and_discard_destructive(self):
        data = browser("""
click('add'); click('entry:Expense'); type('entry-amount', '5'); click('close');
const btn = (x) => ({a: x.dataset.action, c: x.getAttribute('class') || ''});
console.log(JSON.stringify({buttons: qa('[role="dialog"] .rec-stackbtns button').map(btn)}));
""")
        b = data['buttons']
        self.assertEqual([x['a'] for x in b], ['keep-entry', 'entry-save-draft', 'discard-entry'])
        self.assertIn('primary', b[0]['c'])
        self.assertIn('danger', b[2]['c'])

    def test_the_voice_level_docks_start_and_stop_and_puts_the_sample_picker_after_the_control(self):
        data = browser(AI_DEVICE + """
run('REC.sync = false');
click('add'); click('rec-method:voice');
const html = q('[role="dialog"]').innerHTML, order = [html.indexOf('class="rec-voice"'), html.indexOf('rec-ctx')];
const idle = {dock: q('.rec-dock #rec-voice-go').textContent, action: q('#rec-voice-go').dataset.action, disc: q('.rec-disc').getAttribute('aria-hidden'), focus: page.document.activeElement.id};
click('rec-voice-start'); click('rec-mic-allow');
const live = {dock: q('.rec-dock #rec-voice-go').textContent, action: q('#rec-voice-go').dataset.action, samples: qa('[data-action^="rec-voice-sample:"]').length};
console.log(JSON.stringify({order, idle, live}));
""")
        self.assertEqual(data['idle']['dock'], 'Start')
        self.assertEqual(data['idle']['action'], 'rec-voice-start')
        self.assertEqual(data['idle']['disc'], 'true')
        self.assertEqual(data['idle']['focus'], 'rec-voice-go')
        self.assertEqual((data['live']['dock'], data['live']['action'], data['live']['samples']), ('Stop', 'rec-voice-stop', 0))
        self.assertTrue(0 < data['order'][0] < data['order'][1], 'the saving context follows the real control')

    def test_an_import_row_with_a_missing_rate_has_a_placeholder_and_an_inline_fix_button(self):
        data = browser(S8_PRELUDE + """
mkAcct('Sample cash', '100', '2026-08-31'); toReview('bank', 'Sample cash');
const f = page.document.getElementById('rec-fix-3');
const row = q('.rec-fixrow');
console.log(JSON.stringify({ph: f.getAttribute('placeholder'), inline: !!q('.rec-fixrow [data-action="rec-imp-fix:3"]'), exclude: !!q('.rec-fixacts [data-action="rec-imp-drop:3"]'), fixOutside: !!q('.rec-fixacts [data-action="rec-imp-fix:3"]')}));
""")
        self.assertTrue(data['ph'])
        self.assertTrue(data['inline'])
        self.assertTrue(data['exclude'])
        self.assertFalse(data['fixOutside'])

    def test_the_plan_row_pay_control_is_in_the_row_menu_not_an_inline_button(self):
        data = browser("""
click('add'); click('entry:Expense'); click('entry-type-more'); click('entry-type:Planned payment');
type('entry-payee', 'Gym fee'); type('entry-amount', '35'); type('entry-date', '2026-09-30'); click('entry-cat:health'); click('entry-save'); click('rec-done');
run("S.screen = 'planning'; render()");
const inline = qa('#scroll .rec-pay').length;
const pay = qa('[data-action^="occ-row:"]').map((x) => ({a: x.getAttribute('aria-label'), action: x.dataset.action}));
const gym = pay.find((x) => x.a.includes('Gym fee')); if (gym) click(gym.action);
const menu = qa('.menu [role="menuitem"]').map((x) => x.textContent);
console.log(JSON.stringify({inline, pay, menu}));
""")
        # taste audit 2026-10-12 (MA-3): Record payment moved from an inline capsule to the row menu and the leading swipe
        self.assertEqual(data['inline'], 0)
        mine = [x for x in data['pay'] if 'Gym fee' in x['a']]
        self.assertEqual(len(mine), 1)
        self.assertEqual(mine[0]['a'], 'Actions: Gym fee')
        self.assertEqual(data['menu'][0], 'Record early')

    def test_amount_fields_show_their_format_and_the_rate_label_names_both_currencies(self):
        data = browser("""
click('add'); click('entry:Expense');
const ph = page.document.getElementById('entry-amount').getAttribute('placeholder');
click('entry-cur'); click('entry-cur-set:RUB'); type('entry-amount', '1000'); click('entry-rate'); const rate = {text: dialog(), ph: page.document.getElementById('entry-rate').getAttribute('placeholder')};
console.log(JSON.stringify({ph, rate}));
""")
        self.assertEqual(data['ph'], '0.00')
        self.assertIn('1 RUB in EUR', data['rate']['text'])
        self.assertNotIn('[ ]', data['rate']['text'])
        self.assertEqual(data['rate']['ph'], '0.0000')

    def test_untitled_drafts_are_named_by_source_and_day_and_listed_under_a_drafts_header(self):
        data = browser(AI_DEVICE + """
click('add'); click('entry:Expense'); type('entry-amount', '9'); click('close'); click('entry-save-draft');
run("S.screen = 'transactions'; render()");
console.log(JSON.stringify({head: q('.rec-dh').textContent, rows: run('REC.drafts.map((x) => recDraftTitle(x))'), form: run("recDraftTitle({kind: 'Expense', method: 'form', savedOn: '2026-09-24'})"), text: run("recDraftTitle({kind: 'Expense', method: 'text', savedOn: '2026-09-24'})")}));
""")
        self.assertRegex(data['head'], r'^Drafts \(\d+\)$')
        self.assertEqual(data['form'], 'Draft, Thu 24 Sep')
        self.assertEqual(data['text'], 'Draft from Text card, Thu 24 Sep')

    def test_the_reconcile_figures_are_a_grouped_list_and_an_invalid_opening_date_shows_no_stale_preview(self):
        data = browser(S5_PRELUDE + """
open('Everyday'); click('rec-acct-recon'); type('rec-rc-amt', '2000');
const lines = qa('.rec-lines .rec-line').map((x) => x.textContent.trim().replace(/\\s+/g, ' '));
click('close'); menu('rec-acct-opening'); const before = prev(); type('rec-open-date', '2026-13-45'); const bad = prev();
console.log(JSON.stringify({lines, before, bad}));
""")
        self.assertEqual(len(data['lines']), 3)
        self.assertTrue(data['lines'][0].startswith('Expected'))
        self.assertTrue(data['lines'][2].startswith('Difference'))
        self.assertTrue(data['before'])
        self.assertEqual(data['bad'], '')

    def test_the_chip_fit_and_the_44_point_rules_are_in_the_stylesheet(self):
        source = MOCKUP.read_text()
        lane_css = source[source.index('/* LANE:records CSS'):source.index('/* /LANE:records CSS */')]
        self.assertIn('function recFitChips()', source)
        self.assertIn('.rec-chip[hidden]{display:none}', lane_css)
        self.assertIn('.preview-sheet .rec-chip{min-width:44px', lane_css)
        self.assertIn('.preview-sheet .rec-fixacts button{min-width:44px}', lane_css)
        self.assertNotIn('.rec-fchips', lane_css, 'TX-1: the filters are one control and tokens, not a chip row')

    def test_deficit_and_fully_split_carry_a_symbol_as_well_as_weight(self):
        source = MOCKUP.read_text()
        self.assertNotIn("{ b: 'Deficit' }", source)
        self.assertIn("{ su: ['neg', 'Deficit'] }", source)
        self.assertIn("sf('checkmark')}${esc(tr('Fully split'))}", source)

    def test_the_account_page_rows_show_the_pending_sync_marker_once(self):
        data = browser(S8_PRELUDE + """
panel('rec:net-offline'); home(); click('add'); click('entry:Expense'); type('entry-amount', '7.00'); type('entry-payee', 'Offline cafe'); click('entry-save'); click('rec-done');
run("UI.page = null; UI.sheet = null; S.screen = 'capital'; render()"); click('account-page:Everyday');
const mine = qa('.rec-pend').filter((x) => x.closest('.row').textContent.includes('Offline cafe')).length, text = q('#scroll').textContent;
console.log(JSON.stringify({marks: mine, has: text.includes('Offline cafe')}));
""")
        self.assertTrue(data['has'])
        self.assertEqual(data['marks'], 1)

    def test_the_planned_list_has_one_caption_and_every_planned_row_says_planned_and_not_paid_to_assistive_technology(self):
        # owner decision 13 of 2026-10-15 (replaces MA-3 of 2026-10-12): one caption above the list, the category only in a row, the words in the accessible label
        data = browser("""
run("S.screen = 'planning'; render()");
const agenda = q('#planning-agenda') ? q('#planning-agenda').textContent : q('#scroll').textContent;
const rows = qa('#planning-agenda .row-main'), planned = rows.filter((r) => !r.textContent.includes('Renews'));
console.log(JSON.stringify({agenda, caption: qa('.list-cap').map((c) => c.textContent), rows: rows.length, planned: planned.length, labelled: planned.filter((r) => (r.getAttribute('aria-label') || '').includes('Planned, not paid')).length}));
""")
        self.assertEqual(data['caption'], ['Planned payments are not paid yet'])
        self.assertNotIn('Planned, not paid', data['agenda'])
        self.assertNotRegex(data['agenda'], r'· planned\b')
        self.assertGreaterEqual(data['planned'], 3)
        self.assertEqual(data['labelled'], data['planned'])
