# Duo toolchain validation delta

## ADDED Requirements

### Requirement: Visible native search geometry

The largest-text search audit SHALL distinguish a compact native large title
that scrolls out of view from a visible title next to a sidebar control. In
sidebar navigation it SHALL require the complete title inside the window and
clear of the sidebar control.

#### Scenario: Sidebar search after scrolling

- **WHEN** the same audit runs with native sidebar navigation
- **THEN** the complete visible title fits the window and does not overlap the identifiable sidebar control
- **AND** the same query, search field, keyboard, and unique Close checks remain required

### Requirement: Compact native search geometry and the audited window

In compact tab navigation it SHALL verify the native title's scroll collapse
instead of requiring an offscreen AX title to fit the window. Both presentations
SHALL retain the exact query, a complete visible search field, and exactly one
complete reachable native Close action. Its geometry and capture SHALL use the
app window being audited; an inactive display capture SHALL NOT serve as layout
evidence.

#### Scenario: Compact search after scrolling

- **WHEN** the user enters a query and scrolls results on a compact phone
- **THEN** the audit accepts the large title only when its frame has collapsed above the native navigation bar
- **AND** the complete search field and one Close remain inside the window
- **AND** the exact query and keyboard remain available until Close is tapped

### Requirement: Exact native Duo build validation

The native Duo build SHALL use Xcode 27.1 or later and its SDK. Reference CI and screenshot tests SHALL use the registered iPhone 17 with iOS 27.0 build 24A434. Duo-specific acceptance SHALL use iOS 27.1 build 24A94425, which supports only Duo. CI SHALL reject mismatched toolchains before building. Screenshot comparisons SHALL use a separate reviewed profile for that toolchain and runtime. Existing image references SHALL NOT be silently reused or overwritten for a different environment.

#### Scenario: Current toolchain identity

- **WHEN** CI starts a native build
- **THEN** it verifies the exact Xcode, SDK, and reference Simulator build registered for native validation
- **AND** a different toolchain fails before native execution

#### Scenario: New SDK image candidates

- **WHEN** screenshot candidates are recorded under Xcode 27.1 or later
- **THEN** they are stored in a distinct rendering profile
- **AND** recording is followed by visual review and comparison-mode validation

### Requirement: Native validation artifact volume

The supported native test runner SHALL accept `VEYRANDI_TEST_OUTPUT_ROOT` as the
artifact root and SHALL use the repository's `.local-output` when it is not set.
Result bundles, summaries, test trees, snapshot differences, and the command log
SHALL stay under that root. Each run SHALL have a unique command log.

#### Scenario: Full gate on an external volume

- **WHEN** the runner starts with an output root whose path contains spaces
- **THEN** all test artifacts and the unique run log use that root
- **AND** no test artifact is written to the default root
- **AND** native selection and strict acceptance remain unchanged

#### Scenario: Independent concurrent logs

- **WHEN** two native test runs use the same artifact root
- **THEN** they use distinct log and result paths
- **AND** neither run overwrites the other's command output

### Requirement: Native artifact root keeps validation unchanged

The artifact root SHALL NOT change the selected tests, strict result acceptance,
screenshot comparison mode, or the separate DerivedData selection. An unwritable
root SHALL fail before native execution.

#### Scenario: Unusable artifact root

- **WHEN** the output root cannot hold a directory
- **THEN** the runner fails before calling xcodebuild

### Requirement: Visible native first-account input

The Duo acceptance drivers SHALL expose the selected currency row and
opening-balance field within the actual native viewport before tapping them. The
viewport SHALL exclude the navigation bar, software keyboard when present, and
fixed Continue or save control.

#### Scenario: Outer-display keyboard obscures the next field

- **WHEN** the software keyboard obscures the opening-balance field after the account name is entered
- **THEN** the driver scrolls the native form until the entire field is visible and hittable
- **AND** one tap and input complete the real first-account journey

#### Scenario: Largest text obscures the currency selection

- **WHEN** the fixed Continue action obscures the EUR row on the outer display at the largest Russian text size
- **THEN** the driver exposes the entire native currency row before one selection tap
- **AND** it waits for the actual Continue action to be ready before one tap
- **AND** the normal first-account and entry assertions remain required

### Requirement: Bounded native first-account input exposure

A control that is already fully visible and hittable SHALL not require
scrolling. An obscured control SHALL be exposed with bounded native drags before
one tap and exact text input where applicable. An impossible viewport SHALL fail
with observed geometry and a native capture. Account creation and retained-value
assertions SHALL remain unchanged.

#### Scenario: Field is already visible

- **WHEN** the opening-balance field is fully within the visible native form viewport and is hittable
- **THEN** the driver taps it without a preparatory drag
- **AND** it verifies the exact entered value and accepted account through the normal UI
