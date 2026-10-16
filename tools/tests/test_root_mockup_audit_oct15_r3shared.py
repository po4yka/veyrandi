"""Design audit round 3 of 2026-10-15, shared spaces and sheets (R3B): template checks of the fixes; this does not render a browser."""
import json
from decimal import Decimal
import os
import pathlib
import subprocess
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
MOCKUP = pathlib.Path(os.environ.get("MOCKUP_PATH", ROOT / "docs/design/mockups/root-screens.html"))
RUNTIME = ROOT / "tools/tests/mockup_runtime.cjs"
PRELUDE = """
const q = (s) => page.document.querySelector(s), qa = (s) => page.document.querySelectorAll(s);
const run = (s) => page.run(s);
const click = (a) => { const el = q('[data-action="' + a + '"]'); assert.ok(el, 'no control for ' + a); el.click(); };
const text = (s) => { const el = q(s); assert.ok(el, 'no element for ' + s); return el.textContent; };
const flat = (s) => text(s).replace(/\\u00a0|\\u202f/g, ' ');
const dialog = () => flat('[role="dialog"]');
const scroll = () => flat('#scroll');
const family = (screen) => run("stSetSpaces('records'); ACTION_HANDLERS['st-switch']('family'); S.screen='" + screen + "'; render()");
"""

# The seeded records of the space Family, written here as Decimal strings: [date, payee, signed amount, author]
FAMILY = [
    ("2026-09-05", "Shared top-up", "300.00", "you"),
    ("2026-09-12", "Kalia", "-36.80", "anna"),
    ("2026-09-15", "Metro cards", "-12.00", "you"),
    ("2026-09-18", "Pharmacy", "-18.90", "anna"),
    ("2026-09-20", "City utilities", "-54.20", "you"),
    ("2026-09-22", "Pomo", "-24.00", "you"),
    ("2026-09-24", "Vela", "-41.30", "anna"),
]
INCOME = sum(Decimal(a) for _, _, a, _ in FAMILY if Decimal(a) > 0)
EXPENSE = -sum(Decimal(a) for _, _, a, _ in FAMILY if Decimal(a) < 0)
DIFFERENCE = INCOME - EXPENSE


def run_script(script, boot="page.run('render()'); "):
    return subprocess.run(
        ["node", "-e", "const assert = require('node:assert/strict'); "
         f"const {{loadMockup}} = require({json.dumps(str(RUNTIME))}); "
         f"const page = loadMockup({json.dumps(str(MOCKUP))}); " + boot + PRELUDE + script],
        cwd=ROOT, capture_output=True, text=True, check=False, timeout=90,
    )


class AuditOct15SharedTests(unittest.TestCase):
    def assert_script(self, script, boot="page.run('render()'); "):
        result = run_script(script, boot)
        self.assertEqual(result.returncode, 0, result.stderr + result.stdout)
        return result.stdout

    def test_expectations_are_independent_of_the_artifact(self):
        self.assertEqual((INCOME, EXPENSE, DIFFERENCE), (Decimal("300.00"), Decimal("187.20"), Decimal("112.80")))

    # R3B-01: a space that holds records has the Overview of Personal over its own records
    def test_family_overview_is_built_from_its_records(self):
        self.assert_script(f"""
            family('overview');
            assert.equal(run('D.spaceId'), undefined, 'outside a render D stays the model of Personal');
            const d = JSON.parse(run("JSON.stringify((() => {{ const m = recSpaceD(stSpace('family')); return {{ spaceId: m.spaceId, income: m.income, expense: m.expense, diff: m.diff, n: m.monthActual.length }}; }})())"));
            assert.deepEqual(d, {{spaceId: 'family', income: {INCOME}, expense: {EXPENSE}, diff: {DIFFERENCE}, n: {len(FAMILY)}}}, 'the model of the space is derived from its records');
            const body = scroll();
            assert.ok(body.includes('+€{DIFFERENCE}'), 'the hero is the difference of the space: ' + body.slice(0, 200));
            assert.ok(body.includes('€{INCOME}') && body.includes('€{EXPENSE}'), 'the summary sentence states income and expense');
            assert.ok(qa('.chead').length >= 1 && /Over time/.test(body), 'the Cash flow chart of Personal');
            const titles = [...qa('.tile-h, .sec h2, .sec .sh')].map((x) => x.textContent.trim()).join('|');
            for (const title of ['Week', 'Top spending', 'Accounts', 'Categories']) assert.ok(titles.includes(title), title + ' in ' + titles);
            for (const title of ['Upcoming', 'Liabilities', 'Assets', 'Net worth', 'Goal', 'Insight']) assert.ok(!titles.includes(title), title + ' has no data in the space: ' + titles);
            assert.ok(!qa('[data-action="customize"]').length, 'the arrangement of a space is the default one');
            assert.ok(body.includes('Family account'), 'the Accounts block lists the space account');
            run("ACTION_HANDLERS['st-switch']('personal'); S.screen='overview'; render()");
            assert.equal(run('D.expense'), 1378.22, 'Personal reads the demo ledger');
        """)

    # R3B-01, R3B-02: Transactions of the space has the period control, the scope line, day totals, and rows without the repeated date
    def test_family_transactions_have_the_scope_line_period_and_day_totals(self):
        self.assert_script(f"""
            family('transactions');
            const body = scroll();
            assert.ok(body.includes('{len(FAMILY)} transactions · 1–24 Sep · all accounts'), 'scope line: ' + body.slice(0, 300));
            assert.ok(qa('[data-action^="period:"]').length >= 1 || /Sep 2026/.test(body), 'the period control');
            const heads = [...qa('.gh-bar')].map((x) => x.textContent.replace(/\\u00a0/g, ' '));
            assert.equal(heads.length, {len(FAMILY)}, 'one day header for each day: ' + heads.join('|'));
            assert.ok(heads.some((x) => x.includes('Thu 24 Sep') && x.includes('€41.30')), 'a day header carries its total: ' + heads.join('|'));
            const metas = [...qa('.rows .s')].map((x) => x.textContent);
            assert.ok(metas.length >= {len(FAMILY)}, 'rows');
            assert.ok(metas.every((x) => !/\\b(Mon|Tue|Wed|Thu|Fri|Sat|Sun) \\d/.test(x)), 'the row meta omits the day of its header: ' + metas.join('|'));
        """)

    # R3B-01: Analytics of the space reports its own expense and categories, and keeps the Personal reports out
    def test_family_analytics_reports_its_own_records(self):
        self.assert_script(f"""
            family('analytics');
            const body = scroll();
            assert.ok(body.includes('€{EXPENSE}'), 'the expense of the space: ' + body.slice(0, 300));
            assert.ok(body.includes('Groceries') && body.includes('Housing'), 'its categories');
            assert.ok(body.includes('Cash flow') && body.includes('Categories'), 'its reports');
            for (const word of ['September story', 'Tbilisi trip', 'Places']) assert.ok(!body.includes(word), word + ' is a Personal report');
            assert.ok(!qa('.an-fact-rows').length, 'no Personal insight rows');
        """)

    # R3B-01: the same screens work in Russian, with the seeded names in the app language
    def test_family_names_follow_the_language(self):
        self.assert_script("""
            run("S.lang='ru'");
            family('transactions');
            const body = scroll();
            assert.ok(body.includes('Семейный счёт'), 'the seeded account in Russian: ' + body.slice(0, 300));
            assert.ok(!body.includes('Family account'));
            assert.equal(run("stName(stSpace('family'))"), 'Семья');
            assert.ok(/7 операц/.test(body), 'the scope line in Russian: ' + body.slice(0, 300));
        """)

    # R3B-22: a record of a shared space names its author
    def test_shared_records_name_their_author(self):
        self.assert_script("""
            family('transactions');
            const metas = [...qa('.rows .s')].map((x) => x.textContent);
            assert.ok(metas.some((x) => /Groceries · Family account · Anna$/.test(x)), metas.join('|'));
            assert.ok(metas.some((x) => /Housing · Family account · You$/.test(x)), metas.join('|'));
            run("UI.page='record:fam-7'; render()");
            assert.ok(/Added by\\s*Anna/.test(scroll()), 'the record page: ' + scroll().slice(-400));
            run("S.lang='ru'; render()");
            assert.ok(/Автор\\s*Анна/.test(scroll()), 'Russian record page');
        """)

    def test_a_new_record_of_a_shared_space_has_an_author_and_personal_has_none(self):
        self.assert_script("""
            family('transactions');
            const res = run("recSave(recNewDraft({kind:'Expense', payee:'Bakery', amount:'6.80', cat:'eating', date:'2026-09-23', account:'Family account'})).ok");
            assert.equal(res, true);
            assert.equal(run('REC.ledger.at(-1).by'), 'you');
            run("ACTION_HANDLERS['st-switch']('personal'); S.screen='transactions'; render()");
            run("recSave(recNewDraft({kind:'Expense', payee:'Bakery', amount:'6.80', cat:'eating', date:'2026-09-23', account:'Everyday'}))");
            assert.equal(run('REC.ledger.at(-1).by'), undefined, 'a private space names no author');
            assert.ok(![...qa('.rows .s')].some((x) => /· You$/.test(x.textContent)), 'no author in Personal');
        """)

    # R3B-16: one account is its own total; the toolbar holds the one Add account action
    def test_capital_shows_the_total_from_two_accounts_and_one_add_action(self):
        self.assert_script("""
            family('capital');
            assert.equal(qa('[data-action="add-account"]').length, 1, 'the toolbar action only');
            assert.ok(q('.toolbar .tb.add[data-action="add-account"]'), 'it is the toolbar action');
            let head = q('.page .sh') ? q('.page .sh').textContent : '';
            assert.ok(!/€2,312\\.80/.test([...qa('.sec .sh, .sec header')].map((x) => x.textContent).join(' ')), 'one account: no total beside the heading');
            run("stSpace('family').accounts.push({id:'fa2', name:'Holidays', type:'savings', cur:'EUR', balance:500, openDate:'2026-09-01'}); render()");
            const heads = [...qa('.sec .sh, .sec header')].map((x) => x.textContent.replace(/\\u00a0/g, ' ')).join(' ');
            assert.ok(/€2,812\\.80/.test(heads), 'two accounts: the total shows ' + heads);
        """)

    # R3B-17: an invitation is named by its number, never "#1"
    def test_members_name_an_invitation_without_a_hash(self):
        self.assert_script("""
            run("stSetSpaces('persisted'); ACTION_HANDLERS['st-switch']('home'); render()");
            click('st-open'); click('st-page:members');
            const body = dialog();
            assert.ok(/Invitation 1/.test(body) && /Viewer · expires/.test(body), body);
            assert.ok(!/#1|Invitation link/.test(body), 'no hash and no generic title: ' + body);
            run("S.lang='ru'; render()");
            assert.ok(/Приглашение 1/.test(dialog()) && !/№1/.test(dialog()), dialog());
        """)

    # R3B-01: the fixture state renders without a script, and the plain persisted scenario keeps the empty Home space only
    def test_the_address_key_opens_the_space_with_records(self):
        self.assert_script("""
            run("S.spaces = 'one'; ST.space = 'personal'");
            page.location.hash = '#screen=transactions&spaces=records&space=family'; run('readHash(); render()');
            assert.equal(run('ST.space'), 'family');
            assert.deepEqual(JSON.parse(run('JSON.stringify(ST.spaces.map((x) => x.id))')), ['personal', 'home', 'family']);
            assert.ok(scroll().includes('7 transactions'), scroll().slice(0, 200));
            page.location.hash = '#screen=transactions&spaces=persisted'; run('readHash(); render()');
            assert.deepEqual(JSON.parse(run('JSON.stringify(ST.spaces.map((x) => x.id))')), ['personal', 'home']);
            assert.equal(run('ST.space'), 'personal', 'the seeded space leaves with its scenario');
        """)



if __name__ == "__main__":
    unittest.main()
