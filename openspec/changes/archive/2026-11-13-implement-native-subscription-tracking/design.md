## Context
Core already holds subscription plans, terms, access intervals, discovery, and cost engines. `define-subscription-tracking` owns the review rules.

## Decisions
- **One profile on the subscription.** Type, paying account, website, usage answer, and reminder live in `SubscriptionProfile`. Every rebuild of a subscription (edit, lifecycle, working read, restore) carries it; restore maps the paying account to the restored account.
- **Account expiry on the account.** `Account.expiry` is optional and moves no money. The account correction form edits it.
- **Engines are pure.** Decision points, the charge check, usage, overlaps, exposure, and reminders read the book and create nothing.
- **Exposure keeps currencies apart.** A paying account shows one monthly total for each currency. No reporting conversion is applied, so no rate is assumed; converting with a current rate is a later change.
- **Charge check candidates.** A recorded expense matches by the subscription counterparty, or by a payee with the subscription name. Actual links are not persisted natively, so every expense is unlinked.
- **Fixed term.** A prepaid or active access interval that ends in the horizon is the fixed-term decision point, because plain terms always have an end date in the native model.
- **Discovery dismissals stay in the review.** A dismissed pattern is not stored yet.
- **Reminders are planned, not delivered.** The schedule uses each subscription's lead time (standard is one day). System notification delivery belongs to the upcoming-due notification work.
- **Reactivation keeps the identity.** New terms start on or after today; earlier terms and payments stay; the plan horizon grows.
- **Service templates** are generic names with a type, a symbol, and a repeat. They never suggest a price.

## Risks
- A payee name match can miss a payment under another name.
- The comparison with the last 12 months uses recorded expenses of the tracked payees, not linked payments.
