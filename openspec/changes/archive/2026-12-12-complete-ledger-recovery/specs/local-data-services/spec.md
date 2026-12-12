## ADDED Requirements

### Requirement: Explain rejected changes and keep export meaning
Sync SHALL allow a safe decision on an incompatible category. Exports SHALL preserve economic amounts and scope.

#### Scenario: Conflict after a category change
- **WHEN** an offline expense can no longer use its category
- **THEN** the person can identify the problem and keep the current book without applying an invalid expense

#### Scenario: Two payees on a transfer
- **WHEN** a payee belongs to the fee or principal
- **THEN** conflict comparison identifies the component

#### Scenario: A retained deposit has no new cash movement
- **WHEN** a person exports a retained deposit
- **THEN** the retention and cash movement remain distinct and allocations cannot multiply the retained amount

#### Scenario: Delivery loses permission
- **WHEN** a cancelled delivery cannot resume because permission changed
- **THEN** the person can prepare a different authorized export without disclosing the cancelled file

#### Scenario: Rename a book
- **WHEN** a person exports the same month again after a rename
- **THEN** the same file is replaced and private mode conceals identifying paths
