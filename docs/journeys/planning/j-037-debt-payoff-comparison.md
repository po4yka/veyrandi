# J-037 — Compare and track debt payoff plans

Status: Planned. This is a future user journey, not verified runtime behavior.

## Goal and linked features

Compare repayment strategies and extra payments, then link a real repayment to the selected plan.

[F-002](../../features/records/f-002-transfers-and-fees.md), [F-034](../../features/planning/f-034-forecast-daily-allowance.md), [F-039](../../features/planning/f-039-upcoming-calendar-reminders.md), [F-044](../../features/planning/f-044-debts-repayments.md), [F-045](../../features/planning/f-045-credit-card-planning.md), [F-104](../../features/planning-additions/f-104-debt-payoff-scenarios.md).

## Preconditions

Two debts have user-entered balances, annual rates, and minimum payments. The repayment budget covers both minimums; no scenario changes the actual balances.

## Main path

1. Create a scenario with the stated start date and inspect its assumptions.
2. Compare smallest-balance-first and highest-interest-first payment orders, estimated interest, and completion dates.
3. Preview an extra recurring payment and a one-time payment; inspect the changed schedule before selecting a plan.
4. Record one real repayment, link it once, and recalculate the remaining scenario from updated confirmed inputs.

## Result

The selected plan is visible beside actual progress. Can a user inspect why the schedules differ? Yes. Choosing a scenario creates no payment, income, or automatic lender instruction.

## Recovery and alternatives

A repayment budget below minimums shows an infeasible result. Missing interest terms prevent an exact schedule. A failed actual save leaves debt progress unchanged. A rate change makes retained scenarios visibly stale.

## Decisions

User-entered effective accrual/rate/fee/early-payment terms drive the scenario. Explicit priority and stable IDs resolve equal rank. Retained comparisons keep input snapshots and show staleness after changed repayments. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
