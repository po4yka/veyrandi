# F-092 — Bank feed review and settlement

Status: Planned.

## Purpose

Explain authorization and settlement changes. Combine bank evidence and captured records without double counting.

## Scope

- Distinguish pending, settled, corrected, and removed source items when the feed supplies those states.
- Separate source identifiers and values from user labels and corrections.
- Review amount, date, merchant, currency, and status changes in received data.
- Match feed items to manual, receipt, automation, and recurring records.
- Review transfers, card repayments, and cash withdrawals across the user's accounts.

## Acceptance

- A linked pending item that settles becomes one payment with its updated amount and traceable history.
- Refresh preserves accepted user labels and does not silently replace a conflicting correction.
- Missing source identity or uncertain matching creates a review choice; a delayed feed is not presented as complete coverage.

The [connector family](../../connectors/README.md) defines extensible bundled
adapters, authorization, source contracts, sync, and contributor acceptance.

## Dependencies and decisions

Depends on connections (F-090–F-091), transfers (F-002), and reconciliation (F-022). Pending evidence does not affect actual balances until accepted as an actual. User corrections remain authoritative; source changes become review candidates under [domain rules](../../domain-model.md) and [source contracts](../../connectors/source-contracts.md). Use proved linkage for automatic settlement matching and review uncertain similarities. Ledger edits cannot modify the bank transaction. Provider state support must be disclosed.
