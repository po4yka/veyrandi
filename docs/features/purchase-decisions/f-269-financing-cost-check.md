# F-269 — Financing cost check

Status: Planned. This document defines future scope, not implemented behavior.

## Purpose

Show the total paid, extra cost, and future payments of an installment or pay-later choice.

## Scope

- Add "Pay in parts" to the check and the purchase plan: number of payments, schedule, fees, and interest, all user inputs.
- Show Total paid (price plus fees plus interest), Extra cost (total paid minus price), and "{amount} a month for {n} months".
- Show "Pay now {price} · In parts {total}".
- Add each future payment to the forecast as an obligation; count the purchase cost once.
- Keep totals unavailable until fees and interest each have a value; 0 is valid. The app does not estimate fees or interest.

## Acceptance

- 600.00 in 4 monthly payments from 5 Nov with a 24.00 fee, stated as 6.00 a payment, and 0.00 interest: Total paid 624.00, Extra cost 24.00, "156.00 a month for 4 months" (150.00 principal + 6.00 fee each) on 5 Nov, 5 Dec, 5 Jan, and 5 Feb. The 600.00 cost counts once.
- 100.00 in 3 payments with no fee gives 33.33, 33.33, and 33.34.
- An empty interest field shows Total paid as "Not available: Enter interest or 0".

## Dependencies, defaults and gates

The schedule and final rounding adjustment come from [F-038](../planning/f-038-installment-plans.md): principal installments sum to the price, a repayment is not another expense, and fees and interest are separate costs. Future payments enter the [F-034](../planning/f-034-forecast-daily-allowance.md) forecast once, under the existing F-034 and F-038 obligation rule; the check adds no allowance formula for financing. The check writes nothing; an installment plan exists only after the user saves it through F-038. The result compares stated terms and is not credit advice. See the [family overview](../../purchase-decisions/README.md), [calculation rules](../../purchase-decisions/calculation-rules.md), [domain model](../../domain-model.md), and [data model](../../data-model.md).
