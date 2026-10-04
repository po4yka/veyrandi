## ADDED Requirements

### Requirement: Atomic accounting execution
The Core SHALL execute a scoped batch against one validated ledger read. It SHALL bind operation identity to the typed payload, check expected revisions, replace corrected effects once, preserve one opening per unit and return the previous outcome for an identical replay. A failed batch MUST leave the original value unchanged. Trash and restoration SHALL apply to whole events, retain prior lifecycle state, and enforce the 30 elapsed day recovery limit. Reconstructed reads SHALL retain replay and revision state.

#### Scenario: Correction and replay
- **WHEN** opening 100 has expense 20 replaced by expense 15 and the replacement command is repeated
- **THEN** the balance is 85 and no second expense or revision is added
- **AND** a different payload with that operation identity conflicts

#### Scenario: Atomic failure and recovery
- **WHEN** one operation in a batch has a stale revision or a missing reference
- **THEN** no operation takes effect
- **AND** a trashed transfer can restore all sides and fees before its expiry but cannot restore at expiry

### Requirement: Accounting projections
The Core SHALL return financial-date balances with unknown or unavailable opening coverage and a separate nonnegative deficit. Period activity SHALL count components once, exclude transfer principal from consumption, subtract refunds on their selected dates and disclose missing alternate dates without fallback. Archived records SHALL retain financial effects; trashed records SHALL lose effects.

#### Scenario: Date and deficit rules
- **WHEN** a future actual lies outside the cutoff and an earlier actual has no bank date
- **THEN** the financial balance excludes only the future actual and the bank-date activity reports the missing date
- **AND** a signed balance of -20 has deficit 20
