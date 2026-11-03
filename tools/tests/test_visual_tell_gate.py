"""Visual-tell gate: each tell has a planted hit, a clean twin, and its exclusions (taste review, Measured tells)."""
import json
import re
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools"))
import visual_tell_gate as gate  # noqa: E402

CONFIG = json.loads((ROOT / "tools/visual-tell-allow.json").read_text())["config"]


def page(css="", script=""):
    return f"<html><head><style>\n{css}\n</style></head><body>\n<script>\n{script}\n</script></body></html>\n"


def tells(source, path="docs/design/mockups/x.html"):
    return [(f.tell, f.where) for f in gate.check_source(path, source, CONFIG)]


class TellTests(unittest.TestCase):
    def test_t1_gradient_in_css_script_and_svg_is_found_and_a_solid_fill_is_not(self):
        self.assertEqual(tells(page(".cv{background:linear-gradient(#fff,#000)}")), [("T1", ".cv")])
        self.assertEqual(tells(page(script="function paint() {\n  el.style.background = 'conic-gradient(red, blue)';\n}")),
                         [("T1", "paint")])
        self.assertEqual(tells(page(script="const art = '<svg><radialGradient id=\"g\"/></svg>';")), [("T1", "art")])
        self.assertEqual(tells(page(".cv{background:var(--sheet)} .st{background:repeating-linear-gradient(135deg,red 0 2px,blue 0 4px)}"))[0][0], "T1")
        self.assertEqual(tells(page(".cv{background:var(--sheet)}")), [])

    def test_t1_finding_names_the_mask_property_so_the_allow_entry_can_accept_it(self):
        finding = gate.check_source("x.html", page(".body{-webkit-mask-image:linear-gradient(#000,transparent)}"), CONFIG)[0]
        self.assertEqual((finding.tell, finding.prop), ("T1", "-webkit-mask-image"))

    def test_t2_glow_is_a_large_blur_or_a_chromatic_blur_and_a_keyline_is_not(self):
        css = (".a{box-shadow:0 12px 32px rgba(0,0,0,.28)}\n.b{box-shadow:0 0 6px #3D5E7A}\n"
               ".c{filter:drop-shadow(0 0 4px hsl(200 80% 50%))}\n.d{text-shadow:0 0 8px color-mix(in srgb,var(--tint) 40%,transparent)}\n"
               ":root{--accent:#00AEEF}\n.e{box-shadow:0 2px 4px var(--accent)}")
        self.assertEqual(tells(page(css)), [("T2", ".a"), ("T2", ".b"), ("T2", ".c"), ("T2", ".d"), ("T2", ".e")])
        clean = (".k{box-shadow:inset 0 0 0 2px var(--tint),0 3px 6px rgba(0,0,0,.28)}\n.s{box-shadow:0 0 0 .115em #FFF,0 .16em .32em rgba(0,0,0,.28)}\n"
                 ".n{box-shadow:none}\n.t{--stk-sh:0 3px 6px rgba(0,0,0,.28)}\n.u{box-shadow:var(--stk-sh)}")
        self.assertEqual(tells(page(clean)), [])

    def test_t2_reads_alpha_hex_named_and_chroma_colors_and_a_neutral_hsl_is_not_a_glow(self):
        css = (".a{box-shadow:0 0 8px #FF3B3080}\n.b{box-shadow:0 0 8px #f008}\n.c{box-shadow:0 0 8px orange}\n"
               ".d{box-shadow:0 0 8px oklch(70% .2 30)}\n.e{box-shadow:0 0 8px hsla(10, 90%, 50%, .5)}")
        self.assertEqual(tells(page(css)), [("T2", ".a"), ("T2", ".b"), ("T2", ".c"), ("T2", ".d"), ("T2", ".e")])
        clean = (".a{box-shadow:0 1px 4px hsl(0 0% 0% / .2)}\n.b{box-shadow:0 1px 4px #0000004D}\n.c{box-shadow:inset 0 1px 4px black}\n"
                 ".d{box-shadow:0 1px 4px oklch(20% 0 0 / .3)}\n.e{box-shadow:0 1px 4px gray}")
        self.assertEqual(tells(page(clean)), [])

    def test_a_shadow_token_resolves_before_the_blur_is_read(self):
        self.assertEqual(tells(page(":root{--sh:0 20px 40px #000}\n.a{box-shadow:var(--sh)}")), [("T2", ".a")])

    def test_t5_infinite_css_and_web_animations_are_found_and_finite_ones_are_not(self):
        source = page(".bar::after{animation:slide 1.1s ease-in-out infinite}\n.orb{animation-iteration-count:infinite}",
                      "function scanLoop() {\n  band.animate([], { duration: 1200, iterations: Infinity });\n}")
        self.assertEqual(tells(source), [("T5", "scanLoop"), ("T5", ".bar::after"), ("T5", ".orb")])
        self.assertEqual(tells(page(".bar{animation:slide 1.1s 3}", "const gap = Infinity;")), [])

    def test_t7_off_scale_spacing_is_found_and_steps_and_nudges_are_not(self):
        self.assertEqual(tells(page(".row{padding:10px 16px}\n.list{gap:6px}\n.cap{margin-top:-14px}")),
                         [("T7", ".row"), ("T7", ".list"), ("T7", ".cap")])
        self.assertEqual(tells(page(".row{padding:12px 16px 2px;margin:0 auto;gap:24px 8px;width:10px;inset:6px}")), [])

    def test_t18_a_zero_duration_for_every_element_is_found_and_a_scoped_one_is_not(self):
        css = "@media (prefers-reduced-motion:reduce){.app *,.app *::before{transition-duration:0s!important}}"
        self.assertEqual(tells(page(css)), [("T18", ".app *,.app *::before")])
        self.assertEqual(tells(page(".app *{animation-duration:0.01ms !important}")), [("T18", ".app *")])
        self.assertEqual(tells(page(".app .lens{transition-duration:0s}\n.app *{transition-duration:.1s}")), [])


class LayerTests(unittest.TestCase):
    def test_comments_and_the_review_layer_are_not_read(self):
        css = ("/* no linear-gradient() here */\n/* ===== review chrome (outside the app layer) ===== */\n"
               ".opt button{padding:5px 10px;box-shadow:0 20px 40px #E91E63;background:linear-gradient(red,blue)}\n"
               "/* ===== app layer ===== */\n.row{padding:12px}\n/* --- page chrome --- */\n.hub{gap:18px}")
        self.assertEqual(tells(page(css, "/* ===== review state ===== */\nfunction rv() { return 'linear-gradient(red, blue)'; }")), [])
        self.assertEqual(tells(page(css + "\n/* ===== sheets ===== */\n.sheet{gap:6px}")), [("T7", ".sheet")])

    def test_a_review_region_ends_with_its_style_sheet(self):
        source = ("<style>\n/* ===== review chrome ===== */\n.opt{background:linear-gradient(red,blue)}\n</style>\n"
                  "<script>\nfunction render() { return '<div class=\"app\" style=\"background:linear-gradient(red,blue)\">'; }\n</script>\n")
        self.assertEqual(tells(source), [("T1", "render")])

    def test_line_numbers_stay_after_blanking(self):
        finding = gate.check_source("x.html", page("/* a\ncomment */\n.cv{background:radial-gradient(red,blue)}"), CONFIG)[0]
        self.assertEqual(finding.line, 4)


class AllowTests(unittest.TestCase):
    def run_gate(self, source, entries, stale=True):
        with tempfile.TemporaryDirectory() as directory:
            folder = Path(directory).resolve()
            (folder / "page.html").write_text(source)
            allow = {"config": CONFIG, "allow": entries}
            with patch.object(gate, "ALLOW_PATH", folder / "allow.json"), patch.object(gate, "ROOT", folder):
                return [(f.tell, f.where, f.detail) for f in
                        gate.lint_paths([folder / "page.html"], root=folder, stale=stale, allow=allow)]

    def test_entries_accept_by_property_value_place_and_page(self):
        source = page(".body{mask-image:linear-gradient(#000,transparent)}\n.glass{box-shadow:0 4px 14px var(--glass-shadow)}\n"
                      ".menu{box-shadow:0 12px 32px rgba(0,0,0,.28)}")
        entries = [{"tell": "T1", "property": "mask-image", "kind": "accepted", "reason": "t"},
                   {"tell": "T2", "value": "var(--glass-shadow)", "kind": "accepted", "reason": "t"},
                   {"tell": "T2", "page": "page.html", "where": ".menu", "kind": "accepted", "reason": "t"}]
        self.assertEqual(self.run_gate(source, entries), [])
        self.assertEqual([f[1] for f in self.run_gate(source, entries[:2])], [".menu"])
        other_page = [dict(entries[2], page="other.html")]
        self.assertEqual(len(self.run_gate(source, entries[:2] + other_page, stale=False)), 1)

    def test_a_property_entry_matches_the_exact_property_only(self):
        source = page(".a{--mask-tint:linear-gradient(red,blue)}\n.b{background:linear-gradient(red,blue)}")
        entry = {"tell": "T1", "property": "mask-image", "kind": "accepted", "reason": "t"}
        self.assertEqual([f[1] for f in self.run_gate(source, [entry], stale=False)], [".a", ".b"])

    def test_the_mask_entries_accept_the_decided_mask_only(self):
        root_screens = "docs/design/mockups/root-screens.html"
        source = page(".st-setup .body{mask-image:linear-gradient(#000,transparent)}\n"
                      ".st-setup .body{--mask-tint:linear-gradient(var(--tint),transparent)}\n.row{mask-image:linear-gradient(#000,transparent)}")
        left = {root_screens: [("--mask-tint", ".st-setup .body"), ("mask-image", ".row")],
                "docs/design/index.html": [("mask-image", ".st-setup .body"), ("--mask-tint", ".st-setup .body"),
                                           ("mask-image", ".row")]}
        for path, expected in left.items():
            findings = gate.apply_allow(gate.check_source(path, source, CONFIG), gate.load_allow(), [path], stale=False)
            with self.subTest(path=path):
                self.assertEqual([(f.prop, f.where) for f in findings], expected)

    def test_a_count_accepts_that_many_findings_fails_above_and_asks_to_lower_below(self):
        source = page(".a{padding:6px}\n.b{gap:10px}")
        entry = {"tell": "T7", "page": "page.html", "kind": "debt", "reason": "t"}
        self.assertEqual(self.run_gate(source, [dict(entry, count=2)]), [])
        above = self.run_gate(source, [dict(entry, count=1)])
        self.assertEqual([f[1] for f in above], [".a", ".b", "page.html"])
        self.assertIn("allows 1", above[-1][2])
        below = self.run_gate(source, [dict(entry, count=3)])
        self.assertEqual(len(below), 1)
        self.assertIn("lower the count to 2", below[0][2])
        self.assertEqual(self.run_gate(source, [dict(entry, count=3)], stale=False), [])

    def test_an_entry_for_a_page_that_the_full_run_does_not_read_is_stale(self):
        entries = [{"tell": "T7", "page": "gone.html", "count": 5, "kind": "debt", "reason": "t"},
                   {"tell": "T2", "page": "gone.html", "where": ".x", "kind": "accepted", "reason": "t"}]
        found = self.run_gate(page(".row{padding:12px}"), entries)
        self.assertEqual([(f[0], f[1]) for f in found], [("T7", "gone.html"), ("T2", "gone.html")])
        self.assertTrue(all("stale-allow" in f[2] for f in found))
        self.assertEqual(self.run_gate(page(".row{padding:12px}"), entries, stale=False), [])

    def test_an_entry_that_matches_nothing_is_stale(self):
        found = self.run_gate(page(".row{padding:12px}"), [{"tell": "T5", "where": ".orb", "kind": "accepted", "reason": "t"}])
        self.assertEqual(len(found), 1)
        self.assertIn("stale-allow", found[0][2])


class RepositoryTests(unittest.TestCase):
    def test_the_spacing_steps_are_the_scale_of_design_section_9(self):
        spec = (ROOT / "docs/design/spec/09-visual-system.md").read_text()
        scale = re.search(r"spacing scale of ((?:\d+,?\s*(?:and\s+)?)+)", spec).group(1)
        self.assertEqual(CONFIG["spacing_steps"], [0] + [int(n) for n in re.findall(r"\d+", scale)])

    def test_repository_pages_pass(self):
        result = subprocess.run([sys.executable, str(ROOT / "tools/visual_tell_gate.py"), "--check"],
                                capture_output=True, text=True, cwd=ROOT, check=False)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)


if __name__ == "__main__":
    unittest.main()
