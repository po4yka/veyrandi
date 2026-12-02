import importlib.util
from pathlib import Path
import plistlib
import tempfile
import unittest

MODULE = importlib.util.spec_from_file_location("mac_tests", Path(__file__).resolve().parents[1] / "test-mac.py")
runner = importlib.util.module_from_spec(MODULE)
MODULE.loader.exec_module(runner)


class MacPlanTests(unittest.TestCase):
    def test_only_the_isolated_debug_app_can_start_the_runner(self):
        with tempfile.TemporaryDirectory() as folder:
            path = Path(folder) / "plan.xctestrun"
            for product in ("Release", "Debug", "Unknown"):
                with self.subTest(product=product):
                    target = {"UITargetAppPath": f"__TESTROOT__/{product}/Veyrandi.app"}
                    path.write_bytes(plistlib.dumps({"VeyrandiMacUITests": target}))
                    if product == "Debug":
                        runner.require_debug_plan(path)
                    else:
                        with self.assertRaisesRegex(ValueError, "isolated test books"):
                            runner.require_debug_plan(path)
