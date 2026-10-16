## ADDED Requirements

### Requirement: Native Settings delivery explanations remain readable

The reporting-currency and daily-logging footer explanations SHALL use the existing secondary-label role and meet the regular-text contrast floor on their native surfaces. Copy, Form layout, retained preferences and permission authority SHALL remain unchanged.

#### Scenario: Complete native explanations in normal light appearance

- **WHEN** a person opens Settings after first-account setup and scrolls to either explanation
- **THEN** its complete exact text fits the native viewport
- **AND** the actual caption pixels have at least 4.5:1 core-glyph contrast under the existing pixel algorithm

#### Scenario: A caption remains too faint

- **WHEN** either actual explanation fails the floor
- **THEN** its native test fails and retains its original screen, crop, geometry and measured ratio
- **AND** no changed threshold, skipped assertion or accepted baseline can report success
