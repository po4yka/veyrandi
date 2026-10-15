"""More menu audit of 2026-10-07: every ellipsis control opens one anchored menu; this does not render a browser."""
import json
import pathlib
import subprocess
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
MOCKUP = ROOT / "docs/design/mockups/root-screens.html"


def browser(script):
    result = subprocess.run(
        ["node", "-e", "const assert = require('node:assert/strict'); "
         "const {loadMockup} = require('./tools/tests/mockup_runtime.cjs'); "
         "const page = loadMockup(process.argv[1]); page.run('render()'); "
         "const q = (s) => page.document.querySelector(s); "
         "const items = () => [...page.document.querySelectorAll('.menu [role=\"menuitem\"]')].map((b) => b.textContent); "
         + script, str(MOCKUP)],
        cwd=ROOT, capture_output=True, text=True, check=False, timeout=60,
    )
    if result.returncode != 0:
        raise AssertionError(result.stderr + result.stdout)
    return json.loads(result.stdout.strip().splitlines()[-1])


class RootMockupMoreMenuTests(unittest.TestCase):
    def test_root_more_is_a_menu_button_with_screen_commands(self):
        data = browser("""
const out = {};
for (const id of ['overview', 'transactions', 'planning', 'capital', 'analytics']) {
  q('[data-go="' + id + '"]').click();
  const more = q('[data-action="more"]');
  assert.equal(more.getAttribute('aria-haspopup'), 'menu', id);
  assert.equal(more.getAttribute('aria-expanded'), 'false', id);
  more.click();
  const menu = q('.menu');
  assert.ok(menu && menu.getAttribute('role') === 'menu', id + ' opens a menu');
  assert.equal(q('[data-action="more"]').getAttribute('aria-expanded'), 'true', id);
  assert.equal(page.document.activeElement, menu.querySelector('[role="menuitem"]'), id + ' focus enters the menu');
  out[id] = { items: items(), separators: menu.querySelectorAll('[role="separator"]').length, dialog: !!q('[role="dialog"]') };
  q('.menu-dim').click();
  out[id].closed = [!q('.menu'), page.document.activeElement.getAttribute('aria-label')];
}
console.log(JSON.stringify(out));
""")
        self.assertEqual(data['overview']['items'], ['Hide amounts', 'Customize Overview'])
        self.assertEqual(data['transactions']['items'], ['Hide amounts', 'Select', 'Import a bank file', 'Export records', 'Calendar', 'Trash'])
        self.assertEqual(data['planning']['items'], ['Hide amounts', 'Month calendar', 'Edit budget', 'Add subscription', 'Plans', 'New purchase', 'New expense or event', 'Life tools', 'Purchase decisions'])
        self.assertEqual(data['capital']['items'], ['Hide amounts', 'Snapshots', 'Valuation basis', 'Add account', 'Reorder accounts', 'Capital records'])
        self.assertEqual(data['analytics']['items'], ['Hide amounts', 'Compare periods', 'Categories report', 'Places report', 'Export report'])
        for screen, view in data.items():
            self.assertFalse(view['dialog'], screen)
            self.assertGreaterEqual(view['separators'], 1, screen)
            self.assertEqual(view['closed'], [True, 'More'], screen)
            self.assertNotIn('About this preview', view['items'])

    def test_keyboard_moves_in_the_menu_and_escape_returns_focus(self):
        data = browser("""
q('[data-go="transactions"]').click(); q('[data-action="more"]').click();
const menu = q('.menu'); const active = () => page.document.activeElement.textContent;
const out = { first: active() };
menu.dispatchEvent({type: 'keydown', key: 'ArrowDown'}); out.down = active();
menu.dispatchEvent({type: 'keydown', key: 'ArrowUp'}); out.up = active();
menu.dispatchEvent({type: 'keydown', key: 'ArrowUp'}); out.wrapUp = active();
menu.dispatchEvent({type: 'keydown', key: 'End'}); out.end = active();
menu.dispatchEvent({type: 'keydown', key: 'ArrowDown'}); out.wrapDown = active();
menu.dispatchEvent({type: 'keydown', key: 'Escape'});
out.escape = [!q('.menu'), page.document.activeElement.getAttribute('aria-label'), q('[data-action="more"]').getAttribute('aria-expanded')];
console.log(JSON.stringify(out));
""")
        self.assertEqual(data['first'], 'Hide amounts')
        self.assertEqual(data['down'], 'Select')
        self.assertEqual(data['up'], 'Hide amounts')
        self.assertEqual(data['wrapUp'], 'Trash')
        self.assertEqual(data['end'], 'Trash')
        self.assertEqual(data['wrapDown'], 'Hide amounts')
        self.assertEqual(data['escape'], [True, 'More', 'false'])

    def test_menu_items_route_and_return_focus_to_more(self):
        data = browser("""
const out = {};
q('[data-go="transactions"]').click(); q('[data-action="more"]').click(); q('.menu [data-action="privacy"]').click();
out.hidden = [page.run('hiddenAmounts'), !q('.menu'), page.document.activeElement.getAttribute('aria-label'), q('#scroll').textContent.includes('Amounts are hidden')];
q('[data-action="more"]').click(); out.hiddenItems = items(); q('.menu [data-action="privacy"]').click();
q('[data-go="capital"]').click(); q('[data-action="more"]').click(); q('.menu [data-action="capital-snapshots"]').click();
out.snapshots = [q('[role="dialog"]').textContent.includes('Snapshots'), !q('.menu'), page.run('UI.returnAction')];
q('[data-action="close"]').click(); out.afterSheet = page.document.activeElement.getAttribute('aria-label');
q('[data-action="more"]').click(); q('.menu [data-action="add-account"]').click();
out.unavailable = q('[role="dialog"]').textContent; q('[data-action="close"]').click(); out.afterUnavailable = page.document.activeElement.getAttribute('aria-label');
q('[data-action="more"]').click(); q('[data-go="analytics"]').click(); out.afterTab = [!q('.menu'), page.run('UI.menu')];
console.log(JSON.stringify(out));
""")
        self.assertEqual(data['hidden'], [True, True, 'More', True])
        self.assertEqual(data['hiddenItems'][0], 'Show amounts')
        self.assertEqual(data['snapshots'], [True, True, 'more'])
        self.assertEqual(data['afterSheet'], 'More')
        self.assertIn('Add account', data['unavailable'])
        self.assertIn('Create account', data['unavailable'])
        self.assertEqual(data['afterUnavailable'], 'More')
        self.assertEqual(data['afterTab'], [True, None])

    def test_trash_lists_trashed_records_and_restores_them(self):
        data = browser("""
const out = {};
q('[data-go="transactions"]').click(); q('[data-action="record:supermarket"]').click();
q('[data-action="record-menu"]').click();
out.recordMenu = [...page.document.querySelectorAll('.menu [role="menuitem"]')].map((b) => [b.textContent, b.getAttribute('class') || '']);
q('.menu [data-action="record-trash"]').click(); q('[data-action="trash-confirm"]').click();
out.trashed = [page.run('[...TRASHED]'), page.run('UI.page')];
if (page.run('UI.page')) q('[data-action="page-back"]').click();
q('[data-go="transactions"]').click(); q('[data-action="more"]').click(); q('.menu [data-action="trash"]').click();
out.sheet = q('[role="dialog"]').textContent;
q('[data-action="untrash:supermarket"]').click();
out.restored = [q('[role="dialog"]').textContent, page.run('[...TRASHED]'), page.document.activeElement.getAttribute('role')];
q('[data-action="close"]').click(); out.focus = page.document.activeElement.getAttribute('aria-label');
console.log(JSON.stringify(out));
""")
        self.assertEqual(data['recordMenu'], [['Change category', ''], ['Duplicate', ''], ['Record a refund', ''], ['Save as template', ''], ['Split', ''], ['Create PDF', ''], ['Link to plans', ''], ['Move to Trash', 'danger']])
        self.assertEqual(data['trashed'][0], ['supermarket'])
        self.assertIn('Vela', data['sheet'])
        self.assertIn('Thu 24 Sep · Groceries · Everyday', data['sheet'])
        self.assertIn('Restore', data['sheet'])
        self.assertNotRegex(data['sheet'], r'€\d')
        self.assertIn('Trash is empty.', data['restored'][0])
        self.assertEqual(data['restored'][1], [])
        self.assertEqual(data['restored'][2], 'dialog')
        self.assertEqual(data['focus'], 'More')

    def test_read_only_space_keeps_only_reading_routes(self):
        data = browser("""
q('[data-act="detail:ro"]').click(); const out = {};
for (const id of ['overview', 'transactions', 'planning', 'capital', 'analytics']) { q('[data-go="' + id + '"]').click(); q('[data-action="more"]').click(); out[id] = items(); q('.menu-dim').click(); }
console.log(JSON.stringify(out));
""")
        self.assertEqual(data['overview'], ['Hide amounts', 'Customize Overview'])
        self.assertEqual(data['transactions'], ['Hide amounts', 'Export records', 'Calendar'])
        self.assertEqual(data['planning'], ['Hide amounts', 'Month calendar', 'Plans', 'Life tools', 'Purchase decisions'])
        self.assertEqual(data['capital'], ['Hide amounts', 'Snapshots', 'Valuation basis', 'Capital records'])
        self.assertEqual(data['analytics'], ['Hide amounts', 'Compare periods', 'Categories report', 'Places report', 'Export report'])

    def test_russian_menu_labels_and_other_more_controls(self):
        data = browser("""
q('[data-act="lang:ru"]').click(); const out = {};
for (const id of ['transactions', 'analytics']) { q('[data-go="' + id + '"]').click(); q('[data-action="more"]').click(); out[id] = [q('[data-action="more"]').getAttribute('aria-label'), q('.menu').getAttribute('aria-label'), items()]; q('.menu-dim').click(); }
q('[data-act="lang:en"]').click();
q('[data-go="planning"]').click(); page.run("handleAction('subscription:' + D.subs[0].n)");
const sub = q('[data-action^="pl-sub-menu:"]'); out.subButton = [sub.getAttribute('aria-haspopup'), sub.getAttribute('aria-expanded')]; sub.click();
out.sub = [...page.document.querySelectorAll('.menu [role="menuitem"]')].map((b) => [b.textContent, b.getAttribute('class') || '']); q('.menu-dim').click();
page.run("handleAction('page-close')"); q('[data-go="overview"]').click(); page.run("handleAction('trip')");
const trip = q('[data-action="trip-more"]'); out.tripButton = trip && trip.getAttribute('aria-haspopup'); if (trip) { trip.click(); out.trip = items(); }
console.log(JSON.stringify(out));
""")
        self.assertEqual(data['transactions'], ['Ещё', 'Ещё', ['Скрыть суммы', 'Выбрать', 'Импортировать файл банка', 'Экспорт операций', 'Календарь', 'Корзина']])
        self.assertEqual(data['analytics'][2], ['Скрыть суммы', 'Сравнить периоды', 'Отчёт по категориям', 'Отчёт по местам', 'Экспорт отчёта'])
        self.assertEqual(data['subButton'], ['menu', 'false'])
        self.assertEqual(data['sub'], [['Open merchant', ''], ['Edit subscription', ''], ['Pause', ''], ['Cancel subscription', 'danger']])
        if data['tripButton'] is not None:
            self.assertEqual(data['tripButton'], 'menu')
            self.assertEqual(data['trip'], ['Hide amounts', 'Link existing records', 'Close trip'])

    def test_source_contracts(self):
        source = MOCKUP.read_text(encoding="utf-8")
        self.assertNotIn("recordMenu", source)
        self.assertNotIn("'about'", source)
        self.assertIn("aria-haspopup=\"menu\" aria-expanded=", source)
        self.assertIn(".menu .msep{height:8px", source)
        self.assertIn("About this preview</h2><p class=\"credits\">", source)
        self.assertNotIn("actionButton('About this preview'", source)


if __name__ == "__main__":
    unittest.main()
