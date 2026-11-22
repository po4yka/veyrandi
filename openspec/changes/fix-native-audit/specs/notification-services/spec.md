## ADDED Requirements

### Requirement: Reminder reconciliation

Reminder updates SHALL preserve unchanged pending requests on failure and remove app-owned detailed output when its disclosure is withdrawn.

#### Scenario: Reminder reconciliation remains correct

- **WHEN** A reminder update fails or the person revokes detailed output
- **THEN** Unchanged valid requests survive failure and the app reconciles its owned pending and delivered content
