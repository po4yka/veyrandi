# J-076 — Compare recurring cost alternatives

Status: Planned. This is a future user journey, not verified runtime behavior.

## Goal and linked features

Inspect cumulative actual charges and compare future uses of a recurring amount.

[F-036](../../features/planning/f-036-recurring-variable-bills.md), [F-060](../../features/experience/f-060-subscription-records.md), [F-104](../../features/planning-additions/f-104-debt-payoff-scenarios.md), [F-106](../../features/planning-additions/f-106-capital-growth-scenarios.md), [F-146](../../features/insights/f-146-cumulative-cost-scenarios.md), [F-147](../../features/insights/f-147-published-cost-context.md).

## Preconditions

Three confirmed charges of ten and a linked refund of five exist. Twelve future monthly charges of ten assume constant prices and no return, inflation, or fees.

## Main path

1. Inspect cumulative actual cost of 25 and its three charges and refund.
2. Choose a twelve-month horizon. Review projected cost of 120 separately from the actual 25.
3. Compare continuing the charges with ending them before the horizon. Inspect 120 hypothetical redirected funds, with no automatic contract change.
4. Preview using the difference for a goal or debt scenario. If return or inflation is selected, inspect the assumptions and their effects.

## Result

Past actual cost remains 25. Future alternative funds remain hypothetical. Does viewing the comparison cancel a subscription, repay principal, create interest income, or transfer savings? No. All totals identify their time period and component.

## Recovery and alternatives

Unknown frequency or invalid dates block the projection. Constant-price totals work without a comparison country, network, or public dataset. Missing inflation data affects only enriched scenarios. A changed source price marks a retained comparison stale; a failed source correction leaves confirmed totals unchanged.

## Selected defaults and activation gates

Expand actual calendar occurrences with effective prices, partial periods and explicit horizon. Keep observed refunds separate from future assumptions. Saved scenarios retain calculation inputs and a revision notice. Constant-price totals need no source or AI and do not guarantee savings.

Follow [F-146](../../features/insights/f-146-cumulative-cost-scenarios.md) and the
[product baseline](../../product-decisions.md). Synthetic values do not establish
real population coverage or production provider approval.
