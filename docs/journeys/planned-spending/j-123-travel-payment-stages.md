# J-123 — Plan vacation tickets with staged payments

Status: Planned.

## Goal and linked features

Plan vacation tickets with staged payments. Features: F-202, F-038, F-052, F-206, F-207.

## Preconditions

A future trip exists. Synthetic tickets cost 900, with a 300 advance and 600 later balance.

## Main path

1. Create a planned expense linked to the trip and select the ticket component.
2. Set the booking/payment deadlines and travel dates; reuse a linked installment schedule when present.
3. Review the 900 total and both payment stages once in the trip and forecast.
4. Record booking as a commitment with evidence, leaving payment status separate.
5. Link a confirmed 300 advance; inspect 300 paid and 600 unpaid. Link the later payment when it occurs.

## Result

Booking, paid amount, and travel fulfillment remain distinct. The trip and ledger refer to the same underlying payments.

## Recovery and alternatives

A deadline cannot create a payment. If an import already contains the advance, match it instead of adding another expense. Cancelled travel keeps actual charges and tracks refunds separately.

## Decisions

A stage links its surviving obligation and accepted partial payments once. Cancellation retains actuals and commitments until explicitly settled/waived. Exact allocation limits apply; no deadline creates a payment. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
