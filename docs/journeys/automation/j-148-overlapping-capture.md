# J-148 — Reconcile overlapping Wallet and notification captures

Status: Planned.

## Goal and linked features

Reconcile overlapping Wallet and notification captures. Features: F-019, F-020, F-022, F-223, F-224, F-228.

## Preconditions

Synthetic Wallet, notification, and manual candidates may describe the same charge or distinct equal-value purchases.

## Main path

1. Inspect source routes, available fields, original timestamps, and any reliable event/operation identity.
2. Compare candidates with existing manual, imported, recurring, or bank-feed records.
3. Link a proved match, review an uncertain match, or retain truly distinct purchases.
4. Inspect both route health and guidance to disable unwanted overlaps in Shortcuts.

## Result

Reconciliation preserves one intended record without assuming identical amount means identical purchase.

## Recovery and alternatives

Missed trigger uses manual/import recovery. Unknown route delivery remains unknown. Retries and cross-device copies need reliable identity or user review, not timestamp-only suppression.

## Decisions

Use source-scoped identity, retained match/separate decisions and the same command replay boundary under [source contracts](../../connectors/source-contracts.md). Similar amounts require review, not guessed merging. Source match evidence and route coverage need synthetic/provider checks.
