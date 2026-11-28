# J-074 — Explain an actual purchase in work equivalents

Status: Planned. This is a future user journey, not verified runtime behavior.

## Goal and linked features

Inspect the earnings equivalent of a confirmed purchase and its corrected net cost.

[F-001](../../features/records/f-001-manual-transactions.md), [F-003](../../features/records/f-003-transaction-changes.md), [F-007](../../features/records/f-007-currencies-and-rates.md), [F-054](../../features/planning/f-054-jobs-shifts-pay.md), [F-059](../../features/planning/f-059-wishlists-warranties.md), [F-144](../../features/insights/f-144-purchase-wage-equivalents.md).

## Preconditions

A synthetic purchase costs 120. Selected jobs earned net amounts of 80 over two eligible hours and 120 over eight hours in one period.

## Main path

1. Open the purchase context and select both jobs, pay period, net basis, and eligible-hour definition.
2. Inspect the combined rate: 200 divided by ten hours equals 20 per hour. Review the cost calculation of 120 divided by 20.
3. Choose a working-day equivalent using an explicitly entered six-hour day. Inspect six work hours or one such working day.
4. Link a refund of 20. Reopen the calculation and inspect net cost 100 and five work hours.

## Result

Each amount and denominator is traceable. The result describes an earnings equivalent, named as life time that the person spent at work. It is not actual extra work, calendar time, or a change to the length of life. Local calculations remain usable without a comparison country, network, or public dataset.

## Recovery and alternatives

A missing or nonpositive pay basis shows unavailable. Incompatible periods or currencies require correction. A failed refund save retains the prior result. Interest or loan principal stays separately labeled rather than counted as a second purchase.

## Selected defaults and activation gates

Support selected jobs and explicit paid/actual-hours bases, variable-pay observation periods, net/gross choices and named salary periods. Keep annualized figures labeled and rounding reproducible. Missing positive pay/time produces unavailable. Local calculation needs no AI.

Follow [F-144](../../features/insights/f-144-purchase-wage-equivalents.md) and the
[product baseline](../../product-decisions.md). Synthetic values do not establish
real population coverage or production provider approval.
