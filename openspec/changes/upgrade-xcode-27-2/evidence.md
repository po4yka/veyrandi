# Evidence

Workspace: `/Users/po4yka/GitRep/veyrandi`, branch `main`. Complete logs are under `.local-output/xcode-27-2/`.

On 2026-10-30, `xcodebuild -version` returned `Xcode 27.2`, `Build version 27B52`, and `xcrun --sdk iphonesimulator --show-sdk-version` returned `27.2` (exit 0). The owner approved this exact re-pin after `/Applications/Xcode.app` was replaced in place. Historical compiler, native and snapshot results keep their original toolchain attribution. No native, Simulator or snapshot result exists for 27.2 in this change yet.

## Observed tooling red and green

The updated tests were overlaid on an export of the unchanged HEAD pins (scratch copy, not the working tree). `python3 -m unittest tools.tests.test_ci_ios.MetadataInspectionTests tools.tests.test_snapshot_environment tools.tests.test_analysis_platforms tools.tests.test_export_test_diagnostics` exited 1 with 34 tests: one failure and two errors (the 27B52 / 27.2 tuple was rejected and the retired 27A9275 tuple was still accepted). Log `.local-output/xcode-27-2/red.log`. This is the expected tooling red, not a product failure.

After the pin change, `python3 -m unittest tools.tests.test_ci_ios tools.tests.test_snapshot_environment tools.tests.test_analysis_platforms tools.tests.test_export_test_diagnostics` passed 113 tests, exit 0. Log `.local-output/xcode-27-2/green.log`. `python3 tools/verify-project.py --write` and `python3 tools/verify-project.py` exited 0; the generated change is LastUpgradeCheck and LastUpgradeVersion 2710 to 2720 only.

Runtime versions and builds, device types, deployment targets, app source and every snapshot reference are unchanged. The `xcode27-ios26.5` and `xcode27-ios27` profiles keep their original Xcode 27.0 tuple. Task 1.5 stays open: full check, fresh semantic analysis, native qualification and snapshot comparison are pending.
