## MODIFIED Requirements

### Requirement: Complete source registry and supported reads
The system SHALL expose every source in the research report with its rate kind, authentication, attribution, rights status and supported query modes. It SHALL implement direct HTTPS reads for ECB, CBR, NBG, Frankfurter, ExchangeRate-API open and keyed, Open Exchange Rates, currencyapi, exchangerate.host, US Treasury and TBC. Unsupported modes SHALL fail before a request. Public network queries MUST contain no private financial amounts.

#### Scenario: All sources available to composition
- **WHEN** application composition reads the source registry
- **THEN** all twelve source routes have a concrete adapter and declared capabilities.

#### Scenario: Unsupported history
- **WHEN** historical data is requested from an open latest-only route or TBC commercial route
- **THEN** the read fails explicitly without network traffic.

## REMOVED Requirements

### Requirement: Federal Reserve download link parameters
**Reason**: The Federal Reserve adapter is removed. The download endpoint returned an empty body to each request form, the H.10 release page announces the removal of the Data Download Program on 1 July 2027, and the page offers no public source without a key for automated reads. The adapter had no production caller.
**Migration**: None. No caller used the source. Use ECB, Frankfurter or US Treasury for USD pairs.

### Requirement: Windowed dated and range reads
**Reason**: Its scenarios for the Federal Reserve source leave with that source. The requirement "Dated and range reads in one window" keeps the other rules.
**Migration**: None.

### Requirement: Bounded chunked response reading
**Reason**: Its CSV scenario leaves with the CSV parser, which only the Federal Reserve source used. The requirement "Bounded response reading in chunks" keeps the other rules.
**Migration**: None.

## ADDED Requirements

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

