# test-validation Specification

## Purpose
Define reliable validation of shared rules, app interaction, complete app flows,
and screen appearance without claims about product features that do not exist.

## Requirements

### Requirement: Four explicit test layers

The repository MUST provide unit, UI, e2e, and screenshot validation lanes.
The default Simulator gate MUST execute all four layers. An unknown lane MUST
fail before build or device actions.

#### Scenario: Run the full gate

- **WHEN** a contributor runs the default Simulator test command on its supported dedicated device
- **THEN** shared rule, UI, e2e, and screenshot tests execute with saved results

#### Scenario: Invalid lane

- **WHEN** a contributor requests an unknown test lane
- **THEN** the command fails with a lane error before device or build actions

### Requirement: Real shell lifecycle coverage

E2e validation MUST launch the installed app, move it to the background, restore
it, terminate it, and launch it again. It MUST verify the home screen after each
foreground transition. It MUST use bounded state waits and synthetic app data.

#### Scenario: Resume and relaunch the shell

- **WHEN** the user backgrounds, restores, and relaunches the current empty app
- **THEN** the product title and initial empty state remain visible
- **AND** the test does not claim to cover financial persistence or external services

### Requirement: Reviewed image comparisons

Screenshot validation MUST compare the home screen with tracked, reviewed image
baselines for phone light, phone dark, maximum accessibility text, tablet portrait,
and tablet landscape. Missing baselines and image differences MUST fail normal tests.

#### Scenario: Appearance changes

- **WHEN** the rendered screen differs from its approved baseline
- **THEN** the screenshot test fails and saves visual evidence

#### Scenario: Baseline is absent

- **WHEN** the expected baseline does not exist in a normal test run
- **THEN** the test fails without writing a new baseline

### Requirement: Controlled snapshot environment

Visual validation MUST select an explicit profile for Xcode build, SDK, runtime
build, device type, and host architecture. It MUST fix language, theme, text size,
and view dimensions. Unsupported environments MUST fail before comparison.

#### Scenario: Different rendering environment

- **WHEN** a screenshot run uses an unsupported runtime, toolchain, or device
- **THEN** the command fails with the environment mismatch instead of choosing a fallback

### Requirement: Readable empty state at maximum text size

The home empty-state title MUST remain fully readable at the largest accessibility
text size in the fixed phone layout. Its text SHALL wrap instead of truncating.

#### Scenario: Largest text size

- **WHEN** the home screen renders with the maximum accessibility text category
- **THEN** the full title "Ready to build" is readable without an ellipsis

### Requirement: Explicit baseline candidates

Recording MUST be an explicit action that creates review candidates. Normal CI
MUST use comparison mode. Recording output MUST NOT count as a passed regression
check. Candidates MUST be inspected before they become tracked references.

#### Scenario: Record initial references

- **WHEN** a contributor explicitly runs the candidate recording command
- **THEN** the output identifies the profile and requires image review
- **AND** comparison mode subsequently verifies the accepted references

### Requirement: Evidence and coverage limits

Test reports MUST identify executed layers and environments. CI MUST retain result
bundles and diagnostics. Documentation MUST distinguish shell coverage from future
finance, iPad interaction, macOS, and watchOS feature coverage.

#### Scenario: Report setup validation

- **WHEN** the setup change is handed off
- **THEN** the evidence records actual checks and unimplemented coverage boundaries
