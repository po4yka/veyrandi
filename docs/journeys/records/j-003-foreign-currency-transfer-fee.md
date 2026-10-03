# J-003 — Foreign currency transfer with a fee

Status: Planned.

## Goal and linked features

Move money between two accounts and keep the fee separate from the transferred principal. Uses F-005, F-002, F-007, F-008, and F-006.

## Preconditions

Synthetic accounts hold USD 200.00 and EUR 20.00. The user knows the received amount and fee. Use the accepted rate of EUR 0.90 per USD 1.00.

## Main path

1. Open Transfer and select the USD source and EUR destination.
2. Enter USD 100.00 sent and EUR 90.00 received. Check the rate direction and both account effects.
3. Add a USD 2.00 fee charged to the source account and choose its expense category.
4. Review the exact date, original amounts, accepted rate, and source evidence.
5. Confirm the transfer and open both account details and the spending report.

## Result

The source balance becomes USD 98.00 and the destination becomes EUR 110.00. The USD 100.00 principal is excluded from expense and income totals. The USD 2.00 fee contributes to expenses.

## Recovery and alternatives

A missing rate requires an explicit valid value. The same account cannot be both endpoints. Failed confirmation must not leave an undisclosed one-sided transfer.

## Decisions

Principal and fee movements commit/edit/trash/restore atomically. Fee uses its selected paying account unit. Use accepted rates, half-even conversion and explicit residuals. A refreshed rate cannot change accepted amounts. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
