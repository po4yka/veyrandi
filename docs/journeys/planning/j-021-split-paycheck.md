# J-021 — Reconcile a split paycheck

Status: Planned. This is a future user journey, not verified runtime behavior.

## Goal and linked features

Compare expected income with partial actual receipts and their destination accounts.

[F-001](../../features/records/f-001-manual-transactions.md), [F-004](../../features/records/f-004-dates-and-planned-records.md), [F-006](../../features/records/f-006-opening-balances-and-reconciliation.md), [F-033](../../features/planning/f-033-income-paycheck-plans.md), [F-034](../../features/planning/f-034-forecast-daily-allowance.md), [F-047](../../features/planning/f-047-reports-filters-drilldown.md), [F-100](../../features/planning-additions/f-100-cash-backed-funding.md).

## Preconditions

Two accounts use one currency. An expected paycheck of 400 has no confirmed receipt and does not fund the cash-backed plan.

## Main path

1. Plan a split of 250 to one account and 150 to the other, with a stated expected date.
2. Record and link the first actual receipt of 250. Show 150 still expected.
3. Reconcile that receipt against its account history; inspect the separate expected and received totals.
4. When the second receipt arrives, link its 150 once and review the actual funding pool.

## Result

Actual income totals 400 after both receipts. Expected income creates no additional cash. Can the user identify which account received each amount? Yes.

## Recovery and alternatives

A late or smaller receipt remains a visible difference. Invalid splits request correction. A duplicate candidate stays in review and cannot silently double the paycheck.

## Decisions

Receipt coverage supports partial/delayed pay. Destination changes and correction are reviewed versioned commands. Unpaid remainder remains until received, revised or explicitly closed with explanation; expected pay cannot fund actual cash. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
