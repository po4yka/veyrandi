## ADDED Requirements

### Requirement: Protected financial input and navigation
The app SHALL hide stored money and private purchase categories in hidden forms, require a valid account choice before capture, and protect unsaved edits on exit.

#### Scenario: Open a hidden form
- **WHEN** a person opens a saved analysis limit or purchase settings while amounts are hidden
- **THEN** the form and accessibility values reveal no stored amount or private category

#### Scenario: Review and leave
- **WHEN** no usable default exists or an edited form closes
- **THEN** capture waits for account selection and exit retains edits or asks before discard, including on Mac

### Requirement: Direct and legible financial actions
Reports and settings SHALL show applicable actions, readable dates, clear destinations, and localized disclosure text without duplicate empty panels.

#### Scenario: Open a report
- **WHEN** a person taps a category or reads the week at an accessibility text size
- **THEN** the category opens its records directly and all dates and navigation actions remain reachable

#### Scenario: Read a sparse or hidden book
- **WHEN** data is missing or hidden
- **THEN** available facts and actions stay accessible without repeated placeholder sections

### Requirement: Accurate external and sync status
The app SHALL distinguish stale coverage, absent samples, failure, truncation and pending changes from complete results.

#### Scenario: Read an old snapshot
- **WHEN** the date advances or a valuation is missing
- **THEN** widgets use the actual date and coverage and do not connect a trend across gaps

#### Scenario: Act on incomplete input
- **WHEN** sync fails or conflicts, a shared message cannot be written, or an input is shortened
- **THEN** the result identifies the condition without a false claim of success
