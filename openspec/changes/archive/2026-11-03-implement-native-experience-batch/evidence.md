# Evidence

All checks ran on 2026-11-03 in the worktree branch `feat/experience-batch`.

| Check | Command | Result |
| --- | --- | --- |
| Converter | `swift test --filter NativeCurrencyConverterTests` | 5 tests passed (includes future-dated rates and same-day order) |
| Trip balance | `swift test --filter NativeTripBalanceTests` | 7 tests passed (includes person removal with settlements, a refund larger than the expense, and a settled currency after unlink) |
| Trip store and restore | `swift test --filter "NativeOverviewStoreTests\|NativeOverviewArchiveTests"` | 6 tests passed (extras round trip and payer remap) |
| Edit conflict and sync marker | `swift test --filter NativeEntrySessionTests` | 31 tests passed |
| Story, calendar, What's new | `swift test --filter NativeStoryTests` | Passed in the full run |
| Shader plan | `swift test --filter NativeShaderPlanTests` | 6 tests passed |
| Shader library | `swift test --filter NativeShaderLibraryTests` | Passed: the four functions compile from the VeyrandiUI bundle with their arguments; the test fails with "Unknown Metal function" for a wrong name |
| Shader bundle | `xcodebuild ... build`, then a search of the app | `Veyrandi.app/Veyrandi_VeyrandiUI.bundle/default.metallib` holds `veyrandiFrost`, `veyrandiInk`, `veyrandiLens`, and `veyrandiSweep` |
| Full package tests | `swift test -Xswiftc -warnings-as-errors` | 4069 passed; 2 timing checks in `FXTransportTests` (under 1 s and 2 s) failed under full-suite load and passed 3 of 3 runs alone; this change does not touch that module |
| App compile | `xcodebuild -project Veyrandi.xcodeproj -scheme Veyrandi -destination 'generic/platform=iOS Simulator' build` | Exit 0, no warnings in changed files |
| Project graph | `python3 tools/verify-project.py --write` | Exit 0 |
| Lint | `swiftlint lint --strict` and `xcrun swift-format lint --strict` on the changed files | No finding |
| Specifications | `./tools/openspec.sh validate implement-native-experience-batch --strict --no-interactive`; `./tools/check-specs.sh` | Valid; 0 blocking issues |

## Independent review

A read-only reviewer checked the patch. It confirmed three defects, now fixed with tests:
- Removing a person moved payer indices but not settlement indices (`NativeTripSharing.removingMembers`).
- A negative split lost its remainder cent (`NativeTripBalance.split`).
- The travel-currency default could pick a unit under an archived account.

It also raised questions, which led to three more fixes:
- A settled currency now stays visible after its records are unlinked.
- The converter ignores rates dated after today and no longer depends on the order of same-day rates.
- Keep mine is hidden when the newer version is no longer a simple record.

## Gaps

- The effects were not watched on a Simulator or a device; the frost sample offset and Reduce Motion on the Overview hero are not observed.
- No sync transport exists. The "Waiting to sync" marker and its state are in place, but nothing marks a record in this build.
- No Simulator run: the owner declined Simulator access in this session, so the UI was checked by compilation only.
