## ADDED Requirements

### Requirement: Targeted local Simulator runs by default

`tools/test-ios.sh` SHALL run targeted tests by default: a lane and one or more `Target/Class[/method]` filters of that lane. A complete lane SHALL need `--full <lane>`. Each other form SHALL fail with exit status 2 before the Simulator check or a build (owner decision of 2026-11-28).

#### Scenario: Targeted run

- **WHEN** `tools/test-ios.sh ui VeyrandiUITests/SampleTests` runs
- **THEN** xcodebuild selects only `VeyrandiUITests/SampleTests`

#### Scenario: Lane without filters

- **WHEN** `tools/test-ios.sh ui`, `tools/test-ios.sh ipad`, or `tools/test-ios.sh all` runs with no `--full`
- **THEN** the script exits with status 2 and names `--full`
- **AND** it does not ask for `VEYRANDI_SIMULATOR_ID`

#### Scenario: Bare target

- **WHEN** `tools/test-ios.sh ui VeyrandiUITests` runs
- **THEN** the script exits with status 2 before a build

#### Scenario: Complete lane on request

- **WHEN** `tools/test-ios.sh --full ipad` or `tools/test-ios.sh ipad --full` runs
- **THEN** the script runs the complete `ipad` lane

#### Scenario: Full flag with a filter

- **WHEN** `tools/test-ios.sh --full ui VeyrandiUITests/SampleTests` runs
- **THEN** the script exits with status 2 before a build

## MODIFIED Requirements

### Requirement: Complete local UI lane on Simulator clones

The complete local `ui` lane SHALL run as one command with one build on four clones of the dedicated Simulator unless `VEYRANDI_TEST_WORKERS` sets another count from 1 to 8. A filtered run and every other lane SHALL use one device unless that variable sets the count for the `ui` lane. CI SHALL keep one worker.

#### Scenario: Complete and filtered runs

- **WHEN** `tools/test-ios.sh --full ui` runs with no worker count
- **THEN** xcodebuild receives parallel testing with four workers
- **AND** a filtered `ui` run without a worker count receives parallel testing disabled

### Requirement: Largest text size tests in their own lane

The `large-text` lane SHALL run each UI test whose own body launches the largest text size, on four clones like the complete `ui` lane. The `ui` lane SHALL leave out those tests. A large-text lane that finds no such test SHALL fail before xcodebuild starts. The owner runs the `large-text` lane on request or for release validation (owner decision of 2026-11-28).

#### Scenario: The two lanes split the UI bundle

- **WHEN** `tools/test-ios.sh --full ui` runs
- **THEN** xcodebuild selects `VeyrandiUITests` and skips each largest text size test by name
- **AND** `tools/test-ios.sh --full large-text` selects only those tests
