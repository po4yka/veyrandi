## ADDED Requirements

### Requirement: Personal end-to-end encrypted iCloud sync
Sync SHALL be off by default and per book. Each accepted command SHALL leave the device only as an authenticated encrypted envelope under a book key that never leaves the device in plaintext. A record that fails authentication SHALL be counted and never applied.

#### Scenario: Ciphertext only
- **WHEN** a book with an account named "Synthetic account" and an expense of 12.50 syncs
- **THEN** no iCloud record contains either text

#### Scenario: Forged record
- **WHEN** one ciphertext byte of a command changes in iCloud
- **THEN** the joining device reports one unreadable record and does not have that command

### Requirement: Recovery kit enrollment
Turn on SHALL create a recovery kit that the person confirms. Another device SHALL read the book only with that kit; a wrong kit or a kit for another book SHALL change nothing.

#### Scenario: Wrong kit
- **WHEN** a device joins with a kit of the right book but other random bits
- **THEN** the join fails with a wrong-kit message and sync stays off

### Requirement: Convergent order and visible conflicts
Every device SHALL apply commands in the order of commit time, then command identity. A command that the order rejects SHALL be skipped on every device and shown as a sync conflict.

#### Scenario: Two offline edits
- **WHEN** device A edits a record at 10 s and device B edits the same record at 20 s, both offline, and both then sync
- **THEN** both devices keep A's edit, B shows a conflict for its own change, and A shows a conflict for the other device's change

### Requirement: Waiting-to-sync marker
A record row SHALL show "Waiting to sync" while iCloud has not acknowledged its command, and no marker after the acknowledgement.

#### Scenario: Local save
- **WHEN** a synced device saves a new expense
- **THEN** its row shows the marker until the next sync uploads it
