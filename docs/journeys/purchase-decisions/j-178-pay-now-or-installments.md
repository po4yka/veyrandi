# J-178 — Compare paying now with four installments

Status: Planned. This is a future user journey, not verified runtime behavior.

## Goal and linked features

Compare the cost and the forecast effect of paying now with four installments.

[F-269](../../features/purchase-decisions/f-269-financing-cost-check.md), [F-260](../../features/purchase-decisions/f-260-purchase-check.md), [F-038](../../features/planning/f-038-installment-plans.md), [F-034](../../features/planning/f-034-forecast-daily-allowance.md).

## Preconditions

A purchase costs 600. The provider offers 4 monthly payments and a fee of 24. The user enters interest 0. Capacity is 1,572 for 12 days including today, so the allowance is 131 a day.

## Main path

1. Run the purchase check for 600 and choose Compare financing. Enter 4 payments, fee 24, and interest 0. The app estimates neither.
2. Inspect the cost. Total paid = 600 + 24 + 0 = 624. Extra cost = 624 − 600 = 24. Each payment = 624 ÷ 4 = 156.
3. Inspect pay now: (1,572 − 600) ÷ 12 = 81 a day.
4. Inspect installments: the first 156 is due today, so (1,572 − 156) ÷ 12 = 118 a day. The other 3 payments are forecast obligations on later monthly dates.
5. Save the installment plan. Inspect the schedule: each 156 holds 150 of purchase cost and 6 of fee. 4 × 150 = 600 and 4 × 6 = 24.

## Result

The purchase cost of 600 is counted once. The fee of 24 is separate. The four payments are obligations, not four purchases.

## Recovery and alternatives

A missing fee or interest input shows the total as unavailable, not zero. An invalid count blocks the plan. A failed save creates no obligations. An unknown currency rate blocks a combined line and names the rate. The user can keep paying now.

## Selected defaults and activation gates

Fees and interest are user inputs. Early payment and closing follow F-038. See [calculation rules](../../purchase-decisions/calculation-rules.md), [domain rules](../../domain-model.md), and [logical data](../../data-model.md).
