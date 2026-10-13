## MODIFIED Requirements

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

## REMOVED Requirements

### Requirement: Advisory contrast reports

**Reason**: The owner replaced the advisory contrast policy with a failing WCAG 2.2 AA gate on 2026-10-13.

**Migration**: Use the requirement "Gated contrast reports" below. There is no compatibility mode, under the pre-release policy.

## ADDED Requirements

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
