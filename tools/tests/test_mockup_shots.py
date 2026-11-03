"""Mockup render matrix: the addresses cover each size, appearance, and language; a render writes PNG files."""
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools"))
import mockup_shots  # noqa: E402

SCRIPT = ROOT / "tools/mockup_shots.py"


class MatrixTests(unittest.TestCase):
    def test_one_state_gives_eight_review_free_addresses(self):
        cases = mockup_shots.matrix("#screen=planning")
        self.assertEqual(len(cases), 8)
        self.assertEqual(cases[0], ("L-light-en", "screen=planning&frame=1&size=L&mode=light&lang=en"))
        self.assertEqual({label for label, _ in cases}, {f"{s}-{m}-{l}" for s in ("L", "xxL")
                                                         for m in ("light", "dark") for l in ("en", "ru")})
        self.assertTrue(all("frame=1" in address for _, address in cases))

    def test_setup_runs_after_load_and_an_empty_setup_keeps_the_page(self):
        page = "<html><body><p>x</p></body></html>"
        self.assertEqual(mockup_shots.page_with_setup(page, ""), page)
        self.assertIn("addEventListener('load',()=>{try{go()}", mockup_shots.page_with_setup(page, "go()"))

    def test_dry_run_lists_the_matrix_and_an_unknown_artifact_fails(self):
        listed = subprocess.run([sys.executable, str(SCRIPT), "--artifact", "difference-card", "--dry-run"],
                                capture_output=True, text=True, check=False)
        self.assertEqual(listed.returncode, 0, listed.stderr)
        self.assertEqual(len(listed.stdout.splitlines()), 8)
        missing = subprocess.run([sys.executable, str(SCRIPT), "--artifact", "no-such-mockup"],
                                 capture_output=True, text=True, check=False)
        self.assertEqual(missing.returncode, 2)


class RenderTests(unittest.TestCase):
    def test_render_writes_a_png_for_each_case_and_an_index(self):
        with tempfile.TemporaryDirectory() as folder:
            shots = mockup_shots.render(["difference-card"], [], [], Path(folder))
            self.assertEqual(len(shots), 8)
            for _, _, path in shots:
                self.assertEqual(path.read_bytes()[:8], b"\x89PNG\r\n\x1a\n", path.name)
            self.assertIn("difference-card-s0-xxL-dark-ru.png", (Path(folder) / "index.md").read_text())


if __name__ == "__main__":
    unittest.main()
