"""The motion-effects catalog (docs/design/mockups/motion-effects.html): boards, keys, labels, actions, and Reduce Motion.

Template output and dispatched actions run in the Node VM through mockup_runtime.cjs. The frost settle and the Reduce Motion
final frames run in headless Chrome through chrome_page (OpenSpec change add-mockup-shader-effects).
"""
import html
import json
import pathlib
import re
import subprocess
import sys
import tempfile
import unittest

from chrome_process import run_chrome
from test_root_mockup_signature import CHROME

ROOT = pathlib.Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / 'tools'))
from visual_tell_gate import lint_paths  # noqa: E402

PAGE = 'motion-effects.html'
SOURCE = (ROOT / 'docs/design/mockups' / PAGE).read_text()
EFFECTS = ['frost', 'scan', 'lens', 'ink']


def runtime(body):
    script = ("const {loadMockup}=require('./tools/tests/mockup_runtime.cjs');"
              f"const page=loadMockup('docs/design/mockups/{PAGE}');"
              "page.run('readHash(); renderPanel(); renderStage(); renderNotes();');" + body)
    result = subprocess.run(['node', '-e', script], cwd=ROOT, text=True, capture_output=True, check=True)
    return json.loads(result.stdout)


def chrome_async(fragment, measure, wait=200):
    """Open the catalog in headless Chrome at the fragment and return what the async measure body resolves to (virtual time covers its awaits)."""
    source = (ROOT / 'docs/design/mockups' / PAGE).read_text()
    probe = ("<script>addEventListener('load',()=>setTimeout(async()=>{let o;try{o=JSON.stringify(await (async function(){" + measure
             + "})())}catch(e){o=JSON.stringify('ERR '+e)}const pre=document.createElement('pre');pre.id='__out';pre.textContent=o;"
             "document.body.appendChild(pre)}," + str(wait) + "));</script></body>")
    with tempfile.TemporaryDirectory() as folder:
        page = pathlib.Path(folder) / PAGE
        page.write_text(source.replace('</body>', probe, 1))
        result = run_chrome([str(CHROME), '--headless=new', '--disable-gpu', '--window-size=1600,1100', '--virtual-time-budget=6000',
                             '--dump-dom', f'{page.as_uri()}#{fragment}'], profile=pathlib.Path(folder) / 'profile', timeout=120)
    found = re.search(r'<pre id="__out">(.*?)</pre>', result.stdout, re.S)
    assert found, result.stderr[-400:]
    return json.loads(html.unescape(found.group(1)))


class CatalogBoardsTests(unittest.TestCase):
    def test_each_effect_has_one_live_board_and_three_beats_in_both_languages(self):
        out = runtime("""
            const count = () => { const o = {}; for (const b of page.document.querySelectorAll('section.board')) { const e = b.getAttribute('data-effect'); o[e] = (o[e] || 0) + 1; } return o; };
            const live = () => page.document.querySelectorAll('section.board[data-case^="live-"]').length;
            const text = () => page.document.getElementById('stage').innerHTML;
            const en = { count: count(), live: live(), bad: /undefined|NaN|[[]object/.test(text()), html: text() };
            page.run("S.lang = 'ru'; renderStage();");
            const ru = { count: count(), live: live(), bad: /undefined|NaN|[[]object/.test(text()), html: text() };
            console.log(JSON.stringify({ en, ru }));
        """)
        for lang in ('en', 'ru'):
            with self.subTest(lang=lang):
                self.assertEqual(out[lang]['count'], {e: 4 for e in EFFECTS})
                self.assertEqual(out[lang]['live'], 4)
                self.assertFalse(out[lang]['bad'])
        self.assertIn('Показать суммы', out['ru']['html'])
        self.assertIn('Разница · 1–24 сент.', out['ru']['html'])
        self.assertNotIn('Show amounts', out['ru']['html'])
        self.assertNotRegex(out['en']['html'], r'[Ѐ-ӿ]', 'no Cyrillic in the English boards')

    def test_beats_freeze_the_effect_at_start_middle_and_end(self):
        out = runtime("""
            const q = (sel) => page.document.querySelector(sel);
            const frost = [...page.document.querySelectorAll('section.board[data-effect="frost"]')].map((b) => ({ id: b.getAttribute('data-case'), figs: (b.querySelector('.fx-figs') || {}).attributes?.style || '', grain: !!b.querySelector('.grain'), masked: !!b.querySelector('.masked') }));
            const scan = [...page.document.querySelectorAll('section.board[data-effect="scan"]')].map((b) => ({ id: b.getAttribute('data-case'), band: (b.querySelector('.fx-band') || {}).attributes?.style || null, status: (b.querySelector('[role=status]') || {}).textContent || '' }));
            const ink = [...page.document.querySelectorAll('section.board[data-effect="ink"]')].map((b) => ({ id: b.getAttribute('data-case'), over: [...b.querySelectorAll('.fx-ink')].map((s) => s.attributes.style) }));
            const lens = [...page.document.querySelectorAll('section.board[data-effect="lens"]')].map((b) => ({ id: b.getAttribute('data-case'), lens: !!b.querySelector('.lens'), value: b.querySelector('input.scrub').attributes.value }));
            console.log(JSON.stringify({ frost, scan, ink, lens, clip0: page.run('inkClip(0)'), clip1: page.run('inkClip(1)'), frost1: page.run('JSON.stringify(frostStyle(1))'), frost0: page.run('JSON.stringify(frostStyle(0))') }));
        """)
        frost = {b['id']: b for b in out['frost']}
        self.assertTrue(frost['frost-beat-1-hidden']['masked'])
        self.assertIn('blur(3.00px)', frost['frost-beat-2-frost-0-5']['figs'])
        self.assertTrue(frost['frost-beat-2-frost-0-5']['grain'])
        self.assertEqual(frost['frost-beat-3-plain']['figs'], '')
        self.assertFalse(frost['frost-beat-3-plain']['grain'])
        scan = {b['id']: b for b in out['scan']}
        self.assertIn('calc(0.0% - 12px)', scan['scan-beat-1-band-at-the-top']['band'])
        self.assertIn('calc(40.0% - 12px)', scan['scan-beat-2-band-at-40']['band'])
        self.assertIsNone(scan['scan-beat-3-result']['band'])
        self.assertIn('€27.40', scan['scan-beat-3-result']['status'])
        ink = {b['id']: b for b in out['ink']}
        self.assertEqual(len(ink['ink-beat-1-the-save-lands']['over']), 1, 'the lead bar only; the row bar updates at once (owner decision 2026-10-17)')
        self.assertIn(out['clip0'], ink['ink-beat-1-the-save-lands']['over'][0])
        self.assertIn('clip-path:polygon', ink['ink-beat-2-bleed-0-5']['over'][0])
        self.assertNotIn('clip-path', ink['ink-beat-3-static-over-bar']['over'][0])
        self.assertEqual(json.loads(out['frost1']), {'blur': 'blur(6.00px)', 'grain': '0.550'})
        self.assertEqual(json.loads(out['frost0']), {'blur': 'blur(0.00px)', 'grain': '0.000'})
        self.assertTrue(out['clip1'].startswith('polygon(0% 0%,100.0% 0.0%'))
        lens = {b['id']: b for b in out['lens']}
        self.assertTrue(lens['lens-beat-1-touch-down-day-20']['lens'])
        self.assertEqual(lens['lens-beat-2-drag-to-day-14']['value'], '14')
        self.assertFalse(lens['lens-beat-3-release']['lens'])

    def test_live_actions_change_the_state_and_only_that_board(self):
        out = runtime("""
            const click = (a) => page.document.querySelector(`[data-action="${a}"]`).click();
            const live = (e) => page.document.querySelector(`[data-case="live-${e}"] .surface`);
            const r = {};
            r.hiddenFirst = !!live('frost').querySelector('.masked');
            click('frost:show'); r.shown = !live('frost').querySelector('.masked');
            click('frost:lock'); r.locked = !!live('frost').querySelector('.cover'); click('frost:unlock'); r.unlocked = !live('frost').querySelector('.cover');
            click('frost:hide'); r.hiddenAgain = !!live('frost').querySelector('.masked');
            click('scan:run'); r.running = !!live('scan').querySelector('.fx-band') && !!live('scan').querySelector('[data-action="scan:stopped"]');
            click('scan:stopped'); r.stopped = !live('scan').querySelector('.fx-band') && live('scan').querySelector('[role=status]').textContent;
            click('scan:fail'); r.failed = live('scan').querySelector('[role=status]').textContent;
            r.withinFirst = !live('ink').querySelector('.fx-ink');
            click('ink:save'); r.over = live('ink').querySelectorAll('.fx-ink').length; r.overText = live('ink').querySelector('.amt.over').textContent;
            click('ink:undo'); r.within = !live('ink').querySelector('.fx-ink');
            click('lens:hold'); r.lens = !!live('lens').querySelector('.lens'); click('lens:release'); r.lensGone = !live('lens').querySelector('.lens');
            r.frostStill = !!live('frost').querySelector('.masked');
            console.log(JSON.stringify(r));
        """)
        self.assertTrue(out['hiddenFirst']); self.assertTrue(out['shown']); self.assertTrue(out['locked']); self.assertTrue(out['unlocked']); self.assertTrue(out['hiddenAgain'])
        self.assertTrue(out['running']); self.assertEqual(out['stopped'], 'Stopped'); self.assertEqual(out['failed'], 'Could not read the receipt')
        self.assertTrue(out['withinFirst']); self.assertEqual(out['over'], 1); self.assertIn('€17.60 over', out['overText']); self.assertTrue(out['within'])
        self.assertTrue(out['lens']); self.assertTrue(out['lensGone']); self.assertTrue(out['frostStill'], 'another board does not change')

    def test_review_keys_round_trip_and_unknown_values_fall_back(self):
        out = runtime("""
            const set = (h) => { page.location.hash = h; page.run('readHash(); writeHash();'); return { hash: page.location.hash, S: JSON.parse(page.run('JSON.stringify(S)')) }; };
            const a = set('#mode=dark&pal=stone&lang=ru&motion=reduced&effect=ink');
            const b = set('#pal=bogus&effect=nope&motion=weird&lang=fr');
            console.log(JSON.stringify({ a, b, reduced: page.run('reduced()') }));
        """)
        self.assertEqual(out['a']['S'], {'dark': True, 'pal': 'stone', 'lang': 'ru', 'motion': 'reduced', 'effect': 'ink'})
        self.assertEqual(out['a']['hash'], '#mode=dark&pal=stone&lang=ru&motion=reduced&effect=ink')
        self.assertEqual(out['b']['S']['pal'], 'slate'); self.assertEqual(out['b']['S']['effect'], 'all')
        self.assertEqual(out['b']['S']['motion'], 'reduced', 'an unknown value keeps the last one'); self.assertEqual(out['b']['S']['lang'], 'ru')
        self.assertNotIn('effect=', out['b']['hash'])
        self.assertTrue(out['reduced'])

    def test_source_contract(self):
        self.assertIn('<a class="family" href="../index.html">Design documentation</a>', SOURCE)
        self.assertIn("if (h.get('frame') === '1') document.body?.classList.add('frame');", SOURCE)
        self.assertIn("if (document.body?.classList.contains('frame')) h.set('frame', '1');", SOURCE, 'a reload keeps the frame')
        self.assertEqual(SOURCE.count('body.frame{display:block'), 1)
        self.assertIn('html:has(body.frame){background:transparent}', SOURCE)
        self.assertIn('/* color-tokens:begin css scope=".app" */', SOURCE)
        self.assertIn('.app .hero{font:700 34px/1.1 var(--font-display);font-variant-numeric:tabular-nums;letter-spacing:-.02em;', SOURCE, 'the 34 pt hero tracking of DESIGN.md section 2')
        self.assertIn('.app .hero .cur{font:500 .58em/1 var(--font-display);color:var(--cap);letter-spacing:0}', SOURCE, 'the currency keeps 0 tracking')
        self.assertNotRegex(SOURCE, r'https?://(?!www\.w3\.org/2000/svg)', 'no network resource')
        self.assertEqual([f for f in lint_paths([ROOT / 'docs/design/mockups' / PAGE]) if f.tell == 'T1'], [], 'no gradient')
        for token in ('--mo-dur-short', '--mo-dur-medium', '--mo-dur-reduced', 'cubic-bezier(.22,.61,.36,1)'):
            self.assertIn(token, SOURCE)
        for fn in ('frostReveal', 'scanSweep', 'scrubLens', 'inkBleed', 'layerEffect', 'distortionEffect', 'colorEffect'):
            self.assertIn(fn, SOURCE, 'the handoff names the Metal function and the modifier')


class CatalogBrowserTests(unittest.TestCase):
    """Headless Chrome: the frost keyframes end at no filter and the grain is removed; Reduce Motion schedules no finite animation and leaves the final frames."""

    MEASURE = """
        const click = (a) => document.querySelector(`[data-action="${a}"]`).click();
        const figs = () => document.querySelector('[data-case="live-frost"] .fx-figs');
        click('frost:show');
        const start = getComputedStyle(figs()).filter;
        const running = () => document.getAnimations().filter((a) => a.playState === 'running');
        const anims = running().length;
        /* headless Chrome under a virtual time budget does not advance compositor animations: finish the finite ones to read their end state */
        const settle = async () => { for (const a of document.getAnimations()) if (Number.isFinite(a.effect.getComputedTiming().iterations)) a.finish(); await new Promise((r) => setTimeout(r, 0)); };
        await settle();
        const end = getComputedStyle(figs()).filter;
        const grain = !!document.querySelector('[data-case="live-frost"] .grain');
        click('scan:run'); await new Promise((r) => setTimeout(r, 50));
        const band = getComputedStyle(document.querySelector('[data-case="live-scan"] .fx-band')).top;
        const loop = running().filter((a) => !Number.isFinite(a.effect.getComputedTiming().iterations)).length;
        click('ink:save'); const inkAnims = running().filter((a) => Number.isFinite(a.effect.getComputedTiming().iterations)).length; /* the lead bar only */
        await settle();
        const clip = getComputedStyle(document.querySelector('[data-case="live-ink"] .fx-ink')).clipPath;
        return { start, anims, end, grain, band, loop, inkAnims, clip };
    """

    def test_full_motion_settles_and_reduce_motion_leaves_final_frames(self):
        full = chrome_async('mode=light&pal=slate&lang=en&motion=full', self.MEASURE)
        self.assertEqual(full['start'], 'blur(6px)')
        self.assertGreaterEqual(full['anims'], 2)
        self.assertEqual(full['end'], 'none', 'the figures settle to no filter after the Short token')
        self.assertFalse(full['grain'])
        self.assertEqual(full['loop'], 1, 'the scan band loops while the run phase is active')
        self.assertGreaterEqual(full['inkAnims'], 1)
        self.assertTrue(full['clip'].startswith('polygon('), 'the bleed ends on the full-width edge')
        reduced = chrome_async('mode=light&pal=slate&lang=en&motion=reduced', self.MEASURE)
        self.assertEqual(reduced['start'], 'none', 'no blur with Reduce Motion')
        self.assertFalse(reduced['grain'])
        self.assertEqual(reduced['loop'], 0, 'the band stands still')
        self.assertEqual(reduced['inkAnims'], 0, 'the bar is final at once')
        self.assertEqual(reduced['clip'], 'none')


if __name__ == '__main__':
    unittest.main()
