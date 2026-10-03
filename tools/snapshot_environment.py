#!/usr/bin/env python3
"""Select an exact rendering profile; never fall back to a different OS or device."""
import json
import pathlib
import platform
import subprocess
import sys
from verify_recording import CASES

ROOT = pathlib.Path(__file__).resolve().parents[1]


def select_profile(environment, profiles):
    """Return the registered profile for an observed rendering environment."""
    matches = [name for name, expected in profiles.items() if expected == environment]
    if len(matches) != 1:
        raise ValueError(f"Unsupported snapshot environment: {json.dumps(environment, sort_keys=True)}")
    return matches[0]


def require_baselines(profile, baseline_root):
    """Fail before Xcode if any expected reference is missing."""
    missing = [name for name in sorted(CASES)
               if not (baseline_root / profile / f"{name}.1.png").is_file()]
    if missing:
        raise ValueError(f"Missing snapshot baselines for {profile}: {', '.join(missing)}. Record and review candidates.")


def observe_environment(simulator_id):
    def output(*arguments):
        return subprocess.check_output(arguments, text=True).strip()

    devices = json.loads(output("xcrun", "simctl", "list", "devices", "--json"))["devices"]
    matches = [(runtime, device) for runtime, entries in devices.items() for device in entries
               if device["udid"] == simulator_id and device.get("isAvailable")]
    if len(matches) != 1:
        raise ValueError("The selected Simulator is missing or unavailable.")
    runtime_id, device = matches[0]
    runtimes = json.loads(output("xcrun", "simctl", "list", "runtimes", "--json"))["runtimes"]
    runtime = next(item for item in runtimes if item["identifier"] == runtime_id and item["isAvailable"])
    xcode = output("xcodebuild", "-version").splitlines()
    return {
        "xcode_build": xcode[1].removeprefix("Build version "),
        "sdk": output("xcrun", "--sdk", "iphonesimulator", "--show-sdk-version"),
        "runtime": runtime["version"],
        "runtime_build": runtime["buildversion"],
        "device_type": device["deviceTypeIdentifier"],
        "architecture": platform.machine(),
    }


if __name__ == "__main__":
    if len(sys.argv) not in (2, 3) or (len(sys.argv) == 3 and sys.argv[2] != "--require-baselines"):
        raise SystemExit("Usage: snapshot_environment.py <dedicated-simulator-udid> [--require-baselines]")
    try:
        profiles = json.loads((ROOT / "config/snapshot-environments.json").read_text())
        profile = select_profile(observe_environment(sys.argv[1]), profiles)
        if len(sys.argv) == 3:
            require_baselines(profile, ROOT / "SnapshotTests/Baselines")
        print(profile)
    except (ValueError, StopIteration, KeyError, subprocess.CalledProcessError) as error:
        raise SystemExit(str(error)) from error
