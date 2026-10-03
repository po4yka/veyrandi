# F-091 — Connection lifecycle and history

Status: Planned.

## Purpose

Keep history usable when access expires. Distinguish stopping updates from deleting ledger records.

## Scope

- Show last successful refresh, available automatic updates, manual refresh, and connection errors.
- Request renewed authorization when access expires or verification is required.
- Pause updates or unlink selected accounts and revoke connection access.
- Retain accepted history after unlinking unless the user separately confirms deletion.
- Reconnect to an existing ledger account or combine account histories with a reviewed cutover date and reversible overlap choices.

## Acceptance

- Failed refresh keeps accepted history and shows its last successful update time.
- Unlinking stops future access while the selected history remains available.
- A reconnect preview shows gaps and duplicate candidates before history is combined; cancelling preserves both histories.

The [connector family](../../connectors/README.md) defines extensible bundled
adapters, authorization, source contracts, sync, and contributor acceptance.

## Dependencies and decisions

Depends on connection setup (F-090), reconciliation (F-022), and scoped deletion (F-075). Foreground refresh is reliable entry; background timing is best effort. Preserve source-scoped identity and user edits during reviewed replacement under [source contracts](../../connectors/source-contracts.md). Source history depth and revocation confirmation require provider evidence. Do not promise continuous updates or a fixed history depth. History combination is separate from schema changes.
