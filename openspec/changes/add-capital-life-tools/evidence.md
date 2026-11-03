# Evidence

Date: 2026-11-03. Xcode 27.2, iOS 27.0 Simulator. Package tests, lint, and builds ran on the tree merged with `origin/main`; UI tests ran on the feature tree before that merge.

## Observed checks

| Check | Command | Result |
| --- | --- | --- |
| Package tests | `swift test --jobs 4 -Xswiftc -warnings-as-errors` | All 3,493 tests passed except two `FXTransportTests` timing tests (`largeBodyInChunksIsReturnedWhole`, `hugeBodyInChunksIsReturnedQuickly`) that fail under load; the suite passes alone (17/17), and the change does not touch it |
| New package tests | `NativeLifeBookTests`, `NativeLifeToolsTests`, `NativePlanDiscoveryTests`, `SwiftDataLifeBookStoreTests`, `NativeInvestmentReversalTests` | 39 tests in the package run |
| Red, then green | lane logs in `.local-output/lifebook/`, `.local-output/lifefix/` | Life book tests failed to compile, then passed; the claim cap, the restored-reversal block, and the future-dated wishlist purchase tests failed with each guard turned off, then passed |
| Lint | `swiftlint lint --strict` and `xcrun swift-format lint --strict` on every changed Swift file | exit 0 |
| Project graph | `python3 tools/verify-project.py` | exit 0 |
| Ad hoc signed and unsigned Simulator builds | `xcodebuild ... build` | exit 0 |
| UI tests, iPhone 17 Pro, iOS 27.0 | `./tools/test-ios.sh ui VeyrandiUITests/NativeLifeToolsTests` | 3/3 passed: shopping checkout with an explicit amount and reversal with a reason; weekend budget with spending between its dates; business allocation in the summary and the CSV export sheet |
| UI tests, same Simulator | `./tools/test-ios.sh ui VeyrandiUITests/NativePlansTests VeyrandiUITests/NativeTradeReversalTests` | 2/2 passed: plan views, search with filters, wishlist Bought; a recorded buy reversed with a reason stays in trade history |
| Budget regression | `./tools/test-ios.sh ui VeyrandiUITests/NativeBudgetEnvelopeTests VeyrandiUITests/NativeBudgetTests` | 4/4 passed |

## Review

Independent money, data, and UI reviews ran with adversarial verification. 16 of 17 findings were confirmed and fixed, among them: a plan with no estimate could not be saved; one source record could be claimed by two businesses; stale or over-cap allocations reached the CSV; a reversed checkout's expense restored from Trash allowed a second checkout; a stale pending checkout blocked its list with no way out; future-dated expenses counted as a bought wishlist item; and edit forms showed exact amounts in hidden mode. The UI tests found four more defects, which are fixed: the checkout date default, the Plans summary label, the Filters button hidden during search, and trade history identifiers.

## Gaps

- The trade reversal UI test uses a fresh local store, because a reviewed trade must be dated today and the example data is in the past.
- The CSV UI test does not tap Save CSV; formula neutralization is checked in package tests only.
- A reversed checkout's expense can still be restored from Trash; the list then refuses a new checkout.
- VoiceOver speech, Russian, and hidden mode were not observed on a device. The full UI lane and the rest of `NativeInvestmentTests` were not run.
