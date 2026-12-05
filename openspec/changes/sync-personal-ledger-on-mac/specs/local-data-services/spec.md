## ADDED Requirements

### Requirement: Personal book sync between Mac and iPhone

The native Mac app SHALL support the same opt-in encrypted personal book as the iPhone app. The person SHALL be able to enable sync on either device and join from the other with the recovery kit.

#### Scenario: Join an existing personal book

- **WHEN** a person enters a valid recovery kit on the other device under the same iCloud account
- **THEN** the app opens the matching book and retains its other local books
- **AND** an invalid kit leaves the selected book intact

#### Scenario: Move the recovery kit without typing it

- **WHEN** a device shows the recovery kit
- **THEN** it shows the kit as a QR code that the join screen on iPhone can scan, and a Copy button
- **AND** the copied kit stays on that device and expires after two minutes; on Mac it is also marked as concealed, and it is removed when the person closes the kit or quits the app

#### Scenario: Add expenses on both devices

- **WHEN** each device records a different expense and both devices sync
- **THEN** both journals show each expense once and have the same account balance
- **AND** a repeated delivery preserves the event counts and balance

#### Scenario: An offline change waits for iCloud

- **WHEN** a person records an expense offline in a linked book
- **THEN** the expense remains in the local journal and a later successful sync delivers it to the other device

#### Scenario: Keep the local book private

- **WHEN** sync is off or the build has no iCloud entitlement
- **THEN** the person can use the local book without contacting CloudKit
