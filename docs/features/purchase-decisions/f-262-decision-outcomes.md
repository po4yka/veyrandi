# F-262 — Decision outcomes and not-spent amounts

Status: Planned. This document defines future scope, not implemented behavior.

## Purpose

Record bought, skipped, or still waiting; link the actual; keep not-spent amounts as estimates.

## Scope

- Move a wait through Waiting, Ready to decide, and Bought, Skipped, or Removed. Ready to decide stays until the user acts; nothing skips automatically.
- For Buy now, first show the existing candidates: expenses on or after the wait start (or the check date when there is no wait), same currency, within ±10% of the last price, same category or payee. The user confirms one, or chooses "Add new" to open the filled Expense form, so no duplicate actual is created.
- After confirmation, show variance as actual minus last price.
- For Skipped, record the last price as a not-spent estimate with its own total. A skip without a wait also counts.
- Skip or Buy now from a check that has no wait creates a purchase-kind `PlannedSpending` with a `PurchaseDecision` (origin: check).
- Offer "Move to goal" through the existing transfer or funding command; show not-spent and moved totals apart.
- Cancel the not-spent amount when a later Bought link is confirmed.

## Acceptance

- A skip at 240.00 shows "Not spent 240.00 (estimate)". A goal at 1000.00 stays 1000.00 until a 240.00 transfer is confirmed, then shows 1240.00.
- A 228.00 expense on 30 Oct is a candidate for a 240.00 wait started 22 Oct; after confirmation the variance is −12.00. A 270.00 expense is not a candidate.

## Dependencies, defaults and gates

Reuse `PlanActualLink` and variance from [F-207](../planned-spending/f-207-plan-actuals.md) and `MatchDecision` from [F-022](../records/f-022-capture-review-and-reconciliation.md); a candidate is never proof. Move to goal uses [F-040](../planning/f-040-savings-goals.md) and [F-204](../planned-spending/f-204-plan-funding.md); only a confirmed transfer or funding allocation changes a goal. A not-spent amount is never income, savings, or funding. This answers the [F-058](../planning/f-058-habit-weekend-savings.md) open question for single purchases. F-058 keeps habits; [F-059](../planning/f-059-wishlists-warranties.md) keeps the wishlist record. See the [family overview](../../purchase-decisions/README.md), [calculation rules](../../purchase-decisions/calculation-rules.md), [domain model](../../domain-model.md), and [data model](../../data-model.md).
