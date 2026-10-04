## ADDED Requirements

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
