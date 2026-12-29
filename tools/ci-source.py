#!/usr/bin/env python3
"""Classify the exact event diff and select source checks on GitHub Actions."""
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess
import sys


SHA = re.compile(r"[0-9a-f]{40}")
SOURCE_EPOCH = 946684800
SPEC_ONLY = re.compile(rb"docs/specs/[a-z0-9][a-z0-9-]*\.md|docs/backlog\.md")


def git(*args):
    return subprocess.check_output(["git", *args], stderr=subprocess.PIPE)


def event_range():
    event = os.environ.get("GITHUB_EVENT_NAME")
    if event not in {"push", "pull_request"}:
        return None
    try:
        payload = json.loads(Path(os.environ["GITHUB_EVENT_PATH"]).read_bytes())
        head = os.environ["GITHUB_SHA"]
        if event == "push":
            # A batched run covers each merge since the last green one, not only the last push (docs/ci.md#merge-gate).
            base = os.environ.get("VEYRANDI_GREEN_BASE", "")
            if payload["after"] != head:
                return None
        else:
            base = payload["pull_request"]["base"]["sha"]
            tip = payload["pull_request"]["head"]["sha"]
            # GitHub checks the proposed merge. Include the entire PR history in the range.
            if git("show", "-s", "--format=%P", "HEAD").decode().split() != [base, tip]:
                return None
        if not all(isinstance(value, str) and SHA.fullmatch(value) for value in (base, head)):
            return None
        if base == head or git("rev-parse", "HEAD").decode().strip() != head:
            return None
        git("merge-base", "--is-ancestor", base, head)
        return base, head
    except (KeyError, TypeError, ValueError, OSError, subprocess.CalledProcessError):
        return None


MAC_BUILD_INPUTS = (
    "Mac", "MacUITests", "Tests/VeyrandiMacTests", "project.yml", "Veyrandi.xcodeproj", "Package.swift", "Package.resolved",
    "Sources/VeyrandiCore", "Sources/VeyrandiApplication", "Sources/VeyrandiIntegrations",
    "Sources/VeyrandiPersistence", "Sources/VeyrandiMCP", "App/NativePersonalSyncComposition.swift",
    "App/NativeSyncSyntheticScene.swift", "App/VeyrandiCoinBars.icon", "App/VeyrandiCoinBarsDebug.icon",
    "App/VeyrandiCoinBarsBeta.icon", "App/VeyrandiCoinBarsRC.icon", "App/NativeMacLifeTimeComposition.swift",
    "App/SystemSurfaces/Intents", "App/SystemSurfaces/AppIntents.xcstrings", "App/SystemSurfaces/AppShortcuts.xcstrings",
    "Widgets", "Sources/VeyrandiPresentation", "Sources/VeyrandiUI/Attachments/NativeAttachmentImage.swift",
    "Sources/VeyrandiUI/Analysis/NativeAnalysisConsent.swift", "Sources/VeyrandiUI/Analysis/NativeAnalysisSession.swift",
    "Sources/VeyrandiUI/Longevity/NativeLongevitySession.swift",
    "Sources/VeyrandiUI/Data/NativeDataExportSession.swift",
    "Sources/VeyrandiUI/Data/NativeDataExportRetention.swift",
    "Sources/VeyrandiUI/Data/NativeDataRestoreSession.swift",
    "Sources/VeyrandiUI/DesignSystem/ShellTint.swift",
    "Sources/VeyrandiUI/Finance/NativeRefundPurchaseInput.swift",
    "Sources/VeyrandiUI/Preferences/NativeAppearanceSession.swift",
    "Sources/VeyrandiUI/Preferences/NativeInterfaceSession.swift",
    "Sources/VeyrandiUI/Preferences/NativeNotificationEditor.swift",
    "Sources/VeyrandiUI/Preferences/NativeNotificationSession.swift",
    "App/NativeNotificationComposition.swift", "App/NativeRateFeedComposition.swift",
    "App/SystemSurfaces/SystemSurfacePreferenceStore.swift",
    "Sources/VeyrandiUI/Purchases/NativePurchaseSession.swift",
    "Sources/VeyrandiUI/OverviewTiles/NativeBlockFlow.swift",
    "Sources/VeyrandiUI/OverviewTiles/NativeOverviewBlockLayout.swift",
    "Sources/VeyrandiUI/OverviewTiles/NativeOverviewTileLayout.swift",
    "Sources/VeyrandiUI/ModelDisclosure/NativeAnalysisAccountDisclosure.swift",
    "Sources/VeyrandiUI/SystemSurfaces/SystemSurfacePaletteAsset.swift",
    "Sources/VeyrandiUI/Capture/NativeCaptureServices.swift", "Sources/VeyrandiUI/Capture/NativeCaptureSession.swift",
    "Sources/VeyrandiUI/Capture/NativeCaptureSession+Reading.swift", "Sources/VeyrandiUI/Capture/NativeCaptureSession+Save.swift",
    "Tests/VeyrandiApplicationTests/NativeEntryFixture.swift", "config", ".mise.toml", ".gitattributes",
    ".github/workflows/ci.yml", ".github/actions/apple-setup", "tools/ci-source.py", "tools/test-mac.py",
    "tools/verify-test-results.py",
)
IOS_BUILD_INPUTS = (
    "App", "Widgets", "Share", "Sources", "project.yml", "Veyrandi.xcodeproj", "Package.swift", "Package.resolved",
    "config", ".mise.toml", ".gitattributes", ".github/workflows/ci.yml", ".github/actions/apple-setup",
    "tools/ci-source.py", "tools/build.sh", "tools/verify-project.py",
)


def inputs_changed(revisions, paths):
    if not revisions:
        return True
    return bool(git("diff", "--name-only", "--no-renames", "-z", *revisions, "--", *paths))


def source_scope(revisions):
    if not revisions:
        return "full"
    # A rename is a deletion and an addition. Inspect both paths, both modes and all statuses.
    entries = git("diff", "--raw", "--no-renames", "-z", *revisions, "--").split(b"\0")[:-1]
    if not entries or len(entries) % 2:
        return "full"
    for meta, path in zip(entries[::2], entries[1::2], strict=True):
        old, new, _old_oid, _new_oid, status = meta.removeprefix(b":").split()
        if (status not in {b"A", b"M", b"D"} or not SPEC_ONLY.fullmatch(path)
                or {old, new} - {b"100644", b"000000"}):
            return "full"
    return "specs"


def scan_secrets(revisions):
    if git("rev-parse", "--is-shallow-repository").strip() != b"false":
        sys.exit("Fetch complete history before scanning incoming commits.")
    log_options = "--all --full-history -m"
    if revisions:
        base, head = revisions
        log_options = f"--full-history -m {base}..{head}"
    return subprocess.call(["gitleaks", "git", "--no-banner", "--redact", "--exit-code", "1",
                            "--config", ".gitleaks.toml", "--log-opts=" + log_options, "."])


WORKSPACE_LOCK = Path("Veyrandi.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved")


def package_pins(path):
    lock = json.loads(path.read_bytes())
    if lock["version"] != 3 or not isinstance(lock["pins"], list) or not lock["pins"]:
        raise ValueError(f"{path}: expected a SwiftPM version 3 lock with pins")
    pins = {}
    for pin in lock["pins"]:
        identity = pin["identity"]
        state = pin["state"]
        if (not isinstance(identity, str) or not identity or identity in pins or pin["kind"] != "remoteSourceControl"
                or not isinstance(pin["location"], str) or not pin["location"].startswith("https://")
                or not SHA.fullmatch(state["revision"]) or not isinstance(state["version"], str)
                or not state["version"] or "branch" in state):
            raise ValueError(f"{path}: expected one fixed remote version and revision for {identity}")
        pins[identity] = pin
    return pins


def shared_package_pins():
    pins = package_pins(Path("Package.resolved"))
    workspace = package_pins(WORKSPACE_LOCK)
    for name, pin in pins.items():
        if workspace.get(name) != pin:
            raise ValueError(f"Resolve {name} at the same URL, version and revision in both Package.resolved files")
    return pins


def package_key():
    root = Path.cwd().resolve()
    graph = json.loads(subprocess.check_output(["swift", "package", "describe", "--type", "json"]))
    pins = {}
    if graph["dependencies"]:
        try:
            pins = shared_package_pins()
        except (KeyError, TypeError, ValueError, OSError):
            return "disabled"
        for dependency in graph["dependencies"]:
            if not isinstance(dependency, dict) or dependency.get("type") != "sourceControl":
                return "disabled"
            pin = pins.get(dependency.get("identity"))
            if (not pin or dependency.get("url") != pin["location"]
                    or dependency.get("requirement") != {"exact": [pin["state"]["version"]]}):
                return "disabled"
    inputs = {"Package.swift", "Package.resolved", "tools/check.sh", "tools/ci-source.py",
              ".github/workflows/ci.yml", ".github/actions/apple-setup/action.yml", ".mise.toml"}
    if pins:
        inputs.add(str(WORKSPACE_LOCK))
    target_paths = set()
    for target in graph["targets"]:
        directory = Path(target["path"])
        if (target["type"] not in {"test", "library", "executable"} or directory.is_absolute()
                or ".." in directory.parts or not directory.parts):
            return "disabled"
        if any(not Path(resource["path"]).resolve().is_relative_to(root / directory)
               for resource in target.get("resources", [])):
            return "disabled"
        target_paths.add(directory.as_posix())
    # Git trees include every source and resource byte, as well as additions, deletions, and modes.
    paths = sorted(inputs | target_paths)
    if not target_paths or git("status", "--porcelain", "--untracked-files=normal", "--", *paths).strip():
        return "disabled"
    files = git("ls-tree", "-r", "-z", "HEAD", "--", *paths)
    if not files or any(row.startswith((b"120000 ", b"160000 ")) for row in files.split(b"\0")):
        return "disabled"
    # The prefix names compatible products; the restore of an older source tree with it builds incrementally.
    # The source lists are in the second part of the key: an added source must not discard the prefix.
    # The resource lists stay in the prefix: a build on restored products did not copy an added resource.
    for target in graph["targets"]:
        target.pop("sources", None)
    identity = [str(root).encode(), json.dumps(graph, sort_keys=True).encode(), json.dumps(pins, sort_keys=True).encode()]
    for command in (["xcrun", "swift", "--version"], ["xcodebuild", "-version"], ["xcode-select", "-p"],
                    ["xcrun", "--sdk", "macosx", "--show-sdk-path"], ["xcrun", "--sdk", "macosx", "--show-sdk-build-version"],
                    ["sw_vers", "-buildVersion"], ["uname", "-m"]):
        identity.append(subprocess.check_output(command).strip())
    return ("swift-package-" + hashlib.sha256(b"\0".join(identity)).hexdigest()
            + "-" + hashlib.sha256(files).hexdigest())


def align_source_times():
    # A checkout gives each file a new time, and SwiftPM then rebuilds all products. A time from
    # the content keeps restored products current for the same bytes and stale for other bytes.
    for row in git("ls-files", "-s", "-z").split(b"\0"):
        if not row:
            continue
        entry, path = row.split(b"\t", 1)
        mode, blob, _ = entry.split(b" ")
        if mode != b"160000":
            stamp = SOURCE_EPOCH + int(blob[:7], 16)
            os.utime(os.fsdecode(path), (stamp, stamp), follow_symlinks=False)


def github(path):
    return json.loads(subprocess.check_output(["gh", "api", path], stderr=subprocess.DEVNULL, timeout=15))


def green_base():
    # An empty result selects all checks.
    repo = os.environ.get("GITHUB_REPOSITORY")
    head = os.environ.get("GITHUB_SHA", "")
    try:
        query = "branch=main&event=push&status=success&per_page=30"
        for run in github(f"repos/{repo}/actions/workflows/ci.yml/runs?{query}")["workflow_runs"]:
            sha = run["head_sha"]
            if (run["event"] != "push" or run["head_branch"] != "main" or run["conclusion"] != "success"
                    or run["head_repository"]["full_name"] != repo or not SHA.fullmatch(sha) or sha == head):
                continue
            if subprocess.run(["git", "merge-base", "--is-ancestor", sha, head], capture_output=True).returncode == 0:
                return sha
    except (KeyError, TypeError, ValueError, OSError, subprocess.SubprocessError):
        pass
    return ""


def host_key():
    # A label such as macos-27 tracks new images. Unknown images cannot share check results.
    values = [os.environ.get(name, "").encode() for name in ("ImageOS", "ImageVersion", "DEVELOPER_DIR")]
    if not all(values):
        return "disabled"
    for cmd in (["sw_vers", "-buildVersion"], ["uname", "-m"], ["xcodebuild", "-version"],
                ["xcrun", "--sdk", "macosx", "--show-sdk-build-version"],
                ["xcrun", "--sdk", "iphonesimulator", "--show-sdk-build-version"],
                ["xcrun", "swift", "--version"], ["swiftlint", "version"], ["xcodegen", "--version"],
                ["python3", "--version"], ["node", "--version"], ["git", "--version"], ["git", "lfs", "version"]):
        value = subprocess.check_output(cmd, timeout=5).strip()
        if not value:
            return "disabled"
        values.append(value)
    return hashlib.sha256(b"\0".join(values)).hexdigest()


def reuse_host(key):
    repo = os.environ.get("GITHUB_REPOSITORY")
    head = os.environ.get("GITHUB_SHA", "")
    if (not re.fullmatch(r"[0-9a-f]{64}", key) or repo != "po4yka/veyrandi" or os.environ.get("GITHUB_REF") != "refs/heads/main"
            or os.environ.get("GITHUB_EVENT_NAME") not in {"schedule", "workflow_dispatch"} or not SHA.fullmatch(head)):
        return False
    try:
        if git("rev-parse", "HEAD").decode().strip() != head:
            return False
        prefix = f"repos/{repo}/actions"
        query = f"branch=main&event=push&status=success&head_sha={head}&per_page=1"
        for run in github(f"{prefix}/workflows/ci.yml/runs?{query}")["workflow_runs"]:
            if (run["path"] != ".github/workflows/ci.yml" or run["event"] != "push" or run["head_branch"] != "main"
                    or run["head_sha"] != head or run["head_repository"]["full_name"] != repo
                    or run["status"] != "completed" or run["conclusion"] != "success"):
                continue
            jobs = github(f'{prefix}/runs/{int(run["id"])}/attempts/{int(run["run_attempt"])}/jobs?per_page=100')["jobs"]
            host = [job for job in jobs if job["name"] == "Check Apple source and package tests"]
            if len(host) != 1 or host[0]["status"] != "completed" or host[0]["conclusion"] != "success":
                continue
            passed = {step["name"] for step in host[0]["steps"] if step["conclusion"] == "success"}
            if not {"Check source, specifications, and tests", "Publish verified host identity"} <= passed:
                continue
            name = f'host-check-{int(run["run_attempt"])}-{key}'
            artifacts = github(f'{prefix}/runs/{int(run["id"])}/artifacts?name={name}&per_page=2')["artifacts"]
            if len(artifacts) == 1 and artifacts[0]["name"] == name and artifacts[0]["expired"] is False:
                return True
    except (KeyError, TypeError, ValueError, OSError, subprocess.SubprocessError):
        return False
    return False


if __name__ == "__main__":
    if sys.argv[1:] == ["scope"]:
        print(source_scope(event_range()))
    elif sys.argv[1:] == ["mac-build"]:
        print("yes" if inputs_changed(event_range(), MAC_BUILD_INPUTS) else "no")
    elif sys.argv[1:] == ["ios-build"]:
        print("yes" if inputs_changed(event_range(), IOS_BUILD_INPUTS) else "no")
    elif sys.argv[1:] == ["green-base"]:
        print(green_base())
    elif sys.argv[1:] == ["secrets"]:
        sys.exit(scan_secrets(event_range()))
    elif sys.argv[1:] == ["host-key"]:
        try:
            print(host_key())
        except (OSError, subprocess.SubprocessError):
            print("disabled")
    elif len(sys.argv) == 3 and sys.argv[1] == "reuse-host":
        print("yes" if reuse_host(sys.argv[2]) else "no")
    elif sys.argv[1:] == ["package-pins"]:
        try:
            shared_package_pins()
        except (KeyError, TypeError, ValueError, OSError) as error:
            sys.exit(f"Invalid Swift package locks: {error}")
    elif sys.argv[1:] == ["package-key"]:
        try:
            print(package_key())
        except (KeyError, TypeError, ValueError, OSError, subprocess.SubprocessError):
            print("Cannot establish the package product identity. Build from source.", file=sys.stderr)
            print("disabled")
    elif sys.argv[1:] == ["align-source-times"]:
        align_source_times()
    else:
        sys.exit("Usage: python3 tools/ci-source.py "
                 "{scope|mac-build|ios-build|green-base|secrets|host-key|reuse-host KEY|package-pins|package-key|align-source-times}")
