## REMOVED Requirements

### Requirement: Accepted shell launch fixtures establish native setup

**Reason**: Owner decision of 2026-11-26: the accepted shell fixture opens a prepared book instead of typing the first-run setup.
**Migration**: "Accepted shell launch fixtures open a prepared book" replaces it. The e2e bundle and the UI tests that check the setup keep the real native first-account setup.

## ADDED Requirements

### Requirement: Accepted shell launch fixtures open a prepared book

A shell UI fixture that requires an accepted account SHALL use a fresh per-case test-store namespace and SHALL open a prepared accepted book that the DEBUG app writes into that store through the application commands of the first-account setup. It SHALL retain that namespace across application relaunches in the same case. The raw launch fixture SHALL remain available for tests that inspect setup itself, and the e2e bundle SHALL keep the real native first-account setup.

#### Scenario: English shell starts in a prepared zero-balance account

- **WHEN** the English launch case starts in a fresh namespace
- **THEN** the fixture opens a prepared book with EUR and one synthetic account with a zero opening balance
- **AND** the existing five-tab order, selected Overview, and Overview title assertions execute unchanged

#### Scenario: Russian shell retains its complete localized assertions

- **WHEN** the Russian launch case starts in its own fresh namespace
- **THEN** the fixture opens the same prepared book
- **AND** the existing tab, Add, avatar, space menu, and Close copy assertions execute unchanged

#### Scenario: Raw setup and relaunch contracts remain available

- **WHEN** a test uses the raw launch helper or relaunches the accepted-shell application
- **THEN** the raw helper still passes only its supplied arguments
- **AND** the accepted-shell application retains its per-case namespace in its launch arguments

#### Scenario: Real setup stays covered

- **WHEN** the e2e lane or a UI test that checks the first-account setup runs
- **THEN** it saves its first account through the native first-account controls
