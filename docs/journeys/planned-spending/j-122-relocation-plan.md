# J-122 — Plan a relocation with a refundable deposit

Status: Planned.

## Goal and linked features

Plan a relocation with a refundable deposit. Features: F-202, F-203, F-204, F-205, F-207.

## Preconditions

All illustrative amounts are synthetic in one currency. Transport is 400, a moving service is 250, and a refundable deposit is 600.

## Main path

1. Create a relocation event and set its event date separately from payment deadlines.
2. Add the three components and classify the deposit as refundable under the selected finance rules.
3. Inspect required cash of 1250, expected consumed spending of 650, and the separate 600 deposit exposure.
4. Review funding and a dated forecast; no anticipated deposit return increases available cash.
5. Later link actual service payments and the deposit record, preserving their financial classifications.

## Result

The plan prepares cash for the full event without describing a recoverable deposit as ordinary consumption.

## Recovery and alternatives

Unknown deposit terms remain unresolved; the app cannot assume a refund. If retained or returned later, link the actual evidence and recalculate. Changing a component updates estimates without rewriting paid records.

## Decisions

Deposit payment is cash exposure; confirmed return reduces it and retained portion becomes consumed expense. Fees and milestones have separate components/obligations. Exact actual links and accepted currencies prevent duplicate counting. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
