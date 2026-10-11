## ADDED Requirements

### Requirement: Validation lanes run in bounded time

The repository check MUST run the Python tool tests in parallel worker processes and MUST fail when a test fails, a test module does not import, or a worker stops without a result. It SHALL report the number of tests that ran. A push to `main` SHALL analyze the Swift files changed since the previous `main` tip; when that tip is unknown, it MUST analyze all files. Scheduled and manual runs MUST analyze all files. CI SHALL run the Simulator gate on the products of its fresh analysis build. The Simulator test action SHALL NOT collect code coverage; the package coverage floor remains the coverage gate.

#### Scenario: All tool tests pass

- **WHEN** the repository check runs the Python tool tests and every test passes
- **THEN** the test step succeeds and reports the number of tests that ran

#### Scenario: One tool test fails

- **WHEN** one test of many fails
- **THEN** the test step fails and names the failed test

#### Scenario: A test module does not import

- **WHEN** a test module raises an error on import
- **THEN** the test step fails and names the module

#### Scenario: Push with a known previous tip

- **WHEN** a push to `main` has a previous tip that is in the repository
- **THEN** analysis checks the Swift files changed since that tip

#### Scenario: Push without a known previous tip

- **WHEN** a push to `main` has no previous tip in the repository
- **THEN** analysis checks all Swift files

#### Scenario: Simulator gate after analysis

- **WHEN** CI runs the Simulator gate after the analysis build
- **THEN** the gate uses the analysis build directory and builds only out-of-date tasks
- **AND** a local test lane without that directory uses its own build directory
