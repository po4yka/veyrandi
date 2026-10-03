# J-010 — Partial file import

Status: Planned.

## Goal and linked features

Import a valid subset while preserving failed and duplicate rows for review. Uses F-023, F-024, F-007, F-005, F-006, and F-022.

## Preconditions

A synthetic EUR account starts at 100.00. A supported file contains a new EUR 10.00 expense, a duplicate EUR 5.00 expense already recorded, a foreign expense with no rate, and a row with an invalid date.

## Main path

1. Select the file and account. Map amount, date, currency, and category fields or inspect supplied bank-file mappings.
2. Select the date format, decimal notation, and sign convention. Inspect the row preview.
3. Review the duplicate against its existing record. Exclude it and inspect the two failed rows.
4. Choose only the valid 10.00 new expense. Check the predicted balance and confirm partial import.
5. Open the result summary, inspect the imported record, then retry the same file in review.

## Result

Exactly one new expense is created. The balance decreases by 10.00. The result names accepted, excluded, and failed counts. Retry identifies the accepted row rather than silently importing it again.

## Recovery and alternatives

Cancellation changes nothing. Missing rates and invalid dates remain failed until corrected. Interrupted commit shows any saved subset and batch recovery.

## Decisions

Choose parser coverage, entity creation, and atomic versus partial confirmation.
