## ADDED Requirements

### Requirement: Canonical time zone identifiers

Every record that stores a time zone identifier SHALL accept only a canonical identifier from the known identifier list of the platform, or `UTC`. This covers calendar preferences, reminder schedules, schedule clocks and captured local events. A legacy abbreviation such as EST, PST or IST MUST be rejected, because it names a different offset in different places. One shared check SHALL decide this for all records.

#### Scenario: Schedule clock with a legacy abbreviation

- **WHEN** a schedule clock is built with the identifier EST
- **THEN** construction fails with an invalid value error
- **AND** the identifiers America/New_York and UTC are accepted

#### Scenario: Captured event with a legacy abbreviation

- **WHEN** a captured local event is built with the identifier PST
- **THEN** construction fails with an invalid value error
- **AND** the identifier America/Los_Angeles is accepted
