# F-260 — Purchase check

Status: Planned. This document defines future scope, not implemented behavior.

## Purpose

Show what a possible purchase does to the user's budget, allowance, goals, and recent spending before payment.

## Scope

- Enter a name, price, currency, category, optional link or note, optional "Repeats" period, and optional "Pay in parts" terms ([F-269](f-269-financing-cost-check.md)).
- Show the envelope after, the daily allowance after, goal delay, work hours, similar purchases in 90 days, and annual cost when "Repeats" is set. Each line shows its basis.
- Show a missing input as "Not available" with a reason and a fix action, never as 0.
- Offer Buy now, Wait, and Skip with equal weight. Below the lowest wait tier, Wait is not offered.
- Start from the Add chooser, Plans, a shared product link, or the App Intent ([F-267](f-267-purchase-check-shortcuts.md)).
- Do not store the check. Only Wait, Skip, or Buy now writes a record; Buy now opens an expense draft.

## Acceptance

- The Shopping envelope has 50.00 left. A check of 90.00 shows "Over by 40.00".
- With no pay basis, work hours show "Not available: set a pay basis", not 0. At 18.00 net an hour, 90.00 shows 5 hours.
- A price of 90.00 USD with no USD rate makes each combined line unavailable and names the missing rate.

## Dependencies, defaults and gates

The check adds no formula. It reads the allowance from [F-034](../planning/f-034-forecast-daily-allowance.md), envelope logic from [F-035](../planning/f-035-budget-threshold-alerts.md), work hours from [F-144](../insights/f-144-purchase-wage-equivalents.md) (an earnings comparison, not time lost), goal time from [F-145](../insights/f-145-savings-time-equivalents.md), and annual cost from [F-146](../insights/f-146-cumulative-cost-scenarios.md). It shows facts, not a score or advice. A link shared through [F-018](../records/f-018-share-sheet-capture.md) fills fields and fetches no price. Nothing blocks or makes a payment. See the [family overview](../../purchase-decisions/README.md), [calculation rules](../../purchase-decisions/calculation-rules.md), [domain model](../../domain-model.md), and [data model](../../data-model.md).
