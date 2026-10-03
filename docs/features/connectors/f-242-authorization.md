# F-242 — Connector authorization and scoped credentials

Status: Planned.

## Purpose

Connect through a supported authorization route with explicit rights and secret handling.

## Scope

- Support source-declared native OAuth with browser/code/PKCE requirements, restricted personal API keys, or approved intermediary routes.
- Keep credentials in Keychain behind connection-scoped handles; serialize credential rotation and source-required key ordering. Declare dedicated-key/multi-device restrictions; validate current grants.
- Inspect key permissions where supported; otherwise disclose unverifiable scope and restricted-key setup.
- Exclude banking passwords, seed phrases, unrestricted trade/withdrawal authority, cookies, and embedded server secrets.

## Acceptance

- Cancellation, mismatched callbacks, denied access, or missing required permissions leave no active connection.
- An adapter needing a protected server secret stays unavailable without its separately approved service.

## Dependencies and decisions

Uses F-076, F-090–F-091, F-241, F-249–F-250. Read [connector architecture](../../connectors/architecture.md) and [source contracts](../../connectors/source-contracts.md). Select source-specific eligibility and tests before implementation.
