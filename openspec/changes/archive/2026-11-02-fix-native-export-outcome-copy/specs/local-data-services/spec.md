## ADDED Requirements
### Requirement: Unconfirmed export outcome has an accurate recovery explanation
A native export whose delivery outcome cannot be recorded SHALL explain that file delivery is unconfirmed and direct the person to check the original file. It SHALL NOT claim a permission or lock failure from an outcome-recording failure. It SHALL preserve original artifact identity and bytes and SHALL NOT recapture or deliver automatically.
#### Scenario: Delivery outcome write fails
- **WHEN** outcome retention fails before save or after save with a lost acknowledgment
- **THEN** the UI explains the unconfirmed delivery and retains Check original file
- **AND** original lookup recovers its saved outcome or unknown state without another capture or platform dispatch
