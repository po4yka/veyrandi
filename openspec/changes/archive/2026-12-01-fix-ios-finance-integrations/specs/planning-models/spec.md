## ADDED Requirements

### Requirement: Wallet capture identity within a book
Wallet SHALL suppress repeated payments only within the same book scope.

#### Scenario: Wallet capture identity within a book
- **WHEN** two books receive the same card, merchant and amount within a minute
- **THEN** each book retains its payment
