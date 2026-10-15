## ADDED Requirements

### Requirement: Confirmed prepared draft discard is reachable
After a nonaccepted save failure the native Discard draft action SHALL remain available when the entry session is idle. It SHALL call the existing authoritative exact-command abandonment before removing raw input or dismissing. An unresolved outcome SHALL keep the same operation, digest, captured basis, and input recoverable.

#### Scenario: Known nonaccepted prepared review is explicitly discarded
- **WHEN** a real save failure leaves an exact prepared draft and the user confirms Discard draft
- **THEN** the action can be activated and abandons that exact unaccepted review
- **AND** only after acknowledged removal does the form close
- **AND** relaunch contains no pending review, raw draft, or accepted expense

#### Scenario: Unknown outcome blocks destructive dismissal
- **WHEN** authoritative lookup is unavailable during confirmed discard
- **THEN** the form stays open with the original prepared identity and raw fields
- **AND** no replacement operation or second financial dispatch occurs
