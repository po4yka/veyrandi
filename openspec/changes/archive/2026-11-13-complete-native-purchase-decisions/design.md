## Decisions
- **The check is not stored.** A decision from a check without a wait is a purchase record with a zero-day tier, decided at once. A purchase marked bought without a record can get its record later.
- **Envelope.** The first active expense-limit budget whose rules select the category, read in its current period with the budget pace of the Planning screen. The daily allowance after reuses `DailyAllowance`. Another currency is not converted; the line says that no rate exists.
- **Goal delay** is not available: goals hold a target and a date but no monthly saving amount, so a delay has no basis. The line says so.
- **Pay in parts** splits principal, fees, and interest into whole minor units with the remainder in the last payment, so the principal adds up to the price once. Fees and interest are totals; an empty field blocks the totals and 0 is valid. Forecast obligations for the parts are not created.
- **Move to goal** opens the goal funding review with the price filled in and records the allocation that the review saved; a later Bought keeps the moved funding.
- **Refund record.** A refund part into the account of the expense, with its payee, category, and note, up to the purchase amount and not before it.
- **Wallet routing.** The app stores the space of the open book; the intent tags each draft with it. A draft without a tag goes to the next open book.
- **Reminders** use their own request prefix at 09:00 local time, schedule only when permission exists, and never ask for it.
- **Restore** remaps records, categories, payees, and goal allocations; references that the restore did not keep are dropped.
