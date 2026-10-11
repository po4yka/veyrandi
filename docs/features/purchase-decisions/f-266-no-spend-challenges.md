# F-266 — No-spend challenges

Status: Planned. This document defines future scope, not implemented behavior.

## Purpose

Track a no-spend or capped period from actuals, not from check-ins.

## Scope

- Create a challenge with a period, a scope of categories, payees, or tags, and an allowance of 0 or an amount. A no-spend period is a challenge with allowance 0.
- Calculate the status from actuals in scope: Over, with the records that caused it, when the allowance is exceeded; else Unknown when any day is unknown; else On track.
- Calculate the status again after an edit, deletion, refund, or capture review.
- Derive a state for each day from actuals: avoided when the scope has no in-scope expense actual that day; consumed when it has one or more, or when the allowance is exceeded; unknown when an in-scope draft or unreviewed capture exists that day; upcoming for future days.
- Show no badges, levels, or celebration. Status copy is neutral.

## Acceptance

- In a no-spend month for Eating out, one unreviewed Wallet draft in scope makes the status "Unknown · 1 draft to review", not "On track".
- A 12.50 expense in scope on 14 Oct makes the status "Over" and lists that record. Deleting the record restores "On track".
- A capped period with an allowance of 50.00 and 32.00 spent shows "On track · 18.00 left".

## Dependencies, defaults and gates

Day states reuse only the state names of [F-058](../planning/f-058-habit-weekend-savings.md); they come from actuals, not from check-ins. An avoided day is not money; a challenge creates no not-spent amount, income, or funding. Drafts from [F-019](../records/f-019-apple-pay-capture.md) and other routes stay Unknown until review in [F-022](../records/f-022-capture-review-and-reconciliation.md). Refunds use the default period basis. A challenge cannot prevent a payment. A [F-265](f-265-spending-commitments.md) commitment changes checks and alerts; a challenge only tracks progress. See the [family overview](../../purchase-decisions/README.md), [calculation rules](../../purchase-decisions/calculation-rules.md), [domain model](../../domain-model.md), and [data model](../../data-model.md).
