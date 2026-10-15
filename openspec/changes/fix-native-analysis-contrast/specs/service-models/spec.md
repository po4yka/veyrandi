## ADDED Requirements

### Requirement: Read-only analysis text meets contrast floors
Meaningful regular-text analysis dates, currency, device-only disclosure, model metadata and authority captions SHALL meet DESIGN.md normal text contrast floors. Semantic primary text SHALL be used when a default secondary role fails the observed floor. This SHALL NOT alter model routing, data consent, or control tint.

#### Scenario: Light read-only facts and authority
- **WHEN** account facts and readiness metadata are rendered in light appearance
- **THEN** the actual foreground/background pixels of meaningful regular text meet at least 4.5:1 contrast

### Requirement: Account facts header meets regular-text contrast
The native Account facts delivery/history header SHALL meet at least 4.5:1 in normal light appearance. Semantic primary text SHALL correct an observed secondary-header failure without adding a duplicate row, changing header typography or overriding child identifiers.

#### Scenario: Retained history facts header
- **WHEN** a saved summary is opened from history
- **THEN** the single Account facts header identified by native.analysis.history.detail meets the actual regular-text contrast floor
