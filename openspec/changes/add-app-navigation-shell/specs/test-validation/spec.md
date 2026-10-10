# Test validation delta

## MODIFIED Requirements

### Requirement: Real shell lifecycle coverage

E2e validation MUST launch the installed app, move it to the background, restore it, terminate it, and launch it again. It MUST verify the app shell after each foreground transition: the five destinations, and either the root toolbar or the open page. It MUST verify that a resume keeps the open page and the Hide amounts state, and that a relaunch starts on Overview with amounts shown. It MUST wait for the privacy cover to leave after a resume. It MUST use bounded state waits and synthetic app data.

#### Scenario: Resume and relaunch the shell

- **WHEN** the user backgrounds, restores, and relaunches the current app
- **THEN** the five destinations remain visible after each foreground transition
- **AND** the root toolbar or the open page is visible after each foreground transition
- **AND** a resume keeps the open page and the hidden state, and a relaunch shows Overview with amounts shown
- **AND** the test does not claim to cover financial persistence or external services

### Requirement: Reviewed image comparisons

Screenshot validation MUST compare the app shell with tracked, reviewed image baselines. The baselines cover phone light, phone dark, maximum accessibility text, phone Russian, tablet portrait, tablet landscape, the privacy cover, and the privacy cover over a sheet. Missing baselines and image differences MUST fail normal tests. The evidence MUST state which system chrome each image shows, because a hosted render can omit the tab bar or glass.

#### Scenario: Appearance changes

- **WHEN** the rendered screen differs from its approved baseline
- **THEN** the screenshot test fails and saves visual evidence

#### Scenario: Baseline is absent

- **WHEN** the expected baseline does not exist in a normal test run
- **THEN** the test fails without writing a new baseline

#### Scenario: Hosted render without system chrome

- **WHEN** a hosted render does not show the tab bar or glass
- **THEN** the evidence names what the image proves
- **AND** the chrome evidence comes from a screenshot of the running app

### Requirement: Readable empty state at maximum text size

The empty-state title of the Overview root MUST remain fully readable at the largest accessibility text size in the fixed phone layout. Its text SHALL wrap instead of truncating.

#### Scenario: Largest text size

- **WHEN** the app shell renders with the maximum accessibility text category
- **THEN** the full title "Overview is not available yet" is readable without an ellipsis

### Requirement: Identifier-based bounded shell assertions
UI and end-to-end tests SHALL find every shell element except a tab by its accessibility identifier. On a phone, they SHALL find a tab by its position in the tab bar and read its label and selection, because the system exposes the `shell.tab.<destination>` identifier to XCUITest late or not at all. On an iPad, they SHALL prefer the visible sidebar cell or top-tab button with that identifier. If the identifier is absent, they SHALL use the complete localized tab label and exclude the system back control. They SHALL re-query selection after a native container change. They SHALL wait for each element with a bounded timeout. A test SHALL NOT assert existence immediately after launch. The tab identifier that the app sets is proved by a model test of its value, and no running-app test proves it until a runtime exposes it reliably.

#### Scenario: Launch assertion
- **WHEN** the launch test checks the tab bar
- **THEN** it waits up to the bounded timeout for each tab button, found by position
- **AND** it asserts the label and the selection of each button
- **AND** it waits for every other shell element by its identifier of the form `shell.<area>.<element>`

#### Scenario: Changed copy
- **WHEN** the visible shell copy or the device language changes and the identifiers do not
- **THEN** the lifecycle and launch tests still find the elements, because only their expected labels follow the language

#### Scenario: Tab identifier without a running-app proof
- **WHEN** the tab identifiers are read
- **THEN** a model test asserts the value `shell.tab.<destination>` of each destination
- **AND** no UI or end-to-end test asserts the identifier, and the evidence names this gap

## ADDED Requirements

### Requirement: Installed privacy cover regression

E2e tests SHALL inspect the system app-switcher card of the installed application with amounts hidden, first on a root and then with Settings open. They SHALL assert that the card shows the app name only and opaque content. A visible-content control SHALL prove that the capture reads the application card rather than the SpringBoard label. Removing the root or sheet cover SHALL fail the affected regression test. Foreground return SHALL restore the prior screen and hidden state.

#### Scenario: Root cover wiring

- **WHEN** amounts are hidden and the app switcher opens over Overview
- **THEN** the application card shows only Veyrandi
- **AND** removing the cover from AppShell fails this check

#### Scenario: Sheet cover wiring

- **WHEN** Settings is open with amounts hidden and the app switcher opens
- **THEN** the application card shows only Veyrandi
- **AND** removing the cover from SheetScaffold fails this check

### Requirement: Installed iPad UI lane

The test runner SHALL offer an ipad lane for the existing UI bundle. It SHALL reject a phone destination before building that lane. The lane SHALL exercise the five destinations and root controls, sheet dismissal, and stack retention while changing native sidebar or tab presentation and orientation. Shared adaptive UI scenarios SHALL also run in the normal UI and full gates, without skipped tests. Screenshots SHALL show the native chrome in normal and larger text and the dark appearance.

#### Scenario: iPad validation

- **WHEN** the ipad lane runs on a dedicated supported iPad Simulator
- **THEN** its installed-app navigation, toolbar, sheet, and orientation scenarios pass
- **AND** screenshot evidence includes the native sidebar or top tab bar

#### Scenario: Wrong device

- **WHEN** the ipad lane receives an iPhone Simulator identifier
- **THEN** it fails before any build or test starts

### Requirement: Sheet focus request boundary

The shell SHALL request accessibility focus only after the sheet dismissal callback. Add SHALL request its Add control and Settings SHALL request its avatar, including Settings opened from the space menu. The target SHALL include the presenting root so hidden stacks cannot compete for focus. A new presentation SHALL clear the old request. Model tests SHALL prove these requests and navigation preservation; Simulator tests SHALL prove dismissal and reachable target controls. Neither SHALL claim observed VoiceOver focus or speech.

#### Scenario: Dismissal timing and target

- **WHEN** Add or Settings is dismissed on Planning while Analytics holds a page
- **THEN** only the callback requests the matching Planning control
- **AND** Analytics retains its page

#### Scenario: Repeated sheet presentation

- **WHEN** the same sheet is opened and closed again
- **THEN** a fresh focus request follows dismissal
- **AND** the earlier request does not focus a hidden root

### Requirement: CI analysis capacity

CI SHALL retain full compiler evidence and semantic analysis, with at most four analysis groups. The semantic-analysis step SHALL allow 50 minutes. The job SHALL preserve the 120-minute host-lock wait and allow 120 minutes for the validation run, with a 240-minute total limit. No test or analysis input SHALL be removed to meet these limits.

#### Scenario: Full source analysis

- **WHEN** the current 713-file inventory needs more than 40 minutes
- **THEN** the CI analysis step retains all source checks within its 50-minute budget
- **AND** the complete job retains its Simulator and integrity checks
