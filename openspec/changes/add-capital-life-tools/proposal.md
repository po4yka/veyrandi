## Why

The root mockup ("Capital and life workflows" and "Complete plan workflows") defines shopping checkout, weekend budget windows, a wishlist, a local CSV export for business records, investment trade reversal, and plan discovery. The native app has Core engines for shopping and business only, and no storage, commands, or screens for any of the six. On 2026-11-03 the owner asked for an end-to-end native implementation.

## What Changes

- A per-space life book stores shopping lists and items, weekend windows, business contexts with clients and allocations, and plans. It is part of the local backup and restore.
- Shopping checkout records one reviewed expense with an explicit amount, account, and date, keeps the estimate, and can be reversed with a reason.
- Weekend windows read recorded spending by stated dates and category against an optional budget.
- Plans (purchase and expense kinds) have a Plans page with All, Purchases, and Expenses views, search, filters, a summary, and empty states. The wishlist is the purchase view with wanted, postponed, removed, and bought states; bought needs a confirmed record.
- Business contexts allocate source records to clients with a classification, and export the allocations as a local CSV file.
- An investment trade can be reversed with a reason through one reviewed command. The trade history shows reversed trades.

## Impact

- Core: a reviewed investment reversal operation, its validation, wire codec, and recovery content.
- Application and Persistence: the life book models, store, wire codec, archive and restore inputs, and preparation for checkout, reversal, and CSV.
- UI: a Life tools hub, shopping, weekend, business, Plans, and trade history screens in English and Russian.
- Habits beyond weekend windows, plan payments and funding, and business tax rules stay out of scope.
