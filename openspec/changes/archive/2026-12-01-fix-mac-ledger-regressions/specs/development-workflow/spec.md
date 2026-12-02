## ADDED Requirements

### Requirement: Native Mac build and test isolation

Mac test launches SHALL use isolated books or refuse to open a store. A ready pull request that changes inputs of the native Mac build SHALL compile the Mac app and its test targets.

#### Scenario: Release test launch

- **WHEN** a Release app receives a test book request
- **THEN** it refuses the request before opening a personal book

#### Scenario: Mac build input changes

- **WHEN** a ready pull request changes a Mac build input
- **THEN** the pull request runs the native Mac build for testing
