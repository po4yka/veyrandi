#!/usr/bin/env python3
"""Check XcodeGen output without changing the working tree, or write it with --write."""
import filecmp
import os
import pathlib
import re
import shutil
import subprocess
import sys
import tempfile

# XcodeGen names the folder of the local package after the checkout directory. CI checks out into
# this name, so every checkout generates under it and the tracked project does not depend on a worktree name.
CHECKOUT_NAME = "veyrandi"

if sys.argv[1:] not in ([], ["--write"]):
    raise SystemExit("Usage: python3 tools/verify-project.py [--write]")
write = sys.argv[1:] == ["--write"]
root = pathlib.Path(__file__).resolve().parents[1]
# The scratch folder is outside the checkout, so `.mise.toml` does not apply there and another installed
# XcodeGen can run. Its output differs between versions, so the run names the pinned version.
environment = dict(os.environ)
tools = root / ".mise.toml"
pinned = re.search(r'^xcodegen = "([^"]+)"$', tools.read_text(), re.MULTILINE) if tools.is_file() else None
if pinned:
    environment["MISE_XCODEGEN_VERSION"] = pinned[1]
with tempfile.TemporaryDirectory(prefix="veyrandi-project-") as directory:
    scratch = pathlib.Path(directory) / CHECKOUT_NAME
    scratch.mkdir()
    inputs = ("project.yml", "Package.swift", "App", "Sources", "Tests", "UITests", "E2ETests",
              "SnapshotTests", "Widgets", "Share", "Mac", "MacUITests", "config")
    if sys.platform == "darwin":
        # APFS clones keep generated plists isolated and avoid copying the snapshot and artwork bytes.
        subprocess.run(["/bin/cp", "-cRL", *(root / name for name in inputs), scratch], check=True)
    else:
        for name in inputs:
            source = root / name
            if source.is_dir():
                shutil.copytree(source, scratch / name)
            else:
                shutil.copy2(source, scratch / name)
    xcodegen = subprocess.run(["xcodegen", "generate"], cwd=scratch, env=environment, capture_output=True,
                              text=True, check=False)
    if xcodegen.returncode:
        raise SystemExit(f"xcodegen generate failed:\n{(xcodegen.stderr or xcodegen.stdout).strip()}")
    for name in ("project.pbxproj", "xcshareddata/xcschemes/Veyrandi.xcscheme",
                 "xcshareddata/xcschemes/VeyrandiStoreKit.xcscheme", "xcshareddata/xcschemes/VeyrandiMac.xcscheme"):
        tracked = root / "Veyrandi.xcodeproj" / name
        generated = scratch / "Veyrandi.xcodeproj" / name
        if write:
            tracked.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(generated, tracked)
        elif not tracked.is_file() or not filecmp.cmp(tracked, generated, shallow=False):
            raise SystemExit(f"Stale Xcode project: {name}. Run python3 tools/verify-project.py --write.")
print("Xcode project written from project.yml." if write else "Xcode project matches project.yml.")
