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
