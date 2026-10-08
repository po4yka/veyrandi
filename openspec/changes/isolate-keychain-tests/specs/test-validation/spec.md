## ADDED Requirements

### Requirement: Keychain tests isolated from the host user
Tests that write to a Keychain SHALL use a temporary file Keychain that the test creates with a random password and deletes after use. They MUST NOT write to a Keychain of the host user or change the Keychain search list or default Keychain of the host user, and they MUST pass in a session that has no usable login Keychain. A test MAY search the default Keychain list for its own random service name to prove isolation. A Keychain round trip SHALL run only on a test host that can open such a Keychain without an entitlement; on the unsigned iOS Simulator test host, only the tests that do not need a Keychain SHALL run.

#### Scenario: CI runner without a login Keychain
- **WHEN** the macOS package tests run in a session that has no usable login Keychain
- **THEN** every Keychain round-trip test passes

#### Scenario: Items stay out of the user Keychain
- **WHEN** a round-trip test saves a credential through the store
- **THEN** the store reads it back from the temporary Keychain
- **AND** a search of the default Keychain list for that service does not succeed

#### Scenario: Unsigned iOS Simulator host
- **WHEN** the Simulator unit lane runs the Keychain test suite
- **THEN** the validation, status-mapping and query tests pass and no test calls the Keychain
