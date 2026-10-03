# F-047 — Reports, filters, and drill-down

Status: Planned. This document defines future scope, not implemented behavior.

## Purpose

Let the user trace a reported total back to the exact records and inclusion rules that produced it.

## Scope

- Filter by period, category, subcategory, account, tag, payee, space, and transaction type.
- Compare income and expenses, with cash-flow and account-specific summaries.
- Drill from a group to category, then subcategory and source transactions.
- Show all-time records, excluded amounts, and a readable table alternative.

## Acceptance

- A filtered summary and its source list produce the same total under the stated currency and inclusion rules.
- An empty selection, incomplete rates, or failed retrieval shows its actual state instead of a misleading zero or stale success.

## Dependencies and decisions

Reports default to financial date, app currency, accepted conversion basis and explicit inclusion. Alternate date/rate bases are named. Current results recalculate; retained snapshots keep input revisions and show staleness. Saved filters are typed scoped queries; export has an explicit coverage manifest. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
