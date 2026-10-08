## ADDED Requirements

### Requirement: Code coverage floor in the package test gate

The local check command MUST run the package tests with code coverage collection. It MUST compute the line coverage of the production sources under `Sources/` and compare it with a tracked floor. The command MUST fail when the measured coverage is below the floor, and it MUST name both values. Test sources MUST NOT count toward the measured coverage. A missing, unreadable, or empty coverage report MUST fail the command and MUST NOT pass silently. The floor MUST NOT exceed the coverage measured on the tree that records it.

#### Scenario: Coverage at or above the floor

- **WHEN** the measured production line coverage is equal to or above the floor
- **THEN** the coverage step succeeds and prints the measured value and the floor

#### Scenario: Coverage drops below the floor

- **WHEN** the measured production line coverage is below the floor
- **THEN** the coverage step fails and prints the measured value and the floor

#### Scenario: Test files are excluded

- **WHEN** the coverage report contains files under `Tests/` with high coverage
- **THEN** the measured value uses only files under `Sources/`

#### Scenario: Unusable report

- **WHEN** the coverage report is missing, is not valid JSON, or has no file under `Sources/`
- **THEN** the coverage step fails with a message that names the problem
