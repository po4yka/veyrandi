# J-001 — First local expense

Status: Planned.

## Goal and linked features

Record a first expense and verify the local account balance. Uses F-067, F-005, F-006, F-007, F-001, F-072, and F-083.

## Preconditions

The user has no records. The app can store data locally. Use a synthetic cash account in EUR with an opening balance of 100.00. Network access is unavailable.

## Main path

1. Open the first-run flow and choose local use. Select the display currency and calendar settings.
2. Create the cash account with a 100.00 opening balance. Confirm the opening date.
3. Open manual entry. Select Expense, the cash account, an exact date, and a category.
4. Enter 12.50 and inspect the account, currency, and date before saving.
5. Save once. Open the record and account details, then close and reopen the app.

## Result

The ledger contains one 12.50 expense. The cash balance is 87.50. The original values and category remain available after relaunch. No cloud success is implied.

## Recovery and alternatives

Invalid amount or missing account leaves an editable draft and unchanged totals. Storage failure reports that saving failed. Retry only after checking whether the record exists.

## Decisions

Choose required first-run fields and the draft recovery policy. Cloud setup is optional.
