## ADDED Requirements

### Requirement: Windowed dated and range reads
For sources that publish a table per observation day, a dated read SHALL return the latest observation at or before the requested date, even when that date is a weekend or holiday. A source that can return a window in one request (Federal Reserve H.10, US Treasury, ECB) SHALL be read with one windowed request per range, not one request per calendar day. A Federal Reserve dated read SHALL request the 10 calendar days that end at the date. A range read SHALL NOT request calendar days after the UTC retrieval day, except NBG and CBR, which publish the next day's table early and MAY be read for one more day. If a range lies entirely after the last allowed day, the result SHALL be an empty table without network traffic. A failure on any request SHALL fail the whole read without a partial table.

#### Scenario: Federal Reserve date on a weekend
- **WHEN** a Federal Reserve read asks for a Saturday and the CSV window holds rows for the preceding Thursday and Friday
- **THEN** the table holds the Friday observation with its own date
- **AND** the request window starts 10 days before the Saturday and ends on it.

#### Scenario: Federal Reserve range
- **WHEN** a Federal Reserve read asks for a 30-day range and the request budget is 4
- **THEN** exactly one request is sent and the table holds only observations inside the range.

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

### Requirement: Bounded chunked response reading
The transport SHALL read response bodies in chunks and SHALL stop when the byte limit is exceeded, when the declared length is over the limit or when the task is cancelled. It SHALL refuse every redirect, so a 3xx response is returned as an HTTP failure and its target is not requested. It SHALL invalidate its URL session when released. The response size limit of each source SHALL be defined once and used by the transport factory, the response check and the parsers. CSV parsing SHALL take time linear in the input size.

#### Scenario: Redirect
- **WHEN** a source answers 302 with a Location header
- **THEN** the Location target receives no request and the read fails with an HTTP failure.

#### Scenario: Streamed overflow
- **WHEN** a body without a length header exceeds the limit
- **THEN** the read fails with response too large and publishes no table.

#### Scenario: Long CSV line
- **WHEN** a CSV line of 200,000 non-ASCII characters is parsed
- **THEN** parsing fails with a resource limit in under two seconds.

### Requirement: Deterministic table order
The order of observations and unmapped currencies in a table SHALL be a total order over date, base, quote, kind, provider, value, nominal and publication fields, so equal input gives an equal table in every process and for every input order.

#### Scenario: Tied keys
- **WHEN** two observations share date, pair and kind but differ in provider or publication raw date
- **THEN** their order is the same for both input orders.
