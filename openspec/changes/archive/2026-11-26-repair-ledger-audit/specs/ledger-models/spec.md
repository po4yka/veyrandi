## ADDED Requirements

### Requirement: Saved statement comparison
A confirmed statement comparison SHALL preserve its cutoff, currency, statement value, ledger value and read generation with its optional adjustment.

#### Scenario: Saved statement comparison
- **WHEN** a user confirms a statement that matches the book
- **THEN** the saved comparison survives reopening without a cash movement
