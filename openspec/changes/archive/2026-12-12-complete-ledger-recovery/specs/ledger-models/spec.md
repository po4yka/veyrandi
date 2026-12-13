## ADDED Requirements

### Requirement: Resume a prepared entry and keep recent entries current
The ledger SHALL distinguish an accepted operation from a missing review and keep recent entries in financial order across changes.

#### Scenario: Interrupted preparation
- **WHEN** a draft was stored before its review and the book changed
- **THEN** a verified unaccepted draft allows a fresh review or discard and an uncertain outcome cannot cause a duplicate

#### Scenario: Long entry history
- **WHEN** the person adds, edits or removes a record
- **THEN** recent entries reflect the change without sorting the whole history on each request
