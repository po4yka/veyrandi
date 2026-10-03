# J-002 — Correct and duplicate a record

Status: Planned.

## Goal and linked features

Find a payment, correct its amount, and reuse its details for a separate purchase. Uses F-013, F-003, F-012, and F-001.

## Preconditions

A synthetic cash account started at 100.00 and contains one 12.00 expense. The user can edit the record and add another payment in the active space.

## Main path

1. Search by merchant, category, or date and open the 12.00 record.
2. Change the amount to 10.00. Review the affected account and save.
3. Confirm that the account balance is now 90.00.
4. Choose Duplicate. Change the new draft date and amount to 5.00 while checking its account and category.
5. Cancel the draft once and verify that the balance is unchanged. Repeat the duplication and explicitly save the 5.00 purchase.

## Result

The original record is 10.00 and the new record is 5.00. The account balance is 85.00. Duplication alone created no confirmed payment.

## Recovery and alternatives

A stale shared edit shows the competing values before replacement. A failed save keeps the draft and reports the outcome. Batch changes require a count and field preview before confirmation.

## Decisions

Trash is recoverable for 30 days. Expected revisions stop stale replacement. Technical retry identity remains even with detailed audit disabled. Duplicate remains a new draft until accepted. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
