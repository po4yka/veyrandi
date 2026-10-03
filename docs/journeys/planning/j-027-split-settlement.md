# J-027 — Split and settle a shared bill

Status: Planned. This is a future user journey, not verified runtime behavior.

## Goal and linked features

Allocate a paid bill among participants and track partial settlement independently from purchase spending.

[F-001](../../features/records/f-001-manual-transactions.md), [F-006](../../features/records/f-006-opening-balances-and-reconciliation.md), [F-044](../../features/planning/f-044-debts-repayments.md), [F-047](../../features/planning/f-047-reports-filters-drilldown.md), [F-057](../../features/planning/f-057-split-bills-settlement.md), [F-070](../../features/experience/f-070-shared-books.md).

## Preconditions

Two participants share a bill of 100 equally in one currency. One participant pays the merchant; permissions allow the other to view the shared bill.

## Main path

1. Record the merchant payment of 100 and assign a share of 50 to each participant.
2. Show the payer's receivable of 50 beside the original expense record.
3. Record a partial settlement of 20 and inspect the remaining receivable of 30.
4. Record the final 30, then reconcile cash records and mark the shared obligation settled.

## Result

The merchant payment remains one expense of 100. Settlements total 50 and close the receivable. Does repayment create another merchant expense? No. Each participant can inspect the selected share rule.

## Recovery and alternatives

Inconsistent shares or an excess repayment request correction. Conversion or save failure preserves open amounts. Revoked access hides shared data without deleting the payer's cash history.

## Decisions

Cash paid, personal share, receivable and reimbursement are distinct. Exact residual-unit allocation balances shares. Settlements reduce receivables rather than new income; disputes, forgiveness and reversal are reviewed. A participant name grants no shared-space access. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
