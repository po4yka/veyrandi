## ADDED Requirements

### Requirement: Payload-bound synchronized receipts
A sync receiver SHALL compare repeated operation identities with the accepted command and surface a conflict for different content.

#### Scenario: Payload-bound synchronized receipts
- **WHEN** two devices send different commands with one identity
- **THEN** the receiver reports the conflict

### Requirement: Incremental ledger storage
A single local command SHALL persist its changes atomically without rewriting the whole ledger archive.

#### Scenario: Incremental ledger storage
- **WHEN** one expense is added to a populated book
- **THEN** the changed records and receipt survive a restart

### Requirement: Expired ledger payload removal
After the recovery period, local storage SHALL remove expired event payloads and owned attachments while preserving replay protection and preventing resurrection by sync.

#### Scenario: Expired ledger payload removal
- **WHEN** an expired removed event is encountered after restart
- **THEN** its content is absent from new backups and a repeated command cannot restore it
