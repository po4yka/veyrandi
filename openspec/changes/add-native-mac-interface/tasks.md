## 1. Direction

- [ ] 1.1 Build a SwiftUI prototype of the book window with synthetic data in two or three variants for the open points of DESIGN.md section 17: the place of the entry form, the table surface, the sidebar parts, the text styles, and the shortcuts. Check: the owner selects a variant in the running app.
- [ ] 1.2 Measure the light and the veil in a large Mac window: text contrast over a table and the frame time while a table scrolls. Check: the numbers are in `evidence.md`.
- [ ] 1.3 Record the owner selection in DESIGN.md section 17 and in the decision log, and update the requirements of this change that the selection changes. Check: `./tools/openspec.sh validate add-native-mac-interface --strict --no-interactive`.
- [ ] 1.4 List for each catalog feature whether the Mac app has it. Check: the owner confirms the list.

## 2. Shared module

- [ ] 2.1 Add the shared module to `Package.swift` and `project.yml`, link it from `VeyrandiUI` and from the Mac target, and add it to the scope of the view rules. Check: `python3 tools/verify-project.py --write`, `./tools/lint.sh`, and `swift build` on the Mac host.
- [ ] 2.2 Move the color sets, the Geist fonts with their registration, `VeyrandiTypography`, the `Lumen` values, and the motion tokens. Give the shared module its own resource bundle, keep the string bundle of `VeyrandiUI` for `App/` and `Widgets/`, and move the color set path of `tools/color_tokens.py`. Check: the iOS snapshot comparison shows no difference, `python3 tools/color_tokens.py --check --gate` passes, and the widgets build.
- [ ] 2.3 Move the amount text with its tests and strings, with the row size given by the caller. Check: `swift test` for the moved tests, and the scenario "Same amount text".
- [ ] 2.4 Move the book session and replace the reading and committing of `MacLedger` and `MacEntrySession` with it. The Mac keeps `DomainTimeZone` for the day of a record. Check: the existing desktop UI tests pass with `tools/test-mac.py`, and `PersonalBookRoundTripTests` passes.
- [ ] 2.5 Move the light, its shader source, and the veil. Keep `LumenCoverProbe` and the touch response of the veil in `VeyrandiUI`. Check: the iOS snapshot comparison shows no difference, the light optics UI tests of the iPhone app pass, and the Mac app shows both layers in light and dark appearance and with Reduce Transparency.

## 3. Window

- [ ] 3.1 Build the sidebar, the content area, and the inspector with Overview, Transactions, and Review, and the space menu. Keep the Overview content, the history import offer, and the Review pages that the app has. Restore the window state. Check: desktop UI tests for the launch scenarios in English and Russian, two windows, relaunch, and the history import offer.
- [ ] 3.2 Build the menu bar with each command and its dimmed state, and the toolbar. Check: a desktop UI test reads each menu and runs Add and Go to.
- [ ] 3.3 Build the Settings window with Sync and backup and Agent access. Cover it with the book. Check: the existing sync and agent access UI tests pass through the new window, and a UI test hides the book with Settings open.
- [ ] 3.4 Update the documents that name the current shortcuts, Journal, or the panels: `README.md`, `docs/testing.md`, F-087, the application structure document, the feature coverage map, and the `macos-readiness` skill. Check: text and link review, and `python3 tools/verify-skills.py`.

## 4. Transactions

- [ ] 4.1 Build the table with its columns, the groups by day for the sort by date, sorting, search, and the day line. Check: desktop UI tests for both sort scenarios, search, no result, a day selection, and a split payment.
- [ ] 4.2 Build the record detail and the edit form in the inspector. Check: a desktop UI test edits an amount and reads the new total; the skipped-day test of the financial date display passes for the table and the detail.
- [ ] 4.3 Build the entry of Expense, Income, Transfer, and Refund with the keyboard rules and the draft. Check: desktop UI tests for each type, an invalid amount, save and start the next record, cancel with input, and a selection change during entry.
- [ ] 4.4 Build the commands for a selection, with their reviews, and Trash. Check: a desktop UI test moves three records to Trash, cancels once, and exports two records.
- [ ] 4.5 Connect Undo and Redo to the undo manager of the window. Check: desktop UI tests for undo of an add, an edit, a move to Trash, and a command for a selection; a test for a record that changed in another window.
- [ ] 4.6 Apply Hide amounts to each window, reset it at launch, and remove the sort by amount in hidden mode. Check: a desktop UI test with two windows and a relaunch.
- [ ] 4.7 Dim the commands that change the book in a space that the person cannot change. Check: a test of the command state for a read-only space.

## 5. Acceptance

- [ ] 5.1 Review each Mac screen in the running app in light and dark appearance, with Reduce Transparency, Increase Contrast, and Reduce Motion, in English and Russian, and with the keyboard only. Check: the findings and their fixes are in `evidence.md`.
- [ ] 5.2 Check the Mac catalog for a missing Russian string and for a name that differs from the iOS name. Check: `./tools/lint.sh`.
