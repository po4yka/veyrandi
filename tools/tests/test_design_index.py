"""Check the design documentation index and its contract with every mockup; this does not render a browser."""
import json
import pathlib
import re
import subprocess
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
DESIGN = ROOT / "docs/design"
INDEX = DESIGN / "index.html"
MOCKUPS = sorted((DESIGN / "mockups").glob("*.html"))
CURRENT = ["card-use-cases", "difference-card", "motion-effects", "root-screens", "upcoming-calendar", "widgets"]
SHARED = {"mode": "dark", "pal": "stone", "size": "xxL", "lang": "ru", "weekStart": "sunday"}


def run_node(script, *args):
    result = subprocess.run(
        ["node", "-e", "const assert = require('node:assert/strict'); "
         "const {loadMockup} = require('./tools/tests/mockup_runtime.cjs'); " + script, *args],
        cwd=ROOT, capture_output=True, text=True, check=False, timeout=60,
    )
    return result


class DesignIndexTests(unittest.TestCase):
    def assert_node(self, script, *args):
        result = run_node(script, *args)
        self.assertEqual(result.returncode, 0, result.stderr)
        return result.stdout

    def test_every_mockup_is_registered_linked_and_links_back(self):
        index = INDEX.read_text()
        catalog = (DESIGN / "mockups/README.md").read_text()
        self.assertTrue(MOCKUPS)
        for mockup in MOCKUPS:
            with self.subTest(mockup=mockup.name):
                self.assertIn(f"file: 'mockups/{mockup.name}'", index, "not in the ARTIFACTS registry")
                self.assertIn(f'href="mockups/{mockup.name}"', index, "not in the file map")
                self.assertIn(f"]({mockup.name})", catalog, "not in the mockup catalog")
                self.assertIn('href="../index.html"', mockup.read_text(), "no header link to the index")
        for handoff in sorted((DESIGN / "mockups").glob("*.handoff.md")):
            self.assertIn(f"handoff: 'mockups/{handoff.name}'", index)
            self.assertIn(f"]({handoff.name})", catalog)

    def test_index_is_self_contained(self):
        source = INDEX.read_text()
        self.assertNotRegex(source, r"https?://", "the index must load no network resource and name no external site")
        self.assertEqual(source.count("<script>"), 1)
        self.assertEqual(source.count("@font-face"), 4, "Geist Regular, Medium, SemiBold, and Bold")
        self.assertIn("OFL 1.1", source)
        self.assertIn('href="../../DESIGN.md"', source)
        self.assertIn('href="README.md"', source)

    def test_shared_state_reaches_every_current_mockup(self):
        script = """
            const index = loadMockup(process.argv[1]);
            const shared = JSON.parse(process.argv[2]);
            index.run(`Object.assign(S, ${JSON.stringify(shared)});`);
            const out = {};
            for (const id of index.run('ARTIFACTS.map((a) => a.id)')) {
              const file = index.run(`artifact(${JSON.stringify(id)}).file`);
              const hash = index.run(`mockupHash(${JSON.stringify(id)})`);
              assert.ok(/^[A-Za-z0-9=&%+._-]+$/.test(hash), `address for ${id}: ${hash}`);
              const app = loadMockup('docs/design/' + file);
              app.location.hash = '#' + hash;
              app.run('readHash();');
              if (file.includes('upcoming-calendar')) app.run('render();');
              out[id] = app.run('JSON.stringify(S)');
            }
            console.log(JSON.stringify(out));
        """
        out = json.loads(self.assert_node(script, str(INDEX), json.dumps(SHARED)))
        for art_id in ["root", "calendar", "difference", "cards", "widgets"]:
            state = json.loads(out[art_id])
            with self.subTest(artifact=art_id):
                self.assertTrue(state["dark"], "appearance")
                self.assertEqual(state["pal"], "stone", "palette")
        self.assertEqual(json.loads(out["root"])["size"], "xxL")
        self.assertEqual(json.loads(out["root"])["lang"], "ru")
        self.assertEqual(json.loads(out["root"])["weekStart"], "sunday")
        self.assertEqual(json.loads(out["root"])["screen"], "overview")
        self.assertEqual(json.loads(out["calendar"])["size"], "xxL")
        self.assertEqual(json.loads(out["calendar"])["weekStart"], "sunday")
        self.assertEqual(json.loads(out["calendar"])["view"], "planned")
        self.assertEqual(json.loads(out["widgets"])["size"], "xxL")
        self.assertEqual(json.loads(out["widgets"])["look"], "color")
        self.assertFalse(json.loads(out["widgets"])["hidden"])
        for art_id in ["difference", "cards"]:
            self.assertEqual(json.loads(out[art_id])["lang"], "ru")

    def test_own_controls_and_an_open_embed_keep_their_keys(self):
        script = """
            const index = loadMockup(process.argv[1]);
            index.run("OWN.root = { screen: 'capital' }; OWN.widgets = { hidden: '1', look: 'clear' };");
            assert.ok(index.run("mockupHash('root')").startsWith('screen=capital&mode=light&pal=slate'));
            assert.equal(index.run("mockupHash('widgets')"), 'mode=light&look=clear&hidden=1&pal=slate&size=L&lang=en');
            // Keys the index does not own survive a merge with the embed's current address.
            const merged = new URLSearchParams(index.run("mockupHash('root', S, OWN.root, 'screen=planning&chips=flat&lead=ink&mode=dark')"));
            assert.equal(merged.get('chips'), 'flat'); assert.equal(merged.get('lead'), 'ink');
            assert.equal(merged.get('screen'), 'capital'); assert.equal(merged.get('mode'), 'light');
            // The index address accepts only known values; an unknown or removed palette selects Slate.
            index.run("S.pal = 'stone';");
            index.location.hash = '#mode=dark&pal=bogus&size=xxL&lang=fr&weekStart=sunday';
            index.run('readHash();');
            assert.deepEqual(index.run('JSON.stringify(S)'), JSON.stringify({ mode: 'dark', pal: 'slate', size: 'xxL', lang: 'en', weekStart: 'sunday', motion: 'full', glass: 'regular' }));
            index.run("S.pal = 'stone';");
            index.location.hash = '#pal=harbor';
            index.run('readHash(); writeHash();');
            assert.equal(index.run('S.pal'), 'slate');
            assert.ok(index.location.hash.includes('pal=slate'));
            index.location.hash = '#pal=stone';
            index.run('readHash();');
            assert.equal(index.run('S.pal'), 'stone', 'a known palette round-trips');
        """
        self.assert_node(script, str(INDEX))

    def test_specimens_artifacts_and_decisions_render_without_gaps(self):
        script = """
            const index = loadMockup(process.argv[1]);
            for (const name of index.run('Object.keys(SPECIMENS)')) {
              const html = index.run(`SPECIMENS[${JSON.stringify(name)}]()`);
              assert.ok(html.length > 200, name);
              assert.ok(!/undefined|NaN|\\[object/.test(html), `${name} has a gap`);
            }
            assert.ok(index.run("SPECIMENS.type()").includes('€3,200.00'));
            assert.ok(index.run("SPECIMENS.icons()").includes('<path d='), 'SF Symbol outlines');
            assert.ok(index.run("SPECIMENS.charts()").includes('var(--tint)'), 'current period in the tint');
            index.document.innerHTML = '<div id="artifacts"></div><div id="decisions"></div>';
            index.run('renderArtifacts(); renderDecisions();');
            const arts = index.document.querySelectorAll('[data-artifact]');
            assert.equal(arts.length, index.run('ARTIFACTS.length'));
            const text = index.nodes.artifacts.textContent;
            for (const title of ['Root screens', 'Upcoming calendar', 'Difference card', 'Card use cases', 'Widgets']) assert.ok(text.includes(title), title);
            assert.ok(!/undefined|NaN/.test(index.nodes.artifacts.innerHTML));
            const rows = index.document.querySelectorAll('[data-decision-state]');
            assert.equal(rows.length, index.run('DECISIONS.length'));
            assert.ok(rows.length >= 15);
            for (const row of rows) assert.ok(['accepted', 'proposal', 'open', 'applied', 'reference'].includes(row.getAttribute('data-decision-state')));
            assert.ok(index.nodes.decisions.textContent.includes('Slate palette'));
        """
        self.assert_node(script, str(INDEX))

    def test_current_mockups_follow_address_changes(self):
        for name in CURRENT:
            source = (DESIGN / f"mockups/{name}.html").read_text()
            with self.subTest(mockup=name):
                self.assertIn("addEventListener('hashchange'", source)
                self.assertTrue(re.search(r"^function readHash\(", source, re.MULTILINE))
                self.assertTrue(re.search(r"^function writeHash\(", source, re.MULTILINE))

    def test_adopted_artwork_defaults_remain_distinct_from_proposals(self):
        script = """
            const index = loadMockup(process.argv[1]);
            for (const term of ['Slate palette', 'Sticker chips', 'trip-cover stickers']) {
              const decision = index.run(`DECISIONS.find(d => d.item.includes(${JSON.stringify(term)}))`);
              assert.equal(decision.state, 'accepted', term);
            }
            assert.equal(index.run("DECISIONS.find(d => d.item.startsWith('Ink lead')).state"), 'proposal');
            const widgets = loadMockup(process.argv[2]);
            assert.equal(widgets.run('S.stickers'), true);
            for (const file of process.argv.slice(3)) {
              const app = loadMockup(file);
              assert.equal(app.run('S.pal'), 'slate');
              assert.equal(app.run('S.chips'), 'sticker');
              assert.equal(app.run('S.lead'), 'paper');
            }
        """
        self.assert_node(script, str(INDEX), str(DESIGN / "mockups/widgets.html"),
                         str(DESIGN / "mockups/difference-card.html"),
                         str(DESIGN / "mockups/card-use-cases.html"))

    def test_card_catalogs_mirror_their_review_state_in_the_address(self):
        script = """
            const app = loadMockup(process.argv[1]);
            app.location.hash = '#mode=light&lead=ink&chips=flat&card=page&lang=ru&width=440&pal=sage';
            app.run('readHash();');
            const s = JSON.parse(app.run('JSON.stringify(S)'));
            assert.equal(s.lead, 'ink'); assert.equal(s.dark, false); assert.equal(s.chips, 'flat'); assert.equal(s.card, 'page');
            assert.equal(s.lang, 'ru'); assert.equal(s.width, 440); assert.equal(s.pal, 'sage');
            app.location.hash = '#mode=ink&lead=none&chips=none&sticker=tile&width=9999&pal=none';
            app.run('readHash();');
            assert.deepEqual(JSON.parse(app.run('JSON.stringify(S)')), { ...s, pal: 'slate' }, 'unknown values are ignored; an unknown palette selects Slate');
            app.run('writeHash();');
            assert.equal(app.location.hash, '#mode=light&lead=ink&chips=flat&card=page&lang=ru&width=440&pal=slate');
        """
        for name in ["card-use-cases", "difference-card"]:
            with self.subTest(mockup=name):
                self.assert_node(script, str(DESIGN / f"mockups/{name}.html"))


if __name__ == "__main__":
    unittest.main()
