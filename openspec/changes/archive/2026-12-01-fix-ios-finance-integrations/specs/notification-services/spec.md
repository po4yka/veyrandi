## ADDED Requirements

### Requirement: Local system reminder updates
Purchase and warranty updates SHALL preserve valid requests on failure and allow retry. Local book startup SHALL proceed while notification time zone updates are pending.

#### Scenario: Reminder replacement fails
- **WHEN** the notification center rejects a purchase or warranty request
- **THEN** unchanged requests stay scheduled and the app can retry the failed update

#### Scenario: Notification settings are slow after travel
- **WHEN** the app opens after a time zone change and the notification center delays its settings response
- **THEN** the person can use the app while the settings request is pending
