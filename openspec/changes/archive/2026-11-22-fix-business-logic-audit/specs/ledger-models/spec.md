# Ledger models delta

## ADDED Requirements

### Requirement: Bank import account ambiguity
An account name with more than one open match SHALL require an explicit mapping before the row can be committed.

#### Scenario: Two accounts have the same name
- **WHEN** the file names an ambiguous account and the row has no explicit mapping
- **THEN** the row stays unavailable for commit until the person chooses its destination

### Requirement: Bank import amount grouping
A bank import SHALL reject an amount with invalid digit grouping.

#### Scenario: Two trailing digits after a group mark
- **WHEN** the amount is `-12 50` and the decimal mark is a full stop
- **THEN** the row has an invalid amount

### Requirement: Bank row recovery identity
A bank import row SHALL have at most one record with financial effect across import generations.

#### Scenario: Recover an undone import after reimport
- **WHEN** the same source row was reimported after Undo import
- **THEN** the old record cannot be restored while the new one is effective

## MODIFIED Requirements

### Requirement: Atomic native import commit
The selected ready rows, their new accounts, groups, and categories SHALL commit in one reviewed ledger command or not at all. A planned account name that is empty, longer than 40 characters, or equal to another open or planned account SHALL block the commit. A second import of the same file SHALL show its rows as already imported. The rows SHALL import again with new identities only after an explicit Undo import command takes every record of the earlier import. Records that the person moved to Trash one by one SHALL stay imported.

#### Scenario: Import the same file twice
- **WHEN** a file is committed and then opened again
- **THEN** every committed row is already imported and nothing can be committed again

#### Scenario: Every record moved to Trash one by one
- **WHEN** the person moves each record of an import to Trash alone and opens the file again
- **THEN** every row is already imported

#### Scenario: Delete the only imported record
- **WHEN** the person moves the only record of an import to Trash with the ordinary record action and opens the file again
- **THEN** the row stays imported
