# J-001 — First local expense

Status: Planned.

## Goal and linked features

Record a first expense and verify the local account balance. Uses F-067, F-005, F-006, F-007, F-001, F-072, and F-083.

## Preconditions

The user has no records. The app can store data locally. Use a synthetic cash account in EUR with an opening balance of 100.00. Network access is unavailable.

## Main path

1. Open the first-run flow and choose local use. Select the display currency and calendar settings.
2. Create the cash account with a 100.00 opening balance. Confirm the opening date.
3. Open manual entry. Select Expense, the cash account, an exact financial date, and an optional category.
4. Enter 12.50 and inspect the account, currency, and date before saving.
5. Save once. Inspect the 87.50 account balance and accepted record.
6. Edit the amount to 10.00. Preview and save the correction, then close and reopen the app.

## Result

The ledger contains one expense: initially 12.50, then corrected to 10.00. The cash balance is 90.00 after relaunch. The accepted corrected amount, date roles, and chosen category remain available after relaunch. No cloud success is implied.

## Recovery and alternatives

Invalid amount or missing account leaves an editable draft and unchanged totals. Storage failure reports that saving failed. Retry with the same payload-bound operation ID; a committed result is returned without another expense.

## Decisions

Require account unit, event purpose, nonzero amount and financial date; category is optional. Keep recoverable manual drafts after relaunch. Opening anchors the start of its day and may be zero. Cloud setup is optional. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
