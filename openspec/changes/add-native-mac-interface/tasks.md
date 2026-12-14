## 1. Direction

- [ ] 1.1 Build a SwiftUI prototype of the book window with synthetic data in two or three variants for the open points of DESIGN.md section 17: the place of the entry form, the table surface, the sidebar parts, the text styles, and the shortcuts. Check: the owner selects a variant in the running app.
- [ ] 1.2 Measure the light and the veil in a large Mac window: text contrast over a table and the frame time while a table scrolls. Check: the numbers are in `evidence.md`.
- [ ] 1.3 Record the owner selection in DESIGN.md section 17 and in the decision log, and update the requirements of this change that the selection changes. Check: `./tools/openspec.sh validate add-native-mac-interface --strict --no-interactive`.
- [ ] 1.4 List for each catalog feature whether the Mac app has it. Check: the owner confirms the list.

## 2. Shared module

- [ ] 2.1 Add the shared module to `Package.swift` and `project.yml`, link it from `VeyrandiUI` and from the Mac target, and add it to the scope of the view rules. Check: `python3 tools/verify-project.py --write`, `./tools/lint.sh`, and `swift build` on the Mac host.
- [ ] 2.2 Move the color sets, the Geist fonts with their registration, `VeyrandiTypography`, the `Lumen` values, and the motion tokens. Check: the iOS snapshot comparison shows no difference, and `python3 tools/color_tokens.py --check --gate` passes.
- [ ] 2.3 Move the amount text with its tests and strings. Check: `swift test` for the moved tests, and the scenario "Same amount text".
- [ ] 2.4 Move the book session and replace the reading and committing of `MacLedger` and `MacEntrySession` with it. Check: the existing desktop UI tests pass with `tools/test-mac.py`, and `PersonalBookRoundTripTests` passes.
- [ ] 2.5 Move the light and the veil. Check: the iOS snapshot comparison shows no difference, and the Mac app shows both in light and dark appearance and with Reduce Transparency.

## 3. Window

- [ ] 3.1 Build the sidebar, the content area, and the inspector with the five destinations and Review. Restore the window state. Check: desktop UI tests for the launch scenarios in English and Russian, two windows, and relaunch.
- [ ] 3.2 Build the menu bar with each command and its dimmed state, and the toolbar. Check: a desktop UI test reads each menu and runs New Record and Go to.
- [ ] 3.3 Build the Settings window, and move the sync panel and the agent access panel into it. Check: the existing sync and agent access UI tests pass through the new window.
- [ ] 3.4 Update README.md, F-087, and the application structure document for the new shortcuts and the new window. Check: text and link review.

## 4. Transactions

- [ ] 4.1 Build the table with its columns, the groups by day, sorting, and search. Check: desktop UI tests for sort, search, no result, and a split payment.
- [ ] 4.2 Build the record detail and the edit form in the inspector. Check: a desktop UI test edits an amount and reads the new total.
- [ ] 4.3 Build the entry of Expense, Income, Transfer, and Refund with the keyboard rules and the draft. Check: desktop UI tests for each type, an invalid amount, cancel with input, and a selection change during entry.
- [ ] 4.4 Build the commands for a selection and Trash. Check: a desktop UI test moves three records to Trash and cancels once.
- [ ] 4.5 Connect Undo and Redo to the undo manager of the window. Check: a desktop UI test for undo of an add, an edit, and a move to Trash.
- [ ] 4.6 Apply Hide amounts to each window and remove the sort by amount in hidden mode. Check: a desktop UI test with two windows.

## 5. Overview

- [ ] 5.1 Move the summary sentence, the tiles, and the chart marks that Overview needs into the shared module. Check: the iOS snapshot comparison shows no difference.
- [ ] 5.2 Build the Overview page with the lead and the blocks in the Customize order, and the pointer value of a chart. Check: a desktop UI test compares the hero figure and the month result with the Application projection for a synthetic book.

## 6. Planning, Capital, and Analytics

- [ ] 6.1 Build Planning: the commitments, budgets, subscriptions, recurring payments, goals, and plans. Check: the parity test for each budget remainder and each subscription cost.
- [ ] 6.2 Build Capital: accounts, investments, debts, property, and the net worth history. Check: the parity test for the net worth and each account balance.
- [ ] 6.3 Build Analytics: the reports, the comparison of periods, and Ask AI. Check: the parity test for each category total, and the state word when a rate is absent.

## 7. Files and acceptance

- [ ] 7.1 Open a review for a dropped file and for the import commands. Check: desktop UI tests for a supported bank file and an unsupported file. Review the privacy manifest and the usage descriptions for each new protected resource.
- [ ] 7.2 Review each Mac screen in the running app in light and dark appearance, with Reduce Transparency, Increase Contrast, and Reduce Motion, in English and Russian, and with the keyboard only. Check: the findings and their fixes are in `evidence.md`.
- [ ] 7.3 Check the Mac catalog for a missing Russian string and for a name that differs from the iOS name. Check: `./tools/lint.sh`.
