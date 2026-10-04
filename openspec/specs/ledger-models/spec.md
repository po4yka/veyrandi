# ledger-models Specification

## Purpose
Define shared ledger records and pure integrity checks without database or provider execution.

## Requirements

### Requirement: Account and accepted event integrity
The domain SHALL model accounts with independent currency units, editable day-start openings, optional classification, typed components and nonzero signed movements. Validation SHALL reject wrong-scope or missing references, denomination mismatch, duplicate currency units and inconsistent split or transfer effects.

#### Scenario: Multiple currencies and meaningful movements
- **WHEN** one account has EUR and USD units and a zero opening
- **THEN** both units and the opening are valid
- **AND** a zero movement, duplicate unit or mismatched movement denomination is rejected

### Requirement: Explicit balance and refund basis
Balance queries SHALL add effective non-trashed movements on or after the opening and at or before the financial cutoff. Missing pre-anchor basis SHALL remain unknown. Refund allocations SHALL preserve received cash, cap allocation at received amount and expose excess against the original purchase.

#### Scenario: Opening and future cutoff
- **WHEN** an opening 100 is dated October 1, expense 20 is September 30 and expense 25 is October 5
- **THEN** October 3 balance is 100 and October 5 balance is 75
- **AND** a query before October 1 has an unknown basis

### Requirement: Review and replay records
Evidence, drafts, classifications, import rows, matches, command outcomes, revisions, trash and bilateral transfers SHALL have distinct typed records. Pure checks SHALL distinguish same-payload replay from conflict, reviewed valid import selection from unresolved rows, and 30-day grouped recovery from expiration. These records MUST NOT claim durable storage or remote authority.

#### Scenario: Retry and trash expiry
- **WHEN** a stored operation identity is replayed with the same or a changed digest
- **THEN** it returns the prior outcome or an explicit conflict respectively
- **AND** trash expires exactly 30 elapsed days after removal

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

### Requirement: Balanced card principal settlement
Core SHALL accept balanced same-currency debt-principal movements between liquid cash and a credit account, with a positive component amount equal to each side. The ledger read MUST resolve a credit side and reject arbitrary balanced noncredit debt movements. Funding consumption MUST validate outgoing liquid cash and the incoming card side without creating an expense. Separate foreign-currency parts require captured accepted conversion evidence.

#### Scenario: Pay a card from cash
- **WHEN** a debt-principal component 40 moves cash -40 and card +40
- **THEN** both balances change once, the repayment reserve consumes 40, and consumption expense remains unchanged.

### Requirement: Scoped effective rule resolution
Rule resolution SHALL validate the space of all supplied matched rules before ranking and SHALL exclude removed rules from selection. A removed higher-priority rule SHALL not override an effective rule.

#### Scenario: Removed rule precedes effective rule
- **WHEN** a removed matched rule has a higher priority than an effective matched rule
- **THEN** the effective rule supplies the result.

#### Scenario: Foreign lower-priority rule
- **WHEN** matched rules from different spaces have different priorities
- **THEN** resolution fails with a scope error.

### Requirement: Consistent interest component direction
An accepted interest component SHALL have one economic direction. Mixed incoming and outgoing interest SHALL use separate components rather than a net magnitude that cannot be classified by activity and report calculations.

#### Scenario: Netted interest in one component
- **WHEN** a component of interest 1 has movements positive 2 and negative 1
- **THEN** event construction fails rather than accepting a record that activity calculation cannot read.

### Requirement: Stable historical account type
Account edits SHALL not change the account type when any unit has an opening or accepted historical movement, including recoverable removed activity. Changes to names or explicit inclusion policy remain permitted. An unused account can change type.

Account-unit edits SHALL preserve the owning account after an opening or historical movement. Validation SHALL consider both pre-command and working activity, so operation order or movement correction cannot remove this protection. An unused unit can change its owning account.

#### Scenario: Bank history becomes credit history
- **WHEN** an edit changes a bank account with an opening or prior movement into a credit account
- **THEN** the command fails atomically instead of reinterpreting its historical activity.

#### Scenario: Reparent a historical unit before changing account type
- **WHEN** a command moves an anchored unit to another account, with or without a later type change
- **THEN** the command fails atomically before ownership can reinterpret history.

#### Scenario: Correct activity before reparenting its original unit
- **WHEN** a command first redirects a historical movement to another unit and then changes the original unit's owning account
- **THEN** the command fails because pre-command history still protects the original unit.

#### Scenario: Reparent an unused unit
- **WHEN** a unit has neither pre-command nor working activity and is moved to another valid account
- **THEN** the command can commit the new ownership.

### Requirement: Manual per-operation conversion

The application SHALL accept a positive exact manual rate for any distinct supported fiat currency pair without network access. The rate SHALL mean destination units per source unit. It SHALL preserve manual provenance and the explicit financial date in the accepted operation. Conversion preview and ledger acceptance SHALL use the same exact calculation and destination minor-unit rounding. Zero rounded movements SHALL be rejected.

#### Scenario: Manual conversion without a provider

- **WHEN** a user enters a positive manual rate for distinct supported fiat currencies
- **THEN** the application returns the converted amount and its immutable manual basis without a provider call

#### Scenario: Invalid manual input

- **WHEN** the rate is zero, negative, malformed, or unrepresentable, the pair has the same currency code, or the amount has invalid precision or rounds to zero
- **THEN** the application rejects the input with an explicit validation error

#### Scenario: Exact preview acceptance

- **WHEN** an operation attaches a manual basis and movements from the conversion preview
- **THEN** the ledger accepts the same destination amount even when the exact product needs more decimal digits than an intermediate Decimal can hold

#### Scenario: Corrected manual rate

- **WHEN** a command replaces an operation with a new manual basis and converted movements
- **THEN** balances reflect the replacement once, replay is idempotent, and the original immutable basis remains unchanged
