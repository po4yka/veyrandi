# F-265 — Spending commitments

Status: Planned. This document defines future scope, not implemented behavior.

## Purpose

Let the user set rules that become stricter at once and less strict only after a delay.

## Scope

- Create three kinds of commitment: a wait required above an amount, a weekly or monthly cap for a category, and a no-spend period for a scope.
- Apply a stricter change at once. Apply a less strict change (raise, shorten, pause, or delete) only after the delay. The default delay is 48 hours, and the delay of a commitment is fixed when the user creates it.
- Show a pending change with its effective time. The user can cancel it before that time.
- Show commitments in checks, wait tiers, and alerts. When two rules apply, the stricter one applies.
- Never block a payment or an entry. A cap crossing uses the actual or forecast logic of F-035.

## Acceptance

- On Tue 13 Oct at 14:00 the user raises a weekly Shopping cap from 100.00 to 150.00. The cap stays 100.00 until Thu 15 Oct at 14:00. If the user cancels the change before then, the cap stays 100.00.
- Lowering the same cap to 80.00 takes effect at once.
- With 92.00 spent this week, a 15.00 expense saves normally, and the cap shows "Over by 7.00 (actual)".

## Dependencies, defaults and gates

A commitment changes what the app shows, reminds, and asks. It moves no money and is different from classification rules in [F-011](../records/f-011-classification-rules.md) and from protected reserves on a funding allocation. Caps reuse [F-035](../planning/f-035-budget-threshold-alerts.md); a wait commitment changes the tier in [F-261](f-261-waiting-period-reflection.md); the check line comes from [F-260](f-260-purchase-check.md). Commitments belong to one space and follow its roles. The 48-hour delay is a selected default. Copy is neutral. See the [family overview](../../purchase-decisions/README.md), [calculation rules](../../purchase-decisions/calculation-rules.md), [domain model](../../domain-model.md), and [data model](../../data-model.md).
