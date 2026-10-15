"""Design audit round 2 of 2026-10-15, flows and sheets (R2F): template checks of the fixes; this does not render a browser."""
import json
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
const flat = (s) => text(s).replace(/\\u00a0/g, ' ');
const dialog = () => flat('[role="dialog"]');
"""


def run_script(script, boot="page.run('render()'); "):
    return subprocess.run(
        ["node", "-e", "const assert = require('node:assert/strict'); "
         f"const {{loadMockup}} = require({json.dumps(str(RUNTIME))}); "
         f"const page = loadMockup({json.dumps(str(MOCKUP))}); " + boot + PRELUDE + script],
        cwd=ROOT, capture_output=True, text=True, check=False, timeout=90,
    )


class AuditOct15FlowsTests(unittest.TestCase):
    def assert_script(self, script, boot="page.run('render()'); "):
        result = run_script(script, boot)
        self.assertEqual(result.returncode, 0, result.stderr + result.stdout)
        return result.stdout

    # R2F-01: a read-only space draws no editing control, so no Cover action
    def test_read_only_planning_has_no_cover_action(self):
        self.assert_script("""
            run("S.screen='planning'; S.detail='rw'; render()");
            assert.ok(qa('[data-action^="cover:"]').length >= 2, 'the editable space offers Cover on the over envelopes');
            run("S.detail='ro'; render()");
            assert.equal(qa('[data-action^="cover:"]').length, 0, 'no Cover action in a read-only space');
        """)

    # R2F-07: one status line under the space label says why Add is missing (DESIGN.md section 13)
    def test_read_only_root_screens_state_the_reason(self):
        self.assert_script("""
            for (const screen of ['overview', 'transactions', 'planning', 'capital']) {
              run("S.detail='rw'; S.screen='" + screen + "'; render()");
              assert.equal(qa('.rostat').length, 0, screen + ' editable: no status line');
              run("S.detail='ro'; render()");
              assert.equal(qa('.rostat').length, 1, screen + ' read-only: one status line');
              assert.ok(/Read-only space/.test(flat('.rostat')), flat('.rostat'));
            }
            run("S.lang='ru'; render()");
            assert.ok(/Только для чтения|только для чтения/.test(flat('.rostat')), flat('.rostat'));
        """)

    # R2F-04: Anna's 10.00 is a repayment to the owner who paid the whole trip, so the row never says she paid it
    def test_trip_member_repayment_reads_paid_back(self):
        self.assert_script("""
            run("UI.page='trip'; render()");
            const members = flat('#scroll');
            assert.ok(/You.*Owner · paid €48\\.03 · share €24\\.01/.test(members), 'the owner paid the whole trip: ' + members.slice(-600));
            assert.ok(/Member · paid back €10\\.00 · share €24\\.02/.test(members), 'a repayment is paid back, not paid');
            assert.ok(!/Member · paid €10/.test(members));
            run("S.lang='ru'; render()");
            assert.ok(/Участник · возвращено 10,00\\s?€ · доля 24,02\\s?€/.test(flat('#scroll')) || /возвращено/.test(flat('#scroll')), flat('#scroll').slice(-500));
        """)

    # R2F-20: the join preview is a card (space, role, rights) with Join and Decline under it and an empty link field below
    def test_join_preview_leads_with_the_card_and_clears_the_field(self):
        self.assert_script("""
            run("stSetSpaces('persisted'); render()");
            click('st-open'); click('st-join');
            q('#st-join-link').value = 'veyrandi://join/studio'; click('st-join-preview');
            const html = q('[role="dialog"]').innerHTML, body = dialog();
            assert.ok(body.includes('You join as Viewer'), body);
            assert.ok(!/Link checked|ends studio|veyrandi:\\/\\/join/.test(body), 'no token read-out: ' + body);
            assert.ok(html.indexOf('st-invite') < html.indexOf('st-join-accept'), 'the card comes before Join');
            assert.ok(html.indexOf('st-join-accept') < html.indexOf('st-join-link'), 'Join and Decline come before the link field');
            assert.equal(q('#st-join-link').value, '', 'the checked link leaves the field empty');
            run("S.lang='ru'; render()");
            assert.ok(/Ваша роль: [А-Яа-я]+/.test(dialog()), dialog());
        """)

    # R2F-21: a person who cannot invite sees no invitation links; each member row names the role only
    def test_viewer_members_page_hides_invitations_and_repeated_rights(self):
        self.assert_script("""
            run("stSetSpaces('persisted'); stSpace('home').members.find((x) => x.id === 'you').role = 'Viewer'; ST.space = 'home'; render()");
            click('st-open'); click('st-page:members');
            const body = dialog();
            assert.ok(!/Invitation link|Invitations|#1|expires/.test(body), 'a viewer sees no invitation: ' + body);
            assert.ok(!/Can read records|Can add records/.test(body), 'member rows state the role only: ' + body);
            assert.ok(/Anna.*Editor/.test(body) && /Lev.*Viewer/.test(body), body);
            click('close');
            run("stSpace('home').members.find((x) => x.id === 'you').role = 'Owner'; render()");
            click('st-open'); click('st-page:members');
            assert.ok(/Invitations/.test(dialog()) && /#1/.test(dialog()), 'the owner still manages invitations');
        """)

    # R2F-26: each side of a sync conflict shows the value both started from and when it changed
    def test_sync_conflict_rows_show_the_earlier_value_and_time(self):
        self.assert_script("""
            run("ST.sync = 'conflict'; render()");
            click('st-open'); click('st-page:sync');
            const body = dialog();
            assert.ok(/You.*was €1,150\\.00 · changed 23 Sep, 18:10.*€1,250\\.00/.test(body), body);
            assert.ok(/Anna.*was €1,150\\.00 · changed 23 Sep, 18:32.*€1,200\\.00/.test(body), body);
            run("hiddenAmounts = true; render()");
            click('st-open'); click('st-page:sync');
            assert.ok(!/1,150|1,250|1,200/.test(dialog()), 'hidden mode masks the earlier value: ' + dialog());
        """)
