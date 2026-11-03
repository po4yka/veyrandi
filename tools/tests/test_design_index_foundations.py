"""Check that the design hub Foundations are rule and stage pairs; this does not render a browser."""
import html.parser
import pathlib
import re
import subprocess
import unittest

from tools.visual_tell_gate import lint_paths

ROOT = pathlib.Path(__file__).resolve().parents[2]
INDEX = ROOT / "docs/design/index.html"
VOID = {"br", "hr", "img", "input", "link", "meta", "col", "area", "base", "source", "track", "wbr"}
PAIRS = {
    "identity": 5, "color": 6, "type": 5, "icons": 3, "shape": 3, "charts": 8,
    "blocks": 8, "motion": 3, "access": 5, "privacy": 3, "widgets-rules": 3,
}
SPECIMEN_PAIRS = {"color": "tokens", "type": "type", "icons": "icons", "shape": "shape", "charts": "charts", "motion": "motion"}


class Node:
    def __init__(self, tag, attrs, parent):
        self.tag, self.attrs, self.parent, self.children, self.text = tag, dict(attrs), parent, [], ""

    @property
    def classes(self):
        return (self.attrs.get("class") or "").split()

    def walk(self):
        for child in self.children:
            yield child
            yield from child.walk()

    def find_all(self, tag=None, cls=None):
        return [n for n in self.walk() if (tag is None or n.tag == tag) and (cls is None or cls in n.classes)]

    def direct(self, tag=None, cls=None):
        return [n for n in self.children if (tag is None or n.tag == tag) and (cls is None or cls in n.classes)]


class Tree(html.parser.HTMLParser):
    def __init__(self):
        super().__init__(convert_charrefs=True)
        self.root = Node("root", [], None)
        self.cur = self.root

    def handle_starttag(self, tag, attrs):
        node = Node(tag, attrs, self.cur)
        self.cur.children.append(node)
        if tag not in VOID:
            self.cur = node

    def handle_endtag(self, tag):
        node = self.cur
        while node is not self.root and node.tag != tag:
            node = node.parent
        if node is not self.root:
            self.cur = node.parent

    def handle_data(self, data):
        node = self.cur
        while node is not None:
            node.text += data
            node = node.parent


def foundations():
    source = INDEX.read_text()
    start = source.index('<section id="foundations"')
    end = source.index("</section>", start) + len("</section>")
    tree = Tree()
    tree.feed(source[start:end])
    return tree.root.children[0]


def css(source):
    return source[source.index("<style>"):source.index("</style>")]


def run_node(script, *args):
    return subprocess.run(
        ["node", "-e", "const assert = require('node:assert/strict'); "
         "const {loadMockup} = require('./tools/tests/mockup_runtime.cjs'); " + script, *args],
        cwd=ROOT, capture_output=True, text=True, check=False, timeout=60,
    )


class FoundationsPairTests(unittest.TestCase):
    def test_every_subsection_is_a_rule_and_a_stage(self):
        section = foundations()
        self.assertIn("plain", section.classes, "Foundations sit on the page surface, not in a card")
        articles = section.direct("article", "pair")
        self.assertEqual([a.attrs["id"] for a in articles], list(PAIRS), "nav order and ids")
        for article in articles:
            ident = article.attrs["id"]
            with self.subTest(pair=ident):
                grid = article.direct("div", "pair-grid")
                self.assertEqual(len(grid), 1)
                rule, stage = grid[0].direct("div", "rule"), grid[0].direct("div", "stage")
                self.assertEqual((len(rule), len(stage)), (1, 1), "one rule column and one stage")
                heading = rule[0].direct("h3")[0]
                self.assertEqual(heading.attrs["id"], f"{ident}-h")
                self.assertEqual(article.attrs["aria-labelledby"], f"{ident}-h")
                self.assertRegex(heading.find_all("span", "ref")[0].text, r"DESIGN\.md §\d+", "the DESIGN.md section")
                visible = rule[0].direct("ul", "lines")[0].direct("li")
                self.assertTrue(1 <= len(visible) <= 4, f"{len(visible)} visible rule lines")
                disclosure = rule[0].direct("details", "full")
                rest = disclosure[0].find_all("li") if disclosure else []
                if disclosure:
                    self.assertEqual(disclosure[0].direct("summary")[0].text.strip(), "Full rule")
                    self.assertNotIn("open", disclosure[0].attrs, "the long rule starts collapsed")
                self.assertEqual(len(visible) + len(rest), PAIRS[ident], "no rule line is lost")
                self.assertEqual(bool(rest), PAIRS[ident] > 4, "the disclosure holds exactly the lines past four")

    def test_stage_holds_a_specimen_or_the_mockups_that_prove_the_rule(self):
        for article in foundations().direct("article", "pair"):
            ident = article.attrs["id"]
            with self.subTest(pair=ident):
                stage = article.find_all("div", "stage")[0]
                self.assertEqual(stage.attrs["data-stage"], ident)
                specs = stage.find_all("div", "spec")
                self.assertEqual(len(specs), 1)
                self.assertTrue(stage.find_all("p", "stage-state"), "the stage names the review state it shows")
                if ident in SPECIMEN_PAIRS:
                    self.assertEqual(specs[0].attrs.get("data-spec"), SPECIMEN_PAIRS[ident])
                else:
                    self.assertEqual(specs[0].attrs.get("data-proof"), ident)

    def test_decision_pills_and_reference_tables_survive(self):
        section = foundations()
        self.assertEqual(len(section.find_all("span", "decision")), 14)
        extras = {a.attrs["id"]: a.direct("div", "extra") for a in section.direct("article", "pair")}
        for ident, label in {"type": "Type roles", "motion": "Motion by interaction"}.items():
            with self.subTest(table=ident):
                extra = extras[ident][0]
                self.assertEqual(extra.attrs["aria-label"], label)
                self.assertEqual(extra.attrs["tabindex"], "0", "a scrollable region takes focus")
                self.assertEqual(len(extra.find_all("table")), 1)
        self.assertEqual(extras["color"], [], "the palette table became the palette board")
        self.assertEqual(len(section.find_all("table")), 2)

    def test_hub_surfaces_share_one_concentric_chain(self):
        sheet = css(INDEX.read_text())
        for token in ["--inset:8px", "--r1:28px", "--r2:calc(var(--r1) - var(--inset))", "--r3:calc(var(--r2) - var(--inset))"]:
            self.assertIn(token, sheet)
        self.assertRegex(sheet, r"\.stage\{[^}]*border-radius:var\(--r1\)[^}]*padding:var\(--inset\)")
        self.assertRegex(sheet, r"\.spec\{[^}]*border-radius:var\(--r2\)")
        self.assertRegex(sheet, r"\.art\{[^}]*border-radius:var\(--r3\)")
        self.assertRegex(sheet, r"main>section\{[^}]*border-radius:var\(--r1\)")
        self.assertRegex(sheet, r"main>section\.plain\{background:none;border:0;")
        self.assertEqual([f for f in lint_paths([INDEX]) if f.tell == "T1"], [], "no gradient of any kind")
        self.assertNotRegex(sheet, r"\.stage\{[^}]*(box-shadow|border:)", "the stage has no border and no shadow")

    def test_stage_is_sticky_on_wide_screens_and_stacks_on_narrow_ones(self):
        sheet = css(INDEX.read_text())
        wide = re.search(r"@media \(min-width:901px\) and \(min-height:620px\)\{(.*?)\n\}", sheet, re.S).group(1)
        self.assertRegex(wide, r"\.stage\{position:sticky;top:calc\(var\(--head\) \+ 14px\)\}")
        narrow = re.search(r"@media \(max-width:900px\)\{(.*?)\n\}", sheet, re.S).group(1)
        self.assertIn(".pair-grid{grid-template-columns:minmax(0,1fr)}", narrow)
        self.assertIn("body{grid-template-columns:minmax(0,1fr)}", narrow, "the page column can shrink below its widest table")
        self.assertIn("main table{display:block;max-width:100%;overflow-x:auto}", narrow)
        self.assertNotIn("sticky", narrow, "no sticky stage on narrow screens")

    def test_headings_land_below_the_sticky_header(self):
        source = INDEX.read_text()
        sheet = css(source)
        self.assertNotIn("scroll-margin-top:118px", sheet)
        self.assertGreaterEqual(sheet.count("scroll-margin-top:calc(var(--head)"), 4)
        self.assertRegex(sheet, r"nav\.side\{[^}]*top:var\(--head\)")
        script = """
            const index = loadMockup(process.argv[1]);
            index.run("document.querySelector = () => ({ offsetHeight: 164 }); document.documentElement = { style: { setProperty: (k, v) => { globalThis.head = [k, v]; } } }; measureHead();");
            assert.equal(index.run('head.join(" ")'), '--head 164px');
        """
        result = run_node(script, str(INDEX))
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_stage_and_specimen_follow_the_shared_review_state(self):
        script = """
            const index = loadMockup(process.argv[1]);
            const stages = ['<div class="stage" data-stage="color"><div class="spec" data-spec="tokens"></div><p class="stage-state"></p></div>',
              '<div class="stage" data-stage="blocks"><div class="spec proof" data-proof="blocks"></div><p class="stage-state"></p></div>'].join('');
            index.document.innerHTML = stages;
            index.run("Object.assign(S, { mode: 'dark', pal: 'stone', size: 'xxL' }); renderSpecimens();");
            const [color, blocks] = index.document.querySelectorAll('.stage');
            for (const stage of [color, blocks]) {
              assert.equal(stage.className, 'stage dark');
              assert.equal(stage.getAttribute('data-pal'), 'stone');
            }
            assert.equal(color.querySelector('.stage-state').textContent, 'Live specimen · Dark · Stone · xxL text');
            assert.equal(blocks.querySelector('.stage-state').textContent, 'Mockups open in · Dark · Stone · xxL text');
            assert.equal(color.querySelector('.spec').className, 'spec dark xl');
            assert.equal(blocks.querySelector('.spec').className, 'spec proof dark xl');
            assert.ok(color.querySelector('.spec').innerHTML.includes('Semantic tokens in all four contrast modes with the Stone palette'));
            const links = blocks.querySelectorAll('a');
            assert.equal(links.length, index.run('PROOFS.blocks.length'));
            for (const link of links) {
              assert.match(link.getAttribute('href'), /^mockups\\/[a-z-]+\\.html#/);
              assert.ok(link.getAttribute('href').includes('mode=dark') && link.getAttribute('href').includes('pal=stone'), link.getAttribute('href'));
              assert.equal(link.getAttribute('target'), '_blank');
            }
            index.run("Object.assign(S, { mode: 'light', pal: 'slate', size: 'L' }); renderSpecimens();");
            assert.equal(color.className, 'stage');
            assert.equal(color.querySelector('.stage-state').textContent, 'Live specimen · Light · Slate · L text');
        """
        result = run_node(script, str(INDEX))
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_every_proof_names_a_registered_mockup_and_a_pair(self):
        script = """
            const index = loadMockup(process.argv[1]);
            const proofs = index.run('JSON.stringify(PROOFS)');
            const ids = new Set(index.run('ARTIFACTS.map((a) => a.id)'));
            const out = JSON.parse(proofs);
            for (const [pair, rows] of Object.entries(out)) {
              assert.ok(rows.length >= 1, pair);
              for (const [art, hint] of rows) { assert.ok(ids.has(art), `${pair}: ${art}`); assert.ok(hint.length > 20 && !/[\\u2013\\u2014]/.test(hint), hint); }
            }
            console.log(Object.keys(out).join(','));
        """
        result = run_node(script, str(INDEX))
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(set(result.stdout.strip().split(",")), set(PAIRS) - set(SPECIMEN_PAIRS))

    def test_scroll_spy_prefers_the_subsection_over_its_parent(self):
        source = INDEX.read_text()
        self.assertIn("[...live].reverse().find((l) => l.classList.contains('sub')) || live[0]", source)

    def test_the_change_is_recorded_as_applied_in_the_open_decisions(self):
        script = """
            const index = loadMockup(process.argv[1]);
            const d = index.run("DECISIONS.find((d) => d.area === 'Design hub')");
            assert.equal(d.state, 'applied');
            assert.ok(d.item.includes('2026-10-08') && d.item.includes('IX-1'));
            assert.equal(d.source, 'index.html');
        """
        result = run_node(script, str(INDEX))
        self.assertEqual(result.returncode, 0, result.stderr)


if __name__ == "__main__":
    unittest.main()
