# F-251 — Connector contributor kit and conformance tests

Status: Planned.

## Purpose

Let a contributor add a financial system through a documented, testable extension path.

## Scope

- Document the current host contract, manifest fields, adapter placement, registry wiring, ownership and source-contract checklist.
- Provide synthetic fixture guidance and shared public conformance tests for precision, identity, capabilities, pages and failures.
- Require source-specific cases for corrections, limits, access expiry, cancellation, fees, incomplete responses and revoked scopes.
- Identify maintainer, data/API rights, fees, dependency/license review and real-service evidence separately.

## Acceptance

- A second independent adapter passes the shared suite without core ledger or generic sync changes.
- Canned success or a local fixture cannot claim real provider acceptance; no credentials or personal data enter Git.

## Dependencies and decisions

Uses F-241, F-244–F-247, F-250, F-252. Read [connector architecture](../../connectors/architecture.md) and [source contracts](../../connectors/source-contracts.md). Select source-specific eligibility and tests before implementation.
