"""Check the Screens wall of the design hub and its artifact cards; this does not render a browser."""
import pathlib
import re
import subprocess
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
DESIGN = ROOT / "docs/design"
INDEX = DESIGN / "index.html"
MOCKUPS = ["root-screens", "upcoming-calendar", "difference-card", "card-use-cases", "motion-effects", "widgets"]
SCREENS = ["overview", "transactions", "planning", "capital", "analytics"]


def run_node(script, *args):
    return subprocess.run(
        ["node", "-e", "const assert = require('node:assert/strict'); "
         "const {loadMockup} = require('./tools/tests/mockup_runtime.cjs'); " + script, *args],
        cwd=ROOT, capture_output=True, text=True, check=False, timeout=60,
    )


def wall_css(source):
    start = source.index("/* ===== screens wall")
    return source[start:source.index("@media (min-width:901px)", start)]


class ScreensWallTests(unittest.TestCase):
    def assert_node(self, script, *args):
        result = run_node(script, *args)
        self.assertEqual(result.returncode, 0, result.stderr)
        return result.stdout

    def test_wall_has_five_root_frames_then_one_frame_per_other_mockup(self):
        script = """
            const index = loadMockup(process.argv[1]);
            index.document.innerHTML = '<div id="wall"></div>';
            index.run("Object.assign(S, { mode: 'dark', pal: 'stone', size: 'xxL', lang: 'ru', weekStart: 'sunday' }); renderWall();");
            const rows = index.document.querySelectorAll('.wall-row');
            assert.equal(rows.length, 2, 'the root row and the row of the other mockups');
            const keys = (row) => row.querySelectorAll('[data-thumb]').map((t) => t.getAttribute('data-thumb'));
            assert.deepEqual(keys(rows[0]), ['overview', 'transactions', 'planning', 'capital', 'analytics'].map((k) => 'root:' + k));
            assert.deepEqual(keys(rows[1]), ['calendar', 'difference', 'cards', 'motion', 'widgets']);
            const links = index.document.querySelectorAll('[data-thumb-open]');
            assert.equal(links.length, 10);
            for (const link of links) {
              const href = link.getAttribute('href');
              const key = link.getAttribute('data-thumb-open');
              assert.ok(href.startsWith('mockups/'), href);
              assert.ok(!href.includes('frame=1'), 'the link opens the full mockup, not the frame: ' + href);
              const q = new URLSearchParams(href.split('#')[1]);
              assert.equal(q.get('mode'), 'dark'); assert.equal(q.get('pal'), 'stone');
              if (key.startsWith('root:')) {
                assert.equal(q.get('screen'), key.slice(5)); assert.equal(q.get('lang'), 'ru'); assert.equal(q.get('size'), 'xxL');
                assert.ok(href.startsWith('mockups/root-screens.html#'));
              }
              assert.equal(link.getAttribute('target'), '_blank'); assert.ok(link.getAttribute('rel').includes('noopener'));
              assert.ok(/^Open .+ in a new tab$/.test(link.getAttribute('aria-label')), link.getAttribute('aria-label'));
              assert.ok(link.textContent.trim().length > 3, 'a visible caption');
            }
            const tile = index.document.querySelectorAll('[data-thumb]')[0];
            assert.ok(tile.getAttribute('style').includes('--fw:471') && tile.getAttribute('style').includes('--fh:987'), 'the device with its bezel');
            assert.ok(!/undefined|NaN|\\[object/.test(index.nodes.wall.innerHTML));
        """
        self.assert_node(script, str(INDEX))

    def test_frames_mount_only_when_they_scroll_into_view(self):
        script = """
            const index = loadMockup(process.argv[1]);
            index.document.innerHTML = '<div id="wall"></div>';
            index.run(`window.IntersectionObserver = globalThis.IntersectionObserver = class {
              constructor(callback, options) { this.callback = callback; this.options = options; this.targets = []; globalThis.__io = this; }
              observe(target) { this.targets.push(target); }
              unobserve(target) { globalThis.__unobserved = (globalThis.__unobserved || []).concat(target.getAttribute('data-thumb')); }
            };`);
            index.run('renderWall();');
            assert.equal(index.document.querySelectorAll('iframe').length, 0, 'nothing mounts on render');
            const io = index.run('globalThis.__io');
            assert.equal(io.targets.length, 10);
            assert.ok(/^\\d+px$/.test(io.options.rootMargin), 'a margin ahead of the scroll');
            io.callback([{ target: io.targets[1], isIntersecting: true }, { target: io.targets[2], isIntersecting: false }]);
            const frames = index.document.querySelectorAll('iframe');
            assert.equal(frames.length, 1, 'only the visible tile mounts');
            assert.equal(frames[0].getAttribute('data-thumb-frame'), 'root:transactions');
            assert.equal(index.run('JSON.stringify(globalThis.__unobserved)'), '["root:transactions"]', 'a mounted tile is not observed again');
            io.callback([{ target: io.targets[1], isIntersecting: true }]);
            assert.equal(index.document.querySelectorAll('iframe').length, 1, 'a second callback does not mount twice');
        """
        self.assert_node(script, str(INDEX))

    def test_a_frame_is_inert_labelled_and_follows_the_shared_state(self):
        script = """
            const index = loadMockup(process.argv[1]);
            index.document.innerHTML = '<div id="wall"></div>';
            index.run('renderWall();');  // no IntersectionObserver in the harness, so every tile mounts
            const frames = () => index.document.querySelectorAll('iframe[data-thumb-frame]');
            assert.equal(frames().length, 10);
            for (const frame of frames()) {
              const src = frame.getAttribute('src');
              assert.ok(src.endsWith('&frame=1'), src);
              assert.equal(frame.getAttribute('tabindex'), '-1');
              assert.equal(frame.getAttribute('aria-hidden'), 'true');
              assert.ok(frame.getAttribute('title').endsWith(' frame'));
            }
            const root = frames().filter((f) => f.getAttribute('src').startsWith('mockups/root-screens.html#'));
            assert.deepEqual(root.map((f) => new URLSearchParams(f.getAttribute('src').split('#')[1]).get('screen')), ['overview', 'transactions', 'planning', 'capital', 'analytics']);
            // A review change repaints every frame and every link through the address, without a new iframe.
            index.run("S.pal = 'stone'; S.mode = 'dark'; S.lang = 'ru'; syncFrames();");
            assert.equal(frames().length, 10);
            for (const frame of frames()) {
              const q = new URLSearchParams(frame.getAttribute('src').split('#')[1]);
              assert.equal(q.get('pal'), 'stone'); assert.equal(q.get('mode'), 'dark'); assert.equal(q.get('frame'), '1');
            }
            for (const link of index.document.querySelectorAll('[data-thumb-open]')) {
              assert.equal(new URLSearchParams(link.getAttribute('href').split('#')[1]).get('pal'), 'stone');
            }
            // An artifact's own control reaches its frame too.
            index.run("OWN.widgets = { look: 'clear', hidden: '1' }; syncFrames();");
            const widgets = frames().find((f) => f.getAttribute('data-thumb-frame') === 'widgets');
            const q = new URLSearchParams(widgets.getAttribute('src').split('#')[1]);
            assert.equal(q.get('look'), 'clear'); assert.equal(q.get('hidden'), '1');
        """
        self.assert_node(script, str(INDEX))

    def test_every_mockup_reads_the_frame_key_and_shows_only_its_content(self):
        script = """
            const app = loadMockup(process.argv[1]);
            app.document.body = app.document.createElement('body');
            const before = app.run('JSON.stringify(S)');
            app.location.hash = '#mode=light';
            app.run('readHash();');
            assert.ok(!app.document.body.classList.contains('frame'), 'a plain address is not a frame');
            app.location.hash = '#mode=light&frame=1';
            app.run('readHash();');
            assert.ok(app.document.body.classList.contains('frame'));
            assert.equal(app.run('JSON.stringify(S)'), before, 'the frame key changes no review state');
        """
        for name in MOCKUPS:
            source = (DESIGN / f"mockups/{name}.html").read_text()
            with self.subTest(mockup=name):
                self.assertEqual(source.count("body.frame{display:block"), 1)
                for hidden in ("body.frame header.top", "body.frame aside", "body.frame .stage .meta", "body.frame .stage .foot"):
                    self.assertIn(hidden, source)
                self.assertIn("html:has(body.frame){background:transparent}", source)
                self.assertIn("if (h.get('frame') === '1') document.body?.classList.add('frame');", source)
                self.assert_node(script, str(DESIGN / f"mockups/{name}.html"))

    def test_wall_styles_clip_inside_their_own_container_and_stay_neutral(self):
        css = wall_css(INDEX.read_text())
        self.assertRegex(css, r"\.wall-row\{[^}]*overflow-x:auto")
        self.assertRegex(css, r"\.tile iframe\{[^}]*pointer-events:none")
        self.assertRegex(css, r"\.tile iframe\{[^}]*transform:scale\(calc\(220 / var\(--fw\)\)\)")
        self.assertRegex(css, r"\.tile \.clip\{[^}]*width:220px[^}]*overflow:hidden")
        self.assertRegex(css, r"\.tile \.tl\{[^}]*min-height:44px")
        self.assertIn(".tile:has(.tl:focus-visible) .clip{outline:2px solid var(--link)", css)
        self.assertNotIn("gradient", css)
        self.assertNotRegex(css, r"var\(--tint\)", "hub chrome stays neutral")
        self.assertNotIn("--font-display", css, "no Geist in hub chrome")

    def test_artifact_cards_keep_a_summary_and_move_the_rest_into_details(self):
        script = """
            const index = loadMockup(process.argv[1]);
            index.document.innerHTML = '<div id="artifacts"></div>';
            index.run('renderArtifacts();');
            const cards = index.document.querySelectorAll('[data-artifact]');
            assert.equal(cards.length, 6);
            for (const card of cards) {
              const id = card.getAttribute('data-artifact');
              const a = JSON.parse(index.run(`JSON.stringify(artifact(${JSON.stringify(id)}))`));
              const details = card.querySelectorAll('details.more');
              assert.equal(details.length, 1, id);
              assert.equal(details[0].getAttribute('open'), null, 'collapsed by default');
              const inside = details[0].textContent;
              assert.ok(inside.includes(a.limits), id + ' limits');
              assert.ok(inside.includes(a.owns), id + ' owns');
              assert.ok(inside.includes(a.rules), id + ' rules');
              assert.ok(a.tests ? inside.includes(a.tests) : inside.includes('No template tests'), id + ' tests');
              assert.ok(details[0].querySelector('[data-addr]'), id + ' address');
              // What stays outside the disclosure: the title row, one sentence, the controls, and the embed button.
              const outside = card.textContent.replace(inside, '');
              assert.ok(!outside.includes('Limits.') && !outside.includes('Tests.') && !outside.includes('mockups/'), id + ' keeps nothing of the details outside');
              assert.ok(a.summary.length > 20 && a.summary.length < 130 && a.summary.endsWith('.') && !/\\.\\s/.test(a.summary), id + ' one sentence');
              assert.ok(card.querySelector('.sum').textContent.includes(a.summary));
              assert.ok(card.querySelector('[data-open]'), id + ' Open link');
              assert.equal(card.innerHTML.includes('>Handoff</a>'), !!a.handoff, id + ' handoff link');
              if (a.handoff) assert.ok(card.innerHTML.includes('href="' + a.handoff + '"'), id + ' handoff target');
              const show = card.querySelector('button.show');
              assert.equal(show.textContent, 'Show the mockup here'); assert.equal(show.getAttribute('aria-expanded'), 'false');
              assert.ok(card.querySelector('.embed'), 'the embed host stays');
            }
            // The details summary is a native disclosure label.
            assert.ok(index.nodes.artifacts.innerHTML.includes('<summary>Details</summary>'));
        """
        self.assert_node(script, str(INDEX))

    def test_wall_comes_first_in_its_section_and_the_page_stays_offline(self):
        source = INDEX.read_text()
        section = source[source.index('<section id="screens">'):source.index('<section id="open">')]
        self.assertLess(section.index('id="wall"'), section.index('id="artifacts"'))
        self.assertNotRegex(source, r"https?://")
        self.assertEqual(source.count("<script>"), 1)
        for name in MOCKUPS:
            self.assertIn(f"file: 'mockups/{name}.html'", source)
        decision = re.search(r"area: 'Design hub', state: 'applied', item: 'Screens wall by the 2026-10-08 audit \(finding IX-7\)", source)
        self.assertTrue(decision, "an applied Design hub decision for the wall")


if __name__ == "__main__":
    unittest.main()
