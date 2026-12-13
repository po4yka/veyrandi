## ADDED Requirements

### Requirement: Profile read failure

The app SHALL preserve stored profile data when a read fails.

#### Scenario: Profile read failure

- **WHEN** a profile cannot be read and the user dismisses the offer
- **THEN** the stored profile remains unchanged and the app can retry the read
