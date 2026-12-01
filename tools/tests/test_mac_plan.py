import importlib.util
import os
from pathlib import Path
import plistlib
import tempfile
import unittest
from unittest.mock import patch
from uuid import UUID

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

    def test_one_repeated_handoff_cannot_replace_a_missing_one(self):
        agents = {"HANDOFF", "CLOSED"}
        runner.check_handoffs([("HANDOFF", {}), ("CLOSED", {})], agents)
        with self.assertRaisesRegex(RuntimeError, "each grant exactly once"):
            runner.check_handoffs([("HANDOFF", {}), ("HANDOFF", {})], agents)

    def test_mac_results_must_include_every_discovered_case_and_no_skips(self):
        inventory = [{"bundle": "VeyrandiMacUITests", "identifier": "MacLedgerWindowTests/testExpense()"}]
        summary = {"totalTestCount": 1, "passedTests": 1, "failedTests": 0, "skippedTests": 0,
                   "expectedFailures": 0, "testFailures": [], "result": "Passed"}
        case = {"nodeType": "Test Case", "nodeIdentifier": inventory[0]["identifier"], "result": "Passed"}
        tree = {"testNodes": [{"nodeType": "UI test bundle", "name": "VeyrandiMacUITests", "children": [case]}]}
        with patch.object(runner, "result_data", return_value=tree):
            runner.verify_results(Path("ledger.xcresult"), inventory, summary)
            for invalid in ({"passedTests": 0, "skippedTests": 1}, {"passedTests": 0, "totalTestCount": 0}):
                with self.subTest(invalid=invalid), self.assertRaises(ValueError):
                    runner.verify_results(Path("ledger.xcresult"), inventory, summary | invalid)
            missing = {"bundle": "VeyrandiMacUITests", "identifier": "MacLedgerWindowTests/testSync()"}
            with self.assertRaisesRegex(ValueError, "exact expected inventory"):
                runner.verify_results(Path("ledger.xcresult"), inventory + [missing], summary)

    def test_store_probe_removes_inherited_token_and_checks_both_executables(self):
        def reply(executable, env, _tool, _arguments):
            self.assertNotIn("VEYRANDI_AGENT_TOKEN", env)
            UUID(env["VEYRANDI_MAC_TEST_BOOK"])
            reason = "token-absent" if "Debug" in executable.parts else "book-store"
            return {"error": {"data": {"reason": reason}}}

        with patch.dict(os.environ, VEYRANDI_AGENT_TOKEN="synthetic"), patch.object(runner, "request", side_effect=reply) as call:
            runner.check_store_isolation(Path("Products"))
        self.assertEqual([item.args[0].parts[1] for item in call.call_args_list], ["Debug", "Release"])
        with patch.object(runner, "request", return_value={"error": {"data": {"reason": "token-absent"}}}):
            with self.assertRaisesRegex(RuntimeError, "Release"):
                runner.check_store_isolation(Path("Products"))
