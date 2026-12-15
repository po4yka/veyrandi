# Mac desktop parity

Use the native book window and the shared financial rules to give the Mac the workflows and visualizations of the iPhone app. Follow DESIGN section 17. Keep Review, offline work, and recovery intact.

## Acceptance

Check interrupted entry, uncertain saves, and independent windows. Check setup, privacy, menus, transaction search and edits, reports and drill-down, planning, capital, and book management against the iOS app. Use synthetic books in English and Russian. Record tests and visual checks here.

## Work log

- Isolated the changes from ongoing agent integration work. The review reproduced draft loss after window close, an expense-only journal, and stale data without a visible warning. The debug prototype uses synthetic data. Keep it out of the product path.
- Moved ledger, entry, amount parsing, search and totals access to VeyrandiPresentation. The initial shared tests passed (82 session and query tests and 3 sync tests). The first Mac build showed account setup and a record table on synthetic data. The two-window test and all eight sync care UI tests passed.
- The first desktop run exposed stale expectations for the empty state and key events that did not reach the app with the Russian layout. Use the File menu in lifecycle tests. Verify hardware key equivalents separately with the synthetic app.
- Selected CSV output uses the native save panel, the selected book and the export permission. Only the person selects a destination. The file stays there until the person removes it. No additional recipient, tracking, network operation, or usage-description API is needed. Keep the sandbox and limit access to user-selected files.
- A synthetic Mac run restored an expense of 42 with the note Bus after window close and app restart. Saving it once left 58 of the opening EUR 100. The second desktop test run passed the two-window scenario and the income, edit, Trash, Undo scenario. The batch undo test must compare each result with the accepted single correction, because the ledger advances the metadata of components and movements.
- Shared checks passed for 83 session and query tests, 3 round-trip tests and 7 record action tests. A second complete Mac run had 2 failures among 13 ledger and sync scenarios and 7 among 11 agent and history scenarios. Inspect the exact note before closing a window as well as after restoring it. Several failures could not find a window control. Keep the inactive cover and run the scenarios again.
- Added report pages, accounts and transfer entry points, planning commands, and Settings. A report opens its source IDs in Transactions. The file command checks the book and permission and uses the filtered results if no row is selected.
- Moved subscription fields and the bank import session to the shared module. The Mac reads only files that the person selects or drops. The selected file reader checks the file type and size and releases security-scoped access. Import uses the current book and the same retained command as iOS. The file stays on the device.
- Added restoration of archived accounts and a dated reconciliation review. The menu bar summary is off by default. It uses the Overview cash flow component and the existing privacy cover. The preference uses app defaults, already declared in the Mac privacy manifest.
- The first import checks passed for the spec, screen text, and SwiftLint. Fixed a directional symbol and the heading style before running the full lint script, which passed. Standalone Swift type checks passed for the shared module and Mac sources after splitting the menu bindings. The Xcode build and the test runs were still waiting for the shared slot at this checkpoint.
- Added PDF delivery for Transactions and Capital. Both formats pass through the existing export authorization before and after rendering. A standalone check with the production page renderer read five pages back with PDFKit. It found the Cyrillic heading, amount, fee and last balance. It rejected empty input. Inspected a rendered Russian statement sample. Desktop panel operation is still open.
