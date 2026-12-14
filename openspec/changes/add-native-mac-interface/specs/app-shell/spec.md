## MODIFIED Requirements

### Requirement: Native Mac local ledger

The native macOS app SHALL support a local account with a chosen currency and opening balance, dated account balances, and the record table of Transactions. It SHALL commit valid records with the same financial rules as iOS and use the accepted data after relaunch.

#### Scenario: Local expense survives relaunch
- **WHEN** a user opens a new book with EUR 100 and saves an expense of EUR 12.34
- **THEN** the overview shows EUR 87.66 and Transactions contains one expense after relaunch

#### Scenario: Invalid expense
- **WHEN** the user enters zero, a negative expense or more digits than the currency permits
- **THEN** the app prevents the save and keeps the accepted book intact

### Requirement: Mac ledger audit guarantees

The native Mac app SHALL preserve the selected expense source during a book refresh, display the complete expense in each original currency and refresh a reopened window. It SHALL accept system time zones, resume polling after Low Power Mode and keep grant tokens out of commands that enter shell history.

#### Scenario: Archived source

- **WHEN** the source of an open expense draft becomes unavailable
- **THEN** saving requires an explicit source choice

#### Scenario: Split payment

- **WHEN** one expense uses two accounts
- **THEN** its row in Transactions shows the complete expense amount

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

### Requirement: Mac financial date display

The Mac Transactions table, the record detail, and the agent proposal review SHALL display the stored financial day in the selected display locale and calendar, including when the device time zone skipped that day.

#### Scenario: Skipped local day

- **WHEN** a person in Pacific/Apia views a financial record dated December 30, 2011
- **THEN** each of these surfaces displays the calendar date of that record

#### Scenario: Review a proposal created between whole seconds

- **WHEN** a valid proposal contains a timestamp with fractional seconds
- **THEN** the Mac review shows its record and permits approval while its basis remains valid
