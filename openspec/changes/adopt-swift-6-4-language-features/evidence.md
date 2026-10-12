# Evidence

Toolchain: Xcode 27.0 (27A266a), Apple Swift 6.4, iOS Simulator SDK 27.0.

## TDD

- Red: `python3 -m unittest tools.tests.test_swift_settings` on the old manifests failed with 19
  failures: tools version 6.2, 11 package targets without the features, and 7 missing Xcode settings.
- Green: the same command passed (3 tests) after the manifest change.

## Checks

| Check | Result |
|---|---|
| `swift build --build-tests` (macOS host) | Clean, no warnings |
| `xcodebuild clean build-for-testing`, all targets, iOS Simulator | Passed, no Swift warnings |
| `./tools/lint.sh` | Passed |
| `./tools/analyze.sh`, run 1 | Failed: 3 `unused_import` findings (`ShellSpace.swift`, `DifferenceSentence+String.swift`, `OrbStatusLayoutTests.swift`) |
| `./tools/analyze.sh`, run 2 | Passed: 721 of 721 files, 0 violations |
| `./tools/check.sh` (isolated copy of HEAD plus this change) | Specs, actionlint, zizmor, gitleaks passed. Python tests: 1,901 ran; two headless Chrome mockup tests timed out at load average 160 to 250 and passed when rerun alone. Remaining steps run separately: project, skills, privacy manifest, lint, `swift test` with warnings as errors, coverage 93.13% (floor 93.08%) passed |
| `./tools/test-ios.sh all`, iPhone 17, iOS 27.0 (`xcode27-ios27`) | Not passed: 85 passed, 5 failed. All 5 failed at the same precondition, a timeout in `waitForShellCanvas` ("canvas must reach the requested appearance"), at load average 300 to 500 |
| The 5 tests alone (`-only-testing`), clean HEAD `484862af` | 5 of 5 passed |
| The 5 tests alone, this change | 5 of 5 passed |

Run 1 of the analysis found that `Observation` in `ShellSpace.swift` was not needed; it is removed.
The other two imports are required by `MemberImportVisibility` on the macOS package build and have a
named suppression (design.md).

## Execution review

`FXRateService` starts `provider.fetch` in a task on the actor. `FXProviderClient.fetch` is
`@concurrent`, so the network read and parsing keep the previous executor. The package tests
(`FXQueryTests`, the rate service and provider tests) pass.

## Open item

The full Simulator gate has not passed. The five failures do not reproduce when the tests run alone,
on HEAD or on this change, and no UI test file changed. A full-gate run on HEAD under the same load
was not made. Next command, on a quiet host:
`VEYRANDI_SIMULATOR_ID=33FC57A7-F4E4-41A7-81AF-1CA5B819363A ./tools/test-ios.sh all`.
