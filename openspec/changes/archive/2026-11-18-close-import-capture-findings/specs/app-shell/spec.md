## MODIFIED Requirements

### Requirement: Native What's new
The app SHALL show What's new once after an update when a version after the last seen one, up to the running one, has listed changes. The sheet SHALL list the changes of each such version, the newest first, so an update that skips a version keeps the notes of the skipped version. It SHALL NOT show at first launch, over another sheet, or over the app lock. Settings SHALL open the changes of the running version again.

#### Scenario: First launch
- **WHEN** the app starts for the first time
- **THEN** What's new does not show

#### Scenario: Skipped version
- **WHEN** the last seen version is 0.9.0, version 0.10.0 has listed changes, and the app updates to 0.10.1, which has none
- **THEN** What's new shows the changes of 0.10.0
