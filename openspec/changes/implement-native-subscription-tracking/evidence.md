# Evidence

All checks ran on 2026-11-02 in the worktree branch `feat/subscription-tracking`.

| Check | Command | Result |
| --- | --- | --- |
| Full package tests | `swift test -Xswiftc -warnings-as-errors` | Exit 0; 3182 tests passed in all targets |
| Scenario tests | `swift test --filter "SubscriptionReviewEngineTests\|NativeSubscriptionTrackingTests"` | 12 tests passed |
| Archive round trip | `swift test --filter NativeSubscriptionProfileArchiveTests` | 1 test passed |
| Catalog and routes | `swift test --filter "CatalogTests\|ShellCatalogTests\|ShellRouteTests"` | Passed |
| iOS compile | `xcodebuild -scheme VeyrandiUI -destination 'generic/platform=iOS Simulator' build` | Exit 0 |
| Lint | `swiftlint lint --strict` and `xcrun swift-format lint --strict` on the changed files | No finding |
| Specifications | `./tools/openspec.sh validate implement-native-subscription-tracking --strict --no-interactive`; `./tools/check-specs.sh` | Valid; 0 blocking issues |

## Scenario coverage

| Scenario | Test |
| --- | --- |
| Monthly renewal; announced price change (23 percent); large renewal | `SubscriptionReviewEngineTests` `monthlyRenewal`, `priceChange`, `largeRenewal` |
| Expiring card; trial end; archived plan | `SubscriptionReviewEngineTests.accountAndTrial` |
| Different amount (3.00 EUR); repeated charge; waiting; not found | `SubscriptionReviewEngineTests.chargeCheck` |
| Not used (155.88 EUR a year); recent yes | `SubscriptionReviewEngineTests.usage` |
| Two video services; two insurances; exposure per currency | `SubscriptionReviewEngineTests.overlapAndExposure` |
| Pick a found charge | `NativeSubscriptionTrackingTests.discovery` |
| Reactivate an ended plan; website validation | `NativeSubscriptionTrackingTests.profileAndReactivation` |
| Reminder lead time | `NativeSubscriptionTrackingTests.reminders` |
| Cost by type; next 12 against the recorded last 12 | `NativeSubscriptionTrackingTests.typeCosts` |
| Profile and account expiry in the archive and restore | `NativeSubscriptionProfileArchiveTests` |

## Gaps

- An independent review agent could not run in this session (the tool was not permitted); the parent reviewed the diff.
- The screens were compiled for iOS but not run in a Simulator: the picker to form sequence, VoiceOver order, and Dynamic Type are not observed.
- Reminders are planned in the app; system notification delivery is not part of this change.
- Payment exposure keeps one total per currency and does not convert to the reporting currency.
- Discovery dismissals last for one review; they are not stored.
