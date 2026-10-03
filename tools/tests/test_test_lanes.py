"""Public command errors must stop before tools or device actions."""
import os
import pathlib
import subprocess
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]


class TestLaneCommandTests(unittest.TestCase):
    def test_unknown_lane_fails_before_device_selection(self):
        environment = os.environ.copy()
        environment.pop("COST_OF_LIVE_SIMULATOR_ID", None)
        result = subprocess.run(
            ["bash", str(ROOT / "tools/test-ios.sh"), "unknown"],
            env=environment, capture_output=True, text=True, check=False,
        )
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("Unknown test lane", result.stderr)
        self.assertNotIn("COST_OF_LIVE_SIMULATOR_ID", result.stderr)


if __name__ == "__main__":
    unittest.main()
