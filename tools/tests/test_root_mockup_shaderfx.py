"""Root review key shaderfx=on (add-mockup-shader-effects): the frost reveal, the ink bleed, and the scrub lens through the root motion module.

The key, the panel, and the pure flip detection run in the Node VM (mockup_runtime.cjs). The effects themselves need the Web Animations API, so
they run in headless Chrome through test_mockup_device_chrome.render with the frame key.
"""
import json
import pathlib
import subprocess
import unittest

from test_mockup_device_chrome import render

ROOT = pathlib.Path(__file__).resolve().parents[2]
PAGE = 'root-screens.html'


def runtime(body):
    script = ("const {loadMockup}=require('./tools/tests/mockup_runtime.cjs');"
              f"const page=loadMockup('docs/design/mockups/{PAGE}');" + body)
    result = subprocess.run(['node', '-e', script], cwd=ROOT, text=True, capture_output=True, check=True)
    return json.loads(result.stdout)


class ShaderKeyTests(unittest.TestCase):
    def test_key_is_off_by_default_and_round_trips_when_on(self):
        out = runtime("""
            page.run('readHash(); writeHash();');
            const off = { S: page.run('S.shaderfx'), hash: page.location.hash };
            page.location.hash = '#screen=planning&shaderfx=on'; page.run('readHash(); writeHash();');
            const on = { S: page.run('S.shaderfx'), hash: page.location.hash };
            page.location.hash = '#screen=planning&shaderfx=maybe'; page.run('readHash(); writeHash();');
            const bogus = { S: page.run('S.shaderfx'), hash: page.location.hash };
            console.log(JSON.stringify({ off, on, bogus }));
        """)
        self.assertEqual(out['off']['S'], 'off'); self.assertNotIn('shaderfx', out['off']['hash'])
        self.assertEqual(out['on']['S'], 'on'); self.assertIn('shaderfx=on', out['on']['hash'])
        self.assertEqual(out['bogus']['S'], 'off'); self.assertNotIn('shaderfx', out['bogus']['hash'])

    def test_flipped_envelopes_are_the_over_keys_that_were_within_before(self):
        out = runtime("""
            const before = { over: ['envelope:transport'] }, now = { over: ['envelope:transport', 'envelope:groceries'] };
            console.log(JSON.stringify({ flipped: page.run(`moFlippedEnvelopes(${JSON.stringify(before)}, ${JSON.stringify(now)})`),
              none: page.run(`moFlippedEnvelopes(${JSON.stringify(now)}, ${JSON.stringify(before)})`),
              first: page.run(`moFlippedEnvelopes(null, ${JSON.stringify(now)})`) }));
        """)
        self.assertEqual(out['flipped'], ['envelope:groceries'])
        self.assertEqual(out['none'], [])
        self.assertEqual(out['first'], [], 'a first view plays nothing')

    def test_root_panel_and_index_offer_the_key(self):
        got = render(PAGE, 'frame=1&shaderfx=on', "return {panel: [...document.querySelectorAll('[data-act^=\"shaderfx:\"]')].map((b) => b.dataset.act), flag: document.querySelector('.device .app').dataset.shaderfx, hash: (writeHash(), location.hash)};")
        self.assertEqual(got['panel'], ['shaderfx:off', 'shaderfx:on'])
        self.assertEqual(got['flag'], 'on')
        self.assertIn('shaderfx=on', got['hash'])
        index = (ROOT / 'docs/design/index.html').read_text()
        self.assertIn("['shaderfx', 'Shader effects', [['off', 'Off'], ['on', 'On']]]", index)


FROST_JS = """
const click = (a) => document.querySelector(`[data-action="${a}"]`).click();
click('privacy'); click('privacy'); /* hide, then show */
const lead = document.querySelector('#scroll .lead');
const hero = document.querySelector('#scroll .lead .hero');
const runs = hero ? hero.getAnimations().map((a) => a.effect.getKeyframes().map((k) => k.filter || null)) : [];
const chartRuns = [...document.querySelectorAll('#scroll .lead .cash-svg')].flatMap((el) => el.getAnimations({ subtree: true })).map((a) => a.effect.getKeyframes().map((k) => k.filter || null));
const leadFilter = lead ? lead.getAnimations().filter((a) => a.effect.getKeyframes().some((k) => k.filter)).length : 0; /* the card-height animation may run on the lead; no filter does */
const grain = !!document.querySelector('#scroll .lead .hero .mo-grain') && !!document.querySelector('#scroll .tile .hero .mo-grain');
const grainRuns = grain ? document.querySelector('#scroll .lead .hero .mo-grain').getAnimations().map((a) => a.effect.getKeyframes().map((k) => k.opacity)) : [];
ST.lock.locked = true; render(); click('st-unlock');
const scroll = document.getElementById('scroll');
const unlock = scroll.getAnimations().map((a) => a.effect.getKeyframes().map((k) => k.filter || null));
const unlockGrain = !!scroll.querySelector(':scope > .mo-grain');
return { runs, grain, grainRuns, unlock, unlockGrain, hidden: hiddenAmounts, chartRuns, leadFilter };
"""

INK_JS = """
const row = () => document.querySelector('#scroll .lead .lead-bar i.over'); /* the Planning lead bar (owner decision 2026-10-17); envelope rows update at once */
const rowRuns = () => document.querySelector('.row-main[data-detail-key="envelope:transport"]').closest('.row').querySelector('.mini i.over').getAnimations().length;
const before = { ...moFigureState(), over: [] };
MO.seen = before; MO.pending = true; moFigures(new Set(['data']), !prefersReducedMotion());
const runs = row().getAnimations().map((a) => ({ n: a.effect.getKeyframes().length, first: a.effect.getKeyframes()[0].clipPath || null, last: a.effect.getKeyframes().at(-1).clipPath || null, ms: a.effect.getComputedTiming().duration }));
MO.seen = moFigureState(); MO.pending = true; moFigures(new Set(['data']), !prefersReducedMotion());
const again = row().getAnimations().length;
return { runs, again, overKeys: moFigureState().over, rowRuns: rowRuns() };
"""

LENS_JS = """
const svg = () => document.querySelector('.cash-svg');
CASH_TAP.down = true; cashPreview(cashDay(20));
const down = svg().querySelector('.cash-lens');
const lens = down ? { cols: down.querySelectorAll('g[clip-path] .cash-col').length, clip: !!down.querySelector('clipPath circle'), rim: !!down.querySelector('.cash-lens-rim'), transform: down.querySelector('g[clip-path]').getAttribute('transform') } : null;
CASH_TAP.down = false; cashPreview(cashDay(20));
const up = !!svg().querySelector('.cash-lens');
return { lens, up };
"""


class ShaderEffectsTests(unittest.TestCase):
    """The three root surfaces behind the key; nothing runs with the key off or with Reduce Motion."""

    def test_frost_runs_on_show_and_on_unlock(self):
        got = render(PAGE, 'frame=1&shaderfx=on', FROST_JS)
        self.assertFalse(got['hidden'])
        self.assertTrue(any(r and r[0] == 'blur(6px)' and r[-1] == 'blur(0px)' for r in got['runs']), got['runs'])
        self.assertTrue(got['grain'])
        self.assertTrue(any(r and float(r[0]) > 0 and float(r[-1]) == 0 for r in got['grainRuns']), got['grainRuns'])
        self.assertTrue(any(r and r[0] == 'blur(6px)' for r in got['unlock']), got['unlock'])
        self.assertTrue(got['unlockGrain'])
        self.assertFalse(any(r and r[0] == 'blur(6px)' for r in got['chartRuns']), 'the chart marks keep their fade')
        self.assertEqual(got['leadFilter'], 0, 'the lead sheet itself is not blurred')

    def test_frost_is_off_without_the_key_and_immediate_with_reduce_motion(self):
        off = render(PAGE, 'frame=1', FROST_JS)
        self.assertFalse(off['grain']); self.assertFalse(off['unlockGrain'])
        self.assertFalse(any(r and r[0] == 'blur(6px)' for r in off['runs']))
        reduced = render(PAGE, 'frame=1&shaderfx=on&motion=reduced', FROST_JS)
        self.assertFalse(reduced['grain']); self.assertFalse(reduced['unlockGrain'])
        self.assertEqual(reduced['runs'], []); self.assertEqual(reduced['unlock'], [])

    def test_ink_bleed_plays_once_for_an_envelope_that_flipped_over(self):
        got = render(PAGE, 'frame=1&screen=planning&shaderfx=on', INK_JS)
        self.assertEqual(got['overKeys'], ['lead-bar'])
        self.assertEqual(len(got['runs']), 1, got)
        run = got['runs'][0]
        self.assertGreaterEqual(run['n'], 3)
        self.assertTrue(run['first'].startswith('polygon(') and run['last'].startswith('polygon('))
        self.assertEqual(run['ms'], 350, 'the Medium token')
        self.assertEqual(got['again'], 1, 'a render without a flip plays nothing new')
        self.assertEqual(got['rowRuns'], 0, 'the envelope rows update at once')
        off = render(PAGE, 'frame=1&screen=planning', INK_JS)
        self.assertEqual(off['runs'], [])
        reduced = render(PAGE, 'frame=1&screen=planning&shaderfx=on&motion=reduced', INK_JS)
        self.assertEqual(reduced['runs'], [])

    def test_lens_is_drawn_only_while_the_pointer_is_down(self):
        got = render(PAGE, 'frame=1&shaderfx=on', LENS_JS)
        self.assertIsNotNone(got['lens'])
        self.assertGreater(got['lens']['cols'], 10); self.assertTrue(got['lens']['clip']); self.assertTrue(got['lens']['rim'])
        self.assertIn('scale(1.35)', got['lens']['transform'])
        self.assertFalse(got['up'])
        self.assertIsNone(render(PAGE, 'frame=1', LENS_JS)['lens'])
        self.assertIsNone(render(PAGE, 'frame=1&shaderfx=on&motion=reduced', LENS_JS)['lens'])


if __name__ == '__main__':
    unittest.main()
