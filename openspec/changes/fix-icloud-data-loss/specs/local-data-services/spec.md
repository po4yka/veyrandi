## ADDED Requirements

### Requirement: Durable sync conflicts
The ledger SHALL retain each rejected command through a failed sync-state write.

#### Scenario: Interrupted merge
- **WHEN** a local edit loses an offline conflict and the next sync-state write fails
- **THEN** a retry shows the rejected edit and sends it to the other device

### Requirement: Large encrypted commands
A locally accepted command above the inline field limit SHALL sync as a complete authenticated record.

#### Scenario: Large expense between small expenses
- **WHEN** a device syncs two small expenses and one expense with a large note
- **THEN** a second device receives all three with their exact contents

### Requirement: Delete only the reviewed cloud copy
Every destructive request and its confirmation SHALL refer to the original account and physical copy generation.

#### Scenario: Replacement and account change
- **WHEN** a device retries or checks a deletion after another device creates a replacement or the person changes account
- **THEN** the replacement survives and absence on a different account cannot confirm deletion
