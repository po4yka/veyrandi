"""The motion token tool writes and checks the page regions; the DTCG export equals both token sources."""
import json
import pathlib
import re
import subprocess
import sys
import tempfile
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools"))

import color_tokens
import design_tokens_export
import motion_tokens

PAGE = """<style>:root{
  /* motion-tokens:begin css only="dur-short ease ease-scan menu-from" */
  --mo-dur-short:.9s;
  /* motion-tokens:end css */
}</style>
"""


def run(tool, *args):
    return subprocess.run([sys.executable, str(ROOT / "tools" / tool), *map(str, args)], capture_output=True, text=True, check=False)


class MotionTokenTests(unittest.TestCase):
    def test_drift_is_reported_and_write_repairs_it(self):
        with tempfile.TemporaryDirectory() as directory:
            page = pathlib.Path(directory) / "page.html"
            page.write_text(PAGE)
            drift = run("motion_tokens.py", "--check", "--target", page)
            self.assertEqual(drift.returncode, 1)
            self.assertIn("--mo-dur-short is .9s, source says .2s", drift.stdout)
            self.assertIn("--mo-ease is missing", drift.stdout)
            self.assertEqual(run("motion_tokens.py", "--write", "--target", page).returncode, 0)
            self.assertEqual(run("motion_tokens.py", "--check", "--target", page).returncode, 0)
            text = page.read_text()
            self.assertIn("--mo-ease:cubic-bezier(.22,.61,.36,1);", text)
            self.assertIn("--mo-ease-scan:linear;", text)
            self.assertIn("--mo-menu-from:.92;", text)

    def test_page_without_markers_is_drift(self):
        with tempfile.TemporaryDirectory() as directory:
            page = pathlib.Path(directory) / "page.html"
            page.write_text("<style>:root{--mo-dur-short:.2s}</style>")
            self.assertEqual(run("motion_tokens.py", "--check", "--target", page).returncode, 1)

    def test_every_registered_page_matches_the_source(self):
        result = run("motion_tokens.py", "--check")
        self.assertEqual((result.returncode, result.stdout), (0, ""), result.stderr)

    def test_export_check_passes_on_the_repository(self):
        result = run("design_tokens_export.py", "--check")
        self.assertEqual((result.returncode, result.stdout), (0, ""), result.stderr)

    def test_export_drift_is_reported(self):
        with tempfile.TemporaryDirectory() as directory:
            output = pathlib.Path(directory) / "tokens.json"
            output.write_text("{}\n")
            self.assertEqual(run("design_tokens_export.py", "--check", "--output", output).returncode, 1)
            self.assertEqual(run("design_tokens_export.py", "--write", "--output", output).returncode, 0)
            self.assertEqual(run("design_tokens_export.py", "--check", "--output", output).returncode, 0)

    def test_export_motion_equals_the_source(self):
        export = json.loads(design_tokens_export.OUTPUT.read_text())
        source = json.loads(motion_tokens.SOURCE.read_text())
        self.assertEqual(export["motion"], source["motion"])
        for token in export["motion"].values():
            if token["$type"] == "duration":
                self.assertEqual(set(token["$value"]), {"value", "unit"})
            elif token["$type"] == "cubicBezier":
                self.assertEqual(len(token["$value"]), 4)
                self.assertTrue(0 <= token["$value"][0] <= 1 and 0 <= token["$value"][2] <= 1)
            else:
                self.assertEqual(token["$type"], "number")

    def test_export_colors_equal_the_color_source(self):
        export = json.loads(design_tokens_export.OUTPUT.read_text())
        colors = color_tokens.load(color_tokens.SOURCE)
        self.assertEqual(list(export["color"]), list(design_tokens_export.MODE_GROUPS.values()))
        for mode, group_name in design_tokens_export.MODE_GROUPS.items():
            group = export["color"][group_name]
            expected = {**color_tokens.mode_values(colors, mode)}
            for key, text in expected.items():
                self.assertEqual(group[key[2:]], design_tokens_export.token(text), key)
            self.assertEqual(set(group["palette"]), set(colors["palettes"]))
            for pal in colors["palettes"]:
                for key, text in color_tokens.palette_values(colors, pal, mode).items():
                    self.assertEqual(group["palette"][pal][key[2:]], design_tokens_export.token(text), (pal, key))
        # A raw source value survives: the light status color equals the stored hex.
        pos = export["color"]["light"]["pos"]["$value"]
        self.assertEqual(pos["hex"], colors["status"]["pos"]["light"].lower())
        self.assertTrue(all(re.fullmatch(r"#[0-9a-f]{6}", t["$value"]["hex"]) for t in export["color"]["dark"].values() if t.get("$type") == "color"))


if __name__ == "__main__":
    unittest.main()
