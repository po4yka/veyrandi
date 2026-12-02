"""CI wall-clock limits must cover admission without changing admitted work caps."""
import pathlib
import re
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]


class CIPhaseBudgetTests(unittest.TestCase):
    def jobs(self):
        text = (ROOT / ".github/workflows/ci.yml").read_text()
        chunks = re.split(r"^  ([a-z][a-z0-9-]*):\n", text.split("\njobs:\n", 1)[1], flags=re.MULTILINE)
        return dict(zip(chunks[1::2], chunks[2::2], strict=True))

    def test_heavy_steps_cover_admission_unchanged_execution_and_cleanup(self):
        phases = [
            ("source", "Check source, specifications, and tests", 60),
            ("release", "Verify that Release excludes development galleries", 60),
            ("prepare", "Build all test targets and run Swift semantic analysis", 240),
            ("ios-semantic", "Build and analyze one part of the iOS compiler inputs", 240),
            ("prepare", "Sign and discover all eleven test targets", 50),
            ("native", "Build signed products for this group", 75),
            ("native", "Run exact compiled native inventory", 50),
            ("native", "Run second compiled native inventory", 50),
            ("finalize", "Verify successful producers and their exact result union", 10),
            ("record", "Record explicit screenshot candidates", 20),
        ]
        jobs = self.jobs()
        for job, name, execution in phases:
            with self.subTest(job=job, phase=name):
                step = jobs[job].split("      - name: " + name + "\n", 1)[1].split("\n      - name:", 1)[0]
                cap = int(re.search(r"^        timeout-minutes: (\d+)$", step, re.MULTILINE)[1])
                self.assertEqual(cap, execution + 5)

    def test_jobs_cover_all_declared_steps(self):
        for name, job in self.jobs().items():
            with self.subTest(job=name):
                cap = int(re.search(r"^    timeout-minutes: (\d+)$", job, re.MULTILINE)[1])
                steps = [int(value) for value in re.findall(r"^        timeout-minutes: (\d+)$", job, re.MULTILINE)]
                self.assertTrue(steps)
                self.assertGreaterEqual(cap, sum(steps))
                self.assertLessEqual(cap, 350)

    def test_ci_selects_the_pinned_xcode_without_a_build_slot(self):
        text = (ROOT / ".github/workflows/ci.yml").read_text().split("\njobs:\n", 1)[0]
        self.assertRegex(text, r"(?m)^env:\n(?:  #.*\n)?  DEVELOPER_DIR: /Applications/Xcode_27\.2\.app/Contents/Developer$")
        self.assertNotIn("build-gate", (ROOT / ".github/workflows/ci.yml").read_text())


if __name__ == "__main__":
    unittest.main()
