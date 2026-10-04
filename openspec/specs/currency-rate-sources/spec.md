# Currency Rate Sources Specification

## Purpose
Provide direct-device currency rate acquisition with exact values, retained source evidence and explicit selection for future financial UI.

## Requirements

### Requirement: Complete source registry and supported reads
The system SHALL expose every source in the research report with its rate kind, authentication, attribution, rights status and supported query modes. It SHALL implement direct HTTPS reads for ECB, CBR, NBG, Frankfurter, ExchangeRate-API open and keyed, Open Exchange Rates, currencyapi, exchangerate.host, Federal Reserve H.10, US Treasury and TBC. Unsupported modes SHALL fail before a request. Public network queries MUST contain no private financial amounts.

#### Scenario: All sources available to composition
- **WHEN** application composition reads the source registry
- **THEN** all twelve source routes have a concrete adapter and declared capabilities.

#### Scenario: Unsupported history
- **WHEN** historical data is requested from an open latest-only route or TBC commercial route
- **THEN** the read fails explicitly without network traffic.

### Requirement: Exact normalization and retained evidence
The system SHALL parse numeric tokens without binary floating-point loss, normalize nominal units, preserve original source dates and their effective, observation or reporting meaning, and retain blended contributors and bid/ask distinctions. It SHALL derive direct, inverse and pivot conversions with exact rational arithmetic from a coherent source and date. Invalid or conflicting observations and duplicate JSON keys SHALL fail explicitly. Exact repeated observations MAY be coalesced while retaining evidence. Unknown Treasury currency identifiers SHALL remain unmapped evidence rather than guessed ISO codes.

#### Scenario: RUB nominal normalization
- **WHEN** NBG reports 3.12 GEL for 100 RUB and 2.60 GEL for one USD
- **THEN** USD/RUB is exactly 250/3 and the result retains both legs and nominal units.

#### Scenario: Weekend and future effective date
- **WHEN** a dated source returns a prior working-day rate or a next-day table
- **THEN** its date remains unchanged and conversion excludes rates after the requested financial cutoff.

### Requirement: Secure bounded transport and credentials
The system SHALL use verified HTTPS, fixed reviewed source hosts, bounded streamed response sizes, timeouts, range and pagination limits, and cancellation. Redirects MUST NOT forward credentials to another host. Provider failures SHALL map to typed errors without retaining response bodies or secrets. User credentials SHALL be obtained through an injected protected store. Publisher-wide embedded keys SHALL NOT be supported.

#### Scenario: Credential and quota errors
- **WHEN** a keyed source has no user credential or returns an authentication or quota error
- **THEN** the caller receives a typed safe error and the key never appears in a result, cache or diagnostic.

#### Scenario: Oversized response or cancellation
- **WHEN** a response exceeds the configured byte limit or the task is cancelled
- **THEN** work stops without publishing a partial successful table.

### Requirement: UI-ready rate queries and cache
The application SHALL expose source selection, latest/date/range reads, exact conversion, coverage and fresh/stale/unavailable states through a Sendable interface. It SHALL cache public normalized observations locally through an injected cache, retain dates on offline fallback, and keep official sources separate from blended estimates. It MUST NOT mutate ledger events or silently substitute another source or today's quote for historical data. A decimal Core basis SHALL require explicit quantization while retaining the exact derivation.

#### Scenario: Offline cached estimate
- **WHEN** a permitted read fails and an eligible cached table exists
- **THEN** the result identifies cache origin, rate date, source, missing currencies and staleness.

#### Scenario: Explicit source and accepted basis
- **WHEN** an official source is selected and its rate is missing
- **THEN** another source is not substituted and an accepted transaction basis is not rewritten.
