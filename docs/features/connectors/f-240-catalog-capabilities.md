# F-240 — Connector catalog and capability discovery

Status: Planned.

## Purpose

Find eligible bundled financial sources and understand their actual coverage.

## Scope

- Discover banks, digital banks, brokerages, exchanges, and other account services through explicit connector manifests.
- Filter by region, account/instrument type, authentication route, supported dataset, availability, and fees.
- Disclose direct/intermediary recipients, approval or backend requirements, history limits, and unsupported operations before connection.

## Acceptance

- An unavailable adapter has an explained state and file/manual alternatives, not an active Connect promise.
- Unknown capabilities remain unknown; accounts, balances, history, and holdings are independently declared.

## Dependencies and decisions

The [product decisions](../../product-decisions.md) target EU/US/RF/Georgia and the languages of F-083. Show actual provider eligibility independently from language. An operator-backend requirement makes the source unavailable; keep it in the catalog with alternatives.

Uses F-089–F-090, F-241, F-252. Read [connector architecture](../../connectors/architecture.md) and [source contracts](../../connectors/source-contracts.md). Select source-specific eligibility and tests before implementation.
