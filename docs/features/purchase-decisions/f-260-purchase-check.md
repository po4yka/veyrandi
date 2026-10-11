# F-260 — Purchase check

Status: Planned. This document defines future scope, not implemented behavior.

## Purpose

Show what a possible purchase does to the user's budget, allowance, goals, and recent spending before payment.

## Scope

- Enter name, price, currency, category, and an optional link, note, "Repeats" period, or "Pay in parts" terms ([F-269](f-269-financing-cost-check.md)).
- Show the envelope after, the daily allowance after, goal delay, work hours, similar purchases in 90 days, and annual cost when "Repeats" is set. Each line shows its basis.
- Show a missing input as "Not available" with a reason and a fix action, never as 0.
- Offer Buy now, Wait, and Skip with equal weight. Below the lowest wait tier, Wait is not offered.
- Start from the Add chooser, Plans, a shared product link, or the App Intent ([F-267](f-267-purchase-check-shortcuts.md)).
- Do not store the check. Only Wait, Skip, or Buy now writes a record. Skip or Buy now from a check that has no wait creates a purchase-kind `PlannedSpending` with a `PurchaseDecision` (origin: check).
- Buy now first shows the existing match candidates. It opens the filled Expense form only on "Add new", so it creates no duplicate actual.

## Acceptance

- The Shopping envelope has 50.00 left. A check of 90.00 shows "Over by 40.00".
- With no pay basis, work hours show "Not available: Set a pay basis", not 0. At 18.00 net an hour, 90.00 shows 5 hours.
- 90.00 USD with no USD rate makes each combined line unavailable and names the rate.

## Dependencies, defaults and gates

The check adds no formula. It reuses the [F-034](../planning/f-034-forecast-daily-allowance.md) allowance, [F-035](../planning/f-035-budget-threshold-alerts.md) envelopes, [F-144](../insights/f-144-purchase-wage-equivalents.md) work hours (an earnings comparison, not time lost), [F-145](../insights/f-145-savings-time-equivalents.md) goal time, and [F-146](../insights/f-146-cumulative-cost-scenarios.md) annual cost. It shows facts, not a score or advice. A link shared through [F-018](../records/f-018-share-sheet-capture.md) fills fields and fetches no price. Nothing blocks or makes a payment. A line whose owner is not delivered shows "Not available": lines that depend on F-144–F-146 wait for delivery slice 6, and the F-018 share route waits for slice 4 ([delivery plan](../../architecture/delivery-plan.md)). See the [family overview](../../purchase-decisions/README.md), [calculation rules](../../purchase-decisions/calculation-rules.md), [domain model](../../domain-model.md), and [data model](../../data-model.md).
