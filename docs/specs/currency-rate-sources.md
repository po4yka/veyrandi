---
paths:
  - Sources/VeyrandiCore/Domain/Exchange
  - Sources/VeyrandiApplication/Exchange
  - Sources/VeyrandiIntegrations/Exchange
  - Sources/VeyrandiUI/CurrencyRates
  - App/NativeRateFeedComposition.swift
  - Mac/MacCurrencyRates.swift
  - Sources/VeyrandiApplication/Preferences/NativeCurrencySession.swift
---
# Currency Rate Sources Specification

## Purpose
Provide direct-device currency rate acquisition with exact values, retained source evidence and explicit selection for future financial UI.

## Requirements

### Requirement: Complete source registry and supported reads
The system SHALL expose every source in the research report with its rate kind, authentication, attribution, rights status and supported query modes. It SHALL implement direct HTTPS reads for ECB, CBR, NBG, Frankfurter, ExchangeRate-API open and keyed, Open Exchange Rates, currencyapi, exchangerate.host, US Treasury and TBC. Unsupported modes SHALL fail before a request. Public network queries MUST contain no private financial amounts.

#### Scenario: All sources available to composition
- **WHEN** application composition reads the source registry
- **THEN** all eleven source routes have a concrete adapter and declared capabilities.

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
- **WHEN** a dated source returns, for its latest read and for its dated read, only rows dated one day after the financial date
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

### Requirement: Next-day publication keeps the rate in force
A latest read of a source that publishes the next day's rate before it takes effect (NBG, CBR) SHALL return, besides the future-dated table, the table in force on the day before that table's date. The extra request SHALL count against the request budget. When the latest table is dated on or before the retrieval UTC day, no extra request SHALL be sent.

#### Scenario: Latest NBG table dated tomorrow
- **WHEN** an NBG latest read returns a table dated one day after the retrieval UTC day
- **THEN** a second dated request asks for the day before that date
- **AND** the result holds both dates, and conversion at today's cutoff uses the earlier one.

#### Scenario: Latest table already in force
- **WHEN** an NBG latest read returns a table dated on the retrieval UTC day
- **THEN** only one request is sent.

### Requirement: Date-aware and verified Treasury evidence
The Treasury adapter SHALL map the label "Turkey-Lira" to TRY only for record dates on or after 2015-01-01. For earlier record dates the label SHALL stay unmapped evidence. A mapping supplied by the caller SHALL apply to every date. A row with an unmapped label and a missing, non-numeric or non-positive rate SHALL be kept as unmapped evidence with no value and SHALL NOT fail the snapshot. A mapped row with an invalid rate SHALL fail the read. Pages SHALL be requested with a deterministic sort of record date, then currency description. The collected row count SHALL equal the API total count, and a mismatch or a missing total SHALL fail with an invalid response. Unmapped evidence SHALL be limited to the requested period with the same rule as observations.

#### Scenario: Pre-redenomination lira
- **WHEN** a Treasury read for 2003-12-31 returns "Turkey-Lira" with rate 1420000.0
- **THEN** the table has no TRY observation and the label is listed as unmapped with its value and date.

#### Scenario: Current lira
- **WHEN** a Treasury read for 2026-09-30 returns "Turkey-Lira" with rate 2.6
- **THEN** the table has a USD to TRY observation.

#### Scenario: Unmapped row with a zero rate
- **WHEN** a snapshot holds "Euro Zone-Euro" with rate 0.9 and "Zimbabwe-Dollar" with rate 0.0
- **THEN** the EUR observation is returned and the Zimbabwe row is unmapped with no value.

#### Scenario: Missing rows
- **WHEN** the pages hold 3 rows and the API total count is 4
- **THEN** the read fails with an invalid response.

#### Scenario: Range with older unmapped evidence
- **WHEN** a Treasury range read returns snapshots inside the range only
- **THEN** every unmapped entry has a date inside the range.

### Requirement: Typed provider and credential-store errors
In-body provider errors SHALL map to typed failures: invalid key and authentication identifiers to unauthorized, quota identifiers to quota exceeded, and the identifiers `inactive-account` to unauthorized, `plan-upgrade-required` and `unsupported-code` to unsupported, and `no-data-available` to unavailable. An unknown error identifier SHALL be an invalid response. HTTP 401 and 403 from a source that requires a credential SHALL be unauthorized; from a keyless source they SHALL be an HTTP failure with the status. A failure of the credential store, including a locked device or an unreadable stored item, SHALL be `credentialStoreUnavailable`, never unauthorized. Only a provider rejection SHALL produce unauthorized.

#### Scenario: Plan does not include history
- **WHEN** ExchangeRate-API answers a history request with `plan-upgrade-required`
- **THEN** the read fails as unsupported.

#### Scenario: Keyless source blocks the client
- **WHEN** Frankfurter answers HTTP 403
- **THEN** the read fails as an HTTP failure with status 403.

#### Scenario: Locked device
- **WHEN** the Keychain returns an interaction-not-allowed status
- **THEN** the read fails as credential store unavailable and sends no request.

### Requirement: Strict provider text and dates
Numeric text SHALL use a period decimal separator, except that the CBR adapter SHALL accept exactly one comma between digits. An exponent form SHALL match one anchored grammar of sign, digits, optional fraction and signed exponent. A provider timestamp SHALL be a decimal number not before 1990-01-01 UTC and not after 9999-12-31 UTC. A date text with a time part SHALL have a valid ISO 8601 time. A dated read of a timestamp-based source SHALL fail with an invalid response when the response date is after the requested date. An ExchangeRate-API history response SHALL take its date from its year, month and day fields and SHALL fail if they differ from the requested date. A row whose currency code is not in the registry SHALL be skipped without reading its value. A null optional metadata field SHALL be treated as absent. A zero, negative or over-precise value for a registry currency SHALL fail the table. Rows whose date is derived from a provider timestamp SHALL have date role observation.

#### Scenario: Grouped number
- **WHEN** a non-CBR JSON provider returns the string "1,234" as a rate
- **THEN** the read fails with an invalid response.

#### Scenario: CBR decimal comma
- **WHEN** CBR returns the value "80,5000"
- **THEN** the rate is exactly 80.5.

#### Scenario: Timestamp zero
- **WHEN** a provider returns the timestamp 0
- **THEN** the read fails with an invalid response.

#### Scenario: History response without a timestamp
- **WHEN** ExchangeRate-API history returns year 2026, month 10 and day 1 for a request of 2026-10-01
- **THEN** the table has observations dated 2026-10-01 and no publication instant.

#### Scenario: Response later than the request
- **WHEN** a dated Open Exchange Rates read for 2026-10-01 returns a timestamp on 2026-10-02
- **THEN** the read fails with an invalid response.

#### Scenario: Null rate for an unused code
- **WHEN** a rates object holds `"XYZ": null` and a valid EUR rate
- **THEN** the EUR observation is returned.

### Requirement: Request hygiene and redaction
Each request SHALL send an `Accept` header that matches the source format. A `date` or `date_req` parameter SHALL be sent only to sources whose contract defines it. A credential in a query string SHALL be percent-encoded so that every character outside the unreserved set is escaped. `FXHTTPRequest` SHALL NOT expose its URL or headers through description, debug description or reflection. `FXQuery.currencies` SHALL be a coverage hint for the result and SHALL NOT filter the provider request. Keychain items SHALL use the data protection keychain.

#### Scenario: Plus sign in a key
- **WHEN** an exchangerate.host key contains "+"
- **THEN** the request query holds `%2B` for it.

#### Scenario: Dump of a request
- **WHEN** a keyed request is printed with `dump` or `String(reflecting:)`
- **THEN** the output holds neither the key nor the full URL.

#### Scenario: Treasury dated request
- **WHEN** a dated Treasury request is built
- **THEN** it holds no `date` parameter and holds a record-date filter.

### Requirement: Deterministic table order
The order of observations and unmapped currencies in a table SHALL be a total order over date, base, quote, kind, provider, value, nominal and publication fields, so equal input gives an equal table in every process and for every input order.

#### Scenario: Tied keys
- **WHEN** two observations share date, pair and kind but differ in provider or publication raw date
- **THEN** their order is the same for both input orders.

### Requirement: Credential store failures stay distinct in reads
A rate read SHALL keep a credential store failure apart from a rejected key and from a transport failure. When the provider fails with the credential store error and no cached table is used, the read SHALL throw that error unchanged. When a cached table is used after such a failure, the result SHALL carry that error as its refresh error. A read MUST NOT report this failure as unauthorized or as a transport failure.

#### Scenario: Locked store without a cache
- **WHEN** the provider fails with the credential store error and the cache holds no table
- **THEN** the read throws the credential store error
- **AND** the error is neither unauthorized nor a transport failure

#### Scenario: Locked store with a cached table
- **WHEN** the provider fails with the credential store error and the cache holds a table
- **THEN** the result has cache origin and its refresh error is the credential store error

#### Scenario: Rejected key stays unauthorized
- **WHEN** the provider fails with unauthorized and the cache holds a table
- **THEN** the refresh error of the result is unauthorized

### Requirement: Failed and empty refreshes keep cached evidence
A refresh that fails SHALL NOT write the cache. A table from another source SHALL NOT be saved. A refresh that returns an older table than the cached entry, or a table with no observations when the entry has observations, SHALL leave the entry unchanged, so a later failed refresh still serves the good table.

#### Scenario: Failed refresh writes nothing
- **WHEN** the provider fails and the cache holds a table
- **THEN** the cache receives no save call and the cached table is unchanged

#### Scenario: Table of another source
- **WHEN** the provider returns a table of another source
- **THEN** the read does not use it as a network result and the cache receives no save call

#### Scenario: Older refresh result
- **WHEN** the provider returns a table with an older retrieval time than the cached entry and a later refresh fails
- **THEN** the later read serves the newer cached table

#### Scenario: Empty refresh result
- **WHEN** the provider returns a table with no observations over a cached table that has observations and a later refresh fails
- **THEN** the later read serves the cached table with its observations

### Requirement: Native currency converter
The native converter SHALL use the newest saved rate of the pair, then its inverse, then a cross rate through one currency, and SHALL round the result half-even to the minor units of the target. It SHALL show the rate date and the age of a rate older than four days, SHALL show "No rate" when no route exists, and SHALL accept a rate for one calculation without saving it. It SHALL add no record.

#### Scenario: Inverse rate
- **WHEN** the only saved rate is 1 USD = 3 EUR and the person converts 1.00 EUR to USD
- **THEN** the result is 0.33 USD

#### Scenario: No rate
- **WHEN** no saved rate connects EUR and USD
- **THEN** the converter shows "No rate" and no amount

### Requirement: Native travel currency
A trip SHALL have an optional travel currency. A new record started from the trip SHALL default to an active account in that currency when one exists. The travel currency SHALL NOT change the reporting currency or another record.

#### Scenario: Trip record
- **WHEN** a trip has the travel currency GEL and the book has an active GEL account
- **THEN** a new expense started from the trip uses that account until the person picks another

### Requirement: Native reporting currency and retained manual rate facts

Native Settings SHALL save one explicit person-owned reporting currency and
exact dated manual exchange-rate facts in durable local storage. A region or
language SHALL NOT choose a financial currency.

#### Scenario: Explicit reporting choice survives restart
- **WHEN** the person selects USD as the reporting currency and restarts the application
- **THEN** Settings shows USD across spaces, original account currencies remain unchanged and no source or execution authority is granted

#### Scenario: First-run reporting choice is explicit and accepted before account entry
- **WHEN** first-run copy says that the chosen currency applies to the first account and reports and the person continues
- **THEN** the reporting choice is durably accepted before the account form opens; failed preference acceptance keeps the choice for retry without creating an account
- **AND** adding another account does not change the person’s reporting currency

### Requirement: Manual rate facts use the Core basis and durable acceptance

Rate facts SHALL reuse Core ExchangeRateBasis, including exact destination units
per source unit, financial date, observation identity and manual provenance.
Selection and rate acceptance SHALL publish only after durable compare-and-swap
acceptance. They SHALL NOT rewrite accepted ledger movements or exchange bases
retained by those movements.

#### Scenario: Manual dated rate and exact conversion
- **WHEN** the person reviews and accepts 1 GEL = 0.35 EUR for 14 October 2026
- **THEN** restart restores the exact manual fact and identity, and a report using that dated basis converts 100 GEL to 35 EUR without a network request

#### Scenario: Missing conversion remains incomplete
- **WHEN** a report needs a conversion for which no eligible dated fact exists
- **THEN** the report marks the conversion unavailable and does not substitute one or a later-dated rate

#### Scenario: Explicit correction retains the prior basis
- **WHEN** the person explicitly replaces the active manual rate for the same directional pair and date
- **THEN** the prior immutable fact remains in retained history, one reviewed replacement becomes active for new reads and accepted ledger event bases stay unchanged

#### Scenario: Original identity replay and changed payload
- **WHEN** an accepted manual observation is replayed using the same identity, replacement identity and payload
- **THEN** storage returns the retained fact without a second fact or revision; the same identity with a changed pair, date, rate or replacement identity conflicts

#### Scenario: Failure and stale concurrent revision
- **WHEN** saving fails, is cancelled before durable acceptance, or the reviewed preference revision is stale
- **THEN** the prior accepted reporting currency and active facts remain intact and editable inputs remain available for a deliberate retry

#### Scenario: Same-day correction must name the active fact
- **WHEN** a new manual fact has the same directional pair and date as an active fact but supplies no matching replacement identity
- **THEN** acceptance conflicts rather than silently replacing it or feeding conflicting same-day rates into calculation

### Requirement: Opt-in central-bank rate feed

Settings SHALL offer one central-bank rate feed that is off by default. The feed
SHALL start only after the person accepts a disclosure that names the bank host
and what the bank sees. A manual rate of the same currencies and day SHALL win
over a feed rate.

#### Scenario: The feed turns on only after its disclosure
- **WHEN** the person chooses a bank in Settings > Currency and rates > Rate feed
- **THEN** a confirmation names the bank host and states that no accounts, records or amounts are sent, and the feed starts only after Turn on

#### Scenario: Feed rates are exact, dated and retained for 400 days
- **WHEN** the feed reads its bank once a day at launch or on Update now
- **THEN** each row becomes an exact rate of one unit against the bank currency for its date, and rates older than 400 days are dropped

#### Scenario: Manual wins and Off drops the feed rates
- **WHEN** a manual rate exists for the same currencies and day as a feed rate, or the person turns the feed off or chooses another bank
- **THEN** reports use the manual rate, and Off or another bank removes the stored rates of the earlier feed

### Requirement: Rate feed on the Mac

The Currencies and rates page of Mac Settings SHALL offer the same rate feed with the same disclosure. The feed, manual rates and reporting currency SHALL use one session for all book windows. The feed SHALL be off by default and SHALL belong to this Mac only. While a feed is on, the app SHALL read its bank at most once a day without a request of the person, at launch or when the app becomes active, and on Update now. The agent process SHALL send no request to a bank.

#### Scenario: No reporting currency yet
- **WHEN** the book has no account and no reporting currency
- **THEN** the page offers rate settings and omits the empty reporting currency section

#### Scenario: Turn on a feed on the Mac
- **WHEN** the person opens the Settings window and chooses a bank
- **THEN** a confirmation names the bank host and states that no accounts, records or amounts are sent, and the feed starts only after Turn on

#### Scenario: App that stays open overnight
- **WHEN** a feed is on and the Mac app becomes active on a day with no earlier read
- **THEN** the app reads the bank one time

#### Scenario: Rates that cannot be saved
- **WHEN** the bank answers but the app cannot save the rates, and the app becomes active again on the same day
- **THEN** the app sends no second automatic request

### Requirement: Latest rate in force on the financial date
A latest read of a source that publishes its own dates and supports dated reads SHALL give a caller in any time zone the rate in force on the financial date. When the latest table has rows and none is dated on or before the financial date, the read SHALL also request the financial date and SHALL add those rows. Rows dated after the financial date SHALL stay excluded. When a row is dated on or before the financial date, no extra request SHALL be sent.

#### Scenario: Caller behind the bank day
- **WHEN** an NBG, CBR or ECB latest read returns only rows dated 5 October and the financial date is 4 October
- **THEN** the read also requests 4 October
- **AND** the result is complete, has the cutoff 4 October, and holds only the rows dated 4 October.

#### Scenario: Table in force on the financial date
- **WHEN** an NBG latest read returns a row dated on the financial date
- **THEN** the provider is asked once.

### Requirement: Single date within the retrieval day
A dated request SHALL NOT ask a provider for a calendar day after the retrieval day in UTC. NBG and CBR publish the next table early and SHALL get one more day. A later date SHALL be sent as that last day, and the result SHALL hold the newest table on or before it.

#### Scenario: Caller ahead of UTC
- **WHEN** a Frankfurter, currencyAPI or exchangerate.host read asks for 4 October and the retrieval day in UTC is 3 October
- **THEN** the request asks for 3 October.

#### Scenario: NBG date far ahead
- **WHEN** an NBG read asks for 6 October and the retrieval day in UTC is 3 October
- **THEN** the request asks for 4 October.

### Requirement: Dated and range reads in one window
For sources that publish a table per observation day, a dated read SHALL return the latest observation at or before the requested date, even when that date is a weekend or holiday. A source that can return a window in one request (US Treasury, ECB) SHALL be read with one windowed request per range, not one request per calendar day. A range read SHALL NOT request calendar days after the UTC retrieval day, except NBG and CBR, which publish the next day's table early and MAY be read for one more day. If a range lies entirely after the last allowed day, the result SHALL be an empty table without network traffic. A failure on any request SHALL fail the whole read without a partial table.

#### Scenario: ECB range
- **WHEN** an ECB read asks for a range of two days and the history file holds three days
- **THEN** one request is sent
- **AND** the table holds only the observations inside the range.

#### Scenario: Range with future days
- **WHEN** an NBG read asks for a range whose end is 20 days after the retrieval day
- **THEN** no request is sent for a calendar day after the next UTC day
- **AND** a range that starts after that day returns an empty table with no request.

#### Scenario: Range with future days for a source that cannot publish ahead
- **WHEN** an Open Exchange Rates, currencyAPI, exchangerate.host or Frankfurter read asks for a range that ends after the retrieval day
- **THEN** no request is sent for a calendar day after the UTC retrieval day.

#### Scenario: One failed day
- **WHEN** one of several daily requests in a range returns an HTTP error
- **THEN** the read fails with the typed error and returns no table.

### Requirement: Bounded response reading in chunks
The transport SHALL read response bodies in chunks and SHALL stop when the byte limit is exceeded, when the declared length is over the limit or when the task is cancelled. It SHALL refuse every redirect, so a 3xx response is returned as an HTTP failure and its target is not requested. It SHALL invalidate its URL session when released. The response size limit of each source SHALL be defined once and used by the transport factory, the response check and the parsers.

#### Scenario: Redirect
- **WHEN** a source answers 302 with a Location header
- **THEN** the Location target receives no request and the read fails with an HTTP failure.

#### Scenario: Streamed overflow
- **WHEN** a body without a length header exceeds the limit
- **THEN** the read fails with response too large and publishes no table.
