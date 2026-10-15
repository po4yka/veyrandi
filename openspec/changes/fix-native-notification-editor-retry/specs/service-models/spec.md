## ADDED Requirements

### Requirement: Notification editor recovers from initial load failure
The native Settings boundary SHALL preserve accepted identities and local input while providing this recovery and privacy behavior.

#### Scenario: Initial retry enables accepted fields
- **WHEN** initial notification loading fails and Check again later reads accepted preferences
- **THEN** the editor initializes the exact accepted time and zone and enables its controls
- **AND** reading or retrying does not save preferences or schedule a notification

#### Scenario: Rechecking preserves local edits
- **WHEN** an initialized editor has changed local time or zone and a status refresh completes
- **THEN** those local fields remain unchanged until explicit Save
- **AND** the accepted preferences remain distinct from the local input
