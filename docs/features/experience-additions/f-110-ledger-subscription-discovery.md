# F-110 — Subscription discovery from ledger feeds

Status: Planned.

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

## Dependencies and decisions

Depends on F-060, F-068, F-090, F-092, and transaction reconciliation. Detection location, supported history, confidence rules, review frequency, and dismissal retention remain open. This plan selects no bank connector and grants no payment authority.
