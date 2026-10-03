# J-026 — Estimate and record deposit interest

Status: Planned. This is a future user journey, not verified runtime behavior.

## Goal and linked features

Review an interest estimate and later record the actual receipt as a separate event.

[F-001](../../features/records/f-001-manual-transactions.md), [F-005](../../features/records/f-005-accounts.md), [F-007](../../features/records/f-007-currencies-and-rates.md), [F-046](../../features/planning/f-046-deposit-interest.md), [F-047](../../features/planning/f-047-reports-filters-drilldown.md).

## Preconditions

A deposit record has principal 100, a stated rate, dates, and an agreed interest method. Its forecast has no linked receipt.

## Main path

1. Enter the term and rate basis, then inspect the estimated interest and assumptions.
2. Change the rate or term and confirm that only the estimate changes.
3. When a real receipt of two units arrives, record income of two and link it to the deposit context.
4. Open the income report and compare its actual receipt with the retained dated estimate.

## Result

Confirmed income is two regardless of the earlier estimate. Can the user inspect both values and their dates? Yes. Principal remains distinct from interest, and an estimate alone adds no account cash.

## Recovery and alternatives

An invalid rate, missing basis, or unavailable conversion prevents calculation. A failed receipt save preserves its draft and leaves actual income unchanged.

## Decisions

Support simple/compound methods, effective rates, selected day count, capitalization, user withholding and early-close terms. Estimates are separate from actual received interest. Match accepted receipts once; no jurisdiction-specific tax result or bank payout is assumed. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
