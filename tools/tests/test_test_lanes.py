"""The test lane command: argument errors stop before tools or device actions, and it selects the build directory."""
import os
import pathlib
import subprocess
import tempfile
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]


class TestLaneCommandTests(unittest.TestCase):
    def test_unknown_lane_fails_before_device_selection(self):
        environment = os.environ.copy()
        environment.pop("VEYRANDI_SIMULATOR_ID", None)
        result = subprocess.run(
            ["bash", str(ROOT / "tools/test-ios.sh"), "unknown"],
            env=environment, capture_output=True, text=True, check=False,
        )
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("Unknown test lane", result.stderr)
        self.assertNotIn("VEYRANDI_SIMULATOR_ID", result.stderr)

    def test_the_build_directory_is_the_given_one_or_the_local_default(self):
        with tempfile.TemporaryDirectory() as folder:
            fake = pathlib.Path(folder) / "xcodebuild"
            fake.write_text('#!/bin/sh\nprintf "%s\\n" "$@" > "$(dirname "$0")/arguments.txt"\n')
            fake.chmod(0o755)
            environment = {**os.environ, "PATH": f"{folder}{os.pathsep}{os.environ['PATH']}", "VEYRANDI_SIMULATOR_ID": "fake"}
            for given, expected in ((None, ".local-output/DerivedData"), (f"{folder}/analysis/DerivedData", f"{folder}/analysis/DerivedData")):
                with self.subTest(given=given):
                    environment.pop("VEYRANDI_DERIVED_DATA", None)
                    if given:
                        environment["VEYRANDI_DERIVED_DATA"] = given
                    result = subprocess.run(["bash", str(ROOT / "tools/test-ios.sh"), "unit"], env=environment,
                                            capture_output=True, text=True, check=False, timeout=120)
                    self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
                    arguments = (pathlib.Path(folder) / "arguments.txt").read_text().splitlines()
                    self.assertEqual(arguments[arguments.index("-derivedDataPath") + 1], expected)


if __name__ == "__main__":
    unittest.main()
