#!/usr/bin/env python3
"""Own exhaustive same-host CI execution without changing the local aggregate lane."""
import argparse
import collections
import contextlib
import errno
import fcntl
import importlib.util
import hashlib
import json
import math
import os
import pathlib
import platform
import plistlib
import re
import select
import shutil
import signal
import stat
import statistics
import subprocess
import sys
import tempfile
import time
import uuid

ROOT = pathlib.Path(__file__).resolve().parents[1]
UI_BUNDLE = "VeyrandiUITests"
BATCH_COUNT = 8
NATIVE_LANES = (*(f"ui-{index}" for index in range(BATCH_COUNT)), "unit", "e2e", "snapshot", "ipad")
PICKER_FIXTURE_CLASSES = {"NativeEntryTests", "NativeOwnerImageUITests", "NativeSectionSheetTests"}
UNIT_BUNDLES = {"Veyrandi" + name + "Tests" for name in (
    "Core", "Motion", "Typography", "Card", "Shell", "Application", "Integrations", "Persistence")}
ALL_BUNDLES = UNIT_BUNDLES | {UI_BUNDLE, "VeyrandiE2ETests", "VeyrandiSnapshotTests"}
COVERAGE_AREAS = ("App", "Widgets", "Share")
UI_IDENTIFIER = re.compile(r"[A-Za-z_][A-Za-z_0-9]*/test[A-Za-z_0-9]+\(\)\Z")
XCODE_BUILD = "27B52"
SDK_VERSION = "27.2"
RUNTIME = "com.apple.CoreSimulator.SimRuntime.iOS-27-0"
PHONE_TYPE = "com.apple.CoreSimulator.SimDeviceType.iPhone-17"
IPAD_TYPE = "com.apple.CoreSimulator.SimDeviceType.iPad-Pro-11-inch-M5-12GB"
PHASE_SECONDS = {"source": 3600, "release": 3600, "semantic": 14400, "prepare": 3000,
                 "native": 3000, "finalize": 600, "record": 1200, "build": 4500}
_active_deadline = None


@contextlib.contextmanager
def admitted_phase(phase):
    """Bound admitted coordinator work in this process, including its ownership cleanup."""
    global _active_deadline
    require_gate()
    if _active_deadline is not None or signal.getitimer(signal.ITIMER_REAL) != (0.0, 0.0):
        raise ValueError("An admitted phase requires its own single deadline owner.")
    state = {"phase": phase, "seconds": PHASE_SECONDS[phase], "expired": False, "deferred": 0}
    previous = signal.getsignal(signal.SIGALRM)
    def expire(_number, _frame):
        state["expired"] = True
        if state["deferred"] == 0:
            raise phase_timeout(state)
    _active_deadline = state
    error = None
    try:
        signal.signal(signal.SIGALRM, expire)
        signal.setitimer(signal.ITIMER_REAL, state["seconds"])
        yield
    except BaseException as caught:
        error = caught
        raise
    finally:
        try:
            with defer_phase_deadline(error):
                signal.setitimer(signal.ITIMER_REAL, 0)
        finally:
            try:
                # The deferral context can itself be interrupted before it enters.
                signal.setitimer(signal.ITIMER_REAL, 0)
            finally:
                try:
                    signal.signal(signal.SIGALRM, previous)
                finally:
                    _active_deadline = None


def phase_timeout(state):
    return subprocess.TimeoutExpired("admitted " + state["phase"] + " execution", state["seconds"])


@contextlib.contextmanager
def defer_phase_deadline(original_error=None):
    """Finish only an existing bounded ownership receipt or cleanup before raising timeout."""
    state = _active_deadline
    if state is None:
        yield
        return
    error = original_error
    state["deferred"] += 1
    try:
        yield
    except BaseException as caught:
        error = caught
        raise
    finally:
        state["deferred"] -= 1
        if state["expired"] and state["deferred"] == 0:
            if error is None:
                raise phase_timeout(state)
            if not isinstance(error, subprocess.TimeoutExpired):
                error.add_note("The admitted phase deadline also expired during ownership cleanup.")



@contextlib.contextmanager
def owned_creation_receipt():
    """Assign the exact new resource and save its receipt before propagating cancellation."""
    with defer_phase_deadline():
        pending = []
        previous = {number: signal.signal(number, lambda value, _frame: pending.append(value))
                    for number in (signal.SIGINT, signal.SIGTERM)}
        error = None
        try:
            yield
        except BaseException as caught:
            error = caught
            raise
        finally:
            for number, handler in previous.items():
                signal.signal(number, handler)
            if pending and not isinstance(error, CIInterrupted):
                cancellation = CIInterrupted(pending[0])
                if error is not None:
                    cancellation.add_note("Owned resource creation also reported: " + str(error))
                raise cancellation


def run_phase(phase, command):
    require_gate()
    if phase not in ("source", "release", "semantic") or not command:
        raise ValueError("An external admitted phase requires a named script and command.")
    if (phase == "source" and command == ["./tools/check.sh", "host"]
            and sys.platform == "darwin" and os.environ.get("GITHUB_ACTIONS") == "true"
            and os.environ.get("RUNNER_ENVIRONMENT") == "github-hosted"):
        with tempfile.TemporaryDirectory(dir=os.environ["RUNNER_TEMP"], prefix="swiftpm-source-") as scratch:
            return owned_command(command, timeout=PHASE_SECONDS[phase],
                                 environment=dict(os.environ, VEYRANDI_PACKAGE_EVENTS=scratch),
                                 on_timeout=lambda: retain_package_events(pathlib.Path(scratch)))
    return owned_command(command, timeout=PHASE_SECONDS[phase])


def retain_package_events(scratch):
    # SwiftPM runs products in numeric order and merges their streams only after all products exit.
    streams = []
    for path in scratch.glob("swiftpm-test-output-*/event-stream-*.jsonl"):
        match = re.fullmatch(r"event-stream-(\d+)-(Veyrandi[A-Za-z]+Tests)\.jsonl", path.name)
        if match and not path.parent.is_symlink() and path.is_file() and not path.is_symlink():
            streams.append((int(match[1]), match[2], path))
    if not streams:
        return
    _, product, stream = max(streams)
    running = {}
    ordinals = {}
    status = "No run start recorded"
    # Read only a snapshot of complete records. The runner can still be appending its final event.
    with stream.open("rb") as handle:
        size = os.fstat(handle.fileno()).st_size
        within_limit = size <= 64 * 1024 * 1024
        if not within_limit:
            status = "Event stream exceeds the diagnostic size limit"
        else:
            for line in handle.read(size).splitlines(keepends=True):
                if not line.endswith(b"\n"):
                    break
                record = json.loads(line)
                payload = record["payload"]
                kind = payload["kind"]
                test = payload.get("id") if record["kind"] == "test" else payload.get("testID")
                if record["kind"] == "event" and kind in {"runStarted", "runEnded"}:
                    status = "Run started" if kind == "runStarted" else "Run ended"
                if not isinstance(test, str) or not test.startswith(product + "."):
                    continue
                if record["kind"] == "test" and kind == "function" and re.fullmatch(r"[A-Za-z0-9._:/()]{1,384}", test):
                    ordinals[test] = {case["id"]: i for i, case in enumerate(payload.get("_testCases") or (), 1)}
                elif record["kind"] == "event" and test in ordinals:
                    if kind == "testStarted":
                        running[test] = set()
                    elif kind == "testEnded":
                        running.pop(test, None)
                    elif kind in {"testCaseStarted", "testCaseEnded"} and test in running:
                        ordinal = ordinals[test].get(payload.get("_testCase", {}).get("id"))
                        if ordinal is not None:
                            if kind == "testCaseStarted":
                                running[test].add(ordinal)
                            else:
                                running[test].discard(ordinal)
    lines = [f"SwiftPM test product: {product}", status]
    if within_limit:
        lines.append(f"Started tests without an end event: {len(running)}")
    for test, cases in sorted(running.items()):
        suffix = " (open parameter cases: " + ", ".join(map(str, sorted(cases))) + ")" if cases else ""
        lines.append(test + suffix)
    output = ROOT / ".local-output" / "check" / "swiftpm-timeout.log"
    reject_symlink_ancestors(output.parent)
    with output.open("x") as handle:
        handle.write("\n".join(lines) + "\n")


class CIInterrupted(BaseException):
    def __init__(self, number):
        self.code = 128 + number
        super().__init__("Cancelled by signal " + str(number))


def cancel(number, _frame):
    raise CIInterrupted(number)


def load_verifier():
    spec = importlib.util.spec_from_file_location("ci_result_verifier", ROOT / "tools/verify-test-results.py")
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def canonical_inventory(entries):
    load_verifier().expected_cases(entries)
    for entry in entries:
        if entry["bundle"] != UI_BUNDLE or UI_IDENTIFIER.fullmatch(entry["identifier"]) is None:
            raise ValueError("Compiled UI inventory contains an unsupported or unsafe selector.")
    return sorted(entries, key=lambda entry: entry["identifier"])


def decode_discovery(raw):
    if not isinstance(raw, dict) or set(raw) != {"errors", "values"} or raw["errors"] != [] or not isinstance(raw["values"], list) or len(raw["values"]) != 1:
        raise ValueError("Unsupported SDK flat discovery schema or reported discovery error.")
    value = raw["values"][0]
    if not isinstance(value, dict) or set(value) != {"testPlan", "disabledTests", "enabledTests"} or value["testPlan"] != "Veyrandi" or value["disabledTests"] != [] or not isinstance(value["enabledTests"], list) or not value["enabledTests"]:
        raise ValueError("SDK discovery must contain the complete enabled Veyrandi plan without disabled tests.")
    entries = []
    for item in value["enabledTests"]:
        if not isinstance(item, dict) or set(item) != {"identifier"} or not isinstance(item["identifier"], str) or "/" not in item["identifier"]:
            raise ValueError("Unsupported SDK flat test identifier record.")
        bundle, identifier = item["identifier"].split("/", 1)
        if bundle not in ALL_BUNDLES:
            raise ValueError("SDK discovery contains a foreign test bundle.")
        entries.append({"bundle": bundle, "identifier": identifier})
    load_verifier().expected_cases(entries)
    if {item["bundle"] for item in entries} != ALL_BUNDLES:
        raise ValueError("SDK discovery must include all eleven compiled test bundles.")
    canonical_inventory([item for item in entries if item["bundle"] == UI_BUNDLE])
    return sorted(entries, key=lambda item: (item["bundle"], item["identifier"]))


def partition(entries, timings=None):
    entries = canonical_inventory(entries)
    classes = collections.defaultdict(list)
    for entry in entries:
        classes[entry["identifier"].split("/")[0]].append(entry)
    if len(classes) < BATCH_COUNT:
        raise ValueError("Eight nonempty class-atomic UI batches require at least eight discovered classes.")
    batches = [{"id": f"ui-{index}", "inventory": []} for index in range(BATCH_COUNT)]
    if timings is None:
        timings = json.loads((ROOT / "config/ci-ui-test-milliseconds.json").read_text())
    if not timings or any(type(value) is not int or value <= 0 for value in timings.values()):
        raise ValueError("UI test timings must be positive integer milliseconds.")
    fallback = statistics.median(timings.values())
    estimates = {name: sum(timings.get(case["identifier"], fallback) for case in cases)
                 for name, cases in classes.items()}
    loads = [0.0] * BATCH_COUNT
    for name in sorted(classes, key=lambda name: (-estimates[name], name)):
        index = min(range(BATCH_COUNT), key=lambda index: (loads[index], index))
        batches[index]["inventory"].extend(classes[name])
        loads[index] += estimates[name]
    for batch in batches:
        batch["inventory"] = canonical_inventory(batch["inventory"])
    flattened = [entry for batch in batches for entry in batch["inventory"]]
    if canonical_inventory(flattened) != entries:
        raise ValueError("UI partition does not preserve its exact distinct compiled union.")
    return {"uiInventory": entries, "batches": batches}


def coverage_plan(entries):
    verifier = load_verifier()
    verifier.expected_cases(entries)
    if {entry["bundle"] for entry in entries} != ALL_BUNDLES:
        raise ValueError("Compiled discovery must contain all eleven exact test bundles.")
    entries = sorted(entries, key=lambda item: (item["bundle"], item["identifier"]))
    ui_entries = [entry for entry in entries if entry["bundle"] == UI_BUNDLE]
    plan = partition(ui_entries)
    ipad = [{"bundle": UI_BUNDLE, "identifier": identifier} for identifier in sorted(verifier.IPAD_CASES)]
    ui_cases = {(entry["bundle"], entry["identifier"]) for entry in plan["uiInventory"]}
    if any((entry["bundle"], entry["identifier"]) not in ui_cases for entry in ipad):
        raise ValueError("The exact iPad cases must all exist in compiled UI discovery.")
    plan["inventory"] = entries
    plan["lanes"] = {
        "unit": [entry for entry in entries if entry["bundle"] in UNIT_BUNDLES],
        "e2e": [entry for entry in entries if entry["bundle"] == "VeyrandiE2ETests"],
        "snapshot": [entry for entry in entries if entry["bundle"] == "VeyrandiSnapshotTests"],
        "ipad": ipad,
    }
    return plan


def aggregate(plan, results, lanes=None):
    if coverage_plan(plan["inventory"]) != plan:
        raise ValueError("The plan differs from its exhaustive compiled inventory.")
    every = {item["id"]: item["inventory"] for item in plan["batches"]} | plan["lanes"]
    lanes = tuple(every) if lanes is None else lanes
    ui = {name for name in lanes if name.startswith("ui-")}
    if not lanes or len(set(lanes)) != len(lanes) or set(lanes) - set(every) \
            or ui not in (set(), {name for name in every if name.startswith("ui-")}):
        raise ValueError("The required lanes must be distinct known lanes and all UI batches or none.")
    jobs = {name: every[name] for name in lanes}
    if {path.name for path in results.iterdir()} != {name + ".json" for name in jobs}:
        raise ValueError(f"The child result inventory must contain the {len(jobs)} distinct expected jobs.")
    verifier = load_verifier()
    actual_ui = []
    total = 0
    for name, expected in jobs.items():
        path = results / (name + ".json")
        if path.is_symlink() or not path.is_file():
            raise ValueError("The child result must be a regular JSON file.")
        child = json.loads(path.read_text())
        if child.get("id") != name or type(child.get("exit_code")) is not int or child["exit_code"] != 0:
            raise ValueError("A child command failed, was cancelled, or has the wrong identity.")
        total += verifier.verify("ui" if name.startswith("ui-") else name,
                                 child["summary"], child["tests"], expected)
        if name.startswith("ui-"):
            actual_ui += [{"bundle": bundle, "identifier": identifier}
                          for bundle, identifier, _ in verifier.test_cases(child["tests"].get("testNodes"))]
    if ui and canonical_inventory(actual_ui) != plan["uiInventory"]:
        raise ValueError("The executed UI union differs from its exact compiled discovery.")
    return len(jobs), total


def coverage_files(report):
    files = {}
    for target in report["targets"]:
        for item in target.get("files", []):
            path = pathlib.Path(item["path"])
            if not path.is_absolute() or not path.is_relative_to(ROOT):
                continue
            relative = path.relative_to(ROOT).as_posix()
            if relative.split("/")[0] not in COVERAGE_AREAS:
                continue
            covered, executable = item["coveredLines"], item["executableLines"]
            if type(covered) is not int or type(executable) is not int or not 0 <= covered <= executable:
                raise ValueError("The SDK coverage report has invalid line counts.")
            if not executable:
                continue
            old = files.get(relative, (0, 0))
            files[relative] = [max(old[0], covered), max(old[1], executable)]
    return files


def native_coverage(children):
    files = {}
    for child in children:
        if type(child.get("coverage")) is not dict:
            raise ValueError("A child result has no native coverage.")
        for name, (covered, executable) in child["coverage"].items():
            old = files.get(name, (0, 0))
            files[name] = (max(old[0], covered), max(old[1], executable))
    areas = {}
    for name, (covered, executable) in files.items():
        old = areas.get(name.split("/")[0], (0, 0))
        areas[name.split("/")[0]] = (old[0] + covered, old[1] + executable)
    return areas


def coverage_errors(areas, floors):
    errors = []
    for area in sorted(set(floors) | set(areas)):
        covered, executable = areas.get(area, (0, 0))
        value = math.floor(10000 * covered / executable) / 100 if executable else None
        if area not in floors:
            errors.append(f"{area}: {value}% of {executable} lines has no floor. Add it to config/native-coverage-floor.json.")
        elif value is None:
            errors.append(f"{area}: no native coverage data. Run its code in a test, or remove its floor; "
                          "a report path outside this checkout also drops data.")
        elif floors[area] is None:
            errors.append(f"{area}: {value}% of {executable} lines. Set its floor in "
                          f"config/native-coverage-floor.json to {math.floor(value)}.")
        elif value < floors[area]:
            errors.append(f"{area}: {value}% of {executable} lines is below the floor {floors[area]}%.")
    return errors


def write_json(path, value):
    path.write_text(json.dumps(value, indent=2) + "\n", encoding="utf-8")


def write_plan(plan, output):
    output.mkdir(mode=0o700)
    write_json(output / "plan.json", plan)
    for batch in plan["batches"]:
        selectors = [UI_BUNDLE + "/" + entry["identifier"].removesuffix("()") for entry in batch["inventory"]]
        (output / (batch["id"] + ".txt")).write_text("\n".join(selectors) + "\n")


def source_state():
    def git(*arguments):
        return subprocess.check_output(["git", *arguments], cwd=ROOT)
    paths = git("ls-files", "--cached", "--others", "--exclude-standard", "-z").decode().split("\0")
    files = {}
    for name in sorted(set(paths) - {""}):
        relative = pathlib.PurePosixPath(name)
        if relative.is_absolute() or ".." in relative.parts:
            raise ValueError("Invalid source path in Git inventory.")
        path = ROOT / name
        mode = path.lstat().st_mode
        if stat.S_ISLNK(mode):
            value = b"symlink\0" + os.readlink(path).encode()
        elif stat.S_ISREG(mode):
            value = str(stat.S_IMODE(mode)).encode() + b"\0" + path.read_bytes()
        else:
            raise ValueError("Source inventory contains a non-file entry.")
        files[name] = hashlib.sha256(value).hexdigest()
    return {"root": str(ROOT), "head": git("rev-parse", "HEAD").decode().strip(), "files": files,
            "index": hashlib.sha256(git("ls-files", "--stage", "-z")).hexdigest(),
            "status": hashlib.sha256(git("status", "--porcelain=v1", "--untracked-files=all", "-z")).hexdigest()}


def validate_identity(identity):
    keys = {"repository", "repository_id", "run_id", "attempt", "commit", "host", "sdk"}
    if not isinstance(identity, dict) or set(identity) != keys or identity["repository"] != "po4yka/veyrandi":
        raise ValueError("Invalid private CI cache identity.")
    for key in ("repository_id", "run_id", "attempt"):
        if not isinstance(identity[key], str) or re.fullmatch(r"[1-9][0-9]*", identity[key]) is None:
            raise ValueError("Invalid CI run/attempt identity.")
    for key, length in (("commit", 40), ("host", 64)):
        if not isinstance(identity[key], str) or re.fullmatch("[0-9a-f]{" + str(length) + "}", identity[key]) is None:
            raise ValueError("Invalid source or host identity.")
    sdk = identity["sdk"]
    if not isinstance(sdk, dict) or set(sdk) != {"xcode", "sdk", "runtime", "arch"} or any(
        not isinstance(value, str) or not value for value in sdk.values()
    ):
        raise ValueError("Invalid SDK identity.")


def reject_symlink_ancestors(path):
    if not path.is_absolute() or ".." in path.parts:
        raise ValueError("The private cache must use an absolute path without traversal.")
    for parent in reversed([path, *path.parents]):
        try:
            mode = parent.lstat().st_mode
        except FileNotFoundError:
            continue
        if stat.S_ISLNK(mode):
            raise ValueError("The private cache path cannot contain a symlink ancestor.")
        if not stat.S_ISDIR(mode):
            raise ValueError("The private cache path must contain directories only.")


def private_directory(path, create=False):
    reject_symlink_ancestors(path)
    if create:
        path.mkdir(mode=0o700, exist_ok=True)
    metadata = path.stat(follow_symlinks=False)
    if metadata.st_uid != os.getuid() or stat.S_IMODE(metadata.st_mode) != 0o700:
        raise ValueError("The private cache directory must be owned by this uid with mode0700.")


def cache_path(base, identity, create=False):
    validate_identity(identity)
    base = base.expanduser().absolute()
    reject_symlink_ancestors(base)
    if create and not base.exists():
        base.mkdir(mode=0o700, parents=True)
    private_directory(base)
    current = base
    components = [identity["repository_id"], identity["run_id"], identity["attempt"] + "-" + identity["commit"]]
    for component in components:
        current = current / component
        private_directory(current, create=create)
    return current


def cache_owner(path):
    marker = path / "owner.json"
    metadata = marker.lstat()
    if not stat.S_ISREG(metadata.st_mode) or metadata.st_uid != os.getuid():
        raise ValueError("Invalid private cache owner file.")
    return json.loads(marker.read_text())


def product_state(products):
    reject_symlink_ancestors(products)
    if not products.is_dir():
        raise ValueError("The signed product directory is missing.")
    files = {}
    for path in sorted(products.rglob("*")):
        metadata = path.lstat()
        if metadata.st_uid != os.getuid():
            raise ValueError("The signed product has a different owner.")
        if stat.S_ISLNK(metadata.st_mode):
            try:
                path.resolve(strict=True).relative_to(products)
            except (ValueError, OSError, RuntimeError) as error:
                raise ValueError("Product framework links must have an internal target.") from error
            value = b"symlink\0" + os.readlink(path).encode()
        elif stat.S_ISREG(metadata.st_mode):
            value = str(stat.S_IMODE(metadata.st_mode)).encode() + b"\0" + path.read_bytes()
        elif stat.S_ISDIR(metadata.st_mode):
            value = b"directory\0" + str(stat.S_IMODE(metadata.st_mode)).encode()
        else:
            raise ValueError("Unsupported signed product entry.")
        files[str(path.relative_to(products))] = hashlib.sha256(value).hexdigest()
    if not files:
        raise ValueError("The signed product directory is empty.")
    return files


def owned_cache(base, identity):
    try:
        cache = cache_path(base, identity)
    except FileNotFoundError as error:
        raise ValueError("Current-attempt native products are missing. Re-run all jobs to prepare this attempt; "
                         "rerunning failed jobs alone cannot reuse a cleaned earlier attempt.") from error
    owner = cache_owner(cache)
    if owner.get("format") != 1 or owner.get("identity") != identity or owner.get("uid") != os.getuid():
        raise ValueError("Private cache owner, host or SDK identity differs.")
    metadata = cache.stat(follow_symlinks=False)
    if owner.get("inode") != metadata.st_ino or owner.get("device") != metadata.st_dev:
        raise ValueError("Private cache directory identity differs.")
    source = owner.get("source", {})
    head = subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=ROOT, text=True).strip()
    if source.get("root") != str(ROOT) or source.get("head") != identity["commit"] or head != identity["commit"]:
        raise ValueError("Private cache source or dirty index checkout identity differs.")
    return cache, owner


def check_cache(base, identity, products=True):
    cache, owner = owned_cache(base, identity)
    if owner.get("source") != source_state():
        raise ValueError("Private cache source or dirty index state differs.")
    if products:
        if "products" not in owner:
            raise ValueError("The signed product inventory must be sealed before reuse.")
        relative = pathlib.PurePosixPath(owner["products"]["path"])
        if relative.is_absolute() or ".." in relative.parts:
            raise ValueError("Invalid product directory in private cache.")
        if product_state(cache / relative) != owner["products"]["files"]:
            raise ValueError("The immutable signed product inventory changed.")
        if "plan" in owner:
            if sealed_file(cache, owner["plan"]) != owner["plan"]["sha256"]:
                raise ValueError("The immutable compiled plan changed.")
        if "discovery" in owner and sealed_file(cache, owner["discovery"]) != owner["discovery"]["sha256"]:
            raise ValueError("The immutable compiled discovery changed.")
    return cache, owner


def sealed_file(cache, item):
    relative = pathlib.PurePosixPath(item["path"])
    if relative.is_absolute() or ".." in relative.parts:
        raise ValueError("Invalid sealed metadata path in private cache.")
    path = cache / relative
    reject_symlink_ancestors(path.parent)
    if path.is_symlink() or not path.is_file():
        raise ValueError("Sealed metadata must be a regular file.")
    return hashlib.sha256(path.read_bytes()).hexdigest()


def current_identity():
    identity = {key: os.environ[environment] for key, environment in (
        ("repository", "GITHUB_REPOSITORY"), ("repository_id", "GITHUB_REPOSITORY_ID"),
        ("run_id", "GITHUB_RUN_ID"), ("attempt", "GITHUB_RUN_ATTEMPT"), ("commit", "GITHUB_SHA"))}
    head = subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=ROOT, text=True).strip()
    xcode = subprocess.check_output(["xcrun", "xcodebuild", "-version"], text=True, timeout=30).strip().splitlines()
    sdk = subprocess.check_output(["xcrun", "--sdk", "iphonesimulator", "--show-sdk-version"],
                                  text=True, timeout=30).strip()
    if head != identity["commit"] or not xcode or xcode[-1] != "Build version " + XCODE_BUILD or sdk != SDK_VERSION or platform.machine() != "arm64":
        raise ValueError("CI source, architecture, Xcode or SDK does not match the required configuration.")
    boot_id = subprocess.check_output(["sysctl", "-n", "kern.bootsessionuuid"], text=True, timeout=30).strip()
    if not boot_id:
        raise ValueError("The private runner host identity is unavailable.")
    identity["host"] = hashlib.sha256((platform.node() + "\0" + boot_id).encode()).hexdigest()
    identity["sdk"] = {"xcode": XCODE_BUILD, "sdk": sdk, "runtime": "24A434", "arch": platform.machine()}
    validate_identity(identity)
    return identity


def require_gate():
    if os.environ.get("GITHUB_ACTIONS") == "true":
        return  # A GitHub-hosted runner has no shared build slot.
    if os.environ.get("BUILD_GATE_HELD") != "1":
        raise ValueError("Invoke this heavy entrypoint through the machine build-gate.")


def diagnostic_context(job):
    if job not in ("source", "prepare", "finalize", "recording", "unit", "e2e", "snapshot", "ipad") \
            and re.fullmatch(r"ui-[0-7]", job) is None:
        raise ValueError("Unknown diagnostic job.")
    identity = {key: os.environ[environment] for key, environment in (
        ("repository", "GITHUB_REPOSITORY"), ("repository_id", "GITHUB_REPOSITORY_ID"),
        ("run_id", "GITHUB_RUN_ID"), ("attempt", "GITHUB_RUN_ATTEMPT"), ("commit", "GITHUB_SHA"))}
    if identity["repository"] != "po4yka/veyrandi" or any(
        re.fullmatch(r"[1-9][0-9]*", identity[key]) is None for key in ("repository_id", "run_id", "attempt")
    ) or re.fullmatch(r"[0-9a-f]{40}", identity["commit"]) is None:
        raise ValueError("Invalid diagnostic workflow identity.")
    output = ROOT / ".local-output/compact-test-diagnostics" / (identity["run_id"] + "-" + identity["attempt"]) / job
    reject_symlink_ancestors(output)
    return identity, output


def diagnostic_results(job, identity):
    if job in ("source", "prepare", "finalize", "recording"):
        return []
    child = ROOT / (".local-output/ci-child-" + job)
    path = child / "receipt.json"
    reject_symlink_ancestors(path.parent)
    if not path.exists() or not stat.S_ISREG(path.lstat().st_mode) or path.lstat().st_uid != os.getuid():
        raise ValueError("The current native diagnostic receipt is missing or not owned.")
    receipt = json.loads(path.read_text())
    if not isinstance(receipt, dict):
        raise ValueError("The current native diagnostic receipt must be an object.")
    saved = receipt.get("identity")
    validate_identity(saved)
    if any(saved[key] != value for key, value in identity.items()) \
            or receipt.get("id") != job or receipt.get("checkout") != str(ROOT):
        raise ValueError("The native diagnostic receipt belongs to another workflow or job.")
    if "result" not in receipt:
        # The lane stopped before it named a result bundle, for example while the device booted.
        return []
    relative = pathlib.PurePosixPath(receipt["result"])
    prefix = "tests-" + job + "-"
    if relative.parent != pathlib.PurePosixPath(".local-output") or not relative.name.startswith(prefix) \
            or not relative.name.endswith(".xcresult"):
        raise ValueError("The current native diagnostic result path is unsafe.")
    uuid.UUID(relative.name.removeprefix(prefix).removesuffix(".xcresult"))
    result = ROOT / relative
    reject_symlink_ancestors(result)
    return [result]


def collect_diagnostics(phase, job):
    if phase not in ("compact", "failures"):
        raise ValueError("Unknown bounded diagnostic collector.")
    identity, output = diagnostic_context(job)
    results = diagnostic_results(job, identity)
    command = [sys.executable, str(ROOT / "tools/export-test-diagnostics.py"),
               "--results-dir", str(ROOT / ".local-output"), "--output-dir", str(output)]
    for result in results:
        command += ["--result-bundle", str(result)]
    if phase == "failures":
        command.append("--export-failures")
    return owned_command(command, timeout=60 if phase == "compact" else 180)


def initialize_cache(base, identity):
    cache = cache_path(base, identity, create=True)
    current_source = source_state()
    if current_source["head"] != identity["commit"]:
        raise ValueError("Private cache source commit differs.")
    metadata = cache.stat(follow_symlinks=False)
    owner = {"format": 1, "identity": identity, "uid": os.getuid(), "source": current_source,
             "inode": metadata.st_ino, "device": metadata.st_dev}
    with (cache / "owner.json").open("x") as stream:
        json.dump(owner, stream, indent=2)
    return cache


def purge_cache(base, identity):
    with defer_phase_deadline(sys.exception()):
        cache, owner = owned_cache(base, identity)
        if not shutil.rmtree.avoids_symlink_attacks:
            raise ValueError("Safe cache removal is unavailable on this interpreter.")
        descriptor = os.open(cache.parent, os.O_RDONLY | os.O_DIRECTORY | os.O_NOFOLLOW)
        try:
            metadata = os.stat(cache.name, dir_fd=descriptor, follow_symlinks=False)
            if metadata.st_ino != owner["inode"] or metadata.st_dev != owner["device"] or not stat.S_ISDIR(metadata.st_mode):
                raise ValueError("Private cache changed before owned cleanup.")
            shutil.rmtree(cache.name, dir_fd=descriptor)
        finally:
            os.close(descriptor)
        return cache


def retain_analysis(base, identity):
    cache, _owner = owned_cache(base, identity)
    output = ROOT / ".local-output"
    for directory in cache.glob("static-analysis.*"):
        reject_symlink_ancestors(directory)
        destination = output / directory.name
        for pattern in ("*.log", "scope/*", "ios/*.log", "ios/scope/*", "host/*.log", "host/scope/*"):
            for source in directory.glob(pattern):
                if source.is_symlink():
                    raise ValueError("Analysis diagnostic must not be a symlink.")
                if source.is_file():
                    target = destination / source.relative_to(directory)
                    reject_symlink_ancestors(target.parent)
                    target.parent.mkdir(parents=True, exist_ok=True)
                    if target.is_symlink():
                        raise ValueError("Analysis diagnostic destination must not be a symlink.")
                    shutil.copyfile(source, target)


def execution_command(derived, output, device, lane, expected, result):
    # A run from an .xctestrun file records no coverage with Xcode 27.2; a scheme run on the signed
    # DerivedData does, and it writes only Logs and Build/ProfileData/<device> there.
    command = ["xcodebuild", "-jobs", "4", "-project", str(ROOT / "Veyrandi.xcodeproj"), "-scheme", "Veyrandi",
               "-configuration", "Debug",
               "-destination", "platform=iOS Simulator,id=" + device,
               "-parallel-testing-enabled", "NO", "-derivedDataPath", str(derived),
               "-disableAutomaticPackageResolution", "-onlyUsePackageVersionsFromResolvedFile",
               "-enableCodeCoverage", "YES", "-resultBundlePath", str(result)]
    if re.fullmatch(r"ui-[0-7]", lane) or lane == "ipad":
        cases = canonical_inventory(expected)
        response = output / "selectors.txt"
        with response.open("x") as stream:
            stream.write("\n".join(UI_BUNDLE + "/" + item["identifier"].removesuffix("()") for item in cases) + "\n")
        command += ["-only-testing", "@" + str(response)]
    elif lane in ("unit", "e2e", "snapshot"):
        bundles = UNIT_BUNDLES if lane == "unit" else {"VeyrandiE2ETests" if lane == "e2e" else "VeyrandiSnapshotTests"}
        if {item["bundle"] for item in expected} != bundles:
            raise ValueError("The complete native lane has a different bundle inventory.")
        command += ["-only-testing:" + name for name in sorted(bundles)]
    else:
        raise ValueError("Unknown native CI lane.")
    return command + ["test-without-building"]


def known_process_state(state):
    # macOS ps shows "?E" for a process that is still exiting; it is live until it becomes a zombie.
    return state[0] in "ADILRSTUWXZ" or (state[0] == "?" and "E" in state[1:])


def owned_direct_child_is_zombie(process):
    if process.returncode is not None:
        raise ValueError("Refuse late-exit proof after the owned child was reaped.")
    snapshot = subprocess.run(["ps", "-p", str(process.pid), "-o", "pid=,ppid=,pgid=,uid=,stat="],
                              capture_output=True, text=True, timeout=1, check=True,
                              env=dict(os.environ, COMMAND_MODE="unix2003"))
    fields = snapshot.stdout.split()
    if len(fields) != 5 or not all(value.isdecimal() for value in fields[:4]) or not fields[4]:
        raise ValueError("Owned direct-child exit proof is malformed or not unique.")
    if list(map(int, fields[:4])) != [process.pid, os.getpid(), process.pid, os.geteuid()]:
        raise ValueError("Owned direct-child exit proof has a different identity.")
    if not known_process_state(fields[4]):
        raise ValueError("Owned direct-child exit proof contains an unknown process state.")
    return process.returncode is None and fields[4].startswith("Z")


def observe_owned_exit(process, timeout):
    # Keep the exited leader unreaped, so its PID/group cannot be recycled during cleanup.
    with contextlib.closing(select.kqueue()) as queue:
        event = select.kevent(process.pid, filter=select.KQ_FILTER_PROC,
                              flags=select.KQ_EV_ADD | select.KQ_EV_ONESHOT, fflags=select.KQ_NOTE_EXIT)
        events = queue.control([event], 1, timeout)
        if not events:
            raise subprocess.TimeoutExpired(process.args, timeout)
        result = events[0]
        if result.flags & select.KQ_EV_ERROR:
            error = OSError(result.data, "Owned child exit observation failed.")
            if (result.data == errno.ESRCH and result.ident == process.pid
                    and result.filter == select.KQ_FILTER_PROC and result.fflags & select.KQ_NOTE_EXIT):
                try:
                    if owned_direct_child_is_zombie(process):
                        return  # Only observation is complete; group cleanup still owns reaping.
                except subprocess.TimeoutExpired:
                    raise  # Preserve both metadata and admitted-phase deadlines.
                except (OSError, ValueError, subprocess.SubprocessError) as proof_error:
                    error.add_note("Late-exit proof failed: " + str(proof_error))
            raise error
        if result.ident != process.pid or result.filter != select.KQ_FILTER_PROC or not result.fflags & select.KQ_NOTE_EXIT:
            raise ValueError("Owned child exit observation returned a different event.")


def owned_group_has_live_members(process):
    if process.returncode is not None:
        raise ValueError("Refuse group cleanup after the owned leader was reaped.")
    snapshot = subprocess.run(["ps", "-g", str(process.pid), "-o", "pid=,pgid=,uid=,stat="],
                              capture_output=True, text=True, timeout=1, check=True,
                              env=dict(os.environ, COMMAND_MODE="unix2003"))
    members = []
    for line in snapshot.stdout.splitlines():
        fields = line.split()
        if len(fields) != 4 or not all(value.isdecimal() for value in fields[:3]) or not fields[3]:
            raise ValueError("Owned group metadata is malformed.")
        pid, group, uid = map(int, fields[:3])
        if group != process.pid:
            raise ValueError("Owned group metadata contains a different process group.")
        members.append((pid, uid, fields[3]))
    if sum(pid == process.pid for pid, _uid, _state in members) != 1:
        raise ValueError("Owned group metadata lacks its unreaped leader.")
    if any(uid != os.geteuid() for _pid, uid, _state in members):
        raise PermissionError("Owned group metadata contains a different effective user.")
    unknown = [(pid, state[:16]) for pid, _uid, state in members if not known_process_state(state)]
    if unknown:
        raise ValueError("Owned group metadata contains an unknown process state: " + repr(unknown[:8]))
    return any(not state.startswith("Z") for _pid, _uid, state in members)


def stop_owned_group(process):
    with defer_phase_deadline(sys.exception()):
        # start_new_session fixes this group to the direct child's PID; never use our group.
        group = process.pid
        if group == os.getpgrp():
            raise ValueError("Refuse cleanup of the CI parent process group.")
        if process.returncode is not None:
            raise ValueError("Refuse group cleanup after the owned leader was reaped.")
        pending = []
        previous = {number: signal.signal(number, lambda number, _frame: pending.append(number))
                    for number in (signal.SIGINT, signal.SIGTERM)}
        try:
            for number, allowance in ((signal.SIGINT, 2), (signal.SIGTERM, 2), (signal.SIGKILL, 1)):
                if not owned_group_has_live_members(process):
                    break
                try:
                    os.killpg(group, number)
                except ProcessLookupError:
                    break
                except OSError as error:
                    if isinstance(error, PermissionError):
                        try:
                            if not owned_group_has_live_members(process):
                                break  # A live descendant can exit between the snapshot and signal.
                        except (OSError, ValueError, subprocess.SubprocessError) as observation_error:
                            error.add_note("Owned group denial recheck failed: " + str(observation_error))
                    error.add_note(f"Owned process-group signal {number} failed for group {group}.")
                    raise
                deadline = time.monotonic() + allowance
                while time.monotonic() < deadline:
                    if not owned_group_has_live_members(process):
                        break
                    time.sleep(min(0.02, max(0, deadline - time.monotonic())))
                else:
                    continue
                break
            if owned_group_has_live_members(process):
                raise subprocess.TimeoutExpired("Owned process-group cleanup", 5)
            process.wait(timeout=1)
        except (OSError, ValueError, subprocess.SubprocessError) as group_error:
            # Group denial is still a failure; it must not skip reaping our direct child.
            try:
                if process.poll() is None:
                    process.kill()
                process.wait(timeout=3)
            except (OSError, subprocess.SubprocessError) as direct_error:
                group_error.add_note("Direct child reaping also failed: " + str(direct_error))
            if pending:
                cancellation = CIInterrupted(pending[0])
                cancellation.add_note("Owned process-group cleanup also failed: " + str(group_error))
                for note in getattr(group_error, "__notes__", []):
                    cancellation.add_note(note)
                raise cancellation from group_error
            raise
        finally:
            for number, handler in previous.items():
                signal.signal(number, handler)
        if pending:
            raise CIInterrupted(pending[0])


def owned_command(command, *, environment=None, stdout=None, stderr=None, timeout=None, on_timeout=None):
    process = None
    error = None
    try:
        with owned_creation_receipt():
            process = subprocess.Popen(command, cwd=ROOT, stdout=stdout, stderr=stderr,
                                       env=environment, start_new_session=True)
        observe_owned_exit(process, timeout)
    except BaseException as caught:
        error = caught
        if on_timeout and isinstance(caught, subprocess.TimeoutExpired) and caught.cmd == command:
            try:
                on_timeout()
            except Exception:
                caught.add_note("Could not retain SwiftPM test identifiers.")
        raise
    finally:
        try:
            if process is not None:
                stop_owned_group(process)
        except BaseException as cleanup_error:
            if error is None or (isinstance(cleanup_error, CIInterrupted) and not isinstance(error, CIInterrupted)):
                raise
            error.add_note("Owned command cleanup failed: " + str(cleanup_error))
            for note in getattr(cleanup_error, "__notes__", []):
                error.add_note(note)
    return process.returncode


def logged(command, path, environment=None):
    with path.open("w") as stream:
        code = owned_command(command, stdout=stream, stderr=subprocess.STDOUT, environment=environment)
    if code:
        with path.open("rb") as stream:
            stream.seek(max(0, path.stat().st_size - 16384))
            print(stream.read().decode(errors="replace"), file=sys.stderr)
    return code


def cached_plan(cache, owner):
    if "plan" not in owner:
        raise ValueError("The immutable compiled plan is missing. Re-run all jobs.")
    if sealed_file(cache, owner["plan"]) != owner["plan"]["sha256"]:
        raise ValueError("The immutable compiled plan changed.")
    plan = json.loads((cache / owner["plan"]["path"]).read_text())
    if coverage_plan(plan["inventory"]) != plan:
        raise ValueError("The compiled plan does not preserve its exact discovered inventory.")
    return plan


def signed_master(products):
    candidates = []
    for path in products.glob(f"Veyrandi_iphonesimulator{SDK_VERSION}-*.xctestrun"):
        if path.is_symlink() or not path.is_file():
            raise ValueError("The signed execution configuration must be a regular file.")
        configuration = plistlib.loads(path.read_bytes())
        metadata = configuration.get("__xctestrun_metadata__", {})
        if metadata.get("ContainerInfo", {}).get("SchemeName") == "Veyrandi" and set(configuration) == ALL_BUNDLES | {"__xctestrun_metadata__"}:
            candidates.append(path)
    if len(candidates) != 1:
        raise ValueError("Expected one signed Veyrandi Simulator configuration with all eleven test bundles.")
    return candidates[0]


def prepare(base, identity, plan_from=None):
    require_gate()
    cache, owner = check_cache(base, identity, products=False)
    if "products" in owner:
        raise ValueError("Preserve the existing signed products; re-run all jobs for a new attempt.")
    if plan_from is None:
        analysis = list(cache.glob("static-analysis.*"))
        if len(analysis) != 1:
            raise ValueError("Preparation requires this attempt's single fresh semantic analysis directory.")
        derived = analysis[0] / "DerivedData"
        reject_symlink_ancestors(derived)
        if not derived.is_dir():
            raise ValueError("The fresh analysis DerivedData is missing.")
    else:
        stage_discovery(cache, plan_from)
        derived = cache / "DerivedData"
        derived.mkdir(mode=0o700)
    try:
        common = ["xcodebuild", "-jobs", "4", "-parallel-testing-enabled", "NO"]
        build = common + ["-destination", "generic/platform=iOS Simulator",
                          "ARCHS=arm64", "ONLY_ACTIVE_ARCH=YES", "-project", str(ROOT / "Veyrandi.xcodeproj"), "-scheme", "Veyrandi",
                          "-configuration", "Debug", "-disableAutomaticPackageResolution",
                          "-onlyUsePackageVersionsFromResolvedFile", "-derivedDataPath", str(derived),
                          "-enableCodeCoverage", "YES",
                          "CODE_SIGNING_ALLOWED=YES", "CODE_SIGN_IDENTITY=-", "DEVELOPMENT_TEAM=", "build-for-testing"]
        if logged(build, ROOT / ".local-output/ci-signed-build.log"):
            raise ValueError("The current signed build-for-testing failed.")
        products = derived / "Build/Products"
        master = signed_master(products)
        # This validates the actual master without changing its environment or Products.
        child = ROOT / ".local-output/ci-prepare"
        child.mkdir(mode=0o700)
        configure_run(master, child / "execution.xctestrun", child / "snapshot-diffs", "unit", "")
        before = product_state(products)
        raw_path = cache / "discovery.json"
        if plan_from is None:
            with OwnedSimulator(identity, ROOT / ".local-output/ci-device-prepare", "prepare") as simulator:
                command = common + ["-destination", "platform=iOS Simulator,id=" + simulator.device,
                                    "-xctestrun", str(master), "-derivedDataPath", str(cache / "EnumerationData"),
                                    "-enumerate-tests", "-test-enumeration-style", "flat",
                                    "-test-enumeration-format", "json", "-test-enumeration-output-path", str(raw_path),
                                    "test-without-building"]
                if logged(command, ROOT / ".local-output/ci-enumeration.log"):
                    raise ValueError("The current compiled SDK discovery failed.")
            if product_state(products) != before:
                raise ValueError("SDK discovery changed the immutable signed products.")
            entries = decode_discovery(json.loads(raw_path.read_text()))
            plan = coverage_plan(entries)
            write_plan(plan, cache / "plan")
        check_cache(base, identity, products=False)
        owner.update(products={"path": str(products.relative_to(cache)), "files": before},
                     master=str(master.relative_to(cache)))
        seal_discovery(cache, owner)
        write_json(cache / "owner.json", owner)
        check_cache(base, identity)
    except BaseException as error:
        try:
            retain_analysis(base, identity)
            retain_facts(cache)
        except Exception as retention_error:
            error.add_note("Diagnostic retention also failed: " + str(retention_error))
        raise
    else:
        retain_analysis(base, identity)
        retain_facts(cache)


def stage_discovery(cache, source):
    """Take the compiled discovery of the preparation job and derive its plan again from it."""
    source = source.absolute()
    reject_symlink_ancestors(source)
    raw = source / "discovery.json"
    if raw.is_symlink() or not raw.is_file():
        raise ValueError("The received discovery must be a regular file.")
    shutil.copyfile(raw, cache / "discovery.json")
    write_plan(coverage_plan(decode_discovery(json.loads((cache / "discovery.json").read_text()))), cache / "plan")


def seal_discovery(cache, owner):
    for name, path in (("plan", cache / "plan/plan.json"), ("discovery", cache / "discovery.json")):
        owner[name] = {"path": str(path.relative_to(cache)), "sha256": hashlib.sha256(path.read_bytes()).hexdigest()}


def retain_facts(cache):
    output = ROOT / ".local-output/ci-facts"
    reject_symlink_ancestors(output)
    output.mkdir(mode=0o700, parents=True, exist_ok=True)
    for pattern in ("plan/plan.json", "discovery.json", "results/*.json"):
        for source in cache.glob(pattern):
            reject_symlink_ancestors(source.parent)
            if source.is_symlink() or not source.is_file():
                raise ValueError("Compiled diagnostic facts must be regular files.")
            destination = output / source.relative_to(cache)
            reject_symlink_ancestors(destination.parent)
            destination.parent.mkdir(parents=True, exist_ok=True)
            if destination.is_symlink():
                raise ValueError("Compiled diagnostic fact destination must be a regular file.")
            shutil.copyfile(source, destination)


def execute(base, identity, lane):
    require_gate()
    cache, owner = check_cache(base, identity)
    plan = cached_plan(cache, owner)
    jobs = {item["id"]: item["inventory"] for item in plan["batches"]} | plan["lanes"]
    if lane not in jobs:
        raise ValueError("Unknown native CI lane.")
    relative = pathlib.PurePosixPath(owner["master"])
    if relative.is_absolute() or ".." in relative.parts:
        raise ValueError("Invalid master execution configuration path.")
    master = cache / relative
    if not master.is_relative_to(cache / owner["products"]["path"]) or master.is_symlink():
        raise ValueError("The master execution configuration must stay inside signed Products.")
    output = ROOT / (".local-output/ci-child-" + lane)
    reject_symlink_ancestors(output)
    output.mkdir(mode=0o700)
    private_directory(output)
    expected = jobs[lane]
    write_json(output / "expected.json", expected)
    receipt = {"id": lane, "exit_code": 1, "identity": identity, "checkout": str(ROOT),
               "discovery_sha256": owner["discovery"]["sha256"]}
    original_error = None
    try:
        with OwnedSimulator(identity, ROOT / f".local-output/ci-device-{lane}", lane) as simulator:
            profile = ""
            if lane == "snapshot":
                profile = subprocess.check_output([sys.executable, "tools/snapshot_environment.py", simulator.device,
                                                   "--require-baselines"], cwd=ROOT, text=True).strip()
            configure_run(master, output / "execution.xctestrun", output / "snapshot-diffs",
                          "ui" if lane.startswith("ui-") else lane, profile)
            result = ROOT / (".local-output/tests-" + lane + "-" + str(uuid.uuid4()) + ".xcresult")
            receipt["result"] = str(result.relative_to(ROOT))
            write_json(output / "receipt.json", receipt)
            if any(item["bundle"] == UI_BUNDLE and item["identifier"].split("/", 1)[0] in PICKER_FIXTURE_CLASSES
                   for item in expected):
                if logged([sys.executable, "tools/stage-ui-fixtures.py", simulator.device],
                          output / "stage-ui-fixtures.log"):
                    raise ValueError("UI test fixture staging failed.")
            derived = (cache / owner["products"]["path"]).parents[1]
            command = execution_command(derived, output, simulator.device, lane, expected, result)
            # The scheme reads these settings from the environment; configure_run checked the master.
            # The virtual GPU of a hosted runner varies a few anti-aliased pixels by up to 3 of 255
            # (run 46805384320); snapshots there allow that perceptual difference.
            hosted = "1" if os.environ.get("GITHUB_ACTIONS") == "true" else "0"
            environment = dict(os.environ, TZ="UTC", SNAPSHOT_ARTIFACTS=str(output / "snapshot-diffs"),
                               VEYRANDI_RECORD_SNAPSHOTS="0", VEYRANDI_SNAPSHOT_PROFILE=profile,
                               VEYRANDI_HOSTED_RENDERER=hosted)
            receipt["exit_code"] = logged(command, ROOT / f".local-output/test-ios-{lane}.log", environment)
            for section in ("summary", "tests"):
                path = result.with_name(result.stem + "-" + section + ".json")
                code = logged(["xcrun", "xcresulttool", "get", "test-results", section, "--path", str(result)], path)
                if code:
                    raise ValueError("SDK " + section + " extraction failed.")
                receipt[section] = json.loads(path.read_text())
            load_verifier().verify("ui" if lane.startswith("ui-") else lane,
                                   receipt["summary"], receipt["tests"], expected)
            report = result.with_name(result.stem + "-coverage.json")
            with report.open("w") as stream, (output / "coverage.log").open("w") as errors:
                if owned_command(["xcrun", "xccov", "view", "--report", "--json", str(result)],
                                 stdout=stream, stderr=errors):
                    raise ValueError("SDK coverage extraction failed.")
            receipt["coverage"] = coverage_files(json.loads(report.read_text()))
            if receipt["exit_code"]:
                raise ValueError("The native command failed despite its reported result leaves.")
        check_cache(base, identity)
    except BaseException as error:
        original_error = error
        receipt["exit_code"] = getattr(error, "code", receipt["exit_code"] or 1)
        receipt["error"] = str(error)
        raise
    finally:
        try:
            write_json(output / "receipt.json", receipt)
            owned_cache(base, identity)
            results = cache / "results"
            reject_symlink_ancestors(results)
            results.mkdir(mode=0o700, exist_ok=True)
            with (results / (lane + ".json")).open("x") as stream:
                json.dump(receipt, stream, indent=2)
            retain_facts(cache)
        except Exception as retention_error:
            if original_error is None:
                raise
            original_error.add_note("Result receipt retention also failed: " + str(retention_error))


def verify_native_results(plan, results, lanes=None):
    jobs, count = aggregate(plan, results, lanes)
    print(f"Verified {jobs} compiled result inventories: {count} passed leaves.")
    children = [json.loads(path.read_text()) for path in sorted(results.glob("*.json"))]
    areas = native_coverage(children)
    for area, (covered, executable) in sorted(areas.items()):
        print(f"Native coverage {area}: {covered} of {executable} lines (per file, the best lane).")
    floors = json.loads((ROOT / "config/native-coverage-floor.json").read_text())["areas"]
    errors = coverage_errors(areas, floors)
    if errors:
        raise ValueError("Native coverage check failed:\n" + "\n".join(errors))


def finalize(base, identity, inputs=None):
    require_gate()
    cache, owner = owned_cache(base, identity)
    try:
        if inputs is not None:
            inputs = inputs.absolute()
            received = inputs / "results"
            reject_symlink_ancestors(received)
            receipts = sorted(received.glob("*.json")) if received.is_dir() else []
            if not receipts:
                raise ValueError("The received lane receipts are missing. Re-run all jobs.")
            for source in receipts:
                if source.is_symlink() or not source.is_file():
                    raise ValueError("A received lane receipt must be a regular file.")
                saved = json.loads(source.read_text()).get("identity")
                if not isinstance(saved, dict) or any(
                    saved.get(key) != identity.get(key) for key in ("repository", "repository_id", "run_id", "attempt", "commit")
                ):
                    raise ValueError("A received lane receipt belongs to another workflow run or commit: " + source.name)
            stage_discovery(cache, inputs)
            seal_discovery(cache, owner)
            write_json(cache / "owner.json", owner)
            results = cache / "results"
            results.mkdir(mode=0o700, exist_ok=True)
            for source in receipts:
                shutil.copyfile(source, results / source.name)
        retain_analysis(base, identity)
        retain_facts(cache)
        _cache, owner = check_cache(base, identity, products=inputs is None)
        plan = cached_plan(cache, owner)
        for name in ("SOURCE", "PREPARE", "NATIVE"):
            if os.environ.get("VEYRANDI_" + name + "_RESULT") != "success":
                raise ValueError("A required workflow job did not succeed: " + name.lower())
        verify_native_results(plan, cache / "results")
    finally:
        purge_cache(base, identity)


def record_candidates(identity):
    require_gate()
    if os.environ.get("GITHUB_EVENT_NAME") != "workflow_dispatch" or os.environ.get("VEYRANDI_RECORD_REQUEST") != "true":
        raise ValueError("Snapshot candidate recording requires the explicit dispatch input.")
    with OwnedSimulator(identity, ROOT / ".local-output/ci-device-snapshot", "snapshot") as simulator:
        code = owned_command(["./tools/record-snapshots.sh"],
                             environment=dict(os.environ, VEYRANDI_SIMULATOR_ID=simulator.device))
        if code:
            raise ValueError("Explicit candidate recording did not satisfy its recording verifier.")
    print("Snapshot candidates created for review; no normal comparison acceptance is claimed.")


def cleanup_device(identity):
    errors = []
    for lane in ("prepare", *NATIVE_LANES):
        try:
            cleanup_lane_device(identity, lane)
        except (OSError, ValueError, subprocess.SubprocessError) as error:
            errors.append(f"{lane}: {error}")
    if errors:
        raise ValueError("Owned Simulator recovery failed: " + "; ".join(errors))


def cleanup_lane_device(identity, lane):
    output = ROOT / f".local-output/ci-device-{lane}"
    reject_symlink_ancestors(output)
    path = output / "device.json"
    if not path.exists():
        return
    metadata = path.lstat()
    if not stat.S_ISREG(metadata.st_mode) or metadata.st_uid != os.getuid():
        raise ValueError("The saved Simulator owner must be a regular owned file.")
    owner = json.loads(path.read_text())
    if owner.get("identity") != identity or owner.get("checkout") != str(ROOT) or owner.get("uid") != os.getuid() \
            or owner.get("lane") != lane or owner.get("created") is not True:
        raise ValueError("The saved Simulator belongs to another job, host or checkout.")
    if owner.get("device_deleted"):
        return
    device = owner["device"]
    uuid.UUID(device)
    simulator = OwnedSimulator(identity, output, owner["lane"])
    inventory = json.loads(simulator.command("list", "devices", "--json"))["devices"]
    matches = [(runtime, item) for runtime, devices in inventory.items() for item in devices if item["udid"] == device]
    if not matches:
        owner.update(device_deleted=True, lease_held=False, finished=time.time())
        write_json(path, owner)
        return
    if len(matches) != 1 or matches[0][0] != owner["runtime"] or matches[0][1]["name"] != owner["name"] or matches[0][1]["deviceTypeIdentifier"] != owner["device_type"]:
        raise ValueError("The saved Simulator UUID now has a different owner or configuration.")
    lock = pathlib.Path("/tmp") / f"veyrandi-simulator-{os.getuid()}-{device}.lock"
    descriptor = os.open(lock, os.O_RDWR | os.O_CREAT | os.O_NOFOLLOW | os.O_CLOEXEC, 0o600)
    try:
        metadata = os.fstat(descriptor)
        if metadata.st_uid != os.getuid() or not stat.S_ISREG(metadata.st_mode):
            raise ValueError("Saved Simulator lease has an invalid owner or type.")
        fcntl.flock(descriptor, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except BaseException:
        os.close(descriptor)
        raise
    simulator.device, simulator.owner, simulator.lease, simulator.created = device, owner, descriptor, True
    simulator.owner["lease_held"] = True
    simulator.close()


def configure_run(master, output, artifacts, lane, profile):
    master = master.absolute()
    output = output.absolute()
    artifacts = artifacts.absolute()
    reject_symlink_ancestors(master.parent)
    private_directory(output.parent)
    reject_symlink_ancestors(artifacts)
    if master.is_symlink() or not master.is_file():
        raise ValueError("The master execution configuration must be a regular file.")
    if output.is_relative_to(master.parent) or artifacts.is_relative_to(master.parent):
        raise ValueError("Child configuration and artifacts must stay outside shared Products.")
    if not artifacts.is_relative_to(output.parent) or artifacts == output.parent:
        raise ValueError("Snapshot artifacts must stay inside the owned child directory.")
    profiles = json.loads((ROOT / "config/snapshot-environments.json").read_text())
    if (lane in ("all", "snapshot") and profile not in profiles) or (profile and profile not in profiles):
        raise ValueError("Snapshot comparison requires an explicit registered profile.")
    configuration = plistlib.loads(master.read_bytes())
    if not isinstance(configuration, dict) or set(configuration) != ALL_BUNDLES | {"__xctestrun_metadata__"}:
        raise ValueError("Unsupported xctestrun format or target inventory.")
    metadata = configuration["__xctestrun_metadata__"]
    if not isinstance(metadata, dict) or type(metadata.get("FormatVersion")) is not int or metadata["FormatVersion"] != 1:
        raise ValueError("Unsupported xctestrun format; the qualified producer uses format1.")
    fields = {"SNAPSHOT_ARTIFACTS", "VEYRANDI_RECORD_SNAPSHOTS", "VEYRANDI_SNAPSHOT_PROFILE"}
    for name in ALL_BUNDLES:
        target = configuration[name]
        if not isinstance(target, dict) or not isinstance(target.get("EnvironmentVariables"), dict):
            raise ValueError("The declared test environment is missing.")
        environment = target["EnvironmentVariables"]
        if not fields.issubset(environment) or any(not isinstance(value, str) for value in environment.values()):
            raise ValueError("The three declared test environment fields are required.")
        if target.get("OnlyTestIdentifiers") or target.get("SkipTestIdentifiers"):
            raise ValueError("The master must contain unfiltered complete test targets.")
        environment.update(SNAPSHOT_ARTIFACTS=str(artifacts), VEYRANDI_RECORD_SNAPSHOTS="0",
                           VEYRANDI_SNAPSHOT_PROFILE=profile)

    def expand(value):
        if isinstance(value, str):
            return value.replace("__TESTROOT__", str(master.parent))
        if isinstance(value, list):
            return [expand(item) for item in value]
        if isinstance(value, dict):
            return {key: expand(item) for key, item in value.items()}
        return value

    data = plistlib.dumps(expand(configuration))
    artifacts.mkdir(mode=0o700, parents=True, exist_ok=True)
    private_directory(artifacts)
    with output.open("xb") as stream:
        stream.write(data)


class OwnedSimulator:
    """Hold one fresh CI device and its lease for the whole native operation."""

    def __init__(self, identity, output, lane):
        validate_identity(identity)
        self.identity, self.output, self.lane = identity, output.absolute(), lane
        self.device = None
        self.lease = None
        self.created = False
        self.owner = {"identity": identity, "uid": os.getuid(), "checkout": str(ROOT),
                      "lane": lane, "pid": os.getpid(), "started": time.time(), "lease_held": False}

    def save(self):
        write_json(self.output / "device.json", self.owner)

    # A fresh Simulator on a 3-core hosted runner answers simctl slowly; `ui appearance` took more
    # than 30 seconds in run 46705586449. The phase deadline still bounds the whole step.
    COMMAND_SECONDS = 120

    def command(self, *arguments, timeout=COMMAND_SECONDS):
        return subprocess.check_output(["xcrun", "simctl", *arguments], text=True,
                                       stderr=subprocess.STDOUT, timeout=timeout)

    def __enter__(self):
        reject_symlink_ancestors(self.output)
        self.output.mkdir(mode=0o700, parents=True)
        private_directory(self.output)
        # Inventory first, before creating or changing any device.
        json.loads(self.command("list", "devices", "available", "--json"))
        runtimes = json.loads(self.command("list", "runtimes", "--json"))["runtimes"]
        matches = [item for item in runtimes if item.get("identifier") == RUNTIME
                   and item.get("isAvailable") and item.get("buildversion") == "24A434"
                   and item.get("version") == "27.0"]
        if len(matches) != 1:
            raise ValueError("Required exact iOS27.0 reference runtime is unavailable.")
        device_type = IPAD_TYPE if self.lane == "ipad" else PHONE_TYPE
        if device_type not in {item["identifier"] for item in matches[0]["supportedDeviceTypes"]}:
            raise ValueError("Required device type is unavailable on the exact runtime.")
        name = "Veyrandi CI " + self.identity["run_id"] + "-" + self.identity["attempt"] + " " + str(uuid.uuid4())
        try:
            with owned_creation_receipt():
                self.device = self.command("create", name, device_type, RUNTIME).strip()
                uuid.UUID(self.device)
                self.created = True
                self.owner.update(created=True, device=self.device, name=name, runtime=RUNTIME, device_type=device_type)
                self.save()
            lock = pathlib.Path("/tmp") / f"veyrandi-simulator-{os.getuid()}-{self.device}.lock"
            descriptor = os.open(lock, os.O_RDWR | os.O_CREAT | os.O_NOFOLLOW | os.O_CLOEXEC, 0o600)
            try:
                metadata = os.fstat(descriptor)
                if metadata.st_uid != os.getuid() or not stat.S_ISREG(metadata.st_mode):
                    raise ValueError("The fresh Simulator lease has an invalid owner or type.")
                fcntl.flock(descriptor, fcntl.LOCK_EX | fcntl.LOCK_NB)
            except BaseException:
                os.close(descriptor)
                raise
            self.lease = descriptor
            self.owner["lease_held"] = True
            os.ftruncate(descriptor, 0)
            os.write(descriptor, json.dumps(self.owner).encode())
            self.boot()
        except BaseException as error:
            try:
                self.close(error)
            except CIInterrupted as cancellation:
                raise cancellation from error
            except BaseException as cleanup_error:
                error.add_note("Owned fresh-device cleanup also reported: " + str(cleanup_error))
            raise
        return self

    def boot(self):
        self.command("boot", self.device)
        self.command("bootstatus", self.device, "-b", timeout=600)
        # A first app launch also waits until the fresh device answers `ui`; the iPad needed more than
        # 120 seconds for `ui appearance` without it (run 46736591965).
        self.command("launch", self.device, "com.apple.Preferences", timeout=self.FIRST_LAUNCH_SECONDS)
        try:
            if self.lane == "ipad":
                self.command("ui", self.device, "appearance", "dark", timeout=self.APPEARANCE_SECONDS)
            else:
                self.prime_phone()
        finally:
            self.command("terminate", self.device, "com.apple.Preferences")

    # The first app launch after boot takes more than 30 seconds on a 3-core hosted runner (run 46668475958).
    FIRST_LAUNCH_SECONDS = 300
    # A change of appearance after that launch took more than 120 seconds there (run 46736591965).
    APPEARANCE_SECONDS = 600

    def prime_phone(self):
        with (self.output / "preflight-phone-appearance.log").open("w") as stream:
            for appearance in ("dark", "light"):
                self.command("ui", self.device, "appearance", appearance, timeout=self.APPEARANCE_SECONDS)
                actual = self.command("ui", self.device, "appearance").strip()
                stream.write(f"{appearance}: {actual}\n")
                self.command("io", self.device, "screenshot",
                             str(self.output / f"preflight-phone-appearance-{appearance}.png"))
                if actual != appearance:
                    raise ValueError("Owned phone appearance getter did not reach " + appearance + ".")

    def close(self, original_error=None):
        with defer_phase_deadline(original_error):
            if not self.created:
                return
            errors = []
            deleted = False
            attempt = {"started": time.time()}
            pending = []
            handlers = {number: signal.getsignal(number) for number in (signal.SIGINT, signal.SIGTERM)}
            for number in handlers:
                signal.signal(number, lambda value, _frame: pending.append(value))
            try:
                try:
                    inventory = json.loads(self.command("list", "devices", "--json"))["devices"]
                    matches = [(runtime, item) for runtime, devices in inventory.items()
                               for item in devices if item["udid"] == self.device]
                    if not matches:
                        deleted = True
                    elif len(matches) != 1 or matches[0][0] != self.owner["runtime"] or matches[0][1]["name"] != self.owner["name"] or matches[0][1]["deviceTypeIdentifier"] != self.owner["device_type"]:
                        raise ValueError("The owned Simulator identity changed before cleanup.")
                    else:
                        attempt["observed_state"] = matches[0][1]["state"]
                        operations = [] if matches[0][1]["state"] == "Shutdown" else [("shutdown", 30)]
                        for operation, timeout in operations + [("delete", 45)]:
                            try:
                                self.command(operation, self.device, timeout=timeout)
                                if operation == "delete":
                                    deleted = True
                            except (OSError, subprocess.SubprocessError) as error:
                                errors.append(f"Owned {operation} failed: {error}")
                except (OSError, subprocess.SubprocessError, ValueError, KeyError, TypeError) as error:
                    errors.append("Cannot confirm owned-device cleanup: " + str(error))
            finally:
                if self.lease is not None:
                    os.close(self.lease)
                self.lease = None
                self.created = False
                attempt.update(finished=time.time(), device_deleted=deleted, errors=errors)
                self.owner.setdefault("cleanup_attempts", []).append(attempt)
                self.owner.update(lease_held=False, device_deleted=deleted, finished=time.time(),
                                  cleanup_errors=self.owner.get("cleanup_errors", []) + errors)
                try:
                    self.save()
                finally:
                    for number, handler in handlers.items():
                        signal.signal(number, handler)
            if pending:
                raise CIInterrupted(pending[-1])
            if errors:
                raise ValueError("; ".join(errors))

    def __exit__(self, _kind, error, _traceback):
        try:
            self.close(error)
        except CIInterrupted:
            raise
        except Exception as cleanup_error:
            if error is None:
                raise
            error.add_note("Owned Simulator cleanup also failed: " + str(cleanup_error))
        return False


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    subparsers = parser.add_subparsers(dest="command", required=True)
    for name in ("partition", "plan", "decode"):
        part = subparsers.add_parser(name, help="Plan normalized compiled leaf identities.")
        part.add_argument("inventory", type=pathlib.Path)
        part.add_argument("output", type=pathlib.Path)
    collect = subparsers.add_parser("aggregate", help="Verify recorded complete result inventories.")
    collect.add_argument("plan", type=pathlib.Path)
    collect.add_argument("results", type=pathlib.Path)
    configuration = subparsers.add_parser("configure-run", help="Create owned normal execution metadata.")
    for name in ("master", "output", "artifacts"):
        configuration.add_argument("--" + name, type=pathlib.Path, required=True)
    configuration.add_argument("--lane", choices=("all", "unit", "ui", "ipad", "e2e", "snapshot"), required=True)
    configuration.add_argument("--profile", default="")
    identity_command = subparsers.add_parser("identity", help="Bind this CI job to its actual source and private host.")
    identity_command.add_argument("--output", type=pathlib.Path, required=True)
    phase_command = subparsers.add_parser("run-phase", help="Bound admitted source, Release or semantic work.")
    phase_command.add_argument("--phase", choices=("source", "release", "semantic"), required=True)
    phase_command.add_argument("phase_command", nargs=argparse.REMAINDER)
    diagnostic_command = subparsers.add_parser("collect-diagnostics")
    diagnostic_command.add_argument("--phase", choices=("compact", "failures"), required=True)
    for name in ("cache-init", "cache-check", "cache-purge", "cache-seal", "initialize", "retain-analysis",
                 "prepare", "execute", "finalize", "record", "cleanup-device"):
        cache = subparsers.add_parser(name)
        cache.add_argument("--identity", type=pathlib.Path, required=True)
        cache.add_argument("--cache-base", type=pathlib.Path,
                           default=pathlib.Path.home() / "Library/Caches/dev.po4yka.veyrandi/ci")
        if name == "cache-seal":
            cache.add_argument("--products", type=pathlib.Path, required=True)
        if name == "prepare":
            cache.add_argument("--plan-from", type=pathlib.Path,
                               help="Build this lane's own products and take the compiled discovery from this directory.")
        if name == "finalize":
            cache.add_argument("--inputs", type=pathlib.Path,
                               help="Directory with the received discovery.json and results/*.json receipts.")
        if name == "execute":
            cache.add_argument("--lane", choices=NATIVE_LANES, required=True)
    arguments = parser.parse_args()
    try:
        if arguments.command == "decode":
            entries = decode_discovery(json.loads(arguments.inventory.read_text()))
            with arguments.output.open("x") as stream:
                json.dump(entries, stream, indent=2)
        elif arguments.command in ("partition", "plan"):
            entries = json.loads(arguments.inventory.read_text())
            plan = partition(entries) if arguments.command == "partition" else coverage_plan(entries)
            write_plan(plan, arguments.output)
        elif arguments.command == "aggregate":
            jobs, count = aggregate(json.loads(arguments.plan.read_text()), arguments.results)
            print(f"Verified complete recorded result inventories: {count} passed leaves across {jobs} jobs.")
        elif arguments.command == "configure-run":
            configure_run(arguments.master, arguments.output, arguments.artifacts, arguments.lane, arguments.profile)
        elif arguments.command == "identity":
            output = arguments.output.absolute()
            if not output.is_relative_to(ROOT / ".local-output"):
                raise ValueError("CI context must stay in current checkout diagnostics.")
            reject_symlink_ancestors(output.parent)
            output.parent.mkdir(parents=True, exist_ok=True)
            with output.open("x") as stream:
                json.dump(current_identity(), stream, indent=2)
        elif arguments.command == "run-phase":
            signal.signal(signal.SIGINT, cancel)
            signal.signal(signal.SIGTERM, cancel)
            command = arguments.phase_command
            return run_phase(arguments.phase, command[1:] if command[:1] == ["--"] else command)
        elif arguments.command == "collect-diagnostics":
            signal.signal(signal.SIGINT, cancel)
            signal.signal(signal.SIGTERM, cancel)
            return collect_diagnostics(arguments.phase, os.environ["VEYRANDI_DIAGNOSTIC_JOB"])
        elif arguments.command in ("prepare", "execute", "finalize", "record", "cleanup-device"):
            phase = {"prepare": "build" if getattr(arguments, "plan_from", None) else "prepare", "execute": "native", "finalize": "finalize", "record": "record"}.get(arguments.command)
            if phase is not None:
                signal.signal(signal.SIGINT, cancel)
                signal.signal(signal.SIGTERM, cancel)
            with admitted_phase(phase) if phase is not None else contextlib.nullcontext():
                identity = json.loads(arguments.identity.read_text())
                if identity != current_identity():
                    raise ValueError("This job's source, host or SDK context differs from its saved identity.")
                if arguments.command == "prepare":
                    prepare(arguments.cache_base, identity, arguments.plan_from)
                elif arguments.command == "execute":
                    execute(arguments.cache_base, identity, arguments.lane)
                elif arguments.command == "finalize":
                    finalize(arguments.cache_base, identity, arguments.inputs)
                elif arguments.command == "record":
                    record_candidates(identity)
                else:
                    cleanup_device(identity)
        elif arguments.command.startswith("cache-") or arguments.command in ("initialize", "retain-analysis"):
            identity = json.loads(arguments.identity.read_text())
            if arguments.command in ("initialize", "retain-analysis") and identity != current_identity():
                raise ValueError("This job's source, host or SDK context differs from its saved identity.")
            if arguments.command in ("cache-init", "initialize"):
                cache = initialize_cache(arguments.cache_base, identity)
                if arguments.command == "initialize":
                    if any(char in str(cache) for char in "\r\n"):
                        raise ValueError("CI environment paths must not contain line breaks.")
                    with open(os.environ["GITHUB_ENV"], "a") as stream:
                        stream.write("VEYRANDI_ANALYSIS_OUTPUT_ROOT=" + str(cache) + "\n")
            elif arguments.command == "retain-analysis":
                retain_analysis(arguments.cache_base, identity)
                return 0
            else:
                if arguments.command == "cache-purge":
                    cache, owner = owned_cache(arguments.cache_base, identity)
                else:
                    cache, owner = check_cache(arguments.cache_base, identity, products=arguments.command != "cache-seal")
                if arguments.command == "cache-seal":
                    if "products" in owner:
                        raise ValueError("Preserve the existing signed product seal.")
                    products = arguments.products.absolute()
                    relative = products.relative_to(cache)
                    owner["products"] = {"path": str(relative), "files": product_state(products)}
                    write_json(cache / "owner.json", owner)
                elif arguments.command == "cache-purge":
                    purge_cache(arguments.cache_base, identity)
            print(json.dumps({"cache": str(cache)}))
        return 0
    except CIInterrupted as error:
        print(str(error), file=sys.stderr)
        for note in getattr(error, "__notes__", []):
            print(note, file=sys.stderr)
        return error.code
    except (OSError, ValueError, TypeError, KeyError, subprocess.SubprocessError) as error:
        print(f"CI native execution failed: {error}", file=sys.stderr)
        for note in getattr(error, "__notes__", []):
            print(note, file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
