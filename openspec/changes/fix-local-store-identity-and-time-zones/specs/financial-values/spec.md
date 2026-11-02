## ADDED Requirements

### Requirement: Review clocks use canonical zones

Reviewed investment, debt repayment and funding commands SHALL accept and check their review time zone with the canonical time zone check. The financial day of an instant SHALL come from one shared conversion that returns no day for a non-canonical zone or a non-finite instant.

#### Scenario: Day of an instant in two zones

- **WHEN** the instant 2026-11-02 22:00 UTC is converted
- **THEN** the day is 2026-11-02 in UTC and 2026-11-03 in Asia/Tbilisi

#### Scenario: Legacy abbreviation in a review clock

- **WHEN** a review clock or day conversion uses EST or IST
- **THEN** no day is returned and the review is rejected
