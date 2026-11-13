## ADDED Requirements

### Requirement: Durable local store identity

The space, device and owner identifiers of a local store root SHALL be kept in a file inside that root, beside the stores they name. Application preferences SHALL NOT be their only copy. A root without stores SHALL get new identifiers. A root that holds a store but no identity file, or a damaged identity file, SHALL fail closed and SHALL NOT receive new identifiers.

#### Scenario: Later launch keeps the identity

- **WHEN** a fresh store root is opened twice
- **THEN** the second open returns the identifiers that the first open created
- **AND** another root gets different identifiers

#### Scenario: Store without its identity file

- **WHEN** a store root holds a SQLite file but no identity file
- **THEN** opening the root fails
- **AND** no identity file is written

#### Scenario: Damaged identity file

- **WHEN** the identity file has an unknown format
- **THEN** opening the root fails and the file is not replaced

### Requirement: One list of per-book stores

Every per-book store file SHALL come from one list. Book deletion SHALL remove each listed store with its write-ahead log and shared memory files, and restore staging SHALL accept exactly the listed restored stores and the imported sources file.

#### Scenario: Book deletion removes every store

- **WHEN** a local book is deleted
- **THEN** each listed store file and its log files are removed

### Requirement: Read-only ledger reads do not write

A ledger repository that does not allow writes or storage saves SHALL read a store without writing its identity row.

#### Scenario: Read before any writer

- **WHEN** a read-only repository reads a store that has no identity row
- **THEN** the read succeeds without a save
- **AND** a later writable repository creates the identity row with its own store identifier
