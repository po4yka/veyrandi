# Evidence

All checks ran on 2026-11-03 in the worktree branch `feat/purchase-decisions`.

| Check | Command | Result |
| --- | --- | --- |
| Rules | `swift test --filter NativePurchaseDecisionTests` | 8 tests passed |
| Store round trip | `swift test --filter SwiftDataPurchaseDecisionStoreTests` | 1 test passed |
| Full package tests | `swift test -Xswiftc -warnings-as-errors` | 3260 passed; 1 timing check (`FXTransportTests.hugeBodyInChunksIsReturnedQuickly`, under 1 s) failed under full-suite load and passed 3 of 3 runs alone; this change does not touch that module |
| App compile | `xcodebuild -project Veyrandi.xcodeproj -scheme Veyrandi -destination 'generic/platform=iOS Simulator' build` | Exit 0 (includes the App Intent and the store wiring) |
| Project graph | `python3 tools/verify-project.py --write` | Project regenerated for the new App files |
| Lint | `swiftlint lint --strict` and `xcrun swift-format lint --strict` on the changed files | No finding |
| Specifications | `./tools/openspec.sh validate implement-native-purchase-decisions --strict --no-interactive` | Valid |

## Scenario coverage

| Example | Test |
| --- | --- |
| 240.00 wait from 22 Oct 19:30 Berlin ends 29 Oct 19:30 across the clock change; a price edit keeps the end; early decision with ratings 4 and 2 | `waitAcrossClockChange` |
| Tiers 0, 1, 7, 30 days; a wait commitment at a lower price | `tiers` |
| 228.00 candidate and variance −12.00; 270.00 and a record before the start are not candidates | `candidates` |
| Linked 30.00 eligible, 49.99 not, 50.00 yes; review on day 14; return reminder two days before; refund keeps the answer | `reviews` |
| 4 of 6 after 22:00 not worth it (67%); 4 answers show no rate; small purchases count and total | `patterns` |
| Raised cap waits until 15 Oct 14:00; cancel keeps 100.00; lower cap at once; delete after 48 hours; over by 7.00 | `commitments` |
| Unknown with one Wallet draft; Over with the 12.50 record; On track with 18.00 left; day states | `challenges` |
| A repeated Wallet event is one draft; a confirmed draft is one expense | `wallet` |

## Gaps

- The screens and the Shortcuts action were compiled but not run in a Simulator or with a real Wallet automation.
- Review and return reminders are planned in the app; no system notification is scheduled.
- The purchase store is not in data export or restore.
- No purchase check, financing, Move to goal, or envelope-left feedback (F-260, F-269, F-268 feedback line).
