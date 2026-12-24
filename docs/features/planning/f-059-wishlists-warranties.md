# F-059 — Wishlists and warranty records

Status: Partly built. An owned item holds proof of purchase, warranty dates, reminders, a photo and PDF documents (10 MB each) in the attachment store; they stay on the device, enter the backup, and do not sync. An owned item can have a last day, and an item with a linked purchase shows its [work time a day](../../specs/life-time-threads.md). This file does not track the rest of the scope.

## Purpose

Keep intended purchases and product cover information separate from completed spending, with dates and costs the user can inspect.

## Scope

- Create wishlist items with price, currency, notes, image, and optional target date.
- Show estimated work hours from a selected job and optionally connect a savings goal.
- Record purchase links, warranty start and end dates, supporting documents, and reminders.
- Preserve bought, postponed, removed, and expired states without initiating a purchase or claim.
- Reuse F-200–F-208 for the dedicated purchase/expense planning screen, estimates, funding, scenarios, and actual-payment reconciliation. This feature retains wishlist and warranty evidence; see [planned spending](../../planned-spending/README.md).
- Reuse [F-261](../purchase-decisions/f-261-waiting-period-reflection.md) for a wait on a wishlist item and [F-262](../purchase-decisions/f-262-decision-outcomes.md) for its decision outcome; this feature keeps the wishlist record.

## Acceptance

- Marking an item bought links a confirmed transaction; planned price changes do not rewrite that transaction.
- Missing pay, currency, or warranty dates produce an unresolved estimate or reminder state rather than assumed coverage.

## Dependencies and decisions

Wishlist is a plan with linked funding, not an asset or expense. Owned item and warranty use proof, stated terms and optional dates/reminders. Missing terms stay unresolved. Work-hour and savings-period equivalents retain separate selected bases; no legal coverage is inferred. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
