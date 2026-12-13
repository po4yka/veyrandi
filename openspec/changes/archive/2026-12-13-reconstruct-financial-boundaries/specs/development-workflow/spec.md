## ADDED Requirements

### Requirement: Shared target source coverage

CI SHALL select the Mac build for each shared Mac source.

#### Scenario: Shared target source coverage

- **WHEN** only a shared Swift source in the app directory changes
- **THEN** both platform builds are selected
