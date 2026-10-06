# Spec Delta

## ADDED Requirements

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
changed layout, semantics, colors, input, or motion. Exhaustive combinations of
devices, sizes, themes, palettes, and assistive settings SHALL NOT be required
for each change. Token metrics SHALL serve as optional diagnostics.

#### Scenario: Adjust spacing

- **WHEN** a change adjusts spacing without changing labels, controls, or motion
- **THEN** inspection checks the affected layout at normal and one larger text size
- **AND** it does not require a complete VoiceOver or palette audit

#### Scenario: Change hidden amounts or a custom control

- **WHEN** a change affects spoken private values or custom control semantics
- **THEN** acceptance checks the affected accessibility labels, actions, and focus behavior
- **AND** hidden financial values remain hidden from assistive technology

### Requirement: Advisory contrast reports

Contrast acceptance MUST use readable primary text and distinguishable required
actions on the changed screen. Numeric ratios, hue distances, and separate
Increase Contrast color overrides SHALL NOT be mandatory acceptance conditions.
The token reporter SHALL label metric findings as warnings and return success
for a supported input. Missing or unsupported input MUST still return an error.

#### Scenario: Review low token contrast

- **WHEN** a supported mockup has low contrast, nearby identity and status hues, or no separate contrast override
- **THEN** the token reporter prints advisory warnings and exits with code 0
- **AND** the report does not claim that rendered readability has passed

#### Scenario: Invalid report input

- **WHEN** the input is missing or declares no supported token palette
- **THEN** the token reporter exits with code 2 and names the input problem
