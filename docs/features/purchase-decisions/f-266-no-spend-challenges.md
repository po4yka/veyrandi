# F-266 — No-spend challenges

Status: Planned. This document defines future scope, not implemented behavior.

## Purpose

Track a no-spend or capped period from actuals, not from check-ins.

## Scope

- Create a challenge with a period, a scope of categories, payees, or tags, and an allowance of 0 or an amount.
- Calculate the status from actuals in scope: On track, Over with the records that caused it, or Unknown when drafts or unreviewed captures are in scope.
- Calculate the status again after an edit, a deletion, a refund, or a capture review.
- Reuse the habit slot states for each day: avoided, consumed, unknown, and upcoming.
- Show no badges, levels, or celebration. Status copy is neutral.

## Acceptance

- In a no-spend month for Eating out, one unreviewed Wallet draft in scope makes the status "Unknown · 1 draft to review", not "On track".
- A 12.50 expense in scope on 14 Oct makes the status "Over" and lists that record. Deleting the record restores "On track".
- A capped period with an allowance of 50.00 and 32.00 spent shows "On track · 18.00 left".

## Dependencies, defaults and gates

Day slots reuse `HabitSummary` from [F-058](../planning/f-058-habit-weekend-savings.md) and the [capital and life models](../../../openspec/specs/capital-life-models/spec.md) contract. An avoided day is not money; a challenge creates no not-spent amount, income, or funding. Drafts come from [F-019](../records/f-019-apple-pay-capture.md) and other capture routes, and they stay Unknown until review in [F-022](../records/f-022-capture-review-and-reconciliation.md). Refunds follow the default period basis of the domain model. A challenge cannot prevent a payment. A no-spend commitment in [F-265](f-265-spending-commitments.md) can use the same scope. See the [family overview](../../purchase-decisions/README.md), [calculation rules](../../purchase-decisions/calculation-rules.md), [domain model](../../domain-model.md), and [data model](../../data-model.md).
