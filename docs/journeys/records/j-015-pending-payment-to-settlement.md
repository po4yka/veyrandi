# J-015 — Pending payment to settlement

Status: Planned.

## Goal and linked features

Reconcile a manual capture with changing bank evidence and preserve user corrections. Uses F-092, F-022, F-001, F-011, F-091, and F-007.

## Preconditions

A synthetic account has one manually captured 20.00 expense. A connected feed supplies a pending authorization for that purchase, then a settled 22.00 amount with a changed date. This example assumes the provider supplies a usable identity link.

## Main path

1. Refresh and inspect the pending source item and its available identifiers.
2. Compare it with the manual record. Accept the match instead of creating another confirmed payment.
3. Assign a category and personal note to the linked record.
4. Refresh after settlement. Inspect the proposed 22.00 amount, changed date, and retained source history.
5. Accept the reviewed change and check the account effect, category total, and note.

## Result

One settled payment has a 22.00 account effect and keeps the accepted user note and category. The former pending value is traceable. The total does not contain both 20.00 and 22.00 charges.

## Recovery and alternatives

Without reliable source identity, the changed item remains a matching candidate. A failed refresh keeps the previous state and marks it stale. Conflicting user corrections require explicit review.

## Decisions

Pending source evidence is excluded from confirmed balances and actual funding; it may appear separately in forecast. Source updates cannot overwrite accepted user values. Removal/reversal is proposed for review, not silently deleted. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
