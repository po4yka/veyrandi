# F-265 — Spending commitments

Status: Planned. This document defines future scope, not implemented behavior.

## Purpose

Let the user set rules that become stricter at once and less strict only after a delay.

## Scope

- Create a wait of a number of days required at or above an amount, or a weekly or monthly cap for a category. A no-spend period is a [F-266](f-266-no-spend-challenges.md) challenge with allowance 0, not a commitment.
- Commitments change checks and alerts; challenges track progress.
- Apply a stricter change (lower, longer, wider scope) at once. Apply a less strict change (raise, shorten, narrower scope, pause, delete) after a delay of 48 hours. The delay is a selected default, the same for every commitment; the user cannot choose another delay.
- Show a pending change with its effective time. The user can cancel it before then.
- Show commitments in checks, wait tiers, and alerts. When two rules apply, the stricter applies.
- Never block a payment or an entry. A cap crossing uses F-035 actual or forecast logic.

## Acceptance

- On Tue 13 Oct at 14:00 the user raises a weekly Shopping cap from 100.00 to 150.00. The cap stays 100.00 until Thu 15 Oct at 14:00; a cancel before then keeps 100.00.
- Lowering the cap to 80.00 takes effect at once.
- With 92.00 spent this week, a 15.00 expense saves normally and the cap shows "Over by 7.00 (actual)".

## Dependencies, defaults and gates

A commitment changes what the app shows, reminds, and asks; it moves no money. It differs from classification rules in [F-011](../records/f-011-classification-rules.md) and from protected reserves on a funding allocation. Caps reuse [F-035](../planning/f-035-budget-threshold-alerts.md). A wait commitment changes the tier in [F-261](f-261-waiting-period-reflection.md) and appears as a line in [F-260](f-260-purchase-check.md). Commitments belong to one space and follow its roles. See the [family overview](../../purchase-decisions/README.md), [calculation rules](../../purchase-decisions/calculation-rules.md), [domain model](../../domain-model.md), and [data model](../../data-model.md).
