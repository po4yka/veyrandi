"""Check the mockup map and the render audit of the ios-html-mockup skill; this does not render a browser."""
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
        static = dict(glyph, style={"position": "static"})
        self.assertEqual(len(checks(run_audit(app(static)), "small-target")), 1)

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

    def test_a_dim_beside_a_menu_is_no_overlap(self):
        dim = {"attrs": {"class": "menu-dim", "data-action": "menu-close"}, "rect": [0, 0, 402, 874]}
        report = run_audit(app(dim, button(200, 100, 180, 44, "Hide amounts")))
        self.assertEqual(checks(report, "overlap"), [])
        self.assertEqual(report["scrims"], 1)

    def test_decorative_and_inert_content_is_still_checked_for_clipping(self):
        label = {"attrs": {"class": "cap", "aria-hidden": "true"}, "rect": [0, 100, 100, 20], "scroll": [150, 100, 20, 20],
                 "style": {"overflowX": "hidden", "pointerEvents": "none"}}
        self.assertEqual(len(checks(run_audit(app(label)), "clipped")), 1)

    def test_minimum_and_root_are_options(self):
        report = run_audit(app(button(10, 10, 30, 30)), {"minimum": 28})
        self.assertEqual(checks(report, "small-target"), [])


if __name__ == "__main__":
    unittest.main()
