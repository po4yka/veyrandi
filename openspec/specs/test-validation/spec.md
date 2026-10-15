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

### Requirement: Focused local validation

The repository MUST keep the four test layers and the default aggregate lane.
Contributors SHALL select relevant lanes for bounded local changes. A focused
pass SHALL count as acceptance of the tested boundary. Full app acceptance and
normal CI MUST execute the aggregate lane. Reports MUST identify the scope proved.

#### Scenario: Small visual change

- **WHEN** a change adjusts one screen without changing shared app behavior
- **THEN** local acceptance includes the app build and inspection of the changed screen
- **AND** existing image comparisons run when their references are affected
- **AND** unrelated e2e flows and new image baselines are not required

### Requirement: Scoped accessibility review

UI acceptance MUST preserve readable values, usable primary actions, meaningful
labels, and private spoken values. Contributors SHALL select checks for the
changed layout, semantics, colors, input, or motion. Exhaustive manual combinations
of devices, sizes, themes, palettes, and assistive settings SHALL NOT be required
for each change. The token contrast gate SHALL cover every palette, appearance,
and contrast mode automatically.

#### Scenario: Adjust spacing

- **WHEN** a change adjusts spacing without changing labels, controls, or motion
- **THEN** inspection checks the affected layout at normal and one larger text size
- **AND** it does not require a complete VoiceOver or palette audit

#### Scenario: Change hidden amounts or a custom control

- **WHEN** a change affects spoken private values or custom control semantics
- **THEN** acceptance checks the affected accessibility labels, actions, and focus behavior
- **AND** hidden financial values remain hidden from assistive technology

#### Scenario: Change a color token

- **WHEN** a change edits a color token
- **THEN** the token contrast gate runs for every palette, appearance, and contrast mode
- **AND** the affected screens are rendered in light, dark, and increased contrast

### Requirement: Identifier-based bounded shell assertions
UI and end-to-end tests SHALL find shell elements by accessibility identifier and SHALL wait for each element with a bounded timeout. A test SHALL NOT assert existence immediately after launch.

#### Scenario: Launch assertion
- **WHEN** the launch test checks the home title
- **THEN** it waits up to the bounded timeout for the element with the home title identifier

#### Scenario: Changed copy
- **WHEN** the visible home copy changes and the identifiers do not
- **THEN** the lifecycle and launch tests still find the elements

### Requirement: Order-independent text recognition
The maximum-text readability check SHALL sort recognized text observations by position, normalize whitespace and compare the title as a whole, so the result does not depend on the order or the line breaks that text recognition returns.

#### Scenario: Reordered observations
- **WHEN** text recognition returns the title lines in a different order
- **THEN** the check sorts them by position and still finds the title

### Requirement: Code coverage floor in the package test gate

The local check command MUST run the package tests with code coverage collection. It MUST compute the line coverage of the production sources under `Sources/` from every test binary of the package and compare it with a tracked floor. The command MUST fail when the measured coverage is below the floor, and it MUST name both values. Test sources and files outside `Sources/` MUST NOT count toward the measured coverage. A missing, unreadable, or empty coverage report MUST fail the command and MUST NOT pass silently. A report that has no file from a module directory under `Sources/` MUST fail the command and MUST name each missing module. The floor MUST NOT exceed the coverage measured on the tree that records it.

#### Scenario: Coverage at or above the floor

- **WHEN** the measured production line coverage is equal to or above the floor
- **THEN** the coverage step succeeds and prints the measured value and the floor

#### Scenario: Coverage drops below the floor

- **WHEN** the measured production line coverage is below the floor
- **THEN** the coverage step fails and prints the measured value and the floor

#### Scenario: Test files are excluded

- **WHEN** the coverage report contains files under `Tests/` or outside `Sources/` with high coverage
- **THEN** the measured value uses only files under `Sources/`

#### Scenario: Unusable report

- **WHEN** the coverage report is missing, is not valid JSON, or has no file under `Sources/`
- **THEN** the coverage step fails with a message that names the problem

#### Scenario: Module missing from the report

- **WHEN** a module directory under `Sources/` has no file in the coverage report
- **THEN** the coverage step fails and names each missing module

#### Scenario: Package tests run as several test binaries

- **WHEN** the package tests build one test binary for each test target
- **THEN** the measured value includes the production files that each test binary exercises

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

### Requirement: Gated contrast reports

The token reporter SHALL offer a gate mode that fails on a token pair below its floor or a category separation below its minimum, as stored in the token source. It SHALL read Increase Contrast values from `prefers-contrast: more` blocks and from `.spec.ic` and `.stage.ic` rules on design index specimens. Unused-token and equal-value findings SHALL stay warnings. The repository check SHALL run the gate on every mockup and the design index.

#### Scenario: Pair below its floor

- **WHEN** a supported mockup has a text token at 4.3:1 on its surface and the gate mode runs
- **THEN** the token reporter exits with code 1 and names the token, context, and ratio

#### Scenario: All pairs pass

- **WHEN** every token pair meets its floor
- **THEN** the token reporter exits with code 0 in gate mode

#### Scenario: Advisory run

- **WHEN** the token reporter runs without the gate mode
- **THEN** it prints the same findings as warnings and exits with code 0

#### Scenario: Invalid report input

- **WHEN** the input is missing or declares no supported token palette
- **THEN** the token reporter exits with code 2 and names the input problem
