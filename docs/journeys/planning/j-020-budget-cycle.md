# J-020 — Complete a budget cycle

Status: Planned. This is a future user journey, not verified runtime behavior.

## Goal and linked features

Create a period plan, record spending, and review its carry-forward effects.

[F-005](../../features/records/f-005-accounts.md), [F-007](../../features/records/f-007-currencies-and-rates.md), [F-030](../../features/planning/f-030-budget-cycles-rollover.md), [F-031](../../features/planning/f-031-category-envelopes-groups.md), [F-032](../../features/planning/f-032-budget-inclusion-rules.md), [F-034](../../features/planning/f-034-forecast-daily-allowance.md), [F-035](../../features/planning/f-035-budget-threshold-alerts.md), [F-049](../../features/planning/f-049-period-comparison-year-review.md).

## Preconditions

A private book has a chosen currency and reconciled accounts. The user selects budget inclusion and rollover rules before reviewing totals.

## Main path

1. Create a monthly cycle with a visible start and end. Assign category amounts totaling 300.
2. Record included expenses totaling 120. Open the category detail and inspect its source records.
3. Confirm that the plan shows 180 remaining, while the forecast names its assumptions and remaining days.
4. Review a threshold notice, then open the next cycle and inspect the selected rollover adjustment.

## Result

Can the user trace the 120 spent and 180 remaining to the same records? Yes. The next period names its opening allocation and carry-forward amount.

## Recovery and alternatives

An invalid range or unavailable conversion blocks calculation. Failed entry preserves the draft. Disabled notifications leave the budget and in-app notice available.

## Decisions

Support named rollover policy, financial-day boundaries and optional caps. Default historical view recalculates corrections; a retained closed snapshot keeps its old basis and marks divergence. Purchase consumption and principal transfers remain distinct. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
