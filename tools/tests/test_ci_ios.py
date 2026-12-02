"""Public CI planner/result contracts; controlled data gives no compiled or native credit."""
import copy
import errno
import contextlib
import io
import importlib.util
import json
import pathlib
import os
import plistlib
import re
import signal
import socket
import sys
import subprocess
import tempfile
import time
import unittest
import uuid
from unittest.mock import patch

from tools.tests.test_test_lanes import normal_summary

ROOT = pathlib.Path(__file__).resolve().parents[2]


def inventory(*identifiers):
    return [{"bundle": "VeyrandiUITests", "identifier": value} for value in identifiers]


def tree(entries):
    return {"testNodes": [{"nodeType": "UI test bundle", "name": "VeyrandiUITests", "children": [
        {"nodeType": "Test Case", "nodeIdentifier": item["identifier"], "result": "Passed"}
        for item in entries
    ]}]}


class CommandCancellationTests(unittest.TestCase):
    """Real synthetic process trees exercise cancellation without Xcode or devices."""

    def test_cancelled_logged_and_recording_commands_stop_owned_descendants(self):
        for mode, resistant, cancellation in (("logged", False, signal.SIGTERM), ("record", False, signal.SIGTERM),
                                               ("logged", True, signal.SIGTERM), ("collector", False, signal.SIGINT),
                                               ("phase", False, signal.SIGTERM), ("phase", False, signal.SIGINT),
                                               ("native", False, signal.SIGTERM), ("deadline", True, signal.SIGALRM)):
            with self.subTest(mode=mode, resistant=resistant, signal=cancellation), tempfile.TemporaryDirectory() as directory:
                root = pathlib.Path(directory).resolve()
                socket_path = root / "ready.sock"
                child = root / "child.py"
                child.write_text(r'''import json, os, signal, socket, subprocess, sys
resistant = sys.argv[2] == "True"
read_fd, write_fd = os.pipe()
grandchild = subprocess.Popen([sys.executable, "-c", "import os,signal,sys; " +
    ("signal.signal(signal.SIGINT,signal.SIG_IGN); signal.signal(signal.SIGTERM,signal.SIG_IGN); " if resistant else "") +
    "os.write(int(sys.argv[1]),str(os.getpid()).encode()); os.close(int(sys.argv[1])); signal.pause()", str(write_fd)], pass_fds=(write_fd,))
os.close(write_fd)
grandchild_pid = int(os.read(read_fd, 64)); os.close(read_fd)
def interrupt(number, frame):
    grandchild.wait(timeout=2)
    raise SystemExit(128 + number)
for number in (signal.SIGINT, signal.SIGTERM):
    signal.signal(number, signal.SIG_IGN if resistant else interrupt)
with socket.socket(socket.AF_UNIX) as connection:
    connection.connect(sys.argv[1])
    connection.sendall(json.dumps({"child": os.getpid(), "grandchild": grandchild_pid}).encode())
while True:
    signal.pause()
''')
                worker = r'''import importlib.util, os, pathlib, signal, subprocess, sys
spec = importlib.util.spec_from_file_location("ci", sys.argv[1]); ci = importlib.util.module_from_spec(spec); spec.loader.exec_module(ci)
signal.signal(signal.SIGTERM, ci.cancel); signal.signal(signal.SIGINT, ci.cancel)
root = pathlib.Path(sys.argv[2]); mode = sys.argv[3]
try:
    if mode == "logged":
        ci.logged([sys.executable, str(root / "child.py"), str(root / "ready.sock"), sys.argv[4]], root / "command.log")
    elif mode in ("phase", "native", "deadline"):
        os.environ.update(BUILD_GATE_HELD="1", BUILD_GATE_SLOT="1")  # Controlled Python children, never compiler admission.
        command = [sys.executable, str(root / "child.py"), str(root / "ready.sock"), sys.argv[4]]
        if mode == "phase":
            ci.run_phase("source", command)
        else:
            with ci.admitted_phase("native"):
                ci.logged(command, root / "command.log")
    elif mode == "collector":
        ci.ROOT = root
        os.environ.update(GITHUB_REPOSITORY="po4yka/veyrandi", GITHUB_REPOSITORY_ID="10",
                          GITHUB_RUN_ID="20", GITHUB_RUN_ATTEMPT="2", GITHUB_SHA="a" * 40)
        ci.collect_diagnostics("compact", "source")
    else:
        ci.ROOT = root; ci.require_gate = lambda: None
        class Simulator:
            device = "synthetic-device"
            def __init__(self, *args): pass
            def __enter__(self): return self
            def __exit__(self, *args): pass
        ci.OwnedSimulator = Simulator
        os.environ.update(GITHUB_EVENT_NAME="workflow_dispatch", VEYRANDI_RECORD_REQUEST="true")
        ci.record_candidates({})
except ci.CIInterrupted as error:
    raise SystemExit(error.code)
except subprocess.TimeoutExpired:
    raise SystemExit(1)
'''
                (root / "tools").mkdir()
                recording = root / "tools/record-snapshots.sh"
                recording.write_text("#!" + sys.executable + "\n" + "import os,sys\nos.execv(sys.executable,[sys.executable," + repr(str(child)) + "," + repr(str(socket_path)) + ",'False'])\n")
                recording.chmod(0o700)
                (root / "tools/export-test-diagnostics.py").write_text(recording.read_text())
                unrelated = subprocess.Popen([sys.executable, "-c", "import signal; signal.pause()"], start_new_session=True)
                process = None
                owned = None
                try:
                    with socket.socket(socket.AF_UNIX) as listener:
                        listener.bind(str(socket_path)); listener.listen(); listener.settimeout(10)
                        process = subprocess.Popen([sys.executable, "-c", worker, str(ROOT / "tools/ci-ios.py"), str(root), mode, str(resistant)],
                                                   stdout=subprocess.PIPE, stderr=subprocess.PIPE, start_new_session=True)
                        connection, _ = listener.accept()
                        with connection:
                            connection.settimeout(10)
                            owned = json.loads(connection.recv(2048))
                        os.kill(process.pid, cancellation)
                        stdout, stderr = process.communicate(timeout=12)
                    self.assertEqual(process.returncode, 1 if mode == "deadline" else 128 + cancellation, (stdout, stderr))
                    self.assertIsNone(unrelated.poll(), "Cancellation must preserve unrelated process groups.")
                    for role, pid in owned.items():
                        result = subprocess.run(["ps", "-p", str(pid), "-o", "stat="], capture_output=True, text=True)
                        self.assertTrue(result.returncode != 0 or result.stdout.lstrip().startswith("Z"),
                                        f"Owned {role} {pid} remains running after cancellation: {result.stdout}")
                finally:
                    if owned:
                        for pid in owned.values():
                            try: os.kill(pid, signal.SIGKILL)
                            except ProcessLookupError: pass
                    if process and process.poll() is None:
                        process.kill(); process.wait(timeout=3)
                    if process:
                        process.communicate(timeout=3)
                    unrelated.terminate(); unrelated.wait(timeout=3)

    def test_cancellation_arriving_during_success_cleanup_is_not_lost(self):
        self.late_cleanup_signal(signal.SIGTERM, 143)

    def test_deadline_arriving_during_success_cleanup_is_not_lost(self):
        self.late_cleanup_signal(signal.SIGALRM, 1)

    def late_cleanup_signal(self, number, expected):
        with tempfile.TemporaryDirectory() as directory:
            root = pathlib.Path(directory)
            socket_path = root / "cleanup.sock"
            grandchild = root / "grandchild.py"
            grandchild.write_text(r"""import json, os, signal, socket, sys
signal.signal(signal.SIGTERM, signal.SIG_IGN)
def cleanup_started(number, frame):
    signal.signal(signal.SIGINT, signal.SIG_IGN)
    with socket.socket(socket.AF_UNIX) as connection:
        connection.connect(sys.argv[1]); connection.sendall(json.dumps({"grandchild": os.getpid()}).encode())
signal.signal(signal.SIGINT, cleanup_started)
os.write(int(sys.argv[2]), b'R'); os.close(int(sys.argv[2]))
while True: signal.pause()
""")
            parent = root / "parent.py"
            parent.write_text("import os,subprocess,sys\nr,w=os.pipe()\nsubprocess.Popen([sys.executable," + repr(str(grandchild)) + "," + repr(str(socket_path)) + ",str(w)],pass_fds=(w,))\nos.close(w); assert os.read(r,1)==b'R'; os.close(r)\n")
            worker = r"""import importlib.util,os,pathlib,signal,subprocess,sys
spec=importlib.util.spec_from_file_location('ci',sys.argv[1]); ci=importlib.util.module_from_spec(spec);spec.loader.exec_module(ci)
signal.signal(signal.SIGINT,ci.cancel);signal.signal(signal.SIGTERM,ci.cancel)
os.environ.update(BUILD_GATE_HELD="1", BUILD_GATE_SLOT="1")
try:
    with ci.admitted_phase("native"):
        ci.logged([sys.executable,sys.argv[2]],pathlib.Path(sys.argv[3]))
except ci.CIInterrupted as error:
    raise SystemExit(error.code)
except subprocess.TimeoutExpired:
    raise SystemExit(1)
"""
            process = None
            owned = None
            unrelated = subprocess.Popen([sys.executable, "-c", "import signal; signal.pause()"], start_new_session=True)
            try:
                with socket.socket(socket.AF_UNIX) as listener:
                    listener.bind(str(socket_path)); listener.listen(); listener.settimeout(10)
                    process = subprocess.Popen([sys.executable, "-c", worker, str(ROOT / "tools/ci-ios.py"),
                                                str(parent), str(root / "command.log")],
                                               stdout=subprocess.PIPE, stderr=subprocess.PIPE, start_new_session=True)
                    connection, _ = listener.accept()
                    with connection:
                        connection.settimeout(10); owned = json.loads(connection.recv(2048))
                    os.kill(process.pid, number)
                    stdout, stderr = process.communicate(timeout=10)
                self.assertEqual(process.returncode, expected, (stdout, stderr))
                self.assertIsNone(unrelated.poll())
                result = subprocess.run(["ps", "-p", str(owned["grandchild"]), "-o", "stat="], capture_output=True, text=True)
                self.assertTrue(result.returncode != 0 or result.stdout.lstrip().startswith("Z"), result.stdout)
            finally:
                if owned:
                    try: os.kill(owned["grandchild"], signal.SIGKILL)
                    except ProcessLookupError: pass
                if process:
                    if process.poll() is None: process.kill()
                    process.communicate(timeout=3)
                unrelated.terminate(); unrelated.wait(timeout=3)

    def test_nonzero_command_keeps_exit_status_and_bounded_native_log_tail(self):
        spec = importlib.util.spec_from_file_location("ci_nonzero", ROOT / "tools/ci-ios.py")
        module = importlib.util.module_from_spec(spec); spec.loader.exec_module(module)
        with tempfile.TemporaryDirectory() as directory:
            log = pathlib.Path(directory) / "native.log"
            error = io.StringIO()
            with contextlib.redirect_stderr(error):
                code = module.logged([sys.executable, "-c", "import sys; print('synthetic native failure',file=sys.stderr); sys.exit(7)"], log)
            self.assertEqual(code, 7)
            self.assertIn("synthetic native failure", log.read_text())
            self.assertIn("synthetic native failure", error.getvalue())


class MetadataInspectionTests(unittest.TestCase):
    def test_identity_and_setup_use_apple_metadata_route_without_path_build_wrapper(self):
        spec = importlib.util.spec_from_file_location("ci_metadata", ROOT / "tools/ci-ios.py")
        module = importlib.util.module_from_spec(spec); spec.loader.exec_module(module)
        commit = "a" * 40
        expected = {("git", "rev-parse", "HEAD"): commit,
                    ("xcrun", "xcodebuild", "-version"): "Xcode 27.2\nBuild version 27B52",
                    ("xcrun", "--sdk", "iphonesimulator", "--show-sdk-version"): "27.2",
                    ("sysctl", "-n", "kern.bootsessionuuid"): "synthetic-boot-identity"}
        def metadata(command, **kwargs):
            self.assertIn(tuple(command), expected, "Metadata must not invoke PATH xcodebuild/build-gate.")
            return expected[tuple(command)]
        with patch.dict(os.environ, {"GITHUB_REPOSITORY": "po4yka/veyrandi", "GITHUB_REPOSITORY_ID": "123",
                                     "GITHUB_RUN_ID": "456", "GITHUB_RUN_ATTEMPT": "1", "GITHUB_SHA": commit}), \
             patch.object(module.platform, "machine", return_value="arm64"), \
             patch.object(module.subprocess, "check_output", side_effect=metadata):
            identity = module.current_identity()
        self.assertEqual(identity["sdk"]["xcode"], "27B52")
        self.assertEqual(identity["sdk"]["sdk"], "27.2")
        self.assertEqual(identity["sdk"]["runtime"], "24A434")
        setup = (ROOT / ".github/actions/apple-setup/action.yml").read_text()
        self.assertIn("Build version 27B52", setup)
        self.assertIn('--show-sdk-version)\" = \"27.2\"', setup)
        for line in setup.splitlines():
            if "xcodebuild" in line:
                self.assertIn("xcrun xcodebuild -version", line)


    def test_current_identity_rejects_prior_xcode_or_sdk_before_native_work(self):
        spec = importlib.util.spec_from_file_location("ci_metadata_mismatch", ROOT / "tools/ci-ios.py")
        module = importlib.util.module_from_spec(spec); spec.loader.exec_module(module)
        commit = "a" * 40
        base = {("git", "rev-parse", "HEAD"): commit,
                ("xcrun", "xcodebuild", "-version"): "Xcode 27.2\nBuild version 27B52",
                ("xcrun", "--sdk", "iphonesimulator", "--show-sdk-version"): "27.2"}
        for command, value in [
            (("xcrun", "xcodebuild", "-version"), "Xcode 27.1\nBuild version 27A9275"),
            (("xcrun", "xcodebuild", "-version"), "Xcode 27.0\nBuild version 27A266a"),
            (("xcrun", "--sdk", "iphonesimulator", "--show-sdk-version"), "27.1"),
            (("xcrun", "--sdk", "iphonesimulator", "--show-sdk-version"), "27.0"),
        ]:
            with self.subTest(command=command):
                expected = base | {command: value}
                def metadata(arguments, *, expected=expected, **kwargs):
                    self.assertIn(tuple(arguments), expected, "A mismatch must fail before further work.")
                    return expected[tuple(arguments)]
                with patch.dict(os.environ, {"GITHUB_REPOSITORY": "po4yka/veyrandi", "GITHUB_REPOSITORY_ID": "123",
                                             "GITHUB_RUN_ID": "456", "GITHUB_RUN_ATTEMPT": "1", "GITHUB_SHA": commit}), \
                     patch.object(module.platform, "machine", return_value="arm64"), \
                     patch.object(module.subprocess, "check_output", side_effect=metadata):
                    with self.assertRaisesRegex(ValueError, "required configuration"):
                        module.current_identity()


class ExpectedInventoryTests(unittest.TestCase):
    def verify(self, expected, executed=None, tests=None):
        with tempfile.TemporaryDirectory() as directory:
            root = pathlib.Path(directory)
            actual = expected if executed is None else executed
            for name, value in {
                "expected.json": expected, "tests.json": tree(actual) if tests is None else tests,
                "summary.json": normal_summary(totalTestCount=len(actual), passedTests=len(actual)),
            }.items():
                (root / name).write_text(json.dumps(value))
            return subprocess.run([
                "python3", str(ROOT / "tools/verify-test-results.py"), "ui", str(root / "summary.json"),
                str(root / "tests.json"), "--expected-inventory", str(root / "expected.json"),
            ], capture_output=True, text=True)

    def test_exact_nonempty_expected_leaves_pass(self):
        expected = inventory("First/testOne()", "Second/testTwo()")
        result = self.verify(expected)
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_a_different_complete_passed_inventory_is_rejected(self):
        result = self.verify(inventory("First/testOne()"), inventory("Other/testDifferent()"))
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("exact expected inventory", result.stderr)

    def test_repeated_expected_and_executed_leaves_are_rejected(self):
        expected = inventory("First/testOne()")
        for original, actual in [(expected * 2, expected), (expected, expected * 2)]:
            with self.subTest(expected=original, actual=actual):
                result = self.verify(original, actual)
                self.assertNotEqual(result.returncode, 0)
                self.assertIn("distinct", result.stderr)

    def test_empty_or_malformed_expected_inventory_is_rejected(self):
        for expected in [[], {}, [{"bundle": "VeyrandiUITests"}], [{"bundle": 4, "identifier": "A/testB()"}]]:
            with self.subTest(expected=expected):
                result = self.verify(expected, inventory("First/testOne()"))
                self.assertNotEqual(result.returncode, 0)
                self.assertIn("expected inventory", result.stderr)

    def test_unsuccessful_or_missing_argument_execution_cannot_hide_behind_a_passed_leaf(self):
        expected = inventory("Rules/testParameterizedCase()")
        for status in ("Skipped", "Failed", "Expected Failure", None, "missing"):
            with self.subTest(argument_status=status):
                tests = tree(expected)
                argument = {"nodeType": "Arguments", "name": "synthetic parameter combination"}
                if status != "missing":
                    argument["result"] = status
                tests["testNodes"][0]["children"][0]["children"] = [argument]
                result = self.verify(expected, tests=tests)
                self.assertNotEqual(result.returncode, 0)
                self.assertIn("execution", result.stderr)

    def test_passed_arguments_preserve_unit_parameterized_identifiers(self):
        with tempfile.TemporaryDirectory() as directory:
            root = pathlib.Path(directory)
            expected = [{"bundle": "VeyrandiCoreTests", "identifier": "MoneyRules/addition(left:right:)"}]
            tests = {"testNodes": [{"nodeType": "Unit test bundle", "name": "VeyrandiCoreTests", "children": [
                {"nodeType": "Test Case", "nodeIdentifier": expected[0]["identifier"], "result": "Passed", "children": [
                    {"nodeType": "Arguments", "name": "synthetic values", "result": "Passed"}]}]}]}
            for name, value in {"expected.json": expected, "tests.json": tests, "summary.json": normal_summary(
                totalTestCount=1, passedTests=1)}.items():
                (root / name).write_text(json.dumps(value))
            result = subprocess.run(["python3", str(ROOT / "tools/verify-test-results.py"), "unit",
                                     str(root / "summary.json"), str(root / "tests.json"), "--expected-inventory",
                                     str(root / "expected.json")], capture_output=True, text=True)
            self.assertEqual(result.returncode, 0, result.stderr)


class PartitionTests(unittest.TestCase):
    def plan(self, entries):
        with tempfile.TemporaryDirectory() as directory:
            root = pathlib.Path(directory)
            source = root / "inventory.json"
            source.write_text(json.dumps(entries))
            output = root / "plan"
            result = subprocess.run([
                "python3", str(ROOT / "tools/ci-ios.py"), "partition", str(source), str(output),
            ], capture_output=True, text=True)
            plan = json.loads((output / "plan.json").read_text()) if (output / "plan.json").exists() else None
            responses = {p.name: p.read_text() for p in output.glob("*.txt")} if output.exists() else {}
            return result, plan, responses

    def test_eight_exhaustive_class_atomic_batches_are_deterministic(self):
        entries = inventory(*(f"Class{n}/testMethod{m}()" for n in range(12) for m in range(n % 4 + 1)))
        result, plan, responses = self.plan(entries)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(len(plan["batches"]), 8)
        flattened = [item for batch in plan["batches"] for item in batch["inventory"]]
        self.assertCountEqual(flattened, entries)
        assignments = {}
        for batch in plan["batches"]:
            for item in batch["inventory"]:
                class_name = item["identifier"].split("/")[0]
                self.assertEqual(assignments.setdefault(class_name, batch["id"]), batch["id"])
            self.assertEqual(responses[batch["id"] + ".txt"].splitlines(), [
                "VeyrandiUITests/" + item["identifier"].removesuffix("()") for item in batch["inventory"]
            ])
        other, reversed_plan, _ = self.plan(list(reversed(entries)))
        self.assertEqual(other.returncode, 0, other.stderr)
        self.assertEqual(plan, reversed_plan)

    def test_duplicate_foreign_and_response_file_injection_fail_before_output(self):
        valid = inventory("Class/testMethod()")
        for entries in [valid * 2, [{"bundle": "OtherTests", "identifier": "Class/testMethod()"}],
                        inventory("Class/testMethod()\nOther/testInjected()"), inventory("@arguments"),
                        inventory("../testMethod()"), [], {}]:
            with self.subTest(entries=entries):
                result, plan, responses = self.plan(entries)
                self.assertNotEqual(result.returncode, 0)
                self.assertIsNone(plan)
                self.assertEqual(responses, {})


class SDKDiscoveryTests(unittest.TestCase):
    """Controlled subset of the observed SDK27 flat schema, not compiled coverage."""

    def setUp(self):
        self.identifiers = ["Veyrandi" + name + "Tests/Rules/syntheticCase(value:)" for name in (
            "Core", "Motion", "Typography", "Card", "Shell", "Application", "Integrations", "Persistence")]
        self.identifiers += ["VeyrandiCardTests/catalogHasBothLanguages()",
                             "VeyrandiE2ETests/Journey/testDurableAccount()",
                             "VeyrandiSnapshotTests/Reference/testComparison()"]
        self.identifiers += [f"VeyrandiUITests/Class{index}/testOriginal()" for index in range(8)]
        self.raw = {"errors": [], "values": [{"testPlan": "Veyrandi", "disabledTests": [],
                                              "enabledTests": [{"identifier": item} for item in self.identifiers]}]}

    def decode(self, raw):
        with tempfile.TemporaryDirectory() as directory:
            root = pathlib.Path(directory)
            source, output = root / "sdk.json", root / "inventory.json"
            source.write_text(json.dumps(raw))
            result = subprocess.run(["python3", str(ROOT / "tools/ci-ios.py"), "decode", str(source), str(output)],
                                    capture_output=True, text=True)
            return result, json.loads(output.read_text()) if output.exists() else None

    def test_actual_flat_shape_preserves_exact_bundle_prefixed_unit_and_ui_identifiers(self):
        result, entries = self.decode(self.raw)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertCountEqual(entries, [{"bundle": item.split("/", 1)[0], "identifier": item.split("/", 1)[1]}
                                        for item in self.identifiers])

    def test_unknown_empty_error_disabled_duplicate_and_foreign_shapes_are_rejected(self):
        variants = [{}, [], {**self.raw, "newSchema": 2}, {**self.raw, "errors": ["SDK discovery failure"]},
                    {**self.raw, "values": []}, {**self.raw, "values": self.raw["values"] * 2}]
        for key, value in [("disabledTests", [{"identifier": self.identifiers[0]}]), ("enabledTests", []),
                           ("testPlan", "UnexpectedPlan")]:
            raw = copy.deepcopy(self.raw)
            raw["values"][0][key] = value
            variants.append(raw)
        for entry in [{"identifier": self.identifiers[0]}, {"identifier": "ForeignTests/Rules/testOther()"},
                      {"identifier": "VeyrandiUITests/@injected"}, {"identifier": "VeyrandiCoreTests/"},
                      {"identifier": "VeyrandiUITests/Class/testOne()\nOther/testInjected()"},
                      {"identifier": self.identifiers[0], "unknown": True}]:
            raw = copy.deepcopy(self.raw)
            raw["values"][0]["enabledTests"].append(entry)
            variants.append(raw)
        for raw in variants:
            with self.subTest(raw=raw):
                result, entries = self.decode(raw)
                self.assertNotEqual(result.returncode, 0)
                self.assertIsNone(entries)


class CacheGuardTests(unittest.TestCase):
    def setUp(self):
        self.temporary = tempfile.TemporaryDirectory()
        self.addCleanup(self.temporary.cleanup)
        self.root = pathlib.Path(self.temporary.name).resolve()
        self.base = self.root / "private"
        self.script = ROOT / "tools/ci-ios.py"
        self.identity = {"repository": "po4yka/veyrandi", "repository_id": "123", "run_id": "456",
                         "attempt": "1", "commit": subprocess.check_output(
                             ["git", "rev-parse", "HEAD"], cwd=ROOT, text=True).strip(), "host": "b" * 64,
                         "sdk": {"xcode": "27B52", "sdk": "27.2", "runtime": "24A434", "arch": "arm64"}}

    def command(self, action, identity=None, base=None, extra=()):
        path = self.root / "identity.json"
        path.write_text(json.dumps(self.identity if identity is None else identity))
        return subprocess.run(["python3", str(self.script), action,
                               "--identity", str(path), "--cache-base", str(self.base if base is None else base), *extra],
                              capture_output=True, text=True)

    def test_private_cache_is_validated_and_only_its_own_run_is_removed(self):
        result = self.command("cache-init")
        self.assertEqual(result.returncode, 0, result.stderr)
        cache = pathlib.Path(json.loads(result.stdout)["cache"])
        self.assertEqual(cache.stat().st_mode & 0o777, 0o700)
        marker = cache / "owner.json"
        self.assertTrue(marker.exists())
        unrelated = self.base / "unrelated"
        unrelated.mkdir()
        (unrelated / "keep").write_text("unrelated")
        check = self.command("cache-check")
        self.assertNotEqual(check.returncode, 0)
        self.assertIn("sealed", check.stderr)
        purge = self.command("cache-purge")
        self.assertEqual(purge.returncode, 0, purge.stderr)
        self.assertFalse(cache.exists())
        self.assertEqual((unrelated / "keep").read_text(), "unrelated")

    def test_recording_changes_reject_reuse_but_allow_own_cleanup(self):
        checkout = self.root / "checkout"
        (checkout / "tools").mkdir(parents=True)
        self.script = checkout / "tools/ci-ios.py"
        self.script.write_bytes((ROOT / "tools/ci-ios.py").read_bytes())
        baseline = checkout / "Baselines/reference.png"
        baseline.parent.mkdir()
        baseline.write_bytes(b"synthetic baseline before explicit recording")
        git_environment = dict(os.environ, GIT_CONFIG_GLOBAL=os.devnull, GIT_CONFIG_NOSYSTEM="1")
        for command in [["git", "init", "-q"], ["git", "add", "."],
                        ["git", "-c", "user.name=Test", "-c", "user.email=test@example.invalid",
                         "-c", "commit.gpgsign=false", "commit", "-qm", "Controlled cache test source"]]:
            subprocess.run(command, cwd=checkout, check=True, capture_output=True, env=git_environment)
        self.identity["commit"] = subprocess.check_output(
            ["git", "rev-parse", "HEAD"], cwd=checkout, text=True).strip()
        result = self.command("cache-init")
        self.assertEqual(result.returncode, 0, result.stderr)
        cache = pathlib.Path(json.loads(result.stdout)["cache"])
        products = cache / "Products"
        products.mkdir()
        (products / "synthetic-product").write_bytes(b"controlled product boundary")
        seal = self.command("cache-seal", extra=["--products", str(products)])
        self.assertEqual(seal.returncode, 0, seal.stderr)
        foreign = self.base / "foreign-run"
        foreign.mkdir()
        (foreign / "keep").write_text("preserve")
        baseline.write_bytes(b"synthetic candidate from explicit recording")
        check = self.command("cache-check")
        self.assertNotEqual(check.returncode, 0)
        self.assertIn("source or dirty index", check.stderr)
        purge = self.command("cache-purge")
        self.assertEqual(purge.returncode, 0, purge.stderr)
        self.assertFalse(cache.exists())
        self.assertEqual(baseline.read_bytes(), b"synthetic candidate from explicit recording")
        self.assertEqual((foreign / "keep").read_text(), "preserve")

    def test_existing_nonprivate_cache_root_and_symlink_ancestors_are_rejected(self):
        self.base.mkdir(mode=0o755)
        self.base.chmod(0o755)
        self.assertEqual(self.base.stat().st_mode & 0o777, 0o755)
        result = self.command("cache-init")
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("private", result.stderr)
        private = self.root / "safe"
        private.mkdir(mode=0o700)
        alias = self.root / "alias"
        alias.symlink_to(private, target_is_directory=True)
        for path in [alias, alias / "child"]:
            with self.subTest(path=path):
                result = self.command("cache-init", base=path)
                self.assertNotEqual(result.returncode, 0)
                self.assertIn("symlink", result.stderr)

    def test_nonprivate_cache_fixture_rejects_permissions_under_both_inherited_umasks(self):
        for mask in (0o077, 0o022):
            with self.subTest(umask=oct(mask)):
                script = (
                    "import os, unittest; "
                    f"os.umask({mask}); "
                    "unittest.main(module='tools.tests.test_ci_ios', "
                    "argv=['unittest', 'CacheGuardTests."
                    "test_existing_nonprivate_cache_root_and_symlink_ancestors_are_rejected'])"
                )
                result = subprocess.run(
                    [sys.executable, "-c", script], cwd=ROOT,
                    capture_output=True, text=True, timeout=30)
                self.assertEqual(result.returncode, 0, result.stdout + result.stderr)

    def test_missing_current_attempt_has_an_actionable_rerun_all_instruction(self):
        result = self.command("cache-init")
        self.assertEqual(result.returncode, 0, result.stderr)
        changed = {**self.identity, "attempt": "2"}
        response = self.command("cache-check", identity=changed)
        self.assertNotEqual(response.returncode, 0)
        self.assertIn("Re-run all jobs", response.stderr)

    def test_changed_owner_host_sdk_and_source_cannot_use_or_purge_the_cache(self):
        result = self.command("cache-init")
        self.assertEqual(result.returncode, 0, result.stderr)
        cache = pathlib.Path(json.loads(result.stdout)["cache"])
        for key, value in [("host", "c" * 64), ("sdk", {**self.identity["sdk"], "xcode": "other"})]:
            changed = {**self.identity, key: value}
            for action in ["cache-check", "cache-purge"]:
                with self.subTest(action=action, key=key):
                    response = self.command(action, identity=changed)
                    self.assertNotEqual(response.returncode, 0)
                    self.assertTrue(cache.exists())
        marker = json.loads((cache / "owner.json").read_text())
        self.assertEqual(marker["source"]["root"], str(ROOT))
        marker["source"]["root"] = str(ROOT.parent / "another-checkout")
        (cache / "owner.json").write_text(json.dumps(marker))
        response = self.command("cache-check")
        self.assertNotEqual(response.returncode, 0)
        self.assertIn("source or dirty index", response.stderr)
        marker["source"]["root"] = str(ROOT)
        marker["source"]["index"] = "0" * 64
        (cache / "owner.json").write_text(json.dumps(marker))
        response = self.command("cache-check")
        self.assertNotEqual(response.returncode, 0)
        self.assertIn("source or dirty index", response.stderr)
        marker["uid"] = os.getuid() + 1
        (cache / "owner.json").write_text(json.dumps(marker))
        response = self.command("cache-purge")
        self.assertNotEqual(response.returncode, 0)
        self.assertTrue(cache.exists())

    def test_product_seal_accepts_internal_framework_links_and_detects_changed_bytes(self):
        result = self.command("cache-init")
        self.assertEqual(result.returncode, 0, result.stderr)
        cache = pathlib.Path(json.loads(result.stdout)["cache"])
        products = cache / "DerivedData/Build/Products"
        framework = products / "Example.framework"
        (framework / "Versions/A").mkdir(parents=True)
        binary = framework / "Versions/A/Example"
        binary.write_bytes(b"controlled signed-product boundary bytes")
        (framework / "Versions/Current").symlink_to("A", target_is_directory=True)
        (framework / "Example").symlink_to("Versions/Current/Example")
        (products / "Veyrandi.xctestrun").write_text("controlled metadata, not SDK proof")
        seal = self.command("cache-seal", extra=["--products", str(products)])
        self.assertEqual(seal.returncode, 0, seal.stderr)
        self.assertEqual(self.command("cache-check").returncode, 0)
        binary.write_bytes(b"changed")
        changed = self.command("cache-check")
        self.assertNotEqual(changed.returncode, 0)
        self.assertIn("product", changed.stderr)

    def test_product_link_to_another_session_is_rejected(self):
        result = self.command("cache-init")
        self.assertEqual(result.returncode, 0, result.stderr)
        cache = pathlib.Path(json.loads(result.stdout)["cache"])
        products = cache / "Products"
        products.mkdir()
        other = self.root / "foreign-product"
        other.write_text("preserve")
        (products / "leak").symlink_to(other)
        seal = self.command("cache-seal", extra=["--products", str(products)])
        self.assertNotEqual(seal.returncode, 0)
        self.assertIn("internal", seal.stderr)
        self.assertEqual(other.read_text(), "preserve")


class AggregateTests(unittest.TestCase):
    def setUp(self):
        self.temporary = tempfile.TemporaryDirectory()
        self.addCleanup(self.temporary.cleanup)
        self.root = pathlib.Path(self.temporary.name)
        self.entries = inventory(*(f"Class{n}/testMethod()" for n in range(8)))
        self.unit_bundles = ["Veyrandi" + name + "Tests" for name in [
            "Core", "Motion", "Typography", "Card", "Shell", "Application", "Integrations", "Persistence"]]
        self.entries += [{"bundle": name, "identifier": "Rules/testRule()"} for name in self.unit_bundles]
        for name in ["VeyrandiE2ETests", "VeyrandiSnapshotTests"]:
            self.entries.append({"bundle": name, "identifier": "Content/testOriginal()"})
        from tools.tests.test_test_lanes import IPAD_CASES
        self.entries += inventory(*IPAD_CASES)
        self.path = self.root / "inventory.json"
        self.path.write_text(json.dumps(self.entries))
        self.output = self.root / "plan"

    def invoke(self, *arguments):
        return subprocess.run(["python3", str(ROOT / "tools/ci-ios.py"), *map(str, arguments)],
                              capture_output=True, text=True)

    def make_results(self):
        result = self.invoke("plan", self.path, self.output)
        self.assertEqual(result.returncode, 0, result.stderr)
        plan = json.loads((self.output / "plan.json").read_text())
        results = self.root / "results"
        results.mkdir()
        jobs = {item["id"]: item["inventory"] for item in plan["batches"]} | plan["lanes"]
        for name, entries in jobs.items():
            bundles = {}
            for entry in entries:
                bundles.setdefault(entry["bundle"], []).append(entry)
            nodes = [{"nodeType": "UI test bundle" if bundle in ["VeyrandiUITests", "VeyrandiE2ETests"]
                      else "Unit test bundle", "name": bundle, "children": tree(values)["testNodes"][0]["children"]}
                     for bundle, values in bundles.items()]
            value = {"id": name, "exit_code": 0, "tests": {"testNodes": nodes},
                     "summary": normal_summary(totalTestCount=len(entries), passedTests=len(entries))}
            (results / (name + ".json")).write_text(json.dumps(value))
        return results

    def test_every_discovered_leaf_and_all_complete_lanes_are_required(self):
        results = self.make_results()
        result = self.invoke("aggregate", self.output / "plan.json", results)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(len(list(results.glob("*.json"))), 12)

    def test_missing_shard_cannot_pass(self):
        results = self.make_results()
        (results / "ui-0.json").unlink()
        result = self.invoke("aggregate", self.output / "plan.json", results)
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("result inventory", result.stderr)


    def test_failed_command_and_foreign_case_cannot_hide_in_green_summaries(self):
        results = self.make_results()
        path = results / "ui-0.json"
        original = json.loads(path.read_text())
        changed = copy.deepcopy(original)
        changed["exit_code"] = 65
        path.write_text(json.dumps(changed))
        self.assertNotEqual(self.invoke("aggregate", self.output / "plan.json", results).returncode, 0)
        changed = copy.deepcopy(original)
        changed["tests"]["testNodes"][0]["children"][0]["nodeIdentifier"] = "Other/testUnexpected()"
        path.write_text(json.dumps(changed))
        self.assertNotEqual(self.invoke("aggregate", self.output / "plan.json", results).returncode, 0)

    def test_the_hosted_lanes_need_no_ui_batch_but_cannot_take_only_some(self):
        spec = importlib.util.spec_from_file_location("ci_hosted_lanes", ROOT / "tools/ci-ios.py")
        module = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(module)
        results = self.make_results()
        plan = json.loads((self.output / "plan.json").read_text())
        hosted = ("unit", "snapshot")
        for name in [batch["id"] for batch in plan["batches"]] + ["e2e", "ipad"]:
            (results / (name + ".json")).unlink()
        self.assertEqual(module.aggregate(plan, results, hosted), (2, sum(len(plan["lanes"][name]) for name in hosted)))
        for lanes in ((), hosted + ("unit",)):
            with self.assertRaisesRegex(ValueError, "distinct known lanes"):
                module.aggregate(plan, results, lanes)
        with self.assertRaisesRegex(ValueError, "all UI batches or none"):
            module.aggregate(plan, results, hosted + ("ui-0",))
        with self.assertRaisesRegex(ValueError, "known lanes"):
            module.aggregate(plan, results, hosted + ("other",))
        (results / "snapshot.json").unlink()
        with self.assertRaisesRegex(ValueError, "result inventory"):
            module.aggregate(plan, results, hosted)

    def test_missing_unit_bundle_is_rejected(self):
        result = self.invoke("plan", self.path, self.output)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.path.write_text(json.dumps([entry for entry in self.entries if entry["bundle"] != "VeyrandiPersistenceTests"]))
        bad = self.invoke("plan", self.path, self.root / "bad")
        self.assertNotEqual(bad.returncode, 0)
        self.assertIn("eleven", bad.stderr)

    def test_duplicate_result_cannot_replace_or_add_an_execution(self):
        results = self.make_results()
        (results / "duplicate.json").write_bytes((results / "ui-0.json").read_bytes())
        result = self.invoke("aggregate", self.output / "plan.json", results)
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("result inventory", result.stderr)


class ExecutionConfigurationTests(unittest.TestCase):
    def setUp(self):
        self.temporary = tempfile.TemporaryDirectory()
        self.addCleanup(self.temporary.cleanup)
        self.root = pathlib.Path(self.temporary.name).resolve()
        self.products = self.root / "shared Products"
        self.products.mkdir(mode=0o700)
        self.child = self.root / "child"
        self.child.mkdir(mode=0o700)
        self.output = self.child / "run.xctestrun"
        self.artifacts = self.child / "snapshot-diffs"
        self.master = self.products / "master.xctestrun"
        self.configuration = {"__xctestrun_metadata__": {"FormatVersion": 1, "ContainerInfo": {"SchemeName": "Veyrandi"}}}
        for name in ["Core", "Motion", "Typography", "Card", "Shell", "Application", "Integrations", "Persistence", "UI", "E2E", "Snapshot"]:
            bundle = "Veyrandi" + name + "Tests"
            self.configuration[bundle] = {
                "EnvironmentVariables": {"SNAPSHOT_ARTIFACTS": "", "VEYRANDI_RECORD_SNAPSHOTS": "",
                                         "VEYRANDI_SNAPSHOT_PROFILE": "", "UNCHANGED": "keep"},
                "TestHostPath": "__TESTROOT__/Debug-iphonesimulator/Host.app",
                "DependentProductPaths": ["__TESTROOT__/Debug-iphonesimulator/Rules.xctest"],
                "TestingEnvironmentVariables": {"DYLD_FRAMEWORK_PATH": "__TESTROOT__/Debug-iphonesimulator"},
                "TestTimeoutsEnabled": False,
            }
        self.master.write_bytes(plistlib.dumps(self.configuration))

    def configure(self, lane="snapshot", profile="xcode27.1-ios27.0", output=None, artifacts=None):
        arguments = ["python3", str(ROOT / "tools/ci-ios.py"), "configure-run", "--master", str(self.master),
                     "--output", str(self.output if output is None else output),
                     "--artifacts", str(self.artifacts if artifacts is None else artifacts), "--lane", lane]
        if profile is not None:
            arguments += ["--profile", profile]
        return subprocess.run(arguments, capture_output=True, text=True)

    def test_complete_configuration_roundtrip_preserves_master_and_unrelated_values(self):
        original = self.master.read_bytes()
        result = self.configure()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(self.master.read_bytes(), original)
        actual = plistlib.loads(self.output.read_bytes())
        expected = copy.deepcopy(self.configuration)
        for name, target in expected.items():
            if name.startswith("__"):
                continue
            env = target["EnvironmentVariables"]
            env.update(SNAPSHOT_ARTIFACTS=str(self.artifacts), VEYRANDI_RECORD_SNAPSHOTS="0",
                       VEYRANDI_SNAPSHOT_PROFILE="xcode27.1-ios27.0")
            target["TestHostPath"] = str(self.products) + "/Debug-iphonesimulator/Host.app"
            target["DependentProductPaths"] = [str(self.products) + "/Debug-iphonesimulator/Rules.xctest"]
            target["TestingEnvironmentVariables"]["DYLD_FRAMEWORK_PATH"] = str(self.products) + "/Debug-iphonesimulator"
        self.assertEqual(actual, expected)

    def test_native_ipad_needs_no_phone_snapshot_profile(self):
        result = self.configure(lane="ipad", profile=None)
        self.assertEqual(result.returncode, 0, result.stderr)
        x = plistlib.loads(self.output.read_bytes())
        self.assertEqual(x["VeyrandiUITests"]["EnvironmentVariables"]["VEYRANDI_SNAPSHOT_PROFILE"], "")

    def test_snapshot_requires_its_registered_profile(self):
        for profile in [None, "unsupported"]:
            result = self.configure(profile=profile)
            self.assertNotEqual(result.returncode, 0)
            self.assertIn("profile", result.stderr)
            self.assertFalse(self.output.exists())

    def test_unknown_format_and_shared_or_unrelated_outputs_are_rejected(self):
        for output, artifacts in [(self.products / "copy.xctestrun", self.artifacts),
                                  (self.output, self.products / "artifacts"),
                                  (self.output, self.root / "unrelated")]:
            result = self.configure(output=output, artifacts=artifacts)
            self.assertNotEqual(result.returncode, 0)
            self.assertFalse(self.output.exists())
        self.configuration["__xctestrun_metadata__"]["FormatVersion"] = 2
        self.master.write_bytes(plistlib.dumps(self.configuration))
        result = self.configure()
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("format", result.stderr)



class SimulatorOwnershipTests(unittest.TestCase):
    """Controlled process transport only; no Simulator or appearance acceptance."""

    def setUp(self):
        self.temporary = tempfile.TemporaryDirectory()
        self.addCleanup(self.temporary.cleanup)
        self.root = pathlib.Path(self.temporary.name).resolve()
        self.device = str(uuid.uuid4()).upper()
        lock = pathlib.Path("/tmp") / f"veyrandi-simulator-{os.getuid()}-{self.device}.lock"
        self.addCleanup(lambda: lock.unlink(missing_ok=True))
        self.calls = self.root / "calls.jsonl"
        binary = self.root / "bin"
        binary.mkdir()
        command = binary / "xcrun"
        command.write_text(
            "#!/usr/bin/env python3\n"
            "import json,os,pathlib,sys\n"
            "a=sys.argv[1:]\n"
            "with open(os.environ['CI_CONTROL_CALLS'],'a') as f: f.write(json.dumps(a)+'\\n')\n"
            "if a[:3]==['simctl','list','runtimes']:\n"
            " print(json.dumps({'runtimes':[{'identifier':'com.apple.CoreSimulator.SimRuntime.iOS-27-0',"
            "'version':'27.0','buildversion':os.environ.get('CI_CONTROL_BUILD','24A434'),'isAvailable':True,"
            "'supportedDeviceTypes':[{'identifier':os.environ.get('CI_CONTROL_DEVICE_TYPE','com.apple.CoreSimulator.SimDeviceType.iPhone-17')}]}]}))\n"
            "elif a[:3]==['simctl','list','devices']:\n"
            " state=pathlib.Path(os.environ['CI_CONTROL_DEVICE_STATE'])\n"
            " entries=[{'udid':'foreign-device','name':'Veyrandi CI foreign','state':'Booted'}]\n"
            " if state.exists(): entries.append(json.loads(state.read_text()))\n"
            " print(json.dumps({'devices':{'com.apple.CoreSimulator.SimRuntime.iOS-27-0':entries}}))\n"
            "elif a[:2]==['simctl','create']:\n"
            " pathlib.Path(os.environ['CI_CONTROL_DEVICE_STATE']).write_text(json.dumps({'udid':os.environ['CI_CONTROL_DEVICE'],"
            "'name':a[2],'state':'Shutdown','deviceTypeIdentifier':a[3]}))\n"
            " print(os.environ['CI_CONTROL_DEVICE'])\n"
            "elif a[:2] in (['simctl','boot'],['simctl','shutdown']):\n"
            " state=pathlib.Path(os.environ['CI_CONTROL_DEVICE_STATE']); value=json.loads(state.read_text())\n"
            " value['state']='Booted' if a[1]=='boot' else 'Shutdown'; state.write_text(json.dumps(value))\n"
            "elif a[:2]==['simctl','delete']:\n"
            " if os.environ.get('CI_CONTROL_DELETE_FAILURE'): print('controlled delete failure'); sys.exit(7)\n"
            " pathlib.Path(os.environ['CI_CONTROL_DEVICE_STATE']).unlink()\n"
            "elif a[:2]==['simctl','ui'] and len(a)==4:\n"
            " print(os.environ.get('CI_CONTROL_GETTER',pathlib.Path(os.environ['CI_CONTROL_STATE']).read_text()))\n"
            "elif a[:2]==['simctl','ui']:\n"
            " pathlib.Path(os.environ['CI_CONTROL_STATE']).write_text(a[4])\n"
            "elif a[:2]==['simctl','io']: pathlib.Path(a[4]).write_bytes(b'controlled capture')\n"
        )
        command.chmod(0o755)
        self.environment = dict(PATH=str(binary) + os.pathsep + os.environ["PATH"], BUILD_GATE_HELD="1", BUILD_GATE_SLOT="1",
                                CI_CONTROL_DEVICE=self.device, CI_CONTROL_CALLS=str(self.calls),
                                CI_CONTROL_DEVICE_STATE=str(self.root / "device-state.json"),
                                CI_CONTROL_STATE=str(self.root / "appearance"))
        self.identity = {"repository": "po4yka/veyrandi", "repository_id": "123", "run_id": "456",
                         "attempt": "1", "commit": "a" * 40, "host": "b" * 64,
                         "sdk": {"xcode": "27B52", "sdk": "27.2", "runtime": "24A434", "arch": "arm64"}}
        spec = importlib.util.spec_from_file_location("controlled_ci_ios", ROOT / "tools/ci-ios.py")
        self.module = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(self.module)

    def recorded(self):
        return [json.loads(line) for line in self.calls.read_text().splitlines()]

    def test_cancellation_after_create_receipt_cleans_only_the_new_device(self):
        command = self.module.OwnedSimulator.command
        def interrupt_after_receipt(simulator, *arguments, **kwargs):
            value = command(simulator, *arguments, **kwargs)
            if arguments[0] == "create":
                os.kill(os.getpid(), signal.SIGTERM)
            return value
        previous = signal.signal(signal.SIGTERM, self.module.cancel)
        try:
            with patch.dict(os.environ, self.environment), \
                 patch.object(self.module.OwnedSimulator, "command", interrupt_after_receipt):
                with self.assertRaises(self.module.CIInterrupted) as cancellation:
                    with self.module.OwnedSimulator(self.identity, self.root / "output", "ui-0"):
                        self.fail("Cancelled creation cannot enter the native body.")
                self.assertEqual(cancellation.exception.code, 143)
            self.assertFalse((self.root / "device-state.json").exists(), "Cancellation after create cannot leave an owned device.")
            self.assertEqual(self.recorded()[-1], ["simctl", "delete", self.device])
            self.assertFalse(any("foreign-device" in entry for entry in self.recorded()))
        finally:
            signal.signal(signal.SIGTERM, previous)

    def test_deadline_after_create_receipt_saves_and_removes_only_the_new_device(self):
        command = self.module.OwnedSimulator.command
        def expire_after_receipt(simulator, *arguments, **kwargs):
            value = command(simulator, *arguments, **kwargs)
            if arguments[0] == "create":
                os.kill(os.getpid(), signal.SIGALRM)
            return value
        with patch.dict(os.environ, self.environment), \
             patch.object(self.module.OwnedSimulator, "command", expire_after_receipt):
            with self.assertRaises(subprocess.TimeoutExpired):
                with self.module.admitted_phase("native"):
                    with self.module.OwnedSimulator(self.identity, self.root / "deadline", "ui-0"):
                        self.fail("Expired creation cannot enter the native body.")
        owner = json.loads((self.root / "deadline/device.json").read_text())
        self.assertEqual(owner["device"], self.device)
        self.assertTrue(owner["device_deleted"])
        self.assertFalse(owner["lease_held"])
        self.assertEqual(self.recorded()[-1], ["simctl", "delete", self.device])
        self.assertFalse(any(entry[:2] in (["simctl", "boot"], ["simctl", "shutdown"]) for entry in self.recorded()))
        self.assertFalse(any("foreign-device" in entry for entry in self.recorded()))

    def test_deadline_during_cleanup_finishes_exact_delete_without_masking_cancellation(self):
        command = self.module.OwnedSimulator.command
        def expire_during_shutdown(simulator, *arguments, **kwargs):
            value = command(simulator, *arguments, **kwargs)
            if arguments[0] == "shutdown": os.kill(os.getpid(), signal.SIGALRM)
            return value
        for cancelled in (False, True):
            with self.subTest(cancelled=cancelled):
                self.calls.unlink(missing_ok=True)
                output = self.root / ("cancel-cleanup" if cancelled else "deadline-cleanup")
                with patch.dict(os.environ, self.environment), \
                     patch.object(self.module.OwnedSimulator, "command", expire_during_shutdown):
                    with self.assertRaises(self.module.CIInterrupted if cancelled else subprocess.TimeoutExpired) as error:
                        with self.module.admitted_phase("native"):
                            with self.module.OwnedSimulator(self.identity, output, "ui-0"):
                                if cancelled: raise self.module.CIInterrupted(signal.SIGTERM)
                if cancelled: self.assertEqual(error.exception.code, 143)
                owner = json.loads((output / "device.json").read_text())
                self.assertTrue(owner["device_deleted"])
                self.assertFalse(owner["lease_held"])
                self.assertEqual(self.recorded()[-1], ["simctl", "delete", self.device])
                self.assertFalse(any("foreign-device" in entry for entry in self.recorded()))

    def test_owned_phone_runs_one_cycle_and_cleans_only_its_exact_uuid(self):
        with patch.dict(os.environ, self.environment):
            with self.module.OwnedSimulator(self.identity, self.root / "output", "ui-0") as simulator:
                self.assertEqual(simulator.device, self.device)
        calls = self.recorded()
        self.assertEqual([entry for entry in calls if entry[:2] == ["simctl", "ui"]], [
            ["simctl", "ui", self.device, "appearance", "dark"], ["simctl", "ui", self.device, "appearance"],
            ["simctl", "ui", self.device, "appearance", "light"], ["simctl", "ui", self.device, "appearance"],
        ])
        self.assertEqual(calls[-2:], [["simctl", "shutdown", self.device], ["simctl", "delete", self.device]])
        owner = json.loads((self.root / "output/device.json").read_text())
        self.assertFalse(owner["lease_held"])
        self.assertTrue(owner["device_deleted"])
        self.assertEqual(owner["identity"], self.identity)
        self.assertFalse(any("foreign-device" in entry for entry in calls))
        self.assertEqual(len(list((self.root / "output").glob("preflight-phone-appearance-*.png"))), 2)

    def test_preflight_failure_and_cancellation_still_release_only_the_owned_device(self):
        for getter in ("unknown", None):
            with self.subTest(getter=getter):
                self.calls.unlink(missing_ok=True)
                output = self.root / ("bad-getter" if getter else "cancelled")
                environment = self.environment | ({"CI_CONTROL_GETTER": getter} if getter else {})
                with patch.dict(os.environ, environment):
                    with self.assertRaises(ValueError if getter else KeyboardInterrupt):
                        with self.module.OwnedSimulator(self.identity, output, "ui-1"):
                            raise KeyboardInterrupt()
                self.assertEqual(self.recorded()[-2:], [
                    ["simctl", "shutdown", self.device], ["simctl", "delete", self.device]])
                owner = json.loads((output / "device.json").read_text())
                self.assertFalse(owner["lease_held"])
                self.assertTrue(owner["device_deleted"])

    def test_missing_fixed_runtime_fails_before_creation(self):
        with patch.dict(os.environ, self.environment | {"CI_CONTROL_BUILD": "foreign"}):
            with self.assertRaisesRegex(ValueError, "runtime"):
                with self.module.OwnedSimulator(self.identity, self.root / "output", "ui-0"):
                    self.fail("Unavailable runtime must not execute work")
        self.assertFalse(any(entry[:2] == ["simctl", "create"] for entry in self.recorded()))

    def test_duo_only_runtime_cannot_replace_reference_device(self):
        with patch.dict(os.environ, self.environment | {
            "CI_CONTROL_DEVICE_TYPE": "com.apple.CoreSimulator.SimDeviceType.iPhone-Duo",
        }):
            with self.assertRaisesRegex(ValueError, "Required device type"):
                with self.module.OwnedSimulator(self.identity, self.root / "output", "ui-0"):
                    self.fail("A Duo-only runtime must not execute reference-phone work")
        self.assertFalse(any(entry[:2] == ["simctl", "create"] for entry in self.recorded()))

    def test_ownership_save_and_lease_errors_still_remove_only_the_freshly_created_device(self):
        original_open = self.module.os.open
        def deny_lease(path, *args, **kwargs):
            if str(path).startswith("/tmp/veyrandi-simulator-"):
                raise PermissionError("controlled lease open failure")
            return original_open(path, *args, **kwargs)
        failures = [
            patch.object(self.module, "write_json", side_effect=OSError("controlled owner save failure")),
            patch.object(self.module.os, "open", side_effect=deny_lease),
            patch.object(self.module.fcntl, "flock", side_effect=PermissionError("controlled lease acquisition failure")),
        ]
        for index, failure in enumerate(failures):
            with self.subTest(boundary=index):
                self.calls.unlink(missing_ok=True)
                with patch.dict(os.environ, self.environment), failure:
                    with self.assertRaises(OSError):
                        with self.module.OwnedSimulator(self.identity, self.root / str(index), "ui-0"):
                            self.fail("Failed ownership must not execute native work")
                self.assertEqual(self.recorded()[-1], ["simctl", "delete", self.device])
                self.assertFalse(any(entry[:2] == ["simctl", "shutdown"] for entry in self.recorded()))
                self.assertFalse(any("foreign-device" in entry for entry in self.recorded()))

    def test_cleanup_checks_each_logical_lane_even_after_an_invalid_receipt(self):
        visited = []
        def recover(_identity, lane):
            visited.append(lane)
            if lane == "ui-0":
                raise ValueError("untrusted owner")
        with patch.object(self.module, "cleanup_lane_device", side_effect=recover):
            with self.assertRaisesRegex(ValueError, "ui-0: untrusted owner"):
                self.module.cleanup_device(self.identity)
        self.assertEqual(visited, ["prepare", *self.module.NATIVE_LANES])

    def test_failed_delete_remains_recorded_and_explicit_owned_recovery_removes_the_device(self):
        output = self.root / ".local-output/ci-device-ui-0"
        with patch.object(self.module, "ROOT", self.root), patch.dict(os.environ, self.environment):
            with patch.dict(os.environ, {"CI_CONTROL_DELETE_FAILURE": "1"}):
                with self.assertRaisesRegex(ValueError, "delete"):
                    with self.module.OwnedSimulator(self.identity, output, "ui-0"):
                        pass
            first = json.loads((output / "device.json").read_text())
            self.assertNotIn("released", first, "Lease release must not claim that the device was deleted")
            self.assertFalse(first["device_deleted"])
            self.assertFalse(first["lease_held"])
            self.assertTrue(first["cleanup_errors"])
            self.module.cleanup_device(self.identity)
            owner = json.loads((output / "device.json").read_text())
        self.assertTrue(owner["device_deleted"])
        self.assertFalse(owner["lease_held"])
        self.assertEqual(len(owner["cleanup_attempts"]), 2)
        self.assertEqual(owner["cleanup_attempts"][0], first["cleanup_attempts"][0])
        self.assertEqual(owner["cleanup_errors"], first["cleanup_errors"])
        # The first cleanup already shut down this exact device; recovery must only delete it.
        calls = self.recorded()
        self.assertEqual(sum(entry[:2] == ["simctl", "shutdown"] for entry in calls), 1)
        self.assertEqual(sum(entry == ["simctl", "delete", self.device] for entry in calls), 2)
        self.assertFalse(any("foreign-device" in entry for entry in calls))


class AdmittedPhaseTests(unittest.TestCase):
    """Real short processes and controlled native transport do not grant SDK credit."""

    def setUp(self):
        environment = patch.dict(os.environ, BUILD_GATE_HELD="1", BUILD_GATE_SLOT="1")
        environment.start(); self.addCleanup(environment.stop)
        previous = {number: signal.getsignal(number) for number in (signal.SIGINT, signal.SIGTERM)}
        self.addCleanup(lambda: [signal.signal(number, handler) for number, handler in previous.items()])
        spec = importlib.util.spec_from_file_location("ci_admitted_phase", ROOT / "tools/ci-ios.py")
        self.module = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(self.module)

    def test_public_phase_accepts_held_marker_without_slot_and_preserves_child_status(self):
        environment = dict(os.environ, BUILD_GATE_HELD="1")
        environment.pop("BUILD_GATE_SLOT", None)
        for phase, status in (("source", 0), ("release", 17), ("semantic", 0)):
            with self.subTest(phase=phase, status=status):
                command = [sys.executable, str(ROOT / "tools/ci-ios.py"), "run-phase", "--phase", phase,
                           "--", sys.executable, "-c", f"import sys; print('controlled phase'); sys.exit({status})"]
                result = subprocess.run(command, env=environment, capture_output=True, text=True)
                self.assertEqual(result.returncode, status, result.stderr)
                self.assertIn("controlled phase", result.stdout)

    def test_public_phase_rejects_invalid_held_marker_before_child_launch(self):
        with tempfile.TemporaryDirectory() as directory:
            receipt = pathlib.Path(directory) / "child-started"
            command = [sys.executable, str(ROOT / "tools/ci-ios.py"), "run-phase", "--phase", "source", "--",
                       sys.executable, "-c", "import pathlib, sys; pathlib.Path(sys.argv[1]).touch()", str(receipt)]
            for marker in (None, "", "0", "true", "01"):
                for slot in (None, "1"):
                    with self.subTest(marker=marker, slot=slot):
                        environment = {key: value for key, value in os.environ.items()
                                       if key not in ("BUILD_GATE_HELD", "BUILD_GATE_SLOT", "GITHUB_ACTIONS")}
                        if marker is not None:
                            environment["BUILD_GATE_HELD"] = marker
                        if slot is not None:
                            environment["BUILD_GATE_SLOT"] = slot
                        result = subprocess.run(command, env=environment, capture_output=True, text=True)
                        self.assertNotEqual(result.returncode, 0)
                        self.assertIn("gate", result.stderr)
                        self.assertFalse(receipt.exists(), "Rejected admission must not launch the child.")

    @contextlib.contextmanager
    def child_exited_before_observation(self):
        original = self.module.subprocess.Popen
        children = []
        def spawn(*args, **kwargs):
            child = original(*args, **kwargs)
            if kwargs.get("start_new_session"):
                children.append(child)
                deadline = time.monotonic() + 3
                while True:
                    snapshot = subprocess.run(
                        ["ps", "-p", str(child.pid), "-o", "pid=,ppid=,pgid=,uid=,stat="],
                        capture_output=True, text=True, timeout=1, check=True,
                        env=dict(os.environ, COMMAND_MODE="unix2003"))
                    fields = snapshot.stdout.split()
                    self.assertEqual(list(map(int, fields[:4])),
                                     [child.pid, os.getpid(), child.pid, os.geteuid()])
                    self.assertIsNone(child.returncode, "Fixture arrangement must not reap the leader.")
                    if fields[4].startswith("Z"):
                        break
                    self.assertLess(time.monotonic(), deadline, "The finite owned child must exit before observation.")
                    time.sleep(0.005)
            return child
        try:
            with patch.object(self.module.subprocess, "Popen", side_effect=spawn):
                yield children
        finally:
            for child in children:
                if child.returncode is None:
                    child.kill()
                    child.wait(timeout=3)

    def test_already_exited_direct_children_preserve_status_without_group_signals(self):
        for code in (0, 7):
            with self.subTest(status=code), self.child_exited_before_observation() as children:
                with patch.object(self.module.os, "killpg", side_effect=AssertionError("No live owned member")) as group_signal:
                    actual = self.module.owned_command(["/bin/sh", "-c", f"exit {code}"],
                                                      stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=2)
                self.assertEqual(actual, code)
                self.assertEqual(children[0].returncode, code)
                group_signal.assert_not_called()

    def test_already_exited_leader_still_cleans_live_owned_descendants(self):
        unrelated = subprocess.Popen([sys.executable, "-c", "import time; time.sleep(30)"], start_new_session=True)
        try:
            with tempfile.TemporaryDirectory() as directory:
                receipt = pathlib.Path(directory) / "late-observer-descendant"
                try:
                    with self.child_exited_before_observation() as children:
                        actual = self.module.owned_command(self.lingering_command(receipt), timeout=3,
                                                          stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
                    self.assertEqual(actual, 0)
                    self.assertEqual(children[0].returncode, 0)
                    observed = subprocess.run(["ps", "-p", str(json.loads(receipt.read_text())["pid"]), "-o", "stat="],
                                              capture_output=True, text=True, timeout=3)
                    self.assertTrue(observed.returncode != 0 or observed.stdout.lstrip().startswith("Z"))
                    self.assertIsNone(unrelated.poll(), "Late observation must preserve an unrelated live fixture.")
                finally:
                    self.reap_lingering_fixture(receipt)
        finally:
            unrelated.terminate(); unrelated.wait(timeout=3)

    def observation_error_queue(self, *, identity=0, filter_value=None, note_exit=True, error=errno.ESRCH):
        class Queue:
            def control(_queue, events, _count, _timeout):
                event = events[0]
                return [self.module.select.kevent(
                    event.ident + identity,
                    filter=event.filter if filter_value is None else filter_value,
                    flags=self.module.select.KQ_EV_ERROR,
                    fflags=self.module.select.KQ_NOTE_EXIT if note_exit else 0, data=error)]
            def close(_queue):
                pass
        return Queue()

    def test_late_exit_proof_rejects_live_foreign_missing_and_unavailable_metadata(self):
        original = self.module.subprocess.run
        for kind in ("live", "missing", "duplicate", "malformed", "foreign-parent", "foreign-user",
                     "wrong-pid", "wrong-group", "unknown-state", "denied", "timeout"):
            with self.subTest(kind=kind):
                proofs = []
                def metadata(command, *, kind=kind, proofs=proofs, **kwargs):
                    if command[:2] != ["ps", "-p"]:
                        return original(command, **kwargs)
                    proofs.append(command)
                    self.assertEqual(kwargs["timeout"], 1)
                    self.assertEqual(kwargs["env"]["COMMAND_MODE"], "unix2003")
                    pid = int(command[2]); fields = [pid, os.getpid(), pid, os.geteuid(), "Z"]
                    if kind == "denied": raise PermissionError("controlled direct-child proof denial")
                    if kind == "timeout": raise subprocess.TimeoutExpired(command, 1)
                    if kind == "live": fields[-1] = "S"
                    if kind == "foreign-parent": fields[1] += 1
                    if kind == "foreign-user": fields[3] += 1
                    if kind == "wrong-pid": fields[0] += 1
                    if kind == "wrong-group": fields[2] += 1
                    if kind == "unknown-state": fields[-1] = "Q"
                    row = " ".join(map(str, fields))
                    rows = {"missing": "", "duplicate": row + "\n" + row, "malformed": "unparseable"}
                    return subprocess.CompletedProcess(command, 0, rows.get(kind, row), "")
                with patch.object(self.module.select, "kqueue", return_value=self.observation_error_queue()), \
                     patch.object(self.module.subprocess, "run", side_effect=metadata):
                    expected = subprocess.TimeoutExpired if kind == "timeout" else ProcessLookupError
                    with self.assertRaises(expected) as error:
                        self.module.owned_command([sys.executable, "-c", "import time; time.sleep(30)"], timeout=2,
                                                  stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
                if kind != "timeout": self.assertEqual(error.exception.errno, errno.ESRCH)
                self.assertEqual(len(proofs), 1, "Only one bounded exact direct-child proof is permitted.")
                if kind not in ("live", "timeout"):
                    self.assertIn("Late-exit proof failed", " ".join(getattr(error.exception, "__notes__", [])))

    def test_late_exit_proof_preserves_admitted_deadline_and_signal_cancellation(self):
        original_run = self.module.subprocess.run
        original_spawn = self.module.subprocess.Popen
        original_timer = self.module.signal.setitimer
        for boundary in ("deadline", "signal"):
            with self.subTest(boundary=boundary):
                children = []; proofs = []; initial_arms = []
                def spawn(*args, children=children, **kwargs):
                    child = original_spawn(*args, **kwargs)
                    if kwargs.get("start_new_session"): children.append(child)
                    return child
                def timer(which, seconds, *args, initial_arms=initial_arms):
                    # Arm at the proof boundary; process creation must not consume the test's 30 ms.
                    if which == signal.ITIMER_REAL and seconds > 0 and not initial_arms:
                        initial_arms.append((which, seconds, args))
                        return (0.0, 0.0)
                    return original_timer(which, seconds, *args)
                def metadata(command, *, proofs=proofs, boundary=boundary, **kwargs):
                    if command[:2] == ["ps", "-p"]:
                        proofs.append(command)
                        if boundary == "deadline": original_timer(signal.ITIMER_REAL, self.module.PHASE_SECONDS["native"])
                        else: os.kill(os.getpid(), signal.SIGTERM)
                        time.sleep(0.1)
                    return original_run(command, **kwargs)
                previous = signal.signal(signal.SIGTERM, self.module.cancel)
                try:
                    with patch.object(self.module.select, "kqueue", return_value=self.observation_error_queue()), \
                         patch.object(self.module.subprocess, "Popen", side_effect=spawn), \
                         patch.object(self.module.subprocess, "run", side_effect=metadata), \
                         patch.object(self.module.signal, "setitimer", side_effect=timer), \
                         patch.dict(self.module.PHASE_SECONDS, native=0.03):
                        expected = subprocess.TimeoutExpired if boundary == "deadline" else self.module.CIInterrupted
                        with self.assertRaises(expected) as error:
                            with self.module.admitted_phase("native"):
                                self.module.owned_command([sys.executable, "-c", "import time; time.sleep(30)"],
                                                          stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
                    if boundary == "deadline": self.assertEqual(error.exception.cmd, "admitted native execution")
                    else: self.assertEqual(error.exception.code, 143)
                    self.assertEqual(initial_arms, [(signal.ITIMER_REAL, 0.03, ())])
                    self.assertEqual(len(proofs), 1, "Cancellation must occur inside the exact late-exit proof.")
                    self.assertEqual(len(children), 1)
                    self.assertIsNotNone(children[0].returncode, "Interrupted observation must still reap its child.")
                finally:
                    signal.signal(signal.SIGTERM, previous)
                    for child in children:
                        if child.returncode is None: child.kill(); child.wait(timeout=3)

    def test_late_exit_proof_rejects_a_reaped_creation_receipt_without_metadata_or_signals(self):
        original_spawn = self.module.subprocess.Popen
        original_run = self.module.subprocess.run
        children = []; proofs = []
        def spawn(*args, **kwargs):
            child = original_spawn(*args, **kwargs)
            if kwargs.get("start_new_session"):
                children.append(child); child.wait(timeout=3)
            return child
        def metadata(command, **kwargs):
            if command[:2] == ["ps", "-p"]: proofs.append(command)
            return original_run(command, **kwargs)
        with patch.object(self.module.select, "kqueue", return_value=self.observation_error_queue()), \
             patch.object(self.module.subprocess, "Popen", side_effect=spawn), \
             patch.object(self.module.subprocess, "run", side_effect=metadata), \
             patch.object(self.module.os, "killpg") as group_signal:
            with self.assertRaises(ProcessLookupError) as error:
                self.module.owned_command(["/bin/sh", "-c", "exit 0"], timeout=2,
                                          stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        self.assertEqual(error.exception.errno, errno.ESRCH)
        self.assertEqual(children[0].returncode, 0)
        self.assertEqual(proofs, [])
        group_signal.assert_not_called()
        self.assertIn("reaped", " ".join(getattr(error.exception, "__notes__", [])))

    def test_other_kqueue_events_never_consult_direct_child_exit_proof(self):
        original = self.module.subprocess.run
        cases = [{"identity": 1}, {"filter_value": self.module.select.KQ_FILTER_READ},
                 {"note_exit": False}, {"error": errno.EPERM}]
        for case in cases:
            with self.subTest(event=case):
                proofs = []
                def metadata(command, *, proofs=proofs, **kwargs):
                    if command[:2] == ["ps", "-p"]: proofs.append(command)
                    return original(command, **kwargs)
                with patch.object(self.module.select, "kqueue", return_value=self.observation_error_queue(**case)), \
                     patch.object(self.module.subprocess, "run", side_effect=metadata):
                    with self.assertRaises(OSError) as error:
                        self.module.owned_command([sys.executable, "-c", "import time; time.sleep(30)"], timeout=2,
                                                  stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
                self.assertEqual(error.exception.errno, case.get("error", errno.ESRCH))
                self.assertEqual(proofs, [])

    def test_completed_commands_do_not_signal_a_reaped_or_zombie_only_group(self):
        original = self.module.subprocess.Popen
        for code in (0, 7):
            with self.subTest(code=code):
                children = []
                def spawn(*args, children=children, **kwargs):
                    child = original(*args, **kwargs)
                    children.append(child)
                    return child
                with patch.object(self.module.subprocess, "Popen", side_effect=spawn), \
                     patch.object(self.module.os, "killpg", side_effect=PermissionError("no live target")) as group_signal:
                    actual = self.module.owned_command([sys.executable, "-c", f"raise SystemExit({code})"],
                                                      stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
                self.assertEqual(actual, code)
                self.assertFalse(group_signal.called, "Completed zombie-only groups need reaping, not signaling.")
                self.assertEqual(children[0].returncode, code)

    def test_an_exiting_macos_process_is_a_known_live_state(self):
        for state in ("Ss", "R+", "Z", "?E", "?Es"):
            with self.subTest(state=state):
                self.assertTrue(self.module.known_process_state(state))
        for state in ("?", "?s", "Q", "E"):
            with self.subTest(state=state):
                self.assertFalse(self.module.known_process_state(state))

    def test_owned_metadata_queries_only_the_exact_group_and_keeps_child_status(self):
        original_spawn = self.module.subprocess.Popen
        original_run = self.module.subprocess.run
        unrelated = original_spawn([sys.executable, "-c", "import signal; signal.pause()"], start_new_session=True)
        children = []
        try:
            for code in (0, 7):
                with self.subTest(code=code):
                    queries = []
                    def spawn(*args, **kwargs):
                        child = original_spawn(*args, **kwargs)
                        if kwargs.get("start_new_session"): children.append(child)
                        return child
                    def narrow_only(command, *, queries=queries, **kwargs):
                        pid = str(children[-1].pid)
                        group = ["ps", "-g", pid, "-o", "pid=,pgid=,uid=,stat="]
                        direct = ["ps", "-p", pid, "-o", "pid=,ppid=,pgid=,uid=,stat="]
                        if command not in (group, direct) or kwargs.get("env", {}).get("COMMAND_MODE") != "unix2003":
                            raise subprocess.TimeoutExpired(command, kwargs.get("timeout"), output="Broad metadata refused")
                        queries.append(command)
                        return original_run(command, **kwargs)
                    with (
                        patch.object(self.module.subprocess, "Popen", side_effect=spawn),
                        patch.object(self.module.subprocess, "run", side_effect=narrow_only),
                    ):
                        actual = self.module.owned_command([sys.executable, "-c", f"raise SystemExit({code})"],
                                                          stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
                    self.assertEqual(actual, code)
                    self.assertEqual(children[-1].returncode, code)
                    self.assertIn(["ps", "-g", str(children[-1].pid), "-o", "pid=,pgid=,uid=,stat="], queries)
                    self.assertIsNone(unrelated.poll(), "Owned metadata must preserve the unrelated live fixture.")
        finally:
            for child in children:
                if child.poll() is None: child.kill()
                child.wait(timeout=3)
            unrelated.terminate(); unrelated.wait(timeout=3)

    def test_reaped_leader_is_not_authority_to_signal_a_recycled_group(self):
        child = subprocess.Popen([sys.executable, "-c", "pass"], start_new_session=True)
        child.wait(timeout=3)
        with patch.object(self.module.os, "killpg") as group_signal:
            with self.assertRaisesRegex(ValueError, "reaped"):
                self.module.stop_owned_group(child)
        group_signal.assert_not_called()

    def test_timeout_report_keeps_only_the_active_product_test_and_case_index(self):
        with tempfile.TemporaryDirectory() as folder:
            root = pathlib.Path(folder).resolve()
            streams = root / "private" / "swiftpm-test-output-test"
            streams.mkdir(parents=True)
            artifacts = root / ".local-output" / "check"
            artifacts.mkdir(parents=True)
            product = "VeyrandiProbeTests"
            function = product + ".Example/wait(value:)/Example.swift:3:7"
            finished = product + ".Example/finished()/Example.swift:12:7"
            marker = "PRIVATE-ARGUMENT-MARKER"
            def event(kind, **fields):
                return {"kind": "event", "payload": {"kind": kind, "messages": [marker], **fields}}
            def definition(identifier, cases):
                return {"kind": "test", "payload": {"kind": "function", "id": identifier, "_testCases": cases}}
            cases = [{"id": marker + suffix, "displayName": marker} for suffix in ("1", "2")]
            records = [definition(function, cases), definition(finished, []), event("runStarted"),
                       event("testStarted", testID=function), event("testStarted", testID=finished),
                       event("testCaseStarted", testID=function, _testCase=cases[0]),
                       event("testCaseStarted", testID=function, _testCase=cases[1]),
                       event("testCaseEnded", testID=function, _testCase=cases[0]), event("testEnded", testID=finished)]
            (streams / "event-stream-9-VeyrandiOldTests.jsonl").write_text("not the active product")
            (streams / "event-stream-10-VeyrandiProbeTests.jsonl").write_text(
                "".join(json.dumps(record) + "\n" for record in records) + '{"partial":')
            (streams / "event-stream-11-VeyrandiForeignTests.jsonl").symlink_to(root / "foreign")
            (root / "foreign").write_text(marker)
            with patch.object(self.module, "ROOT", root):
                self.module.retain_package_events(streams.parent)
            self.assertEqual([file.name for file in artifacts.iterdir()], ["swiftpm-timeout.log"])
            self.assertEqual((artifacts / "swiftpm-timeout.log").read_text().splitlines(),
                             ["SwiftPM test product: " + product, "Run started",
                              "Started tests without an end event: 1", function + " (open parameter cases: 2)"])

    def test_external_timeout_reaps_the_real_child_and_keeps_unrelated_work(self):
        original = self.module.subprocess.Popen
        owned = []
        def spawn(*args, **kwargs):
            if not kwargs.get("start_new_session"):
                return original(*args, **kwargs)
            child = original(*args, **dict(kwargs, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL))
            owned.append(child)
            return child
        unrelated = original([sys.executable, "-c", "import signal; signal.pause()"], start_new_session=True)
        try:
            with patch.dict(self.module.PHASE_SECONDS, semantic=0.05), \
                 patch.object(self.module.subprocess, "Popen", side_effect=spawn), \
                 patch.dict(os.environ, BUILD_GATE_HELD="1"):
                with self.assertRaises(subprocess.TimeoutExpired):
                    self.module.run_phase("semantic", [sys.executable, "-c", "import time; time.sleep(30)"])
            self.assertEqual(len(owned), 1)
            self.assertIsNotNone(owned[0].poll(), "The timed-out phase must reap its owned child.")
            self.assertIsNone(unrelated.poll())
        finally:
            for child in owned:
                if child.poll() is None: child.kill()
                child.wait(timeout=3)
            unrelated.terminate(); unrelated.wait(timeout=3)

    def assert_receipt_cleanup(self, signal_number):
        original = self.module.subprocess.Popen
        children = []
        receipts = []
        def expire_after_receipt(*args, **kwargs):
            if not kwargs.get("start_new_session"):
                return original(*args, **kwargs)
            child = original(*args, **kwargs)
            children.append(child)
            facts = {"pid": child.pid, "parent_uid": os.getuid()}
            for name, lookup in (("pgid", os.getpgid), ("session", os.getsid)):
                try: facts[name] = lookup(child.pid)
                except OSError as error: facts[name + "_errno"] = error.errno
            receipts.append(facts)
            os.kill(os.getpid(), signal_number)
            return child
        expected = subprocess.TimeoutExpired if signal_number == signal.SIGALRM else self.module.CIInterrupted
        previous = signal.signal(signal.SIGTERM, self.module.cancel)
        previous_int = signal.signal(signal.SIGINT, self.module.cancel)
        try:
            with patch.object(self.module.subprocess, "Popen", side_effect=expire_after_receipt):
                with self.assertRaises(expected) as error:
                    with self.module.admitted_phase("native"):
                        self.module.owned_command([sys.executable, "-c", "import time; time.sleep(30)"],
                                                  stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            if signal_number != signal.SIGALRM: self.assertEqual(error.exception.code, 128 + signal_number)
            self.assertEqual(len(children), 1)
            state = children[0].poll()
            observation = ""
            if state is None:
                observation = subprocess.run(["ps", "-p", str(children[0].pid), "-o", "pid=,ppid=,pgid=,uid=,stat=,command="],
                                             capture_output=True, text=True, timeout=3).stdout
            self.assertIsNotNone(state, ("Cancellation at the Popen receipt must reap the child.",
                                         getattr(error.exception, "__notes__", []), receipts, observation))
        finally:
            for child in children:
                if child.poll() is None:
                    child.kill()
                    child.wait(timeout=3)
            signal.signal(signal.SIGTERM, previous)
            signal.signal(signal.SIGINT, previous_int)

    def test_deadline_at_process_receipt_reaps_the_returned_owned_child(self):
        self.assert_receipt_cleanup(signal.SIGALRM)

    def test_cancellation_at_process_receipt_reaps_the_returned_owned_child(self):
        for number in (signal.SIGTERM, signal.SIGINT):
            with self.subTest(signal=number): self.assert_receipt_cleanup(number)

    def test_denied_group_cleanup_reaps_the_direct_child_and_retains_the_error(self):
        original = self.module.subprocess.Popen
        children = []
        def spawn(*args, **kwargs):
            child = original(*args, **kwargs)
            if kwargs.get("start_new_session"): children.append(child)
            return child
        try:
            with patch.object(self.module.subprocess, "Popen", side_effect=spawn), \
                 patch.object(self.module.os, "killpg", side_effect=PermissionError("controlled group denial")):
                with self.assertRaises(subprocess.TimeoutExpired) as error:
                    self.module.owned_command([sys.executable, "-c", "import time; time.sleep(30)"], timeout=0.03,
                                              stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            self.assertEqual(len(children), 1)
            self.assertIsNotNone(children[0].poll(), "Denied group signaling must not skip direct child reaping.")
            self.assertIn("controlled group denial", " ".join(getattr(error.exception, "__notes__", [])))
        finally:
            for child in children:
                if child.poll() is None: child.kill()
                child.wait(timeout=3)

    def test_unknown_or_foreign_group_metadata_fails_closed_and_reaps_the_child(self):
        original = self.module.subprocess.Popen
        original_run = self.module.subprocess.run
        for kind in ("malformed", "missing", "foreign", "unknown-state", "other-group"):
            with self.subTest(kind=kind):
                children = []
                def spawn(*args, children=children, **kwargs):
                    child = original(*args, **kwargs)
                    if kwargs.get("start_new_session"): children.append(child)
                    return child
                def metadata(*args, kind=kind, children=children, **kwargs):
                    pid = children[0].pid
                    if args[0] == ["ps", "-p", str(pid), "-o", "pid=,ppid=,pgid=,uid=,stat="]:
                        return original_run(*args, **kwargs)
                    self.assertEqual(args[0], ["ps", "-g", str(pid), "-o", "pid=,pgid=,uid=,stat="])
                    rows = {"malformed": "not process metadata", "missing": "",
                            "foreign": f"{pid} {pid} {os.geteuid()+1} Z",
                            "unknown-state": f"{pid} {pid} {os.geteuid()} Q",
                            "other-group": f"{pid} {pid} {os.geteuid()} Z\n{pid+1} {pid+1} {os.geteuid()} S"}
                    return subprocess.CompletedProcess(args[0], 0, rows[kind], "")
                with patch.object(self.module.subprocess, "Popen", side_effect=spawn), \
                     patch.object(self.module.subprocess, "run", side_effect=metadata), \
                     patch.object(self.module.os, "killpg") as group_signal:
                    with self.assertRaises((ValueError, PermissionError)) as error:
                        self.module.owned_command([sys.executable, "-c", "pass"], timeout=3,
                                                  stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
                group_signal.assert_not_called()
                self.assertIsNotNone(children[0].returncode)
                if kind == "unknown-state":
                    self.assertIn(str(children[0].pid), str(error.exception))
                    self.assertIn("'Q'", str(error.exception))

    def lingering_command(self, receipt):
        source = """import json,os,pathlib,signal,sys,time
r,w=os.pipe()
child=os.fork()
if child==0:
    os.close(r)
    signal.signal(signal.SIGINT,signal.SIG_IGN)
    signal.signal(signal.SIGTERM,signal.SIG_IGN)
    os.write(w,b'R');os.close(w)
    time.sleep(30);os._exit(0)
os.close(w);assert os.read(r,1)==b'R';os.close(r)
pathlib.Path(sys.argv[1]).write_text(json.dumps({"pid":child,"pgid":os.getpgrp(),"uid":os.geteuid()}))
"""
        return [sys.executable, "-c", source, str(receipt)]

    def reap_lingering_fixture(self, receipt):
        if receipt.exists():
            owned = json.loads(receipt.read_text())
            observed = subprocess.run(["ps", "-p", str(owned["pid"]), "-o", "pid=,pgid=,uid=,stat="],
                                      capture_output=True, text=True, timeout=3)
            if observed.returncode == 1 and not observed.stdout.strip():
                return
            self.assertEqual(observed.returncode, 0, "Fixture cleanup could not observe its exact owned PID.")
            fields = observed.stdout.split()
            self.assertEqual(len(fields), 4, "Fixture cleanup metadata is malformed.")
            self.assertEqual([int(value) for value in fields[:3]],
                             [owned["pid"], owned["pgid"], owned["uid"]], "Refuse cleanup of a recycled fixture PID.")
            if not fields[3].startswith("Z"):
                try: os.kill(owned["pid"], signal.SIGKILL)
                except ProcessLookupError: pass

    def test_group_denial_after_success_with_live_descendant_remains_a_failure(self):
        with tempfile.TemporaryDirectory() as directory:
            receipt = pathlib.Path(directory) / "owned-descendant"
            try:
                with patch.object(self.module.os, "killpg", side_effect=PermissionError("controlled live group denial")):
                    with self.assertRaises(PermissionError) as error:
                        self.module.owned_command(self.lingering_command(receipt), timeout=3,
                                                  stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
                self.assertIn("controlled live group denial", str(error.exception))
            finally:
                self.reap_lingering_fixture(receipt)

    def test_metadata_denial_preserves_timeout_and_reaps_direct_child(self):
        children = []
        original = self.module.subprocess.Popen
        def spawn(*args, **kwargs):
            child = original(*args, **kwargs)
            if kwargs.get("start_new_session"): children.append(child)
            return child
        with patch.object(self.module.subprocess, "Popen", side_effect=spawn), \
             patch.object(self.module.subprocess, "run", side_effect=PermissionError("controlled metadata denial")):
            with self.assertRaises(subprocess.TimeoutExpired) as error:
                self.module.owned_command([sys.executable, "-c", "import time; time.sleep(30)"], timeout=0.03,
                                          stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        self.assertIn("metadata denial", " ".join(getattr(error.exception, "__notes__", [])))
        self.assertIsNotNone(children[0].returncode)

    def test_live_to_zombie_signal_race_finishes_only_after_fresh_owned_observation(self):
        with tempfile.TemporaryDirectory() as directory:
            receipt = pathlib.Path(directory) / "owned-descendant"
            signals = []
            def race(group, operation):
                signals.append((group, operation))
                descendant = json.loads(receipt.read_text())["pid"]
                os.kill(descendant, signal.SIGKILL)
                deadline = time.monotonic() + 2
                while time.monotonic() < deadline:
                    state = subprocess.run(["ps", "-p", str(descendant), "-o", "stat="],
                                           capture_output=True, text=True, timeout=1)
                    if state.returncode != 0 or state.stdout.lstrip().startswith("Z"):
                        raise PermissionError("controlled live-to-zombie race")
                    time.sleep(0.01)
                self.fail("The owned descendant did not exit before the controlled signal race.")
            try:
                with patch.object(self.module.os, "killpg", side_effect=race):
                    result = self.module.owned_command(self.lingering_command(receipt), timeout=3,
                                                      stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
                self.assertEqual(result, 0)
                self.assertEqual(len(signals), 1)
                self.assertEqual(signals[0][1], signal.SIGINT)
            finally:
                self.reap_lingering_fixture(receipt)

    def test_denied_live_signal_with_failed_recheck_retains_original_denial(self):
        with tempfile.TemporaryDirectory() as directory:
            receipt = pathlib.Path(directory) / "owned-descendant"
            original = self.module.subprocess.run
            observations = []
            def metadata(*args, **kwargs):
                observations.append(True)
                if len(observations) > 1:
                    raise PermissionError("controlled recheck metadata denial")
                return original(*args, **kwargs)
            try:
                with patch.object(self.module.subprocess, "run", side_effect=metadata), \
                     patch.object(self.module.os, "killpg", side_effect=PermissionError("original group denial")):
                    with self.assertRaises(PermissionError) as error:
                        self.module.owned_command(self.lingering_command(receipt), timeout=3,
                                                  stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
                self.assertEqual(str(error.exception), "original group denial")
                self.assertIn("recheck metadata denial", " ".join(getattr(error.exception, "__notes__", [])))
            finally:
                self.reap_lingering_fixture(receipt)

    def test_normal_completion_still_cleans_lingering_descendants(self):
        with tempfile.TemporaryDirectory() as directory:
            receipt = pathlib.Path(directory) / "owned-descendant"
            try:
                result = self.module.owned_command(self.lingering_command(receipt), timeout=3,
                                                  stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
                self.assertEqual(result, 0)
                observed = subprocess.run(["ps", "-p", str(json.loads(receipt.read_text())["pid"]), "-o", "stat="],
                                          capture_output=True, text=True, timeout=3)
                self.assertTrue(observed.returncode != 0 or observed.stdout.lstrip().startswith("Z"), observed.stdout)
            finally:
                self.reap_lingering_fixture(receipt)

    def test_cancellation_during_denied_success_cleanup_keeps_the_original_signal(self):
        for number in (signal.SIGTERM, signal.SIGINT):
            with self.subTest(signal=number), tempfile.TemporaryDirectory() as directory:
                receipt = pathlib.Path(directory) / "owned-descendant"
                def cancel_and_deny(group, operation, *, number=number):
                    os.kill(os.getpid(), number)
                    raise PermissionError("controlled cleanup denial after cancellation")
                previous = {value: signal.signal(value, self.module.cancel) for value in (signal.SIGINT, signal.SIGTERM)}
                try:
                    with patch.object(self.module.os, "killpg", side_effect=cancel_and_deny):
                        with self.assertRaises(self.module.CIInterrupted) as error:
                            with self.module.admitted_phase("native"):
                                self.module.owned_command(self.lingering_command(receipt), timeout=3,
                                                          stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
                    self.assertEqual(error.exception.code, 128 + number)
                    self.assertIsInstance(error.exception.__cause__, PermissionError)
                    self.assertIn("controlled cleanup denial", " ".join(getattr(error.exception, "__notes__", [])))
                finally:
                    self.reap_lingering_fixture(receipt)
                    for value, handler in previous.items(): signal.signal(value, handler)

    def test_elapsed_one_shot_timer_and_teardown_restore_phase_state(self):
        previous = signal.getsignal(signal.SIGALRM)
        with patch.dict(self.module.PHASE_SECONDS, native=0.03):
            with self.assertRaises(subprocess.TimeoutExpired):
                with self.module.admitted_phase("native"):
                    time.sleep(30)
        self.assertEqual(signal.getitimer(signal.ITIMER_REAL), (0.0, 0.0))
        self.assertIs(signal.getsignal(signal.SIGALRM), previous)
        self.assertIsNone(self.module._active_deadline)

    def test_alarm_during_timer_teardown_restores_original_handler_and_state(self):
        previous = signal.getsignal(signal.SIGALRM)
        set_timer = signal.setitimer
        sent = []
        def expire_during_teardown(which, seconds, *args):
            if seconds == 0 and not sent:
                sent.append(True)
                os.kill(os.getpid(), signal.SIGALRM)
            return set_timer(which, seconds, *args)
        try:
            with patch.object(self.module.signal, "setitimer", side_effect=expire_during_teardown):
                with self.assertRaises(subprocess.TimeoutExpired):
                    with self.module.admitted_phase("native"):
                        pass
            self.assertEqual(signal.getitimer(signal.ITIMER_REAL), (0.0, 0.0))
            self.assertIs(signal.getsignal(signal.SIGALRM), previous)
            self.assertIsNone(self.module._active_deadline)
        finally:
            set_timer(signal.ITIMER_REAL, 0)
            signal.signal(signal.SIGALRM, previous)

    def test_alarm_at_teardown_deferral_entry_still_disarms_the_owned_timer(self):
        previous = signal.getsignal(signal.SIGALRM)
        def expire_before_deferral(*args):
            os.kill(os.getpid(), signal.SIGALRM)
            self.fail("The armed handler must report expiry before deferral enters.")
        try:
            with patch.object(self.module, "defer_phase_deadline", side_effect=expire_before_deferral):
                with self.assertRaises(subprocess.TimeoutExpired):
                    with self.module.admitted_phase("native"):
                        pass
            self.assertEqual(signal.getitimer(signal.ITIMER_REAL), (0.0, 0.0))
            self.assertIs(signal.getsignal(signal.SIGALRM), previous)
            self.assertIsNone(self.module._active_deadline)
        finally:
            signal.setitimer(signal.ITIMER_REAL, 0)
            signal.signal(signal.SIGALRM, previous)

    def test_native_public_commands_install_their_cap_in_process_before_identity(self):
        expected = {"source": 3600, "release": 3600, "semantic": 14400, "prepare": 3000,
                    "native": 3000, "finalize": 600, "record": 1200, "build": 4500}
        self.assertEqual(self.module.PHASE_SECONDS, expected)
        with tempfile.TemporaryDirectory() as directory:
            identity = pathlib.Path(directory) / "identity.json"; identity.write_text("{}")
            for command, function, phase in (("prepare", "prepare", "prepare"), ("execute", "execute", "native"),
                                             ("finalize", "finalize", "finalize"), ("record", "record_candidates", "record")):
                with self.subTest(command=command):
                    arguments = ["ci-ios.py", command, "--identity", str(identity)]
                    if command == "execute": arguments += ["--lane", "ui-0"]
                    seen = []
                    identities = []
                    previous = signal.getsignal(signal.SIGALRM)
                    def current_identity(*, phase=phase, previous=previous, identities=identities):
                        identities.append(os.getpid())
                        self.assertEqual(self.module._active_deadline["phase"], phase)
                        self.assertEqual(self.module._active_deadline["seconds"], 0.03)
                        self.module.signal.setitimer.assert_called_once_with(signal.ITIMER_REAL, 0.03)
                        self.assertIsNot(signal.getsignal(signal.SIGALRM), previous)
                        return {}
                    def work(*args, seen=seen, identities=identities):
                        seen.append(os.getpid())
                        self.assertEqual(identities, [os.getpid()])
                        signal.getsignal(signal.SIGALRM)(signal.SIGALRM, None)
                        self.fail("The installed handler must expire this admitted phase.")
                    output = io.StringIO()
                    with patch.object(self.module.signal, "setitimer", return_value=(0.0, 0.0)) as timer, \
                         patch.object(sys, "argv", arguments), patch.object(self.module, "current_identity", side_effect=current_identity), \
                         patch.object(self.module, function, side_effect=work), patch.dict(self.module.PHASE_SECONDS, {phase: 0.03}), \
                         patch.dict(os.environ, BUILD_GATE_HELD="1"), contextlib.redirect_stderr(output):
                        self.assertEqual(self.module.main(), 1)
                        self.assertEqual(timer.call_args_list[-1].args, (signal.ITIMER_REAL, 0))
                    self.assertEqual(seen, [os.getpid()])
                    self.assertIn("admitted", output.getvalue())
                    self.assertIn(phase, output.getvalue())
                    self.assertEqual(signal.getitimer(signal.ITIMER_REAL), (0.0, 0.0))
                    self.assertIs(signal.getsignal(signal.SIGALRM), previous)
                    self.assertIsNone(self.module._active_deadline)

    def test_native_public_deadline_can_expire_during_identity_before_work(self):
        with tempfile.TemporaryDirectory() as directory:
            identity = pathlib.Path(directory) / "identity.json"; identity.write_text("{}")
            for command, function, phase in (("prepare", "prepare", "prepare"), ("execute", "execute", "native"),
                                             ("finalize", "finalize", "finalize"), ("record", "record_candidates", "record")):
                with self.subTest(command=command):
                    arguments = ["ci-ios.py", command, "--identity", str(identity)]
                    if command == "execute": arguments += ["--lane", "ui-0"]
                    seen = []
                    previous = signal.getsignal(signal.SIGALRM)
                    def expire_identity(*, seen=seen, phase=phase, previous=previous):
                        seen.append(os.getpid())
                        self.assertEqual(self.module._active_deadline["phase"], phase)
                        self.assertEqual(self.module._active_deadline["seconds"], 0.03)
                        self.module.signal.setitimer.assert_called_once_with(signal.ITIMER_REAL, 0.03)
                        self.assertIsNot(signal.getsignal(signal.SIGALRM), previous)
                        signal.getsignal(signal.SIGALRM)(signal.SIGALRM, None)
                        self.fail("The installed handler must expire identity validation.")
                    output = io.StringIO()
                    with patch.object(self.module.signal, "setitimer", return_value=(0.0, 0.0)) as timer, \
                         patch.object(sys, "argv", arguments), patch.object(self.module, "current_identity", side_effect=expire_identity), \
                         patch.object(self.module, function) as work, patch.dict(self.module.PHASE_SECONDS, {phase: 0.03}), \
                         patch.dict(os.environ, BUILD_GATE_HELD="1"), contextlib.redirect_stderr(output):
                        self.assertEqual(self.module.main(), 1)
                        work.assert_not_called()
                        self.assertEqual(timer.call_args_list[-1].args, (signal.ITIMER_REAL, 0))
                    self.assertEqual(seen, [os.getpid()])
                    self.assertIn("admitted", output.getvalue())
                    self.assertIn(phase, output.getvalue())
                    self.assertEqual(signal.getitimer(signal.ITIMER_REAL), (0.0, 0.0))
                    self.assertIs(signal.getsignal(signal.SIGALRM), previous)
                    self.assertIsNone(self.module._active_deadline)

    def test_real_inprocess_alarm_does_not_replace_original_cancellation(self):
        previous = signal.signal(signal.SIGTERM, self.module.cancel)
        try:
            with patch.dict(self.module.PHASE_SECONDS, native=30):
                with self.assertRaises(self.module.CIInterrupted) as error:
                    with self.module.admitted_phase("native"):
                        with self.module.defer_phase_deadline():
                            os.kill(os.getpid(), signal.SIGALRM)
                            os.kill(os.getpid(), signal.SIGTERM)
                self.assertEqual(error.exception.code, 143)
            self.assertEqual(signal.getitimer(signal.ITIMER_REAL), (0.0, 0.0))
        finally:
            signal.signal(signal.SIGTERM, previous)


class WorkflowContractTests(unittest.TestCase):
    def jobs(self):
        text = (ROOT / ".github/workflows/ci.yml").read_text()
        chunks = re.split(r"^  ([a-z][a-z0-9-]*):\n", text.split("\njobs:\n", 1)[1], flags=re.MULTILINE)
        return dict(zip(chunks[1::2], chunks[2::2], strict=True))

    def test_each_native_lane_has_one_group_build_and_one_result(self):
        jobs = self.jobs()
        native = jobs["native"]
        groups = re.findall(r"- \{group: ([a-z0-9-]+), first: ([\w-]+), second: ([\w-]+)\}", native)
        # The XCUITest lanes run only on the owner's Mac; the hosted group runs unit and snapshot.
        self.assertEqual(len({group for group, _, _ in groups}), 1)
        self.assertCountEqual([lane for _, *pair in groups for lane in pair], ["unit", "snapshot"])
        self.assertEqual(native.count("tools/ci-ios.py prepare "), 1)
        self.assertEqual(native.count("tools/ci-ios.py execute "), 2)
        self.assertIn("fail-fast: false", native)
        self.assertIn("artifact-ids: ${{ needs.prepare.outputs.discovery-id }}", native)
        self.assertIn('name: ci-group-${{ matrix.group }}-', native)
        self.assertIn('path: .local-output/ci-facts/results/*.json', native)
        self.assertIn("matrix.group == 'unit-snapshot'", native)

    def test_release_and_both_compiler_platforms_are_independent(self):
        jobs = self.jobs()
        for name, command in (("release", "./tools/verify-release.sh"),
                              ("prepare", "./tools/analyze.sh --platform ios --shard 1/4\n"),
                              ("ios-semantic", './tools/analyze.sh --platform ios --shard "$SHARD/4"\n'),
                              ("semantic", "./tools/analyze.sh --platform host")):
            self.assertIn(command, jobs[name])
            self.assertNotIn("    needs:", jobs[name])
            self.assertNotIn("--changed-since", jobs[name])
        self.assertIn("needs: prepare", jobs["native"])
        self.assertIn("outputs.artifact-id", jobs["prepare"])
        # Preparation takes part 1; the matrix takes each other part once.
        self.assertIn("        shard: [2, 3, 4]\n", jobs["ios-semantic"])
        self.assertIn("          SHARD: ${{ matrix.shard }}\n", jobs["ios-semantic"])
        self.assertIn("fail-fast: false", jobs["ios-semantic"])

    def test_install_retries_only_an_expired_release_redirect_and_keeps_the_lock(self):
        script = ROOT / ".github/actions/install-tools/install.py"
        asset = "https://github.com/owner/tool/releases/download/v1/tool.zip?signed-value"
        for response, first, second, expected, attempts in (
            (f"GET {asset} 618 unknown", 1, 0, 0, 2),
            (f"GET {asset} 618 unknown", 1, 5, 5, 2),
            (f"GET {asset} 618 unknown", 0, 0, 1, 1),
            ("GET https://example.org/tool 618", 1, 0, 1, 1),
            (f"GET {asset} 200 OK", 8, 0, 8, 1),
        ):
            with self.subTest(response=response, first=first, second=second), tempfile.TemporaryDirectory() as temp:
                root = pathlib.Path(temp)
                (root / "mise.lock").touch()
                binary = root / "mise"
                binary.write_text("#!/bin/sh\n"
                                  'echo "$* cache=${MISE_DOWNLOAD_CACHE:-default}" >> calls\n'
                                  'if [ "$(wc -l < calls)" -eq 1 ]; then echo "$HTTP"; exit "$FIRST"; fi\n'
                                  'exit "$SECOND"\n')
                binary.chmod(0o755)
                env = {**os.environ, "PATH": temp + os.pathsep + os.environ["PATH"], "TOOLS": "xcodegen",
                       "HTTP": response, "FIRST": str(first), "SECOND": str(second)}
                env.pop("MISE_DOWNLOAD_CACHE", None)
                result = subprocess.run([sys.executable, str(script)], cwd=root, env=env, capture_output=True, text=True)
                self.assertEqual(result.returncode, expected, result.stderr)
                calls = ["install --locked xcodegen cache=default", "install --locked xcodegen cache=false"]
                self.assertEqual((root / "calls").read_text().splitlines(), calls[:attempts])
                self.assertNotIn("signed-value", result.stdout + result.stderr)

    def test_ready_pr_events_keep_main_checks_without_path_skips(self):
        header = (ROOT / ".github/workflows/ci.yml").read_text().split("\njobs:\n", 1)[0]
        activity = re.search(r"(?m)^    types: \[([^]]+)\]$", header)
        self.assertIsNotNone(activity, "Ready PRs need an explicit ready_for_review trigger")
        self.assertEqual({value.strip() for value in activity[1].split(",")},
                         {"opened", "synchronize", "reopened", "ready_for_review"})
        for event in ("pull_request", "push"):
            self.assertIn(event + ":\n    branches: [main]", header)
        self.assertIn("  schedule:", header)
        self.assertIn("  workflow_dispatch:", header)
        self.assertNotRegex(header, r"(?m)^\s+paths(?:-ignore)?:")

    def test_source_routing_and_finalization_use_the_trusted_jobs(self):
        jobs = self.jobs()
        for predicate in ("!github.event.pull_request.draft", "head.repo.full_name == github.repository",
                          "dependabot[bot]", "renovate[bot]"):
            self.assertIn(predicate, jobs["route"])
        self.assertIn("needs: route", jobs["portable"])
        self.assertIn("needs: route", jobs["source"])
        self.assertIn("needs.route.outputs.scope == 'full'", jobs["source"])
        self.assertNotIn("reuse-host", jobs["route"])
        self.assertIn("python3 tools/ci-source.py host-key", jobs["source"])
        self.assertIn("python3 tools/ci-source.py reuse-host", jobs["source"])
        self.assertIn("steps.reuse.outputs.hit != 'yes'", jobs["source"])
        self.assertIn("Publish verified host identity", jobs["source"])
        for name in ("release", "prepare", "semantic", "ios-semantic", "native", "finalize"):
            self.assertIn("github.event_name == 'schedule' || github.event_name == 'workflow_dispatch'", jobs[name])
            self.assertIn("!inputs.record_snapshots", jobs[name])
        final = jobs["finalize"]
        self.assertIn("always()", final)
        self.assertIn("needs: [route, portable, source, release, semantic, ios-semantic, prepare, native]", final)
        self.assertIn("python3 tools/finalize-hosted.py", final)
        self.assertIn('all(.[]; .result == "success")', final)
        self.assertNotIn("apple-setup", final)
        self.assertTrue(all("persist-credentials: false" in job for job in jobs.values()))

    def test_recording_has_an_explicit_separate_candidate_route(self):
        jobs = self.jobs()
        self.assertIn("record", jobs)
        self.assertIn("inputs.record_snapshots", jobs["record"])
        self.assertIn("python3 tools/ci-ios.py record", jobs["record"])
        self.assertIn("snapshot-candidates-", jobs["record"])
        self.assertNotIn("tools/ci-ios.py finalize", jobs["record"])

    def test_diagnostics_use_supported_metadata_and_independent_phase_bounds(self):
        action = (ROOT / ".github/actions/retain-ios-results/action.yml").read_text()
        self.assertNotIn("timeout-minutes:", action)
        for job in self.jobs().values():
            for statement in job.split("      - name: ")[1:]:
                if "uses: ./.github/actions/retain-ios-results" in statement:
                    phase = re.search(r"phase: (compact|failures|full)", statement)[1]
                    self.assertIn("if: always()", statement)
                    self.assertIn("timeout-minutes: " + {"compact": "3", "failures": "5", "full": "10"}[phase],
                                  statement)
        native = self.jobs()["native"]
        for suffix in ("first", "second"):
            for phase in ("compact", "failures"):
                self.assertIn("phase: " + phase + "\n          suffix: ${{ matrix." + suffix + " }}", native)
        self.assertIn("phase: full\n          suffix: ${{ matrix.group }}", native)

    def test_normal_security_gates_scan_composite_action_definitions(self):
        command = "zizmor --offline --no-progress --strict-collection --collect workflows actions dependabot -- .github"
        for name in ("tools/check.sh", ".github/workflows/security.yml"):
            with self.subTest(path=name):
                self.assertIn(command, (ROOT / name).read_text())


class ExecutionSelectionTests(unittest.TestCase):
    def setUp(self):
        self.temporary = tempfile.TemporaryDirectory()
        self.addCleanup(self.temporary.cleanup)
        self.root = pathlib.Path(self.temporary.name).resolve()
        spec = importlib.util.spec_from_file_location("controlled_selection", ROOT / "tools/ci-ios.py")
        self.module = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(self.module)

    def command(self, lane, expected):
        return self.module.execution_command(self.root / "DerivedData", self.root,
                                             "owned-uuid", lane, expected, self.root / "tests.xcresult")

    def test_ui_and_ipad_receive_only_the_exact_safe_declared_methods(self):
        expected = inventory("First/testOne()", "Second/testTwo()")
        for lane in ("ui-0", "ipad"):
            output = self.root / "selectors.txt"
            output.unlink(missing_ok=True)
            command = self.command(lane, expected)
            self.assertEqual(output.read_text().splitlines(), [
                "VeyrandiUITests/First/testOne", "VeyrandiUITests/Second/testTwo"])
            self.assertIn("@" + str(output), command)
            self.assertEqual(command[-1], "test-without-building")
            self.assertIn("NO", command)
            self.assertEqual(command[command.index("-jobs") + 1], "4")
            self.assertFalse(any(item.startswith("-skip-testing") for item in command))
            self.assertNotIn("-collect-test-diagnostics", command)

    def test_other_lanes_execute_complete_target_bundles(self):
        for lane, bundles in {"unit": self.module.UNIT_BUNDLES,
                              "e2e": {"VeyrandiE2ETests"}, "snapshot": {"VeyrandiSnapshotTests"}}.items():
            command = self.command(lane, [{"bundle": bundle, "identifier": "Rules/testOriginal()"} for bundle in bundles])
            self.assertEqual({item for item in command if item.startswith("-only-testing:")},
                             {"-only-testing:" + name for name in bundles})
            self.assertEqual(command[-1], "test-without-building")

    def test_unknown_lane_or_injected_selector_fails_before_writing(self):
        for lane, entries in [("ui-8", inventory("Class/testReal()")),
                              ("ui-0", inventory("Class/testReal()\nOther/testInjected()"))]:
            with self.assertRaises(ValueError):
                self.command(lane, entries)
            self.assertFalse((self.root / "selectors.txt").exists())

    def test_native_result_is_registered_before_an_interrupted_command_and_retained_after_cleanup(self):
        verifier = self.module.load_verifier()
        self.module.ROOT = self.root
        identity = {"repository": "po4yka/veyrandi", "repository_id": "10", "run_id": "20",
                    "attempt": "2", "commit": "a" * 40, "host": "b" * 64,
                    "sdk": {"xcode": "27B52", "sdk": "27.2", "runtime": "24A434", "arch": "arm64"}}
        cache = self.root / "cache"
        products = cache / "Products"
        products.mkdir(parents=True)
        master = products / "master.xctestrun"
        master.write_text("controlled configuration")
        (self.root / ".local-output").mkdir()
        owner = {"master": "Products/master.xctestrun", "products": {"path": "Products"},
                 "discovery": {"sha256": "d" * 64}}
        plan = {"batches": [], "lanes": {"ui-0": inventory("Original/testFailed()")}}
        receipt_path = self.root / ".local-output/ci-child-ui-0/receipt.json"
        observed = []

        class Simulator:
            device = "controlled-device"
            def __init__(self, *_args): pass
            def __enter__(self): return self
            def __exit__(self, *_args): observed.append("owned cleanup")

        def interrupted(*_args, **_kwargs):
            receipt = json.loads(receipt_path.read_text())
            self.assertEqual(receipt["identity"], identity)
            self.assertEqual(receipt["checkout"], str(self.root))
            self.assertEqual(receipt["id"], "ui-0")
            self.assertTrue(receipt["result"].startswith(".local-output/tests-ui-0-"))
            self.assertTrue(receipt["result"].endswith(".xcresult"))
            observed.append("native interrupted")
            raise self.module.CIInterrupted(signal.SIGTERM)

        with patch.object(self.module, "require_gate"), \
             patch.object(self.module, "load_verifier", return_value=verifier), \
             patch.object(self.module, "check_cache", return_value=(cache, owner)), \
             patch.object(self.module, "owned_cache", return_value=(cache, owner)), \
             patch.object(self.module, "cached_plan", return_value=plan), \
             patch.object(self.module, "configure_run"), \
             patch.object(self.module, "OwnedSimulator", Simulator), \
             patch.object(self.module, "logged", side_effect=interrupted):
            with self.assertRaises(self.module.CIInterrupted):
                self.module.execute(self.root / "cache-base", identity, "ui-0")
        receipt = json.loads(receipt_path.read_text())
        self.assertEqual(receipt["exit_code"], 143)
        self.assertEqual(receipt["identity"], identity)
        self.assertEqual(observed, ["native interrupted", "owned cleanup"])
        self.assertEqual(json.loads((cache / "results/ui-0.json").read_text()), receipt)

    def test_only_batches_with_a_file_or_photo_picker_consumer_stage_fixtures(self):
        self.module.ROOT = self.root
        cache = self.root / "cache"
        (cache / "Products").mkdir(parents=True)
        (cache / "Products/master.xctestrun").write_text("controlled configuration")
        (self.root / ".local-output").mkdir()
        owner = {"master": "Products/master.xctestrun", "products": {"path": "Products"},
                 "discovery": {"sha256": "d" * 64}}
        plan = {"batches": [{"id": "ui-0", "inventory": []},
                            {"id": "ui-1", "inventory": inventory("OtherTests/testExample()")}],
                "lanes": {"unit": inventory("Original/testFailed()")}}

        class Simulator:
            device = "controlled-device"
            def __init__(self, *_args): pass
            def __enter__(self): return self
            def __exit__(self, *_args): pass

        for lane, consumer, code in (("ui-0", "NativeEntryTests", 0), ("ui-0", "NativeOwnerImageUITests", 0),
                                     ("ui-0", "NativeSectionSheetTests", 1), ("ui-1", None, 0), ("unit", None, 0)):
            plan["batches"][0]["inventory"] = inventory(f"{consumer}/testPicker()")
            commands = []
            environments = []

            def record(command, _path, _environment=None, *, commands=commands, code=code, environments=environments):
                commands.append(command)
                if command == ["native"]:
                    environments.append(_environment)
                if len(commands) == 1 and code:
                    return code
                if command == ["native"]:
                    raise self.module.CIInterrupted(signal.SIGTERM)
                return 0

            with self.subTest(lane=lane, code=code), \
                 patch.dict(os.environ, GITHUB_ACTIONS="true"), \
                 patch.object(self.module, "require_gate"), \
                 patch.object(self.module, "check_cache", return_value=(cache, owner)), \
                 patch.object(self.module, "owned_cache", return_value=(cache, owner)), \
                 patch.object(self.module, "cached_plan", return_value=plan), \
                 patch.object(self.module, "configure_run"), \
                 patch.object(self.module, "execution_command", return_value=["native"]), \
                 patch.object(self.module, "OwnedSimulator", Simulator), \
                 patch.object(self.module, "logged", side_effect=record):
                with self.assertRaises(ValueError if code else self.module.CIInterrupted):
                    self.module.execute(self.root / "cache-base", {}, lane)
                stage = [sys.executable, "tools/stage-ui-fixtures.py", "controlled-device"]
                self.assertEqual(commands, [stage] if code else [stage, ["native"]] if consumer else [["native"]])
                for environment in environments:
                    self.assertEqual(environment["VEYRANDI_HOSTED_RENDERER"], "1")
                    self.assertEqual(environment["VEYRANDI_RECORD_SNAPSHOTS"], "0")
                    self.assertEqual(environment["TZ"], "UTC")
            for path in (self.root / ".local-output").iterdir():
                self.module.shutil.rmtree(path)
            self.module.shutil.rmtree(cache / "results")

    def test_collectors_retain_independent_original_command_deadlines(self):
        environment = dict(GITHUB_REPOSITORY="po4yka/veyrandi", GITHUB_REPOSITORY_ID="10",
                           GITHUB_RUN_ID="20", GITHUB_RUN_ATTEMPT="2", GITHUB_SHA="a" * 40)
        for phase, deadline in (("compact", 60), ("failures", 180)):
            with self.subTest(phase=phase), patch.dict(os.environ, environment):
                with patch.object(self.module, "owned_command") as command:
                    command.return_value = 9
                    self.assertEqual(self.module.collect_diagnostics(phase, "source"), 9)
                    self.assertEqual(command.call_args.kwargs["timeout"], deadline)
                    self.assertEqual("--export-failures" in command.call_args.args[0], phase == "failures")
                with patch.object(self.module, "owned_command", side_effect=subprocess.TimeoutExpired("collector", deadline)):
                    with self.assertRaises(subprocess.TimeoutExpired):
                        self.module.collect_diagnostics(phase, "source")


class NativeCoverageTests(unittest.TestCase):
    def setUp(self):
        self.temporary = tempfile.TemporaryDirectory()
        self.addCleanup(self.temporary.cleanup)
        self.root = pathlib.Path(self.temporary.name).resolve()
        spec = importlib.util.spec_from_file_location("native_coverage", ROOT / "tools/ci-ios.py")
        self.module = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(self.module)
        self.module.ROOT = self.root

    def report(self, *files):
        return {"targets": [{"name": "Veyrandi.app", "files": [
            {"path": str(self.root / path), "coveredLines": covered, "executableLines": executable}
            for path, covered, executable in files]}]}

    def test_report_keeps_only_app_extension_files_inside_the_checkout(self):
        report = self.report(("App/A.swift", 3, 10), ("Widgets/W.swift", 1, 4), ("Sources/VeyrandiUI/V.swift", 9, 9))
        report["targets"][0]["files"].append({"path": "/elsewhere/App/B.swift", "coveredLines": 1, "executableLines": 1})
        self.assertEqual(self.module.coverage_files(report), {"App/A.swift": [3, 10], "Widgets/W.swift": [1, 4]})

    def test_files_without_executable_lines_are_skipped(self):
        self.assertEqual(self.module.coverage_files(self.report(("Share/Protocols.swift", 0, 0))), {})

    def lane_fixture(self):
        cache = self.root / "cache"
        (cache / "Products").mkdir(parents=True)
        (cache / "Products/master.xctestrun").write_text("controlled configuration")
        (self.root / ".local-output").mkdir(exist_ok=True)
        owner = {"master": "Products/master.xctestrun", "products": {"path": "Products"},
                 "discovery": {"sha256": "d" * 64}}
        plan = {"batches": [], "lanes": {"unit": inventory("Rules/testOriginal()")}}
        return cache, owner, plan

    def run_lane(self, cache, owner, plan, xccov_code):
        report = self.report(("App/A.swift", 2, 4))

        class Simulator:
            device = "controlled-device"
            def __init__(self, *_args): pass
            def __enter__(self): return self
            def __exit__(self, *_args): pass

        def logged(command, path, _environment=None):
            if command[:3] == ["xcrun", "xcresulttool", "get"]:
                path.write_text("{}")
            return 0

        def owned(command, stdout=None, **_kwargs):
            self.assertEqual(command[:4], ["xcrun", "xccov", "view", "--report"])
            json.dump(report, stdout)
            return xccov_code

        verifier = type("Verifier", (), {"verify": lambda *_args: 1})()
        with patch.object(self.module, "require_gate"), \
             patch.object(self.module, "check_cache", return_value=(cache, owner)), \
             patch.object(self.module, "owned_cache", return_value=(cache, owner)), \
             patch.object(self.module, "cached_plan", return_value=plan), \
             patch.object(self.module, "configure_run"), \
             patch.object(self.module, "execution_command", return_value=["native"]), \
             patch.object(self.module, "OwnedSimulator", Simulator), \
             patch.object(self.module, "load_verifier", return_value=verifier), \
             patch.object(self.module, "logged", side_effect=logged), \
             patch.object(self.module, "owned_command", side_effect=owned):
            self.module.execute(self.root / "cache-base", {}, "unit")
        return json.loads((cache / "results/unit.json").read_text())

    def test_a_passed_lane_keeps_its_app_coverage_in_the_receipt(self):
        cache, owner, plan = self.lane_fixture()
        receipt = self.run_lane(cache, owner, plan, 0)
        self.assertEqual(receipt["exit_code"], 0)
        self.assertEqual(receipt["coverage"], {"App/A.swift": [2, 4]})
        self.assertEqual(receipt["discovery_sha256"], owner["discovery"]["sha256"])

    def test_a_failed_coverage_extraction_fails_the_lane_and_keeps_the_receipt(self):
        cache, owner, plan = self.lane_fixture()
        with self.assertRaises(ValueError):
            self.run_lane(cache, owner, plan, 1)
        receipt = json.loads((cache / "results/unit.json").read_text())
        self.assertNotEqual(receipt["exit_code"], 0)
        self.assertIn("coverage extraction failed", receipt["error"])

    def test_finalize_checks_the_floor_after_the_result_union(self):
        cache = self.root / "cache"
        (cache / "results").mkdir(parents=True)
        (cache / "results/unit.json").write_text(json.dumps({"id": "unit", "coverage": {"App/A.swift": [1, 4]}}))
        (self.root / "config").mkdir()
        environment = {"VEYRANDI_SOURCE_RESULT": "success", "VEYRANDI_PREPARE_RESULT": "success",
                       "VEYRANDI_NATIVE_RESULT": "success"}
        for floor, failure in ((None, "Set its floor"), (30, "below the floor"), (25, None)):
            (self.root / "config/native-coverage-floor.json").write_text(json.dumps({"areas": {"App": floor}}))
            with self.subTest(floor=floor), \
                 patch.dict(os.environ, environment), \
                 patch.object(self.module, "require_gate"), \
                 patch.object(self.module, "owned_cache", return_value=(cache, {})), \
                 patch.object(self.module, "retain_analysis"), \
                 patch.object(self.module, "retain_facts"), \
                 patch.object(self.module, "check_cache", return_value=(cache, {})), \
                 patch.object(self.module, "cached_plan", return_value={}), \
                 patch.object(self.module, "aggregate", return_value=(12, 1)) as aggregate, \
                 patch.object(self.module, "purge_cache") as purge, \
                 contextlib.redirect_stdout(io.StringIO()):
                if failure:
                    with self.assertRaisesRegex(ValueError, failure):
                        self.module.finalize(self.root / "cache-base", {})
                else:
                    self.module.finalize(self.root / "cache-base", {})
                aggregate.assert_called_once()
                purge.assert_called_once()

    def test_invalid_line_counts_fail(self):
        for covered, executable in ((5, 4), (-1, 4), (1.5, 4)):
            with self.subTest(covered=covered), self.assertRaises(ValueError):
                self.module.coverage_files(self.report(("App/A.swift", covered, executable)))

    def test_each_file_counts_its_best_lane(self):
        children = [{"coverage": {"App/A.swift": [3, 10], "App/B.swift": [0, 5]}},
                    {"coverage": {"App/A.swift": [6, 10], "Widgets/W.swift": [2, 4]}}]
        self.assertEqual(self.module.native_coverage(children), {"App": (6, 15), "Widgets": (2, 4)})
        with self.assertRaises(ValueError):
            self.module.native_coverage([{"summary": {}}])

    def test_floor_errors_name_the_next_step(self):
        areas = {"App": (1, 3), "Widgets": (2, 4)}
        self.assertEqual(self.module.coverage_errors(areas, {"App": 33, "Widgets": 50}), [])
        errors = self.module.coverage_errors(areas, {"App": 34, "Share": 10})
        self.assertEqual(len(errors), 3)
        self.assertIn("App: 33.33% of 3 lines is below the floor 34%.", errors)
        self.assertTrue(any(error.startswith("Share: no native coverage data.") for error in errors))
        self.assertIn("Widgets: 50.0% of 4 lines has no floor. Add it to config/native-coverage-floor.json.", errors)
        self.assertEqual(self.module.coverage_errors({"App": (1, 3)}, {"App": None}),
                         ["App: 33.33% of 3 lines. Set its floor in config/native-coverage-floor.json to 33."])

    def test_build_and_lanes_collect_coverage(self):
        command = self.module.execution_command(self.root / "DerivedData", self.root, "owned-uuid", "unit",
                                                [{"bundle": name, "identifier": "Rules/testOriginal()"}
                                                 for name in self.module.UNIT_BUNDLES], self.root / "tests.xcresult")
        self.assertEqual(command[command.index("-enableCodeCoverage") + 1], "YES")
        self.assertEqual(command[command.index("-scheme") + 1], "Veyrandi")
        self.assertEqual(command[command.index("-derivedDataPath") + 1], str(self.root / "DerivedData"))
        self.assertNotIn("-xctestrun", command)
        source = (ROOT / "tools/ci-ios.py").read_text()
        build = source[source.index("def prepare("):source.index('"build-for-testing"]')]
        self.assertIn('"-enableCodeCoverage", "YES"', build)

    def test_repository_floor_names_known_areas(self):
        floors = json.loads((ROOT / "config/native-coverage-floor.json").read_text())["areas"]
        self.assertTrue(floors)
        self.assertLessEqual(set(floors), set(self.module.COVERAGE_AREAS))
        for value in floors.values():
            self.assertTrue(value is None or 0 <= value <= 100)


if __name__ == "__main__":
    unittest.main()
