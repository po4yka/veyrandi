## ADDED Requirements

### Requirement: Verify Mac products and desktop tests

Affected Mac pull requests SHALL build the Debug and Release executables and check their response to an isolated test book request without a grant. The local Mac test runner SHALL reject missing, empty, skipped or failed results and require each private grant handoff once.

#### Scenario: Debug and Release products

- **WHEN** CI probes each built app with an isolated book and no token
- **THEN** Debug reaches the token check and Release refuses the store request

#### Scenario: Incomplete desktop evidence

- **WHEN** a test result is missing, empty or contains a skip, or the same private handoff replaces another
- **THEN** the desktop runner fails
