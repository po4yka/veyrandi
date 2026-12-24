# F-243 — Connected account selection and binding

Status: Rules only.

## Purpose

Map selected source accounts to the correct local accounts without importing unrelated data.

## Scope

- Discover authorized source accounts and explicitly select destination book/account and import start date.
- Scope identity by connector, connection, source account, and dataset; names alone cannot select a destination.
- Preview balances, currencies, available history, overlap, and gaps before accepting the mapping.
- Review rename, closure, reconnect, subaccount changes, and permission loss without guessed replacement.

## Acceptance

- Selecting one account cannot import another account or another book.
- Reconnecting preserves reviewed account identity and shows uncertain overlap instead of creating silent duplicates.

## Dependencies and decisions

Uses F-005–F-007, F-090–F-092, F-242, F-247. Read [connector architecture](../../connectors/architecture.md) and [source contracts](../../connectors/source-contracts.md). Select source-specific eligibility and tests before implementation.
