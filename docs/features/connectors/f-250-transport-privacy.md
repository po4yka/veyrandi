# F-250 — Connector transport and privacy controls

Status: Planned.

## Purpose

Limit financial data and credentials to declared sources, destinations and retention.

## Scope

- Enforce reviewed TLS request/auth origins, redirects, scoped credentials, bounded responses and error redaction.
- Record data source, purpose, storage, retention, recipients, intermediaries and user controls for every adapter.
- Exclude secrets and real financial payloads from logs, analytics, fixtures, exports and contributor examples.
- Keep AI/cloud/Shortcuts sharing separate from account access; compiled plugins require trusted source review.

## Acceptance

- A request or redirect outside the reviewed origin policy cannot receive provider credentials.
- Changing recipients or requested data requires a reviewed disclosure/consent change, not an invisible adapter update.

## Dependencies and decisions

Uses F-075–F-078, F-242, F-249, F-251. Read [connector architecture](../../connectors/architecture.md) and [source contracts](../../connectors/source-contracts.md). Select source-specific eligibility and tests before implementation.
