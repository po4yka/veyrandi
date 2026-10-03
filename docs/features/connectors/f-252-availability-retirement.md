# F-252 — Connector availability and controlled retirement

Status: Planned.

## Purpose

Offer only reviewed working source routes and stop broken ones while preserving financial history.

## Scope

- Publish connector capability/eligibility with the app build and identify maintained, unavailable or disabled status.
- Allow local bundled disable policy to stop affected new access without deleting accepted records.
- Review provider API/data-terms changes and current contract revisions; do not download executable replacements.
- Explain the supported recovery path and distinguish an app update from adding a remote manifest.

## Acceptance

- A disabled connector cannot initiate or accept ingestion and shows an explained recovery state.
- Updating an adapter retains source provenance and requires capability/consent review; no pre-release schema compatibility layer is added.

## Dependencies and decisions

Uses F-089–F-091, F-240–F-241, F-248–F-251. Read [connector architecture](../../connectors/architecture.md) and [source contracts](../../connectors/source-contracts.md). Select source-specific eligibility and tests before implementation.
