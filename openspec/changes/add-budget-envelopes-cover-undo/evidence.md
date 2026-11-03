# Evidence

Date: 2026-11-03. Xcode 27.2, iOS 27.0 Simulator.

## Observed checks

| Check | Command | Result |
| --- | --- | --- |
| Package tests | `swift test --jobs 4 -Xswiftc -warnings-as-errors` | All suites passed except `FXTransportTests.hugeBodyInChunksIsReturnedQuickly`, a timing test that fails under load and passes alone; the change does not touch it |
| Red, then green | lane logs in `.local-output/budget*/` | Core tests failed to compile, then passed; four rule tests (parent and child envelopes, zero limit, period after the horizon, Core lineage) failed on behavior, then passed; the strings suite failed with 30 missing keys, then passed |
| Lint | `swiftlint lint --strict` and `xcrun swift-format lint --strict` on every changed Swift file | exit 0 |
| Project graph | `python3 tools/verify-project.py` | exit 0 |
| Ad hoc signed and unsigned Simulator builds | `xcodebuild ... build` | exit 0 |
| UI tests, iPhone 17 Pro, iOS 27.0 | `VEYRANDI_SIMULATOR_ID=6363E25D-... ./tools/test-ios.sh ui VeyrandiUITests/NativeBudgetEnvelopeTests` | 3/3 passed: create with envelopes, Check row, Undo of creation, remove and Undo; remove an envelope in the editor, save, Undo; Cover from a donor envelope with the preview texts and the "Move" button |
| Existing budget UI test | `./tools/test-ios.sh ui VeyrandiUITests/NativeBudgetTests` on the same Simulator | 1/1 passed. On iPhone 18 Pro it fails earlier, in a keyboard-frame check that reports the keyboard below the window |
| Preview render | Xcode `RenderPreview` of `NativeBudgetCheckGroup+Previews.swift` | The Check group shows the income, cash, below-spent, and unbudgeted rows |

## Review

Independent money, data, and UI reviews ran with adversarial verification. 22 findings were confirmed and fixed, among them: a parent and a child category as envelopes (now refused), hidden mode in the Check group (one "Amounts are hidden" row), unknown save outcomes for Remove, Cover, and Undo (Check save status and Retry), Undo receipts for every budget save including cash budgets, a stale editor removal, archived budgets on detail pages, and donor amounts rounded down.

## Gaps

- After Undo, focus moves to New budget: native Planning has no More control.
- A grey Save does not move focus to the blocking envelope, because the disabled button receives no tap; the reason is in the accessibility hint and below the envelope field.
- Cover is on the budget detail page, not on the Planning budget row.
- VoiceOver speech, Russian, and hidden mode were not observed on a device.
- Restoring a removed or saved cash budget does not recheck backing; removal is refused while cash is reserved.
- Cash-mode envelope moves stay out of scope.
