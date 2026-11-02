## ADDED Requirements

### Requirement: Native account-unit labels mask names without losing scoped identity
The native UI SHALL project visible and spoken account-unit labels from the exact scoped unit in the complete accepted book. Hidden labels SHALL use a localized neutral Account ordinal and the original ISO currency. Visible labels SHALL preserve the original saved account name. A missing, foreign or duplicate context SHALL be rejected rather than matched by name or currency.

#### Scenario: Same-currency accounts remain distinct when hidden
- **WHEN** two EUR account commands are accepted after a USD unit in the same book
- **THEN** their hidden labels identify full-book positions two and three in both supported languages
- **AND** filtering selectable units to EUR does not renumber either label
- **AND** original amounts, names and selected typed references remain unchanged

#### Scenario: Invalid display reference does not disclose another account
- **WHEN** a unit reference is missing, belongs to a different space or has duplicate context
- **THEN** the UI exposes Unavailable without a guessed account name or ordinal
- **AND** no financial command is executed by display projection

#### Scenario: Hidden entry and funding review retain the chosen account
- **WHEN** the person enters an Expense or Transfer, or reviews an existing cash reservation in hidden mode
- **THEN** the same exact account ordinal and currency remain visible and accessible in choices and reviewed source captions
- **AND** revealing amounts restores the original user-entered names without changing selection
