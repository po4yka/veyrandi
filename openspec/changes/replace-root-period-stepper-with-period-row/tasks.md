# Tasks

## 1. Documents

- [x] 1.1 Add the owner decisions of 2026-11-23 to `docs/design/decision-log.md` and change the header rule in `docs/design/spec/03-information-architecture.md` (space by avatar only, period row, captions, tiles, no light in controls). Check `git status` of both files first. Verify: `rg -n "space-name Menu" docs/design DESIGN.md` shows only history text.

## 2. Period results

- [x] 2.1 Add the read that returns, for each period inside the data bounds, the net result in the reporting currency or no value when a conversion is not available. Reuse the existing calculation and rate services. Verify: new tests for a month with records, an empty month, and a month with a missing rate pass in the `unit` lane (`./tools/test-ios.sh unit VeyrandiShellTests/RootMonthResultsTests`). The sign of a deficit comes from the shared signed money format, which has its own tests.

## 3. Period row view

- [ ] 3.1 Add `RootPeriodRow` in `Sources/VeyrandiUI/Chrome` from the prototype: text only, selected word as a menu, year captions, result captions, leading-edge snapping, no drawn marks, no added haptic. Verify: SwiftUI previews render in light, dark, Increase Contrast, AX 3, and Russian with no truncated or overlapping text.
- [ ] 3.2 Add the accessibility element of the row: label, value, and the adjustable action that stops at the data bounds. Verify: a UI test decrements and reads the new value.
- [ ] 3.3 Add the String Catalog entries for the row in English and Russian. Check `git status` of the catalog first. Verify: the localization check of `docs/testing.md` for the catalog passes.
- [x] 3.4 Operate the row on the dedicated Simulator in a preview host: drag to an earlier month, tap a word, choose a month in the menu, and return with the current-period command. Verify: screenshots in `.local-output/` show the selected word on the title edge after each action. If snapping is not reliable, stop and report.

## 4. Shell

- [ ] 4.1 Remove the space-menu scroll header from `RootChrome`; drive the avatar and the subtitle from the measured visibility of the period row or of the top marker. Move `SpaceMenu` to the avatar for more than one space. Keep the sidebar header. Verify: the package builds, `rg -n "shell.space.menu" Sources` returns nothing, and a UI test with two spaces opens the menu from the avatar.
- [ ] 4.2 Show the selected period as the collapsed subtitle on Overview, Transactions, and Analytics, and hide the row and the subtitle while Transactions Search is active. Verify: UI tests for scroll past the row, partial visibility after rotation, and active Search pass.

## 5. Roots

- [ ] 5.1 Replace the stepper on Transactions with the period row and remove `NativeTransactionsMonthStepper`. Verify: the UI test "tap an earlier period" shows only the records of that month.
- [ ] 5.2 Replace the body of `NativeTransactionSummary` with the per-currency tiles; keep `NativeTransactionDayHeader`. Verify: UI tests for two currencies, hidden amounts, and an empty month pass; the AX 3 snapshot has no truncated figure.
- [ ] 5.3 Replace the stepper on Overview with the period row. Verify: the Overview UI test selects the previous month through the row and the hero shows that month.
- [ ] 5.4 Replace the stepper in the Analytics lead with the period row, for each range of the lead. Verify: the UI test selects Week and each word of the row names one week.
- [x] 5.5 Remove `NativeRootPeriodStepper` and the prototype file `RootTopMonthRowPrototype+Previews.swift`. Verify: `rg -n "NativeRootPeriodStepper|RootTopMonthRowPrototype" Sources Tests UITests` returns nothing.

## 6. Tests and checks

- [ ] 6.1 Update `ShellRootHeaderTestSupport` and the UI tests that used the space-name Menu or the stepper buttons. Verify: the `ui` lane of `./tools/test-ios.sh` passes on the dedicated Simulator.
- [ ] 6.2 Inspect and record the root snapshots that change (five roots; light and dark; iPhone and iPad). Verify: the `snapshot` lane passes after the inspected candidates are accepted.
- [ ] 6.3 Run the design review of the three changed roots with rendered evidence, and an independent code review of the full patch. Verify: each finding is fixed or recorded with its reason.
- [ ] 6.4 Run `./tools/openspec.sh validate replace-root-period-stepper-with-period-row --strict --no-interactive` and the project gate once. Verify: both exit with code 0.
