#!/usr/bin/env python3
"""Check XcodeGen output without changing the working tree."""
import filecmp
import pathlib
import shutil
import subprocess
import tempfile

root = pathlib.Path(__file__).resolve().parents[1]
with tempfile.TemporaryDirectory(prefix="cost-of-live-project-") as directory:
    scratch = pathlib.Path(directory) / root.name
    scratch.mkdir()
    for name in ("project.yml", "Package.swift", "App", "Sources", "Tests", "UITests", "E2ETests",
                 "SnapshotTests", "config"):
        source = root / name
        if source.is_dir():
            shutil.copytree(source, scratch / name)
        else:
            shutil.copy2(source, scratch / name)
    subprocess.run(["xcodegen", "generate"], cwd=scratch, check=True, capture_output=True)
    for name in ("project.pbxproj", "xcshareddata/xcschemes/CostOfLive.xcscheme"):
        tracked = root / "CostOfLive.xcodeproj" / name
        generated = scratch / "CostOfLive.xcodeproj" / name
        if not tracked.is_file() or not filecmp.cmp(tracked, generated, shallow=False):
            raise SystemExit(f"Stale Xcode project: {name}. Run xcodegen generate.")
print("Xcode project matches project.yml.")
