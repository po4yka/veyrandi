# Design

## Context
Only Core and UI exist. Source research identifies twelve routes. Financial queries require reference, midpoint, reporting and commercial bid/ask semantics. Network and credential types cannot enter Core or UI.

## Goals and non-goals
Implement a usable integration boundary for all researched sources, with exact values and public async reads. No financial screen, provider subscription, cloud sync, persistent ledger, tax filing or external execution is included.

## Decisions
Core owns immutable source-table rows, metadata and exact coherent conversion. Application owns protocols, bounded queries, cache/freshness reads and conversion results. Integrations owns URLSession transport, exact JSON token decoding, XML/CSV decoding, provider request paths and Keychain credentials. Native Foundation and Security are sufficient.

Use canonical quote rows (source currency to destination currency), exact rate and nominal evidence, source reference date with effective/observation/reporting meaning, optional trustworthy publication instant, raw source dates and contributors. Unknown Treasury labels remain visible and support explicit mappings. TBC retains buy and sell values separately. Fiat codes use Core validation.

A provider adapter supports one reviewed primary transport per source. Alternative representations such as ECB CSV/SDMX and NBG SOAP do not require duplicate adapters. Historical range calls use a bounded sequence of daily reads where a bulk route is absent; source dates are preserved and duplicate weekend observations are deduplicated. Paid capabilities remain subject to the user's provider plan; provider refusals return typed errors.

URLSession uses an ephemeral configuration, no cookies or URL cache, rejects redirects, and streams bounded bytes. Credentials are user-owned and loaded only for the request. A concrete Keychain store supports local device access; credentials never enter the public cache. No embedded publisher token or arbitrary custom host is accepted.

The default cache is memory-only and replaceable through a public protocol. Durable cache implementation and UI wiring are separate scopes. Reads expose network/cache origin, source warnings, missing requested codes and age. No source fallback occurs implicitly. Rights metadata does not claim a commercial license; composition explicitly enables source use after review.

## Risks
Public schemas can change; current official docs and read-only probes supplement synthetic contract tests. Paid endpoints require future user credentials for live acceptance. Regional access, rights, quota enforcement and exact background scheduling are not established by unit tests. Historical revisions and Treasury identifiers require retained provenance.

## Validation
Use public Core, Application and adapter tests with fixed synthetic HTTP responses. Observe runtime red/green per slice after compiling interfaces. Run repository check, semantic analysis, unsigned build and all four Simulator layers. Run independent review on an isolated intended patch; preserve unrelated user changes. Record live public smoke evidence separately from deterministic tests.
