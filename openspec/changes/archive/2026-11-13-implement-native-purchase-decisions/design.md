## Context
Core has a generic `PlannedSpending` model but no native purchase plans. The mockup contracts (`Executable waits and decisions`, `purchase reviews and patterns`, `commitments and challenges`, `system purchase handoffs`) set the rules.

## Decisions
- **A separate store, not ledger records.** Waits, answers, commitments, challenges, and Wallet drafts move no money, so they live in one per-book SwiftData store (`purchase-decisions.sqlite`), saved whole with a revision. The ledger stays the only source of actuals. Book deletion removes the file with the other book stores.
- **A wait stands alone.** It is not a `PlannedSpending` yet. Bought links to an expense record by identity; Bought without a record is allowed. Move to goal and the purchase check are not in this change.
- **Fixed tier and local end.** The tier comes from the price (and a wait commitment); the end is the same local time after the tier days in the zone of the start, so it crosses clock changes. Extensions move the end later; a price edit never shortens it.
- **Candidates are proposals.** Expenses from the start day, same currency, within 10 percent of the last price, with the category or the shop of the wait. Only a confirmation links one.
- **Refunds are marked.** The native entry has no refund kind yet, so a review is marked refunded by the person; the mark removes the return reminder and keeps the answer.
- **Reminders are planned.** Review days and return reminders show in the app; system notification delivery is not part of this change.
- **Commitments.** Stricter changes apply at once; a raise, a wider period, a pause, or a delete waits a fixed 48 hours and can be cancelled. Weeks start on Monday.
- **Challenges.** Over before Unknown before On track. A Wallet draft has no category, so a pending draft in the period counts as in scope for a category challenge; for a payee challenge its merchant must name a scoped payee. Refund components in scope lower the spent amount.
- **Wallet capture.** The intent writes a draft to an inbox file with a generic reply, so a locked device shows no amount. The identity is the amount, merchant, card, and minute; a repeat is one draft. The app moves inbox drafts into the open book on mount and when it becomes active. The envelope-left feedback of F-268 is not part of this change.

## Risks
- Inbox drafts go to the book that is open when the app reads the inbox.
- The purchase store is not part of data export or restore yet.
