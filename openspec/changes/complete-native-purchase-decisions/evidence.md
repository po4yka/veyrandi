# Evidence

All checks ran on 2026-11-03 in the worktree branch `feat/purchase-followups`.

| Check | Command | Result |
| --- | --- | --- |
| Rules | `swift test --filter "NativePurchaseFollowUpTests\|NativePurchaseDecisionTests\|SwiftDataPurchaseDecisionStoreTests"` | 15 + 1 tests passed |
| Full package tests | `swift test -Xswiftc -warnings-as-errors` | Exit 0; 3267 tests passed |
| App compile | `xcodebuild -project Veyrandi.xcodeproj -scheme Veyrandi -destination 'generic/platform=iOS Simulator' build` | Exit 0 |
| Project graph | `python3 tools/verify-project.py --write` | Regenerated for the new test file |
| Lint | `swiftlint lint --strict` and `xcrun swift-format lint --strict` on the changed files | No finding |
| Specifications | `./tools/openspec.sh validate complete-native-purchase-decisions --strict --no-interactive`; `./tools/check-specs.sh` | Valid; exit 0 |

## Scenario coverage

| Example | Test |
| --- | --- |
| 600.00 in 4 parts with 24.00 fees: 156.00 each, 624.00 total, 24.00 extra, dates 5 Nov to 5 Feb; 100.00 in 3 is 33.33, 33.33, 33.34; no interest is not available | `payInParts` |
| Envelope 50.00 left, check of 90.00 over by 40.00, 5 hours at 18.00, allowance after, similar purchases, yearly cost, gaps for category, pay basis, currency, and goal delay | `purchaseCheck` |
| Refund record with payee and category; above the purchase or before it is refused | `refund` |
| Review day and return reminder two days before; past days left out | `reminders` |
| Restore remaps reviews, categories, payees, and caps; a review of a record that was not restored is dropped | `restore` |
| Wallet drafts of another book stay in the inbox | `walletRouting` |
| A check decision without a wait; a purchase without a record gets one later | `checkDecision` |

## Gaps

- The screens, the notifications, and the Shortcuts action were compiled but not run in a Simulator or on a device.
- Goal delay stays not available: goals store no monthly saving amount.
- Pay in parts creates no forecast obligations yet.
- An end-to-end restore through the registry with a purchase book was not run as its own test; the wire and the remapping are covered.
