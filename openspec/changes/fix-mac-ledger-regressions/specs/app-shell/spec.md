## ADDED Requirements

### Requirement: Mac ledger audit guarantees

The native Mac app SHALL preserve the selected expense source during a book refresh, display the complete expense in each original currency and refresh a reopened window. It SHALL accept system time zones, resume polling after Low Power Mode and keep grant tokens out of commands that enter shell history.

#### Scenario: Archived source

- **WHEN** the source of an open expense draft becomes unavailable
- **THEN** saving requires an explicit source choice

#### Scenario: Split payment

- **WHEN** one expense uses two accounts
- **THEN** the journal shows the complete expense amount

#### Scenario: Reopen after an external write

- **WHEN** the person opens a window after an external edit with all windows closed
- **THEN** the window shows the current balance

#### Scenario: System time zone alias

- **WHEN** the device uses a valid time zone alias
- **THEN** the person can record a dated expense

#### Scenario: Resume polling

- **WHEN** Low Power Mode ends in an active synced book
- **THEN** periodic polling resumes

#### Scenario: Connect an agent

- **WHEN** the person copies a connection command
- **THEN** the command contains no grant token and accepts it separately
