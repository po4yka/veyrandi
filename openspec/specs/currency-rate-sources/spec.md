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

### Requirement: Variant-aware source capabilities
The system SHALL report supported query modes and rate kinds for a source together with its variant. The TBC standard variant SHALL be latest-only with bank buy and sell kinds. The TBC official variant SHALL support date and range reads with the official kind. A Frankfurter provider variant SHALL report the official kind and the standard variant the blended kind.

#### Scenario: TBC variants differ
- **WHEN** the capabilities of TBC are read for the standard and the official variant
- **THEN** the standard variant reports no history and the kinds bank buy and bank sell
- **AND** the official variant reports history and only the official kind.

#### Scenario: Frankfurter provider variant
- **WHEN** the capabilities of Frankfurter are read for the standard variant and for a named provider variant
- **THEN** the standard variant reports the blended kind and the provider variant reports the official kind.

### Requirement: Canonical rate query identity
The system SHALL identify a rate request by source, period and variant only. The currency set SHALL NOT change the request identity, because providers do not receive it. Provider variant names SHALL be canonicalized to upper case. The currency set SHALL only decide which currencies count as covered, stale or missing in a result.

#### Scenario: Offline fallback across currency subsets
- **WHEN** a table was cached for a query with currencies USD and GEL and a later refresh of the same source, period and variant with currencies USD, GEL and EUR fails
- **THEN** the cached table is used, EUR is reported missing and the cache holds one entry.

#### Scenario: Variant name case
- **WHEN** two Frankfurter queries name the provider variant "ecb" and "ECB"
- **THEN** both queries have the same request identity and share one cache entry.

### Requirement: Bounded deterministic rate cache
The memory cache SHALL evict the least recently used entry when it is full. Entries with equal use time SHALL be ordered by insertion, so the victim never depends on hash order. A saved table with an older retrieval time than the entry SHALL be ignored without evicting anything. A table with no observations SHALL NOT replace a table that has observations. A table from another source SHALL be rejected. A capacity outside 1 through 1000 SHALL be rejected.

#### Scenario: Eviction order
- **WHEN** a cache of capacity two holds queries A and B with the same retrieval time, A is loaded, and C is saved
- **THEN** B is evicted and A and C remain.

#### Scenario: Empty table does not replace evidence
- **WHEN** a non-empty table is cached and a newer empty table is saved for the same request
- **THEN** a later load returns the non-empty table.

#### Scenario: Older table and wrong source
- **WHEN** a table older than the cached entry is saved, or a table of another source is saved
- **THEN** the older table is ignored without eviction and the other-source table is rejected as an invalid response.

### Requirement: Bounded read periods
A read SHALL reject a date, or a range that starts, after the caller's financial date with an invalid request error before any provider request. A range that ends after the caller's financial date SHALL be clamped to that date before the request is made and cached under the clamped period.

#### Scenario: Future date
- **WHEN** a date read asks for a day after the financial date
- **THEN** the read fails with an invalid request error and the provider is not called.

#### Scenario: Range reaching into the future
- **WHEN** a range read ends three days after the financial date
- **THEN** the provider receives a range that ends on the financial date.

### Requirement: Coalesced identical reads
The service SHALL coalesce concurrent reads with the same request identity into one provider fetch. Each caller SHALL apply its own financial date, currency set and policy to the shared table. The shared fetch SHALL be cancelled only when every waiting caller is cancelled.

#### Scenario: Concurrent identical reads
- **WHEN** two reads with the same source, period and variant run at the same time
- **THEN** the provider is called once and both reads return the table.

#### Scenario: One caller cancels
- **WHEN** one of two coalesced callers is cancelled
- **THEN** the other caller still receives the table.

### Requirement: Read isolation from cache failures
A successful provider fetch SHALL be returned even when the cache cannot save it. A provider error that is not a typed rate error SHALL map to an invalid response error. A failing cache load SHALL NOT replace the original refresh error. Cancellation during the cache load SHALL NOT return a cached success.

#### Scenario: Save failure
- **WHEN** the provider returns a table and the cache save throws
- **THEN** the read returns the network table with no refresh error.

#### Scenario: Unknown error and failing cache
- **WHEN** the provider throws an untyped error and the cache load throws
- **THEN** the read throws an invalid response error.

#### Scenario: Cancelled during fallback
- **WHEN** the task is cancelled while the cache load is running after a failed refresh
- **THEN** the read throws a cancellation error and returns no cached result.

### Requirement: UTC-stamped latest rates
For a latest read of a source whose reference date is the UTC day of an instant or of the retrieval time, the cutoff SHALL be the later of the financial date and the UTC day of the retrieval time, at most one day after the financial date. Sources that publish their own dates SHALL keep the financial date as the cutoff.

#### Scenario: Caller west of UTC
- **WHEN** a latest read of a UTC-stamped source is retrieved at 02:00 UTC on 5 October and the financial date is 4 October
- **THEN** rows dated 5 October are eligible and the read is not unavailable.

#### Scenario: Next-day dated table
- **WHEN** a dated source returns a table dated one day after the financial date
- **THEN** those rows stay excluded from the read.

### Requirement: Per-currency coverage and freshness
Staleness SHALL be computed per requested currency from its newest eligible row. A blended rate SHALL be as fresh as its oldest non-excluded contributor. A read SHALL be unavailable when no requested currency is covered, partial when some are covered and complete otherwise. Conversion freshness SHALL use the oldest freshness date among its legs. The stale list SHALL describe currencies, not pairs.

#### Scenario: Blended rate with an old contributor
- **WHEN** a blended row is dated today and its only non-excluded contributor is ten days old
- **THEN** the currency is stale when the limit is four days.

#### Scenario: Disjoint coverage
- **WHEN** the table has rows but none for the requested currencies
- **THEN** availability is unavailable and all requested currencies are missing.

#### Scenario: Stale pair with fresh currencies
- **WHEN** each currency has a recent row but the only date with both legs is older than the limit
- **THEN** no currency is stale and the conversion fails as stale.

### Requirement: Cutoff-filtered read table
The table exposed by a read SHALL contain only observations dated on or before the cutoff. A conversion from a read SHALL resolve at the cutoff, reject a result older than the age limit unless stale use is allowed, and accept a result exactly at the limit.

#### Scenario: Future rows removed
- **WHEN** a provider table holds rows after the cutoff
- **THEN** the read table holds only rows up to the cutoff.

#### Scenario: Age boundary
- **WHEN** a conversion is exactly the age limit old and another is one day older
- **THEN** the first succeeds and the second fails as stale unless stale use is allowed.

#### Scenario: Range read converts at its end
- **WHEN** a range read holds an earlier day with a different rate
- **THEN** the conversion uses the newest eligible day at or before the range end.

### Requirement: Deterministic side-correct conversion
Generic conversion SHALL reject bank buy and bank sell kinds with an invalid request error. Bank conversion SHALL sell the source at the buy rate and buy the destination at the sell rate. A direct observation SHALL take precedence over a triangulated path; several direct observations with different multipliers SHALL conflict. Among equal paths the result SHALL follow a total order, so it never depends on observation order.

#### Scenario: Generic bank kind
- **WHEN** a generic conversion is requested with the bank buy kind
- **THEN** it fails with an invalid request error in both directions.

#### Scenario: Direct beats triangle
- **WHEN** a table has a direct USD to EUR row and rows that triangulate USD to EUR through GEL with a slightly different multiplier
- **THEN** the direct row is used and no conflict is raised.

#### Scenario: Equal alternatives
- **WHEN** two providers publish equal rates for the same pair and date, in either row order
- **THEN** the same provider is chosen.

### Requirement: Accepted basis provenance and precision
An accepted basis SHALL record the source identifier, the rate kind and the provider of every leg in its provenance, with the observation time when a leg has one. A preferred-source policy SHALL match the source identifier of that provenance. A rate that quantizes to zero or below SHALL fail as a precision loss. The caller MAY supply the basis identifier.

#### Scenario: Bank cross provenance
- **WHEN** a basis is accepted from a bank buy and bank sell cross
- **THEN** its provenance differs from the one of an official rate for the same pair and date.

#### Scenario: Preferred source
- **WHEN** the policy prefers the source "nbg" and the basis comes from NBG
- **THEN** the basis is selected.

#### Scenario: Rate too small for the scale
- **WHEN** a multiplier of 1/3000 is quantized at scale 2
- **THEN** the basis fails as a precision loss.

#### Scenario: Stable identifier
- **WHEN** the same conversion is accepted twice with the same identifier
- **THEN** the two bases are equal.
