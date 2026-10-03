# Proposal

## Why

The app needs data from banks, digital banks, brokerages, exchanges, and other
financial systems. A small stable host contract must let contributors add a
reviewed source adapter without changing ledger rules for each provider.

## What Changes

- Plan repository-defined, compiled-in Swift connector plugins with explicit
  manifests, a registry, capability discovery, and a contributor contract.
- Define read-only authorization, selected-account mapping, source normalization,
  recoverable incremental sync, reconciliation, health, and revocation.
- Add feature descriptions and complete contributor/user journeys to the catalog.
- Provide two future behavior specifications and ordered TDD implementation tasks.
  These describe intended behavior; no connector or finance service exists yet.

## Capabilities

### New Capabilities

- `financial-connectors`: Compiled connector registration, eligibility, bounded
  authorization, account selection, lifecycle, transport, and contributor checks.
- `source-ingestion`: Precise normalized source data, resumable sync, correction
  review, duplicate control, and truthful coverage for financial feeds.

### Modified Capabilities

None. Existing workflow and testing requirements remain unchanged. Planned
F-090–F-092 retain connection experience and settlement; these specs define the
shared adapter and ingestion contracts that those features will use.

## Impact

This request produces planning documents and a repository commit only. Future
implementation will add a connector host and adapters at module boundaries;
this change adds no Swift target, dependency, network client, entitlement,
backend, API credential, account access, payment, or trade. The initial design
uses app-bundled code and read-only data. Provider approval, licensing, costs,
and a backend requirement are adapter-specific gates, not implied integrations.
