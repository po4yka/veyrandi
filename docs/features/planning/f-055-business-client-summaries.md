# F-055 — Business records, clients, and tax summaries

Status: Planned. This document defines future scope, not implemented behavior.

## Purpose

Separate user-recorded business activity from personal spending and provide inspectable summaries for later review.

## Scope

- Create distinct business contexts with linked clients, income, expenses, and notes.
- Filter records and compare business cash flow for a chosen period.
- Show a summary of user-entered tax categories and amounts with record links.
- Keep estimates, invoices or requests for payment, and confirmed receipts clearly labeled.

## Acceptance

- A client or business summary agrees with its included records and does not silently include personal transactions.
- Missing classification or rate inputs are shown as unresolved; the app does not declare a tax filing correct or submit it.

## Dependencies and decisions

Business scope is user-entered client allocations, labels, rates, scenarios and export. EN/RU presentation covers target markets without country-specific tax liability, filing or payroll. Required missing classification is visible. Space authority governs shared summaries. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
