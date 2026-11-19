#!/usr/bin/env python3
"""Put the synthetic capture fixtures on a Simulator: files in On My iPhone and a receipt in the photo library.

Usage: stage-ui-fixtures.py <simulator-udid>

The file and photo capture UI tests open them with the system pickers, which run out of process. The command
boots the Simulator. It adds the receipt one time; a marker file in the storage folder records that.
"""
import pathlib
import plistlib
import shutil
import subprocess
import sys
import time

FIXTURES = pathlib.Path(__file__).resolve().parent / "ui-test-fixtures"
LOCAL_STORAGE = "group.com.apple.FileProvider.LocalStorage"
MARKER = ".veyrandi-receipt-added"


def simctl(*arguments, check=True):
    return subprocess.run(["xcrun", "simctl", *arguments], check=check, capture_output=True, text=True)


def local_storage(udid):
    groups = pathlib.Path.home() / "Library/Developer/CoreSimulator/Devices" / udid / "data/Containers/Shared/AppGroup"
    for metadata in groups.glob("*/.com.apple.mobile_container_manager.metadata.plist"):
        with metadata.open("rb") as file:
            if plistlib.load(file).get("MCMMetadataIdentifier") == LOCAL_STORAGE:
                return metadata.parent / "File Provider Storage"
    return None


def main():
    if len(sys.argv) != 2:
        raise SystemExit(__doc__)
    udid = sys.argv[1]
    simctl("bootstatus", udid, "-b")
    storage = local_storage(udid)
    if storage is None:
        # The system makes the folder when the Files app first runs.
        simctl("launch", udid, "com.apple.DocumentsApp", check=False)
        deadline = time.monotonic() + 120
        while storage is None and time.monotonic() < deadline:
            time.sleep(2)
            storage = local_storage(udid)
        simctl("terminate", udid, "com.apple.DocumentsApp", check=False)
    if storage is None:
        raise SystemExit("The Simulator has no On My iPhone storage folder.")
    storage.mkdir(exist_ok=True)
    for fixture in sorted(FIXTURES.iterdir()):
        if fixture.suffix in {".txt", ".csv"}:
            shutil.copyfile(fixture, storage / fixture.name)
    marker = storage / MARKER
    if not marker.exists():
        simctl("addmedia", udid, str(FIXTURES / "receipt.png"))
        marker.touch()
    print(f"UI test fixtures are on Simulator {udid}.")


if __name__ == "__main__":
    main()
