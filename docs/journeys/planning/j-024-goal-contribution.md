# J-024 — Contribute to and withdraw from a goal

Status: Planned. This is a future user journey, not verified runtime behavior.

## Goal and linked features

Move money for a savings goal and keep goal progress, cash, and net worth consistent.

[F-002](../../features/records/f-002-transfers-and-fees.md), [F-005](../../features/records/f-005-accounts.md), [F-032](../../features/planning/f-032-budget-inclusion-rules.md), [F-036](../../features/planning/f-036-recurring-variable-bills.md), [F-040](../../features/planning/f-040-savings-goals.md), [F-043](../../features/planning/f-043-net-worth-assets-liabilities.md).

## Preconditions

A goal targets 200. Its linked savings account starts at zero; another account holds 300. Both accounts are included in net worth.

## Main path

1. Create the goal, choose contribution treatment, and inspect its starting progress.
2. Transfer 50 to savings and link the contribution to the goal. Check progress of 50 out of 200.
3. Withdraw 20 back to the original account and link the withdrawal to the goal.
4. Inspect account totals, contribution history, and the updated progress of 30 out of 200.

## Result

Combined cash remains 300 and net worth does not gain another asset for the goal. Can each progress change be traced to one transfer? Yes. Transfers add no expense.

## Recovery and alternatives

A failed transfer keeps both accounts and the goal unchanged. Missing conversion shows unavailable progress. A reversed contribution must reverse its linked effect rather than add a second correction amount.

## Decisions

Use a shared FundingTarget across goals/plans with pooled or explicit account-unit backing. Recurring posting requires explicit deterministic approval. Transfer plus funding/history effects commit atomically; later shared rights cannot duplicate funds. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
