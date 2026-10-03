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

Needs searchable records, inclusion rules, and conversion provenance. Decide saved filters, historical rates, report exclusions, aggregation boundaries, and export coverage before reports become shareable.
