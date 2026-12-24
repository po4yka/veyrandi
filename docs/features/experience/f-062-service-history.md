# F-062 — Service cancellation, archives, and price history

Status: In the app.

## Purpose

Keep the history of a service after its future tracking changes.

## Scope

- Record price changes with effective dates and the original currency.
- Show an announced price change in the row, under Coming up, and as a price line in which planned prices are dashed.
- Separate cancellation intent, confirmed end of access, archive, and permanent deletion.
- Offer immediate or end-of-cycle tracking changes when applicable.
- Keep past payments and old plan amounts available for review.
- Explain that changing a tracking state does not cancel the provider service.

## Acceptance

- A future price change updates later estimates while earlier payments keep their recorded amounts.
- An unsuccessful state change leaves the original plan visible; archiving does not silently delete its payment history.

## Dependencies, defaults and gates

Retain condition revisions and linked payments. Reactivation creates a new effective period under the same subscription identity; archives stay searchable. Paused/archived records remain owned data and do not become active-plan usage. External assistance remains conditional on direct provider eligibility.

Use the [product baseline](../../product-decisions.md),
[domain model](../../domain-model.md), and
[security and recovery](../../architecture/security-and-recovery.md) as applicable.
