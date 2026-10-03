# J-153 — Bind selected source accounts to a book

Status: Planned.

## Goal and linked features

Imported evidence cannot choose an unselected destination. Features: F-005, F-007, F-090, F-243.

## Preconditions

Read access and local account/import prerequisites exist.

## Main path

1. Select accessible source accounts and destination book/accounts.
2. Review currencies, balance basis and history start date.
3. Inspect account identity, gaps and existing source overlap.
4. Confirm only the selected mapping.

## Result

Imported evidence cannot choose an unselected destination.

## Recovery and alternatives

Renamed/deleted or inaccessible source accounts require review; cancelled mapping saves no imported record.

## Decisions

Choose the exact adapter, supported fields, account/range scope, and source-specific acceptance evidence. See [implementation tasks](../../connectors/implementation-plan.md).
