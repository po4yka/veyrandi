# F-110 — Subscription discovery from ledger feeds

Status: In the app.

## Purpose

Find possible service commitments in received transactions and let the user decide which ones to track.

## Scope

- Analyse authorized ledger feeds or selected imported history, separate from manually configured recurrence.
- Show candidate merchant, source account, observed dates, amounts, currency, and proposed interval.
- Explain the evidence and uncertainty; allow acceptance, correction, dismissal, and manual entry.
- Reconcile an accepted candidate with existing services and later source corrections.
- Keep expected future charges separate from confirmed transactions.

## Acceptance

- Accepting a synthetic monthly candidate creates one tracking record linked to its evidence without adding another payment.
- A duplicate, incomplete feed, or revoked connection cannot silently create or delete a service; manual tracking remains usable.

## Dependencies, defaults and gates

Run detection locally over authorized accepted observations. Default candidates need three similar merchant/currency charges and an interval; variable-price evidence shows ranges. Recompute on new evidence, preserve dismissals by pattern, and require review before creating a contract. Direct bank sources remain individually gated.

Use the [product baseline](../../product-decisions.md),
[domain model](../../domain-model.md), and
[security and recovery](../../architecture/security-and-recovery.md) as applicable.
