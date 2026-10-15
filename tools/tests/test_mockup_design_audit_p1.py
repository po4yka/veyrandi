"""Regressions for the P1 findings of the 2026-10-12 mockup design audit."""
import html
import json
import pathlib
import re
import tempfile
import unittest

from chrome_process import run_chrome

from test_root_mockup_p1 import browser
from test_root_mockup_signature import CHROME, chrome_cases

ROOT = pathlib.Path(__file__).resolve().parents[2]
MOCKUPS = ROOT / 'docs/design/mockups'


def chrome_page(name, fragment, measure, wait=400):
    """Open one mockup in headless Chrome at the fragment and return what the measure function body returns."""
    source = (MOCKUPS / name).read_text()
    probe = ("<script>addEventListener('load',()=>setTimeout(()=>{let o;try{o=JSON.stringify((function(){" + measure
             + "})())}catch(e){o=JSON.stringify('ERR '+e)}const pre=document.createElement('pre');pre.id='__out';pre.textContent=o;"
             "document.body.appendChild(pre)}," + str(wait) + "));</script></body>")
    with tempfile.TemporaryDirectory() as folder:
        page = pathlib.Path(folder) / name
        page.write_text(source.replace('</body>', probe, 1))
        result = run_chrome([str(CHROME), '--headless=new', '--disable-gpu', '--window-size=1600,1100', '--virtual-time-budget=4000',
                             '--dump-dom', f'{page.as_uri()}#{fragment}'], profile=pathlib.Path(folder) / 'profile', timeout=120)
    found = re.search(r'<pre id="__out">(.*?)</pre>', result.stdout, re.S)
    assert found, result.stderr[-400:]
    return json.loads(html.unescape(found.group(1)))


class OneSpaceUntilSpacesPersistTests(unittest.TestCase):
    """DESIGN.md §3 (2026-10-08): the menu lists the active space and Settings; no switching, New space, or Join."""

    def test_default_app_layer_has_one_space_and_no_create_or_join(self):
        data = browser("""
click('space');
const menu = qa('[role^="menuitem"]').map((x) => x.textContent.trim());
const menuActions = qa('[role^="menuitem"]').map((x) => x.dataset.action);
click('st-open');
const settings = dialog();
const settingsActions = qa('[role="dialog"] [data-action]').map((x) => x.dataset.action);
const hash = page.location.hash;
console.log(JSON.stringify({menu, menuActions, settings, settingsActions, hash}));
""")
        self.assertEqual(data['menu'], ['Personal', 'Settings'])
        self.assertEqual(data['menuActions'], ['st-switch:personal', 'st-open'])
        for text in ('Home', 'New space', 'Join with an invitation'):
            self.assertNotIn(text, data['settings'])
        for action in ('st-new', 'st-join', 'st-switch:home'):
            self.assertNotIn(action, data['settingsActions'])
        self.assertNotIn('spaces=', data['hash'])

    def test_private_members_page_offers_no_new_shared_space(self):
        data = browser("""
click('space'); click('st-open'); click('st-page:members');
console.log(JSON.stringify({text: dialog(), actions: qa('[role="dialog"] [data-action]').map((x) => x.dataset.action)}));
""")
        self.assertNotIn('New shared space', data['text'])
        self.assertNotIn('st-new', data['actions'])

    def test_create_and_join_handlers_do_nothing_while_spaces_do_not_persist(self):
        data = browser("""
run("ACTION_HANDLERS['st-new'](); ACTION_HANDLERS['st-join']()");
console.log(JSON.stringify({sheet: run('UI.sheet ? UI.sheet.key : null'), spaces: run('ST.spaces.map((x) => x.id)')}));
""")
        self.assertIsNone(data['sheet'])
        self.assertEqual(data['spaces'], ['personal'])

    def test_review_scenario_restores_persisted_space_flows_and_its_address_key(self):
        data = browser("""
panel('spaces:persisted');
click('space');
const menu = qa('[role^="menuitem"]').map((x) => x.dataset.action);
click('st-switch:home');
const current = run('ST.space'), hash = page.location.hash;
panel('spaces:one');
const back = {space: run('ST.space'), spaces: run('ST.spaces.map((x) => x.id)'), hash: page.location.hash};
panel('spaces:persisted');
const again = run('ST.spaces.map((x) => x.id)');
console.log(JSON.stringify({menu, current, hash, back, again}));
""")
        for action in ('st-switch:personal', 'st-switch:home', 'st-new', 'st-join', 'st-open'):
            self.assertIn(action, data['menu'])
        self.assertEqual(data['current'], 'home')
        self.assertIn('spaces=persisted', data['hash'])
        self.assertEqual(data['back'], {'space': 'personal', 'spaces': ['personal'], 'hash': data['back']['hash']})
        self.assertNotIn('spaces=', data['back']['hash'])
        self.assertEqual(data['again'], ['personal', 'home'])

    def test_address_key_opens_the_persisted_scenario(self):
        data = browser("""
page.location.hash = '#screen=overview&spaces=persisted'; run('readHash(); render()');
console.log(JSON.stringify(run('ST.spaces.map((x) => x.id)')));
""")
        self.assertEqual(data, ['personal', 'home'])



    def test_closing_the_gate_closes_an_open_create_sheet(self):
        data = browser("""
panel('spaces:persisted'); click('space'); click('st-new');
const opened = run('UI.sheet && UI.sheet.key');
panel('spaces:one');
console.log(JSON.stringify({opened, sheet: run('UI.sheet'), creating: run('ST.creating'), spaces: run('ST.spaces.map((x) => x.id)')}));
""")
        self.assertEqual(data['opened'], 'st-new')
        self.assertIsNone(data['sheet'])
        self.assertFalse(data['creating'])
        self.assertEqual(data['spaces'], ['personal'])

class CoverColorTests(unittest.TestCase):
    """DESIGN.md section 9 (2026-10-13): a cover is the deep cover color with white text and pale artwork, the same in both appearances. Values come from the token source."""

    MEASURE = """const c = document.querySelector('.cvcover'); if (!c) return null;
return {bg: getComputedStyle(c).backgroundColor, art: getComputedStyle(c.querySelector('.cvart')).color, ink: getComputedStyle(c.querySelector('.cvname')).color};"""

    def test_cover_uses_the_deep_color_with_white_text_and_pale_artwork_in_both_appearances(self):
        tokens = json.loads((ROOT / 'docs/design/color-tokens.json').read_text())
        rgb = lambda h: 'rgb(%d, %d, %d)' % tuple(int(h[i:i + 2], 16) for i in (1, 3, 5))
        palettes = ('slate', 'graphite')
        cases = [(f'screen=overview&pal={pal}&mode={mode}', '', self.MEASURE) for pal in palettes for mode in ('light', 'dark')]
        for (fragment, _, _), cover in zip(cases, chrome_cases(cases)):
            pal = tokens['palettes'][fragment.split('pal=')[1].split('&')[0]]['cover']
            self.assertEqual(cover, {'bg': rgb(pal['deep']), 'art': rgb(pal['pale']), 'ink': 'rgb(255, 255, 255)'}, fragment)


AI_PREVIEW = """
panel('aistate:recategorize'); click('an-ai-open');
const sheet = () => q('[role="dialog"]');
const state = () => ({
  stack: sheet()?.getAttribute('data-stack') || null,
  nav: [...sheet().querySelectorAll('.nav [data-action]')].map((x) => x.dataset.action),
  dock: [...sheet().querySelectorAll('.an-pv-dock [data-action]')].map((x) => [x.dataset.action, x.textContent.trim()]),
  locked: [...sheet().querySelectorAll('.an-pv-x')].map((x) => x.disabled),
  status: [...sheet().querySelectorAll('.an-pv-res')].map((x) => x.textContent.trim()),
  backdrop: q('.preview-backdrop')?.dataset.action || null,
});
"""


class AiChangePreviewTests(unittest.TestCase):
    """DESIGN.md §7: a large sheet; pinned footer with Cancel and "Apply N changes"; locked results per row; Done closes."""

    def test_preview_is_a_large_sheet_with_a_pinned_footer_and_no_nav_actions(self):
        data = browser(AI_PREVIEW + "console.log(JSON.stringify(state()));")
        self.assertEqual(data['stack'], 'settings')  # the large detent of this artifact
        self.assertEqual(data['nav'], [])
        self.assertEqual(data['dock'], [['an-ai-cancel', 'Cancel'], ['an-ai-apply', 'Apply 1 change']])
        self.assertEqual(data['locked'], [False])
        self.assertEqual(data['backdrop'], 'an-ai-cancel')

    def test_apply_locks_the_controls_shows_saved_and_done_closes_to_the_banner(self):
        data = browser(AI_PREVIEW + """
click('an-ai-apply');
const result = state(), text = sheet().textContent, category = run("recordView('market').category");
click('an-ai-done');
console.log(JSON.stringify({result, text, category, sheet: run('UI.sheet'), banner: q('.an-ai-banner')?.textContent || '', focus: focused()}));
""")
        self.assertEqual(data['result']['stack'], 'settings')
        self.assertEqual(data['result']['dock'], [['an-ai-done', 'Done']])
        self.assertEqual(data['result']['locked'], [True])
        self.assertEqual(data['result']['status'], ['Saved'])
        self.assertEqual(data['result']['backdrop'], 'an-ai-done')
        self.assertEqual(data['category'], 'travel')
        self.assertIn('Groceries', data['text'])  # the before value stays visible after the save
        self.assertIsNone(data['sheet'])
        self.assertIn('1 change applied', data['banner'])

    def test_failed_storage_shows_not_saved_with_the_reason_and_keeps_the_record(self):
        data = browser(AI_PREVIEW + """
run('REC.panel.fail = true'); click('an-ai-apply');
console.log(JSON.stringify({result: state(), category: run("recordView('market').category")}));
""")
        self.assertEqual(data['category'], 'groceries')
        self.assertEqual(len(data['result']['status']), 1)
        self.assertTrue(data['result']['status'][0].startswith('Not saved'), data['result']['status'])
        self.assertIn('keeps its category', data['result']['status'][0])
        self.assertEqual(data['result']['dock'], [['an-ai-done', 'Done']])

    def test_excluded_change_stays_visible_as_excluded_after_apply(self):
        data = browser("""
run("AN.ai = { changes: [{ id: 'market', source: 'groceries', target: 'travel', included: true }, { id: 'supermarket', source: 'groceries', target: 'eating', included: true }], result: null }; S.screen = 'analytics'; UI.page = 'ai'; UI.aiState = 'preview'; render(); anAiSheet()");
const sheet = () => q('[role="dialog"]');
const dock = () => [...sheet().querySelectorAll('.an-pv-dock [data-action]')].map((x) => x.textContent.trim());
const before = dock();
click('an-ai-toggle:supermarket'); const toggled = dock();
click('an-ai-apply');
console.log(JSON.stringify({before, toggled, status: [...sheet().querySelectorAll('.an-pv-res')].map((x) => x.textContent.trim()),
  categories: run("['market', 'supermarket'].map((id) => recordView(id).category)")}));
""")
        self.assertEqual(data['before'][1], 'Apply 2 changes')
        self.assertEqual(data['toggled'][1], 'Apply 1 change')
        self.assertEqual(data['status'], ['Saved', 'Excluded by you'])
        self.assertEqual(data['categories'], ['travel', 'groceries'])

    def test_apply_is_disabled_with_every_change_excluded_and_cancel_writes_nothing(self):
        data = browser(AI_PREVIEW + """
click('an-ai-toggle:market');
const apply = q('.an-pv-dock [data-action="an-ai-apply"]'); const label = apply.textContent.trim(), disabled = apply.disabled;
apply.click(); const open = !!run('UI.sheet');
click('an-ai-cancel');
console.log(JSON.stringify({label, disabled, open, sheet: run('UI.sheet'), st: run('UI.aiState'), category: run("recordView('market').category")}));
""")
        self.assertEqual(data, {'label': 'Apply 0 changes', 'disabled': True, 'open': True, 'sheet': None, 'st': 'canceled', 'category': 'groceries'})

    def test_a_conflict_found_at_apply_refreshes_the_preview_with_its_reason_and_writes_nothing(self):
        data = browser("""
run("AN.ai = { changes: [{ id: 'market', source: 'groceries', target: 'travel', included: true }, { id: 'supermarket', source: 'groceries', target: 'eating', included: true }], result: null }; S.screen = 'analytics'; UI.page = 'ai'; UI.aiState = 'preview'; render(); anAiSheet()");
run("LEDGER_EDITS.supermarket = { ...(LEDGER_EDITS.supermarket || {}), category: 'eating' }; rederive()");  /* another edit lands during review */
click('an-ai-apply');
console.log(JSON.stringify({sheet: run('UI.sheet && UI.sheet.key'), result: run('AN.ai.result'), text: q('[role="dialog"]').textContent,
  dock: [...q('[role="dialog"]').querySelectorAll('.an-pv-dock [data-action]')].map((x) => x.dataset.action), market: run("recordView('market').category"),
  again: (click('an-ai-apply'), {status: [...q('[role="dialog"]').querySelectorAll('.an-pv-res')].map((x) => x.textContent.trim()), market: run("recordView('market').category")})}));
""")
        self.assertEqual(data['again'], {'status': ['Saved', 'Not changed'], 'market': 'travel'})  # the second Apply saves the rest
        self.assertEqual(data['sheet'], 'an-ai')
        self.assertIsNone(data['result'])
        self.assertEqual(data['market'], 'groceries')  # nothing is written while the preview refreshes
        self.assertIn('is already in Eating out. The preview was refreshed.', data['text'])
        self.assertEqual(data['dock'], ['an-ai-cancel', 'an-ai-apply'])

    def test_result_sentence_counts_only_saved_changes(self):
        data = browser("""
run("AN.ai = { changes: [{ id: 'market', source: 'groceries', target: 'travel', included: true }, { id: 'supermarket', source: 'groceries', target: 'eating', included: true }], result: null }; S.screen = 'analytics'; UI.page = 'ai'; UI.aiState = 'preview'; render(); anAiSheet()");
const before = q('.an-pv-sent').textContent;
click('an-ai-toggle:supermarket'); click('an-ai-apply');
console.log(JSON.stringify({before, after: q('.an-pv-sent')?.textContent || ''}));
""")
        self.assertIn('€90.95', data['before'])
        self.assertIn('€52.75', data['after'])
        self.assertNotIn('€90.95', data['after'])

    def test_every_write_failing_reports_nothing_saved(self):
        data = browser(AI_PREVIEW + """
run('REC.panel.fail = true'); click('an-ai-apply'); click('an-ai-done');
console.log(JSON.stringify({banner: q('.an-ai-banner')?.textContent || '', sentence: !!run('AN.ai.result.rows.length')}));
""")
        self.assertIn('Nothing was saved', data['banner'])
        self.assertNotIn('applied', data['banner'])

    def test_escape_runs_the_sheet_dismiss_action(self):
        data = browser(AI_PREVIEW + """
q('[role="dialog"]').dispatchEvent({type: 'keydown', key: 'Escape', bubbles: true});
const afterReview = {sheet: run('UI.sheet'), st: run('UI.aiState')};
console.log(JSON.stringify({afterReview}));
""")
        self.assertEqual(data['afterReview'], {'sheet': None, 'st': 'canceled'})

    def test_russian_footer_and_result(self):
        data = browser(AI_PREVIEW + "click('an-ai-apply'); console.log(JSON.stringify(state()));", lang='ru')
        self.assertEqual(data['dock'], [['an-ai-done', 'Готово']])
        self.assertEqual(data['status'], ['Сохранено'])



class StickerGlyphInkTests(unittest.TestCase):
    """The sentence chip sticker uses the mark ink of the other stickers: --on-identity of the token source, with the dark value on the Ink lead."""

    MEASURE = """const g = document.querySelector('.lead .chip.sticker:not(.plain) .stk .lc'); if (!g) return null;
return {glyph: getComputedStyle(g).color, tile: getComputedStyle(g.parentNode).backgroundColor};"""

    def test_overview_sentence_sticker_glyph_follows_the_mark_ink(self):
        light, dark, ink = chrome_cases([(f'screen=overview&chips=sticker&mode={mode}&lead={lead}', '', self.MEASURE)
                                         for mode, lead in (('light', 'paper'), ('dark', 'paper'), ('light', 'ink'))])
        tokens = json.loads((ROOT / 'docs/design/color-tokens.json').read_text())
        rgb = lambda h: 'rgb(%d, %d, %d)' % tuple(int(h[i:i + 2], 16) for i in (1, 3, 5))
        self.assertEqual(light['glyph'], rgb(tokens['onIdentity']['light']))
        self.assertEqual(dark['glyph'], rgb(tokens['onIdentity']['dark']))
        self.assertEqual(ink['glyph'], rgb(tokens['onIdentity']['dark']))
        self.assertEqual(dark['tile'], rgb(tokens['categories']['housing']['dark']))  # dark Housing identity color under the glyph



class UnacceptedSentenceChipTests(unittest.TestCase):
    """DESIGN.md §4 and §9 (2026-10-08): one chip per sentence, category, account, or trip; no new kinds, no multiple chips."""

    MEASURE = """const OK = ['ck-category', 'ck-account', 'ck-trip'];
return [...document.querySelectorAll('section.board')].map((b) => {
  const sentences = [...b.querySelectorAll('.app p.sent')].filter((p) => p.querySelector('.chip'));
  const kinds = sentences.flatMap((p) => [...p.querySelectorAll('.chip')].map((c) => [...c.classList].find((x) => x.startsWith('ck-'))));
  const offending = sentences.some((p) => p.querySelectorAll('.chip').length > 1) || kinds.some((k) => !OK.includes(k));
  return {id: b.dataset.case, offending, kinds, tags: [...b.querySelectorAll('h3 .tag')].map((t) => t.textContent.trim()),
    subs: [...b.querySelectorAll('h3 small')].map((t) => t.textContent.trim())};
});"""

    def test_every_board_with_an_unaccepted_sentence_chip_is_tagged_not_accepted(self):
        for lang in ('en', 'ru'):
            with self.subTest(lang=lang):
                boards = chrome_page('card-use-cases.html', f'mode=light&pal=slate&lang={lang}', self.MEASURE)
                offending = [b for b in boards if b['offending']]
                ids = {b['id'] for b in offending}
                # independent examples from the audit: merchant, rate, date, and person chips, and two chips in one sentence
                for case in ('ucs-ins-recurring', 'ucs-trip-before', 'ucs-trip-estimate', 'si-rent', 'pd-date-relative', 'cond-conflict', 'ai-recat', 'ucs-ins-recurring-two'):
                    self.assertIn(case, ids)
                for b in offending:
                    self.assertIn('Not accepted', b['tags'], b)
                    self.assertNotIn('default', b['subs'], b)
                    self.assertNotIn('Proposal', b['tags'], b)  # the owner decided; the form is not pending
                for b in boards:
                    if not b['offending']:
                        self.assertNotIn('Not accepted', b['tags'], b)

    def test_review_tag_legend_explains_not_accepted(self):
        text = chrome_page('card-use-cases.html', 'mode=light&pal=slate&lang=en', "return document.getElementById('panel').textContent;")
        self.assertIn('Not accepted', text)
        self.assertIn('2026-10-08', text)



class TintedWidgetIncomeMarkerTests(unittest.TestCase):
    """DESIGN.md §16: the tinted look keeps the income marker; a week without income shows no marker."""

    MEASURE = """return [...document.querySelectorAll('.w .cols')].map((cols) => [...cols.querySelectorAll('.ev')].map((ev) => {
  const bg = getComputedStyle(ev).backgroundColor; return ev.classList.contains('none') ? 'none:' + bg : 'income:' + bg; }));"""

    def test_empty_income_markers_stay_transparent_in_every_look(self):
        for look in ('color', 'tinted', 'clear'):
            with self.subTest(look=look):
                charts = chrome_page('widgets.html', f'mode=light&pal=slate&look={look}', self.MEASURE)
                markers = [m for chart in charts for m in chart]
                self.assertTrue(any(m.startswith('income:') for m in markers), markers)
                self.assertTrue(any(m.startswith('none:') for m in markers), markers)
                for m in markers:
                    if m.startswith('none:'):
                        self.assertEqual(m, 'none:rgba(0, 0, 0, 0)', (look, m))
                    else:
                        self.assertNotEqual(m, 'income:rgba(0, 0, 0, 0)', (look, m))



class ControlCenterGlyphTests(unittest.TestCase):
    """The Control Center platter is dark in both appearances, so an inactive control glyph is white, not the tint."""

    MEASURE = """return [...document.querySelectorAll('.ctl .sym')].map((x) => getComputedStyle(x).color);"""

    def test_control_glyphs_are_white_on_the_dark_platter_in_both_appearances(self):
        for mode in ('light', 'dark'):
            with self.subTest(mode=mode):
                colors = chrome_page('widgets.html', f'mode={mode}&pal=slate', self.MEASURE)
                self.assertTrue(colors, 'the control surface renders')
                self.assertEqual(set(colors), {'rgb(255, 255, 255)'})


if __name__ == '__main__':
    unittest.main()
