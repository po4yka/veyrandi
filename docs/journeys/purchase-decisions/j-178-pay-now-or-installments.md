# J-178 — Compare paying now with four installments

Status: Planned. This is a future user journey, not verified runtime behavior.

## Goal and linked features

Compare the cost and the forecast effect of paying now with four installments.

[F-269](../../features/purchase-decisions/f-269-financing-cost-check.md), [F-260](../../features/purchase-decisions/f-260-purchase-check.md), [F-038](../../features/planning/f-038-installment-plans.md), [F-034](../../features/planning/f-034-forecast-daily-allowance.md).

## Preconditions

A purchase costs 600. The provider offers 4 monthly payments from 5 Nov and a fee of 24, which the terms state as 6 a payment. The user enters interest 0.

## Main path

1. Run the purchase check for 600 and choose "Pay in parts". Enter 4 payments from 5 Nov, fee 24, and interest 0. The app estimates neither.
2. Inspect the cost. Total paid = 600 + 24 + 0 = 624. Extra cost = 624 − 600 = 24.
3. Inspect each payment: 150 principal + 6 stated fee = 156. 4 × 150 = 600 and 4 × 6 = 24, so 4 × 156 = 624.
4. Inspect the forecast: four obligations of 156 on 5 Nov, 5 Dec, 5 Jan, and 5 Feb, under the existing F-034 and F-038 obligation rule. Inspect the compare row "Pay now 600.00 · In parts 624.00".
5. Save the installment plan through F-038. Inspect that the schedule keeps the four payments and that the purchase cost of 600 counts once.

## Result

The purchase cost of 600 is counted once. The fee of 24 is separate. The four payments are obligations, not four purchases.

## Recovery and alternatives

A missing fee or interest input shows the total as unavailable, not zero. An invalid count blocks the plan. A failed save creates no obligations. An unknown currency rate blocks a combined line and names the rate. The user can keep paying now.

## Selected defaults and activation gates

Fees and interest are user inputs. The check adds no allowance formula for financing. Early payment and closing follow F-038. See [calculation rules](../../purchase-decisions/calculation-rules.md), [domain rules](../../domain-model.md), and [logical data](../../data-model.md).
