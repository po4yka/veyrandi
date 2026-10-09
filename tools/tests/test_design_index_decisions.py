"""Check the Open decisions cards of the design hub: counts, order, filters, and A/B frames; this does not render a browser."""
import json
import pathlib
import re
import subprocess
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
DESIGN = ROOT / "docs/design"
INDEX = DESIGN / "index.html"
ORDER = ["proposal", "open", "accepted", "applied", "reference"]
AB = {"chips": ("chips", "sticker", "flat"), "ink": ("lead", "paper", "ink"), "palette": ("pal", "harbor", "lagoon"), "styles": ("sticker", "sticker", "tile")}
HEAD = """
    const index = loadMockup(process.argv[1]);
    index.document.innerHTML = '<div id="decisions"></div>';
    index.run('renderDecisions(); bind();');
    const host = index.nodes.decisions;
    const cards = () => host.querySelectorAll('.dcard');
    const shown = () => cards().filter((c) => c.getAttribute('hidden') === null);
    const press = (spec) => host.querySelectorAll('[data-dec]').find((b) => b.getAttribute('data-dec') === spec).click();
"""


def run_node(script, *args):
    return subprocess.run(
        ["node", "-e", "const assert = require('node:assert/strict'); "
         "const {loadMockup} = require('./tools/tests/mockup_runtime.cjs'); " + script, *args],
        cwd=ROOT, capture_output=True, text=True, check=False, timeout=60,
    )


def decisions_css(source):
    start = source.index("/* ===== open decisions: one card")
    return source[start:source.index("@media (min-width:901px)", start)]


class DecisionCardsTests(unittest.TestCase):
    def assert_node(self, script, *args):
        result = run_node(HEAD + script, *args)
        self.assertEqual(result.returncode, 0, result.stderr)
        return result.stdout

    def test_every_decision_is_a_card_with_its_full_text_state_rule_and_open_link(self):
        script = """
            const list = index.run('DECISIONS');
            assert.equal(cards().length, list.length);
            assert.ok(list.length > 50);
            const words = index.run('STATE_WORD');
            list.forEach((d, i) => {
              assert.ok(d.title && d.title.length < 48, 'a short title for entry ' + i);
              const card = host.querySelector('#decision-' + i);
              assert.ok(card, 'card ' + i);
              assert.equal(card.getAttribute('data-decision-state'), d.state);
              assert.equal(card.getAttribute('data-decision-area'), d.area);
              assert.ok(card.textContent.includes(d.item), 'full text of entry ' + i);
              assert.ok(card.textContent.includes(words[d.state]), 'the state word, not only a color');
              assert.ok(card.textContent.includes(d.title));
              if (d.note) assert.ok(card.textContent.includes(d.note), 'the DESIGN.md rule of entry ' + i);
              else assert.ok(card.textContent.includes('No DESIGN.md section is named'));
              assert.equal(card.getAttribute('aria-labelledby'), 'decision-' + i + '-h');
              const open = card.querySelector('[data-dec-open]');
              assert.ok(open && open.getAttribute('href'), 'an Open link on entry ' + i);
              assert.ok(/^(Open|Go to) /.test(open.getAttribute('aria-label')), open.getAttribute('aria-label'));
            });
            assert.ok(!/undefined|NaN|\\[object/.test(host.innerHTML), 'no gap');
            assert.equal(host.querySelectorAll('[data-decision-state]').length, list.length, 'only cards carry the state attribute');
        """
        self.assert_node(script, str(INDEX))

    def test_header_counts_come_from_the_list_and_follow_it(self):
        script = """
            const counts = () => {
              const c = {};
              for (const d of index.run('DECISIONS')) c[d.state] = (c[d.state] || 0) + 1;
              return c;
            };
            const read = () => host.querySelector('[data-dec-summary]').textContent;
            let c = counts();
            let text = read();
            assert.ok(text.startsWith(index.run('DECISIONS.length') + ' decisions: '), text);
            assert.ok(text.includes(c.proposal + ' proposals'), text);
            assert.ok(text.includes(c.open + ' open'), text);
            assert.ok(text.includes(c.applied + ' applied'), text);
            assert.ok(text.includes(c.accepted + ' accepted'), text);
            assert.ok(text.includes(c.reference + ' comparison only'), text);
            const seg = host.querySelectorAll('[data-dec]').find((b) => b.getAttribute('data-dec') === 'state:proposal');
            assert.ok(seg.textContent.includes(String(c.proposal)), 'the state control carries the count');
            index.run("DECISIONS.push({ area: 'Widgets', state: 'proposal', item: 'A probe.', source: 'mockups/widgets.html', title: 'Probe' }); renderDecisions();");
            c = counts();
            assert.ok(read().includes(c.proposal + ' proposals'), 'derived, not typed: ' + read());
            assert.equal(cards().length, index.run('DECISIONS.length'));
            index.run("DECISIONS.splice(0, DECISIONS.length, { area: 'Widgets', state: 'open', item: 'A single probe.', source: 'mockups/widgets.html', title: 'Probe' }); renderDecisions();");
            assert.equal(read(), '1 decision: 1 open.');
            assert.equal(host.querySelectorAll('.dgroup').length, 1);
        """
        self.assert_node(script, str(INDEX))

    def test_cards_group_by_area_with_counts_and_go_by_state_then_area(self):
        script = """
            const order = JSON.parse(process.argv[2]);
            const groups = host.querySelectorAll('.dgroup');
            const list = index.run('DECISIONS');
            const areas = [...new Set(list.map((d) => d.area))];
            assert.equal(groups.length, areas.length);
            const rank = (d) => order.indexOf(d.state);
            const seen = [];
            for (const g of groups) {
              const area = g.getAttribute('data-dgroup');
              seen.push(area);
              const mine = list.filter((d) => d.area === area);
              assert.ok(g.querySelector('h3').textContent === area);
              assert.ok(g.querySelector('[data-dcount]').textContent.startsWith(mine.length + ' decision'), area);
              const ranks = g.querySelectorAll('.dcard').map((c) => rank(list[Number(c.getAttribute('data-dec-index'))]));
              assert.equal(ranks.length, mine.length, 'every card of ' + area + ' sits in its group');
              assert.deepEqual(ranks, [...ranks].sort((a, b) => a - b), 'cards go by state inside ' + area);
            }
            const best = (area) => Math.min(...list.filter((d) => d.area === area).map(rank));
            for (let i = 1; i < seen.length; i++) {
              const a = best(seen[i - 1]), b = best(seen[i]);
              assert.ok(a < b || (a === b && seen[i - 1].localeCompare(seen[i]) < 0), 'areas go by state, then name: ' + seen.join(' | '));
            }
            // The area cell is no longer blank under the first row of a group: every card names its state and title.
            for (const card of cards()) assert.ok(card.querySelector('h4').textContent.length > 3);
        """
        self.assert_node(script, str(INDEX), json.dumps(ORDER))

    def test_filters_hide_cards_and_never_remove_one(self):
        script = """
            const list = index.run('DECISIONS');
            const status = () => host.querySelector('[data-dec-status]').textContent;
            const pressed = () => host.querySelectorAll('[data-dec]').filter((b) => b.getAttribute('aria-pressed') === 'true').map((b) => b.getAttribute('data-dec'));
            assert.equal(shown().length, list.length, 'everything shows by default');
            assert.deepEqual(pressed(), ['state:all', 'area:all']);
            assert.ok(status().includes('Showing ' + list.length + ' of ' + list.length));
            press('state:open');
            assert.equal(shown().length, list.filter((d) => d.state === 'open').length);
            assert.ok(shown().every((c) => c.getAttribute('data-decision-state') === 'open'));
            assert.equal(cards().length, list.length, 'cards stay in the page');
            assert.ok(pressed().includes('state:open') && !pressed().includes('state:all'));
            assert.ok(host.querySelectorAll('.dgroup').some((g) => g.getAttribute('hidden') !== null), 'an empty group hides');
            press('area:Widgets');
            assert.equal(shown().length, 0);
            assert.ok(/No decision/.test(status()), status());
            press('state:all');
            assert.equal(shown().length, list.filter((d) => d.area === 'Widgets').length);
            assert.ok(shown().every((c) => c.getAttribute('data-decision-area') === 'Widgets'));
            const group = host.querySelector('[data-dgroup="Root screens"]');
            assert.ok(group.getAttribute('hidden') !== null);
            press('area:Root screens'); press('state:proposal');
            const n = list.filter((d) => d.area === 'Root screens' && d.state === 'proposal').length;
            assert.equal(shown().length, n);
            assert.ok(group.querySelector('[data-dcount]').textContent.startsWith(n + ' of '), group.querySelector('[data-dcount]').textContent);
            press('area:all'); press('state:all');
            assert.equal(shown().length, list.length, 'All restores every card');
            index.run("decisionFilter('state:bogus'); decisionFilter('area:Nowhere');");
            assert.equal(shown().length, list.length, 'unknown values are ignored');
        """
        self.assert_node(script, str(INDEX))

    def test_controls_are_buttons_in_named_groups_so_the_keyboard_reaches_them(self):
        script = """
            const groups = host.querySelectorAll('[role="group"]');
            const labels = groups.map((g) => g.getAttribute('aria-label'));
            assert.ok(labels.includes('Filter by state') && labels.includes('Filter by area'));
            const buttons = host.querySelectorAll('[data-dec]');
            assert.ok(buttons.length > 10);
            for (const b of buttons) {
              assert.equal(b.tagName, 'BUTTON'); assert.equal(b.getAttribute('type'), 'button');
              assert.ok(['true', 'false'].includes(b.getAttribute('aria-pressed')));
            }
            assert.equal(host.querySelector('[data-dec-status]').getAttribute('role'), 'status');
            for (const a of host.querySelectorAll('a')) assert.ok(a.getAttribute('href'), 'a link has a target');
            for (const a of host.querySelectorAll('[target="_blank"]')) assert.ok(a.getAttribute('rel').includes('noopener'));
        """
        self.assert_node(script, str(INDEX))

    def test_ab_frames_carry_option_keys_that_the_mockup_reads_back(self):
        script = """
            const AB = JSON.parse(process.argv[2]);
            index.run("Object.assign(S, { mode: 'dark', pal: 'copper', size: 'xxL', lang: 'ru' }); renderDecisions();");
            const list = index.run('DECISIONS');
            const withAb = list.filter((d) => d.ab);
            assert.equal(JSON.stringify(withAb.map((d) => d.ab).sort()), JSON.stringify(Object.keys(AB).sort()));
            for (const d of withAb) {
              const [key, a, b] = AB[d.ab];
              const card = host.querySelector('#decision-' + list.indexOf(d));
              assert.ok(card.querySelector('[role="group"]'), 'the pair is a labelled group');
              const tiles = card.querySelectorAll('[data-thumb]');
              assert.deepEqual(tiles.map((t) => t.getAttribute('data-thumb')), ['ab:' + d.ab + ':a', 'ab:' + d.ab + ':b']);
              const links = card.querySelectorAll('[data-thumb-open]');
              assert.equal(links.length, 2);
              const file = d.ab === 'styles' ? 'difference-card' : 'root-screens';
              const values = [];
              for (const link of links) {
                const href = link.getAttribute('href');
                assert.ok(href.startsWith('mockups/' + file + '.html#'), href);
                assert.ok(!href.includes('frame=1'));
                assert.ok(/^Open .+ in a new tab$/.test(link.getAttribute('aria-label')));
                assert.ok(/^[AB] · /.test(link.querySelector('b').textContent), 'a visible label');
                const q = new URLSearchParams(href.split('#')[1]);
                values.push(q.get(key));
                // The shared state reaches the frame, except the key that the option owns.
                if (d.ab !== 'ink') assert.equal(q.get('mode'), 'dark');
                if (d.ab !== 'palette') assert.equal(q.get('pal'), 'copper');
                if (d.ab === 'ink') assert.equal(q.get('mode'), 'light', 'the Ink lead is a light appearance');
                const app = loadMockup('docs/design/mockups/' + file + '.html');
                app.location.hash = '#' + href.split('#')[1];
                app.run('readHash();');
                assert.equal(app.run('S.' + key), q.get(key), key + ' is read back by ' + file);
              }
              assert.deepEqual(values, [a, b]);
              const frames = card.querySelectorAll('iframe');
              assert.equal(frames.length, 2, 'the harness has no observer, so both frames mount');
              for (const f of frames) {
                assert.equal(f.getAttribute('tabindex'), '-1'); assert.equal(f.getAttribute('aria-hidden'), 'true');
                assert.ok(f.getAttribute('src').endsWith('&frame=1'));
              }
            }
            // A frame follows the review state when it changes.
            index.run("S.lang = 'en'; syncFrames();");
            const ink = host.querySelectorAll('[data-thumb-open="ab:ink:b"]')[0];
            assert.equal(new URLSearchParams(ink.getAttribute('href').split('#')[1]).get('lang'), 'en');
            assert.equal(new URLSearchParams(ink.getAttribute('href').split('#')[1]).get('lead'), 'ink');
            // The wall keeps working beside the cards.
            assert.equal(index.run("wallTile('root:planning').key"), 'root:planning');
        """
        self.assert_node(script, str(INDEX), json.dumps(AB))

    def test_motion_items_point_to_the_motion_board_and_other_items_open_their_screen(self):
        script = """
            const list = index.run('DECISIONS');
            const card = (needle) => host.querySelector('#decision-' + list.findIndex((d) => d.title === needle));
            for (const title of ['Soft continuity motion', 'Motion timing constants']) assert.ok(card(title).innerHTML.includes('href="#motion"'), title);
            const href = (title) => card(title).querySelector('[data-dec-open]').getAttribute('href');
            const q = (title) => new URLSearchParams(href(title).split('#')[1]);
            assert.ok(href('Day-total bars').startsWith('mockups/root-screens.html#') && q('Day-total bars').get('screen') === 'transactions');
            assert.equal(q('Net worth history').get('screen'), 'capital');
            assert.equal(q('Ink lead contrast').get('lead'), 'ink');
            assert.equal(q('Ink lead contrast').get('mode'), 'light');
            assert.ok(href('Outline and Tile sticker styles').startsWith('mockups/difference-card.html#'));
            assert.equal(href('Chart gallery'), '#charts', 'a hub item goes to its part of this page');
            assert.equal(card('Chart gallery').querySelector('[data-dec-open]').getAttribute('target'), null);
            assert.equal(href('Recorded view placement').split('#')[0], 'mockups/upcoming-calendar.html');
            for (const d of list) if (d.view && !['foundations', 'color', 'charts', 'motion', 'screens', 'open'].includes(d.view)) {
              assert.ok(['overview', 'transactions', 'planning', 'capital', 'analytics'].includes(d.view), d.view);
            }
        """
        self.assert_node(script, str(INDEX))

    def test_the_change_is_recorded_as_applied_and_the_style_has_no_gradient(self):
        script = """
            const d = index.run("DECISIONS.find((x) => x.item.includes('IX-8'))");
            assert.equal(d.state, 'applied'); assert.equal(d.area, 'Design hub');
            assert.ok(d.item.includes('2026-10-08'));
        """
        self.assert_node(script, str(INDEX))
        source = INDEX.read_text()
        self.assertIn("tools/tests/test_design_index_decisions.py", source, "named in the Evidence table")
        css = decisions_css(source)
        self.assertNotRegex(css, r"gradient", "no gradient on the hub")
        self.assertNotRegex(css, r"var\(--font-display\)|Geist", "Geist is for product hero figures only")
        self.assertIn("repeat(auto-fill,minmax(min(100%,440px),1fr))", css, "the grid collapses to one column on a phone")
        self.assertIn("border-radius:var(--r2)", css, "the card follows the concentric chain")
        self.assertIn("border-radius:var(--r3)", css, "the frame follows the concentric chain")
        self.assertIn(":focus-visible", css, "visible focus on the controls")
        self.assertNotRegex(css, r"var\(--tint\)|var\(--review\)", "hub chrome stays neutral")
        self.assertRegex(css, r"@media \(max-width:560px\)", "a smaller frame fits two on a phone")
        self.assertNotRegex(source, r"https?://")
        self.assertRegex(source, re.compile(r"title: 'Decision cards'"))


if __name__ == "__main__":
    unittest.main()
