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

### Requirement: Preserve the meaning of an edit
The app SHALL keep the source currency through manual review, keep unresolved fragments available after a save, identify the import destination, and keep each window's draft with its book.

#### Scenario: Correct a mixed message
- **WHEN** a person saves part of a message or changes the account in a correction
- **THEN** the remaining text is available and a number cannot silently change currency

#### Scenario: Switch books
- **WHEN** a person changes the export selection or switches the active book on Mac
- **THEN** import identifies its actual destination before file selection and returning to a book restores its unsaved input

### Requirement: Consistent visible and spoken state
The app SHALL conceal private names and notes in hidden widgets and account selectors, distinguish hidden plans, and keep day selection adjustable even with a single interval.

#### Scenario: Read or adjust a view
- **WHEN** a person reads a hidden surface, adjusts the journal, or returns from system settings
- **THEN** private text stays hidden, the journal announces its selection only after interaction and notification status reflects current permission without changing the schedule
