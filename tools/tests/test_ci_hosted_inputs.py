"""Hosted-runner paths of tools/ci-ios.py: the gate bypass, received discovery, and received receipts."""
import importlib.util
import json
import os
import pathlib
import plistlib
import shutil
import tempfile
import unittest
from unittest.mock import patch

ROOT = pathlib.Path(__file__).resolve().parents[2]
IDENTITY = {"repository": "po4yka/veyrandi", "repository_id": "1", "run_id": "2", "attempt": "1", "commit": "a" * 40}
PLAN = {"inventory": [], "batches": [{"id": "ui-0", "inventory": []}], "lanes": {"unit": []}}


def load():
    spec = importlib.util.spec_from_file_location("ci_hosted_inputs", ROOT / "tools/ci-ios.py")
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


class GateTests(unittest.TestCase):
    def setUp(self):
        self.module = load()

    def test_hosted_runner_skips_the_gate_and_every_other_environment_keeps_it(self):
        base = {key: value for key, value in os.environ.items() if key not in ("GITHUB_ACTIONS", "BUILD_GATE_HELD")}
        with patch.dict(os.environ, base, clear=True):
            with self.assertRaises(ValueError):
                self.module.require_gate()
        for value in ("false", "", "1", "TRUE"):
            with self.subTest(value=value), patch.dict(os.environ, dict(base, GITHUB_ACTIONS=value), clear=True):
                with self.assertRaises(ValueError):
                    self.module.require_gate()
        with patch.dict(os.environ, dict(base, GITHUB_ACTIONS="true"), clear=True):
            self.assertIsNone(self.module.require_gate())


class WeightedPlanTests(unittest.TestCase):
    def test_measured_slow_methods_go_to_separate_batches_and_unknown_cases_use_the_median(self):
        ci = load()
        names = [f"Class{i}/testMain()" for i in range(16)] + ["Class15/testSecond()"]
        entries = [{"bundle": ci.UI_BUNDLE, "identifier": name} for name in names]
        timings = {names[14]: 900, names[15]: 950, names[16]: 50, names[1]: 10}
        plan = ci.partition(entries, timings)
        self.assertEqual(plan, ci.partition(list(reversed(entries)), timings))
        groups = [[case["identifier"] for case in item["inventory"]] for item in plan["batches"]]
        self.assertIn(names[15], groups[0])
        self.assertIn(names[16], groups[0])
        self.assertIn(names[14], groups[1])
        self.assertEqual(sorted(case for group in groups for case in group), sorted(names))
        with self.assertRaisesRegex(ValueError, "positive"):
            ci.partition(entries, {names[0]: -2})


class SignedMasterTests(unittest.TestCase):
    def test_selects_the_unique_full_scheme_for_the_current_sdk(self):
        ci = load()
        with tempfile.TemporaryDirectory() as directory:
            products = pathlib.Path(directory)
            metadata = {"__xctestrun_metadata__": {"FormatVersion": 1, "ContainerInfo": {"SchemeName": "Veyrandi"}}}
            full = metadata | dict.fromkeys(ci.ALL_BUNDLES, {})
            master = products / f"Veyrandi_iphonesimulator{ci.SDK_VERSION}-arm64.xctestrun"
            for name, contents in (
                ("VeyrandiStoreKit_iphonesimulator27.2-arm64", metadata | {"VeyrandiStoreKitTests": {}}),
                ("VeyrandiMac_macosx27.2-arm64", metadata | {"VeyrandiMacUITests": {}}),
                ("Veyrandi_iphonesimulator27.0-arm64", full),
            ):
                (products / (name + ".xctestrun")).write_bytes(plistlib.dumps(contents))
            for contents in (metadata, full | {"__xctestrun_metadata__": {"ContainerInfo": {"SchemeName": "Other"}}}):
                master.write_bytes(plistlib.dumps(contents))
                with self.assertRaisesRegex(ValueError, "Expected one signed"):
                    ci.signed_master(products)
            master.write_bytes(plistlib.dumps(full))
            self.assertEqual(ci.signed_master(products), master)
            (products / (master.stem + "-copy.xctestrun")).write_bytes(master.read_bytes())
            with self.assertRaisesRegex(ValueError, "Expected one signed"):
                ci.signed_master(products)


class StageDiscoveryTests(unittest.TestCase):
    def setUp(self):
        self.module = load()
        self.directory = tempfile.TemporaryDirectory()
        self.addCleanup(self.directory.cleanup)
        self.root = pathlib.Path(self.directory.name).resolve()
        self.cache = self.root / "cache"
        self.cache.mkdir()
        self.source = self.root / "received"
        self.source.mkdir()

    def test_missing_malformed_and_symlinked_discovery_fail(self):
        with self.assertRaisesRegex(ValueError, "regular file"):
            self.module.stage_discovery(self.cache, self.source)
        (self.source / "discovery.json").write_text("{not json")
        with self.assertRaises(ValueError):
            self.module.stage_discovery(self.cache, self.source)
        (self.source / "discovery.json").unlink()
        target = self.root / "elsewhere.json"
        target.write_text("{}")
        (self.source / "discovery.json").symlink_to(target)
        with self.assertRaisesRegex(ValueError, "regular file"):
            self.module.stage_discovery(self.cache, self.source)

    def test_received_plan_builds_without_creating_a_simulator_before_execution(self):
        commands = []
        def stop_after_build(command, _path):
            commands.append(command)
            return 1
        with patch.object(self.module, "require_gate"), \
             patch.object(self.module, "check_cache", return_value=(self.cache, {})), \
             patch.object(self.module, "stage_discovery"), \
             patch.object(self.module, "OwnedSimulator", side_effect=AssertionError("build created a device")), \
             patch.object(self.module, "logged", side_effect=stop_after_build), \
             patch.object(self.module, "retain_analysis"), patch.object(self.module, "retain_facts"):
            with self.assertRaisesRegex(ValueError, "signed build-for-testing failed"):
                self.module.prepare(self.root / "base", {}, plan_from=self.source)
        self.assertIn("generic/platform=iOS Simulator", commands[0])
        self.assertIn("ARCHS=arm64", commands[0])
        self.assertFalse((self.root / ".local-output/ci-device").exists())

    def test_prepare_with_a_bad_plan_source_fails_before_any_build(self):
        with patch.object(self.module, "require_gate"), \
             patch.object(self.module, "check_cache", return_value=(self.cache, {})), \
             patch.object(self.module, "OwnedSimulator", side_effect=AssertionError("built before validation")), \
             patch.object(self.module, "retain_analysis"), patch.object(self.module, "retain_facts"):
            with self.assertRaisesRegex(ValueError, "regular file"):
                self.module.prepare(self.root / "base", {}, plan_from=self.source)


class FinalizeInputsTests(unittest.TestCase):
    def setUp(self):
        self.module = load()
        self.directory = tempfile.TemporaryDirectory()
        self.addCleanup(self.directory.cleanup)
        self.root = pathlib.Path(self.directory.name).resolve()
        self.cache = self.root / "cache"
        self.cache.mkdir()
        self.inputs = self.root / "inputs"
        (self.inputs / "results").mkdir(parents=True)
        self.staged = []

    def receipt(self, name, lane=None, **identity):
        value = {"id": lane or name, "identity": dict(IDENTITY, **identity)}
        (self.inputs / "results" / (name + ".json")).write_text(json.dumps(value))

    def finalize(self):
        environment = {"VEYRANDI_SOURCE_RESULT": "success", "VEYRANDI_PREPARE_RESULT": "success",
                       "VEYRANDI_NATIVE_RESULT": "success"}
        with patch.dict(os.environ, environment), \
             patch.object(self.module, "require_gate"), \
             patch.object(self.module, "owned_cache", return_value=(self.cache, {})), \
             patch.object(self.module, "stage_discovery", side_effect=lambda *_: self.staged.append(1)), \
             patch.object(self.module, "seal_discovery"), \
             patch.object(self.module, "retain_analysis"), patch.object(self.module, "retain_facts"), \
             patch.object(self.module, "check_cache", return_value=(self.cache, {})), \
             patch.object(self.module, "cached_plan", return_value=PLAN), \
             patch.object(self.module, "coverage_plan", return_value=PLAN), \
             patch.object(self.module, "purge_cache"):
            self.module.finalize(self.root / "base", dict(IDENTITY), inputs=self.inputs)

    def test_absent_and_empty_results_fail_before_staging(self):
        self.finalize_fails("receipts are missing")
        (self.inputs / "results").rmdir()
        self.finalize_fails("receipts are missing")
        self.assertEqual(self.staged, [])

    def test_extra_missing_and_duplicate_receipts_fail(self):
        self.receipt("ui-0")
        self.finalize_fails("the 2 distinct expected")
        self.receipt("unit")
        self.receipt("extra")
        self.finalize_fails("the 2 distinct expected")
        (self.inputs / "results/extra.json").unlink()
        (self.inputs / "results/unit.json").unlink()
        shutil.rmtree(self.cache / "results")
        self.receipt("unit", lane="ui-0")
        self.finalize_fails("wrong identity")

    def test_receipt_of_another_run_or_commit_fails(self):
        for field, value in (("commit", "b" * 40), ("run_id", "9"), ("attempt", "2")):
            with self.subTest(field=field):
                self.receipt("ui-0", **{field: value})
                self.finalize_fails("another workflow run")
                self.assertEqual(self.staged, [])

    def finalize_fails(self, pattern):
        with self.assertRaisesRegex(ValueError, pattern):
            self.finalize()


if __name__ == "__main__":
    unittest.main()
