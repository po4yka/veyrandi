## ADDED Requirements

### Requirement: Accepted shell launch fixtures establish native setup

A shell UI fixture that requires an accepted account SHALL use a fresh per-case test-store namespace and SHALL establish the account through the real native first-account controls. It SHALL retain that namespace across application relaunches in the same case. The raw launch fixture SHALL remain available for tests that inspect setup itself.

#### Scenario: English shell starts after a real zero-balance account save

- **WHEN** the English launch case starts in a fresh namespace
- **THEN** the fixture selects EUR and saves a synthetic account with a zero opening balance through native setup
- **AND** the existing five-tab order, selected Overview, and Overview title assertions execute unchanged

#### Scenario: Russian shell retains its complete localized assertions

- **WHEN** the Russian launch case starts in its own fresh namespace
- **THEN** the fixture completes the same native first-account save
- **AND** the existing tab, Add, avatar, space menu, and Close copy assertions execute unchanged

#### Scenario: Raw setup and relaunch contracts remain available

- **WHEN** a test uses the raw launch helper or relaunches the accepted-shell application
- **THEN** the raw helper still passes only its supplied arguments
- **AND** the accepted-shell application retains its per-case namespace in its launch arguments

### Requirement: Installed-shell navigation assertions follow current native routes

The shell navigation tests SHALL establish an accepted account and SHALL inspect the real Ask AI account-context page and current root content. They SHALL retain their checks for native Back navigation, independent tab stacks, rotation, Add sheet selection, localized page copy, absence of in-app alerts, and absence of root-only toolbars on the pushed page.

#### Scenario: Back returns from the real account-context page

- **WHEN** Analytics opens Ask AI and the native Back control is activated
- **THEN** the account-context page and actual model readiness are checked before Back
- **AND** the Analytics cash-flow root returns with no Ask AI context page visible

#### Scenario: Independent navigation survives tabs and Add

- **WHEN** the account-context page is open and the user changes tabs or opens and closes Add from Planning
- **THEN** the actual selected root remains visible
- **AND** returning to Analytics restores the same account-context page

#### Scenario: Rotation and Russian copy preserve the actual page

- **WHEN** the account-context page rotates or opens in Russian
- **THEN** its native title and account-context controls remain available
- **AND** the Russian context label matches the current String Catalog

### Requirement: Accepted-account privacy fixtures retain their existing assertions

The six shell privacy menu and toggle cases SHALL establish an accepted account through the shared native setup fixture. They SHALL retain their existing menu counts, labels, symbols, toggle states, cross-root state propagation, and rendered-symbol pixel assertions. Their only fixture changes SHALL be asynchronous setup and use of the accepted-shell helper.

#### Scenario: More menu preserves its one privacy command on every root

- **WHEN** the More menu opens on each accepted root
- **THEN** the existing one-item and one-command assertions remain
- **AND** hide/show labels, symbols, menu dismissal, and shared state are checked as before

#### Scenario: Settings and context controls share the accepted privacy state

- **WHEN** privacy is changed through the context control or Settings switch
- **THEN** the existing selected state propagates across Overview, Planning, and Capital
- **AND** the existing symbol pixel and toggle-state assertions remain intact

#### Scenario: Russian privacy labels remain exact

- **WHEN** the accepted shell opens with Russian language settings
- **THEN** the existing Russian hide/show context and menu labels remain exact
- **AND** each case uses its own isolated store without changing the raw setup fixture
