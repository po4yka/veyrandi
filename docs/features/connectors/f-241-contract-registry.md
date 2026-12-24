# F-241 — Compiled connector contract and registry

Status: Rules only.

## Purpose

Add source-specific behavior through a reviewed repository adapter and a stable host contract.

## Scope

- Define manifests, typed account/page operations, factories, errors, and explicit registration of bundled Swift adapters.
- Keep provider decoding and request descriptions separate from credential, sync, import, and financial rule owners.
- Reject duplicate IDs, incomplete authority declarations, invalid origins, and unavailable registry entries.
- Plugins share the app process; interfaces do not claim a security sandbox or permit downloaded executable modules.

## Acceptance

- A second independent adapter registers without adding provider branches to ledger calculations or generic sync.
- Adding a connector requires reviewed source and an app build; configuration cannot add executable behavior.

## Dependencies and decisions

Uses F-240, F-250–F-252. Read [connector architecture](../../connectors/architecture.md) and [source contracts](../../connectors/source-contracts.md). Select source-specific eligibility and tests before implementation.
