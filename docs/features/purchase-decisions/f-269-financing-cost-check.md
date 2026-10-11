# F-269 — Financing cost check

Status: Planned. This document defines future scope, not implemented behavior.

## Purpose

Show the total paid, extra cost, and future payments of an installment or pay-later choice.

## Scope

- Add "Pay in parts" to the purchase check and the purchase plan: number of payments, schedule, fees, and interest. All amounts are user inputs.
- Show Total paid as price plus fees plus interest, Extra cost as total paid minus price, and "{amount} a month for {n} months".
- Show the compare row "Pay now {price} · In parts {total}".
- Add each future payment to the forecast as an obligation and count the purchase cost once.
- Keep Total paid and Extra cost unavailable until fees and interest each have a value; 0 is a valid value. The app does not estimate fees or interest.

## Acceptance

- 600.00 in 4 monthly payments with a 24.00 fee and 0.00 interest gives Total paid 624.00, Extra cost 24.00, and "156.00 a month for 4 months" (150.00 principal and 6.00 fee each). The forecast adds four 156.00 obligations and counts the 600.00 cost once.
- 100.00 in 3 payments with no fee gives 33.33, 33.33, and 33.34.
- An empty interest field shows Total paid as "Not available: enter interest or 0".

## Dependencies, defaults and gates

The schedule and the final rounding adjustment come from [F-038](../planning/f-038-installment-plans.md): principal installments sum to the price, a repayment is not another expense, and fees and interest are separate costs. Future payments enter the forecast of [F-034](../planning/f-034-forecast-daily-allowance.md) once. The check writes nothing; an installment plan exists only after the user saves it through F-038. The result is a comparison of stated terms, not credit advice. There is no provider integration. See the [family overview](../../purchase-decisions/README.md), [calculation rules](../../purchase-decisions/calculation-rules.md), [domain model](../../domain-model.md), and [data model](../../data-model.md).
