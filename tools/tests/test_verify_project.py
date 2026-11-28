"""The Xcode project check must not depend on the name of the checkout directory."""
import pathlib
import shutil
import subprocess
import sys
import tempfile
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
INPUTS = ("project.yml", "Package.swift", "App", "Sources", "Tests", "UITests", "E2ETests", "SnapshotTests",
          "Widgets", "Share", "Mac", "MacUITests", "config", "Veyrandi.xcodeproj", ".mise.toml")
PROJECT = pathlib.Path("Veyrandi.xcodeproj/project.pbxproj")


class VerifyProjectTests(unittest.TestCase):
    def setUp(self):
        directory = tempfile.TemporaryDirectory(prefix="veyrandi-verify-test-")
        self.addCleanup(directory.cleanup)
        # A worktree name that differs from the CI checkout name.
        self.checkout = pathlib.Path(directory.name) / "some-worktree"
        (self.checkout / "tools").mkdir(parents=True)
        for name in INPUTS:
            source = ROOT / name
            if source.is_dir():
                shutil.copytree(source, self.checkout / name)
            else:
                shutil.copy2(source, self.checkout / name)
        shutil.copy2(ROOT / "tools/verify-project.py", self.checkout / "tools/verify-project.py")

    def run_tool(self, *arguments):
        return subprocess.run(
            ["python3", "tools/verify-project.py", *arguments], cwd=self.checkout, capture_output=True, text=True)

    def make_stale(self):
        project = self.checkout / PROJECT
        project.write_text(project.read_text().replace("Veyrandi", "Stale", 1))

    def test_a_checkout_with_another_directory_name_matches(self):
        result = self.run_tool()
        self.assertEqual(0, result.returncode, result.stdout + result.stderr)

    def test_a_stale_project_fails_and_names_the_write_command(self):
        self.make_stale()
        result = self.run_tool()
        self.assertNotEqual(0, result.returncode)
        self.assertIn("python3 tools/verify-project.py --write", result.stderr)

    def test_write_restores_the_tracked_project_from_any_directory_name(self):
        self.make_stale()
        self.assertEqual(0, self.run_tool("--write").returncode)
        self.assertEqual((ROOT / PROJECT).read_bytes(), (self.checkout / PROJECT).read_bytes())
        self.assertEqual(0, self.run_tool().returncode)

    def test_an_unknown_argument_is_rejected_and_writes_nothing(self):
        self.make_stale()
        stale = (self.checkout / PROJECT).read_bytes()
        result = self.run_tool("--wirte")
        self.assertNotEqual(0, result.returncode)
        self.assertIn("Usage", result.stderr)
        self.assertEqual(stale, (self.checkout / PROJECT).read_bytes())


class VerifyProjectFailureTests(unittest.TestCase):
    def test_xcodegen_failure_prints_its_error(self):
        with tempfile.TemporaryDirectory(prefix="verify-project-") as directory:
            checkout = pathlib.Path(directory)
            (checkout / "tools").mkdir()
            shutil.copy2(ROOT / "tools/verify-project.py", checkout / "tools")
            (checkout / "project.yml").write_text("name: Veyrandi\ntargets:\n  App:\n    type: unknown-type\n")
            (checkout / "Package.swift").write_text("")
            for name in ("App", "Sources", "Tests", "UITests", "E2ETests", "SnapshotTests", "Widgets", "Share", "Mac",
                         "MacUITests", "config"):
                (checkout / name).mkdir()
            result = subprocess.run([sys.executable, str(checkout / "tools/verify-project.py")],
                                    capture_output=True, text=True, timeout=120, check=False)
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("xcodegen generate failed:", result.stderr)
        self.assertNotIn("Traceback", result.stderr)


if __name__ == "__main__":
    unittest.main()
