## MODIFIED Requirements

### Requirement: UTC-stamped latest rates
For a latest read of a source whose reference date is the UTC day of an instant or of the retrieval time, the cutoff SHALL be the later of the financial date and the UTC day of the retrieval time, at most one day after the financial date. Sources that publish their own dates SHALL keep the financial date as the cutoff.

#### Scenario: Caller west of UTC
- **WHEN** a latest read of a UTC-stamped source is retrieved at 02:00 UTC on 5 October and the financial date is 4 October
- **THEN** rows dated 5 October are eligible and the read is not unavailable.

#### Scenario: Next-day dated table
- **WHEN** a dated source returns, for its latest read and for its dated read, only rows dated one day after the financial date
- **THEN** those rows stay excluded from the read.

## ADDED Requirements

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

### Requirement: Federal Reserve download link parameters
A Federal Reserve request with a window SHALL send `from` and `to` as month/day/year with a two-digit month and day and a four-digit year, SHALL send an empty `lastobs`, and SHALL NOT send a `type` parameter, as the published direct download link does.

#### Scenario: Federal Reserve range
- **WHEN** a Federal Reserve read asks for 4 September 2026 to 3 October 2026
- **THEN** the request has `from=09/04/2026`, `to=10/03/2026` and an empty `lastobs`
- **AND** the request has no `type` parameter.
