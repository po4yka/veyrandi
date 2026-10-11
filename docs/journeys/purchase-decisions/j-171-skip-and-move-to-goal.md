# J-171 — Finish a wait, rate desire again, skip, and move the amount to a goal

Status: Planned. This is a future user journey, not verified runtime behavior.

## Goal and linked features

Finish a wait, rate desire again, skip, and move part of the amount to a goal.

[F-261](../../features/purchase-decisions/f-261-waiting-period-reflection.md), [F-262](../../features/purchase-decisions/f-262-decision-outcomes.md), [F-040](../../features/planning/f-040-savings-goals.md), [F-204](../../features/planned-spending/f-204-plan-funding.md).

## Preconditions

An item with last price 240 had a 7-day wait that ended 8 Nov 18:30. Desire at the start was 4 of 5. The Travel goal has confirmed progress of 1,000.

## Main path

1. Open the Waiting list on 9 Nov. Inspect "Ready to decide". It stays until the user acts; no automatic skip.
2. Open the decide sheet. Rate desire again: 2 of 5, down from 4.
3. Choose Skip. Inspect "Not spent 240 (estimate)". Travel still shows 1,000.
4. Choose Move to goal. The existing transfer opens with 240 prefilled. Change it to 200 and confirm.
5. Inspect the totals. Travel: 1,000 + 200 = 1,200. Not spent: 240 (estimate). Moved: 200 (confirmed). The two totals are separate.

## Result

The item is Skipped. Goal progress changed only by the confirmed 200 transfer. The estimate is not income, savings, or funding.

## Recovery and alternatives

A cancelled or failed transfer leaves Travel at 1,000 and the item Skipped. The user can move the amount later. A goal in another currency with no known rate blocks the combined line and names the missing rate. Funding through F-204 follows the same confirmation rule. If the item is later linked as Bought, its not-spent amount is cancelled.

## Selected defaults and activation gates

A skip without a wait also gives a not-spent estimate. Only a confirmed transfer or funding allocation counts toward a goal. See [calculation rules](../../purchase-decisions/calculation-rules.md), [domain rules](../../domain-model.md), and [logical data](../../data-model.md).
