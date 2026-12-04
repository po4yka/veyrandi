## ADDED Requirements

### Requirement: Mac owner check

The Mac app SHALL ask for Touch ID or the Mac password before it shows a book that the user hid, before it shows the recovery kit of a book that already syncs, and before it makes an agent token. A cancelled or failed check SHALL leave the book hidden, the kit not shown, and no token made. A Mac that has no password SHALL continue without the check.

#### Scenario: Show a hidden book

- **WHEN** the user hid the book and selects Show book
- **THEN** the system asks for Touch ID or the Mac password
- **AND** the book stays hidden when the user cancels

#### Scenario: Show the recovery kit

- **WHEN** the user selects Show recovery kit and the check fails
- **THEN** the kit is not shown

#### Scenario: Make a token

- **WHEN** the user selects Make token on the agent access page or the history import page and passes the check
- **THEN** the app makes the token and shows it once
