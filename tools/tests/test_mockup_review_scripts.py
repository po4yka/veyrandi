"""Check the mockup map and the render audit of the ios-html-mockup skill; this does not render a browser."""
import ast
import json
import pathlib
import subprocess
import sys
import tempfile
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
SCRIPTS = ROOT / ".agents/skills/ios-html-mockup/scripts"
MAP = SCRIPTS / "mockup-map.py"

MOCKUP = "\n".join([
    "<!doctype html><html><head><style>",
    "/* ===== app layer ===== */",
    ".app{--bg:#fff}",
    "</style></head><body>",
    "<script>",
    "/* ----- pages ----- */",
    "const PAGES = {};",
    "PAGES['account'] = { body: () => accountPage() };",
    "ACTION_HANDLERS['page-close'] = () => {};",
    "function accountPage() { return '<button data-action=\"page-close\">Back</button>'; }",
    "const rowOf = (o) => o;",
    "const glyphs = '" + "x" * 2500 + "';",
    "Object.assign(ACTION_HANDLERS, {",
    "  'st-open': () => {},",
    "  stClose: () => ({",
    "    nested: 1,",
    "  }),",
    "});",
    "</script></body></html>",
])


def run_map(*args):
    return subprocess.run([sys.executable, str(MAP), *map(str, args)], capture_output=True, text=True, check=False)


def run_audit(spec, options=None):
    script = (
        "const {run} = require('./tools/tests/render_audit_dom.cjs');"
        "process.stdout.write(JSON.stringify(run(JSON.parse(process.argv[1]), JSON.parse(process.argv[2]))));"
    )
    result = subprocess.run(
        ["node", "-e", script, json.dumps(spec), json.dumps(options or {})],
        cwd=ROOT, capture_output=True, text=True, check=False, timeout=60,
    )
    if result.returncode != 0:
        raise AssertionError(result.stderr)
    return json.loads(result.stdout)


def app(*children, scale=1.0, scroll=None):
    """An app layer at 402 pt; a review scale draws it smaller on the page."""
    spec = {"attrs": {"class": "app"}, "rect": [0, 0, 402 * scale, 874 * scale], "offsetWidth": 402, "children": list(children)}
    if scroll:
        spec["scroll"] = scroll
    return spec


def button(left, top, width, height, label="Edit", **extra):
    return {"tag": "button", "attrs": {"aria-label": label, **extra.pop("attrs", {})}, "rect": [left, top, width, height], **extra}


def checks(report, name):
    return [f for f in report["findings"] if f["check"] == name]


class MockupMapTests(unittest.TestCase):
    def setUp(self):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.path = pathlib.Path(directory.name) / "mockup.html"
        self.path.write_text(MOCKUP)

    def test_map_lists_regions_registries_and_long_lines(self):
        result = run_map(self.path)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertRegex(result.stdout, r"2-5\s+app layer")
        self.assertRegex(result.stdout, r"6-19\s+pages")
        self.assertRegex(result.stdout, r"8  account")
        self.assertRegex(result.stdout, r"9  page-close\n\s+14  st-open\n\s+15  stClose\n\n")
        self.assertRegex(result.stdout, r"12  2,\d{3} characters")
        self.assertNotIn("xxxx", result.stdout)
        self.assertNotIn("accountPage", result.stdout)

    def test_functions_flag_lists_named_and_arrow_functions(self):
        result = run_map(self.path, "--functions")
        self.assertRegex(result.stdout, r"10  accountPage")
        self.assertRegex(result.stdout, r"11  rowOf")

    def test_find_names_each_kind_and_elides_long_lines(self):
        result = run_map(self.path, "--find", "page-close")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertRegex(result.stdout, r"9  action")
        self.assertRegex(result.stdout, r"10  data-action")
        self.assertRegex(run_map(self.path, "--find", "st-open").stdout, r"14  action")
        self.assertNotRegex(run_map(self.path, "--find", "nested").stdout, r"action")
        kinds = [line.split()[1] for line in run_map(self.path, "--find", "accountPage").stdout.splitlines()]
        self.assertEqual(kinds, ["use", "function"])
        long_hit = run_map(self.path, "--find", "xxxx")
        self.assertIn("long line", long_hit.stdout)
        self.assertNotIn("xxxx", long_hit.stdout)

    def test_find_without_match_and_bad_input_fail(self):
        self.assertEqual(run_map(self.path, "--find", "missing-name").returncode, 1)
        self.assertEqual(run_map(self.path.with_name("absent.html")).returncode, 2)

    def test_map_reads_every_current_mockup(self):
        for path in sorted((ROOT / "docs/design/mockups").glob("*.html")):
            with self.subTest(path=path.name):
                result = run_map(path)
                self.assertEqual(result.returncode, 0, result.stderr)
                self.assertIn("== Regions", result.stdout)


class RenderAuditTests(unittest.TestCase):
    def test_small_target_is_reported_and_44_pt_target_is_not(self):
        report = run_audit(app(button(10, 10, 30, 30, "Small"), button(10, 100, 44, 44, "Large")))
        small = checks(report, "small-target")
        self.assertEqual(len(small), 1)
        self.assertIn('"Small"', small[0]["element"])
        self.assertEqual((small[0]["width"], small[0]["height"]), (30, 30))
        self.assertEqual(report["targets"], 2)

    def test_review_scale_is_removed_from_sizes(self):
        report = run_audit(app(button(10, 10, 22, 22), scale=0.5))
        self.assertEqual(report["scale"], 0.5)
        self.assertEqual(checks(report, "small-target"), [])

    def test_pseudo_element_offsets_enlarge_the_hit_region(self):
        glyph = button(10, 10, 32, 32, style={"position": "relative"},
                       pseudo={"::after": {"content": '""', "position": "absolute", "pointerEvents": "auto",
                                           "top": "-6px", "right": "-6px", "bottom": "-6px", "left": "-6px"}})
        self.assertEqual(checks(run_audit(app(glyph)), "small-target"), [])
        plain = button(10, 10, 32, 32)
        self.assertEqual(len(checks(run_audit(app(plain)), "small-target")), 1)
        flat = dict(glyph, pseudo={"::after": dict(glyph["pseudo"]["::after"], pointerEvents="none")})
        self.assertEqual(len(checks(run_audit(app(flat)), "small-target")), 1)

    def test_pseudo_box_of_a_static_control_is_placed_against_the_positioned_ancestor(self):
        pseudo = {"::after": {"content": '""', "position": "absolute", "pointerEvents": "auto",
                              "top": "0px", "right": "0px", "bottom": "0px", "left": "0px"}}
        tile = {"attrs": {"class": "tile"}, "rect": [0, 10, 400, 64], "style": {"position": "relative"},
                "children": [button(10, 20, 166, 32, "Top spending", pseudo=pseudo)]}
        self.assertEqual(checks(run_audit(app(tile)), "small-target"), [])
        bare = dict(tile, style={"position": "relative"}, children=[button(10, 20, 166, 32, "Top spending")])
        small = checks(run_audit(app(bare)), "small-target")
        self.assertEqual([(f["width"], f["height"]) for f in small], [(166, 32)])

    def test_pseudo_box_starts_inside_the_border_of_its_containing_block(self):
        pseudo = {"::after": {"content": '""', "position": "absolute", "pointerEvents": "auto",
                              "top": "0px", "right": "0px", "bottom": "0px", "left": "0px"}}
        border = {"position": "relative", "borderLeftWidth": "2px", "borderRightWidth": "2px",
                  "borderTopWidth": "2px", "borderBottomWidth": "2px"}
        tile = {"rect": [0, 0, 104, 104], "style": border, "children": [button(10, 10, 20, 20, "Glyph", pseudo=pseudo)]}
        report = run_audit(app(tile, button(100, 0, 44, 44, "Next")))
        self.assertEqual(checks(report, "small-target"), [])
        self.assertEqual([(f["width"], f["height"]) for f in checks(report, "overlap")], [(2, 42)])

    def test_pseudo_box_follows_its_translate_transform(self):
        pseudo = {"::after": {"content": '""', "position": "absolute", "pointerEvents": "auto",
                              "top": "10px", "right": "-34px", "bottom": "-34px", "left": "10px",
                              "transform": "matrix(1, 0, 0, 1, -22, -22)"}}
        glyph = button(100, 100, 20, 20, "Glyph", style={"position": "relative"}, pseudo=pseudo)
        report = run_audit(app(glyph, button(60, 90, 44, 44, "Neighbor")))
        self.assertEqual(checks(report, "small-target"), [])
        self.assertEqual([(f["width"], f["height"]) for f in checks(report, "overlap")], [(16, 42)])

    def test_nested_action_uses_the_outer_target(self):
        inner = {"tag": "span", "attrs": {"data-action": "edit"}, "rect": [12, 12, 10, 10]}
        report = run_audit(app(button(10, 10, 44, 44, children=[inner])))
        self.assertEqual(report["targets"], 1)
        self.assertEqual(report["findings"], [])

    def test_overlapping_targets_are_reported(self):
        report = run_audit(app(button(10, 10, 44, 44, "One"), button(40, 10, 44, 44, "Two")))
        overlap = checks(report, "overlap")
        self.assertEqual(len(overlap), 1)
        self.assertEqual(overlap[0]["width"], 14)

    def test_content_that_scrolls_under_floating_chrome_is_no_overlap(self):
        bar = {"attrs": {"class": "tabbar"}, "rect": [21, 790, 360, 62], "style": {"position": "absolute"},
               "children": [button(30, 795, 80, 54, "Overview")]}
        dock = {"attrs": {"class": "dock"}, "rect": [0, 800, 402, 74], "style": {"position": "fixed"},
                "children": [button(20, 810, 360, 54, "Continue")]}
        for overflow in ("auto", "scroll"):
            scroller = {"attrs": {"class": "scroll"}, "rect": [0, 0, 402, 874], "style": {"position": "absolute", "overflowY": overflow},
                        "children": [button(20, 780, 360, 44, "Row")]}
            with self.subTest(overflow=overflow):
                self.assertEqual(checks(run_audit(app(scroller, bar)), "overlap"), [])
                self.assertEqual(checks(run_audit(app(bar, scroller)), "overlap"), [])
                self.assertEqual(checks(run_audit(app(scroller, dock)), "overlap"), [])
        docked = {"attrs": {"class": "dock"}, "rect": [0, 800, 402, 74], "children": [button(20, 810, 360, 54, "Continue")]}
        self.assertEqual(checks(run_audit(app(scroller, docked)), "overlap"), [])
        other = {"attrs": {"class": "other"}, "rect": [0, 790, 402, 84], "style": {"overflowY": "auto"},
                 "children": [button(30, 795, 80, 54, "Other")]}
        self.assertEqual(len(checks(run_audit(app(scroller, other)), "overlap")), 1)

    def test_content_that_scrolls_under_a_sticky_header_is_no_overlap(self):
        for position in ("sticky", "fixed"):
            with self.subTest(position=position):
                header = {"attrs": {"class": "head"}, "rect": [0, 100, 402, 44], "style": {"position": position},
                          "children": [button(20, 100, 120, 44, "Accounts")]}
                scroller = {"attrs": {"class": "scroll"}, "rect": [0, 0, 402, 874], "style": {"position": "absolute", "overflowY": "auto"},
                            "children": [header, button(20, 120, 360, 44, "Row")]}
                self.assertEqual(checks(run_audit(app(scroller)), "overlap"), [])
        badge = {"attrs": {"class": "badge"}, "rect": [0, 100, 402, 44], "style": {"position": "absolute"},
                 "children": [button(20, 100, 120, 44, "Badge")]}
        scroller["children"][0] = badge
        self.assertEqual(len(checks(run_audit(app(scroller)), "overlap")), 1)

    def test_targets_in_one_chrome_in_one_scroller_or_in_two_scrollers_still_overlap(self):
        bar = {"attrs": {"class": "toolbar"}, "rect": [0, 60, 402, 54], "style": {"position": "absolute"},
               "children": [button(10, 60, 60, 44, "Back"), button(50, 60, 60, 44, "Add")]}
        self.assertEqual(len(checks(run_audit(app(bar)), "overlap")), 1)
        for position in ("absolute", "fixed"):
            scroller = {"rect": [0, 0, 402, 874], "style": {"position": position, "overflowY": "auto"},
                        "children": [button(20, 120, 360, 44, "One"), button(20, 140, 360, 44, "Two")]}
            with self.subTest(position=position):
                self.assertEqual(len(checks(run_audit(app(scroller)), "overlap")), 1)

    def test_hidden_and_off_frame_targets_are_ignored(self):
        report = run_audit(app(
            button(10, 10, 20, 20, attrs={"aria-hidden": "true"}),
            button(10, 60, 20, 20, style={"visibility": "hidden"}),
            button(10, 2000, 20, 20),
            {"tag": "button", "attrs": {}},
        ))
        self.assertEqual(report["targets"], 0)

    def test_overflow_clipping_and_truncation_are_reported(self):
        clipped = {"attrs": {"class": "cell"}, "rect": [0, 100, 200, 20], "scroll": [260, 200, 20, 20],
                   "style": {"overflowX": "hidden"}, "text": "Long label"}
        truncated = {"attrs": {"class": "title"}, "rect": [0, 140, 200, 20], "scroll": [260, 200, 20, 20],
                     "style": {"overflowX": "hidden", "textOverflow": "ellipsis"}}
        scroller = {"attrs": {"class": "scroller"}, "rect": [0, 180, 200, 20], "scroll": [900, 200, 20, 20],
                    "style": {"overflowX": "auto"}}
        report = run_audit(app(clipped, truncated, scroller, scroll=[430, 402, 874, 874]))
        self.assertEqual(len(checks(report, "page-overflow")), 1)
        self.assertEqual([f["axis"] for f in checks(report, "clipped")], ["horizontal"])
        self.assertEqual(len(checks(report, "truncated")), 1)
        self.assertEqual([(f["width"], f["frame"]) for f in checks(report, "h-scroll")], [(900, 200)])

    def test_page_overflow_uses_layout_sizes_at_a_review_scale(self):
        report = run_audit(app(scale=0.5, scroll=[430, 402, 874, 874]))
        overflow = checks(report, "page-overflow")
        self.assertEqual([(f["width"], f["frame"]) for f in overflow], [(430, 402)])

    def test_controls_in_a_scrim_are_measured(self):
        close = button(20, 20, 24, 24, "Close")
        backdrop = {"attrs": {"class": "preview-backdrop", "data-action": "preview-close"},
                    "rect": [0, 0, 402, 874], "children": [{"attrs": {"class": "preview-sheet"}, "rect": [0, 400, 402, 474],
                                                             "children": [close]}]}
        report = run_audit(app(backdrop))
        self.assertEqual((report["targets"], report["scrims"]), (1, 1))
        self.assertIn('"Close"', checks(report, "small-target")[0]["element"])

    def sheet(self, *children, rect=(0, 400, 402, 474), modal=True):
        attrs = {"class": "preview-sheet", "role": "dialog"}
        if modal:
            attrs["aria-modal"] = "true"
        dialog = {"attrs": attrs, "rect": list(rect), "children": list(children)}
        return {"attrs": {"class": "preview-backdrop", "data-action": "close"}, "rect": [0, 0, 402, 874], "children": [dialog]}

    def test_targets_behind_an_open_sheet_are_not_visible(self):
        behind = button(20, 420, 120, 44, "Row")
        close = button(300, 410, 44, 44, "Close")
        report = run_audit(app(behind, self.sheet(close)))
        self.assertEqual((report["targets"], report["scrims"]), (1, 1))
        self.assertEqual(checks(report, "overlap"), [])
        closed = run_audit(app(behind, close))
        self.assertEqual(closed["targets"], 2)
        plain = run_audit(app(behind, self.sheet(close, modal=False)))
        self.assertEqual(plain["targets"], 2)

    def test_an_open_dialog_element_also_covers_the_page(self):
        dialog = {"tag": "dialog", "attrs": {"open": ""}, "rect": [20, 300, 360, 200], "children": [button(30, 310, 44, 44, "OK")]}
        report = run_audit(app(button(20, 320, 120, 44, "Row"), dialog))
        self.assertEqual(report["targets"], 1)

    def test_a_sheet_outside_the_frame_does_not_cover_the_page(self):
        sliding = self.sheet(button(300, 1300, 44, 44, "Close"), rect=(0, 1290, 402, 474))
        report = run_audit(app(button(20, 420, 120, 44, "Row"), sliding))
        self.assertEqual(report["targets"], 1)

    def test_the_topmost_sheet_covers_the_sheet_below(self):
        lower = self.sheet(button(20, 420, 120, 44, "Lower"))
        upper = self.sheet(button(20, 440, 30, 30, "Upper"))
        report = run_audit(app(lower, upper))
        self.assertEqual((report["targets"], report["scrims"]), (1, 1))
        self.assertEqual([f["element"] for f in checks(report, "small-target")], ['button "Upper"'])

    def test_animations_that_still_run_are_counted(self):
        report = run_audit(app(button(10, 10, 44, 44)), {"animations": [
            {"playState": "running"}, {"playState": "running", "iterations": 3}, {"playState": "finished"},
            {"playState": "running", "iterations": "Infinity"}, {"playState": "running", "outside": True}]})
        self.assertEqual(report["animating"], 2)
        self.assertEqual(run_audit(app(button(10, 10, 44, 44)))["animating"], 0)

    def test_a_dim_beside_a_menu_is_no_overlap(self):
        dim = {"attrs": {"class": "menu-dim", "data-action": "menu-close"}, "rect": [0, 0, 402, 874]}
        report = run_audit(app(dim, button(200, 100, 180, 44, "Hide amounts")))
        self.assertEqual(checks(report, "overlap"), [])
        self.assertEqual(report["scrims"], 1)

    def test_decorative_and_inert_content_is_still_checked_for_clipping(self):
        label = {"attrs": {"class": "cap", "aria-hidden": "true"}, "rect": [0, 100, 100, 20], "scroll": [150, 100, 20, 20],
                 "style": {"overflowX": "hidden", "pointerEvents": "none"}}
        self.assertEqual(len(checks(run_audit(app(label)), "clipped")), 1)

    def test_visually_hidden_text_is_not_clipped_text(self):
        hidden = {"attrs": {"class": "vh"}, "rect": [0, 100, 1, 1], "scroll": [150, 1, 20, 1],
                  "style": {"position": "absolute", "overflowX": "hidden", "overflowY": "hidden"}, "text": "Close"}
        self.assertEqual(checks(run_audit(app(hidden)), "clipped"), [])
        padded = dict(hidden, rect=[0, 100, 1, 13], scroll=[815, 1, 32, 13])
        self.assertEqual(checks(run_audit(app(padded)), "clipped"), [])
        emptied = dict(hidden, rect=[0, 100, 200, 20], scroll=[260, 200, 20, 20],
                       style=dict(hidden["style"], clip="rect(0px, 0px, 0px, 0px)"))
        self.assertEqual(checks(run_audit(app(emptied)), "clipped"), [])
        open_box = dict(hidden, style={"position": "absolute"})
        open_box["scroll"] = [150, 1, 20, 1]
        self.assertEqual(checks(run_audit(app(open_box)), "clipped"), [])
        big = dict(hidden, rect=[0, 100, 200, 20], scroll=[260, 200, 20, 20])
        self.assertEqual(len(checks(run_audit(app(big)), "clipped")), 1)

    def test_minimum_and_root_are_options(self):
        report = run_audit(app(button(10, 10, 30, 30)), {"minimum": 28})
        self.assertEqual(checks(report, "small-target"), [])


def text(left, top, width, height, value, **extra):
    return {"tag": "span", "rect": [left, top, width, height], "text": value, **extra}


class RenderAuditTextTests(unittest.TestCase):
    def test_text_under_11_pt_is_reported(self):
        report = run_audit(app(text(0, 0, 100, 12, "Mon", style={"fontSize": "10px"}),
                               text(0, 20, 100, 14, "Tue", style={"fontSize": "11px"}),
                               {"rect": [0, 40, 100, 12], "style": {"fontSize": "9px"}}))
        small = checks(report, "small-text")
        self.assertEqual([(f["element"], f["size"]) for f in small], [('span "Mon"', 10)])

    def test_overlapping_text_in_one_container_is_reported(self):
        report = run_audit(app(text(0, 0, 100, 20, "Rent"), text(80, 5, 100, 20, "1 200,00"), text(0, 40, 100, 20, "Food")))
        overlap = checks(report, "text-overlap")
        self.assertEqual(len(overlap), 1)
        self.assertIn('"Rent"', overlap[0]["element"])
        self.assertIn('"1 200,00"', overlap[0]["other"])

    def test_adjacent_lines_whose_boxes_touch_are_no_overlap(self):
        report = run_audit(app(text(176, 415, 126, 34, "€3,410.00"), text(200, 447, 126, 34, "€1,378.22")))
        self.assertEqual(checks(report, "text-overlap"), [])

    def test_text_in_measured_chrome_is_not_small_text(self):
        bar = {"attrs": {"class": "tabbar"}, "rect": [0, 800, 402, 74], "style": {"position": "absolute"},
               "children": [text(20, 820, 60, 12, "Overview", style={"fontSize": "10px"})]}
        toolbar = {"attrs": {"class": "toolbar"}, "rect": [0, 60, 402, 44], "style": {"position": "absolute"},
                   "children": [text(20, 70, 60, 12, "Edit", style={"fontSize": "10px"})]}
        self.assertEqual(checks(run_audit(app(bar)), "small-text"), [])
        self.assertEqual(len(checks(run_audit(app(bar, toolbar)), "small-text")), 1)
        self.assertEqual(checks(run_audit(app(bar, toolbar), {"chrome": ".toolbar"}), "small-text"), [])

    def test_text_inside_text_is_no_overlap(self):
        sentence = text(0, 0, 300, 20, "You spent", tag="p", children=[text(80, 0, 40, 20, "12,40")])
        self.assertEqual(checks(run_audit(app(sentence)), "text-overlap"), [])

    def test_text_in_floating_chrome_is_not_compared_with_content(self):
        bar = {"attrs": {"class": "tabbar"}, "rect": [0, 800, 402, 74], "style": {"position": "absolute"},
               "children": [text(20, 820, 60, 14, "Overview")]}
        report = run_audit(app(text(20, 815, 200, 20, "Groceries"), bar))
        self.assertEqual(checks(report, "text-overlap"), [])

    def test_marketing_phrases_are_reported_as_whole_words(self):
        report = run_audit(app(text(0, 0, 300, 20, "Effortless budgeting for you"),
                               text(0, 40, 300, 20, "Streamlined budgets"),
                               text(0, 80, 300, 20, "Power of attorney"),
                               text(0, 200, 300, 20, "Supercharger, Oslo"),
                               text(0, 240, 300, 20, "Elevate your plan"),
                               text(0, 280, 300, 20, "Elevated risk"),
                               text(0, 120, 300, 20, "You\u2019ve got this"),
                               text(0, 160, 300, 20, "Oops, that failed")))
        self.assertEqual([f["phrase"] for f in checks(report, "slop-phrase")],
                         ["effortless", "streamlined", "elevate your", "you\u2019ve got this", "oops"])

    def test_russian_phrases_are_reported_as_whole_words(self):
        report = run_audit(app(text(0, 0, 300, 20, "\u0411\u0435\u0441\u0448\u043e\u0432\u043d\u044b\u0439 \u0438\u043c\u043f\u043e\u0440\u0442"),
                               text(0, 40, 300, 20, "\u0423\u043f\u0441\u0430\u043b\u0430"),
                               text(0, 80, 300, 20, "Search anything\u2026"),
                               text(0, 120, 300, 20, "\u0421 \u0431\u0435\u0441\u0448\u043e\u0432\u043d\u043e\u0439 \u0441\u0438\u043d\u0445\u0440\u043e\u043d\u0438\u0437\u0430\u0446\u0438\u0435\u0439"),
                               text(0, 160, 300, 20, "\u0411\u0435\u0441\u0448\u043e\u0432\u043a\u0430")))
        self.assertEqual([f["phrase"] for f in checks(report, "slop-phrase")],
                         ["\u0431\u0435\u0441\u0448\u043e\u0432\u043d\u044b\u0439", "search anything", "\u0431\u0435\u0441\u0448\u043e\u0432\u043d\u043e\u0439"])

    def test_the_phrase_list_is_the_list_of_the_screen_text_lint(self):
        source = (SCRIPTS / "render-audit.js").read_text()
        start = source.index("const SLOP = [") + len("const SLOP = ")
        audit_list = ast.literal_eval(source[start:source.index("];", start) + 1])
        lint_list = json.loads((ROOT / "tools/screen-text-rules.json").read_text())["slop"]
        self.assertEqual(audit_list, lint_list)

    def test_the_default_spacing_steps_are_the_steps_of_the_visual_tell_gate(self):
        source = (SCRIPTS / "render-audit.js").read_text()
        start = source.index("options.steps || [") + len("options.steps || ")
        audit_steps = ast.literal_eval(source[start:source.index("]", start) + 1])
        gate_steps = json.loads((ROOT / "tools/visual-tell-allow.json").read_text())["config"]["spacing_steps"]
        self.assertEqual(audit_steps, gate_steps)

    def test_russian_exclamation_mark_is_reported(self):
        report = run_audit(app(text(0, 0, 300, 20, "\u0413\u043e\u0442\u043e\u0432\u043e!")))
        self.assertEqual(len(checks(report, "exclamation")), 1)

    def test_text_is_measured_by_its_lines_not_its_block(self):
        header = {"attrs": {"class": "head"}, "rect": [0, 0, 402, 30], "style": {"position": "relative"}, "children": [
            text(0, 0, 402, 30, "Upcoming", tag="h2", textRects=[[0, 0, 120, 30]]),
            text(340, 5, 50, 20, "See all", style={"position": "absolute"})]}
        self.assertEqual(checks(run_audit(app(header)), "text-overlap"), [])

    def test_a_wrapped_span_is_compared_line_by_line(self):
        wrapped = text(0, 0, 300, 42, "You earned a lot", textRects=[[0, 0, 300, 20], [0, 22, 80, 20]])
        clear = run_audit(app(wrapped, text(100, 24, 100, 20, "Clear")))
        self.assertEqual(checks(clear, "text-overlap"), [])
        hit = run_audit(app(wrapped, text(60, 24, 100, 20, "Hit")))
        self.assertEqual(len(checks(hit, "text-overlap")), 1)

    def test_text_in_a_scroller_is_not_compared_with_text_outside(self):
        scroller = {"rect": [0, 0, 402, 400], "style": {"overflowY": "auto"}, "children": [text(0, 0, 100, 20, "Inside")]}
        self.assertEqual(checks(run_audit(app(scroller, text(10, 5, 100, 20, "Outside"))), "text-overlap"), [])

    def test_emoji_and_exclamation_marks_are_reported(self):
        report = run_audit(app(text(0, 0, 300, 20, "Coffee \U0001F525"), text(0, 40, 300, 20, "Brand™ ↗"),
                               text(0, 80, 300, 20, "Saved!"), text(0, 120, 300, 20, "Saved.")))
        self.assertEqual([f["element"] for f in checks(report, "emoji")], ['span "Coffee \U0001F525"'])
        self.assertEqual([f["element"] for f in checks(report, "exclamation")], ['span "Saved!"'])

    def test_english_em_dash_is_reported_and_russian_dash_is_not(self):
        report = run_audit(app(text(0, 0, 300, 20, "Rent — due today"), text(0, 40, 300, 20, "24 Sep–7 Oct"),
                               text(0, 80, 300, 20, "Аренда — сегодня")))
        self.assertEqual([f["element"] for f in checks(report, "em-dash")], ['span "Rent — due today"'])

    def test_em_dash_guard_works_per_element(self):
        report = run_audit(app(text(0, 0, 300, 20, "—"), text(0, 40, 300, 20, "Paid Иван — rent")))
        self.assertEqual([f["element"] for f in checks(report, "em-dash")], ['span "—"'])

    def test_visually_hidden_text_is_not_compared_or_measured_but_its_copy_is_read(self):
        hide = {"position": "absolute", "overflowX": "hidden", "overflowY": "hidden"}
        label = text(0, 100, 1, 1, "Great job!", textRects=[[0, 100, 60, 20]], style=dict(hide, fontSize="10px"))
        report = run_audit(app(label, text(10, 105, 100, 20, "Groceries")))
        self.assertEqual(checks(report, "text-overlap"), [])
        self.assertEqual(checks(report, "small-text"), [])
        self.assertEqual(len(checks(report, "exclamation")), 1)
        self.assertEqual(len(checks(report, "slop-phrase")), 1)

    def test_text_inside_a_visually_hidden_box_is_hidden_too(self):
        hide = {"position": "absolute", "overflowX": "hidden", "overflowY": "hidden"}
        child = text(0, 100, 60, 20, "Close sheet", style={"fontSize": "10px"})
        box = {"attrs": {"class": "sr"}, "rect": [0, 100, 1, 1], "style": hide, "children": [child]}
        report = run_audit(app(box, text(10, 105, 100, 20, "Groceries")))
        self.assertEqual(checks(report, "text-overlap"), [])
        self.assertEqual(checks(report, "small-text"), [])

    def test_svg_text_is_measured_in_rendered_points(self):
        label = text(0, 0, 40, 12, "Mon", tag="text", style={"fontSize": "12px"}, svg={"scale": 0.875})
        small = checks(run_audit(app(label)), "small-text")
        self.assertEqual([(f["element"], f["size"]) for f in small], [('text "Mon"', 10.5)])
        at_review_scale = text(0, 0, 40, 12, "Mon", tag="text", style={"fontSize": "12px"}, svg={"scale": 0.4375})
        self.assertEqual(checks(run_audit(app(at_review_scale, scale=0.5)), "small-text"), small)
        plain = text(0, 0, 40, 12, "Mon", tag="text", style={"fontSize": "12px"}, svg={"scale": 1})
        self.assertEqual(checks(run_audit(app(plain)), "small-text"), [])
        html = text(0, 0, 40, 12, "Mon", style={"fontSize": "12px"})
        self.assertEqual(checks(run_audit(app(html)), "small-text"), [])

    def test_a_word_broken_across_lines_is_reported(self):
        broken = text(0, 0, 60, 42, "10 categories", textRects=[[0, 0, 60, 20], [0, 22, 30, 20]],
                      wordRects={"categories": [[20, 0, 40, 20], [0, 22, 30, 20]]})
        report = run_audit(app(broken))
        self.assertEqual([(f["check"], f["word"]) for f in report["findings"]], [("word-break", "categories")])
        wrapped = text(0, 100, 300, 42, "You earned a lot", textRects=[[0, 100, 300, 20], [0, 122, 80, 20]])
        self.assertEqual(checks(run_audit(app(wrapped)), "word-break"), [])
        single = text(0, 200, 60, 20, "10 categories", wordRects={"categories": [[20, 200, 40, 20], [0, 222, 30, 20]]})
        self.assertEqual(checks(run_audit(app(single)), "word-break"), [])

    def test_a_number_broken_across_lines_is_reported_and_visually_hidden_text_is_not(self):
        number = text(0, 0, 60, 42, "Total 3 410,00", textRects=[[0, 0, 60, 20], [0, 22, 30, 20]],
                      wordRects={"410": [[30, 0, 30, 20], [0, 22, 10, 20]]})
        self.assertEqual([f["word"] for f in checks(run_audit(app(number)), "word-break")], ["410"])
        hide = {"position": "absolute", "overflowX": "hidden", "overflowY": "hidden"}
        hidden = text(0, 0, 1, 1, "categories", textRects=[[0, 0, 40, 20], [0, 22, 30, 20]],
                      wordRects={"categories": [[0, 0, 40, 20], [0, 22, 30, 20]]}, style=hide)
        self.assertEqual(checks(run_audit(app(hidden)), "word-break"), [])

    def test_the_literal_text_undefined_or_nan_is_reported(self):
        report = run_audit(app(text(0, 0, 300, 20, "Settles the planned payment: due 0 undefined."),
                               text(0, 40, 300, 20, "NaN%"), text(0, 80, 300, 20, "Banana and Nanny"),
                               text(0, 120, 300, 20, "Undefined behavior"), text(0, 160, 300, 20, "€12.00"),
                               text(0, 200, 300, 20, "XNaN and undefinedly")))
        self.assertEqual([(f["check"], f["value"]) for f in report["findings"]],
                         [("bad-value", "undefined"), ("bad-value", "NaN")])
        hide = {"position": "absolute", "overflowX": "hidden", "overflowY": "hidden"}
        spoken = run_audit(app(text(0, 0, 1, 1, "Balance NaN", style=hide)))
        self.assertEqual([f["value"] for f in checks(spoken, "bad-value")], ["NaN"])

    def test_a_tiny_box_that_does_not_clip_shows_its_text(self):
        label = text(0, 100, 1, 1, "Overflowing", textRects=[[0, 100, 60, 20]], style={"position": "absolute", "fontSize": "10px"})
        report = run_audit(app(label, text(10, 105, 100, 20, "Groceries")))
        self.assertEqual(len(checks(report, "text-overlap")), 1)
        self.assertEqual(len(checks(report, "small-text")), 1)

    def test_hidden_text_is_not_read(self):
        report = run_audit(app(text(0, 0, 300, 20, "Seamless!", style={"visibility": "hidden"})))
        self.assertEqual(report["findings"], [])



def box(left, top, width, height, cls="", **extra):
    style = extra.pop("style", {})
    return {"attrs": {"class": cls} if cls else {}, "rect": [left, top, width, height], "style": style, **extra}


def card(left, top, width, height, cls="card", radius=22, **extra):
    style = {"backgroundColor": "rgb(255, 255, 255)", "borderTopLeftRadius": f"{radius}px", **extra.pop("style", {})}
    return box(left, top, width, height, cls, style=style, **extra)


def advisory(report, name):
    return [f for f in report["advisory"] if f["check"] == name]


class RenderAuditAdvisoryTests(unittest.TestCase):
    def test_an_off_scale_gap_is_reported_once_and_steps_nudges_and_reasons_are_not(self):
        stack = box(0, 0, 402, 400, "stack", children=[box(0, 0, 402, 40), box(0, 50, 402, 40), box(0, 100, 402, 40),
                                                        box(0, 152, 402, 40), box(0, 193, 402, 40)])
        self.assertEqual([f["gap"] for f in advisory(run_audit(app(stack)), "off-scale-gap")], [10])
        clean = box(0, 0, 402, 400, "stack", children=[box(0, 0, 402, 40), box(0, 48, 402, 40), box(0, 90, 402, 40),
                                                        box(0, 130, 402, 40, attrs={"data-gap-reason": "native row"}), box(0, 230, 402, 40)])
        self.assertEqual(advisory(run_audit(app(clean)), "off-scale-gap"), [])
        row = box(0, 0, 402, 44, "row", children=[box(0, 0, 100, 44, children=[box(0, 0, 32, 32)]),
                                                   box(106, 0, 100, 44, children=[box(106, 0, 60, 20)])])
        self.assertEqual([f["gap"] for f in advisory(run_audit(app(row)), "off-scale-gap")], [6])
        words = box(0, 100, 402, 44, "hero", children=[box(0, 100, 20, 44), box(23, 100, 100, 44)])
        control = button(0, 200, 120, 44, "Add", attrs={"class": "add"}, children=[box(0, 200, 20, 20), box(0, 225, 60, 19)])
        self.assertEqual(advisory(run_audit(app(words, control)), "off-scale-gap"), [])
        unnamed = {"rect": [0, 0, 402, 100], "children": [box(0, 0, 402, 40), box(0, 50, 402, 40)]}
        self.assertEqual(advisory(run_audit(app(unnamed)), "off-scale-gap"), [])

    def test_inline_boxes_and_svg_marks_are_not_measured(self):
        words = box(0, 0, 300, 20, "line", children=[box(0, 0, 40, 20, style={"display": "inline"}), box(45, 0, 40, 20, style={"display": "inline"})])
        chart = box(0, 44, 300, 100, "plot", tag="svg", children=[box(0, 44, 300, 100, "bars", tag="g", children=[box(0, 44, 9, 100), box(16, 44, 9, 100)])])
        self.assertEqual(advisory(run_audit(app(words, chart)), "off-scale-gap"), [])

    def test_a_heading_closer_to_the_group_above_is_reported(self):
        tight = box(0, 0, 402, 300, "page", children=[box(0, 0, 402, 40), box(0, 48, 402, 24, tag="h2"), box(0, 96, 402, 40)])
        self.assertEqual([(f["above"], f["below"]) for f in advisory(run_audit(app(tight)), "group-gap-inversion")], [(8, 24)])
        grouped = box(0, 0, 402, 300, "page", children=[box(0, 0, 402, 40), box(0, 72, 402, 24, tag="h2"), box(0, 104, 402, 40)])
        self.assertEqual(advisory(run_audit(app(grouped)), "group-gap-inversion"), [])

    def test_a_nested_corner_that_is_not_outer_minus_inset_is_reported(self):
        inner = card(8, 8, 386, 100, "inner", radius=22)
        outer = card(0, 0, 402, 300, "outer", radius=26, children=[inner])
        self.assertEqual([(f["inset"], f["radius"], f["expected"]) for f in advisory(run_audit(app(outer)), "non-concentric")], [(8, 22, 18)])
        good = card(0, 0, 402, 300, "outer", radius=26, children=[card(8, 8, 386, 100, "inner", radius=18)])
        floor = card(0, 400, 402, 100, "outer", radius=10, children=[card(8, 408, 386, 50, "inner", radius=4)])
        capsule = card(0, 600, 200, 44, "pill", radius=22, children=[card(4, 604, 100, 36, "pill-in", radius=18)])
        control = card(0, 700, 402, 100, "outer", radius=26, children=[button(8, 708, 100, 44, style={"borderTopLeftRadius": "22px"})])
        self.assertEqual(advisory(run_audit(app(good, floor, capsule, control)), "non-concentric"), [])

    def test_a_card_inside_a_card_is_reported_and_a_chip_inside_a_card_is_not(self):
        nested = card(0, 0, 402, 300, "outer", children=[card(16, 16, 370, 120, "inner", radius=14)])
        self.assertEqual([f["parent"] for f in advisory(run_audit(app(nested)), "card-in-card")], ['div.outer'])
        chip = card(0, 0, 402, 300, "outer", children=[card(16, 16, 80, 28, "chip", radius=14)])
        flat = box(0, 400, 402, 300, "section", children=[card(16, 416, 370, 120, "inner", radius=14)])
        self.assertEqual(advisory(run_audit(app(chip, flat)), "card-in-card"), [])

    def test_a_second_hero_figure_in_the_frame_is_reported(self):
        hero = {"fontFamily": '"Geist", -apple-system', "fontSize": "48px"}
        one = run_audit(app(text(0, 0, 300, 50, "\u20ac3,410.00", style=hero), text(0, 60, 300, 30, "\u20ac1,378.22", style={"fontSize": "34px"})))
        self.assertEqual(advisory(one, "multiple-hero"), [])
        two = run_audit(app(text(0, 0, 300, 50, "\u20ac3,410.00", style=hero), text(0, 60, 300, 40, "\u20ac1,378.22", style=dict(hero, fontSize="34px"))))
        self.assertEqual([f["count"] for f in advisory(two, "multiple-hero")], [2])
        below = run_audit(app(text(0, 0, 300, 50, "\u20ac3,410.00", style=hero), text(0, 2000, 300, 40, "\u20ac1,378.22", style=hero)))
        self.assertEqual(advisory(below, "multiple-hero"), [])

    def rows(self, chips):
        return box(0, 0, 402, 400, "list", children=[
            box(0, i * 52, 402, 44, "row", children=[card(16, i * 52 + 6, 32, 32, "ic", radius=8, text=glyph,
                                                          style={"backgroundColor": color})])
            for i, (glyph, color) in enumerate(chips)])

    def test_the_same_chip_on_every_row_is_reported_and_category_chips_are_not(self):
        same = self.rows([("$", "rgb(61, 94, 122)")] * 4)
        self.assertEqual([f["rows"] for f in advisory(run_audit(app(same)), "repeated-row-chip")], [4])
        varied = self.rows([("$", "rgb(61, 94, 122)"), ("$", "rgb(200, 80, 60)"), ("$", "rgb(61, 94, 122)"), ("$", "rgb(61, 94, 122)")])
        three = self.rows([("$", "rgb(61, 94, 122)")] * 3)
        self.assertEqual(advisory(run_audit(app(varied, three)), "repeated-row-chip"), [])

    def test_three_equal_cards_with_the_same_fields_are_a_card_wall_and_decided_tiles_are_not(self):
        def wall(cls, widths=(120, 120, 120), fields=("k", "v")):
            return box(0, 0, 402, 200, cls, children=[
                card(i * 130, 0, w, 120, "stat", radius=16, children=[box(i * 130 + 8, 8, 60, 20, f) for f in fields])
                for i, w in enumerate(widths)])
        self.assertEqual([f["cards"] for f in advisory(run_audit(app(wall("grid"))), "card-wall")], [3])
        clean = [wall("tiles"), wall("grid", widths=(120, 200, 60))]
        mixed = wall("grid")
        mixed["children"][2]["children"].append(box(268, 40, 60, 20, "chart"))
        self.assertEqual(advisory(run_audit(app(*clean, mixed)), "card-wall"), [])

    def test_tint_outside_controls_above_the_budget_is_reported(self):
        tint = "rgb(61, 94, 122)"
        marks = [text(0, i * 30, 200, 20, f"Label {i}", style={"color": tint}) for i in range(3)]
        controls = [button(0, 200, 120, 44, "Save", style={"backgroundColor": tint}),
                    button(0, 260, 120, 44, children=[text(4, 264, 80, 20, "Edit", style={"color": tint})])]
        root = app(*marks, *controls)
        root["style"] = {"--tint": "#3D5E7A"}
        report = run_audit(root)
        self.assertEqual([(f["count"], f["budget"]) for f in advisory(report, "tint-spread")], [(3, 2)])
        self.assertEqual(advisory(run_audit(root, {"tintBudget": 3}), "tint-spread"), [])
        self.assertEqual(advisory(run_audit(root, {"tintAllowed": "span"}), "tint-spread"), [])
        root["children"] = [marks[0], *controls]
        self.assertEqual(advisory(run_audit(root), "tint-spread"), [])

    def test_advisory_tells_do_not_enter_the_findings(self):
        stack = box(0, 0, 402, 400, "stack", children=[box(0, 0, 402, 40), box(0, 50, 402, 40)])
        report = run_audit(app(stack))
        self.assertEqual(report["findings"], [])
        self.assertEqual(len(report["advisory"]), 1)

if __name__ == "__main__":
    unittest.main()
